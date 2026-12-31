class_name Chips
extends Node3D
## 飛散的碎塊（最多 260 塊，寫滿了從最舊的蓋掉）：拋出去、翻滾、落地彈一下就停。

const COUNT := 260

var _mm := MultiMesh.new()
var _on := PackedByteArray()
var _p: Array[Vector3] = []
var _v: Array[Vector3] = []
var _w: Array[Vector3] = []
var _b: Array[Basis] = []
var _s: Array[Vector3] = []
var _next := 0

func _init() -> void:
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = BoxMesh.new()
	_mm.instance_count = COUNT
	_on.resize(COUNT)
	for i in COUNT:
		_p.append(Vector3.ZERO); _v.append(Vector3.ZERO); _w.append(Vector3.ZERO); _b.append(Basis()); _s.append(Vector3.ONE)
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -99, 0)))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/chip.gdshader")
	for layer in [Gfx.LAYER_COLOR, Gfx.LAYER_IDENT]:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = _mm
		mi.material_override = mat if layer == Gfx.LAYER_COLOR else Gfx.ident_material(250, 0.0)
		mi.layers = layer
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
		add_child(mi)

func add(p: Vector3, vel: Vector3, size: Vector3, color: Color) -> void:
	var i := _next % COUNT
	_next += 1
	_on[i] = 1
	_p[i] = p; _v[i] = vel; _s[i] = size
	_w[i] = Vector3(randf_range(-12, 12), randf_range(-12, 12), randf_range(-12, 12))
	_b[i] = Basis(Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(), randf() * TAU)
	_mm.set_instance_color(i, color)

func clear() -> void:
	for i in COUNT:
		_on[i] = 0
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -99, 0)))

func _process(dt: float) -> void:
	for i in COUNT:
		if _on[i] == 0:
			continue
		_v[i].y -= 18.0 * dt
		_p[i] += _v[i] * dt
		var l := _w[i].length()
		if l > 0.001:
			_b[i] = Basis(_w[i] / l, l * dt) * _b[i]
		var h := Gfx.height(_p[i].x, _p[i].z) + 0.05
		if _p[i].y < h:
			_p[i].y = h
			_v[i] = Vector3(_v[i].x * 0.55, _v[i].y * -0.35, _v[i].z * 0.55)
			_w[i] *= 0.5
			if absf(_v[i].y) < 0.5:
				_on[i] = 0
		_mm.set_instance_transform(i, Transform3D(_b[i].scaled_local(_s[i]), _p[i]))
