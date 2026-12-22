class_name Terrain
extends Node3D
## 畫出地面。資料在 TerrainData；這裡把高度格點切成一塊塊網格（看不到的塊不會畫），並套上地面材質。

const CHUNK := 40                # 每塊幾格

var data: TerrainData

func build(terrain_data: TerrainData) -> void:
	data = terrain_data
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ground.gdshader")
	if data.ground:
		var tex := ImageTexture.create_from_image(data.ground)
		mat.set_shader_parameter("ground_tex", tex)
		mat.set_shader_parameter("ground_rect", Vector4(data.ground_origin.x, data.ground_origin.y, data.ground_size.x, data.ground_size.y))
		mat.set_shader_parameter("use_map", true)
		if data.shore.size() > 0:
			mat.set_shader_parameter("shore_tex", ImageTexture.create_from_image(Image.create_from_data(data.shore.size(), 1, false, Image.FORMAT_RF, data.shore.to_byte_array())))
	if data.paint and data.feat:         # 有細圖就用細圖畫（每格 1 公尺，道路與河岸有平順的邊緣）
		mat.set_shader_parameter("ground_tex", ImageTexture.create_from_image(data.paint))
		var feat_tex := ImageTexture.create_from_image(data.feat)      # 同一張圖給兩個取樣方式用（線性讀距離、最近點讀種類），不要建兩份：新圖這張有 8 MB
		mat.set_shader_parameter("feat_tex", feat_tex)
		mat.set_shader_parameter("feat_near", feat_tex)
		mat.set_shader_parameter("use_feat", true)
	if data.field:                       # 田界與犁溝方向照地圖資料畫（舊圖沒有這份資料，用舊的格子算法）
		var field_tex := ImageTexture.create_from_image(data.field)
		mat.set_shader_parameter("field_tex", field_tex)
		mat.set_shader_parameter("field_near", field_tex)
		mat.set_shader_parameter("use_field", true)
	var ident := Gfx.ident_material(0, 0.0)
	for cj in range(0, data.nz - 1, CHUNK):
		for ci in range(0, data.nx - 1, CHUNK):
			var mi := MeshInstance3D.new()
			mi.mesh = _chunk(ci, cj, mini(CHUNK, data.nx - 1 - ci), mini(CHUNK, data.nz - 1 - cj))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # 地面只接收陰影、不投影（照舊版），這樣陰影的偏移可以設小，零件之間的細部陰影才出得來
			add_child(mi)
			Gfx.dress(mi, mat, ident)

func height(x: float, z: float) -> float:
	return data.height(x, z)

func _h(i: int, j: int) -> float:
	return data.heights[clampi(j, 0, data.nz - 1) * data.nx + clampi(i, 0, data.nx - 1)]

func _chunk(i0: int, j0: int, w: int, h: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in h + 1:
		for i in w + 1:
			var gi := i0 + i
			var gj := j0 + j
			verts.append(Vector3(data.origin.x + gi * data.cell.x, _h(gi, gj), data.origin.y + gj * data.cell.y))
			# 法線用左右、前後的高度差算，塊與塊的接縫才不會有折痕
			norms.append(Vector3((_h(gi - 1, gj) - _h(gi + 1, gj)) / (2.0 * data.cell.x), 1.0, (_h(gi, gj - 1) - _h(gi, gj + 1)) / (2.0 * data.cell.y)).normalized())
	for j in h:
		for i in w:
			var a := j * (w + 1) + i
			var b := a + 1
			var c := a + w + 1
			idx.append_array([a, b, c, b, c + 1, c])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
