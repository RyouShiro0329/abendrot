class_name UiSkin
extends RefCounted
## 一種介面風格長什麼樣子：顏色、字型、每種格子與按鍵怎麼畫。登記表在 skins.gd，選單頁用 skin_box.gd 把它畫成節點，戰場畫面（ui/hud.gd）直接叫。
## 這個檔是共同的部分：排字、圖示、按鍵上的圖示與字怎麼擺。各風格（gold.gd、cockpit.gd、paper.gd）改寫 plate() 與下面標「各風格自己畫」的幾個。
##
## plate(名稱, 範圍) 的名稱，也就是每種風格都要會畫的格子：
##   版面　　page 整頁的底、desk 百科的桌面、sheet 百科的一頁、panel 面板、deep 設定頁那種實心的面板、frame 說明欄的外框、shadow／spine 紙張的陰影與書脊（不是紙的不畫）
##   按鍵　　open 可以按、ink 主要動作或已投入或現在這一頁、pick 正在看、inkpick 已投入又正在看、off 不能按、tab 沒選中的分類籤、row 清單裡正在看的一列、cell 縮圖格、none 不畫
##   戰場　　plate／plate_dn／plate_on／plate_red 方鍵的平常、按著、開著、要小心的動作，window 寫數字的小視窗、strip 羅盤帶、card／card_dn 任務牌、map 小地圖與戰術圖的外框、banner 橫幅

var id := ""
var on: CanvasItem                 # 畫在哪個節點上
var unit := 2.0                    # 1 個舊版 CSS 像素是這個螢幕的幾點
var fade := 1.0                    # 這一項的不透明度（自訂按鍵配置可以調）
var font: Font                     # 戰場上的字

# 顏色
var main := Color.WHITE            # 一般的字
var strong := Color.WHITE          # 標題
var soft := Color.GRAY             # 次要的字
var hot := Color.YELLOW            # 數字、選中、進行中
var accent := Color.YELLOW         # 圖示、小標題
var good := Color.GREEN
var warn := Color.ORANGE
var bad := Color.RED
var line := Color.GRAY             # 細線
var veil := Color.BLACK            # 鋪在背景上讓字看得清楚的底
var over := Color.WHITE            # ink 格子上的字
var on_desk := Color.WHITE         # 百科桌面上的字
var shade := Color(0, 0, 0, 0.85)  # 字的陰影
var tag_back := Color.BLACK
var tag_text := Color.WHITE

var gloom := 0.6                   # 戰場畫面底部壓暗多少（儀表沒有自己的底的風格要壓深一點，字才清楚）
var boxed := false                 # 基地最上面的分頁要不要一格一格框起來
var solid := false                 # page 是不透明的：後面的機庫看不到，可以停下來省電
var figure := "color"              # 百科插圖預設怎麼看：color 原色、normal 線描
var figure_dark := true            # 插圖底下是深色的（線描改用亮線）

func P(v: float) -> float:
	return v * unit

func ink(c: Color) -> Color:
	return Color(c, c.a * fade)

## 選單頁的字型
func face(spacing := 0.0, semibold := false) -> Font:
	return UiTheme.spaced(spacing, semibold) if spacing > 0.0 or semibold else UiTheme.serif()

## 選單頁的主題（預設字型、捲軸）
func theme(screen: Vector2) -> Theme:
	var t := UiTheme.make(screen)
	t.default_font = face()
	var bar := StyleBoxFlat.new()
	bar.bg_color = Color(accent, 0.6)
	bar.border_color = Color(0, 0, 0, 0)         # 左邊留一條透明的邊：右對齊的字才不會貼著捲軸
	bar.border_width_left = roundi(UiTheme.px(screen, 4.0))
	bar.content_margin_left = UiTheme.px(screen, 1.5)
	bar.content_margin_right = UiTheme.px(screen, 1.5)
	for s in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(s, "VScrollBar", bar)
	return t

## 某種格子上面的字用什麼顏色
func tone(look: String) -> Color:
	match look:
		"ink", "inkpick": return over
		"pick", "row": return hot
		"off": return soft
	return main

# ───────────── 字與圖示 ─────────────

func _fs(css: float) -> int:
	return maxi(8, roundi(P(css)))

func width(t: String, css: float) -> float:
	return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(css)).x

## 一行字，at 是「這一行的中線」上的點；align 決定 at 是左端、中間還是右端。room＞0 時放不下就把字縮小（最多縮到六成五）
func text(at: Vector2, t: String, css: float, color := main, align := HORIZONTAL_ALIGNMENT_LEFT, room := 0.0) -> void:
	var fs := _fs(css)
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if room > 0.0 and w > room:
		fs = maxi(roundi(fs * 0.65), floori(fs * room / w))
		w = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := at + Vector2(0.0 if align == HORIZONTAL_ALIGNMENT_LEFT else (-w / 2.0 if align == HORIZONTAL_ALIGNMENT_CENTER else -w), fs * 0.36)
	if shade.a > 0.0:
		on.draw_string(font, p + Vector2(0, maxf(1.0, fs / 14.0)), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink(Color(shade, shade.a * color.a)))
	on.draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink(color))

## 直接寫在戰場景物上的字（箭頭的距離、箱子的名稱），沒有底，所以描一圈黑邊。at 是中心
func afloat(at: Vector2, t: String, css: float, color: Color) -> void:
	var fs := _fs(css)
	var p := at + Vector2(-font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0, fs * 0.36)
	on.draw_string_outline(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(2, roundi(fs * 0.28)), ink(Color(0.03, 0.04, 0.03, 0.88 * color.a)))
	on.draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink(color))

func icon(name: String, at: Vector2, size: float, color := main) -> void:
	if shade.a > 0.0:
		Icons.draw(on, name, at + Vector2(0, maxf(1.0, P(0.5))), size, ink(Color(shade, shade.a * 0.88 * color.a)))
	Icons.draw(on, name, at, size, ink(color))

## 小標籤，at 是中心
func tag(at: Vector2, t: String, css := 8.0) -> void:
	var size := Vector2(width(t, css) + P(8), P(css + 4.0))
	on.draw_rect(Rect2(at - size / 2.0, size), ink(tag_back))
	text(at, t, css, tag_text, HORIZONTAL_ALIGNMENT_CENTER)

## 小視窗裡的數字
func digits(r: Rect2, t: String, css: float, color := hot, small := "") -> void:
	plate("window", r)
	var sw := width(small, css * 0.6) + P(1.5) if small != "" else 0.0
	var w := width(t, css)
	var x := r.get_center().x - (w + sw) / 2.0
	text(Vector2(x, r.get_center().y), t, css, color)
	if small != "":
		text(Vector2(x + w + P(1.5), r.get_center().y + P(css * 0.12)), small, css * 0.6, soft)

## 面板裡的分隔線
func rule(at: Vector2, w: float) -> void:
	on.draw_rect(Rect2(at, Vector2(w, maxf(1.0, P(0.7)))), ink(line))

# ───────────── 按鍵 ─────────────

## 按鍵上的字與圖示用什麼顏色。state：""＝平常、"dn"＝按著、"on"＝開著
func key_tone(state: String, off: bool, _kind := "") -> Color:
	return soft if off else (hot if state != "" else main)

## 圓鍵的底（各風格自己畫）
func disc(_r: Rect2, _state: String, _off: bool) -> void:
	pass

## 圓鍵：圖示、字、（有的話）數字。off＝現在不能用；progress 0～1＝進行到哪（畫在邊上）
func round_key(r: Rect2, name: String, label: String, count := "", state := "", off := false, progress := -1.0) -> void:
	disc(r, state, off)
	var c := r.get_center() + Vector2(0, P(1.0) if state == "dn" else -P(1.0))
	var d := r.size.x
	var col := key_tone(state, off)
	if label == "":
		icon(name, c, d * 0.5, col)
	elif count == "":
		icon(name, c - Vector2(0, d * 0.13), d * 0.40, col)
		text(c + Vector2(0, d * 0.24), label, d / unit * 0.196, col, HORIZONTAL_ALIGNMENT_CENTER, d * 0.80)
	else:
		icon(name, c - Vector2(0, d * 0.21), d * 0.35, col)
		text(c + Vector2(0, d * 0.09), label, d / unit * 0.178, col, HORIZONTAL_ALIGNMENT_CENTER, d * 0.84)
		text(c + Vector2(0, d * 0.29), count, d / unit * 0.186, _count_tone(count) if off else hot, HORIZONTAL_ALIGNMENT_CENTER, d * 0.66)
	if progress >= 0.0 and progress < 1.0:
		on.draw_arc(r.get_center() - Vector2(0, P(0.5)), d * 0.455, -PI / 2.0, -PI / 2.0 + TAU * progress, 48, ink(hot), maxf(2.0, P(2.0)), true)

## 暗掉的鍵，數量那一行的顏色：用完、停擺才是紅的；還有剩只是現在用不到，不要紅得像用完了
func _count_tone(count: String) -> Color:
	return soft if count.to_int() > 0 and not count.contains("停擺") else bad

## 開火鍵（各風格自己畫）：red＝主砲、否則是機砲或火箭；arm＝左臂右臂；ready 0～1＝裝填到哪；mode：""＝平常、"dn"＝按著、"off"＝損毀或彈盡
func fire_key(_r: Rect2, _red: bool, _arm: String, _name: String, _label: String, _count: String, _ready: float, _mode := "") -> void:
	pass

## 方鍵：圖示在左、字在右；kind＝"red" 是要特別小心的動作（撤離、派機）
func plate_key(r: Rect2, name: String, label: String, state := "", off := false, kind := "", count := "", progress := -1.0) -> void:
	plate("plate" + ("_" + state if state != "" else ("_" + kind if kind != "" else "")), r, Color(0.62, 0.62, 0.62) if off else Color.WHITE)
	var col := key_tone(state, off, kind)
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
		text(Vector2(x + isz + gap + tw + P(6), c.y), count, css, soft if off else hot)
	if progress >= 0.0:                # 只有「按住看」支援機有：飛機還剩多少耐久
		bar(Rect2(r.position + Vector2(P(6), r.size.y - P(7.5)), Vector2(r.size.x - P(12), P(2))), progress, bad if progress < 0.3 and name == "plane" else hot)

func bar(r: Rect2, frac: float, color: Color) -> void:
	on.draw_rect(r, ink(Color(0, 0, 0, 0.8)))
	on.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(frac, 0.0, 1.0), r.size.y)), ink(color))

# ───────────── 各風格自己畫 ─────────────

func plate(_name: String, _r: Rect2, _tint := Color.WHITE) -> void:
	pass

## 指示燈：""＝沒有、"g"＝好了、"y"＝進行中、"r"＝壞了或警告
func lamp(_at: Vector2, _size: float, _kind := "") -> void:
	pass

## 搖桿：at＝中心、push＝握把推到哪（-1～1）
func stick(_at: Vector2, _radius: float, _push: Vector2) -> void:
	pass

## 車體耐久、行進速度：frac 0～1；red_zone＝左邊畫紅色警戒區；warning＝低於警戒（數字變紅）
func dial(_r: Rect2, _title: String, _value: String, _small: String, _frac: float, _red_zone := false, _warning := false) -> void:
	pass

## 裡面放一段話與按鍵的大面板：左上圖示、標題，下面會換行的內文
func dialog(r: Rect2, name: String, title: String, body: String, color := main, words := main) -> void:
	plate("panel", r)
	icon(name, r.position + Vector2(P(32), P(29)), P(24), color)
	text(r.position + Vector2(P(50), P(29)), title, 17, color, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - P(66))
	rule(r.position + Vector2(P(18), P(47)), r.size.x - P(36))
	var fs := _fs(11.5)
	on.draw_multiline_string(font, r.position + Vector2(P(20), P(57) + fs), body, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - P(40), fs, 5, ink(words), TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND)

# ───────────── 畫格子共用的小工具 ─────────────

func _box(r: Rect2, back: Color, edge: Color, thick := 1.0) -> void:
	if back.a > 0.0:
		on.draw_rect(r, ink(back))
	if edge.a > 0.0:
		on.draw_rect(r.grow(-thick / 2.0), ink(edge), false, thick)

## 由左往右的漸層：stops＝[[位置 0～1, 顏色], …]
func _across(r: Rect2, stops: Array) -> void:
	for i in stops.size() - 1:
		var x0 := r.position.x + r.size.x * float(stops[i][0])
		var x1 := r.position.x + r.size.x * float(stops[i + 1][0])
		var a := ink(stops[i][1])
		var b := ink(stops[i + 1][1])
		on.draw_polygon([Vector2(x0, r.position.y), Vector2(x1, r.position.y), Vector2(x1, r.end.y), Vector2(x0, r.end.y)], [a, b, b, a])

func _down(r: Rect2, top: Color, low: Color) -> void:
	var a := ink(top)
	var b := ink(low)
	on.draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [a, a, b, b])
