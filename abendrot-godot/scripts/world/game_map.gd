class_name GameMap
extends Node3D
## 一張作戰地圖：地面、場景物件、草叢，以及敵方單位的開場位置。資料在 assets/maps/<代號>/，由 tools/import_map.gd 產生。
## 目前只負責「擺出來」；物件的碰撞與破壞、小隊行為、任務在之後的階段接上。

var key := ""
var info := {}                   # map.json：地圖名稱、登陸點 dz、任務 ms、標示 labels、小隊 patrols…
var foes: Array = []             # foes.json：開場時每台敵方單位的 {id 單位序號, x, y, z, yaw, grp 小隊名}
var terrain_data: TerrainData
var terrain := Terrain.new()
var grass: Grass
var props: Array[Node3D] = []    # 每個場景物件的根節點；資料在它的 meta "prop"（kind 種類、r 半徑、hp 耐久、col 碎屑顏色、seg 線段）

func build(map_key: String) -> void:
	key = map_key
	var dir := "res://assets/maps/%s/" % key
	info = JSON.parse_string(FileAccess.get_file_as_string(dir + "map.json"))
	foes = JSON.parse_string(FileAccess.get_file_as_string(dir + "foes.json"))
	terrain_data = load(dir + "terrain.res")
	add_child(terrain)
	terrain.build(terrain_data)
	Gfx.terrain = terrain
	var surface := Gfx.surface_material([0, 0, 0, 0, 0, 0, 0, 0])   # 場景物件的顏色都直接存在頂點上，用不到色票
	for f in DirAccess.get_files_at(dir):
		f = f.trim_suffix(".remap")
		if not (f.begins_with("props_") and f.ends_with(".scn")):
			continue
		var part: Node3D = load(dir + f).instantiate()
		add_child(part)
		for p: Node3D in part.get_children():
			var ident := Gfx.ident_material(Gfx.next_obj(), 0.0)
			if p is MeshInstance3D:
				Gfx.dress(p, surface, ident)
			for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
				Gfx.dress(mi, surface, ident)
			props.append(p)
	if ResourceLoader.exists(dir + "grass.res"):
		grass = Grass.new()
		add_child(grass)
		grass.build(load(dir + "grass.res"), terrain_data)

## 登陸點（第幾個）的位置與面向（面向地圖中心）
func drop_zone(i: int) -> Dictionary:
	var p: Array = info.dz[i].p
	return {x = float(p[0]), z = float(p[1]), yaw = atan2(-float(p[0]), -float(p[1]))}
