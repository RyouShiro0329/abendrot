extends Node
## 戰場場景：低解析度的 3D 畫面（顏色＋編號兩張）、後製、鏡頭、操作。

## 主人 2026-12-20 指定的畫面設定：細像素、抖色關、描邊開、像素後製開。
## 舊版設定的對應值：像素大小 細＝320、中＝230、粗＝150；抖色 原本＝1、弱＝0.4、關＝0（px_dither，在專案設定的著色器全域變數）
const BASE_PX := 320.0            # 畫布短邊（直向）；橫向乘 1.25
const UNITS := ["totengraeber_a", "totengraeber_b", "bestatter", "grabwaechter", "totenglocke", "mg_bunker"]

var view: SubViewport            # 顏色畫面
var ident: SubViewport           # 編號畫面
var screen: TextureRect
var cam: Camera3D
var cam_ident: Camera3D
var post: ShaderMaterial
var world: Node3D
var player: Unit
var orbit := 0.0                 # 鏡頭繞座機的角度
var pitch_off := -0.3            # 俯角修正（定案值）
var zoom := 1.0
var move := Vector2.ZERO         # 搖桿輸入
var _stick_id := -1
var _stick_from := Vector2.ZERO
var _look_id := -1
var _shot := ""
var _frames := 0

func _ready() -> void:
	screen = TextureRect.new()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.stretch_mode = TextureRect.STRETCH_SCALE
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	view = SubViewport.new()
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_DISABLED
	add_child(view)
	ident = SubViewport.new()
	ident.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	ident.use_hdr_2d = false  # 編號要原值保存；一般 8 位元畫面會把很小的數值吃掉（已實測）
	view.add_child(ident)        # 放在顏色畫面底下：共用同一個 3D 世界，而且會先畫好
	screen.texture = view.get_texture()

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	env.ambient_light_energy = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR

	world = Node3D.new()
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 90.0
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.0
	sun.light_cull_mask = Gfx.LAYER_COLOR
	world.add_child(sun)
	sun.look_at_from_position(Gfx.SUN * 50.0, Vector3.ZERO)

	cam = Camera3D.new()
	cam.environment = env
	cam.near = 2.0
	cam.far = 170.0
	cam.cull_mask = Gfx.LAYER_COLOR | Gfx.LAYER_POST
	view.add_child(cam)
	cam_ident = Camera3D.new()
	cam_ident.environment = env
	cam_ident.near = 2.0
	cam_ident.far = 170.0
	cam_ident.cull_mask = Gfx.LAYER_IDENT
	ident.add_child(cam_ident)

	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	quad.mesh = qm
	quad.layers = Gfx.LAYER_POST
	quad.extra_cull_margin = 16384.0
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	post = ShaderMaterial.new()
	post.shader = preload("res://shaders/post.gdshader")
	post.set_shader_parameter("id_tex", ident.get_texture())
	quad.material_override = post
	cam.add_child(quad)

	var ter := Terrain.new()
	world.add_child(ter)
	ter.build(140.0, 7)
	Gfx.terrain = ter

	player = _spawn("player", 0.0, 0.0, 0.0)
	var a := 0.0
	for i in UNITS.size():
		a = TAU * i / UNITS.size() + 0.5
		_spawn(UNITS[i], sin(a) * 22.0, cos(a) * 22.0 + 14.0, a + PI)

	var args := OS.get_cmdline_user_args()
	if OS.has_feature("web"):   # 網頁版用網址參數，例如 ?debug=1&orbit=0.5
		for kv in str(JavaScriptBridge.eval("location.search.slice(1)")).split("&", false):
			args.append("--" + kv)
	for arg in args:
		if arg.begins_with("--shot="):
			_shot = arg.trim_prefix("--shot=")
		elif arg.begins_with("--debug="):
			post.set_shader_parameter("debug", int(arg.trim_prefix("--debug=")))
		elif arg.begins_with("--orbit="):
			orbit = float(arg.trim_prefix("--orbit="))
		elif arg.begins_with("--zoom="):
			zoom = float(arg.trim_prefix("--zoom="))
	get_tree().root.size_changed.connect(_resize)
	_resize()

func _spawn(kind: String, x: float, z: float, facing: float) -> Unit:
	var u: Unit = load("res://units/%s.scn" % kind).instantiate()
	world.add_child(u)
	u.place(x, z, facing)
	return u

## 畫布大小：短邊約 BASE_PX 像素（橫向乘 1.25），整數倍放大到螢幕，不做平滑
func _resize() -> void:
	var win := Vector2(get_tree().root.size)
	var land := win.x > win.y
	var k := maxf(1.0, roundf(minf(win.x, win.y) / (BASE_PX * (1.25 if land else 1.0))))
	var size := Vector2i(ceili(win.x / k), ceili(win.y / k))
	view.size = size
	ident.size = size
	screen.position = Vector2.ZERO
	screen.size = Vector2(size) * k
	cam.fov = 34.0 if land else 50.0
	cam_ident.fov = cam.fov

func _process(dt: float) -> void:
	var key := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var inp := move if move.length() > 0.05 else key
	var a := orbit
	# 搖桿方向以鏡頭為準：往上推＝往畫面深處走
	var dir := Vector3(sin(a), 0, cos(a)) * -inp.y + Vector3(-cos(a), 0, sin(a)) * inp.x
	player.vel = player.vel.lerp(dir * 5.5, minf(1.0, dt * 4.0))
	if dir.length() > 0.1:
		player.yaw = rotate_toward(player.yaw, atan2(dir.x, dir.z), dt * 2.2)
	player.aim_yaw = orbit
	_camera(dt)
	if _shot != "":
		_frames += 1
		if _frames == 90:
			get_tree().root.get_texture().get_image().save_png(_shot)
			get_tree().quit()

## 主鏡頭（照舊版定案的取景）：注視座機前方約 12 公尺、高 1.1 公尺的點；
## 距離是 19＋取景深度 30×0.85＝44.5 公尺（直向 17＋30×0.78），俯角 0.8＋修正。
const CAM_DEPTH := 30.0
var _cam_target := Vector3.INF

func _camera(dt: float) -> void:
	var land := view.size.x > view.size.y
	var fw := Vector3(sin(orbit), 0, cos(orbit))
	var lead := (0.5 if land else 0.59) * minf(1.0, 24.0 / CAM_DEPTH) * clampf((zoom - 0.42) / 0.5, 0.0, 1.0)
	var mid := player.pos + fw * CAM_DEPTH * lead + Vector3(0, 1.1 + clampf(1.0 - zoom, 0.0, 0.5) * 2.0, 0)
	_cam_target = mid if _cam_target == Vector3.INF else _cam_target.lerp(mid, minf(1.0, dt * 3.0))
	var target := _cam_target
	var dist := ((19.0 + CAM_DEPTH * 0.85) if land else (17.0 + CAM_DEPTH * 0.78)) * zoom
	var pt := clampf((0.8 if land else 0.9) + pitch_off, 0.06, 1.4)
	var low := clampf((0.55 - pt) / 0.45, 0.0, 1.0)
	var p := target + Vector3(-sin(orbit) * cos(pt) * dist - cos(orbit) * low * 5.5 * zoom, sin(pt) * dist + low * 3.0, -cos(orbit) * cos(pt) * dist + sin(orbit) * low * 5.5 * zoom)
	p.y = maxf(p.y, Gfx.height(p.x, p.z) + 1.2)
	cam.look_at_from_position(p, target)
	cam_ident.global_transform = cam.global_transform

func _unhandled_input(ev: InputEvent) -> void:
	var w := float(get_tree().root.size.x)
	if ev is InputEventScreenTouch:
		if ev.pressed:
			if ev.position.x < w * 0.4 and _stick_id < 0:
				_stick_id = ev.index
				_stick_from = ev.position
			elif _look_id < 0:
				_look_id = ev.index
		else:
			if ev.index == _stick_id:
				_stick_id = -1
				move = Vector2.ZERO
			if ev.index == _look_id:
				_look_id = -1
	elif ev is InputEventScreenDrag:
		if ev.index == _stick_id:
			move = ((ev.position - _stick_from) / (w * 0.07)).limit_length(1.0)
		elif ev.index == _look_id:
			orbit -= ev.relative.x * 0.006
			pitch_off = clampf(pitch_off + ev.relative.y * 0.004, -0.6, 0.5)
	elif ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
		orbit -= ev.relative.x * 0.006
		pitch_off = clampf(pitch_off + ev.relative.y * 0.004, -0.6, 0.5)
