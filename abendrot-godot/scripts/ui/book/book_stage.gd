class_name BookStage
extends ModelPreview
## 戰地百科的模型舞台（主人 2026-12-23：讓玩家可以好好看模型，可以看特定部位，擋住的屋頂那些自動拿掉）。
## 在選單的模型檢視（ui/model_preview.gd：一台單位、可以拖著轉）上面加：
##   對焦：focus(部位) 鏡頭移到那個部位並拉近；擋在鏡頭和它之間的外殼自動切開一個洞（shaders 的 book_cut），轉到哪個角度洞就跟到哪裡。
##        不用另外為每個模型標「哪些是屋頂」——只要擋住就切，所以以後新增的單位自動適用。
##   檢視模式 mode：normal 一般；xray 透視（車體／結構本體畫成網點，看得到裡面的機構）；
##        armor 裝甲（每個面照「座機穿甲彈打不打得穿」染成綠、黃、紅，車體會分正面、側面、背面、頂面——和戰場上的判定是同一條規則）。
##   solo：只顯示對焦的部位（其他完全不畫）。
##   鏡頭跟著單位走（動作展示時單位會移動），兩指或滾輪縮放。
## 這些都是每幀把數值設到這台單位的材質上；戰場上的單位材質用預設值，完全不受影響。

const PEN := 140.0               # 裝甲檢視拿來比的穿深：座機穿甲彈
const DIST := 4.3                # 鏡頭離多遠（半徑的倍數）：整台要完整落在面板之間的空位裡，不能被上下的面板切到
const FINE := 2.0                # 像素比戰場細幾倍。百科是拿來細看的（主人 2026-12-23：模型精細度比原版差——照戰場的粗細畫、又貼太近，細節都糊掉）

var mode := "normal"
var focus_key := "all"
var solo := false
var fx := Fx.new()
var lift := 0.0                  # 畫面上把模型往上挪多少（鏡頭距離的倍數；0.09 大約是畫面高度的 15%）：下面有說明欄時用
var _twins: Array = []           # [編號分身的材質, 部位鑰匙]
var _aim := Vector3.ZERO         # 鏡頭現在看的點（慢慢追過去）
var _reach := 6.0
var _whole := 6.0                # 整台的半徑（換單位時量一次）
var _part := 6.0                 # 對焦部位的半徑（對焦時量一次；動作播放中部位會轉，每幀重量鏡頭會抖）
var _yaw_goal := NAN             # 對焦時鏡頭自己繞到部位那一側；玩家一拖就取消
var _snap := true
var _judge := Combat.new()       # 只借它的裝甲規則（_armor），不放進場景
var _touches := {}
var _pinch := 0.0

func _ready() -> void:
	super()
	view.world.add_child(fx)
	view.pixel_size = roundi(view.pixel_size * FINE)
	view.resize()
	yaw = 2.2                      # 預設從側前方看：側面的路輪、履帶、鉚釘最有看頭
	pitch = 0.3

func _exit_tree() -> void:
	_judge.free()

func show_unit(u: Unit) -> void:
	super(u)
	_twins.clear()
	for mi: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if mi.name != "Ident":
			continue
		var m := (mi.material_override as ShaderMaterial).duplicate() as ShaderMaterial      # 每個分身自己一份：對焦的部位不能被切
		mi.material_override = m
		_twins.append([m, str((mi.get_parent() as Node).get_meta("part", ""))])
	focus_key = "all"
	_snap = true
	_whole = clampf(float(_bounds("all")[1]), 0.7, 30.0)
	_part = _whole
	_yaw_goal = NAN

func focus(key: String) -> void:
	focus_key = key if unit and (key == "all" or unit.parts.has(key)) else "all"
	_yaw_goal = NAN
	if focus_key == "all":
		_part = _whole
		return
	# 鏡頭不貼上去：最多拉近到整台的一半左右，看得到這個部位在車上的哪裡（主人 2026-12-23：看不同部位時很不自然——原本直接貼到部位上、塞滿畫面）
	var b := _bounds(focus_key)
	_part = clampf(float(b[1]), _whole * 0.66, _whole)
	var off: Vector3 = b[0] - _bounds("all")[0]
	off.y = 0.0
	if off.length() > _whole * 0.18:                     # 部位在車體的某一側：鏡頭繞到那一側的斜前方
		_yaw_goal = atan2(off.x, off.z) + 0.95       # 偏側面一點：正對著砲口看，砲管會縮成一小截
		pitch = clampf(pitch, 0.25, 0.6)

## 這個部位（或整台）現在在哪裡、多大：[中心, 半徑]
func _bounds(key: String) -> Array:
	var box := AABB()
	var first := true
	var list: Array = (unit.parts[key] as Part).meshes if key != "all" else unit.find_children("*", "MeshInstance3D", true, false)
	for mi: MeshInstance3D in list:
		if mi.mesh == null or mi.name == "Ident" or not mi.is_inside_tree():
			continue
		var b := mi.global_transform * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return [unit.pos + Vector3(0, _center, 0), _radius]
	return [box.get_center(), maxf(maxf(box.size.x, box.size.z), box.size.y) * 0.62]

## 這個部位四個方向的裝甲：正面、側面、背面、頂面（和 battle/combat.gd 命中時用的同一條規則）
func _armor_of(p: Part) -> Vector4:
	var root := unit.get_node(unit.data.root) as Node3D
	var b := root.global_transform.basis
	return Vector4(maxf(1.0, _judge._armor(p, b.z)), maxf(1.0, _judge._armor(p, b.x)), maxf(1.0, _judge._armor(p, -b.z)), maxf(1.0, _judge._armor(p, b.y)))

func _dress(m: ShaderMaterial, key: String, eye: Vector3, surface: bool) -> void:
	var p: Part = unit.parts.get(key)
	var focused := focus_key != "all" and key == focus_key
	var cutting := focus_key != "all" and not focused
	# 只切外殼（本體與外掛裝甲板）。別的機件擋在前面也不切——砲管被切掉一截看起來像扭曲變形（主人 2026-12-23）
	var shell_part := p == null or p.main or p.kind == "plate"
	var small: float = float(_bounds(focus_key)[1]) if cutting else 0.0
	m.set_shader_parameter("cut_r", clampf(small, 0.5, _whole * 0.5) * 1.2 if cutting and shell_part and not solo else 0.0)
	m.set_shader_parameter("cut_eye", eye)
	m.set_shader_parameter("cut_at", _aim)
	var shell := p == null or p.main
	# 編號分身（描邊用）：對焦時只留對焦的部位，描邊就只框住它，等於把它標出來；也不會在切口邊緣描出雜點
	m.set_shader_parameter("ghost", 1.0 if (cutting and (solo or not surface)) else (0.62 if mode == "xray" and shell and not focused else 0.0))
	if surface:
		m.set_shader_parameter("armor", (_armor_of(p) if p else Vector4(1, 1, 1, 1)) if mode == "armor" else Vector4.ZERO)
		m.set_shader_parameter("armor_fwd", (unit.get_node(unit.data.root) as Node3D).global_transform.basis.z)
		m.set_shader_parameter("armor_pen", PEN)

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_touches[ev.index] = ev.position
		else:
			_touches.erase(ev.index)
		_pinch = 0.0
	elif ev is InputEventScreenDrag and _touches.has(ev.index):
		_touches[ev.index] = ev.position
		if _touches.size() >= 2:
			var pts := _touches.values()
			var apart: float = (pts[0] as Vector2).distance_to(pts[1])
			if _pinch > 0.0 and apart > 0.0:
				zoom_by(_pinch / apart)
			_pinch = apart
			return
	elif ev is InputEventMouseButton and ev.pressed and (ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		zoom_by(0.88 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.88)
	if _touches.size() < 2:
		super(ev)

## 縮放（小於 1＝拉近）
func zoom_by(k: float) -> void:
	zoom = clampf(zoom * k, 0.45, 2.6)

func _process(dt: float) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	if spin and not _dragging and _touches.is_empty():
		yaw += dt * 0.3
	if _dragging or not _touches.is_empty():
		_yaw_goal = NAN
	elif not is_nan(_yaw_goal):
		yaw = lerp_angle(yaw, _yaw_goal, minf(1.0, dt * 4.0))
	var now := _bounds(focus_key)
	var want: Vector3 = now[0]
	var reach := _part
	if focus_key == "all" and float(now[1]) > _whole * 1.25:      # 動作讓它變高變長很多（雲梯升起來）：鏡頭跟著退，整台都要在畫面裡
		reach = minf(float(now[1]) * 1.3, 30.0)         # 畫面下半被說明欄蓋住，多退三成
	if _snap:
		_aim = want
		_reach = reach
		_snap = false
	else:
		_aim = _aim.lerp(want, minf(1.0, dt * 4.0))
		_reach = lerpf(_reach, reach, minf(1.0, dt * 4.0))
	var d := _reach * DIST * zoom
	var eye := _aim + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * d
	var drop := Vector3(0, d * lift, 0)                # 鏡頭整個往下挪，模型在畫面上就往上移（下面是說明欄）
	eye.y = maxf(eye.y, Gfx.height(eye.x, eye.z) + 0.4 + drop.y)
	view.camera.look_at_from_position(eye - drop, _aim - drop)
	var cam := view.camera.global_position
	for key: String in unit.materials:              # 表面材質的鑰匙是「部位/色票」
		_dress(unit.materials[key], key.get_slice("/", 0), cam, true)
	for t: Array in _twins:
		_dress(t[0], t[1], cam, false)
