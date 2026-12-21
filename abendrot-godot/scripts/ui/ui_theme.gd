class_name UiTheme
extends RefCounted
## 選單畫面共用的外觀：像素字型、深色面板、金色邊框。字級是 12 的整數倍。

const BG := Color(0.08, 0.07, 0.055, 0.92)
const LINE := Color(0.73, 0.63, 0.44)
const TEXT := Color(0.91, 0.86, 0.75)
const DIM := Color(0.62, 0.57, 0.48)
const RED := Color(0.88, 0.29, 0.23)
const YELLOW := Color(0.95, 0.78, 0.35)

static var _font: FontFile

static func font() -> FontFile:
	if _font == null:
		_font = (load("res://assets/fonts/px.woff2") as FontFile).duplicate()
		_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		_font.hinting = TextServer.HINTING_NONE
		_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return _font

## 依螢幕短邊決定字級
static func font_size(screen: Vector2) -> int:
	return 12 * maxi(1, roundi(minf(screen.x, screen.y) / 400.0))

static func _box(bg: Color, border: Color, pad: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(maxi(1, pad / 6))
	b.set_content_margin_all(pad)
	return b

static func make(screen: Vector2) -> Theme:
	var fs := font_size(screen)
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = fs
	var pad := fs / 2
	t.set_stylebox("normal", "Button", _box(BG, LINE, pad))
	t.set_stylebox("hover", "Button", _box(BG.lightened(0.08), YELLOW, pad))
	t.set_stylebox("pressed", "Button", _box(BG.lightened(0.16), YELLOW, pad))
	t.set_stylebox("disabled", "Button", _box(BG, DIM.darkened(0.4), pad))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", YELLOW)
	t.set_color("font_pressed_color", "Button", YELLOW)
	t.set_color("font_disabled_color", "Button", DIM.darkened(0.3))
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("panel", "PanelContainer", _box(BG, LINE, pad * 2))
	t.set_constant("separation", "VBoxContainer", pad)
	t.set_constant("separation", "HBoxContainer", pad)
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_font_size("normal_font_size", "RichTextLabel", fs)
	t.set_font("normal_font", "RichTextLabel", font())
	return t

static func label(text: String, color := TEXT, scale := 1) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	if scale != 1:
		l.add_theme_font_size_override("font_size", 12 * scale)
	l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	return l

static func button(text: String, on_press: Callable, enabled := true) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.pressed.connect(func(): if Sound.i: Sound.i.click())
	b.pressed.connect(on_press)
	return b
