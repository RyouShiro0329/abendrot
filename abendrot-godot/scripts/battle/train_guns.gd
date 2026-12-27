class_name TrainGuns
extends RefCounted
## 武裝列車各節車廂的武器規格，以及只有列車才有的射擊規則（車跑得快就打不準、武器全毀就算喪失戰力）。
## 規格的格式和其他單位的 sp 一樣（說明見 ai/spec.gd），瞄準與開火沿用 ai/gunnery.gd；耐久與裝甲用單位檔原本的值。
## 射程、射速、傷害照舊版 game.js 的 carAI；兩種小口徑的穿深改成和等級一戰區現有的同口徑武器一致
## （機槍照野戰機槍陣地、2 公分機砲照送葬列車），長管列車砲的穿深、裝填和 PaK 43 同一級、傷害低一些。

const SPEC := {
	"L": {"n": "Panzerlok 裝甲機關車", "mode": "mg", "see": 80.0, "rng": 50.0, "mt": 0.1, "pen": 15.0, "dmg": 2.2, "sp": 0.035, "tr": 1.4},
	"G": {"n": "Geschützwagen 砲車", "mode": "gun", "see": 110.0, "rng": 120.0, "cd": 7.2, "pen": 180.0, "dmg": 95.0, "spd": 75.0, "sp": 0.014, "tr": 0.5, "big": 1},
	"F": {"n": "Flakwagen 防空車", "mode": "mg", "see": 90.0, "rng": 75.0, "mt": 0.08, "pen": 32.0, "dmg": 2.6, "sp": 0.035, "tr": 1.5},
}
const SHAKE := 0.25              # 車速每秒 1 公尺，散布多幾倍（跑在鐵軌接縫上，砲座一直在晃）
const KICK := 0.5                # 後座最多讓車身晃多少（車輪卡在鐵軌上，不會像輪車那樣整台後仰）

## 把規格裝到車廂上。要在交給 EnemyAI 之前呼叫（它會抄一份參考）
static func fit(u: Unit) -> void:
	var s: Dictionary = (SPEC.get(str(u.data.get("sub", "")), {}) as Dictionary).duplicate()
	if s.is_empty():
		return
	s["P"] = []
	for k: String in ["tur", "gun"]:
		if u.parts.has(k):
			var p: Part = u.parts[k]
			(s.P as Array).append([k, p.label, p.max_hp, p.armor, k])
	s["steady"] = s.sp               # 停著時的散布
	u.data["sp"] = s

## 每幀：照車速調整散布，雙管的輪流開火
static func step(u: Unit, b: EnemyAI.Brain, speed: float) -> void:
	b.spec["sp"] = float(b.spec.get("steady", 0.03)) * (1.0 + SHAKE * absf(speed))
	u.recoil = minf(u.recoil, KICK)
	var twin: Variant = u.data.get("muzQ")
	if twin is Array and not (twin as Array).is_empty():
		b.muzzle = u.get_node_or_null(twin[b.shots % (twin as Array).size()]) as Node3D

## 砲塔或砲管被打掉，這節車廂就沒有用了（車頭不算：機槍沒了照樣拉車）
static func spent(u: Unit) -> bool:
	return not RailTraffic.is_loco(u) and ["tur", "gun"].any(func(k: String) -> bool: return u.parts.has(k) and not (u.parts[k] as Part).alive)
