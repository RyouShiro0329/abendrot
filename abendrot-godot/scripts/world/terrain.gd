class_name Terrain
extends Node3D
## 畫出地面。資料在 TerrainData；這裡把高度格點切成一塊塊網格（看不到的塊不會畫），並套上地面材質。

const CHUNK := 40                # 每塊幾格
const SEA_OUT := 700.0           # 海面往地圖外再畫多遠（公尺）：從海灘往外看才有海平面

var data: TerrainData
var _chunks: Array[MeshInstance3D] = []
var _where: Array[Vector4i] = []       # 每一塊從第幾格開始、幾格寬、幾格長

func build(terrain_data: TerrainData) -> void:
	data = terrain_data
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ground.gdshader")
	if data.ground:
		if not data.painted():
			push_error("地形的底圖不齊：ground、paint、feat、field、shore 五樣都要有")
		mat.set_shader_parameter("use_map", true)
		mat.set_shader_parameter("ground_rect", Vector4(data.ground_origin.x, data.ground_origin.y, data.ground_size.x, data.ground_size.y))
		mat.set_shader_parameter("shore_tex", ImageTexture.create_from_image(Image.create_from_data(data.shore.size(), 1, false, Image.FORMAT_RF, data.shore.to_byte_array())))
		mat.set_shader_parameter("ground_tex", ImageTexture.create_from_image(data.paint))      # 細圖：每格 1 公尺，道路與河岸有平順的邊緣
		var feat_tex := ImageTexture.create_from_image(data.feat)      # 同一張圖給兩個取樣方式用（線性讀距離、最近點讀種類），不要建兩份：這張有 8 MB
		mat.set_shader_parameter("feat_tex", feat_tex)
		mat.set_shader_parameter("feat_near", feat_tex)
		var field_tex := ImageTexture.create_from_image(data.field)    # 田界與犁溝方向
		mat.set_shader_parameter("field_tex", field_tex)
		mat.set_shader_parameter("field_near", field_tex)
	var ident := Gfx.ident_material(0, 0.0)
	for cj in range(0, data.nz - 1, CHUNK):
		for ci in range(0, data.nx - 1, CHUNK):
			var mi := MeshInstance3D.new()
			var at := Vector4i(ci, cj, mini(CHUNK, data.nx - 1 - ci), mini(CHUNK, data.nz - 1 - cj))
			mi.mesh = _chunk(at.x, at.y, at.z, at.w)
			_chunks.append(mi)
			_where.append(at)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # 地面只接收陰影、不投影（照舊版），這樣陰影的偏移可以設小，零件之間的細部陰影才出得來
			add_child(mi)
			Gfx.dress(mi, mat, ident)
	if data.ground:
		_open_sea(mat, ident)

## 照坑口（world/pits.gd）把地面剪開：只重做碰得到坑的那幾塊
func open_pits() -> void:
	for i in _chunks.size():
		var w := _where[i]
		var near := Pits.touching(Rect2(data.origin + Vector2(w.x, w.y) * data.cell, Vector2(w.z, w.w) * data.cell))
		if not near.is_empty():
			_chunks[i].mesh = _chunk(w.x, w.y, w.z, w.w, near)
			(_chunks[i].get_node("Ident") as MeshInstance3D).mesh = _chunks[i].mesh      # 描邊用的分身要跟著剪，不然描邊以為坑口還蓋著草皮

## 從這幾個地方往 +z 望過去，被前面的地勢整塊擋住的地塊（搶灘過場用：從海上看，懸崖後面那一大片內陸不必畫）。
## 做法和人眼一樣：朝每個方向一步步往外走，記住目前最高的仰角，比它低的就是被擋住了
func behind(eyes: Array[Vector3], reach: float) -> Array[Node3D]:
	var seen := {}
	var size := data.cell * CHUNK
	var wide := ceili((data.nx - 1) / float(CHUNK))
	for eye in eyes:
		for a in range(-70, 71):
			var dir := Vector2(sin(deg_to_rad(a)), cos(deg_to_rad(a)))
			var top := -INF
			var d := 0.0
			while d < reach:
				d += 9.0
				var at := Vector2(eye.x, eye.z) + dir * d
				var up := (data.height(at.x, at.y) - eye.y) / d
				if up >= top - 0.002:      # 留一點餘裕：鏡頭會晃、會往前走
					seen[floori((at.y - data.origin.y) / size.y) * wide + floori((at.x - data.origin.x) / size.x)] = true
					top = maxf(top, up)
	var out: Array[Node3D] = []
	for i in _chunks.size():
		if not seen.has(i):
			out.append(_chunks[i])
	return out

func height(x: float, z: float) -> float:
	return data.height(x, z)

## 畫在畫面上的高度。資料裡的外海是海床（低到 -1.6 公尺），海面在 0：低潮線以外一律攤平在海面上，船和障礙物才會泡在水裡，不會浮在半空。
## 只有畫面用這個；走路、落彈、擋彈照舊用 height()。
func _drawn(i: int, j: int) -> float:
	var h := _h(i, j)
	if h >= 0.0 or data.shore.is_empty():
		return h
	var x := roundi(data.origin.x + clampi(i, 0, data.nx - 1) * data.cell.x - data.ground_origin.x)
	var z := data.origin.y + clampi(j, 0, data.nz - 1) * data.cell.y
	return 0.0 if z < data.shore[clampi(x, 0, data.shore.size() - 1)] else h

## 地圖北邊以外的海：一大片平面，顏色沿用底圖最外緣的海
func _open_sea(mat: Material, ident: Material) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(data.ground_size.x + SEA_OUT * 2.0, SEA_OUT)
	var mi := MeshInstance3D.new()
	mi.name = "OpenSea"
	mi.mesh = plane
	mi.position = Vector3(data.ground_origin.x + data.ground_size.x * 0.5, 0, data.origin.y - SEA_OUT * 0.5)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	Gfx.dress(mi, mat, ident)

func _h(i: int, j: int) -> float:
	return data.heights[clampi(j, 0, data.nz - 1) * data.nx + clampi(i, 0, data.nx - 1)]

func _chunk(i0: int, j0: int, w: int, h: int, pits := []) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in h + 1:
		for i in w + 1:
			var gi := i0 + i
			var gj := j0 + j
			verts.append(Vector3(data.origin.x + gi * data.cell.x, _drawn(gi, gj), data.origin.y + gj * data.cell.y))
			# 法線用左右、前後的高度差算，塊與塊的接縫才不會有折痕
			norms.append(Vector3((_drawn(gi - 1, gj) - _drawn(gi + 1, gj)) / (2.0 * data.cell.x), 1.0, (_drawn(gi, gj - 1) - _drawn(gi, gj + 1)) / (2.0 * data.cell.y)).normalized())
	for j in h:
		for i in w:
			var a := j * (w + 1) + i
			var b := a + 1
			var c := a + w + 1
			var near := _pits_at(verts[a], verts[c + 1], pits)
			if near.is_empty():
				idx.append_array([a, b, c, b, c + 1, c])
				continue
			for t: Array in [[a, b, c], [b, c + 1, c]]:      # 有坑：剪開，剩下的三角形另外加頂點（在同一個平面上，和旁邊的地面接得起來）
				for p in Pits.carve(PackedVector3Array([verts[t[0]], verts[t[1]], verts[t[2]]]), near):
					var u := clampf((p.x - verts[a].x) / data.cell.x, 0.0, 1.0)
					var v := clampf((p.z - verts[a].z) / data.cell.y, 0.0, 1.0)
					idx.append(verts.size())
					verts.append(p)
					norms.append(norms[a].lerp(norms[b], u).lerp(norms[c].lerp(norms[c + 1], u), v).normalized())
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## 這一格（從 a 到 b 兩個對角）碰得到哪些坑
func _pits_at(a: Vector3, b: Vector3, pits: Array) -> Array:
	var cell := Rect2(a.x, a.z, b.x - a.x, b.z - a.z)
	return pits.filter(func(i: int) -> bool:
		var box := Rect2(Pits.all[i][0], Vector2.ZERO)
		for p in Pits.all[i]:
			box = box.expand(p)
		return box.intersects(cell))
