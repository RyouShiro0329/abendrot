class_name CockpitSkin
extends UiSkin
## 車內儀表板（主人 2026-12-26 看樣張選的丙）：黑色皺紋漆面板、圓鍵、紅色主砲鍵、指示燈、橘色數字、藍色刻字小標籤，字用黑體粗體。
## 材質是一張圖集 assets/ui/cockpit.png（tools/bake_skins.py 產生）。燈號的意思全部一致：綠＝開著或好了、橘＝進行中、紅＝壞了或警告、暗＝沒有。

const BAKED := 2.0                 # 圖集是照「1 個 CSS 像素＝2 點」畫的，九宮格的邊照這個比例縮放
## 格子用圖集裡的哪一塊、要不要調暗
const SKINS := {"sheet": "panel", "panel": "panel", "deep": "panel", "frame": "panel", "open": "plate", "tab": "plate", "off": "plate", "ink": "plate_on", "inkpick": "plate_on", "pick": "plate_dn", "cell": "window",
	"plate": "plate", "plate_dn": "plate_dn", "plate_on": "plate_on", "plate_red": "plate_red", "window": "window", "strip": "window", "card": "plate", "card_dn": "plate_dn", "map": "plate", "banner": "panel"}

static var _sheet: Texture2D
static var _wrinkle: Texture2D
static var _at := {}

func _init() -> void:
	font = UiTheme.sans()
	main = Color8(232, 231, 222)
	strong = Color8(246, 245, 238)
	soft = Color8(160, 163, 158)
	hot = Color8(245, 172, 66)
	accent = Color8(245, 172, 66)
	good = Color8(134, 214, 128)
	warn = Color8(245, 172, 66)
	bad = Color8(255, 104, 74)
	line = Color8(70, 76, 80)
	veil = Color8(13, 15, 16)
	over = Color8(150, 226, 142)
	on_desk = Color8(232, 231, 222)
	boxed = true
	solid = true
	if _sheet == null:
		_sheet = load("res://assets/ui/cockpit.png")
		_wrinkle = load("res://assets/ui/wrinkle.png")
		_at = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/cockpit.json"))

func face(spacing := 0.0, _semibold := false) -> Font:
	if spacing <= 0.0:
		return font
	var v := FontVariation.new()
	v.base_font = font
	v.spacing_glyph = roundi(spacing * 0.5)      # 黑體比明體寬，字距收一半
	return v

func tone(look: String) -> Color:
	return main if look == "row" else super(look)

# ───────────── 材質 ─────────────

func image(name: String, r: Rect2, tint := Color.WHITE) -> void:
	var a: Array = _at[name]
	on.draw_texture_rect_region(_sheet, r, Rect2(a[0], a[1], a[2], a[3]), ink(tint))

func plate(name: String, r: Rect2, tint := Color.WHITE) -> void:
	match name:
		"page", "desk":
			on.draw_rect(r, Color8(27, 30, 32))
			on.draw_set_transform(r.position, 0.0, Vector2.ONE * unit / BAKED)
			on.draw_texture_rect(_wrinkle, Rect2(Vector2.ZERO, r.size / unit * BAKED), true)
			on.draw_set_transform(Vector2.ZERO)
			return
		"row":                                   # 清單裡正在看的一列：橘色細框，左邊一條橘線
			on.draw_rect(r, ink(Color(hot, 0.13)))
			on.draw_rect(Rect2(r.position, Vector2(maxf(2.0, P(1.8)), r.size.y)), ink(hot))
			return
	if not SKINS.has(name):
		return
	if name == "off":
		tint = Color(0.62, 0.62, 0.62)
	elif name == "tab":
		tint = Color(0.78, 0.78, 0.78)
	elif name == "strip":
		tint = Color(tint, tint.a * 0.86)
	_nine(SKINS[name], r, tint)
	if name == "pick" or name == "inkpick":      # 正在看的：橘色框
		on.draw_rect(r.grow(-P(1.2)), ink(hot), false, maxf(2.0, P(1.3)))

## 面板：四個角照螢幕比例縮放，中間拉長；皺紋漆另外鋪上去，才不會跟著變形
func _nine(name: String, r: Rect2, tint: Color) -> void:
	var a: Array = _at[name]
	var k := unit / BAKED
	k *= minf(1.0, minf(r.size.x, r.size.y) / k / (float(a[4]) * 2.0 + 2.0))      # 很小的格子（百科的標註）：四個角一起縮小，不然會疊在一起
	var m := Vector2(a[4], a[4])
	on.draw_set_transform(r.position, 0.0, Vector2(k, k))
	RenderingServer.canvas_item_add_nine_patch(on.get_canvas_item(), Rect2(Vector2.ZERO, r.size / k), Rect2(a[0], a[1], a[2], a[3]), _sheet.get_rid(), m, m,
		RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, true, ink(tint))
	if name != "window" and r.size.y / k > 24.0:
		on.draw_texture_rect(_wrinkle, Rect2(Vector2(9, 8), r.size / k - Vector2(18, 21)), true, ink(tint))
	on.draw_set_transform(Vector2.ZERO)

func lamp(at: Vector2, size: float, kind := "") -> void:
	image("lamp" + ("_" + kind if kind != "" else ""), Rect2(at - Vector2(size, size), Vector2(size, size) * 2.0))

## 藍底白字的刻字小標籤
func tag(at: Vector2, t: String, css := 8.0) -> void:
	var size := Vector2(width(t, css) + P(8), P(css + 4.0))
	var r := Rect2(at - size / 2.0, size)
	on.draw_rect(Rect2(r.position + Vector2(0, P(0.8)), r.size), ink(Color(0, 0, 0, 0.6)))
	on.draw_rect(r, ink(Color8(20, 54, 98)))
	on.draw_rect(Rect2(r.position, Vector2(r.size.x, maxf(1.0, P(0.5)))), ink(Color8(96, 132, 178)))
	text(at, t, css, Color8(236, 242, 250), HORIZONTAL_ALIGNMENT_CENTER)

func rule(at: Vector2, w: float) -> void:
	on.draw_rect(Rect2(at, Vector2(w, maxf(1.0, P(1)))), Color(0, 0, 0, 0.85))
	on.draw_rect(Rect2(at + Vector2(0, maxf(1.0, P(1))), Vector2(w, maxf(1.0, P(0.5)))), line)

# ───────────── 按鍵 ─────────────

func key_tone(state: String, off: bool, _kind := "") -> Color:
	return good if state == "on" else (soft if off else main)

func disc(r: Rect2, state: String, off: bool) -> void:
	image("key" + ("_" + state if state != "" else ""), r, Color(0.62, 0.62, 0.62) if off else Color.WHITE)

## 外圈的溝是裝填進度（橘色跑一圈，好了變綠燈），中間是大按鈕：主砲紅色，機砲、火箭黑色
func fire_key(r: Rect2, red: bool, arm: String, name: String, label: String, count: String, ready: float, mode := "") -> void:
	var held := mode == "dn"
	image("fire_off" if mode == "off" else (("fire" if red else "gun") + ("_dn" if held else "")), r)
	var c := r.get_center()
	var d := r.size.x
	var ring := d * 0.421
	var wide := d * 0.036
	if mode == "off":
		on.draw_arc(c, ring, 0, TAU, 64, ink(Color(bad, 0.75)), wide, true)
	elif ready >= 1.0:
		on.draw_arc(c, ring, 0, TAU, 64, ink(Color(good, 0.7)), wide, true)
	elif ready > 0.0:
		on.draw_arc(c, ring, -PI / 2.0, -PI / 2.0 + TAU * ready, 64, ink(hot), wide, true)
	c.y += P(1.0) if held else -P(0.5)
	var col := soft if mode == "off" else (Color8(250, 238, 222) if red else main)
	icon(name, c - Vector2(0, d * 0.165), d * 0.25, col)
	text(c + Vector2(0, d * 0.045), label, d / unit * 0.142, bad if mode == "off" else col, HORIZONTAL_ALIGNMENT_CENTER, d * 0.66)
	text(c + Vector2(0, d * 0.215), count, d / unit * 0.150, soft if mode == "off" else (Color8(255, 226, 184) if red else hot), HORIZONTAL_ALIGNMENT_CENTER, d * 0.5)
	tag(Vector2(r.get_center().x, r.position.y + d * 0.035), arm, 7.6 * clampf(d / P(84), 0.8, 1.4))

## 黑色圓坑與球形握把
func stick(at: Vector2, radius: float, push: Vector2) -> void:
	var R := radius * 1.06
	image("stick", Rect2(at - Vector2(R, R), Vector2(R, R) * 2.0))
	var n := radius * 0.50
	image("knob", Rect2(at + push * radius - Vector2(n, n), Vector2(n, n) * 2.0))

## 圓儀表：指針 0～1 轉 240 度，下半部小視窗寫數字
func dial(r: Rect2, title: String, value: String, small: String, frac: float, red_zone := false, warning := false) -> void:
	image("dial_hp" if red_zone else "dial", r)
	var c := r.get_center()
	var rad := r.size.x / 2.0
	var s := rad / P(38)                # 字跟著儀表大小
	text(c - Vector2(0, rad * 0.33), title, 8.0 * s, soft, HORIZONTAL_ALIGNMENT_CENTER)
	digits(Rect2(c + Vector2(-rad * 0.52, rad * 0.36), Vector2(rad * 1.04, rad * 0.42)), value, 11.5 * s, bad if warning else hot, small)
	var a := deg_to_rad(-120.0 + 240.0 * clampf(frac, 0.0, 1.0))
	var size := Vector2(rad * 0.15, rad * 0.92)
	for pass_: Array in [[Vector2(0, P(1.5)), Color(0, 0, 0, 0.55)], [Vector2.ZERO, Color.WHITE]]:
		on.draw_set_transform(c + pass_[0], a)
		image("needle", Rect2(Vector2(-size.x / 2.0, -size.y * 5.0 / 6.0), size), pass_[1])
	on.draw_set_transform(Vector2.ZERO)
	on.draw_circle(c, rad * 0.12, Color8(12, 14, 15))
	on.draw_circle(c, rad * 0.09, Color8(92, 99, 104))

func dialog(r: Rect2, name: String, title: String, body: String, color := main, words := main) -> void:
	super(r, name, title, body, color, words)
	for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		image("screw", Rect2(r.position + Vector2(P(6), P(6)) + q * (r.size - Vector2(P(19), P(21))), Vector2(P(7), P(7))))
