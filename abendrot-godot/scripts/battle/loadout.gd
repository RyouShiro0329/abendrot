class_name Loadout
extends RefCounted
## 座機的配備與由它算出來的數值（照舊版的 WT、CAP、calcLD）。
## 規則：總重不能超過腿部承載＋引擎加成，超重不能出擊；武器超過手臂承重 25% 以內還能出擊但後座大
## （散布 ×1.6、裝填 ×1.15），超過 25% 扛不動；速度看功重比，上限受腿限制；大型引擎佔掉背部。
## 天賦的修正也在這裡與 battle/player_control.gd 套用（Progress.has）。
## 還沒搬：細部改裝、各國套件。

const PATH := "user://loadout.json"
const DEFAULT := {"armR": "can", "amR": "std", "armL": "gat", "amL": "std", "back": "msl", "eng": "std", "ad": "none",
	"gat": "std", "arm": "std", "leg": "std", "ap": 60, "he": 0, "apds": 0}

## 選項（照舊版整備畫面的順序）：欄位、名稱、［代號, 顯示名稱］…
const GROUPS := [
	["armR", "右臂武器", [["can", "75 短砲管"], ["c88", "88 長砲管"], ["gat", "旋轉機砲"], ["rkt", "火箭莢艙"]]],
	["amR", "右臂", [["std", "標準臂"], ["heavy", "重型臂"], ["lite", "輕型臂"]]],
	["armL", "左臂武器", [["can", "75 短砲管"], ["c88", "88 長砲管"], ["gat", "旋轉機砲"], ["rkt", "火箭莢艙"]]],
	["amL", "左臂", [["std", "標準臂"], ["heavy", "重型臂"], ["lite", "輕型臂"]]],
	["back", "背部掛載", [["msl", "飛彈架"], ["how", "曲射砲"], ["rep", "維修背包"], ["amm", "彈藥背包"], ["none", "不掛"]]],
	["gat", "機砲", [["std", "標準"], ["fast", "高射速"], ["heavy", "重機砲"]]],
	["arm", "車體裝甲", [["std", "標準裝甲"], ["add", "重裝甲"], ["lite", "輕裝甲"]]],
	["leg", "腿部", [["std", "標準腿"], ["hyd", "重型液壓腿"], ["servo", "輕型高速腿"]]],
	["ad", "加掛裝甲", [["none", "不加掛"], ["front", "正面"], ["side", "兩側"], ["both", "正面加兩側"]]],
	["eng", "引擎", [["std", "標準柴油"], ["turbo", "增壓柴油"], ["heavy", "重型柴油"]]],
]
const WEIGHT := {
	"arm": {"std": 13.2, "add": 17.2, "lite": 10.2}, "am": {"std": 2.4, "heavy": 3.6, "lite": 1.6},
	"ad": {"none": 0.0, "front": 1.8, "side": 2.6, "both": 4.4}, "leg": {"std": 8.0, "hyd": 10.0, "servo": 6.5},
	"eng": {"std": 3.0, "turbo": 4.2, "heavy": 6.0}, "w": {"can": 4.5, "c88": 7.2, "gat": 2.4, "rkt": 3.0},
	"back": {"msl": 2.6, "how": 3.4, "rep": 1.4, "amm": 1.9, "none": 0.0},
}
const LEG_CAPACITY := {"std": 46.0, "hyd": 54.0, "servo": 40.0}
const ARM_CAPACITY := {"std": 5.0, "heavy": 7.5, "lite": 4.0}
const ARM_TURN := {"std": 1.0, "heavy": 0.85, "lite": 1.1}
const ARM_HP := {"std": 1.0, "heavy": 1.3, "lite": 0.8}
const ENGINE := {"std": {"hp": 600.0, "cap": 0.0}, "turbo": {"hp": 780.0, "cap": 5.0}, "heavy": {"hp": 960.0, "cap": 9.0}}
const POWER_BASE := 15.2
const AMMO := {"can": 60, "c88": 20, "gat": 1500, "rkt": 24}
## 車體裝甲：［車體耐久倍率, 裝甲板耐久倍率, 裝甲加值, 速度倍率］
const HULL := {"std": [1.4, 1.2, 0.0, 1.0], "add": [1.8, 1.6, 12.0, 1.0], "lite": [1.25, 0.85, 0.0, 1.0]}
## 腿：［耐久倍率, 速度倍率, 一步秒數, 跛腳減速］
const LEG := {"std": [1.25, 1.0, 0.27, 0.3], "hyd": [1.8, 0.92, 0.27, 0.15], "servo": [1.0, 1.12, 0.22, 0.3]}

var mod := DEFAULT.duplicate()

static func saved() -> Loadout:
	var l := Loadout.new()
	if FileAccess.file_exists(PATH):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary:
			for k in l.mod:
				if d.has(k):
					l.mod[k] = d[k]
	l.fix()
	return l

func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(mod))

## 規則上的連動：大型引擎佔掉背部；配彈總數不超過 60
func fix() -> void:
	if mod.eng != "std":
		mod.back = "none"
	for k in ["ap", "he", "apds"]:
		mod[k] = int(mod[k])
	for g in ["gat", "arm", "leg"]:               # 天賦重置後，還沒解鎖的選項退回標準
		if not Progress.unlocked(g, str(mod[g])):
			mod[g] = "std"
	for k in ["he", "apds"]:
		if not Progress.unlocked("shell", k):
			mod[k] = 0
	if int(mod.ap) + int(mod.he) + int(mod.apds) <= 0:
		mod.ap = AMMO.can

func _ammo_weight(w: String) -> float:
	return AMMO.can * 0.02 if w == "can" else (AMMO.c88 * 0.03 if w == "c88" else (AMMO.gat * 0.0003 if w == "gat" else 24 * 0.035))

func _arm(side: String) -> Dictionary:
	var w: float = WEIGHT.w[mod["arm" + side]]
	var c: float = ARM_CAPACITY[mod["am" + side]]
	return {"w": w, "c": c, "heavy": w > c + 1e-6 and w <= c * 1.25 + 1e-6, "no": w > c * 1.25 + 1e-6}

## 重量明細與能不能出擊
func weights() -> Dictionary:
	var list := [["車體", WEIGHT.arm[mod.arm]], ["右臂", WEIGHT.am[mod.amR]], ["左臂", WEIGHT.am[mod.amL]], ["加掛裝甲", WEIGHT.ad[mod.ad]],
		["腿部", WEIGHT.leg[mod.leg]], ["引擎", WEIGHT.eng[mod.eng]], ["右臂武器", WEIGHT.w[mod.armR]], ["左臂武器", WEIGHT.w[mod.armL]],
		["背部", WEIGHT.back[mod.back]], ["彈藥", _ammo_weight(mod.armR) + _ammo_weight(mod.armL)]]
	var total := 0.0
	for x in list:
		total += float(x[1])
	var e: Dictionary = ENGINE[mod.eng]
	var cap: float = LEG_CAPACITY[mod.leg] + e.cap
	var arms := {"R": _arm("R"), "L": _arm("L")}
	var no_arm: bool = arms.R.no or arms.L.no
	var over := total > cap + 1e-6
	return {"list": list, "total": total, "cap": cap, "arms": arms, "no_arm": no_arm, "over": over, "blocked": over or no_arm,
		"power": e.hp / maxf(total, 1.0), "speed": minf(1.08, pow(e.hp / maxf(total, 1.0) / POWER_BASE, 0.7))}

## 算出來的數值
func derive() -> Dictionary:
	var w := weights()
	var h: Array = HULL[mod.arm]
	var l: Array = LEG[mod.leg]
	return {"hull": float(h[0]) * (1.1 if Progress.has("a1") else 1.0), "plate": h[1], "armor_add": float(h[2]) + (8.0 if Progress.has("a2") else 0.0), "leg_hp": l[0], "speed": float(h[3]) * float(l[1]) * float(w.speed), "step": l[2], "lame": l[3],
		"turn": minf(ARM_TURN[mod.amR], ARM_TURN[mod.amL]), "arm_hp": {"R": ARM_HP[mod.amR], "L": ARM_HP[mod.amL]},
		"arm_heavy": {"R": w.arms.R.heavy, "L": w.arms.L.heavy}, "gatling": Arsenal.GATLINGS[mod.gat]}

## 把耐久與裝甲的倍率套到座機的部位上
func apply_to(u: Unit) -> void:
	var d := derive()
	for k: String in u.parts:
		var p: Part = u.parts[k]
		var f := 1.0
		if p.kind == "leg": f = d.leg_hp
		elif p.kind == "plate": f = d.plate
		elif p.main: f = d.hull
		elif k == "cannon": f = d.arm_hp.R
		elif k == "gat": f = d.arm_hp.L
		p.max_hp *= f
		p.hp = p.max_hp
		if p.kind == "plate" or p.main:
			p.armor += float(d.armor_add)
		if p.flag("ad"):                  # 加掛的裝甲板
			p.max_hp *= 1.7
			p.hp = p.max_hp
			p.armor += 25.0 if k == "plF" else 20.0
	u.step_time = float(d.step)

## 這隻手臂武器的載彈
func ammo_for(weapon: String, long_barrel: bool) -> Dictionary:
	if weapon != "can":
		return {"n": 2000 if weapon == "gat" and Progress.has("s1") else AMMO[weapon]}
	var mix := {"ap": int(mod.ap), "he": int(mod.he), "apds": int(mod.apds)}
	if not long_barrel:
		if Progress.has("f4"):          # 擴充彈艙：多帶 6 發，加在帶最多的那種
			var most := "ap"
			for k in mix:
				if mix[k] > mix[most]:
					most = k
			mix[most] += 6
		return mix
	var n := maxi(1, mix.ap + mix.he + mix.apds)     # 88 長砲管依同樣比例換算成 20 發
	var c := roundi((24 if Progress.has("f4") else AMMO.c88) * minf(1.0, float(n) / AMMO.can))
	var out := {}
	var t := 0
	for k in mix:
		out[k] = int(floor(mix[k] * c / float(n)))
		t += out[k]
	var top := "ap"
	for k in mix:
		if mix[k] > mix[top]:
			top = k
	out[top] += maxi(0, c - t)
	return out
