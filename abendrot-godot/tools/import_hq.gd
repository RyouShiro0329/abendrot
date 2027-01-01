# 把 tools/blender/hq.py 轉出的前進基地（data/hq/）存成 assets/maps/hq.scn。
# 用法：blender --background --factory-startup --python abendrot-godot/tools/blender/hq.py
#       godot --headless --path abendrot-godot -s tools/import_hq.gd
# 遠處停著的雪曼、農舍是遊戲裡現成的模型，在這裡併進同一個網格；樹籬與樹重複很多次，位置另外存，進遊戲用 MultiMesh 畫。舊場景是 assets/maps/hq_old.scn（--oldhq）。
extends SceneTree

const PAL := [0x62674a, 0x4b503a, 0x7a7d5b, 0x8a8c80, 0x5a5852, 0x26282a, 0xd8d2bd, 0x6e5a3e]
## 停著的雪曼：位置、面向；沒有後行李箱那一件，砲塔轉一點
const TANK := {"at": Vector3(-26.2, 0, -2.6), "yaw": 1.15, "turret": 0.12}
const OBJ_TANK := 209
const OBJ_HOUSE := 210             # 房子與單獨的樹一個一個編，接著往上
const FEW := 3                     # 同一種只有這麼幾棵就直接併進遠景，少畫幾次
const OBJ_PLANT := 50              # 樹籬與樹：一種一個編號

var _custom := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT

func _initialize() -> void:
	await process_frame
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/hq/hq.json"))
	var root := Node3D.new()
	root.name = "Base"
	for k in ["hook", "sock", "weld"]:
		root.set_meta(k, Vector3(data[k][0], data[k][1], data[k][2]))
	root.set_meta("weld_yaw", float(data.weld_yaw))
	var count := {}
	for q: Array in data.plants:
		count[q[0]] = count.get(q[0], 0) + 1
	var total := 0
	for name in ["near", "yard", "far", "hook", "sock", "beacon"]:
		var m := MeshIO.mesh(FileAccess.get_file_as_bytes("res://data/hq/%s.bin" % name), 0, true)
		var all := m.surface_get_arrays(0)
		if name == "yard":
			var base := Transform3D(Basis(Vector3.UP, TANK.yaw), TANK.at)
			for p: Array in Allies.KITS.sherman:
				if p[0] == "trunk":
					continue
				var t := base
				if p[0] in ["tur", "gun", "mg", "hatch"]:
					t *= Transform3D(Basis(Vector3.UP, TANK.turret), Allies.place("sherman", "tur"))
					t *= Transform3D(Basis.IDENTITY, Allies.place("sherman", p[0]) - Allies.place("sherman", "tur"))
				_absorb(all, load("res://assets/allies/%s.res" % p[1]), t, OBJ_TANK)
		if name == "far":
			var n := 0
			for q: Array in data.plants:
				if (q[0] as String).begins_with("houses/") or count[q[0]] <= FEW:
					_absorb(all, load("res://assets/%s.res" % q[0]), _spot(q), OBJ_HOUSE + n)
					n += 1
		var mi := MeshInstance3D.new()
		mi.name = (name as String).capitalize()
		mi.mesh = _mesh(all)
		total += (all[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		_put(root, mi)
	var kinds := {}
	for q: Array in data.plants:
		if (q[0] as String).begins_with("flora/") and count[q[0]] > FEW:
			kinds.get_or_add(q[0], []).append(_spot(q))
	var n := 0
	for k: String in kinds:
		var all := []
		all.resize(Mesh.ARRAY_MAX)
		_absorb(all, load("res://assets/%s.res" % k), Transform3D.IDENTITY, OBJ_PLANT + n)
		var mi := MeshInstance3D.new()
		mi.name = "Plant_" + k.get_file()
		mi.mesh = _mesh(all)
		mi.set_meta("spots", kinds[k])      # 位置另外存：沒有畫面的引擎存不下 MultiMesh 的內容，進遊戲才組（ui/hangar_base.gd）
		_put(root, mi)
		total += (all[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 * kinds[k].size()
		n += 1
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, "res://assets/maps/hq.scn", ResourceSaver.FLAG_COMPRESS)
	print("前進基地 ", total, " 面，", root.get_child_count(), " 個模型，", FileAccess.get_file_as_bytes("res://assets/maps/hq.scn").size() / 1024, " KB")
	quit()

func _put(root: Node3D, n: Node3D) -> void:
	root.add_child(n)
	n.owner = root

func _spot(q: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, q[4]).scaled(Vector3.ONE * float(q[5])), Vector3(q[1], q[2], q[3]))

func _mesh(all: Array) -> ArrayMesh:
	all[Mesh.ARRAY_TANGENT] = null      # 讀出來時引擎會自己補切線，用不到
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all, [], {}, _custom)
	return m

## 把一個現成的模型搬進來：位置照 t、物件編號改成 obj、用色票的地方換成顏色
func _absorb(all: Array, m: Mesh, t: Transform3D, obj: int) -> void:
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var base: int = (all[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() if all[Mesh.ARRAY_VERTEX] != null else 0
		var vs: PackedVector3Array = t * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var turn := t.basis.orthonormalized()
		for i in ns.size():
			ns[i] = turn * ns[i]
		var info: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
		var cols := PackedColorArray()
		if a[Mesh.ARRAY_COLOR] != null:
			cols = a[Mesh.ARRAY_COLOR]
		cols.resize(vs.size())
		for i in vs.size():
			var key := roundi(info[i * 4] * 255.0)
			if key < 8:
				var c := Color.hex(int(PAL[key]) << 8 | 255) * (0.42 + 0.58 * info[i * 4 + 3])
				cols[i] = Color(c, 1.0)
			info[i * 4] = (15 + obj) / 255.0
		var idx := PackedInt32Array()
		if a[Mesh.ARRAY_INDEX] != null:
			idx = a[Mesh.ARRAY_INDEX]
		else:
			idx = PackedInt32Array(range(vs.size()))
		for i in idx.size():
			idx[i] += base
		for e: Array in [[Mesh.ARRAY_VERTEX, vs], [Mesh.ARRAY_NORMAL, ns], [Mesh.ARRAY_CUSTOM0, info], [Mesh.ARRAY_COLOR, cols], [Mesh.ARRAY_INDEX, idx]]:
			if all[e[0]] == null:
				all[e[0]] = e[1]
			else:
				var whole: Variant = all[e[0]]
				whole.append_array(e[1])
				all[e[0]] = whole
