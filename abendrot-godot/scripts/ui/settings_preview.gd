class_name SettingsPreview
extends SubViewportContainer
## 設定頁的畫面預覽（照舊版 game.js 的 pvInit／pvDraw）：用遊戲本身的畫法，循環播放座機、一台敵機、
## 敵機旁邊每 2.6 秒一次爆炸、敵機身上一直冒的煙與火，鏡頭在兩台之間慢慢來回擺。
## 切換像素大小、抖色、描邊、原始 3D、畫面震動時，馬上看得到差別（設定頁每次重排都會重新 Game.apply）。

var view := PixelView.new()
var _stage := SubViewport.new()
var _fx := Fx.new()
var _t := 0.0
var _boom_t := 0.4
var _smoke_t := 0.0
var _shake := 0.0
var _ground := 0.0

func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.handle_input_locally = false
	_stage.audio_listener_enable_2d = false
	add_child(_stage)
	_stage.add_child(view)

func _ready() -> void:
	view.add_sun()
	var terrain := Terrain.new()
	view.world.add_child(terrain)
	var data := TerrainData.noise(30.0, 1, 1.0)        # 舊版：60 公尺見方的一小塊起伏地面，草地顏色
	data.ground = Image.create(30, 30, false, Image.FORMAT_RGBA8)
	data.ground.fill(Color8(116, 136, 80, 0))
	data.ground_origin = Vector2(-30, -30)
	data.ground_size = Vector2(60, 60)
	terrain.build(data)
	Gfx.terrain = terrain
	view.camera.far = 120.0
	view.camera.fov = 40.0
	var me := PlayerBuilder.build(Game.loadout.mod)
	view.world.add_child(me)
	me.place(0.0, 0.0, 0.5)
	var foe := UnitCatalog.make(0)                        # 舊版預覽用的是預設敵機（掘墓者 甲型）
	view.world.add_child(foe)
	foe.place(5.0, 7.5, 0.6 + PI)
	view.world.add_child(_fx)
	Game.apply(view)

func _h(x: float, z: float) -> float:
	return Gfx.height(x, z)

func _process(dt: float) -> void:
	_t += dt
	_boom_t -= dt
	if _boom_t <= 0.0:
		_boom_t = 2.6
		var a := randf() * TAU
		var x := 2.5 + cos(a) * 1.5
		var z := 4.5 + sin(a) * 1.5
		_fx.boom(Vector3(x, _h(x, z), z), 0.6)
		if bool(Game.settings.get("shk", true)):
			_shake = 0.35
	_smoke_t -= dt
	if _smoke_t <= 0.0:                                   # 敵機身上的煙與火
		_smoke_t = 0.12
		var p := Vector3(7.5, _h(7.5, 5.5) + 0.4, 5.5)
		_fx.smoke(p, 1, 0.9, Fx.SMOKE, 2.4, 1.4)
		if randf() < 0.5:
			_fx.fire(p - Vector3(0, 0.4, 0), 0.65)
	_shake *= exp(-dt * 8.0)
	var asp := float(_stage.size.x) / maxf(1.0, float(_stage.size.y))   # 視角照舊版：寬的預覽窗也不會拉得太近
	view.camera.fov = minf(50.0, rad_to_deg(2.0 * atan(tan(0.68) / asp)))
	# 鏡頭：看兩台之間，角度在 1.2±0.45 之間慢慢擺，距離 13 公尺、高 3.2 公尺
	var a := 1.2 + sin(_t * 0.25) * 0.45
	var c := Vector3(2.5, _h(2.5, 3.8) + 1.8, 3.8)
	var jitter := Vector3(randf_range(-_shake, _shake), randf_range(-_shake, _shake), 0)
	view.camera.look_at_from_position(c + Vector3(-sin(a) * 13.0, 3.2, -cos(a) * 13.0) + jitter, c)
