class_name ScopeReticle
extends RefCounted
## 瞄準鏡的分劃（主人 2026-12-22：做成可以切換，二戰德國、美國、蘇聯等，原本的當預設；要做成真實的那種）。
## 系統設定「瞄準鏡分劃」選，存在 Game.settings.scope。只管畫分劃；暗角、倍率、散布圈在 ui/hud.gd。
##
## 真品有兩種用法，這裡照著分：
##   固定刻度（預設、美式）：分劃不動，各距離的線刻在準星下方，砲手把對應距離的線壓在目標上。
##   裝定距離（德式、蘇式，ADJUSTABLE）：砲手先轉距離輪裝定距離，瞄準記號跟著往下移，再把記號壓在目標上（等於砲口抬高）。
##     遊戲裡用「距離＋／－」兩顆鍵裝定（瞄準鏡開著、選這兩種分劃時才出現），每格 25 公尺。
## 彈道完全一樣：一律是歸零 50 公尺的直瞄，記號往下移多少就是那個距離的彈著偏低多少（Arsenal.holdover）。
##
## 各分劃的依據與自己補的地方（距離一律標遊戲裡的公尺；真品德、蘇標百公尺，美標百碼）：
##   德式 TZF 系列——依據：美軍 1942 年《Tactical and Technical Trends》第 8 期對 TZF 5b 的描述：中央一個三角、兩側各三個較小的三角，
##     整排約佔 1.5 度；另有一片圓形的距離板，上面是標了數字的小圓圈，轉距離輪時距離板轉動、對著固定的指標，同時整排三角上下移動。沒有十字線。
##     自己補的：三角的確切大小、指標放在正上方（原文沒寫位置）。
##   美式 M70 系列——依據：對該系列的使用說明：最上面一個「＋」是校正砲管用的基準（不是拿來瞄的），正下方是一條虛線與各距離的橫線，
##     把對應距離的橫線壓到目標上；橫線往左右延伸的部分用來估偏移量。自己補的：橫線的確切寬度。
##   蘇式 TSh／TMFD 系列——依據：視野上半部是各彈種各一排的距離刻度，一條橫線橫過各排，橫線對到的數字就是各彈種在這個仰角打得到的距離。
##     這一型找不到完整的原廠說明：中央瞄準記號的形狀（尖角與兩側的短線）是照常見的復原圖畫的；真品是橫線固定、刻度移動，這裡為了好讀改成刻度固定、橫線移動。
const STYLES := [[0, "預設"], [1, "德式"], [2, "美式"], [3, "蘇式"]]
const ADJUSTABLE := [1, 3]       # 要裝定距離的分劃
const STEP := 25.0               # 距離輪一格幾公尺
const INK := Color(0.07, 0.06, 0.05, 0.92)
const HALO := Color(0.93, 0.89, 0.78, 0.28)     # 分劃線外面一圈淡淡的亮邊：背景很暗（樹林、夜色）時還看得到

## 畫分劃。ci 畫在哪個節點上；c 視野中心（＝砲管歸零 50 公尺的方向）；r 視野半徑；u 介面單位；write＝寫字（位置、字、字級）；fs 字級。
## cfg：px＝每單位正切值幾個像素；set＝裝定的距離；speed＝現在這種彈的初速；reach＝打得到多遠；
##      shells＝[[標籤, 初速, 射程], …]（蘇式的各排刻度）
static func draw(ci: CanvasItem, style: int, c: Vector2, r: float, u: float, cfg: Dictionary, write: Callable, fs: int) -> void:
	match style:
		1: _german(ci, c, r, u, cfg, write, fs)
		2: _american(ci, c, r, u, cfg, write, fs)
		3: _soviet(ci, c, r, u, cfg, write, fs)
		_: _plain(ci, c, r, u, cfg, write, fs)

## 某個距離的彈著在視野中心下方幾個像素
static func below(d: float, speed: float, px: float) -> float:
	return Arsenal.holdover(d, speed) / d * px if speed > 0.0 else 0.0

## 瞄準記號現在在視野中心下方幾個像素（固定刻度的分劃是 0）
static func mark_offset(style: int, cfg: Dictionary) -> float:
	return below(float(cfg.set), float(cfg.speed), float(cfg.px)) if ADJUSTABLE.has(style) else 0.0

static func _ranges(cfg: Dictionary) -> Array:
	var list := []
	var d := 75.0
	while d <= float(cfg.reach) + 0.1 and d <= 200.0:
		list.append(d)
		d += STEP
	return list

static func _line(ci: CanvasItem, a: Vector2, b: Vector2, w: float) -> void:
	ci.draw_line(a, b, HALO, w + 2.0)
	ci.draw_line(a, b, INK, w)

## 實心三角：頂點在 tip、往下張開
static func _tri(ci: CanvasItem, tip: Vector2, h: float) -> void:
	var pts := PackedVector2Array([tip, tip + Vector2(h * 0.55, h), tip + Vector2(-h * 0.55, h)])
	ci.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), HALO, 2.0)
	ci.draw_colored_polygon(pts, INK)

## 尖角（山形，不封底）：頂點在 tip
static func _chevron(ci: CanvasItem, tip: Vector2, h: float, w: float) -> void:
	_line(ci, tip, tip + Vector2(h * 0.7, h), w)
	_line(ci, tip, tip + Vector2(-h * 0.7, h), w)

## 預設：十字線中間留空給散布圈，正下方是各距離的橫刻度（擠在一起的略過）
static func _plain(ci: CanvasItem, c: Vector2, r: float, u: float, cfg: Dictionary, write: Callable, fs: int) -> void:
	var gap := r * 0.16
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
		_line(ci, c + d * gap, c + d * r, maxf(1.0, u * 0.08))
		_line(ci, c + d * r * 0.62, c + d * r, maxf(3.0, u * 0.26))      # 外段加粗
	var last := 0.0
	for d: float in _ranges(cfg):
		var y := below(d, float(cfg.speed), float(cfg.px))
		if y - last < fs * 1.15:
			continue
		last = y
		var w := u * (0.9 if int(d) % 50 == 0 else 0.55)
		_line(ci, c + Vector2(-w, y), c + Vector2(w, y), maxf(1.0, u * 0.1))
		write.call(c + Vector2(w + u * 0.5, y + fs * 0.36), "%d" % int(d), fs)

## 德式：一排三角（跟著裝定的距離上下移）＋外圈的距離板（跟著轉，裝定的距離對著正上方的指標）
static func _german(ci: CanvasItem, c: Vector2, r: float, u: float, cfg: Dictionary, write: Callable, fs: int) -> void:
	var px := float(cfg.px)
	var at := c + Vector2(0, mark_offset(1, cfg))
	var outer := px * tan(deg_to_rad(0.75))            # 整排佔 1.5 度：最外側的三角離中央 0.75 度
	var big := outer * 0.32
	_tri(ci, at, big)
	for i in range(1, 4):
		for sx: float in [-1.0, 1.0]:
			_tri(ci, at + Vector2(sx * outer * i / 3.0, big * 0.5), big * 0.5)
	var ring := r * 0.68                               # 比視野邊緣小一圈：最上面那一段不要和畫面上方的羅盤疊在一起
	var dot := maxf(2.5, u * 0.22)
	var d := Arsenal.ZERO
	while d <= float(cfg.reach) + 0.1 and d <= 200.0:      # 距離板：每格一個小圓圈與數字
		var a := -PI / 2.0 + (d - float(cfg.set)) / STEP * deg_to_rad(13.0)
		var p := c + Vector2(cos(a), sin(a)) * ring
		ci.draw_arc(p, dot, 0, TAU, 12, HALO, 3.0)
		ci.draw_arc(p, dot, 0, TAU, 12, INK, 1.5)
		var q := c + Vector2(cos(a), sin(a)) * (ring - dot - fs * 0.9)
		write.call(q + Vector2(-fs * 0.8, fs * 0.36), "%d" % int(d), fs)
		d += STEP
	var tip := c + Vector2(0, -ring - dot - 1.0)           # 固定的指標
	var pts := PackedVector2Array([tip, tip + Vector2(dot * 1.1, -dot * 2.2), tip + Vector2(-dot * 1.1, -dot * 2.2)])
	ci.draw_colored_polygon(pts, INK)

## 美式：最上面的「＋」是校正基準，正下方虛線串起各距離的橫線（固定刻度）
static func _american(ci: CanvasItem, c: Vector2, r: float, u: float, cfg: Dictionary, write: Callable, fs: int) -> void:
	var w := maxf(1.0, u * 0.09)
	var arm := r * 0.04
	_line(ci, c + Vector2(-arm, 0), c + Vector2(arm, 0), w)
	_line(ci, c + Vector2(0, -arm), c + Vector2(0, arm), w)
	var bottom := 0.0
	var last := 0.0
	var k := 0
	for d: float in _ranges(cfg):
		var y := below(d, float(cfg.speed), float(cfg.px))
		if y - last < fs * 1.15:
			continue
		last = y
		var half := r * (0.16 if k % 2 == 0 else 0.1)        # 長短相間
		_line(ci, c + Vector2(-half, y), c + Vector2(-u * 0.35, y), w)
		_line(ci, c + Vector2(u * 0.35, y), c + Vector2(half, y), w)
		write.call(c + Vector2(half + u * 0.5, y + fs * 0.36), "%d" % int(d), fs)
		bottom = y
		k += 1
	var y0 := arm + u * 0.3
	while y0 < bottom + u * 1.2:                               # 中央的虛線
		_line(ci, c + Vector2(0, y0), c + Vector2(0, minf(y0 + u * 0.45, bottom + u * 1.2)), w)
		y0 += u * 0.9

## 蘇式：上半部各彈種一排距離刻度、一條橫線指出現在的仰角；中央的尖角與兩側記號跟著裝定的距離往下移
static func _soviet(ci: CanvasItem, c: Vector2, r: float, u: float, cfg: Dictionary, write: Callable, fs: int) -> void:
	var px := float(cfg.px)
	var w := maxf(1.5, u * 0.11)
	var at := c + Vector2(0, mark_offset(3, cfg))
	var big := r * 0.07
	_chevron(ci, at, big, w)
	for i in range(1, 5):                                              # 兩側：小尖角與短線交錯
		for sx: float in [-1.0, 1.0]:
			var p := at + Vector2(sx * r * 0.1 * i, 0)
			if i % 2 == 0:
				_chevron(ci, p, big * 0.55, w)
			else:
				_line(ci, p, p + Vector2(0, big * 0.45), w)
	# 距離刻度：各彈種一排，刻度的高低＝打那個距離要的仰角，所以一條橫線橫過去，各排對到的就是各彈種打得到的距離
	var shells: Array = cfg.shells
	var most := 0.001
	for sh: Array in shells:
		most = maxf(most, Arsenal.holdover(minf(float(sh[2]), 200.0), float(sh[1])) / minf(float(sh[2]), 200.0))
	var top := c.y - r * 0.62                          # 從羅盤下面開始
	var span := r * 0.42
	for k in shells.size():
		var sh: Array = shells[k]
		var x := c.x + (k - (shells.size() - 1) / 2.0) * r * 0.3
		write.call(Vector2(x - fs * 0.6, top - fs * 0.5), str(sh[0]), fs)
		_line(ci, Vector2(x, top), Vector2(x, top + span), w * 0.7)
		var d := Arsenal.ZERO
		var last := -99.0
		while d <= minf(float(sh[2]), 200.0) + 0.1:
			var y := top + Arsenal.holdover(d, float(sh[1])) / d / most * span
			_line(ci, Vector2(x - u * 0.3, y), Vector2(x + u * 0.3, y), w * 0.7)
			if y - last >= fs * 1.05:
				write.call(Vector2(x + u * 0.5, y + fs * 0.36), "%d" % int(d), fs)
				last = y
			d += STEP
	var line_y := top + Arsenal.holdover(float(cfg.set), float(cfg.speed)) / float(cfg.set) / most * span
	_line(ci, Vector2(c.x - r * 0.62, line_y), Vector2(c.x + r * 0.62, line_y), w * 0.8)
