class_name Terrain
extends MeshInstance3D
## 起伏地面。高度存在格點上，height() 用和模型同一套三角形內插，腳才會剛好踩在地面上。

const CELL := 2.0
var half := 120.0
var _n := 0
var _h := PackedFloat32Array()

func build(half_size: float, seed_value: int, relief := 3.2) -> void:
	half = half_size
	_n = int(half * 2.0 / CELL) + 1
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 3
	_h.resize(_n * _n)
	for j in _n:
		for i in _n:
			var x := -half + i * CELL
			var z := -half + j * CELL
			var flat := smoothstep(10.0, 30.0, Vector2(x, z).length())   # 出發點附近保持平坦
			_h[j * _n + i] = noise.get_noise_2d(x, z) * relief * flat
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	verts.resize(_n * _n)
	for j in _n:
		for i in _n:
			verts[j * _n + i] = Vector3(-half + i * CELL, _h[j * _n + i], -half + j * CELL)
	for j in _n - 1:
		for i in _n - 1:
			var a := j * _n + i
			var b := a + 1
			var c := a + _n
			var d := c + 1
			idx.append_array([a, b, c, b, d, c])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in verts:
		st.add_vertex(v)
	for k in idx:
		st.add_index(k)
	st.generate_normals()
	mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ground.gdshader")
	Gfx.dress(self, mat, Gfx.ident_material(0, 0.0))

func height(x: float, z: float) -> float:
	var fx := clampf((x + half) / CELL, 0.0, _n - 1.001)
	var fz := clampf((z + half) / CELL, 0.0, _n - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var a := _h[j * _n + i]
	var b := _h[j * _n + i + 1]
	var c := _h[(j + 1) * _n + i]
	var d := _h[(j + 1) * _n + i + 1]
	if u + v <= 1.0:
		return a + (b - a) * u + (c - a) * v
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)
