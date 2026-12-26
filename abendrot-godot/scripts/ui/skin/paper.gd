class_name PaperSkin
extends UiSkin
## 1944 技術手冊（主人 2026-12-26 看樣張選的乙）：米黃紙（assets/ui/paper.webp，由 tools/bake_skins.py 產生）、墨色明體、雙線標題、紅色標記。
## 格子：ink 反黑（已投入、現在這一頁）、pick 土黃粗框（正在看）、open 細框（可以按）、off 虛線變淡（還不行）。

const SHEET := Color8(236, 227, 200)
const PICK := Color8(217, 201, 143)
const TAB := Color8(189, 175, 136)

static var _paper: Texture2D

func _init() -> void:
	font = UiTheme.serif(true)
	main = Color8(38, 34, 26)
	strong = main
	soft = Color8(104, 92, 68)
	hot = Color8(160, 44, 28)
	accent = Color8(84, 62, 30)
	good = Color8(58, 92, 34)
	warn = Color8(150, 78, 12)
	bad = Color8(160, 44, 28)
	line = Color8(104, 92, 68, 128)
	veil = Color8(231, 221, 193)
	over = SHEET
	on_desk = Color8(228, 222, 200)
	shade = Color(0, 0, 0, 0)
	tag_back = main
	tag_text = SHEET
	boxed = true
	solid = true
	figure = "normal"
	figure_dark = false
	if _paper == null:
		_paper = load("res://assets/ui/paper.webp")

func plate(name: String, r: Rect2, tint := Color.WHITE) -> void:
	var thin := maxf(1.0, roundf(unit * 0.8))
	match name:
		"page", "sheet": on.draw_texture_rect(_paper, r, false, ink(Color.WHITE))       # 圖是直接拉滿的，邊緣本來就有泛黃的暈
		"desk": _down(r, Color8(33, 37, 27), Color8(62, 68, 50))
		"shadow": on.draw_rect(r, Color(0, 0, 0, 0.32))
		"spine": _across(r, [[0.0, Color(0.15, 0.12, 0.07, 0.0)], [0.5, Color(0.15, 0.12, 0.07, 0.42)], [1.0, Color(0.15, 0.12, 0.07, 0.0)]])
		"panel", "deep", "banner":                 # 貼在畫面上的一張紙：影子、紙、雙線框
			on.draw_rect(Rect2(r.position + Vector2(P(1.5), P(2)), r.size), ink(Color(0, 0, 0, 0.35)))
			on.draw_texture_rect(_paper, r, false, ink(Color.WHITE))
			_box(r, Color(0, 0, 0, 0), main, thin)
			if r.size.y > P(40):
				_box(r.grow(-unit * 2.4), Color(0, 0, 0, 0), main, thin)
		"frame":                                   # 說明欄外框：雙線
			_box(r, Color(SHEET, 0.6), main, thin)
			_box(r.grow(-unit * 2.4), Color(0, 0, 0, 0), main, thin)
		"ink": on.draw_rect(r, ink(main))
		"inkpick":                                 # 已投入、又是正在看的那一個：反黑，裡面一圈土黃
			on.draw_rect(r.grow(unit * 1.2), ink(main))
			on.draw_rect(r.grow(-unit * 1.2), ink(PICK), false, maxf(1.0, unit * 1.2))
		"pick":
			on.draw_rect(r.grow(unit * 0.6), ink(main))
			on.draw_rect(r.grow(-unit * 1.2), ink(PICK))
		"row":
			on.draw_rect(r, ink(PICK))
			on.draw_rect(Rect2(r.position, Vector2(maxf(2.0, P(1.8)), r.size.y)), ink(hot))
		"open", "cell": _box(r, SHEET, main, thin)
		"tab": _box(r, TAB, Color(main, 0.55), thin)
		"off":
			on.draw_rect(r, ink(Color(SHEET, 0.45)))
			var q := r.grow(-thin / 2.0)
			for e: Array in [[q.position, Vector2(q.end.x, q.position.y)], [Vector2(q.end.x, q.position.y), q.end], [q.end, Vector2(q.position.x, q.end.y)], [Vector2(q.position.x, q.end.y), q.position]]:
				on.draw_dashed_line(e[0], e[1], ink(Color(soft, 0.85)), thin, unit * 3.0)
		"plate", "card", "map", "strip", "window": _card(r, SHEET if tint.r > 0.9 else Color(TAB, 0.9))
		"plate_dn", "plate_on", "card_dn": _card(r, PICK)
		"plate_red": _card(r, Color8(206, 96, 74))

## 戰場上的紙卡：影子、底、墨線框
func _card(r: Rect2, back: Color) -> void:
	var thin := maxf(1.0, roundf(unit * 0.8))
	on.draw_rect(Rect2(r.position + Vector2(P(1), P(1.5)), r.size), ink(Color(0, 0, 0, 0.35)))
	_box(r, Color(back, 0.94), main, thin)

func rule(at: Vector2, w: float) -> void:
	var t := maxf(1.0, roundf(P(0.6)))
	on.draw_rect(Rect2(at, Vector2(w, t)), ink(main))
	on.draw_rect(Rect2(at + Vector2(0, t + maxf(1.0, roundf(P(0.8)))), Vector2(w, t)), ink(main))

func bar(r: Rect2, frac: float, color: Color) -> void:
	on.draw_rect(r, ink(Color(main, 0.25)))
	on.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(frac, 0.0, 1.0), r.size.y)), ink(color))

func key_tone(state: String, off: bool, kind := "") -> Color:
	return soft if off else (hot if state == "on" else (Color8(255, 246, 226) if kind == "red" and state == "" else main))

func disc(r: Rect2, state: String, off: bool) -> void:
	_round(r.get_center(), r.size.x / 2.0, PICK if state != "" else (Color(TAB, 0.9) if off else SHEET))

func _round(c: Vector2, rad: float, back: Color) -> void:
	on.draw_circle(c + Vector2(P(1), P(1.5)), rad, ink(Color(0, 0, 0, 0.35)))
	on.draw_circle(c, rad, ink(Color(back, 0.94)))
	on.draw_arc(c, rad - P(0.6), 0, TAU, 64, ink(main), maxf(1.0, P(1.0)), true)

## 圓形圖章：主砲是紅的；外圈是裝填進度（墨色跑一圈，好了變綠）
func fire_key(r: Rect2, red: bool, arm: String, name: String, label: String, count: String, ready: float, mode := "") -> void:
	var c := r.get_center()
	var d := r.size.x
	_round(c, d / 2.0, Color(TAB, 0.9) if mode == "off" else (PICK if mode == "dn" else SHEET))
	var ring := d * 0.43
	var wide := d * 0.04
	on.draw_arc(c, ring, 0, TAU, 64, ink(Color(main, 0.16)), wide, true)
	if mode == "off":
		on.draw_arc(c, ring, 0, TAU, 64, ink(bad), wide, true)
	elif ready > 0.0:
		on.draw_arc(c, ring, -PI / 2.0, -PI / 2.0 + TAU * minf(1.0, ready), 64, ink(good if ready >= 1.0 else main), wide, true)
	var col := soft if mode == "off" else (hot if red else main)
	icon(name, c - Vector2(0, d * 0.165), d * 0.25, col)
	text(c + Vector2(0, d * 0.045), label, d / unit * 0.142, bad if mode == "off" else col, HORIZONTAL_ALIGNMENT_CENTER, d * 0.66)
	text(c + Vector2(0, d * 0.215), count, d / unit * 0.165, col, HORIZONTAL_ALIGNMENT_CENTER, d * 0.5)
	tag(Vector2(c.x, r.position.y + d * 0.035), arm, 7.6 * clampf(d / P(84), 0.8, 1.4))

func lamp(at: Vector2, size: float, kind := "") -> void:
	var n := size * 0.46
	if kind != "":
		on.draw_circle(at, n, ink({"g": good, "y": warn, "r": bad}[kind]))
	on.draw_arc(at, n, 0, TAU, 20, ink(main), maxf(1.0, P(0.8)), true)

func stick(at: Vector2, R: float, push: Vector2) -> void:
	on.draw_circle(at, R, Color(SHEET, 0.42))
	on.draw_arc(at, R, 0, TAU, 64, main, maxf(1.0, P(1.2)), true)
	on.draw_arc(at, R * 0.92, 0, TAU, 64, Color(main, 0.6), maxf(1.0, P(0.6)), true)
	for i in 12:
		var d := Vector2.from_angle(-PI / 2.0 + i * TAU / 12.0)
		on.draw_line(at + d * R * (0.76 if i % 3 == 0 else 0.83), at + d * R * 0.92, main, maxf(1.0, P(1.0)), true)
	_round(at + push * R, R * 0.44, SHEET)
	on.draw_circle(at + push * R, P(2), hot)

## 半圓刻度盤，下面寫數字
func dial(r: Rect2, title: String, value: String, small: String, frac: float, red_zone := false, warning := false) -> void:
	var c := r.get_center()
	var rad := r.size.x / 2.0
	var s := rad / P(38)
	_round(c, rad, SHEET)
	for i in 13:
		var d := Vector2.from_angle(deg_to_rad(-210.0 + 20.0 * i))
		on.draw_line(c + d * rad * (0.74 if i % 3 == 0 else 0.81), c + d * rad * 0.9, ink(bad if red_zone and i < 5 else main), maxf(1.0, P(1.2)), true)
	text(c - Vector2(0, rad * 0.33), title, 8.4 * s, soft, HORIZONTAL_ALIGNMENT_CENTER)
	var a := Vector2.from_angle(deg_to_rad(-210.0 + 240.0 * clampf(frac, 0.0, 1.0)))
	on.draw_line(c - a * rad * 0.14, c + a * rad * 0.72, ink(hot), maxf(1.5, P(1.8)), true)
	on.draw_circle(c, rad * 0.08, ink(main))
	var w := width(value, 13.0 * s)
	var u := width(small, 7.8 * s) + P(1.5)
	text(c + Vector2(-(w + u) / 2.0, rad * 0.56), value, 13.0 * s, bad if warning else main)
	text(c + Vector2((w + u) / 2.0, rad * 0.60), small, 7.8 * s, soft, HORIZONTAL_ALIGNMENT_RIGHT)
