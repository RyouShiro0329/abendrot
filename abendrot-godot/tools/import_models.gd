# 一次性轉檔：把 tools/bake.mjs 產生的 data/ 轉成 Godot 原生資源
#   res://assets/models/<鑰匙>.res  每個 Blender 模型一個 ArrayMesh
#   res://assets/units/<名稱>.scn   每種單位一個場景（節點樹＋部位與腿部資料）
# 用法：godot --headless --path abendrot-godot -s tools/import_models.gd
extends SceneTree

const FMT := Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT

func _init() -> void:
	var n := _models()
	print("模型 ", n)
	var d := DirAccess.open("res://data/units")
	for f in d.get_files():
		if f.ends_with(".json") and not f.begins_with("_"):
			_unit(f.get_basename())
	DirAccess.copy_absolute("res://data/units/_catalog.json", "res://assets/units/catalog.json")
	quit()

func _mesh(b: PackedByteArray, off: int, with_color: bool) -> ArrayMesh:
	var nv := b.decode_u32(off)
	var ni := b.decode_u32(off + 4)
	var p := off + 8
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = b.slice(p, p + nv * 12).to_vector3_array()
	p += nv * 12
	a[Mesh.ARRAY_NORMAL] = b.slice(p, p + nv * 12).to_vector3_array()
	p += nv * 12
	a[Mesh.ARRAY_CUSTOM0] = b.slice(p, p + nv * 4)
	p += nv * 4
	if with_color:
		a[Mesh.ARRAY_COLOR] = b.slice(p, p + nv * 16).to_color_array()
		p += nv * 16
	if ni > 0:
		a[Mesh.ARRAY_INDEX] = b.slice(p, p + ni * 4).to_int32_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, FMT)
	return m

## 只取三角形的頂點位置（命中外形用）
func _faces(b: PackedByteArray, off: int) -> PackedVector3Array:
	var nv := b.decode_u32(off)
	var ni := b.decode_u32(off + 4)
	var verts := b.slice(off + 8, off + 8 + nv * 12).to_vector3_array()
	if ni == 0:
		return verts
	var idx := b.slice(off + 8 + nv * 44, off + 8 + nv * 44 + ni * 4).to_int32_array()
	var out := PackedVector3Array()
	out.resize(ni)
	for i in ni:
		out[i] = verts[idx[i]]
	return out

func _models() -> int:
	var b := FileAccess.get_file_as_bytes("res://data/models.bin")
	var n := b.decode_u32(4)
	var w := 8
	for i in n:
		var kl := b.decode_u8(w)
		var key := b.slice(w + 1, w + 1 + kl).get_string_from_utf8()
		w += 1 + kl
		var off := b.decode_u32(w)
		w += 8
		ResourceSaver.save(_mesh(b, off, false), "res://assets/models/%s.res" % key, ResourceSaver.FLAG_COMPRESS)
	return n

# 把資料裡的 {"$n":編號} 換成節點路徑，三個數字的陣列換成 Vector3
func _fix(v: Variant, paths: Array) -> Variant:
	if v is Dictionary:
		if v.has("$n"):
			return paths[int(v["$n"])]
		var o := {}
		for k in v:
			o[k] = _fix(v[k], paths)
		return o
	if v is Array:
		if v.size() == 3 and v[0] is float and v[1] is float and v[2] is float:
			return Vector3(v[0], v[1], v[2])
		return v.map(func(x): return _fix(x, paths))
	return v

func _names(v: Variant, pre: String, names: Dictionary) -> void:
	if v is Dictionary:
		if v.has("$n"):
			var i := int(v["$n"])
			if not names.has(i):
				names[i] = pre
			return
		for k in v:
			_names(v[k], k if pre == "" else pre + "_" + k, names)
	elif v is Array:
		for i in v.size():
			_names(v[i], pre + str(i), names)

func _unit(name: String) -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/units/%s.json" % name))
	var bin := FileAccess.get_file_as_bytes("res://data/units/%s.bin" % name)
	var names := {}
	_names(j.data, "", names)
	var root := Node3D.new()
	root.name = name
	root.set_script(load("res://scripts/units/unit.gd"))
	var nodes: Array[Node3D] = []
	var paths := []
	for i in j.nodes.size():
		var d: Dictionary = j.nodes[i]
		var n: Node3D
		if d.has("bl") or d.has("geo"):
			var mi := MeshInstance3D.new()
			if d.has("bl"):
				mi.mesh = load("res://assets/models/%s.res" % d.bl)
			else:
				var g: Array = j.geos[int(d.geo)]
				mi.mesh = _mesh(bin, int(g[0]), true)
			if d.has("part"):
				mi.set_meta("part", d.part)
			if d.has("pal"):       # 這個零件用的色票和整台不同
				mi.set_meta("pal", d.pal)
			if d.has("hit"):       # 命中判定用的簡化外形（戰鬥階段才會用到）
				var hg: Array = j.geos[int(d.hit)]
				var shape := ConcavePolygonShape3D.new()
				var faces := _faces(bin, int(hg[0]))
				if faces.size() >= 3:
					shape.set_faces(faces)
					mi.set_meta("hit_shape", shape)
				else:
					print("  命中外形是空的：", name, " ", d.get("part", ""), " 頂點 ", bin.decode_u32(int(hg[0])))
			if d.has("noshadow"):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n = mi
		else:
			n = Node3D.new()
		n.name = names.get(i, "n%d" % i)
		n.position = Vector3(d.t[0], d.t[1], d.t[2])
		n.quaternion = Quaternion(d.q[0], d.q[1], d.q[2], d.q[3])
		if d.has("s"):
			n.scale = Vector3(d.s[0], d.s[1], d.s[2])
		n.visible = not d.has("hide")
		var par: Node3D = root if int(d.p) < 0 else nodes[int(d.p)]
		par.add_child(n, true)
		n.owner = root
		nodes.append(n)
		paths.append(root.get_path_to(n))
	root.set("data", _fix(j.data, paths))
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, "res://assets/units/%s.scn" % name, ResourceSaver.FLAG_COMPRESS)
	print("單位 ", name, " ", nodes.size())
	root.free()
