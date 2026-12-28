# 地圖匯入：把 tools/map/build_map.py 產生的 data/map/<代號>/ 轉成 Godot 原生資源，放到 res://assets/maps/<代號>/
#   terrain.res        地面資料（高度格點、底圖、通行資料）
#   props_<分區>.scn   場景物件，依分區分檔（單一檔案太大）
#   map.json           地圖資料：小隊編成、任務、登陸點、標示（原樣複製）
# 用法：godot --headless --path abendrot-godot -s tools/import_map.gd [-- 地圖代號]
extends SceneTree

var KEY := Game.MAP             # 地圖代號；用法後面加 -- 代號 可以換
# 物件分成五個檔（單一檔案太大），照位置分：[x0, z0, x1, z1]
const REGIONS := {"beach": [-250, -750, 250, -250], "boc": [-500, -250, 0, 250], "val": [0, -250, 500, 250], "air": [-500, 250, 0, 750], "core": [0, 250, 500, 750]}

var _src := ""
var _dst := ""
var _terrain_data: TerrainData
var _flora := {}                 # 植被模型（assets/flora/，由 tools/import_flora.gd 產生）

func _init() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		KEY = OS.get_cmdline_user_args()[0]
	_src = "res://data/map/%s/" % KEY
	_dst = "res://assets/maps/%s/" % KEY
	DirAccess.make_dir_recursive_absolute(_dst)
	_terrain()
	_props()
	DirAccess.copy_absolute(_src + "map.json", _dst + "map.json")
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
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_src + "map.json"))
	d.ground_origin = Vector2(-float(info.hx), -float(info.half))     # 底圖左上角＝地圖的西南角
	d.ground_size = Vector2(w * 2.0, h * 2.0)
	var qb := FileAccess.get_file_as_bytes(_src + "field.bin")       # 田界與犁溝方向
	d.field = Image.create_from_data(qb.decode_u32(0), qb.decode_u32(4), false, Image.FORMAT_RG8, qb.slice(8))
	for b: Array in info.geo.bridges:      # 橋面
		d.decks.append_array(PackedFloat32Array(b))
	d.shore = FileAccess.get_file_as_bytes(_src + "shore.bin").to_float32_array()       # 低潮線
	d.masks = FileAccess.get_file_as_bytes(_src + "masks.bin").slice(8)
	var pb := FileAccess.get_file_as_bytes(_src + "paint.bin")       # 地面細圖與距離圖
	d.paint = Image.create_from_data(pb.decode_u32(0), pb.decode_u32(4), false, Image.FORMAT_RGBA8, pb.slice(8))
	var fb := FileAccess.get_file_as_bytes(_src + "feat.bin")
	d.feat = Image.create_from_data(fb.decode_u32(0), fb.decode_u32(4), false, Image.FORMAT_RGB8, fb.slice(8))
	var mj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_src + "masks.json"))
	d.slow_names = PackedStringArray(mj.slow_names)
	_terrain_data = d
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

func _hash(i: int, k: int) -> float:
	return fposmod(sin(i * 12.9898 + k * 78.233) * 43758.5453, 1.0)

func _plant(name: String, at: Vector3, yaw: float, scale: Vector3) -> MeshInstance3D:
	if not _flora.has(name):
		_flora[name] = load("res://assets/%s.res" % (name if name.contains("/") else "flora/" + name))
	var mi := MeshInstance3D.new()
	mi.mesh = _flora[name]
	mi.position = at
	mi.rotation.y = yaw
	mi.scale = scale
	return mi

## 樹籬與指定了模型的物件；模型寫在 props.bin 裡的（鐵軌、道碴等）回傳 null
func _model_node(e: Dictionary, i: int) -> Node3D:
	var kind := str(e.kind)
	var h0 := _terrain_data.height(e.x, e.z)
	if kind == "hedge":
		var a := Vector2(e.seg[0], e.seg[1])
		var b := Vector2(e.seg[2], e.seg[3])
		var length := a.distance_to(b)
		var ha := _terrain_data.height(a.x, a.y)
		var hb := _terrain_data.height(b.x, b.y)
		var long := length > 6.0                     # 長段用 10 公尺的模型，短段（2～3 公尺）用 3 公尺的，只微調長度，灌木才不會被壓扁
		var name: String = ("hedge_oak" if _hash(i, 1) < 0.2 else ["hedge_a", "hedge_b", "hedge_c", "hedge_a", "hedge_b"][int(_hash(i, 2) * 5.0)]) if long else ["hedge_s_a", "hedge_s_b", "hedge_s_c"][int(_hash(i, 2) * 3.0)]
		var mi := _plant(name, Vector3(e.x, (ha + hb) * 0.5, e.z), atan2(b.x - a.x, b.y - a.y), Vector3(1.0, 1.0, length / (10.0 if long else 3.0)))
		mi.rotation.x = -atan2(hb - ha, length)       # 順著坡
		mi.rotation_order = EULER_ORDER_YXZ
		return mi
	if e.has("model"):                                # 直接指定模型（assets/ 底下的路徑，不含副檔名），位置貼地
		var m := _plant(str(e.model), Vector3(e.x, h0 + float(e.get("dy", 0.0)), e.z), float(e.get("yaw", 0.0)), Vector3.ONE * float(e.get("s", 1.0)))
		if e.has("tilt"):                             # 順著地面的坡度傾斜（木樁、刺蝟這類插在地上的東西）
			var n := Vector3(_terrain_data.height(e.x - 1.0, e.z) - _terrain_data.height(e.x + 1.0, e.z), 2.0, _terrain_data.height(e.x, e.z - 1.0) - _terrain_data.height(e.x, e.z + 1.0)).normalized()
			m.quaternion = Quaternion(Vector3.UP, n) * Quaternion(Vector3.UP, float(e.get("yaw", 0.0)))
		return m
	return null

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
		var n := _model_node(e, i)
		if n == null:
			n = _node(e, bin)
		n.name = "%s_%d" % [e.kind, i]
		var meta := {kind = e.kind, r = e.r, col = int(e.col), x = e.x, z = e.z}
		if e.has("hp"):
			meta.hp = e.hp
		if e.has("seg"):
			meta.seg = e.seg
		for extra: String in ["hit", "op", "name"]:      # 打掉有效果的設施（hit）、觀測所（op＝它指揮的砲兵陣地）、顯示名稱
			if e.has(extra) and str(e[extra]) != "":
				meta[extra] = e[extra]
		if e.has("bare"):      # 貼在地上、不描邊的（鐵軌）
			meta.bare = true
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
