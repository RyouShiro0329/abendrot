class_name Paper
extends RefCounted
## 紙本外觀「1944 技術手冊」（主人 2026-12-26 看樣張選的乙）：天賦頁與戰地百科共用。
## 米黃紙（assets/ui/paper.webp，由 tools/bake_skins.py 產生）、墨色字、雙線標題、紅色標記。
## 四種格子：ink 反黑（已投入、現在這一頁）、pick 土黃粗框（正在看）、open 細框（可以按）、off 虛線變淡（還不行）。

const INK := Color8(38, 34, 26)
const RED := Color8(160, 44, 28)
const SOFT := Color8(104, 92, 68)
const GREEN := Color8(58, 92, 34)
const SHEET := Color8(236, 227, 200)
const PICK := Color8(217, 201, 143)
const TAB := Color8(189, 175, 136)

## 鋪一張紙。圖是直接拉滿的，邊緣本來就有泛黃的暈
static func sheet(m: CssPage, x: float, y: float, w: float, h: float, parent: Control = null) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/ui/paper.webp")
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_STOP
	m._put(t, x, y, w, h, parent)
	return t

static func fill(m: CssPage, c: Color, x: float, y: float, w: float, h: float, parent: Control = null) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m._put(r, x, y, w, h, parent)
	return r

## 可以捲的一欄：捲軸用墨色
static func scroll(m: CssPage, x: float, y: float, w: float, h: float, gap := 0.0, parent: Control = null) -> VBoxContainer:
	var col := m._scroll(x, y, w, h, gap, parent)
	var bar := StyleBoxFlat.new()
	bar.bg_color = Color(INK, 0.6)
	bar.border_color = Color(0, 0, 0, 0)
	bar.border_width_left = roundi(m.P(4.0))
	for s in ["grabber", "grabber_highlight", "grabber_pressed"]:
		(col.get_parent() as ScrollContainer).get_v_scroll_bar().add_theme_stylebox_override(s, bar)
	return col

## 標題底下的雙線
static func rule(m: CssPage, x: float, y: float, w: float, parent: Control = null) -> void:
	var t := maxf(1.0, roundf(m.P(0.6)))
	fill(m, INK, x, y, w, t, parent)
	fill(m, INK, x, y + t + maxf(1.0, roundf(m.P(0.8))), w, t, parent)

## 一格的底（畫在按鍵或版面裡面）
static func box(m: CssPage, look: String, x: float, y: float, w: float, h: float, parent: Control = null) -> Box:
	var b := Box.new()
	b.look = look
	b.unit = m.P(1)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m._put(b, x, y, w, h, parent)
	return b

## 沒有外觀的按鍵，底由 box 畫。點了有聲音
static func hot(m: CssPage, go: Callable, x: float, y: float, w: float, h: float, parent: Control = null) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	for s in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.pressed.connect(func(): if Sound.i: Sound.i.click())
	if go.is_valid():
		b.pressed.connect(go)
	m._put(b, x, y, w, h, parent)
	return b

## 紙本的按鍵：ink＝主要動作（反黑）、open＝次要動作（細框）；不能按的一律虛線變淡
static func button(m: CssPage, text: String, go: Callable, look: String, enabled: bool, size: float, x: float, y: float, w: float, h: float, spacing := 0.0, parent: Control = null) -> Button:
	var b := hot(m, go, x, y, w, h, parent)
	b.text = text
	b.disabled = not enabled
	b.clip_text = true
	var need := m._tw(text, size, spacing, true) + m.P(8)
	b.add_theme_font_size_override("font_size", roundi(m.P(size * minf(1.0, w / need))))
	b.add_theme_font_override("font", UiTheme.spaced(m.P(spacing) if need <= w else 0.0, true))
	var c := SHEET if look == "ink" else INK
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, c)
	b.add_theme_color_override("font_disabled_color", SOFT)
	var under := box(m, look if enabled else "off", 0, 0, w, h, b)
	under.show_behind_parent = true
	return b

class Box extends Control:
	var look := "open"
	var unit := 1.0

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var thin := maxf(1.0, roundf(unit * 0.8))
		match look:
			"ink":
				draw_rect(r, INK)
			"inkpick":                     # 已投入、又是正在看的那一個：反黑，裡面一圈土黃
				draw_rect(r.grow(unit * 1.2), INK)
				draw_rect(r.grow(-unit * 1.2), PICK, false, maxf(1.0, unit * 1.2))
			"pick":
				draw_rect(r.grow(unit * 0.6), INK)
				draw_rect(r.grow(-unit * 1.2), PICK)
			"open":
				draw_rect(r, SHEET)
				draw_rect(r.grow(-thin / 2.0), INK, false, thin)
			"tab":
				draw_rect(r, TAB)
				draw_rect(r.grow(-thin / 2.0), Color(INK, 0.55), false, thin)
			"off":
				draw_rect(r, Color(SHEET, 0.45))
				var c := Color(SOFT, 0.85)
				var q := r.grow(-thin / 2.0)
				for e: Array in [[q.position, Vector2(q.end.x, q.position.y)], [Vector2(q.end.x, q.position.y), q.end], [q.end, Vector2(q.position.x, q.end.y)], [Vector2(q.position.x, q.end.y), q.position]]:
					draw_dashed_line(e[0], e[1], c, thin, unit * 3.0)
			"frame":                       # 版面外框：雙線
				draw_rect(r, Color(SHEET, 0.6))
				draw_rect(r.grow(-thin / 2.0), INK, false, thin)
				draw_rect(r.grow(-unit * 2.4), INK, false, thin)
