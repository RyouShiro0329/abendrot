class_name PixelView
extends Node
## 像素畫面：把 3D 世界畫成低解析度的「顏色」和「編號」兩張圖，做後製，再整數倍放大到螢幕。
## 用法：把看得見的東西加到 world 底下，鏡頭設定 camera 的位置即可。

## 主人 2026-12-20 指定的畫面設定：細像素、抖色關、描邊開、像素後製開。
## 舊版設定的對應值：像素大小 細＝320、中＝230、粗＝150；抖色 原本＝1、弱＝0.4、關＝0。
const FAR := 170.0               # 主鏡頭看多遠（公尺）

var pixel_size := 320.0          # 畫布短邊（直向）；橫向乘 1.25
var world: Node3D
var camera: Camera3D

var _view: SubViewport           # 顏色畫面
var _ident: SubViewport          # 編號畫面
var _ident_cam: Camera3D
var _screen: TextureRect
var _post: ShaderMaterial

func _init() -> void:
	process_priority = 100       # 等鏡頭這一幀移動完，再把編號畫面的鏡頭對齊
	_screen = TextureRect.new()
	_screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_screen.stretch_mode = TextureRect.STRETCH_SCALE
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.msaa_3d = Viewport.MSAA_DISABLED
	add_child(_view)
	_ident = SubViewport.new()
	_ident.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.add_child(_ident)      # 放在顏色畫面底下：共用同一個 3D 世界，而且會先畫好
	_screen.texture = _view.get_texture()

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	env.ambient_light_energy = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR

	world = Node3D.new()
	world.name = "World"
	_view.add_child(world)
	camera = Camera3D.new()
	camera.environment = env
	camera.near = 2.0
	camera.far = FAR
	camera.cull_mask = Gfx.LAYER_COLOR | Gfx.LAYER_POST
	_view.add_child(camera)
	_ident_cam = Camera3D.new()
	_ident_cam.environment = env
	_ident_cam.cull_mask = Gfx.LAYER_IDENT
	_ident.add_child(_ident_cam)

	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	quad.mesh = qm
	quad.layers = Gfx.LAYER_POST
	quad.extra_cull_margin = 16384.0
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_post = ShaderMaterial.new()
	_post.shader = preload("res://shaders/post.gdshader")
	_post.set_shader_parameter("id_tex", _ident.get_texture())
	quad.material_override = _post
	camera.add_child(quad)

func _ready() -> void:
	if DevArgs.has("debug"):
		_post.set_shader_parameter("debug", int(DevArgs.number("debug")))
	get_viewport().size_changed.connect(resize)
	resize()

## 加一盞太陽（平行光，硬邊陰影）
func add_sun() -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.0       # 0.6 時大片弧面近看會有一排排小三角形暗點（自己遮到自己）；再大就只是少掉細部陰影，2.0 整台變平
	sun.light_cull_mask = Gfx.LAYER_COLOR
	world.add_child(sun)
	sun.look_at_from_position(Gfx.SUN * 50.0, Vector3.ZERO)
	return sun

func set_dither(strength: float) -> void:
	RenderingServer.global_shader_parameter_set("px_dither", strength)

func set_outline(on: bool) -> void:
	_post.set_shader_parameter("lines", 1.0 if on else 0.0)

## 原始 3D（測試用）：關掉描邊與顏色分階，看後製之前的畫面
func set_raw(on: bool) -> void:
	_post.set_shader_parameter("quant", 0.0 if on else 1.0)
	if on:
		_post.set_shader_parameter("lines", 0.0)

## 濃霧：霧從 near 公尺開始、到 far 公尺全白；near 給負的就恢復平常
func set_fog(near: float, far_at: float) -> void:
	_post.set_shader_parameter("fog_range", Vector2(near, far_at))

## 遮住畫面（開遊戲預熱時用，見 render/preheat.gd）：3D 照樣在畫，只是不顯示
func set_covered(on: bool) -> void:
	_screen.visible = not on

## 停止算繪 3D（整個被別的東西蓋住時省電），畫面停在最後一格；false 就接著畫
func rest(on: bool) -> void:
	var mode := SubViewport.UPDATE_DISABLED if on else SubViewport.UPDATE_ALWAYS
	_view.render_target_update_mode = mode
	_ident.render_target_update_mode = mode

## 當背景用（選單後面的機庫）：畫在其他介面的下面
func send_back() -> void:
	_screen.z_index = -10

## 當插圖用（戰地百科）：天空變成透明，顏色交給這個材質處理（shaders/book_ink.gdshader）
func show_as_figure(look: ShaderMaterial) -> void:
	_post.set_shader_parameter("keyed", 1.0)
	look.set_shader_parameter("id_tex", _ident.get_texture())
	_screen.material = look

## 畫布一個像素放大成幾個螢幕像素（受損圖照這個倍數畫，像素粗細才和戰場一致）
func pixel_scale() -> float:
	return _screen.size.x / maxf(1.0, float(_view.size.x))

func is_landscape() -> bool:
	return _view.size.x > _view.size.y

## 畫布大小：短邊約 pixel_size 像素（橫向乘 1.25），整數倍放大到螢幕，不做平滑
func resize() -> void:
	var win := get_viewport().get_visible_rect().size   # 所在的畫面（直拿時是轉過 90 度的舞台），不是整個視窗
	var land := win.x > win.y
	var k := maxf(1.0, roundf(minf(win.x, win.y) / (pixel_size * (1.25 if land else 1.0))))
	var size := Vector2i(ceili(win.x / k), ceili(win.y / k))
	_view.size = size
	_ident.size = size
	_screen.position = Vector2.ZERO
	_screen.size = Vector2(size) * k
	camera.fov = 34.0 if land else 50.0

func _process(_dt: float) -> void:
	_ident_cam.global_transform = camera.global_transform
	_ident_cam.fov = camera.fov
	_ident_cam.near = camera.near
	_ident_cam.far = camera.far
	_post.set_shader_parameter("far", camera.far)

## 世界座標 → 螢幕座標（介面用）
func to_screen(world_pos: Vector3) -> Vector2:
	return camera.unproject_position(world_pos) * (_screen.size / Vector2(_view.size))

## 螢幕座標 → 從鏡頭射出去的射線（起點、方向），點畫面選敵人用
func screen_ray(screen_pos: Vector2) -> Array[Vector3]:
	var q := screen_pos * (Vector2(_view.size) / _screen.size)
	return [camera.project_ray_origin(q), camera.project_ray_normal(q)]

func is_in_front(world_pos: Vector3) -> bool:
	return not camera.is_position_behind(world_pos)

## 存一張螢幕截圖（開發用）
func save_shot(path: String) -> void:
	var img := get_tree().root.get_texture().get_image()
	if img:                          # 不開畫面執行時（測試）拿不到影像，略過
		img.save_png(path)
