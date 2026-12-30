class_name Allies
## 盟軍的車輛與飛機：每一個部位是自己的模型（tools/blender/ 的 sherman.py、churchill.py、spitfire.py、balloon.py、convoy.py），
## 這裡記它們怎麼組起來。遊戲和工作台都讀這一份。

## 名稱 → [部位鑰匙, 檔名（assets/allies/）, 掛在哪個部位上, 原點在那個部位上的位置]；第一個是本體，上層要寫在前面
## 涉水筒還裝著的時候，砲塔要固定朝前，往後轉會撞到。拆掉之後左右不限
const KITS := {
	"sherman": [["hull", "sherman_hull", "", Vector3.ZERO], ["eng", "sherman_eng", "hull", Vector3.ZERO], ["trkL", "sherman_trkL", "hull", Vector3.ZERO], ["trkR", "sherman_trkR", "hull", Vector3.ZERO],
		["trunk", "sherman_trunk", "eng", Vector3.ZERO], ["tur", "sherman_tur", "hull", Vector3(0, 1.95, 0)], ["gun", "sherman_gun", "tur", Vector3(0, 0.285, 0.7)],
		["mg", "sherman_mg", "tur", Vector3.ZERO], ["hatch", "sherman_hatch", "tur", Vector3.ZERO], ["crew", "sherman_crew", "hatch", Vector3.ZERO]],
	"churchill": [["hull", "churchill_hull", "", Vector3.ZERO], ["eng", "churchill_eng", "hull", Vector3.ZERO], ["trkL", "churchill_trkL", "hull", Vector3.ZERO], ["trkR", "churchill_trkR", "hull", Vector3.ZERO],
		["trunk", "churchill_trunk", "eng", Vector3.ZERO], ["mg", "churchill_mg", "hull", Vector3(0.31, 1.33, 2.1)], ["tur", "churchill_tur", "hull", Vector3(0, 1.68, 0.18)], ["gun", "churchill_gun", "tur", Vector3(0, 0.36, 0.78)],
		["hatch", "churchill_hatch", "tur", Vector3.ZERO]],      # 艙門打開的樣子是 churchill_hatch_open，原點相同，直接換
	"spitfire": [["hull", "spitfire_hull", "", Vector3.ZERO], ["eng", "spitfire_eng", "hull", Vector3.ZERO], ["prop", "spitfire_prop", "eng", Vector3(0, 0, 2.24)],
		["wingL", "spitfire_wingL", "hull", Vector3.ZERO], ["wingR", "spitfire_wingR", "hull", Vector3.ZERO], ["tail", "spitfire_tail", "hull", Vector3.ZERO],
		["glass", "spitfire_glass", "hull", Vector3.ZERO]],     # 玻璃單獨一件（框留在機身），畫成鏤空網點就看得到座艙裡面
	"balloon": [["hull", "balloon", "", Vector3.ZERO], ["rig", "balloon_rig", "hull", Vector3.ZERO]],      # 原點是吊繩收攏的繫點，纜繩從這裡往下畫
}
const LIFT := {"sherman": 25.0, "churchill": 20.0}        # 主砲最多抬高幾度（史實）
## 主砲最多往下幾度：[離正前方幾度以內, 幾度]。再低砲管會碰到翹起的履帶、引擎蓋或車尾掛的東西
const DROP := {"sherman": [[180.0, 10.0]], "churchill": [[15.0, 12.0], [40.0, 10.0], [130.0, 12.0], [180.0, 5.0]]}
const PART := {"hull": "車體", "eng": "引擎", "trkL": "左履帶", "trkR": "右履帶", "tur": "砲塔", "gun": "主砲", "mg": "機槍", "hatch": "車長艙門", "crew": "車長", "trunk": "涉水筒",
	"wingL": "左主翼", "wingR": "右主翼", "tail": "機尾", "prop": "螺旋槳", "glass": "座艙罩", "rig": "吊繩"}
const NAMES := {"sherman": "雪曼 M4A1 戰車", "churchill": "邱吉爾 Mk VII 步兵戰車", "spitfire": "噴火戰鬥機 Mk IX", "balloon": "防空氣球"}

static func mesh(file: String) -> ArrayMesh:
	return load("res://assets/allies/%s.res" % file)

## 飛機的發動機艙不叫引擎（百科和工作台顯示用）
static func part_name(kit: String, key: String) -> String:
	if kit == "spitfire" and key == "hull":
		return "機身"
	if kit == "balloon" and key == "hull":
		return "氣球"
	return PART[key]

## 組成一台：回傳部位鑰匙 → 模型節點。skip 裡的部位不裝（例如上岸拆掉涉水筒）
static func build(kit: String, parent: Node3D, material: Material, ident: Material, skip := []) -> Dictionary:
	var out := {}
	for p: Array in KITS[kit]:
		if skip.has(p[0]) or skip.has(p[2]):
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh(p[1])
		mi.position = p[3]
		(out.get(p[2], parent) as Node3D).add_child(mi)
		Gfx.dress(mi, material, ident)
		out[p[0]] = mi
	return out
