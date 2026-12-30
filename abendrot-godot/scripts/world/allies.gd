class_name Allies
## 盟軍的車輛與飛機：每一個部位是自己的模型（tools/blender/ 的 sherman.py、churchill.py、spitfire.py、balloon.py、convoy.py），
## 這裡記它們怎麼組起來。遊戲和工作台都讀這一份。

## 名稱 → [部位鑰匙, 檔名（assets/allies/）, 掛在哪個部位上, 原點在那個部位上的位置]；第一個是本體，上層要寫在前面
const KITS := {
	"spitfire": [["hull", "spitfire_hull", "", Vector3.ZERO], ["eng", "spitfire_eng", "hull", Vector3.ZERO], ["prop", "spitfire_prop", "eng", Vector3(0, 0, 2.24)],
		["wingL", "spitfire_wingL", "hull", Vector3.ZERO], ["wingR", "spitfire_wingR", "hull", Vector3.ZERO], ["tail", "spitfire_tail", "hull", Vector3.ZERO]],
	"balloon": [["hull", "balloon", "", Vector3.ZERO], ["rig", "balloon_rig", "hull", Vector3.ZERO]],      # 原點是吊繩收攏的繫點，纜繩從這裡往下畫
}
const PART := {"hull": "車體", "eng": "引擎", "trkL": "左履帶", "trkR": "右履帶", "tur": "砲塔", "gun": "主砲", "mg": "機槍", "hatch": "車長艙門", "crew": "車長", "trunk": "涉水筒",
	"wingL": "左主翼", "wingR": "右主翼", "tail": "機尾", "prop": "螺旋槳", "rig": "吊繩"}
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
