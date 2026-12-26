class_name Warships
extends Node3D
## 搶灘過場的遠景：外海的軍艦側舷對著岸，輪流朝內陸開砲。只在過場時存在，演完就整組拿掉。
## 模型是縮小的（tools/blender/boats.py）：巡洋艦 39 公尺、擺在 270 公尺外，看起來像 1.3 公里外的 190 公尺大船。

const LINE := [["ship_cruiser", 62.0, 262.0, 1.35], ["ship_cruiser", -46.0, 280.0, 1.7], ["ship_destroyer", 14.0, 226.0, 1.5], ["ship_destroyer", 112.0, 240.0, -1.45], ["ship_destroyer", -104.0, 236.0, 1.7], ["ship_cruiser", 168.0, 290.0, -1.75]]
const SIZE := 1.5
const MUZZLE := {"ship_cruiser": Vector3(0, 2.3, 7.5), "ship_destroyer": Vector3(0, 1.2, 4.8)}      # 前後主砲塔的位置（模型座標）

var fx: Fx
var _next := 0.5

func _init(effects: Fx, x: float, z: float) -> void:
	fx = effects
	var surface := ShaderMaterial.new()
	surface.shader = Gfx.UNIT_SHADER
	for s: Array in LINE:
		var mi := MeshInstance3D.new()
		mi.mesh = load("res://assets/boats/%s.res" % s[0])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(x + s[1], 0, z - s[2])
		mi.rotation.y = s[3]
		mi.scale = Vector3.ONE * SIZE
		mi.set_meta("ship", s[0])
		Gfx.dress(mi, surface, Gfx.ident_material(Gfx.next_obj(), 0.0))
		add_child(mi)

func _process(dt: float) -> void:
	_next -= dt
	if _next > 0.0:
		return
	_next = randf_range(0.3, 0.8)
	_salvo(get_child(randi() % get_child_count()))

## 一次齊射：砲塔轉到岸這一側，火光、往內陸飛的砲彈、晚到的砲聲
func _salvo(ship: MeshInstance3D) -> void:
	var m: Vector3 = MUZZLE[ship.get_meta("ship")]
	for end: float in [1.0, -1.0]:
		var p := ship.to_global(Vector3(m.x, m.y, m.z * end)) + Vector3(0, 0, 2.4)
		var star := fx.dot(p, Vector3.ZERO, 9.0, Color(1, 0.62, 0.22), 0.14, 1)
		star.fade = false
		var tongue := fx.dot(p, Vector3(0, 2.0, 14.0), 4.2, Color(1, 0.6, 0.2), 0.34, 3)
		tongue.grow = 1.2
		var shell := fx.dot(p, Vector3(randf_range(-12, 12), 38.0, 150.0), 0.5, Color(1, 0.75, 0.4), 3.2, 2)
		shell.gravity = -22.0
		shell.stretch = 2.2
		shell.fade = false
	Sound.i.artillery(ship.global_position, 0.3)
