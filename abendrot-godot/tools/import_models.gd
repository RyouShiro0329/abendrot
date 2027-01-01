# 一次性轉檔：把 tools/bake.mjs 產生的 data/ 轉成 Godot 原生資源
#   res://assets/models/<鑰匙>.res  每個 Blender 模型一個 ArrayMesh
#   res://assets/units/<名稱>.scn   每種單位一個場景（節點樹＋部位與腿部資料）
# 用法：godot --headless --path abendrot-godot -s tools/import_models.gd
#       godot --headless --path abendrot-godot -s tools/import_models.gd -- --only=panzerlok,flakwagen
#         只換這幾種單位和它們用到的模型，別的檔案不動（全部重做的話還要補跑 import_buildings.gd、open_embrasure.gd）
#       godot --headless --path abendrot-godot -s tools/import_models.gd -- --bl=pf_leg,pf_gat
#         只換名稱這樣開頭的模型（配件的模型不屬於任何單位）
extends SceneTree

var _made := {}                  # 這次執行已經產生過的去地面模型（舊檔一律重做）

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bl="):           # 只轉這些開頭的模型（不屬於任何單位的配件模型，例如 --bl=pf_leg,pf_gat）
			print("模型 ", _models({}, a.substr(5).split(",")))
			quit()
			return
		if a.begins_with("--only="):
			var units := a.substr(7).split(",")
			var keys := {}
			for u in units:
				for d: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/units/%s.json" % u)).nodes:
					if d.has("bl"):
						keys[str(d.bl)] = true
			print("模型 ", _models(keys))
			for u in units:
				_unit(u)
			DirAccess.copy_absolute("res://data/units/_catalog.json", "res://assets/units/catalog.json")
			quit()
			return
	var n := _models()
	print("模型 ", n)
	var d := DirAccess.open("res://data/units")
	for f in d.get_files():
		if f.ends_with(".json") and not f.begins_with("_"):
			_unit(f.get_basename())
	DirAccess.copy_absolute("res://data/units/_catalog.json", "res://assets/units/catalog.json")
	quit()

## 拿掉模型裡展示用的地面（零件編號 70、材質種類 0 的大平板），另存成「鑰匙__ng.res」
func _no_ground(key: String) -> ArrayMesh:
	var path := "res://assets/models/%s__ng.res" % key
	if _made.has(path):
		return load(path)
	_made[path] = true
	var src: ArrayMesh = load("res://assets/models/%s.res" % key)
	var a := src.surface_get_arrays(0)
	var info: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]      # 每個值是原本的位元組 ÷255
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	# 零件編號會輪迴，別的零件也可能剛好是 70，所以還要看大小：連在一起、長寬都超過 6 公尺、頂面不高於地面的那一塊才是地面（和 emplace.js 的 noGround 同一套）
	var up := {}
	var top := func(x: Vector3) -> Vector3:
		while up[x] != x:
			x = up[x]
		return x
	var marked := {}
	for i in range(0, idx.size(), 3):
		var all := true
		for k in 3:
			var v := idx[i + k]
			all = all and roundi(info[v * 4 + 1] * 255.0) == 70 and roundi(info[v * 4 + 2] * 255.0) == 0
		if not all:
			continue
		marked[i] = true
		for k in 3:
			if not up.has(pos[idx[i + k]]):
				up[pos[idx[i + k]]] = pos[idx[i + k]]
		up[top.call(pos[idx[i + 1]])] = top.call(pos[idx[i]])
		up[top.call(pos[idx[i + 2]])] = top.call(pos[idx[i]])
	var boxes := {}
	for v: Vector3 in up:
		var r: Vector3 = top.call(v)
		boxes[r] = (boxes[r] as AABB).expand(v) if boxes.has(r) else AABB(v, Vector3.ZERO)
	var keep := PackedInt32Array()
	for i in range(0, idx.size(), 3):
		if marked.has(i):
			var b: AABB = boxes[top.call(pos[idx[i]])]
			if b.size.x > 3.0 and b.size.z > 3.0 and b.end.y < 0.01:
				continue
		keep.append_array([idx[i], idx[i + 1], idx[i + 2]])
	a[Mesh.ARRAY_INDEX] = keep
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, MeshIO.FMT)
	ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS)
	return load(path)

func _models(only := {}, heads: Array = []) -> int:
	var b := FileAccess.get_file_as_bytes("res://data/models.bin")
	var n := b.decode_u32(4)
	var w := 8
	for i in n:
		var kl := b.decode_u8(w)
		var key := b.slice(w + 1, w + 1 + kl).get_string_from_utf8()
		w += 1 + kl
		var off := b.decode_u32(w)
		w += 8
		if (only.is_empty() or only.has(key)) and (heads.is_empty() or heads.any(func(h): return key.begins_with(h))):
			var mesh := RollMesh.add(MeshIO.mesh(b, off, false), key)
			var parts := BombMesh.split(mesh, key) if BombMesh.SPEC.has(key) else []
			if not parts.is_empty():           # 炸彈和機身連在一起的：拆成兩個網格
				mesh = parts[0]
				ResourceSaver.save(parts[1], "res://assets/models/%s.res" % BombMesh.SPEC[key][0], ResourceSaver.FLAG_COMPRESS)
			ResourceSaver.save(mesh, "res://assets/models/%s.res" % key, ResourceSaver.FLAG_COMPRESS)
	return n if only.is_empty() else only.size()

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
				mi.mesh = _no_ground(str(d.bl)) if d.has("ng") else load("res://assets/models/%s.res" % d.bl)
			else:
				var g: Array = j.geos[int(d.geo)]
				mi.mesh = MeshIO.mesh(bin, int(g[0]), true)
			if d.has("part"):
				mi.set_meta("part", d.part)
			if d.has("works"):     # 外殼裡面的機構：百科切開外殼時留著（units/unit.gd、ui/book/book_stage.gd）
				mi.set_meta("works", true)
			if d.has("pal"):       # 這個零件用的色票和整台不同
				mi.set_meta("pal", d.pal)
			if d.has("hit"):       # 命中判定用的簡化外形（戰鬥階段才會用到）
				var hg: Array = j.geos[int(d.hit)]
				var shape := ConcavePolygonShape3D.new()
				var faces := MeshIO.faces(bin, int(hg[0]))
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
	BombMesh.hang(root)
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, "res://assets/units/%s.scn" % name, ResourceSaver.FLAG_COMPRESS)
	print("單位 ", name, " ", nodes.size())
	root.free()
