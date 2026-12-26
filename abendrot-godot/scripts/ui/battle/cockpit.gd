class_name Cockpit
extends RefCounted
## 戰場畫面「車內儀表板」的畫法（主人 2026-12-26 看樣張選的丙）：黑色皺紋漆面板、圓鍵、紅色主砲鍵、指示燈、橘色數字、藍色刻字小標籤。
## 只管「長什麼樣子」：給一個範圍與內容就畫出來。哪顆鍵擺哪裡在 ui/hud_layout.gd，什麼時候亮、寫什麼字在 ui/hud.gd。
## 材質是一張圖集 assets/ui/cockpit.png（tools/bake_skins.py 產生）；字用黑體粗體 UiTheme.sans()。
## 燈號的意思全部一致：綠＝開著或好了、橘＝進行中、紅＝壞了或警告、暗＝沒有。

const INK := Color8(232, 231, 222)
const AMBER := Color8(245, 172, 66)
const GREEN := Color8(134, 214, 128)
const RED := Color8(255, 104, 74)
const DIM := Color8(160, 163, 158)
const BLUE := Color8(20, 54, 98)
const BAKED := 2.0                 # 圖集是照「1 個 CSS 像素＝2 點」畫的，九宮格的邊照這個比例縮放

var on: CanvasItem                 # 畫在哪個節點上
var unit := 2.0                    # 1 個舊版 CSS 像素是這個螢幕的幾點
var fade := 1.0                    # 這一項的不透明度（自訂配置可以調）
var font: Font = UiTheme.sans()

static var _sheet: Texture2D
static var _wrinkle: Texture2D
static var _at := {}

func _init(canvas: CanvasItem) -> void:
	on = canvas
	if _sheet == null:
		_sheet = load("res://assets/ui/cockpit.png")
		_wrinkle = load("res://assets/ui/wrinkle.png")
		_at = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/cockpit.json"))

func P(v: float) -> float:
	return v * unit

func ink(c: Color) -> Color:
	return Color(c, c.a * fade)

# ───────────── 材質 ─────────────

func image(name: String, r: Rect2, tint := Color.WHITE) -> void:
	var a: Array = _at[name]
	on.draw_texture_rect_region(_sheet, r, Rect2(a[0], a[1], a[2], a[3]), ink(tint))

## 面板：四個角照螢幕比例縮放，中間拉長；皺紋漆另外鋪上去，才不會跟著變形
func plate(name: String, r: Rect2, tint := Color.WHITE) -> void:
	var a: Array = _at[name]
	var k := unit / BAKED
	var m := Vector2(a[4], a[4])
	on.draw_set_transform(r.position, 0.0, Vector2(k, k))
	RenderingServer.canvas_item_add_nine_patch(on.get_canvas_item(), Rect2(Vector2.ZERO, r.size / k), Rect2(a[0], a[1], a[2], a[3]), _sheet.get_rid(), m, m,
		RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, true, ink(tint))
	if name != "window":
		on.draw_texture_rect(_wrinkle, Rect2(Vector2(9, 8), r.size / k - Vector2(18, 21)), true, ink(tint))
	on.draw_set_transform(Vector2.ZERO)

func lamp(at: Vector2, size: float, kind := "") -> void:
	image("lamp" + ("_" + kind if kind != "" else ""), Rect2(at - Vector2(size, size), Vector2(size, size) * 2.0))

func icon(name: String, at: Vector2, size: float, color := INK) -> void:
	Icons.draw(on, name, at + Vector2(0, maxf(1.0, P(0.5))), size, ink(Color(0, 0, 0, 0.75 * color.a)))
	Icons.draw(on, name, at, size, ink(color))

# ───────────── 字 ─────────────

func width(t: String, css: float) -> float:
	return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(css)).x

func _fs(css: float) -> int:
	return maxi(8, roundi(P(css)))

## 一行字，at 是「這一行的中線」上的點；align 決定 at 是左端、中間還是右端。room＞0 時放不下就把字縮小（最多縮到六成五）
func text(at: Vector2, t: String, css: float, color := INK, align := HORIZONTAL_ALIGNMENT_LEFT, room := 0.0) -> void:
	var fs := _fs(css)
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if room > 0.0 and w > room:
		fs = maxi(roundi(fs * 0.65), floori(fs * room / w))
		w = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := at + Vector2(0.0 if align == HORIZONTAL_ALIGNMENT_LEFT else (-w / 2.0 if align == HORIZONTAL_ALIGNMENT_CENTER else -w), fs * 0.36)
	on.draw_string(font, p + Vector2(0, maxf(1.0, fs / 14.0)), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink(Color(0, 0, 0, 0.85 * color.a)))
	on.draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink(color))

## 藍底白字的刻字小標籤，at 是中心
func tag(at: Vector2, t: String, css := 8.0) -> void:
	var size := Vector2(width(t, css) + P(8), P(css + 4.0))
	var r := Rect2(at - size / 2.0, size)
	on.draw_rect(Rect2(r.position + Vector2(0, P(0.8)), r.size), ink(Color(0, 0, 0, 0.6)))
	on.draw_rect(r, ink(BLUE))
	on.draw_rect(Rect2(r.position, Vector2(r.size.x, maxf(1.0, P(0.5)))), ink(Color8(96, 132, 178)))
	text(at, t, css, Color8(236, 242, 250), HORIZONTAL_ALIGNMENT_CENTER)

## 黑色小視窗裡的橘色數字
func digits(r: Rect2, t: String, css: float, color := AMBER, small := "") -> void:
	plate("window", r)
	var sw := width(small, css * 0.6) + P(1.5) if small != "" else 0.0
	var w := width(t, css)
	var x := r.get_center().x - (w + sw) / 2.0
	text(Vector2(x, r.get_center().y), t, css, color)
	if small != "":
		text(Vector2(x + w + P(1.5), r.get_center().y + P(css * 0.12)), small, css * 0.6, DIM)

# ───────────── 按鍵 ─────────────

## 圓鍵：圖示、字、（有的話）橘色數字。state：""＝平常、"dn"＝按著、"on"＝開著；off＝現在不能用；progress 0～1＝進行到哪（畫在邊上）
func round_key(r: Rect2, name: String, label: String, count := "", state := "", off := false, progress := -1.0) -> void:
	image("key" + ("_" + state if state != "" else ""), r, Color(0.62, 0.62, 0.62) if off else Color.WHITE)
	var c := r.get_center() + Vector2(0, P(1.0) if state == "dn" else -P(1.0))
	var d := r.size.x
	var col := GREEN if state == "on" else (DIM if off else INK)
	if label == "":
		icon(name, c, d * 0.5, col)
	elif count == "":
		icon(name, c - Vector2(0, d * 0.13), d * 0.40, col)
		text(c + Vector2(0, d * 0.24), label, d / unit * 0.196, col, HORIZONTAL_ALIGNMENT_CENTER, d * 0.80)
	else:
		icon(name, c - Vector2(0, d * 0.21), d * 0.35, col)
		text(c + Vector2(0, d * 0.09), label, d / unit * 0.178, col, HORIZONTAL_ALIGNMENT_CENTER, d * 0.84)
		text(c + Vector2(0, d * 0.29), count, d / unit * 0.186, RED if off else AMBER, HORIZONTAL_ALIGNMENT_CENTER, d * 0.66)
	if progress >= 0.0 and progress < 1.0:
		var rad := d * 0.455
		on.draw_arc(r.get_center() - Vector2(0, P(0.5)), rad, -PI / 2.0, -PI / 2.0 + TAU * progress, 48, ink(AMBER), maxf(2.0, P(2.0)), true)

## 開火鍵：外圈的溝是裝填進度（橘色跑一圈，好了變綠燈），中間是大按鈕。red＝紅色（主砲），否則黑色（機砲、火箭）
## mode：""＝平常、"dn"＝按著、"off"＝損毀或彈盡、"fix"＝修理中
func fire_key(r: Rect2, red: bool, arm: String, name: String, label: String, count: String, ready: float, mode := "") -> void:
	var held := mode == "dn"
	image("fire_off" if mode == "off" else (("fire" if red else "gun") + ("_dn" if held else "")), r)
	var c := r.get_center()
	var d := r.size.x
	var ring := d * 0.421
	var wide := d * 0.036
	if mode == "off":
		on.draw_arc(c, ring, 0, TAU, 64, ink(Color(RED, 0.75)), wide, true)
	elif ready >= 1.0:
		on.draw_arc(c, ring, 0, TAU, 64, ink(Color(GREEN, 0.7)), wide, true)
	elif ready > 0.0:
		on.draw_arc(c, ring, -PI / 2.0, -PI / 2.0 + TAU * ready, 64, ink(AMBER), wide, true)
	c.y += P(1.0) if held else -P(0.5)
	var col := DIM if mode == "off" else (Color8(250, 238, 222) if red else INK)
	icon(name, c - Vector2(0, d * 0.165), d * 0.25, col)
	text(c + Vector2(0, d * 0.045), label, d / unit * 0.142, RED if mode == "off" else col, HORIZONTAL_ALIGNMENT_CENTER, d * 0.66)
	text(c + Vector2(0, d * 0.215), count, d / unit * 0.150, DIM if mode == "off" else (Color8(255, 226, 184) if red else AMBER), HORIZONTAL_ALIGNMENT_CENTER, d * 0.5)
	tag(Vector2(r.get_center().x, r.position.y + d * 0.035), arm, 7.6 * clampf(d / P(84), 0.8, 1.4))

## 方鍵：圖示在左、字在右；kind＝"red" 是要特別小心的動作（撤離、派機）
func plate_key(r: Rect2, name: String, label: String, state := "", off := false, kind := "", count := "", progress := -1.0) -> void:
	var skin := "plate" + ("_" + state if state != "" else ("_" + kind if kind != "" else ""))
	plate(skin, r, Color(0.62, 0.62, 0.62) if off else Color.WHITE)
	var col := GREEN if state == "on" else (DIM if off else INK)
	var css := clampf(r.size.y / unit * 0.36, 8.5, 13.5)
	var c := r.get_center() + Vector2(0, -P(1.0) if state != "dn" else P(0.5))
	var isz := css * 1.5 * unit if name != "" else 0.0
	var gap := P(4) if name != "" and label != "" else 0.0
	var cw := width(count, css) + P(6) if count != "" else 0.0
	var tw := minf(width(label, css), r.size.x - P(12) - isz - gap - cw)
	var x := c.x - (isz + gap + tw + cw) / 2.0
	if name != "":
		icon(name, Vector2(x + isz / 2.0, c.y), isz, col)
	if label != "":
		text(Vector2(x + isz + gap, c.y), label, css, col, HORIZONTAL_ALIGNMENT_LEFT, tw)
	if count != "":
		text(Vector2(x + isz + gap + tw + P(6), c.y), count, css, DIM if off else AMBER)
	if progress >= 0.0:
		var bar := Rect2(r.position + Vector2(P(6), r.size.y - P(7.5)), Vector2(r.size.x - P(12), P(2)))
		on.draw_rect(bar, ink(Color(0, 0, 0, 0.8)))
		on.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(progress, 0.0, 1.0), bar.size.y)), ink(RED if progress < 0.3 and kind == "" and count == "" and name == "plane" else AMBER))

## 搖桿：黑色圓坑與球形握把
func stick(at: Vector2, radius: float, push: Vector2) -> void:
	var R := radius * 1.06
	image("stick", Rect2(at - Vector2(R, R), Vector2(R, R) * 2.0))
	var n := radius * 0.50
	image("knob", Rect2(at + push * radius - Vector2(n, n), Vector2(n, n) * 2.0))

## 裡面放一段話與按鍵的大面板：左上圖示、標題，下面會換行的內文
func dialog(r: Rect2, name: String, title: String, body: String, color := INK, tone := INK) -> void:
	plate("panel", r)
	for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		image("screw", Rect2(r.position + Vector2(P(6), P(6)) + q * (r.size - Vector2(P(19), P(21))), Vector2(P(7), P(7))))
	icon(name, r.position + Vector2(P(32), P(29)), P(24), color)
	text(r.position + Vector2(P(50), P(29)), title, 17, color, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - P(66))
	on.draw_rect(Rect2(r.position + Vector2(P(18), P(47)), Vector2(r.size.x - P(36), maxf(1.0, P(1)))), Color(0, 0, 0, 0.8))
	var fs := _fs(11.5)
	on.draw_multiline_string(font, r.position + Vector2(P(20), P(57) + fs), body, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - P(40), fs, 5, ink(tone), TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND)
