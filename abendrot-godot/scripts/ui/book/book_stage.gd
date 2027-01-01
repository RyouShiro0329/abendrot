class_name BookStage
extends ModelPreview
## 戰地百科的模型舞台（主人 2026-12-23：讓玩家可以好好看模型，可以看特定部位，擋住的屋頂那些自動拿掉）。
## 在選單的模型檢視（ui/model_preview.gd：一台單位、可以拖著轉）上面加：
##   對焦：focus(部位) 鏡頭移到那個部位並拉近；擋在鏡頭和它之間的外殼自動切開一個洞（shaders 的 book_cut），轉到哪個角度洞就跟到哪裡。
##        不用另外為每個模型標「哪些是屋頂」——只要擋住就切，所以以後新增的單位自動適用。
##   檢視模式 mode：normal 線描（畫成紙上的插圖，著色器 shaders/book_ink.gdshader）；color 原色；xray 透視（車體／結構本體畫成網點，看得到裡面的機構）；
##        armor 裝甲（每個面照「座機穿甲彈打不打得穿」染成綠、黃、紅，車體會分正面、側面、背面、頂面——和戰場上的判定是同一條規則）。
##   solo：只顯示對焦的部位（其他完全不畫）。
##   鏡頭跟著單位走（動作展示時單位會移動），兩指或滾輪縮放。
## 這些都是每幀把數值設到這台單位的材質上；戰場上的單位材質用預設值，完全不受影響。

const PEN := 140.0               # 裝甲檢視拿來比的穿深：座機穿甲彈
const ROOM := 0.66               # 整台最多佔插圖寬度的幾成：兩邊要留位置給標註
const HIGH := 0.97               # 最多佔插圖高度的幾成
const TILT := 0.3                # 預設的俯角
const BIG := 32.0                # 整台的半徑超過這麼多（軍艦）：照「一半左右」拉近還是看不到一座機砲，改成部位的幾倍大
const CASES := ["tur", "feed", "eng"]      # 有內部機構的車（模型帶 works 標記），這幾種部位也算外殼
const CLOSER := 3.2

var mode := "normal"
var focus_key := "all"
var solo := false
var fx := Fx.new()
var grain := 1.0                 # 一個畫素畫成幾個螢幕像素（線條粗細）：版面決定
var _ink := ShaderMaterial.new()
var _twins: Array = []           # [編號分身的材質, 部位鑰匙]
var _aim := Vector3.ZERO         # 鏡頭現在看的點（慢慢追過去）
var _was := Vector3.ZERO         # 上一幀機體在哪裡
var _reach := 6.0
var _whole := 6.0                # 整台的半徑（換單位時量一次）
var _away := 20.0                # 看整台時鏡頭離多遠
var _part := 6.0                 # 對焦部位的半徑（對焦時量一次；動作播放中部位會轉，每幀重量鏡頭會抖）
var _yaw_goal := NAN             # 對焦時鏡頭自己繞到部位那一側；玩家一拖就取消
var _snap := true
var _inside := false              # 這台有沒有另外做的內部機構
var _judge := Combat.new()       # 只借它的裝甲規則（_armor），不放進場景
var _shown: Array[MeshInstance3D] = []      # 對焦時暫時顯示出來的
var _touches := {}
var _pinch := 0.0

func _ready() -> void:
	super()
	view.world.add_child(fx)
	_stage.transparent_bg = true
	(Gfx.terrain as Node3D).visible = false      # 插圖沒有地面，底下是紙
	view.show_as_figure(_ink)
	_ink.shader = preload("res://shaders/book_ink.gdshader")
	resized.connect(_fit)
	_fit()
	process_priority = 10          # 動作展示先讓機體走，再算鏡頭，最後排標註（book_tags.gd）；反過來會慢一格，飛機就偏出框外
	spin = false                   # 插圖不會自己轉，標註才讀得到；手指拖著轉
	yaw = 0.7                      # 預設從左前方看：看得到正面，側面的路輪、履帶、鉚釘也在
	pitch = TILT

## 畫多細：照框的大小算，不照戰場的像素粗細（主人 2026-12-23：百科是拿來細看的）
func _fit() -> void:
	view.pixel_size = maxf(80.0, minf(size.x, size.y) / 1.25 / maxf(1.0, grain))
	view.resize.call_deferred()

## 現在從哪一邊看（寫在插圖下面）
func side() -> String:
	var a := wrapf(yaw - (unit.yaw if unit else 0.0), 0.0, TAU)
	return (["正前方", "左前方", "左側", "左後方", "正後方", "右後方", "右側", "右前方"][roundi(a / (TAU / 8.0)) % 8]) + ("俯視" if pitch > 0.95 else "外觀")

## 照介面風格上色：線描的線用什麼顏色、底是深色還是紙
func dress(k: UiSkin) -> void:
	_ink.set_shader_parameter("tone", k.accent if k.figure_dark else k.main)
	_ink.set_shader_parameter("dark", 1.0 if k.figure_dark else 0.0)

func _exit_tree() -> void:
	_judge.free()

func show_unit(u: Unit) -> void:
	super(u)
	fx.clear()
	_twins.clear()
	_shown.clear()
	for mi: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if mi.name != "Ident" or mi.get_parent() is People:      # 人的編號圖要跟著本人換方向，不能另外複製
			continue
		var m := (mi.material_override as ShaderMaterial).duplicate() as ShaderMaterial      # 每個分身自己一份：對焦的部位不能被切
		mi.material_override = m
		var body := mi.get_parent() as Node
		_twins.append([m, str(body.get_meta("part", "")) + (":works" if body.has_meta("works") else "")])
	_inside = u.materials.keys().any(func(k: String) -> bool: return k.contains(":works"))
	focus_key = "all"
	_snap = true
	var all := _bounds("all")
	_whole = clampf(float(all[1]), 0.7, 90.0)      # 俾斯麥號一百一十公尺長
	_away = _fit_away(all[0])
	_part = _whole
	_yaw_goal = NAN

func focus(key: String) -> void:
	focus_key = key if unit and (key == "all" or unit.parts.has(key)) else "all"
	_reveal()
	_yaw_goal = NAN
	if focus_key == "all":
		_part = _whole
		return
	# 鏡頭不貼上去：最多拉近到整台的一半左右，看得到這個部位在車上的哪裡（主人 2026-12-23：看不同部位時很不自然——原本直接貼到部位上、塞滿畫面）
	var b := _bounds(focus_key)
	_part = clampf(float(b[1]) * (CLOSER if _whole > BIG else 1.0), _whole * (0.66 if _whole <= BIG else 0.1), _whole)
	var off: Vector3 = b[0] - _bounds("all")[0]
	off.y = 0.0
	if off.length() > _whole * 0.3:                      # 部位在車體的某一側：鏡頭繞到那一側的斜前方
		_yaw_goal = atan2(off.x, off.z) + 0.95       # 偏側面一點：正對著砲口看，砲管會縮成一小截
		pitch = clampf(pitch, 0.25, 0.6)

## 平常藏起來的部位（飛彈井裡的導彈）：對焦到它的時候才顯示，看別的就藏回去
func _reveal() -> void:
	for mi in _shown:
		if is_instance_valid(mi):
			mi.visible = false
	_shown.clear()
	if focus_key == "all":
		return
	for mi: MeshInstance3D in (unit.parts[focus_key] as Part).meshes:
		if not mi.visible:
			mi.visible = true
			_shown.append(mi)

## 鏡頭要離多遠，整台才剛好放進框裡，轉一圈都不會超出。每塊零件的外框取八個角，每個角轉一圈是一個圓；
## 透視是近大遠小，所以圓上每一點各自反推需要的距離（在畫面上的偏移 ÷ 深度 不超過視角），取最遠的那個
func _fit_away(center: Vector3) -> float:
	var rings := {}                                 # [高度, 離中軸多遠]，取到 5 公分，左右對稱的零件只算一次
	for mi: MeshInstance3D in unit.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.name == "Ident" or not mi.is_visible_in_tree():
			continue
		var box := mi.mesh.get_aabb()
		for i in 8:
			var q := mi.global_transform * box.get_endpoint(i) - center
			rings[Vector2i(roundi(q.y * 20.0), ceili(Vector2(q.x, q.z).length() * 20.0))] = true
	var tan_y := tan(deg_to_rad(view.camera.fov / 2.0))
	var tan_x := tan_y * size.x / maxf(1.0, size.y) * ROOM
	var toward := Vector3(0, sin(TILT), cos(TILT))        # 從模型中心往鏡頭
	var up := Vector3(0, cos(TILT), -sin(TILT))
	var out := 1.0
	for ring: Vector2i in rings:
		for k in 13:                                     # 左右對稱，算半圈就好
			var a := PI * k / 12.0
			var q := Vector3(sin(a) * ring.y, ring.x, cos(a) * ring.y) / 20.0
			out = maxf(out, q.dot(toward) + maxf(absf(q.dot(up)) / (tan_y * HIGH), absf(q.x) / tan_x))
	return out

## 這個部位（或整台）現在在哪裡、多大：[中心, 半徑]。整台只算看得到的零件（飛彈井裡的導彈平常是藏起來的）
func _bounds(key: String) -> Array:
	var box := AABB()
	var first := true
	var list: Array = (unit.parts[key] as Part).meshes if key != "all" else unit.find_children("*", "MeshInstance3D", true, false)
	for mi: MeshInstance3D in list:
		if mi.mesh == null or mi.name == "Ident" or not mi.is_inside_tree() or (key == "all" and not mi.is_visible_in_tree()):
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

## tag＝部位的鑰匙；裡面的機構後面多一段 ":works"
func _dress(m: ShaderMaterial, tag: String, eye: Vector3, surface: bool) -> void:
	var key := tag.get_slice(":", 0)
	var works := tag.ends_with(":works")
	var p: Part = unit.parts.get(key)
	var focused := focus_key != "all" and key == focus_key
	var other := focus_key != "all" and not focused
	# 切外殼（本體與外掛裝甲板）。別的機件擋在前面也不切——砲管被切掉一截看起來像扭曲變形（主人 2026-12-23）。
	# 裡面做了機構的車，砲塔、尾艙、引擎甲板也是外殼：看它們的時候自己也切開，機構留著
	var case := _inside and p != null and CASES.has(str(p.info.get("role", "")))
	var cutting := focus_key != "all" and not works and (case or (other and (p == null or p.main or p.kind == "plate")))
	var small: float = float(_bounds(focus_key)[1]) if cutting else 0.0
	m.set_shader_parameter("cut_r", clampf(small, 0.5, _whole * 0.5) * (0.8 if case and focused else 1.2) if cutting and not solo else 0.0)
	m.set_shader_parameter("cut_eye", eye)
	m.set_shader_parameter("cut_at", _aim)
	var shell := (p == null or p.main or case) and not works
	# 看引擎艙時帶出車裡的機構，看砲塔、尾艙、主砲時帶出砲塔裡的：單獨檢視與描邊都一起留著
	var role := str((unit.parts[focus_key] as Part).info.get("role", "")) if focus_key != "all" else ""
	var kin := works and p != null and (role == "eng" if p.main else role in ["tur", "feed", "gun"])
	# 編號分身（描邊用）：對焦時只留對焦的部位，描邊就只框住它，等於把它標出來；也不會在切口邊緣描出雜點
	m.set_shader_parameter("ghost", 1.0 if (other and not kin and (solo or not surface)) else (0.62 if mode == "xray" and shell and not focused else 0.0))
	if surface:
		m.set_shader_parameter("armor", (_armor_of(p) if p else Vector4(1, 1, 1, 1)) if mode == "armor" else Vector4.ZERO)
		m.set_shader_parameter("armor_fwd", (unit.get_node(unit.data.root) as Node3D).global_transform.basis.z)
		m.set_shader_parameter("armor_pen", PEN)
		m.set_shader_parameter("plain", 0.0 if mode == "color" else 1.0)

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
	if _dragging or not _touches.is_empty():
		_yaw_goal = NAN
	elif not is_nan(_yaw_goal):
		yaw = lerp_angle(yaw, _yaw_goal, minf(1.0, dt * 4.0))
	_ink.set_shader_parameter("ink", 1.0 if mode == "normal" or mode == "xray" else 0.0)
	_ink.set_shader_parameter("lit", 0.0 if focus_key == "all" else 1.0)
	var now := _bounds(focus_key)
	var want: Vector3 = now[0]
	var reach := _part
	if focus_key == "all" and float(now[1]) > _whole * 1.08:      # 動作讓它變高變長很多（雲梯升起來）：鏡頭跟著退，整台都要在畫面裡
		reach = minf(float(now[1]) * 1.18, maxf(36.0, _whole * 1.4))
	# 鏡頭緊跟著機體走，只有「看哪個部位」是慢慢移過去的：整個用追的，跑得快的小型機會落在框外
	if _snap:
		_aim = want
		_reach = reach
		_snap = false
	else:
		_aim = (_aim + unit.pos - _was).lerp(want, minf(1.0, dt * 4.0))
		_reach = lerpf(_reach, reach, minf(1.0, dt * 4.0))
	_was = unit.pos
	var d := _away * _reach / _whole * zoom
	var eye := _aim + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * d
	eye.y = maxf(eye.y, 0.4)
	view.camera.look_at_from_position(eye, _aim)
	var cam := view.camera.global_position
	if unit is AllyRoster.AllyUnit:                   # 看部位、看透視的時候人先離開，不然擋在前面
		for p in (unit as AllyRoster.AllyUnit).people:
			p.inside = focus_key != "all" or mode == "xray"
	for key: String in unit.materials:              # 表面材質的鑰匙是「部位/色票」
		_dress(unit.materials[key], key.get_slice("/", 0), cam, true)
	for t: Array in _twins:
		_dress(t[0], t[1], cam, false)
