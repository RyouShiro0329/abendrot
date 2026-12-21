class_name TitleScreen
extends Control
## 開始畫面（照舊版 outpost.js 的做法簡化）：封面圖鋪滿、下雨、偶爾閃電，標題與按鈕依序淡入；背景是循環的雷雨聲。
## 雨分三層（遠的細而淡、近的粗而快），範圍只在封面右邊的天空與水面那一塊；閃電照 24 秒一輪的時間表，和雷雨聲檔的長度一樣。
## 還沒搬：封面上的火光、煙柱、水面漣漪、屋簷滴水，以及照封面亮度算的閃電受光圖（這裡只把整張圖提亮）。

signal start
signal book

const COVER := Vector2(1774, 887)
const LAYERS := [[990, 0.78, 0.21, 5.0, 0.78], [450, 1.32, 0.31, 15.0, 1.36], [110, 1.94, 0.39, 25.0, 1.94]]   # 數量、線寬、濃度、長度、速度

var _t := 0.0
var _drops: Array = []           # [x, y, 層, 亂數]
var _cover: Texture2D
var _font: FontFile
var _px: FontFile
var _buttons: VBoxContainer
var _updater: ApkUpdater
var _update_bar: PanelContainer
var _update_label: Label
var _update_url := ""

func _ready() -> void:
	_cover = load("res://assets/title/abendrot.webp")
	_font = load("res://assets/title/title.woff2")
	_px = UiTheme.font()
	for layer in LAYERS.size():
		for i in int(LAYERS[layer][0]):
			_drops.append([randf_range(630.0, 1860.0), randf_range(0.0, 660.0), layer, randf()])
	_buttons = VBoxContainer.new()
	add_child(_buttons)
	_buttons.add_child(UiTheme.button("開始", func(): start.emit()))
	_buttons.add_child(UiTheme.button("戰地百科", func(): book.emit()))
	_buttons.modulate.a = 0.0
	_build_update_bar()
	get_viewport().size_changed.connect(_place)
	_place()
	if DevArgs.has("menu"):            # 開發用：拍選單畫面時直接跳到淡入完成
		_t = 9.0
	Sound.i.loop("storm", "res://assets/title/storm.ogg", 0.62, true)
	_updater = ApkUpdater.new()
	add_child(_updater)
	_updater.update_available.connect(_on_update_available)
	_updater.check()

func _build_update_bar() -> void:
	_update_bar = PanelContainer.new()
	_update_bar.visible = false
	var row := HBoxContainer.new()
	_update_bar.add_child(row)
	_update_label = UiTheme.label("", UiTheme.YELLOW)
	_update_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(_update_label)
	row.add_child(UiTheme.button("下載更新", func():
		if _update_url != "":
			OS.shell_open(_update_url)
	))
	row.add_child(UiTheme.button("×", func():
		ApkUpdater.dismiss()
		_update_bar.visible = false
	))
	add_child(_update_bar)

func _on_update_available(remote_code: int, _remote_name: String, url: String) -> void:
	_update_url = url
	_update_label.text = "有新版本（第 %d 版）" % remote_code
	_update_bar.visible = true
	_place()

func _exit_tree() -> void:
	Sound.i.loop("storm", "", 0.0, false)

func _place() -> void:
	size = get_viewport_rect().size
	theme = UiTheme.make(size)
	var tall := size.y > size.x
	_buttons.size = Vector2(size.x * (0.7 if tall else 0.3), 0)
	_buttons.position = Vector2(size.x * (0.15 if tall else 0.06), size.y * (0.7 if tall else 0.62))
	if _update_bar != null and _update_bar.visible:
		var bar_size := _update_bar.get_combined_minimum_size()
		_update_bar.size = bar_size
		var margin := maxf(12.0, minf(size.x, size.y) * 0.03)
		if tall:
			_update_bar.position = Vector2((size.x - bar_size.x) * 0.5, margin)
		else:
			_update_bar.position = Vector2(size.x - bar_size.x - margin, margin)

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		_t = maxf(_t, 9.0)             # 點一下就跳過淡入

static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

static func _pulse(t: float, at: float, width: float) -> float:
	return maxf(0.0, 1.0 - absf(t - at) / width)

func _process(dt: float) -> void:
	_t += dt
	_buttons.modulate.a = _ease((_t - 3.56) / 1.21)
	queue_redraw()

func _draw() -> void:
	var tt := fmod(_t, 24.0)
	var flash := _pulse(tt, 1.74, 0.26) + 0.38 * _pulse(tt, 1.95, 0.27) + 0.86 * _pulse(tt, 14.68, 0.38)
	# 封面鋪滿畫面（照舊版對齊在圖的 75%、48% 處）
	var k := maxf(size.x / COVER.x, size.y / COVER.y)
	var shown := COVER * k
	var origin := Vector2((size.x - shown.x) * 0.75, (size.y - shown.y) * 0.48)
	var show := 0.03 + 0.97 * _ease(_t / 1.65)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.075, 0.082, 0.086))
	draw_texture_rect(_cover, Rect2(origin, shown), false, Color(show + flash * 0.5, show + flash * 0.55, show + flash * 0.6, 1.0))
	# 雨
	var wind := 0.033 + 0.027 * sin(_t * 0.85)
	for d: Array in _drops:
		var layer: Array = LAYERS[int(d[2])]
		var speed := (float(layer[4]) + 0.48 * float(d[3])) * 620.0
		var y := fmod(float(d[1]) + _t * speed, 660.0)
		var x := float(d[0]) - y * wind * 6.0
		var length := float(layer[3]) * (0.52 + float(d[3]))
		var a := origin + Vector2(x, y) * k
		draw_line(a, a + Vector2(-wind * 6.0, 1.0) * length * k, Color(0.84, 0.9, 0.93, (float(layer[2]) + flash * 0.14) * show), maxf(1.0, float(layer[1]) * k))
	# 左邊壓暗，字才看得清楚
	draw_polygon([Vector2.ZERO, Vector2(size.x * 0.6, 0), Vector2(size.x * 0.6, size.y), Vector2(0, size.y)], [Color(0.035, 0.043, 0.063, 0.65 * show), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.035, 0.043, 0.063, 0.65 * show)])
	var tall := size.y > size.x
	var left := size.x * (0.15 if tall else 0.06)
	var top := size.y * (0.42 if tall else 0.2)
	var big := int(size.x * (0.13 if tall else 0.072))
	var small := maxi(12, int(big * 0.2))
	draw_string(_px, Vector2(left, top), "A B E N D R O T", HORIZONTAL_ALIGNMENT_LEFT, -1, small, Color(0.95, 0.81, 0.56, _ease((_t - 1.65) / 1.28)))
	draw_string(_font, Vector2(left, top + big * 1.15), "往日餘暉", HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(0.95, 0.9, 0.8, _ease((_t - 2.56) / 1.44)))
