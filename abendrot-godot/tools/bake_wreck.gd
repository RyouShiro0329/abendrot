extends SceneTree
# 算殘骸與碎片要用的資料（scripts/battle/wreckage.gd、scripts/fx/debris.gd 讀）：
# 一、assets/models/rest.json：每個模型「貼著地面的範圍」。六個方向各看朝那一面的三角形，從最外面往內累計投影面積，超過 12% 的地方才算真的碰得到地；
#     起落架、天線、撐桿這種細小的突出不算，不然機身會被它們撐在半空。
# 二、*__cut0.res、*__cut1.res…：飛機撞地後斷成幾塊（照 CUTS 一刀一刀切，切口照三角形的邊，是鋸齒狀的）。第 0 塊是留下來的本體，其餘是掉下來的。
# 用法：godot --headless --path abendrot-godot -s tools/bake_wreck.gd，再跑一次 --import      （模型有更新時重跑；產生出來的，不手改）

const DIR := "res://assets/models/"
const SHARE := 0.12
const PLANES := ["mustang", "marauder", "skytrain"]
# 模型 → 每一刀 [沿哪一軸切（0＝x、2＝z）, 切在哪裡, 本體留哪一邊（1＝數值大的、-1＝數值小的）]
const CUTS := {
	tv_body = [[2, -1.3, 1]], rb_body = [[2, -1.3, 1]], th_body = [[2, -0.87, 1]], tvp_body = [[2, -1.3, 1]], thp_body = [[2, -0.59, 1]], v_hull = [[2, -2.0, 1]],
	b_bomb = [[0, 0.0, 1]], th_bomb = [[0, 0.0, 1]], thp_bomb = [[0, 0.0, 1]],      # 掛著的兩枚炸彈：第 0 塊是 +x 那枚、第 1 塊是 -x 那枚（fx/falling_bomb.gd 也用）
}

func _initialize() -> void:
	var out := {}
	for f in DirAccess.get_files_at(DIR):
		f = f.trim_suffix(".remap")
		if not f.ends_with(".res") or f.contains("__cut"):
			continue
		var key := f.get_basename()
		var mesh := load(DIR + f) as ArrayMesh
		if mesh == null:
			continue
		out[key] = _box(mesh)
		if CUTS.has(key):
			var pieces := [mesh]
			for c: Array in CUTS[key]:
				pieces.append(_half(pieces[0], c[0], c[1], c[2] < 0))
				pieces[0] = _half(pieces[0], c[0], c[1], c[2] > 0)
			for i in pieces.size():
				ResourceSaver.save(pieces[i], DIR + "%s__cut%d.res" % [key, i], ResourceSaver.FLAG_COMPRESS)
				out["%s__cut%d" % [key, i]] = _box(pieces[i])
	for kit: String in PLANES:               # 友軍飛機被打下來也是照部位掉在地上
		for part: Array in Allies.KITS[kit]:
			out[part[1]] = _box(Allies.mesh(part[1]))
	var file := FileAccess.open(DIR + "rest.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(out, "", true) + "\n")
	file.close()
	print("寫好 rest.json：%d 個模型，切開 %d 個" % [out.size(), CUTS.size()])
	quit()

## 每個三角形的三個頂點
func _tris(mesh: ArrayMesh) -> PackedVector3Array:
	var out := PackedVector3Array()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		if a[Mesh.ARRAY_INDEX] == null:
			out.append_array(v)
		else:
			for i: int in a[Mesh.ARRAY_INDEX]:
				out.append(v[i])
	return out

func _box(mesh: ArrayMesh) -> Array:
	var t := _tris(mesh)
	var lo := Vector3.ZERO
	var hi := Vector3.ZERO
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var faces := []
			var total := 0.0
			for i in range(0, t.size(), 3):
				var n := (t[i + 1] - t[i]).cross(t[i + 2] - t[i])
				var area := absf(n[axis])
				if area < 0.35 * n.length() or area <= 0.0:
					continue                       # 差不多平行於這個方向的面不算
				# 三角形的繞向在 Godot 是順時針朝外，所以朝外的方向是 -n
				if -n[axis] * side <= 0.0:
					continue
				faces.append([(t[i][axis] + t[i + 1][axis] + t[i + 2][axis]) / 3.0 * side, area])
				total += area
			faces.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
			var sum := 0.0
			var at := 0.0
			for f: Array in faces:
				sum += f[1]
				at = f[0]
				if sum >= total * SHARE:
					break
			if side < 0.0: lo[axis] = -at
			else: hi[axis] = at
	hi = hi.max(lo + Vector3.ONE * 0.02)
	var d := hi - lo
	return [snappedf(lo.x, 0.001), snappedf(lo.y, 0.001), snappedf(lo.z, 0.001), snappedf(d.x, 0.001), snappedf(d.y, 0.001), snappedf(d.z, 0.001)]

## 只留某一邊的三角形（big＝數值大的那邊，看三角形的重心），頂點重新編排，其他資料照抄
func _half(mesh: ArrayMesh, axis: int, at: float, big: bool) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx := PackedInt32Array()
		if a[Mesh.ARRAY_INDEX] == null:
			for i in v.size(): idx.append(i)
		else:
			idx = a[Mesh.ARRAY_INDEX]
		var pick := PackedInt32Array()
		for i in range(0, idx.size(), 3):
			if ((v[idx[i]][axis] + v[idx[i + 1]][axis] + v[idx[i + 2]][axis]) / 3.0 >= at) == big:
				pick.append_array([idx[i], idx[i + 1], idx[i + 2]])
		if pick.is_empty():
			continue
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		for k in Mesh.ARRAY_MAX:
			if a[k] == null or k == Mesh.ARRAY_INDEX:
				continue
			var stride: int = a[k].size() / v.size()
			var to: Variant = a[k].duplicate()
			to.resize(pick.size() * stride)
			for i in pick.size():
				for j in stride:
					to[i * stride + j] = a[k][pick[i] * stride + j]
			b[k] = to
		var custom := 0                            # CUSTOM0～3 的格式要另外帶
		for c in 4:
			var shift := Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS
			custom |= mesh.surface_get_format(s) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << shift)
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(s), b, [], {}, custom)
	return out
