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
var prop_info: Array = []        # 和 props 同序：{kind 種類, r 半徑, hp 耐久（沒有＝打不壞）, col 碎屑顏色, x, z, seg 線段 [ax, az, bx, bz], shapes 建築的擋路外形}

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
	var bare := Gfx.ident_material(0, 0.0)                           # 編號和地面一樣（0）：不描邊
	for f in DirAccess.get_files_at(dir):
		f = f.trim_suffix(".remap")
		if not (f.begins_with("props_") and f.ends_with(".scn")):
			continue
		var part: Node3D = load(dir + f).instantiate()
		add_child(part)
		for p: Node3D in part.get_children():
			var ident := bare if p.get_meta("prop").has("bare") else Gfx.ident_material(Gfx.next_obj(), 0.0)
			var parts := p.find_children("*", "MeshInstance3D", true, false)      # 先列好再穿：穿了會多出編號分身，不能連分身也再穿一次（以前這樣每個物件多畫一次）
			if p is MeshInstance3D:
				parts.append(p)
			for mi: MeshInstance3D in parts:
				Gfx.dress(mi, surface, ident)
			var info: Dictionary = p.get_meta("prop")
			_grid_add(props.size(), info)
			_outline(p, info)
			props.append(p)
			prop_info.append(info)
	_has_body.resize(props.size())
	for p in props:
		if p is MeshInstance3D and (p as MeshInstance3D).mesh:
			_shape((p as MeshInstance3D).mesh)
			if (p.get_meta("prop") as Dictionary).kind == "tree":
				TreeFall.points((p as MeshInstance3D).mesh)
				TreeFall.warm((p as MeshInstance3D).mesh)
			Masonry.warm((p as MeshInstance3D).mesh)
	add_child(grass)
	grass.build(terrain_data)

func _cell(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / CELL), floori(z / CELL))

func _grid_add(i: int, info: Dictionary) -> void:
	var c := _cell(info.x, info.z)
	if not _grid.has(c):
		_grid[c] = PackedInt32Array()
	_grid[c].append(i)

## 建築（撞不開、半徑 BUILDING 公尺以上）照實際的外形擋路，其他東西當成圓的（battle/mover.gd）。shapes 的寫法見 world/footprint.gd，reach＝離原點最遠伸到幾公尺。
## 資料裡已經有 box 的（垮掉以後的瓦礫堆，fx/collapse.gd）就擋那個範圍
const BUILDING := 3.5

func _outline(node: Node3D, info: Dictionary) -> void:
	if info.kind != "solid" or float(info.r) < BUILDING or not node is MeshInstance3D or (node as MeshInstance3D).mesh == null:
		return
	info.shapes = Footprint.box(info.box) if info.has("box") else Footprint.of_prop((node as MeshInstance3D).mesh)
	info.reach = Footprint.reach(info.shapes)

## 開戰後才擺上去的障礙物（擱淺的登陸艇、垮掉的房子）。info 的格式同 prop_info，會加上 late；節點已經在場景裡
func add_prop(node: Node3D, info: Dictionary) -> void:
	_grid_add(props.size(), info)
	_outline(node, info)
	info.late = true
	props.append(node)
	prop_info.append(info)
	_has_body.append(1 if info.has("bodied") else 0)      # bodied＝命中外形自己帶著
	_line_ready.clear()

## 會動的物件（友軍戰車）換位置了
func move_prop(i: int, x: float, z: float) -> void:
	var info: Dictionary = prop_info[i]
	var was := _cell(info.x, info.z)
	info.x = x
	info.z = z
	if _cell(x, z) == was:
		return
	var a: PackedInt32Array = _grid[was]
	a.remove_at(a.find(i))
	_grid[was] = a
	_grid_add(i, info)

## 這個物件的樣子變了（建築垮成瓦礫）：命中外形換成 hulls，擋路外形換成 shapes
func reshape(i: int, hulls: Array[Shape3D], shapes: Array) -> void:
	prop_info[i]["hull"] = hulls
	if not shapes.is_empty():
		prop_info[i].shapes = shapes
		prop_info[i].heap = true             # 細長條：推法不同（Footprint.push_heap）
		prop_info[i].reach = Footprint.reach(shapes)
	for body in props[i].find_children("*", "StaticBody3D", true, false):
		body.queue_free()
	_has_body[i] = 0
	_line_ready.clear()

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
		_make_body(i)
		budget -= 1
		if budget <= 0:
			return

## 幫 a 到 b 這條線經過的物件建好命中外形。座機周圍 7 格是平常就建好的，再遠的地方只在有砲彈飛過、有人要看過去時才建。
## 所有呼叫加起來一幀最多建 LINE_BUDGET 個：沒建完的下一幀接著建（砲彈會提早問前面 LOOK_AHEAD 公尺，飛到以前就建好了）
const LINE_BUDGET := 30
const LOOK_AHEAD := 36.0
var _line_ready := {}            # 這一格與周圍八格都建好了
var _line_left := 0
var _line_frame := -1

func ensure_line(a: Vector3, b: Vector3) -> void:
	var length := Vector2(b.x - a.x, b.z - a.z).length()
	var steps := ceili(length / CELL)
	for k in steps + 1:
		var q := a.lerp(b, float(k) / maxi(1, steps))
		var c := _cell(q.x, q.z)
		if _line_ready.has(c):
			continue
		if _line_frame != Engine.get_process_frames():
			_line_frame = Engine.get_process_frames()
			_line_left = LINE_BUDGET
		for i in props_near(q.x, q.z):
			if _has_body[i] != 0 or props[i] == null:
				continue
			if _line_left <= 0:
				return
			_make_body(i)
			_line_left -= 1
		_line_ready[c] = true

## 同一種網格共用一份命中外形：全圖四千多個物件只有九十幾種網格，各建各的一個要 1 毫秒，一次建一批就會頓一下。載入地圖時先全部算好
static var _shapes := {}         # 整個遊戲期間留著：選單畫面先備好（battle/muster.gd），第二次出擊也不必重算

static func _shape(mesh: Mesh) -> Shape3D:
	if not _shapes.has(mesh):
		_shapes[mesh] = mesh.create_trimesh_shape()
	return _shapes[mesh]

func _make_body(i: int) -> void:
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
		for s: Shape3D in (prop_info[i].hull if mi == p and prop_info[i].has("hull") else [_shape(mi.mesh)]):
			var cs := CollisionShape3D.new()
			cs.shape = s
			body.add_child(cs)
		mi.add_child(body)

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
