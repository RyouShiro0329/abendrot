class_name GameMap
extends Node3D
## 一張作戰地圖：地面、場景物件、草叢，以及敵方的小隊編成。資料在 assets/maps/<代號>/，由 tools/import_map.gd 產生。
## 也負責場景物件的查詢：附近有哪些物件（擋路用）、命中外形（砲彈用）、移除被打壞的物件。小隊行為、任務在之後的階段接上。

var key := ""
var info := {}                   # map.json：地圖名稱、登陸點 dz、任務 ms、標示 labels、小隊 patrols…
var terrain_data: TerrainData
var terrain := Terrain.new()
var grass := Grass.new()
var props: Array[Node3D] = []    # 每個場景物件的根節點（被打壞的會變成 null）
var prop_info: Array = []        # 和 props 同序：{kind 種類, r 半徑, hp 耐久（沒有＝打不壞）, col 碎屑顏色, x, z, seg 線段 [ax, az, bx, bz]}

const CELL := 18.0               # 查詢用的格子大小
var _grid := {}                  # 格子 → 這一格裡的物件序號
var _has_body := PackedByteArray()

func build(map_key: String) -> void:
	key = map_key
	var dir := "res://assets/maps/%s/" % key
	info = JSON.parse_string(FileAccess.get_file_as_string(dir + "map.json"))
	terrain_data = load(dir + "terrain.res")
	MapGeo.setup(info, terrain_data)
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
			var info: Dictionary = p.get_meta("prop")
			_grid_add(props.size(), info)
			props.append(p)
			prop_info.append(info)
	_has_body.resize(props.size())
	add_child(grass)
	grass.build(terrain_data)

func _cell(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / CELL), floori(z / CELL))

func _grid_add(i: int, info: Dictionary) -> void:
	var c := _cell(info.x, info.z)
	if not _grid.has(c):
		_grid[c] = PackedInt32Array()
	_grid[c].append(i)

## 開戰後才擺上去的障礙物（擱淺的登陸艇）。info 的格式同 prop_info；節點已經在場景裡
func add_prop(node: Node3D, info: Dictionary) -> void:
	_grid_add(props.size(), info)
	props.append(node)
	prop_info.append(info)
	_has_body.append(0)

## 附近的物件序號（所在格子與周圍 radius 格）
func props_near(x: float, z: float, radius := 1) -> PackedInt32Array:
	var out := PackedInt32Array()
	var c := _cell(x, z)
	for dj in range(-radius, radius + 1):
		for di in range(-radius, radius + 1):
			var k := Vector2i(c.x + di, c.y + dj)
			if _grid.has(k):
				out.append_array(_grid[k])
	return out

## 幫附近的物件建好命中外形（砲彈才打得到）。一次最多建 budget 個，免得卡一下；持續呼叫就會陸續建完
func ensure_bodies(x: float, z: float, budget := 24) -> void:
	for i in props_near(x, z, 7):
		if _has_body[i] != 0 or props[i] == null:
			continue
		_has_body[i] = 1
		var p := props[i]
		var meshes: Array = p.find_children("*", "MeshInstance3D", true, false)
		if p is MeshInstance3D:
			meshes.append(p)
		for mi: MeshInstance3D in meshes:
			if mi.name == "Ident" or mi.mesh == null:
				continue
			var body := StaticBody3D.new()
			body.collision_layer = Gfx.HIT_PROP
			body.collision_mask = 0
			body.set_meta("prop", i)
			var cs := CollisionShape3D.new()
			cs.shape = mi.mesh.create_trimesh_shape()
			body.add_child(cs)
			mi.add_child(body)
		budget -= 1
		if budget <= 0:
			return

## 拿掉一個物件（被打壞）。回傳它的節點，呼叫的人決定要刪掉還是當成飛出去的殘骸
func take_prop(i: int) -> Node3D:
	var p := props[i]
	props[i] = null
	var c := _cell(prop_info[i].x, prop_info[i].z)
	if _grid.has(c):
		var a: PackedInt32Array = _grid[c]
		var at := a.find(i)
		if at >= 0:
			a.remove_at(at)
			_grid[c] = a
	return p

## 這次出擊的敵方編成：照地圖的小隊資料（patrols）排出每台單位，可選的小隊（opt）照機率決定出不出場。
## 回傳每台 {id 單位序號, gi 小隊序號, grp 小隊名, slot 隊內序號, x, z（隊伍基準點或指定位置）, placed 是否為指定位置, yaw（沒指定是 NAN）}
func roster() -> Array:
	var out := []
	var patrols: Array = info.get("patrols", [])
	for gi in patrols.size():
		var g: Dictionary = patrols[gi]
		if g.has("opt") and randf() >= float(g.opt) and not DevArgs.has("allopt"):   # 開發用：--allopt 機率出場的小隊全部出場
			continue
		var ids: Array = g.get("t", [])
		for j in ids.size():
			var e := {id = int(ids[j]), gi = gi, grp = str(g.get("n", "")), slot = j, yaw = NAN}
			if g.has("p"):
				e.x = float(g.p[j][0]); e.z = float(g.p[j][1]); e.placed = true
			else:
				e.x = float(g.r[0][0]); e.z = float(g.r[0][1]); e.placed = false
			if g.has("y"):
				e.yaw = float(g.y[j])
			out.append(e)
	return out

## 登陸點（第幾個）的位置與面向（面向地圖中心）
func drop_zone(i: int) -> Dictionary:
	var p: Array = info.dz[i].p
	return {x = float(p[0]), z = float(p[1]), yaw = atan2(-float(p[0]), -float(p[1]))}
