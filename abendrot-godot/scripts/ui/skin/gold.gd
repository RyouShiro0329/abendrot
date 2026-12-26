class_name GoldSkin
extends UiSkin
## 半透明金黑：遊戲最一開始的外觀，也是每一頁的預設（主人 2026-12-26）。照舊版網頁版：明體、深色半透明底、細金邊、方形鍵、雙圈的開火鍵。

const IVORY := Color8(255, 244, 221)
const RING := Color8(235, 205, 145)

func _init() -> void:
	font = UiTheme.serif()
	main = Color8(227, 222, 209)
	strong = Color8(243, 235, 217)
	soft = Color8(172, 163, 138)
	hot = Color8(255, 218, 145)
	accent = Color8(222, 184, 112)
	good = Color8(170, 206, 140)
	warn = Color8(226, 178, 122)
	bad = Color8(240, 120, 90)
	line = Color8(141, 122, 81, 150)
	veil = Color8(9, 8, 6)
	over = Color8(255, 226, 164)
	on_desk = Color8(243, 235, 217)
	shade = Color(0, 0, 0, 0.7)
	gloom = 0.91
	tag_back = Color8(50, 44, 30)
	tag_text = Color8(255, 223, 162)

func plate(name: String, r: Rect2, tint := Color.WHITE) -> void:
	var thin := maxf(1.0, roundf(P(0.5)))
	match name:
		"page": _box(r, Color8(9, 8, 6, 205), Color(0, 0, 0, 0))
		"desk": _down(r, Color8(33, 31, 25), Color8(11, 10, 8))
		"sheet", "frame": _box(r, Color8(14, 15, 13, 228), Color8(141, 122, 81), thin)
		"panel": _box(r, Color8(14, 15, 13, 239), Color8(141, 122, 81), thin)
		"deep": _box(r, Color8(16, 17, 15), Color8(84, 74, 56), thin)
		"open": _box(r, Color8(24, 25, 21, 235), Color8(98, 89, 68), thin)
		"tab": _box(r, Color8(18, 18, 15, 200), Color8(72, 66, 51), thin)
		"off": _box(r, Color8(18, 19, 16, 215), Color8(52, 50, 43), thin)
		"ink":
			_box(r, Color8(62, 52, 30), Color8(206, 172, 104), thin)
		"inkpick":
			_box(r, Color8(84, 68, 36), Color8(255, 220, 140), maxf(2.0, P(1.4)))
		"pick":
			_box(r, Color8(38, 35, 26), Color8(255, 220, 140), maxf(2.0, P(1.2)))
		"row":                               # 清單裡正在看的一列：往右淡出的金色，左邊一條金線
			_across(r, [[0.0, Color8(194, 155, 84, 62)], [1.0, Color8(194, 155, 84, 0)]])
			on.draw_rect(Rect2(r.position, Vector2(maxf(2.0, P(1.6)), r.size.y)), ink(Color8(198, 162, 99)))
		"cell": _box(r, Color8(20, 18, 13, 235), Color8(198, 162, 99, 107), thin)
		"plate", "plate_dn", "plate_on": _key(r, name != "plate", tint.r < 0.9)
		"plate_red":                         # 撤離、確認派機：左右淡出的深色帶，上下各一條淡金線
			_across(r, [[0.0, Color8(24, 21, 16, 60)], [0.5, Color8(40, 33, 20, 205)], [1.0, Color8(24, 21, 16, 60)]])
			for y: float in [r.position.y, r.end.y - thin]:
				on.draw_rect(Rect2(r.position.x, y, r.size.x, thin), ink(Color8(247, 222, 171, 130)))
		"window": _across(r, [[0.0, Color8(9, 9, 5, 0)], [0.5, Color8(9, 9, 5, 173)], [1.0, Color8(9, 9, 5, 0)]])
		"banner": _across(r.grow_individual(P(16), 0, P(16), 0), [[0.0, Color8(17, 15, 10, 0)], [0.5, Color8(17, 15, 10, 222)], [1.0, Color8(17, 15, 10, 0)]])
		"map": _box(r.grow(-P(2)), Color8(18, 15, 10, 119), Color(0, 0, 0, 0))

## 方形鍵的底：由上往下變深，底下一條細線；按著或開著時變金褐色、底線變粗變亮
func _key(r: Rect2, lit: bool, off := false) -> void:
	_down(r, Color8(22, 20, 17, 150), Color8(83, 62, 31, 212) if lit else Color8(17, 16, 13, 217))
	var lw := maxf(2.0, P(2)) if lit else maxf(1.0, P(1))
	on.draw_rect(Rect2(r.position.x, r.end.y - lw, r.size.x, lw), ink(Color8(255, 220, 140) if lit else Color8(255, 229, 177, 60 if off else 140)))

func key_tone(state: String, off: bool, _kind := "") -> Color:
	return Color8(150, 144, 128) if off else (Color8(255, 223, 162) if state != "" else IVORY)

func disc(r: Rect2, state: String, off: bool) -> void:
	_key(r, state != "", off)

func round_key(r: Rect2, name: String, label: String, count := "", state := "", off := false, progress := -1.0) -> void:
	super(r, name, label, count, state, off, -1.0)
	if progress >= 0.0 and progress < 1.0:             # 進度畫在底線上
		on.draw_rect(Rect2(r.position.x, r.end.y - P(2.2), r.size.x * progress, P(2.2)), ink(hot))

## 雙圈的開火鍵：外圈深色陰影、細亮邊，裡面一圈金色是裝填進度（滿圈＝裝填好）
func fire_key(r: Rect2, _red: bool, arm: String, _name: String, label: String, count: String, ready: float, mode := "") -> void:
	var c := r.get_center()
	var rad := r.size.x / 2.0
	var dead := mode == "off"
	on.draw_circle(c, rad + P(3), ink(Color8(15, 12, 8, 107)))
	on.draw_circle(c, rad, ink(Color8(13, 11, 9, 170)))
	on.draw_circle(c, rad * 0.8, ink(Color8(70, 54, 28, 190) if mode == "dn" else Color8(23, 19, 14, 150)))
	on.draw_arc(c, rad - maxf(0.5, P(0.5)), 0, TAU, 64, ink(Color8(255, 240, 203, 178)), maxf(1.0, P(1)), true)
	var ring := rad - P(7)
	var wide := maxf(2.0, P(2.6))
	on.draw_arc(c, ring, 0, TAU, 64, ink(Color(1, 1, 1, 0.125)), wide, true)
	if dead:
		on.draw_arc(c, ring, 0, TAU, 64, ink(bad), wide, true)
	elif ready > 0.0:
		on.draw_arc(c, ring, -PI / 2.0, -PI / 2.0 + TAU * clampf(ready, 0.0, 1.0), 64, ink(RING), wide, true)
	var k := rad / P(42)
	text(c - Vector2(0, P(19) * k), arm, 11.4 * k, Color8(239, 203, 139), HORIZONTAL_ALIGNMENT_CENTER, rad * 1.3)
	text(c - Vector2(0, P(2) * k), label, 14.8 * k, bad if dead else IVORY, HORIZONTAL_ALIGNMENT_CENTER, rad * 1.5)
	text(c + Vector2(0, P(17) * k), count, 16.8 * k, soft if dead else IVORY, HORIZONTAL_ALIGNMENT_CENTER, rad * 1.3)

func lamp(at: Vector2, size: float, kind := "") -> void:
	var n := size * 0.42
	var d := [at + Vector2(0, -n), at + Vector2(n, 0), at + Vector2(0, n), at + Vector2(-n, 0)]
	if kind == "":
		on.draw_polyline(d + [d[0]], ink(Color8(214, 189, 135, 170)), maxf(1.0, P(0.7)), true)
	else:
		on.draw_colored_polygon(d, ink({"g": RING, "y": Color8(240, 176, 76), "r": bad}[kind]))

func tag(at: Vector2, t: String, css := 8.0) -> void:
	text(at, t, css * 1.25, Color8(241, 206, 142), HORIZONTAL_ALIGNMENT_CENTER)

## 外圈深色環帶加 12 根金色刻度、虛線內圈，中間的握把有小金點
func stick(at: Vector2, R: float, push: Vector2) -> void:
	on.draw_arc(at, R * 0.745, 0, TAU, 64, Color8(17, 16, 14, 102), R * 0.51, true)
	on.draw_circle(at, R * 0.49, Color8(9, 8, 7, 18))
	on.draw_arc(at, R, 0, TAU, 64, Color8(255, 230, 185, 145), maxf(1.0, P(1)), true)
	for i in 12:
		var d := Vector2.from_angle(-PI / 2.0 + i * TAU / 12.0)
		on.draw_line(at + d * R * (0.78 if i % 3 == 0 else 0.81), at + d * R * 0.9, Color8(240, 205, 140, 215), maxf(1.0, P(1.6)), true)
	for i in 36:
		on.draw_arc(at, R * 0.6, i * TAU / 36.0, i * TAU / 36.0 + TAU / 72.0, 3, Color8(255, 230, 185, 110), maxf(1.0, P(0.8)), true)
	var n := R * 0.44
	var p := at + push * R
	on.draw_circle(p, n + P(3), Color8(30, 24, 18, 119))
	on.draw_circle(p, n, Color8(19, 18, 14, 189))
	on.draw_circle(p, n * 0.86, Color8(40, 35, 25, 150))
	on.draw_arc(p, n, 0, TAU, 48, Color8(255, 231, 175, 201), maxf(1.0, P(1)), true)
	on.draw_circle(p, maxf(2.0, n * 0.12), Color8(243, 213, 158))

## 小字標題、大數字加單位、底下一條進度
func dial(r: Rect2, title: String, value: String, small: String, frac: float, _red_zone := false, warning := false) -> void:
	var s := r.size.x / P(78)
	var c := r.get_center().x
	var low := r.end.y - P(4)
	text(Vector2(c, low - P(52) * s), title, 12.0 * s, Color8(241, 206, 142), HORIZONTAL_ALIGNMENT_CENTER)
	var vw := width(value, 24.0 * s)
	var uw := width(small, 12.0 * s) + P(3) * s
	var x := c - (vw + uw) / 2.0
	text(Vector2(x, low - P(26) * s), value, 24.0 * s, bad if warning else IVORY)
	text(Vector2(x + vw + P(3) * s, low - P(22) * s), small, 12.0 * s, Color8(241, 206, 142))
	var b := Rect2(r.position.x, low - P(5) * s, r.size.x, maxf(2.0, P(3) * s))
	on.draw_rect(b, ink(Color(1, 1, 1, 0.19)))
	on.draw_rect(Rect2(b.position, Vector2(b.size.x * clampf(frac, 0.0, 1.0), b.size.y)), ink(bad if warning else Color8(218, 196, 149)))
