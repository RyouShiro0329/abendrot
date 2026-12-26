class_name UiTheme
extends RefCounted
## 選單與介面共用的外觀，照舊版網頁版（tpl.html 的 #hq、#mod、#set 等樣式）：
## 明體（Noto Serif CJK TC，assets/fonts/serif*.woff2，由 tools/bake_font.py 產生）、深色半透明面板、細金邊、字距拉開。
## 尺寸一律用「螢幕高的百分之一」（舊版的 cqh）換算：px(v) 是舊版 800×360 畫面上 v 個 CSS 像素在這個螢幕上的大小。

const BG := Color(0.055, 0.059, 0.051, 0.937)       # 面板底（rgba(14,15,13,.94)）
const PANEL_LINE := Color8(141, 122, 81)
const LINE := Color8(166, 150, 113, 79)             # 按鍵細邊（#a696714f）
const TEXT := Color8(222, 217, 202)
const INK := Color8(239, 230, 204)                  # --ink
const BODY := Color8(211, 207, 195)                 # 內文
const DIM := Color8(168, 159, 134)
const HEAD := Color8(214, 189, 135)                 # 小標題
const GOLD := Color8(210, 181, 121)                 # ABENDROT
const YELLOW := Color8(255, 218, 145)               # 選中的字
const RED := Color8(224, 65, 46)
const SEL_BG := Color8(50, 44, 30)
const SEL_LINE := Color8(194, 165, 105)
const SEL_TEXT := Color8(241, 214, 155)
const BOX_BG := Color8(24, 25, 21)
const BOX_LINE := Color8(83, 77, 62)
const OFF_BG := Color8(18, 19, 16)
const OFF_LINE := Color8(48, 47, 41)
const OFF_TEXT := Color8(155, 150, 136)

static var _font: FontFile
static var _pad := 4.0           # 目前畫面的按鍵內距（make() 時記下來，select() 要用）
static var _serif: FontFile
static var _bold: FontFile
static var _sans: FontFile

## 像素字型（戰場上的小數字、受損圖等仍用它）
const BAR_W := 6.0               # 捲軸佔的寬度（含左邊留白）；清單裡自己算寬度的列要先扣掉

static func font() -> FontFile:
	if _font == null:
		_font = (load("res://assets/fonts/px.woff2") as FontFile).duplicate()
		_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		_font.hinting = TextServer.HINTING_NONE
		_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return _font

## 明體：semibold＝標題用的 600 字重
static func serif(semibold := false) -> FontFile:
	if _serif == null:
		_serif = load("res://assets/fonts/serif.woff2")
		_bold = load("res://assets/fonts/serif-semibold.woff2")
		for f in [_serif, _bold]:
			f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
			f.hinting = TextServer.HINTING_LIGHT
	return _bold if semibold else _serif

## 黑體粗體：戰場畫面「車內儀表板」的刻字（ui/battle/cockpit.gd）
static func sans() -> FontFile:
	if _sans == null:
		_sans = load("res://assets/fonts/sans-bold.woff2")
		_sans.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		_sans.hinting = TextServer.HINTING_LIGHT
	return _sans

## 加了字距的明體（spacing＝每個字後面多空幾個像素，舊版的 letter-spacing）
static func spaced(spacing: float, semibold := false) -> Font:
	var v := FontVariation.new()
	v.base_font = serif(semibold)
	v.spacing_glyph = roundi(spacing)
	return v

## 舊版 800×360 畫面上的 v 個 CSS 像素，換成這個螢幕的像素（以畫面高為準）
## 比 800:360 方的畫面（平板 4:3）改以寬為準，整排東西才不會擠出右邊
static func px(screen: Vector2, v: float) -> float:
	return v * minf(minf(screen.x, screen.y) / 360.0, maxf(screen.x, screen.y) / 800.0)

## 舊版沿用的字級（給 zone_map 等舊程式）
static func font_size(screen: Vector2) -> int:
	return roundi(px(screen, 12.0))

static func box(bg: Color, border: Color, pad := 0.0, width := 1) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(width)
	b.set_content_margin_all(pad)
	return b

## 由左往右淡出的底（選中的清單項目、舊版 linear-gradient(90deg, 色, transparent)）
static func fade_box(c: Color, pad := 0.0, both := false) -> StyleBoxTexture:
	var g := Gradient.new()
	if both:
		g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		g.colors = PackedColorArray([Color(c, 0.0), c, Color(c, 0.0)])
	else:
		g.colors = PackedColorArray([c, Color(c, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 1
	var s := StyleBoxTexture.new()
	s.texture = t
	s.set_content_margin_all(pad)
	return s

static func make(screen: Vector2) -> Theme:
	var fs := roundi(px(screen, 12.0))
	var t := Theme.new()
	t.default_font = serif()
	t.default_font_size = fs
	var pad := px(screen, 4.0)
	_pad = pad
	t.set_stylebox("normal", "Button", box(BOX_BG, BOX_LINE, pad))
	t.set_stylebox("hover", "Button", box(BOX_BG, BOX_LINE, pad))
	t.set_stylebox("pressed", "Button", box(SEL_BG, SEL_LINE, pad))
	t.set_stylebox("hover_pressed", "Button", box(SEL_BG, SEL_LINE, pad))
	t.set_stylebox("disabled", "Button", box(OFF_BG, OFF_LINE, pad))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", TEXT)
	t.set_color("font_pressed_color", "Button", SEL_TEXT)
	t.set_color("font_hover_pressed_color", "Button", SEL_TEXT)
	t.set_color("font_focus_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", OFF_TEXT)
	t.set_color("font_color", "Label", BODY)
	t.set_stylebox("panel", "PanelContainer", box(BG, PANEL_LINE, pad * 2))
	t.set_constant("separation", "VBoxContainer", roundi(pad))
	t.set_constant("separation", "HBoxContainer", roundi(pad))
	t.set_constant("h_separation", "HFlowContainer", roundi(pad))
	t.set_constant("v_separation", "HFlowContainer", roundi(pad))
	t.set_color("default_color", "RichTextLabel", BODY)
	t.set_font_size("normal_font_size", "RichTextLabel", fs)
	t.set_font("normal_font", "RichTextLabel", serif())
	var sep := StyleBoxLine.new()
	sep.color = Color8(84, 74, 56)
	sep.thickness = 1
	t.set_stylebox("separator", "HSeparator", sep)
	# 捲軸：細細一條，舊版是 3px 金色
	var bar := StyleBoxFlat.new()
	bar.bg_color = Color8(166, 150, 113, 140)
	bar.border_color = Color(0, 0, 0, 0)         # 左邊留一條透明的邊：右對齊的字才不會貼著捲軸
	bar.border_width_left = roundi(px(screen, 4.0))
	bar.content_margin_left = px(screen, 1.5)
	bar.content_margin_right = px(screen, 1.5)
	t.set_stylebox("grabber", "VScrollBar", bar)
	t.set_stylebox("grabber_highlight", "VScrollBar", bar)
	t.set_stylebox("grabber_pressed", "VScrollBar", bar)
	var track := StyleBoxEmpty.new()         # 捲軸要有寬度才看得到：清單超出畫面時，看得出下面還有東西
	track.content_margin_left = px(screen, BAR_W / 2.0)
	track.content_margin_right = px(screen, BAR_W / 2.0)
	t.set_stylebox("scroll", "VScrollBar", track)
	return t

static func label(text: String, color := BODY, size := 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
	l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## 有框的按鍵（舊版面板裡的按鍵）。on＝選中（金框、深金底）
static func button(text: String, on_press: Callable, enabled := true, on := false) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.toggle_mode = false
	b.focus_mode = Control.FOCUS_NONE
	if on:
		select(b, true)
	b.pressed.connect(func(): if Sound.i: Sound.i.click())
	b.pressed.connect(on_press)
	return b

## 把有框按鍵標成選中或沒選中
static func select(b: Button, on: bool) -> void:
	if on:
		var lit := box(SEL_BG, SEL_LINE, _pad)
		for s in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(s, lit)
		for c in ["font_color", "font_hover_color", "font_focus_color"]:
			b.add_theme_color_override(c, SEL_TEXT)
	else:
		for s in ["normal", "hover", "pressed", "hover_pressed"]:
			b.remove_theme_stylebox_override(s)

## 沒有框的清單項目（舊版 #mod 左邊的分類、右邊的選項）：選中時字變金色、底是往右淡出的金色
static func item(text: String, on_press: Callable, on := false, size := 0, spacing := 0.0, enabled := true) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = not enabled
	var pad := StyleBoxEmpty.new()
	var lit := fade_box(Color8(194, 155, 84, 43))
	for s in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(s, lit if on and s != "focus" else pad)
	var c := YELLOW if on else TEXT
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, c)
	b.add_theme_color_override("font_disabled_color", OFF_TEXT)
	if size > 0:
		b.add_theme_font_size_override("font_size", size)
	if spacing > 0.0:
		b.add_theme_font_override("font", spaced(spacing))
	b.pressed.connect(func(): if Sound.i: Sound.i.click())
	b.pressed.connect(on_press)
	return b

## 一塊漸層底（direction：0＝由左往右，1＝由下往上）。stops＝[[位置, 顏色], …]
static func gradient(stops: Array, vertical := false) -> TextureRect:
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for s: Array in stops:
		offs.append(float(s[0]))
		cols.append(s[1])
	g.offsets = offs
	g.colors = cols
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 1 if vertical else 128
	t.height = 128 if vertical else 1
	if vertical:
		t.fill_from = Vector2(0, 1)
		t.fill_to = Vector2(0, 0)
	var r := TextureRect.new()
	r.texture = t
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
