class_name TitleScreen
extends Control
## 開始畫面（照舊版 outpost.js 的做法簡化）：封面圖鋪滿、下雨、偶爾閃電，標題與按鈕依序淡入；背景是循環的雷雨聲。
## 版面照舊版：— ABENDROT — 加大標題與菱形分隔線，金色「橫向全螢幕開始」、下面「直接開始｜戰地百科」，網頁版再加雲端存檔兩鍵；右下角雷雨聲開關。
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
var _buttons: Control
var _quiet := false
var _updater: ApkUpdater
var _update_bar: PanelContainer
var _update_label: Label
var _update_button: Button
var _update_close: Button
var _update_kind := ""
var _update_code := 0
var _update_state := ""           # ready 可以按更新、loading 下載中、done 下載好了等重新啟動

func _ready() -> void:
	_cover = load("res://assets/title/abendrot.webp")
	_font = load("res://assets/title/title.woff2")
	_px = UiTheme.font()
	for layer in LAYERS.size():
		for i in int(LAYERS[layer][0]):
			_drops.append([randf_range(630.0, 1860.0), randf_range(0.0, 660.0), layer, randf()])
	_buttons = Control.new()
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_buttons)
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
	_updater.progress.connect(_on_update_progress)
	_updater.finished.connect(_on_update_finished)
	ApkUpdater.confirm_boot()          # 開到標題畫面了＝這份遊戲內容能用（遊戲內更新的開機確認）
	_updater.check()

## 更新列（Android）：有新版時出現。平常是遊戲內更新——按「更新」在遊戲裡下載、顯示進度，完成後按「重新啟動」就是新版；
## App 本體換代的那幾次才要重新安裝 APK（按鍵變成「下載新版」，開瀏覽器）。邏輯在 ui/apk_updater.gd。
func _build_update_bar() -> void:
	_update_bar = PanelContainer.new()
	_update_bar.visible = false
	var row := HBoxContainer.new()
	_update_bar.add_child(row)
	_update_label = UiTheme.label("", UiTheme.YELLOW)
	_update_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(_update_label)
	_update_button = UiTheme.button("更新", _on_update_pressed)
	row.add_child(_update_button)
	_update_close = UiTheme.button("×", func():
		ApkUpdater.dismiss()
		_update_bar.visible = false
	)
	row.add_child(_update_close)
	add_child(_update_bar)

func _on_update_available(remote_code: int, _remote_name: String, kind: String) -> void:
	_update_kind = kind
	_update_code = remote_code
	_update_state = "ready"
	_update_label.text = "有新版本（第 %d 版）" % remote_code if kind == "pack" else "有新版本（第 %d 版），這次要重新安裝 App" % remote_code
	_update_button.text = "更新" if kind == "pack" else "下載新版"
	_update_bar.visible = true
	_place()
	if DevArgs.has("autoupdate") and kind == "pack":      # 開發用：不用按，直接開始下載
		_on_update_pressed()

func _on_update_pressed() -> void:
	if _update_kind != "pack":
		OS.shell_open(ApkUpdater.APK_URL)
	elif _update_state == "done":
		_updater.restart()
	elif not _updater.busy:
		_update_state = "loading"
		_update_button.disabled = true
		_update_close.visible = false
		_update_label.text = "下載更新中…"
		_updater.download()
		_place()

func _on_update_progress(done_bytes: int, total_bytes: int) -> void:
	if total_bytes > 0:
		_update_label.text = "下載更新中 %d%%（%.0f／%.0f MB）" % [roundi(100.0 * done_bytes / total_bytes), done_bytes / 1048576.0, total_bytes / 1048576.0]

func _on_update_finished(ok: bool, message: String) -> void:
	_update_state = "done" if ok else "ready"
	_update_button.disabled = false
	_update_close.visible = not ok
	_update_button.text = "重新啟動" if ok else "重試"
	_update_label.text = "第 %d 版下載好了，重新啟動後生效" % _update_code if ok else "更新失敗：%s" % message
	_place()

func _exit_tree() -> void:
	Sound.i.loop("storm", "", 0.0, false)

## 舊版 800×360 畫面上的 v 個 CSS 像素
func P(v: float) -> float:
	return UiTheme.px(size, v)

func _place() -> void:
	size = get_viewport_rect().size
	theme = UiTheme.make(size)
	for c in _buttons.get_children():
		c.free()
	_buttons.size = size
	var x := P(70)
	# 金色主鍵：橫向全螢幕開始
	var g1 := _plain_button(func():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		if OS.has_feature("web"):
			JavaScriptBridge.eval("try{screen.orientation.lock('landscape').catch(()=>{})}catch(e){}")
		else:
			DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
		start.emit())
	var gs := StyleBoxTexture.new()
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color8(243, 215, 163), Color8(209, 172, 115)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.0, 0.35)
	gt.fill_to = Vector2(1.0, 0.65)
	gs.texture = gt
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		g1.add_theme_stylebox_override(st, gs)
	g1.position = Vector2(x, P(186))
	g1.size = Vector2(P(229), P(44))
	var edge := Panel.new()
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.add_theme_stylebox_override("panel", UiTheme.box(Color(0, 0, 0, 0), Color8(244, 219, 166)))
	g1.add_child(edge)
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label_with_icon(g1, "橫向全螢幕開始", 17.28, 2.76, Color8(36, 28, 20), "full")
	_buttons.add_child(g1)
	# 直接開始｜戰地百科
	var g2 := _plain_button(func(): start.emit())
	g2.position = Vector2(x, P(234))
	g2.size = Vector2(P(115), P(44))
	_label_with_icon(g2, "直接開始", 14.4, 1.44, Color8(245, 233, 210), "play")
	_buttons.add_child(g2)
	var g3 := _plain_button(func(): book.emit())
	g3.position = Vector2(x + P(115), P(234))
	g3.size = Vector2(P(115), P(44))
	_label_with_icon(g3, "戰地百科", 14.4, 1.44, Color8(245, 233, 210), "book")
	_buttons.add_child(g3)
	var bar := ColorRect.new()
	bar.color = Color8(218, 184, 120, 110)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.position = Vector2(x + P(115), P(234) + P(12))
	bar.size = Vector2(maxf(1.0, P(0.7)), P(20))
	_buttons.add_child(bar)
	# 雲端存檔（網頁版與 Android 版）
	if CloudSave.available():
		var line := ColorRect.new()
		line.color = Color8(218, 184, 120, 102)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.position = Vector2(x, P(283))
		line.size = Vector2(P(229), 1)
		_buttons.add_child(line)
		var note := UiTheme.label("雲端存檔（也可直接開始，稍後在設定綁定）", Color8(234, 208, 155), roundi(P(10.4)))
		note.add_theme_font_override("font", UiTheme.serif(true))
		note.autowrap_mode = TextServer.AUTOWRAP_OFF
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.position = Vector2(x, P(287))
		note.size = Vector2(P(229), P(30))
		_buttons.add_child(note)
		var ghost := _small_button("幽靈帳號開始", false, func():
			CloudSave.call_js("ghost")
			start.emit())
		ghost.position = Vector2(x, P(322))
		ghost.size = Vector2(P(113), P(34))
		_buttons.add_child(ghost)
		var google := _small_button("Google 登入", true, func(): CloudSave.call_js("google"))
		google.position = Vector2(x + P(121), P(322))
		google.size = Vector2(P(108), P(34))
		_buttons.add_child(google)
	# 右下：雷雨聲開關
	var snd := _plain_button(func():
		_quiet = not _quiet
		Sound.i.loop("storm", "res://assets/title/storm.ogg", 0.62, not _quiet)
		_buttons.queue_redraw())
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color8(8, 9, 9, 145)
	sb.set_corner_radius_all(roundi(P(22)))
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		snd.add_theme_stylebox_override(st, sb)
	snd.position = Vector2(size.x - P(60), size.y - P(55))
	snd.size = Vector2(P(44), P(44))
	var ico := Control.new()
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ico.draw.connect(_draw_speaker.bind(ico))
	snd.add_child(ico)
	ico.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_buttons.add_child(snd)
	if _update_bar != null and _update_bar.visible:
		var bar_size := _update_bar.get_combined_minimum_size()
		_update_bar.size = bar_size
		var margin := maxf(12.0, minf(size.x, size.y) * 0.03)
		# 放在右上角版本號（基線 size.y*0.024+P(12)）下面，橫拿時才不會疊在一起
		_update_bar.position = Vector2(size.x - bar_size.x - margin, maxf(margin, size.y * 0.024 + P(30)))

func _plain_button(on_press: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.pressed.connect(func(): if Sound.i: Sound.i.click())
	b.pressed.connect(on_press)
	return b

func _small_button(text: String, main: bool, on_press: Callable) -> Button:
	var b := _plain_button(on_press)
	var st := UiTheme.box(Color8(209, 172, 115, 51) if main else Color8(22, 19, 15, 217), Color8(244, 219, 166) if main else Color8(201, 168, 117, 170))
	for k in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(k, st)
	b.text = text
	b.add_theme_font_size_override("font_size", roundi(P(11)))
	b.add_theme_font_override("font", UiTheme.spaced(P(0.88), true))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, Color8(244, 219, 166) if main else Color8(245, 233, 210))
	return b

## 按鍵上的圖示加文字，整組置中
func _label_with_icon(b: Button, text: String, fs: float, spacing: float, color: Color, icon: String) -> void:
	var font := FontVariation.new()          # 舊版這三個鍵用標題字型（只收了標題和這幾個字）
	font.base_font = _font
	font.spacing_glyph = roundi(P(spacing))
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(P(fs))).x
	var iw := P(fs * 1.05)
	var gap := P(fs * 0.55)
	var x0 := (b.size.x - iw - gap - tw) / 2.0
	var ico := Control.new()
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ico.position = Vector2(x0, (b.size.y - iw) / 2.0)
	ico.size = Vector2(iw, iw)
	ico.draw.connect(_draw_icon.bind(ico, icon, color))
	b.add_child(ico)
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", roundi(P(fs)))
	l.add_theme_color_override("font_color", color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = Vector2(x0 + iw + gap, 0)
	l.size = Vector2(tw + P(4), b.size.y)
	b.add_child(l)

## 舊版按鍵前的線條圖示：full 全螢幕四角、play 空心三角、book 打開的書
func _draw_icon(c: Control, icon: String, color: Color) -> void:
	var s := c.size.x
	var w := maxf(1.0, s * 0.09)
	match icon:
		"full":
			var k := s * 0.3
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
				var o := Vector2(corner.x * s, corner.y * s) * 0.84 + Vector2(s, s) * 0.08
				var dx := k * (1.0 if corner.x == 0 else -1.0)
				var dy := k * (1.0 if corner.y == 0 else -1.0)
				c.draw_polyline(PackedVector2Array([o + Vector2(0, dy), o, o + Vector2(dx, 0)]), color, w)
		"play":
			var pts := PackedVector2Array([Vector2(s * 0.22, s * 0.12), Vector2(s * 0.86, s * 0.5), Vector2(s * 0.22, s * 0.88), Vector2(s * 0.22, s * 0.12)])
			c.draw_polyline(pts, color, w, true)
		"book":
			var m := s * 0.5
			c.draw_polyline(PackedVector2Array([Vector2(m, s * 0.22), Vector2(s * 0.08, s * 0.14), Vector2(s * 0.08, s * 0.82), Vector2(m, s * 0.9), Vector2(s * 0.92, s * 0.82), Vector2(s * 0.92, s * 0.14), Vector2(m, s * 0.22), Vector2(m, s * 0.9)]), color, w, true)

## 右下角喇叭：開著畫聲波，關掉畫一個叉
func _draw_speaker(c: Control) -> void:
	var s := c.size.x
	var col := Color8(241, 223, 188)
	var w := maxf(1.0, s * 0.045)
	var pts := PackedVector2Array([Vector2(s * 0.26, s * 0.42), Vector2(s * 0.36, s * 0.42), Vector2(s * 0.5, s * 0.3), Vector2(s * 0.5, s * 0.7), Vector2(s * 0.36, s * 0.58), Vector2(s * 0.26, s * 0.58), Vector2(s * 0.26, s * 0.42)])
	c.draw_polyline(pts, col, w, true)
	if _quiet:
		c.draw_line(Vector2(s * 0.58, s * 0.4), Vector2(s * 0.74, s * 0.6), col, w, true)
		c.draw_line(Vector2(s * 0.74, s * 0.4), Vector2(s * 0.58, s * 0.6), col, w, true)
	else:
		c.draw_arc(Vector2(s * 0.5, s * 0.5), s * 0.12, -0.9, 0.9, 12, col, w, true)
		c.draw_arc(Vector2(s * 0.5, s * 0.5), s * 0.22, -0.9, 0.9, 16, col, w, true)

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
	# 右上角版本號（照舊版：前面一條淡出的細線）
	var vf := UiTheme.spaced(P(1.13))
	var vfs := roundi(P(11.34))
	var vw := UiTheme.serif().get_string_size(Game.VERSION, HORIZONTAL_ALIGNMENT_LEFT, -1, vfs).x + Game.VERSION.length() * roundi(P(1.13))
	var vx := size.x - size.x * 0.024 - vw
	var vy := size.y * 0.024 + P(12)
	var va := _ease((_t - 1.65) / 1.28)
	draw_string(vf, Vector2(vx, vy), Game.VERSION, HORIZONTAL_ALIGNMENT_LEFT, -1, vfs, Color8(222, 195, 148, int(255 * va)))
	draw_line(Vector2(vx - P(40), vy - P(4)), Vector2(vx - P(10), vy - P(4)), Color8(211, 173, 112, int(200 * va)), maxf(1.0, P(0.6)))
	# — ABENDROT —、標題、下面一條中間有菱形的細線（照舊版位置）
	var a1 := _ease((_t - 1.65) / 1.28)
	var a2 := _ease((_t - 2.56) / 1.44)
	var roman := UiTheme.spaced(P(9.0))
	var rfs := roundi(P(15.84))
	var rw := UiTheme.serif().get_string_size("ABENDROT", HORIZONTAL_ALIGNMENT_LEFT, -1, rfs).x + 7.0 * roundi(P(9.0))    # 字距自己加，最後一個字後面不算
	var mid := P(64) + P(241) / 2.0
	var gold := Color8(236, 200, 142, int(255 * a1))
	draw_string(roman, Vector2(mid - rw / 2.0, P(79) + P(14)), "ABENDROT", HORIZONTAL_ALIGNMENT_LEFT, -1, rfs, gold)
	var ly := P(79) + P(8.5)
	draw_line(Vector2(P(64), ly), Vector2(mid - rw / 2.0 - P(8), ly), Color(gold, gold.a * 0.75), maxf(1.0, P(0.6)))
	draw_line(Vector2(mid + rw / 2.0 + P(8), ly), Vector2(P(64) + P(241), ly), Color(gold, gold.a * 0.75), maxf(1.0, P(0.6)))
	var tf := FontVariation.new()
	tf.base_font = _font
	tf.spacing_glyph = roundi(P(7.02))
	draw_string(tf, Vector2(P(64), P(99) + P(54)), "往日餘暉", HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(P(54)), Color8(255, 244, 220, int(255 * a2)))
	var dy := P(176)
	var dc := Color8(218, 184, 120, int(150 * a2))
	draw_line(Vector2(P(64), dy), Vector2(P(305), dy), dc, maxf(1.0, P(0.6)))
	var dm := Vector2((P(64) + P(305)) / 2.0, dy)
	var r := P(3)
	draw_colored_polygon(PackedVector2Array([dm + Vector2(0, -r), dm + Vector2(r * 1.4, 0), dm + Vector2(0, r), dm + Vector2(-r * 1.4, 0)]), Color8(236, 200, 142, int(255 * a2)))
