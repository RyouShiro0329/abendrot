class_name DamageView
extends SubViewport
## 受損圖：另外一個小畫面，只畫某一台單位，每個部位依耐久上色（照舊版 xr.js 的兩種用法）。
## 敵機（self_view＝false）：從座機那一側斜上方看，綠／黃／紅三段，被打掉的部位變半透明。
## 座機（self_view＝true）：車頭朝上的高俯視，顏色從綠經黃到紅連續變化，被打掉的部位近黑，背景透明。
## 做法：把單位每個模型各複製一個只有顏色的替身，每幀照本尊的位置擺。本尊的模型被打飛後，替身留在最後的位置。
## 被打中的部位會閃白。還沒搬：命中點的閃光球與擴散圈。

const SHADER := preload("res://shaders/damage.gdshader")

var self_view := false
var subject: Unit
var viewer: Unit                 # 從誰那一側看（敵機受損圖用）

var _cam := Camera3D.new()
var _holder := Node3D.new()
var _clones: Array = []          # [本尊模型, 替身, 部位, 材質]
var _radius := 3.0
var _center_y := 1.5

func _init() -> void:
	own_world_3d = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	msaa_3d = Viewport.MSAA_DISABLED
	add_child(_holder)
	add_child(_cam)
	_cam.near = 0.5
	_cam.far = 400.0

## 換一台單位來畫（null＝不畫）
func show_unit(u: Unit) -> void:
	if u == subject:
		return
	subject = u
	for c in _clones:
		(c[1] as Node).queue_free()
	_clones.clear()
	if u == null:
		return
	var box := AABB()
	var first := true
	var inv := _frame().affine_inverse()
	for mi: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var part: Part = u.parts.get(str(mi.get_meta("part", "")), u.hull())
		var pal: Array = mi.get_meta("pal", u.data.pal)      # 每個模型自己一份材質：色票不同，才留得住原本的明暗
		var m := ShaderMaterial.new()
		m.shader = SHADER
		var colors := PackedVector3Array()
		for c in pal:
			colors.append(Gfx.hex(int(c)))
		m.set_shader_parameter("pal", colors)
		var copy := MeshInstance3D.new()
		copy.mesh = mi.mesh
		copy.material_override = m
		copy.transform = inv * mi.global_transform
		_holder.add_child(copy)
		_clones.append([mi, copy, part, m])
		var b := copy.transform * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	_center_y = box.get_center().y
	if self_view:
		_radius = clampf(maxf(maxf(box.size.x, box.size.z), box.size.y * 0.6) * 0.6, 1.6, 9.0)
	else:
		_radius = clampf(maxf(maxf(box.size.x, box.size.z), box.size.y) * 0.62, 2.4, 9.0)

## 替身用的座標：以單位腳下為原點。座機的還要轉成車頭固定朝 +Z
func _frame() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, subject.yaw) if self_view else Basis.IDENTITY, subject.pos)

func _color(p: Part) -> Color:
	if p == null:
		return Color(0.5, 0.5, 0.5)
	if not p.alive:
		return Color(0.07, 0.06, 0.06) if self_view else Color(0.6, 0.6, 0.6, 0.25)
	var f := clampf(p.hp / p.max_hp, 0.0, 1.0)
	var green := Color(0.42, 0.78, 0.36)
	var yellow := Color(0.95, 0.78, 0.25)
	var red := Color(0.92, 0.24, 0.16)
	if self_view:
		return yellow.lerp(green, (f - 0.5) * 2.0) if f > 0.5 else red.lerp(yellow, f * 2.0)
	return green if f > 0.6 else (yellow if f > 0.3 else red)

func _process(_dt: float) -> void:
	if subject == null or not is_instance_valid(subject):
		subject = null
		return
	var inv := _frame().affine_inverse()
	for c in _clones:
		var mi: MeshInstance3D = c[0]
		var part: Part = c[2]
		if is_instance_valid(mi) and mi.is_inside_tree() and (part == null or part.alive):
			(c[1] as MeshInstance3D).transform = inv * mi.global_transform
		var tint := _color(part)
		if part and part.alive and not part.materials.is_empty():      # 剛被打中的部位閃白
			tint = tint.lerp(Color(1, 0.97, 0.85, tint.a), clampf(float(part.materials[0].get_shader_parameter("hit")), 0.0, 1.0))
		(c[3] as ShaderMaterial).set_shader_parameter("tint", tint)
	var mid := Vector3(0, _center_y, 0)
	if self_view:
		_cam.fov = 10.0
		var d := _radius / tan(deg_to_rad(5.0))
		_cam.look_at_from_position(mid + Vector3(0, d * cos(0.5), -d * sin(0.5)), mid, Vector3(0, 0, 1))
	else:
		_cam.fov = 40.0
		var to := (viewer.pos - subject.pos) if viewer else Vector3(0, 0, -1)
		var a := atan2(to.x, to.z) + 0.55
		_cam.look_at_from_position(Vector3(sin(a) * _radius * 1.75, _center_y + _radius * 0.95, cos(a) * _radius * 1.75), mid)
