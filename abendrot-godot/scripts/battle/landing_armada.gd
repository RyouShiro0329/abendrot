class_name LandingArmada
extends Node3D
## 搶灘過場裡跟在後面的登陸艇：座機那一波（landing_fleet.gd 的五艘）後面還有好幾波，海面上才像一場大登陸。
## 只有畫面：不靠岸、不挨打，過場一結束就拿掉。同一種零件一次畫完，船再多也只多畫幾次。

const ROWS := [[56.0, 6], [88.0, 7]]      # 每一波：落後座機那艘幾公尺、幾艘
const WIDE := 27.0               # 船和船左右隔多遠
const RAGGED := 7.0              # 隊形前後參差多少
const WAKE := Vector2(28, 46)    # 浪花那一片多大（同 world/landing_craft.gd）

var _at: Array[Vector2] = []     # 每艘：離航道左右多遠、落後多遠
var _phase: Array[float] = []    # 各自的搖晃
var _hull: MultiMesh
var _ramp: MultiMesh
var _wake: MultiMesh

func _init() -> void:
	for r in ROWS.size():
		for i: int in ROWS[r][1]:
			_at.append(Vector2((i - (ROWS[r][1] - 1) * 0.5) * WIDE + (WIDE * 0.35 if r % 2 else 0.0) + randf_range(-3.0, 3.0), ROWS[r][0] + randf_range(-RAGGED, RAGGED)))
			_phase.append(randf() * 20.0)
	var surface := ShaderMaterial.new()
	surface.shader = Gfx.UNIT_SHADER
	var ident := Gfx.ident_material(Gfx.next_obj(), 0.0)
	_hull = _layer(load("res://assets/boats/lcm_hull.res"), [[Gfx.LAYER_COLOR, surface], [Gfx.LAYER_IDENT, ident]])
	_ramp = _layer(load("res://assets/boats/lcm_ramp.res"), [[Gfx.LAYER_COLOR, surface], [Gfx.LAYER_IDENT, ident]])
	var foam := ShaderMaterial.new()
	foam.shader = preload("res://shaders/wake.gdshader")
	foam.set_shader_parameter("power", 1.0)
	var plane := PlaneMesh.new()
	plane.size = WAKE
	plane.center_offset = Vector3(0, 0, -12)
	_wake = _layer(plane, [[Gfx.LAYER_COLOR, foam]])

func _layer(mesh: Mesh, skins: Array) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = _at.size()
	for s: Array in skins:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.layers = s[0]
		mi.material_override = s[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-160, -2, -200), Vector3(320, 14, 400))
		add_child(mi)
	return mm

## lead＝座機那艘的位置
func step(lead: Vector3, clock: float, gap: float) -> void:
	position = Vector3(lead.x, 0, lead.z)
	for i in _at.size():
		var s := CraftRun.swell(clock + _phase[i], gap + _at[i].y)
		var t := Transform3D(Basis.from_euler(Vector3(s.y, 0, s.z)), Vector3(_at[i].x, s.x, -_at[i].y))
		_hull.set_instance_transform(i, t)
		_ramp.set_instance_transform(i, t * Transform3D(Basis(Vector3.RIGHT, LandingCraft.RAMP_UP), LandingCraft.HINGE))
		_wake.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(_at[i].x, 0.04, -_at[i].y)))
