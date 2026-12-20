# 一次性轉檔：把 tools/bake_map.mjs 產生的 data/map/<代號>/ 轉成 Godot 原生資源，放到 res://assets/maps/<代號>/
#   terrain.res        地面資料（高度格點、底圖、通行資料）
#   props_<分區>.scn   場景物件，依分區分檔（單一檔案太大）
#   grass.res          草叢
#   foes.json、map.json  敵方單位開場位置與地圖其他資料（原樣複製）
# 用法：godot --headless --path abendrot-godot -s tools/import_map.gd
extends SceneTree

const KEY := "l1n"
# 分區（和舊版 L1.REG 相同）：[x0, z0, x1, z1]
const REGIONS := {"beach": [-250, -750, 250, -250], "boc": [-500, -250, 0, 250], "val": [0, -250, 500, 250], "air": [-500, 250, 0, 750], "core": [0, 250, 500, 750]}

var _src := "res://data/map/%s/" % KEY
var _dst := "res://assets/maps/%s/" % KEY

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(_dst)
	_terrain()
	_props()
	_grass()
	for f in ["foes.json", "map.json"]:
		DirAccess.copy_absolute(_src + f, _dst + f)
	quit()

func _terrain() -> void:
	var t := FileAccess.get_file_as_bytes(_src + "terrain.bin")
	var d := TerrainData.new()
	d.nx = t.decode_u32(0)
	d.nz = t.decode_u32(4)
	d.origin = Vector2(t.decode_float(8), t.decode_float(12))
	d.cell = Vector2(t.decode_float(16), t.decode_float(20))
	d.heights = t.slice(24).to_float32_array()
	var g := FileAccess.get_file_as_bytes(_src + "ground.bin")
	var w := g.decode_u32(0)
	var h := g.decode_u32(4)
	d.ground = Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, g.slice(8))
	d.ground_origin = Vector2(-500, -750)
	d.ground_size = Vector2(w * 2.0, h * 2.0)
	d.masks = FileAccess.get_file_as_bytes(_src + "masks.bin").slice(8)
	var mj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_src + "masks.json"))
	d.slow_names = PackedStringArray(mj.slow_names)
	ResourceSaver.save(d, _dst + "terrain.res", ResourceSaver.FLAG_COMPRESS)
	print("地面 ", d.nx, "×", d.nz, " 底圖 ", w, "×", h)

func _region(x: float, z: float) -> String:
	for k in REGIONS:
		var r: Array = REGIONS[k]
		if x >= r[0] and x < r[2] and z >= r[1] and z < r[3]:
			return k
	return "beach" if z < -250 else ("boc" if x < 0 else "val") if z < 250 else ("air" if x < 0 else "core")

func _node(e: Dictionary, bin: PackedByteArray) -> Node3D:
	var n: Node3D
	if e.has("geo"):
		var mi := MeshInstance3D.new()
		mi.mesh = MeshIO.mesh(bin, int(e.geo[0]), true)
		if e.has("noshadow"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n = mi
	else:
		n = Node3D.new()
	n.position = Vector3(e.t[0], e.t[1], e.t[2])
	n.quaternion = Quaternion(e.q[0], e.q[1], e.q[2], e.q[3])
	if e.has("s"):
		n.scale = Vector3(e.s[0], e.s[1], e.s[2])
	n.visible = not e.has("hide")
	for k: Dictionary in e.get("kids", []):
		n.add_child(_node(k, bin))
	return n

func _own(n: Node, root: Node) -> void:
	for c in n.get_children():
		c.owner = root
		_own(c, root)

func _props() -> void:
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string(_src + "props.json"))
	var bin := FileAccess.get_file_as_bytes(_src + "props.bin")
	var roots := {}
	for k in REGIONS:
		var r := Node3D.new()
		r.name = "Scenery_" + k
		roots[k] = r
	for i in list.size():
		var e: Dictionary = list[i]
		var n := _node(e, bin)
		n.name = "%s_%d" % [e.kind, i]
		var meta := {kind = e.kind, r = e.r, col = int(e.col), x = e.x, z = e.z}
		if e.has("hp"):
			meta.hp = e.hp
		if e.has("seg"):
			meta.seg = e.seg
		if e.has("more"):
			meta.merge(e.more)
		n.set_meta("prop", meta)
		roots[_region(e.x, e.z)].add_child(n)
	for k in roots:
		var r: Node3D = roots[k]
		_own(r, r)
		var ps := PackedScene.new()
		ps.pack(r)
		ResourceSaver.save(ps, _dst + "props_%s.scn" % k, ResourceSaver.FLAG_COMPRESS)
		print("物件 ", k, " ", r.get_child_count())
		r.free()

func _grass() -> void:
	if not FileAccess.file_exists(_src + "grass.json"):
		return
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_src + "grass.json"))
	var bin := FileAccess.get_file_as_bytes(_src + "grass.bin")
	var n := int(j.count)
	var d := GrassData.new()
	d.mesh = MeshIO.mesh(bin, 0, true)
	var mats := bin.slice(int(j.geo), int(j.geo) + n * 64).to_float32_array()
	var tints := bin.slice(int(j.geo) + n * 64).to_float32_array()
	d.spots.resize(n)
	d.tints.resize(n)
	for i in n:
		d.spots[i] = Vector2(mats[i * 16 + 12], mats[i * 16 + 14])   # 開場時每叢的位置；Grass 會用它在 110 公尺的範圍裡循環
		var best := 0
		for c in Grass.COLORS.size():
			var col: Color = Grass.COLORS[c]
			if absf(col.r - tints[i * 3]) + absf(col.g - tints[i * 3 + 1]) + absf(col.b - tints[i * 3 + 2]) < 0.02:
				best = c
		d.tints[i] = best
	ResourceSaver.save(d, _dst + "grass.res", ResourceSaver.FLAG_COMPRESS)
	print("草叢 ", n)
