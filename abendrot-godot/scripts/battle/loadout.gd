class_name Loadout
extends RefCounted
## 座機的配備與由它算出來的數值（照舊版的 WT、CAP、calcLD）。
## 規則：總重不能超過腿部承載＋引擎加成，超重不能出擊；武器超過手臂承重 25% 以內還能出擊但後座大
## （散布 ×1.6、裝填 ×1.15），超過 25% 扛不動；速度看功重比，上限受腿限制；大型引擎佔掉背部。
## 天賦的修正也在這裡與 battle/player_control.gd 套用（Progress.has）。
## 細部改裝、國籍件、野戰套件的資料與倍率在 battle/fittings.gd，這裡把它們算進重量、承載與各項數值。

const PATH := "user://loadout.json"
const DEFAULT := {"armR": "can", "amR": "std", "armL": "gat", "amL": "std", "back": "msl", "eng": "std", "ad": "none",
	"gat": "std", "arm": "std", "leg": "std", "ap": 60, "he": 0, "apds": 0,
	"muz": "none", "breech": "none", "skirt": "none", "hyd": "none", "sup": "none", "fc": "none", "kit": "none", "paint": "gold", "painted": false}      # painted＝塗裝是玩家自己選的

## 選項（照舊版整備畫面的順序）：欄位、名稱、［代號, 顯示名稱］…
const GROUPS := [
	["armR", "右臂武器", [["can", "75 短砲管"], ["c88", "88 長砲管"], ["c17p", "17 磅砲（4 發）"], ["c85z", "85mm（6 發）"], ["c75p", "7.5cm L/70（6 發）"], ["gat", "旋轉機砲"], ["rkt", "火箭莢艙"], ["sct", "霰彈砲"], ["flm", "噴火器"], ["pil", "打樁機"]]],
	["amR", "右臂", [["std", "標準臂"], ["heavy", "重型臂"], ["lite", "輕型臂"]]],
	["armL", "左臂武器", [["can", "75 短砲管"], ["c88", "88 長砲管"], ["gat", "旋轉機砲"], ["rkt", "火箭莢艙"], ["sct", "霰彈砲"], ["flm", "噴火器"], ["pil", "打樁機"]]],
	["amL", "左臂", [["std", "標準臂"], ["heavy", "重型臂"], ["lite", "輕型臂"]]],
	["back", "背部掛載", [["msl", "飛彈架"], ["how", "曲射砲"], ["mrl", "多管火箭"], ["rep", "維修背包"], ["amm", "彈藥背包"], ["none", "不掛"]]],
	["gat", "機砲", [["std", "標準"], ["fast", "高射速"], ["heavy", "重機砲"]]],
	["arm", "車體裝甲", [["std", "標準裝甲"], ["add", "重裝甲"], ["lite", "輕裝甲"]]],
	["leg", "腿部", [["std", "標準腿"], ["hyd", "重型液壓腿"], ["servo", "輕型高速腿"]]],
	["ad", "加掛裝甲", [["none", "不加掛"], ["front", "正面"], ["side", "兩側"], ["both", "正面加兩側"]]],
	["eng", "引擎", [["std", "標準柴油"], ["turbo", "增壓柴油"], ["heavy", "重型柴油"]]],
]
const WEIGHT := {
	"arm": {"std": 13.2, "add": 17.2, "lite": 10.2}, "am": {"std": 2.4, "heavy": 3.6, "lite": 1.6},
	"ad": {"none": 0.0, "front": 1.8, "side": 2.6, "both": 4.4}, "leg": {"std": 8.0, "hyd": 10.0, "servo": 6.5},
	"eng": {"std": 3.0, "turbo": 4.2, "heavy": 6.0}, "w": {"can": 4.5, "c88": 7.2, "c17p": 5.0, "c85z": 4.8, "c75p": 4.9, "gat": 2.4, "rkt": 3.0, "sct": 3.6, "flm": 3.4, "pil": 3.0},
	"back": {"msl": 2.6, "how": 3.4, "mrl": 3.2, "rep": 1.4, "amm": 1.9, "none": 0.0},
}
## 加掛裝甲：裝了的方向，那一面的裝甲板與車體各加多少裝甲值（主人 2027-01-02：要真的增加裝甲值、不會被打掉；重和慢照舊）
const COVER := {"front": 40.0, "side": 30.0}
const HULL_ARMOR := 60.0         # 座機車體原本的裝甲值（assets/units/player.scn，tests/add-armor.gd 會核對）
const LEG_CAPACITY := {"std": 46.0, "hyd": 54.0, "servo": 40.0}
const ARM_CAPACITY := {"std": 5.0, "heavy": 7.5, "lite": 4.0}
const ARM_TURN := {"std": 1.0, "heavy": 0.85, "lite": 1.1}
const ARM_HP := {"std": 1.0, "heavy": 1.3, "lite": 0.8}
const ENGINE := {"std": {"hp": 600.0, "cap": 0.0, "loud": 1.0}, "turbo": {"hp": 780.0, "cap": 5.0, "loud": 1.1}, "heavy": {"hp": 960.0, "cap": 9.0, "loud": 1.25}}
const POWER_BASE := 15.2
const AMMO := {"can": 60, "c88": 20, "c17p": 24, "c85z": 24, "c75p": 24, "gat": 1500, "rkt": 24, "sct": 24, "flm": 300, "pil": 12}      # 噴火器的是燃料，每秒用 10 份
const AMMO_WEIGHT := {"can": 0.02, "c88": 0.03, "c17p": 0.025, "c85z": 0.028, "c75p": 0.024, "gat": 0.0003, "rkt": 0.035, "sct": 0.02, "flm": 0.0017, "pil": 0.025}      # 一發（一份燃料）幾噸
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
	if not Paints.has(str(mod.paint)) or not mod.painted and mod.paint == "black":      # 第 182 版的預設是純黑：沒自己選過的改成現在的預設（主人 2027-01-02 指定黑金）
		mod.paint = DEFAULT.paint
	for k in ["ap", "he", "apds"]:
		mod[k] = int(mod[k])
	for g in ["gat", "arm", "leg"]:               # 天賦重置後，還沒解鎖的選項退回標準
		if not Progress.unlocked(g, str(mod[g])):
			mod[g] = "std"
	for k in ["he", "apds"]:
		if not Progress.unlocked("shell", k):
			mod[k] = 0
	for sl in Fittings.SLOTS:                     # 還沒買、軍階不夠、資料裡沒有的細部改裝退回不裝
		if Fittings.option(sl, str(mod[sl])).is_empty() or Supply.blocked(sl, str(mod[sl])) != "":
			mod[sl] = "none"
	if Supply.kit_mark(str(mod.kit)) <= 0:
		mod.kit = "none"
	var room := capacity("can")                   # 配彈總數不能超過一門短砲的載彈量
	for k in ["apds", "he", "ap"]:
		var over := int(mod.ap) + int(mod.he) + int(mod.apds) - room
		if over > 0:
			mod[k] = maxi(0, int(mod[k]) - over)
	if int(mod.ap) + int(mod.he) + int(mod.apds) <= 0:
		mod.ap = room

## 配彈加減 n 發。載滿的時候加高爆彈或硬芯彈，會自動用穿甲彈的位置換；減掉的也補回穿甲彈（照舊版）
func shift_shell(kind: String, n: int) -> void:
	var free := capacity("can") - int(mod.ap) - int(mod.he) - int(mod.apds)
	var swap := kind != "ap"
	if n > 0:
		n = mini(n, free + (int(mod.ap) if swap else 0))
		if swap:
			mod.ap = int(mod.ap) - maxi(0, n - free)
	else:
		n = maxi(n, -int(mod[kind]))
		if swap:
			mod.ap = int(mod.ap) - n
	mod[kind] = int(mod[kind]) + n
	fix()

## 國籍件與套件的倍率
func factors() -> Dictionary:
	return Fittings.factors(mod, Supply.kit_on)

## 一件武器的載彈量（照舊版 AM）：擴充彈艙、備用主砲彈架、電動推彈器、備用彈鏈箱、套件都會改
func capacity(weapon: String) -> int:
	var k := factors()
	var extra := {"reserve": [8, 4], "ram": [-4, -2]}.get(mod.breech, [0, 0]) as Array
	match weapon:
		"can": return maxi(8, roundi(((66 if Progress.has("f4") else 60) + int(extra[0])) * float(k.ammo)))
		"c88": return maxi(6, roundi(((24 if Progress.has("f4") else 20) + int(extra[1])) * float(k.ammo)))
		"gat": return roundi((2000 if Progress.has("s1") else 1500) * float(k.gat) * float(k.ammo)) + (300 if mod.sup == "belt" else 0)
		"c17p", "c85z", "c75p": return maxi(6, roundi((int(AMMO[weapon]) + (4 if Progress.has("f4") else 0) + int(extra[1])) * float(k.ammo)))
	return int(AMMO.get(weapon, 0))

func _ammo_weight(w: String) -> float:
	return capacity(w) * float(AMMO_WEIGHT[w])

func _arm(side: String) -> Dictionary:
	var w: float = WEIGHT.w[mod["arm" + side]]
	var c: float = ARM_CAPACITY[mod["am" + side]]
	return {"w": w, "c": c, "heavy": w > c + 1e-6 and w <= c * 1.25 + 1e-6, "no": w > c * 1.25 + 1e-6}

## 重量明細與能不能出擊
func weights() -> Dictionary:
	var list := [["車體", WEIGHT.arm[mod.arm]], ["右臂", WEIGHT.am[mod.amR]], ["左臂", WEIGHT.am[mod.amL]], ["加掛裝甲", WEIGHT.ad[mod.ad]],
		["腿部", WEIGHT.leg[mod.leg]], ["引擎", WEIGHT.eng[mod.eng]], ["右臂武器", WEIGHT.w[mod.armR]], ["左臂武器", WEIGHT.w[mod.armL]],
		["背部", WEIGHT.back[mod.back]], ["彈藥", _ammo_weight(mod.armR) + _ammo_weight(mod.armL)], ["細部改裝", Fittings.weight(mod)]]
	var total := 0.0
	for x in list:
		total += float(x[1])
	var e: Dictionary = ENGINE[mod.eng]
	var cap: float = LEG_CAPACITY[mod.leg] + e.cap + float(factors().cap)
	var arms := {"R": _arm("R"), "L": _arm("L")}
	var no_arm: bool = arms.R.no or arms.L.no
	var over := total > cap + 1e-6
	return {"list": list, "total": total, "cap": cap, "arms": arms, "no_arm": no_arm, "over": over, "blocked": over or no_arm,
		"power": e.hp / maxf(total, 1.0), "speed": minf(1.08, pow(e.hp / maxf(total, 1.0) / POWER_BASE, 0.7))}

## 算出來的數值（照舊版 calcLD）
func derive() -> Dictionary:
	var w := weights()
	var h: Array = HULL[mod.arm]
	var l: Array = LEG[mod.leg]
	var k := factors()
	var su := float(k.hp) if k.su else 1.0         # 蘇系套件的耐久加成連腿和裝甲板一起算
	var g: Dictionary = (Arsenal.GATLINGS[mod.gat] as Dictionary).duplicate()
	g.cd = float(g.cd) * float(k.gatCd)
	var thick := float(h[2]) + (8.0 if Progress.has("a2") else 0.0) + float(k.ar)
	return {"k": k,
		"hull": float(h[0]) * (1.1 if Progress.has("a1") else 1.0) * float(k.hp),
		"plate": float(h[1]) * su * float(k.plate),
		"armor_add": thick, "front": HULL_ARMOR + thick + cover("front"), "side": HULL_ARMOR + thick + cover("side"),      # 後兩個是車體正面、側面的裝甲值
		"leg_hp": float(l[0]) * su * float(k.leg) * (1.2 if mod.skirt == "boots" else 1.0),
		"speed": float(h[3]) * float(l[1]) * float(w.speed) * float(k.spd) * (0.97 if mod.hyd == "seal" else 1.0),
		"step": l[2],
		"lame": float(l[3]) * (0.5 if mod.hyd == "seal" else 1.0) * float(k.lame),
		"turn": minf(ARM_TURN[mod.amR], ARM_TURN[mod.amL]) * (1.12 if mod.hyd == "hi" else 1.0) * (0.92 if mod.hyd == "quiet" else 1.0) * float(k.turn),
		"loud": float(ENGINE[mod.eng].loud) * (0.88 if mod.hyd == "quiet" else 1.0) * (1.08 if mod.hyd == "hi" else 1.0) * (1.1 if mod.fc == "ir" else 1.0) * (1.1 if mod.muz == "brake" else 1.0) * float(k.loud),
		"arm_hp": {"R": ARM_HP[mod.amR], "L": ARM_HP[mod.amL]},
		"arm_heavy": {"R": w.arms.R.heavy, "L": w.arms.L.heavy}, "gatling": g}

## 加掛裝甲在這一面（front 正面、side 兩側）加多少裝甲值，沒裝這一面就是 0
func cover(face: String) -> float:
	return float(COVER[face]) if mod.ad == "both" or mod.ad == face else 0.0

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
		elif mod.skirt == "cover" and ["podL", "podR", "how", "pack", "msl", "mrl"].has(k): f = 1.4   # 背部掛載護罩
		p.max_hp *= f
		p.hp = p.max_hp
		if p.kind == "plate" or p.main:
			p.armor += float(d.armor_add)
		if p.main:                        # 這一面挨打時，車體也多這麼多裝甲
			p.front = cover("front")
			p.side = cover("side")
		elif p.kind == "plate":
			var more := cover("front" if k == "plF" else "side")
			p.armor += more
			p.bolted = more > 0.0          # 用支架鎖死，不會被打飛
			if p.bolted:
				p.max_hp *= 1.7
				p.hp = p.max_hp
	u.step_time = float(d.step)

## 這隻手臂武器的載彈。主砲照整備畫面配的彈種比例；88 長砲管載彈少，照同樣比例換算
func ammo_for(weapon: String, long_barrel: bool) -> Dictionary:
	if weapon != "can":
		return {"n": capacity(weapon)}
	var mix := {"ap": int(mod.ap), "he": int(mod.he), "apds": int(mod.apds)}
	if not long_barrel:
		return mix
	var n := maxi(1, mix.ap + mix.he + mix.apds)
	var c := roundi(capacity("c88") * minf(1.0, float(n) / capacity("can")))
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
