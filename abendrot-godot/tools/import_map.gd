# 一次性轉檔：把 tools/bake_map.mjs 產生的 data/map/<代號>/ 轉成 Godot 原生資源，放到 res://assets/maps/<代號>/
#   terrain.res        地面資料（高度格點、底圖、通行資料）
#   props_<分區>.scn   場景物件，依分區分檔（單一檔案太大）
#   grass.res          草叢
#   map.json           地圖資料：小隊編成、任務、登陸點、標示（原樣複製）
# 用法：godot --headless --path abendrot-godot -s tools/import_map.gd [-- 地圖代號]
extends SceneTree

var KEY := "l1n"                # 地圖代號；用法後面加 -- 代號 可以換（例如新圖 brv）
# 分區（和舊版 L1.REG 相同）：[x0, z0, x1, z1]
const REGIONS := {"beach": [-250, -750, 250, -250], "boc": [-500, -250, 0, 250], "val": [0, -250, 500, 250], "air": [-500, 250, 0, 750], "core": [0, 250, 500, 750]}

var _src := ""
var _dst := ""
var _terrain_data: TerrainData
var _flora := {}                 # 植被模型（assets/flora/，由 tools/import_flora.gd 產生）

# 舊版的樹與樹籬是用二十面體球拼的；這裡換成 Blender 做的模型。舊版沒有記樹種，用顏色、耐久與原本模型的高度分。
const LEAF_COL := 0x55693a
const BUSH_COL := 0x4d5f34
const STONE_COLS := [0xb8ae98, 0xa99f88, 0xc2b8a0, 0xb0a48a]

func _init() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		KEY = OS.get_cmdline_user_args()[0]
	_src = "res://data/map/%s/" % KEY
	_dst = "res://assets/maps/%s/" % KEY
	DirAccess.make_dir_recursive_absolute(_dst)
	_terrain()
	_props()
	_grass()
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
	d.ground_origin = Vector2(-float(info.get("hx", 500)), -float(info.get("half", 750)))     # 底圖左上角＝地圖的西南角
	d.ground_size = Vector2(w * 2.0, h * 2.0)
	if FileAccess.file_exists(_src + "field.bin"):       # 田界與犁溝方向（tools/map/build_map.py）
		var qb := FileAccess.get_file_as_bytes(_src + "field.bin")
		d.field = Image.create_from_data(qb.decode_u32(0), qb.decode_u32(4), false, Image.FORMAT_RG8, qb.slice(8))
	for b: Array in (info.get("geo", {}) as Dictionary).get("bridges", []):      # 橋面（tools/map/build_map.py）
		d.decks.append_array(PackedFloat32Array(b))
	if FileAccess.file_exists(_src + "shore.bin"):       # 低潮線（tools/map/build_map.py）
		d.shore = FileAccess.get_file_as_bytes(_src + "shore.bin").to_float32_array()
	else:                                                # 舊圖沒有這個檔：照舊版的公式算
		d.shore.resize(int(d.ground_size.x))
		for i in d.shore.size():
			d.shore[i] = -665.0 + 7.0 * sin((d.ground_origin.x + i + 0.5) * 0.021 + 0.4)
	d.masks = FileAccess.get_file_as_bytes(_src + "masks.bin").slice(8)
	if FileAccess.file_exists(_src + "paint.bin"):       # 地面細圖（tools/bake_ground.mjs）
		var pb := FileAccess.get_file_as_bytes(_src + "paint.bin")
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

## 樹、灌木、樹籬換成新模型；不是植被的回傳 null（照舊版的模型）
func _flora_node(e: Dictionary, bin: PackedByteArray, i: int) -> Node3D:
	var kind := str(e.kind)
	var col := int(e.col)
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
	if e.has("model"):                                # 新圖的物件：直接指定模型（assets/ 底下的路徑，不含副檔名），位置貼地
		var m := _plant(str(e.model), Vector3(e.x, h0 + float(e.get("dy", 0.0)), e.z), float(e.get("yaw", 0.0)), Vector3.ONE * float(e.get("s", 1.0)))
		if e.has("tilt"):                             # 順著地面的坡度傾斜（木樁、刺蝟這類插在地上的東西）
			var n := Vector3(_terrain_data.height(e.x - 1.0, e.z) - _terrain_data.height(e.x + 1.0, e.z), 2.0, _terrain_data.height(e.x, e.z - 1.0) - _terrain_data.height(e.x, e.z + 1.0)).normalized()
			m.quaternion = Quaternion(Vector3.UP, n) * Quaternion(Vector3.UP, float(e.get("yaw", 0.0)))
		return m
	if kind == "tree" and col == BUSH_COL:
		return _plant("bush_a" if _hash(i, 3) < 0.5 else "bush_b", Vector3(e.x, h0, e.z), _hash(i, 4) * TAU, Vector3.ONE * (0.9 + 0.4 * _hash(i, 5)))
	if kind == "tree" and col == LEAF_COL:
		var top := MeshIO.mesh(bin, int(e.geo[0]), true).get_aabb().end.y   # 舊模型的高度：白楊最高、蘋果樹最矮
		var s := 0.92 + 0.2 * _hash(i, 5)
		var name: String = ("poplar_a" if _hash(i, 3) < 0.5 else "poplar_b") if top > 9.0 else ("apple_a" if _hash(i, 3) < 0.5 else "apple_b") if top < 4.8 else ["oak_a", "oak_b", "oak_c"][int(_hash(i, 3) * 3.0)]
		return _plant(name, Vector3(e.x, h0, e.z), _hash(i, 4) * TAU, Vector3(s, 0.94 + 0.16 * _hash(i, 6), s))
	if kind == "solid" and not e.has("hp") and col in STONE_COLS and float(e.r) >= 3.6 and e.has("geo"):   # 舊圖的房子（方塊拼的，主人 2026-12-21：屋頂和破洞很怪）換成新的房屋模型
		var box: AABB = MeshIO.mesh(bin, int(e.geo[0]), true).get_aabb()         # 舊模型的方向已經算進頂點裡，所以用外框的長寬判斷朝向
		var wide := box.size.x >= box.size.z
		var long_side := maxf(box.size.x, box.size.z)
		var name: String = "houses/longhouse" if long_side > 13.0 else (["houses/house_a", "houses/house_b"][int(_hash(i, 3) * 2.0)] if box.size.y > 7.5 else ["houses/cottage_a", "houses/cottage_b"][int(_hash(i, 3) * 2.0)])
		var deep := name == "houses/house_a"                                      # 這一款是深度比寬度長
		var yaw := (0.0 if wide != deep else PI * 0.5) + (PI if _hash(i, 4) < 0.5 else 0.0)
		return _plant(name, Vector3(e.x, h0, e.z), yaw, Vector3.ONE * clampf(long_side / (15.0 if name == "houses/longhouse" else 9.0), 0.9, 1.25))
	if kind == "solid" and col == LEAF_COL and e.has("hp"):          # 一叢四棵的橡樹（森林、林帶）
		var n := Node3D.new()
		n.position = Vector3(e.x, h0, e.z)
		for k in 4:
			var o := Vector2(_hash(i, 10 + k) - 0.5, _hash(i, 20 + k) - 0.5) * 9.0
			var s := 0.85 + 0.4 * _hash(i, 30 + k)
			n.add_child(_plant(["oak_a", "oak_b", "oak_c"][int(_hash(i, 40 + k) * 3.0)], Vector3(o.x, _terrain_data.height(e.x + o.x, e.z + o.y) - h0, o.y), _hash(i, 50 + k) * TAU, Vector3.ONE * s))
		return n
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
		var n := _flora_node(e, bin, i)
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
