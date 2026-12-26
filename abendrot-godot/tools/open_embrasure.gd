extends SceneTree
# 一次性轉檔：把 H669 野砲砲廓的射口挖穿。
# 舊版的 h669.py 用布林運算一層一層挖階梯式射口，第一刀和第二刀剛好貼在同一個平面（半比例模型的 z＝1.2），布林運算沒挖掉，
# 留下一片封住整個射口的混凝土：看不到裡面的砲，砲彈也永遠打在這片上（主人 2026-12-26 回報這種目標打不掉）。
# 做法：拿掉那個平面上的三角形，補回中間有洞的一圈牆面；其餘都不動。
# 之後如果從舊版重新轉模型（tools/import_models.gd），要再跑一次。
# 用法：godot --headless --path abendrot-godot -s tools/open_embrasure.gd

const FILE := "res://assets/models/h669_shell.res"
const Z := 1.2
const OUT := Rect2(-1.15, 0.225, 2.3, 0.675)       # 這一階的外框（x、y）
const HOLE := Rect2(-0.85, 0.275, 1.7, 0.525)      # 往裡面的洞

func _init() -> void:
	var m: ArrayMesh = load(FILE)
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var tan: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	var info: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	var like := -1                                 # 被拿掉的面朝外的一個頂點：新牆面的材質照它
	var gone := 0
	var shut := false                              # 有沒有三角形蓋住洞的正中間
	for t in idx.size() / 3:
		var flat := true
		for k in 3:
			var p := v[idx[t * 3 + k]]
			flat = flat and absf(p.z - Z) < 0.002 and absf(p.x) < 1.2 and p.y > 0.2 and p.y < 0.92
		if flat:
			gone += 1
			if n[idx[t * 3]].z > 0.5:
				like = idx[t * 3]
			var c := HOLE.get_center() + Vector2(0.01, 0.0)
			shut = shut or Geometry2D.point_is_inside_triangle(c, _flat(v[idx[t * 3]]), _flat(v[idx[t * 3 + 1]]), _flat(v[idx[t * 3 + 2]]))
			continue
		for k in 3:
			keep.append(idx[t * 3 + k])
	if not shut or like < 0:
		print("射口已經是通的，沒有要改的")
		quit()
		return
	var o := _corners(OUT)
	var h := _corners(HOLE)
	var base := v.size()
	for q: Vector2 in o + h:
		v.append(Vector3(q.x, q.y, Z))
		n.append(Vector3(0, 0, 1))
		for k in 4:
			tan.append(tan[like * 4 + k])
			info.append(info[like * 4 + k])
	for k in 4:                                    # 四邊各一個梯形，正面朝外（Godot 是順時針為正面）
		var l := (k + 1) % 4
		keep.append_array(PackedInt32Array([base + k, base + 4 + k, base + l, base + l, base + 4 + k, base + 4 + l]))
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TANGENT] = tan
	a[Mesh.ARRAY_CUSTOM0] = info
	a[Mesh.ARRAY_INDEX] = keep
	var fresh := ArrayMesh.new()
	fresh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, MeshIO.FMT)
	for key in m.get_meta_list():
		fresh.set_meta(key, m.get_meta(key))
	ResourceSaver.save(fresh, FILE, ResourceSaver.FLAG_COMPRESS)
	print("拿掉 ", gone, " 個三角形，補回 8 個")
	quit()

func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.y)

func _corners(r: Rect2) -> Array[Vector2]:
	return [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
