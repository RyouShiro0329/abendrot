class_name HudLayout
extends RefCounted
## 戰場介面的版面：算出每顆按鍵與兩個受損圖在螢幕上的範圍。介面（ui/hud.gd）只管畫，按鍵擺哪裡都問這裡。
## 版面單位 u＝螢幕短邊的 1/30；字級 fs 是 12 的整數倍（像素字型放大才不會糊）。
## 按鍵配置（系統設定選）：雙指是原位；三指把左臂鍵移到左上、小地圖與撤離鍵下移；四指再把右臂鍵移到右上、敵機受損圖縮小左移；
## 左撇子左右對調；自訂是玩家在編輯模式（ui/layout_editor.gd）自己擺的。

const LAYOUTS := [[0, "雙指"], [1, "三指"], [2, "四指"], [3, "左撇子"], [4, "自訂一"], [5, "自訂二"], [6, "自訂三"]]
## 自訂配置可以搬動的項目（搖桿是按哪裡就出現在哪裡，不用搬）
const EDITABLE := {"armR": "右臂", "armL": "左臂", "back": "背部", "shell": "彈種", "reload": "裝彈", "free": "自由瞄準", "lock": "鎖定", "part": "部位", "target": "換目標", "evac": "撤離", "map": "小地圖", "repair": "維修",
	"smoke": "煙幕", "charge": "爆破", "foe_view": "敵人命中螢幕", "self_view": "座機受損圖"}
const SOMETIMES := ["repair", "smoke", "charge", "reload"]      # 可以搬、但排在別的鍵後面、不一定出現的鍵

## 畫成圓鍵的（其他是方鍵）。圓鍵的範圍是正方形，按得到的也是整個正方形
const ROUND := ["back", "shell", "reload", "target", "lock", "part", "free", "repair", "smoke", "charge", "set"]

var u := 20.0
var fs := 12
var buttons := {}                # 名稱 → Rect2
var foe_rect := Rect2()
var self_rect := Rect2()
var gauges: Array[Rect2] = []    # 兩個圓儀表：車體耐久、行進速度（座機受損圖的左右）
var tac_side := Rect2()          # 戰術地圖右邊的面板
var stick_right := false         # 左撇子：搖桿在右半邊
var touch := {}                  # 名稱 → 按得到的範圍（只列和外觀不一樣大的，自訂配置才有）
var fades := {}                  # 名稱 → 不透明度（只列有調過的，自訂配置才有）

func measure(s: Vector2) -> void:
	var short := minf(s.x, s.y)
	u = minf(short / 30.0, maxf(s.x, s.y) / 66.7)      # 比 800:360 方的畫面（平板）改以寬為準
	fs = 12 * maxi(1, roundi(short / 400.0))

## 舊版 800×360 畫面上的 v 個 CSS 像素（u 是短邊的 1/30＝舊版 12 像素）
func p(v: float) -> float:
	return v * u / 12.0

## 某一項的範圍（按鍵或受損圖）
func rect_of(name: String) -> Rect2:
	return foe_rect if name == "foe_view" else (self_rect if name == "self_view" else buttons.get(name, Rect2()))

## 按得到的範圍：沒有另外調過就是看到的那一塊
func touch_of(name: String) -> Rect2:
	return touch.get(name, buttons.get(name, Rect2()))

func fade(name: String) -> float:
	return fades.get(name, 1.0)

## 把現成配置（LAYOUTS 的 0～3）換算成自訂配置的內容，編輯時拿來當起點。只列和雙指不同的項目
static func as_custom(s: Vector2, which: int) -> Dictionary:
	var base := HudLayout.new()
	base.battle(s, SOMETIMES, 0, {})
	var l := HudLayout.new()
	l.battle(s, SOMETIMES, which, {})
	var out := {}
	for name: String in EDITABLE:
		var r := l.rect_of(name)
		if not r.is_equal_approx(base.rect_of(name)):
			var c := r.get_center() / s
			out[name] = {"x": c.x, "y": c.y, "k": r.size.x / base.rect_of(name).size.x}
	if l.stick_right:
		out["stick"] = {"right": true}
	return out

func _put(name: String, r: Rect2) -> void:
	if name == "foe_view":
		foe_rect = r
	elif name == "self_view":
		self_rect = r
	else:
		buttons[name] = r

## 把某一項的中心移到螢幕比例 (x, y)，大小乘 scale
func move(name: String, s: Vector2, x: float, y: float, scale := 1.0) -> void:
	var size := rect_of(name).size * scale
	_put(name, Rect2(Vector2(x, y) * s - size / 2.0, size))

## 戰鬥中的版面。extra＝這一刻才有的鍵（repair、smoke、charge、reload、store、shoulder、scope、rng_up／rng_dn、set、fly）；which＝按鍵配置；custom＝自訂配置的內容；
## keep_hidden＝被隱藏的項目也留著（編輯模式要看得到才能改回來）
func battle(s: Vector2, extra: Array, which: int, custom: Dictionary, keep_hidden := false) -> void:
	measure(s)
	touch = {}
	fades = {}
	var r := p(42)                                 # 圓形開火鍵的半徑（舊版 84 像素寬）
	var z := minf(s.x * 0.23, s.y * 0.405)
	foe_rect = Rect2(s.x - z - s.x * 0.012, s.y * 0.035, z, roundf(z * 0.62))
	z = roundf(minf(s.x * 0.135, s.y * 0.255))
	self_rect = Rect2(s.x / 2.0 - z / 2.0, s.y - z - s.y * 0.01, z, z)
	buttons = {
		"armR": Rect2(s.x - p(108), s.y - p(106), r * 2.0, r * 2.0),
		"armL": Rect2(s.x - p(205), s.y - p(106), r * 2.0, r * 2.0),
		# 圓鍵：手機上直徑約 1 公分，拇指按得準；都在開火鍵與搖桿旁邊，不用移動手掌
		"back": _disc(s.x - p(54), s.y - p(140), p(57)),
		"shell": _disc(s.x - p(116), s.y - p(138), p(53)),
		"target": _disc(p(176), s.y - p(203), p(51)),
		"lock": _disc(p(176), s.y - p(149), p(51)),
		"part": _disc(p(176), s.y - p(95), p(51)),
		"free": _disc(p(176), s.y - p(41), p(51)),
		"evac": Rect2(p(16), p(110), p(88), p(34)),
		"map": Rect2(p(16), p(13), p(88), p(88)),
		"brief": Rect2(p(113), p(9), p(146), p(50)),
	}
	if extra.has("repair"):          # 「維修」，一直都在：左臂鍵的左邊
		buttons["repair"] = _disc(s.x - p(239), s.y - p(64), p(55))
	if extra.has("reload"):          # 「裝彈」：彈種鍵的正上方，按開火鍵的拇指往上就到
		buttons["reload"] = _disc(s.x - p(100), s.y - p(194), p(55))
	stick_right = which == 3 or (which >= 4 and bool((custom.get("stick", {}) as Dictionary).get("right", false)))
	if which == 1 or which == 2:
		move("armL", s, 0.075, 0.145)
		move("map", s, 0.074, 0.38, 0.85)           # 左臂鍵、小地圖、撤離由上往下排一直線，右邊留給展開的作戰目標
		move("evac", s, 0.074, 0.56)
	if which == 2:
		move("armR", s, 0.922, 0.145)
		move("foe_view", s, 0.718, 0.19, 0.8)
	if which == 3:
		for name in ["armR", "armL", "back", "shell", "free", "lock", "part", "target", "repair", "reload"]:
			if not buttons.has(name):
				continue
			var b: Rect2 = buttons[name]
			buttons[name] = Rect2(Vector2(s.x - b.end.x, b.position.y), b.size)
	if which < 4:
		custom = {}
	for name: String in custom:
		_customize(name, s, custom, keep_hidden)
	_place_gauges(s)
	if extra.has("set"):             # 任務牌下面的「設定」
		buttons["set"] = _disc(p(134), p(83), p(38))
	if extra.has("fly"):             # 支援機在天上時：羅盤右下方的「按住看」
		buttons["fly"] = Rect2(s.x / 2.0 + p(92), p(90), p(152), p(30))
	if extra.has("smoke"):
		var by: Rect2 = buttons.get("shell", _disc(s.x - p(116), s.y - p(138), p(53)))      # 跟著彈種鍵，擺在靠畫面中央的那一側（左撇子、自訂配置也對）
		buttons["smoke"] = _disc(by.get_center().x + p(59) * (1.0 if by.get_center().x < s.x / 2.0 else -1.0), by.get_center().y, p(53))
		_customize("smoke", s, custom, keep_hidden)
	if extra.has("charge"):          # 站在工事旁邊才出現的「爆破」：彈種鍵再往畫面中央過去一格（隔著煙幕鍵的位置）
		var by2: Rect2 = buttons.get("shell", _disc(s.x - p(116), s.y - p(138), p(53)))
		buttons["charge"] = _disc(by2.get_center().x + p(118) * (1.0 if by2.get_center().x < s.x / 2.0 else -1.0), by2.get_center().y, p(55))
		_customize("charge", s, custom, keep_hidden)
	if extra.has("store"):
		buttons["store"] = Rect2(u, s.y * 0.44, u * 7.6, u * 2.6)
	if extra.has("rng_up"):          # 瞄準鏡裝定距離（德式、蘇式分劃）：視野圓的右下外側，上下兩顆
		var view_r := minf(s.x, s.y) * 0.46
		buttons["rng_up"] = Rect2(s.x / 2.0 + view_r * 0.78, s.y / 2.0 - u * 3.1, u * 5.2, u * 2.8)
		buttons["rng_dn"] = Rect2(s.x / 2.0 + view_r * 0.78, s.y / 2.0 + u * 0.3, u * 5.2, u * 2.8)
	if extra.has("shoulder") and extra.has("scope"):      # 手機的自由瞄準：羅盤下面並排「換肩」與「瞄準鏡」
		buttons["shoulder"] = Rect2(s.x / 2.0 - u * 7.3, u * 5.5, u * 7.0, u * 2.4)
		buttons["scope"] = Rect2(s.x / 2.0 + u * 0.3, u * 5.5, u * 7.0, u * 2.4)
	elif extra.has("shoulder"):
		buttons["shoulder"] = Rect2(s.x / 2.0 - u * 3.5, u * 5.5, u * 7.0, u * 2.4)
	elif extra.has("scope"):           # 瞄準鏡裡：視野圓的左邊外側一顆「退出」
		var view_r2 := minf(s.x, s.y) * 0.46
		buttons["scope"] = Rect2(s.x / 2.0 - view_r2 * 0.78 - u * 5.4, s.y / 2.0 - u * 1.4, u * 5.4, u * 2.8)
	_make_room(s, SOMETIMES.filter(func(n: String) -> bool: return not custom.has(n)) + ["store", "rng_up", "rng_dn", "scope", "shoulder", "set", "fly"])

## 某一項照自訂配置的內容擺（內容裡沒有這一項、或這一刻沒有這顆鍵，就不動）
func _customize(name: String, s: Vector2, custom: Dictionary, keep_hidden: bool) -> void:
	if not custom.has(name) or not EDITABLE.has(name) or not (buttons.has(name) or name.ends_with("_view")):
		return
	var c: Dictionary = custom[name]
	move(name, s, float(c.x), float(c.y), float(c.k))
	if c.get("hide", false) and not keep_hidden:      # 隱藏：不畫、也按不到
		_put(name, Rect2())
		buttons.erase(name)
		return
	if c.has("a"):
		fades[name] = clampf(float(c.a), 0.2, 1.0)
	if c.has("h") and buttons.has(name):       # 觸控範圍是外觀的幾倍，中心不變
		var b: Rect2 = buttons[name]
		var area := b.size * clampf(float(c.h), 0.6, 2.0)
		touch[name] = Rect2(b.get_center() - area / 2.0, area)

## 臨時出現的鍵（煙幕、爆破、任務物資、距離＋／－、退出瞄準鏡、換肩、設定、按住看）不能壓到別的鍵或兩張受損圖，也不能蓋住畫面中央的準星與分劃
## （主人 2026-12-22：不要被其他的按鈕擋住）。按鍵配置有好幾種、還能自訂，固定位置一定會有撞到的時候，
## 所以擺好之後檢查：有重疊就在原位附近找最近的空位（先上下、再左右，一次挪半顆鍵的距離）。
func _make_room(s: Vector2, names: Array) -> void:
	var keep := minf(s.x, s.y) * 0.23                  # 準星與分劃佔的範圍（半徑）
	var foe := foe_rect
	foe.size.y += p(20)                                # 連下面那一行「部位名稱與百分比」
	var centre := Rect2(s / 2.0 - Vector2(keep, keep), Vector2(keep, keep) * 2.0)
	var free := func(name: String, t: Rect2) -> bool:
		if t.position.x < 0.0 or t.position.y < 0.0 or t.end.x > s.x or t.end.y > s.y or t.intersects(centre) or t.intersects(foe) or t.intersects(self_rect):
			return false
		for g in gauges:
			if t.intersects(g):
				return false
		for other: String in buttons:
			if other != name and touch_of(other).grow(u * 0.15).intersects(t):
				return false
		return true
	for name: String in names:
		if not buttons.has(name):
			continue
		var r: Rect2 = buttons[name]
		var found := false
		for ring in range(0, 14):
			for d: Vector2 in ([Vector2.ZERO] if ring == 0 else [Vector2(0, -ring), Vector2(0, ring), Vector2(ring, 0), Vector2(-ring, 0), Vector2(ring, -ring), Vector2(ring, ring), Vector2(-ring, -ring), Vector2(-ring, ring)]):
				var t := Rect2(r.position + d * r.size * 0.5, r.size)
				if free.call(name, t):
					buttons[name] = t
					found = true
					break
			if found:
				break
		if found:
			continue
		var near := INF                                # 八個方向都沒有：整個畫面一格一格找離原位最近的空位（16:9 又開瞄準鏡、又有支援機時才會走到這裡）
		var step := p(10)
		for ix in ceili((s.x - r.size.x) / step):
			for iy in ceili((s.y - r.size.y) / step):
				var t := Rect2(Vector2(ix, iy) * step, r.size)
				var far := t.position.distance_to(r.position)
				if far < near and free.call(name, t):
					near = far
					buttons[name] = t

func _disc(x: float, y: float, d: float) -> Rect2:
	return Rect2(x - d / 2.0, y - d / 2.0, d, d)

## 兩個圓儀表貼在座機受損圖的左右；寬度不夠的螢幕（16:9）就縮小，不會壓到旁邊的鍵
func _place_gauges(s: Vector2) -> void:
	var half := self_rect.size.x / 2.0 - p(3)
	var cx := s.x / 2.0
	var band := Rect2(0, s.y - p(86), s.x, p(80))
	gauges = []
	for side: float in [-1.0, 1.0]:
		var room := p(80)
		for name: String in buttons:
			var b: Rect2 = buttons[name]
			if b.intersects(band) and (b.get_center().x - cx) * side > half:
				room = minf(room, (b.position.x - cx if side > 0.0 else cx - b.end.x) - half - p(4))
		var d := clampf(room, p(46), p(78))
		gauges.append(_disc(cx + side * (half + p(1) + d / 2.0), s.y - p(7) - d / 2.0, d))

## 戰術地圖本體的範圍（aspect＝地圖的寬除以高）
func tac_rect(s: Vector2, aspect: float) -> Rect2:
	var h := s.y - p(32)
	return Rect2(p(18), p(16), h * aspect, h)

## 戰術地圖開著時的按鍵與右邊的面板（battle/tac_side.gd 畫）
func tac(s: Vector2, aspect: float) -> void:
	touch = {}
	var x := tac_rect(s, aspect).end.x + p(26)
	var w := minf(s.x - x - p(18), p(500))
	tac_side = Rect2(x, p(20), w, s.y - p(40))
	var gap := p(5)
	var bw := (w - gap * 3.0) / 4.0
	var y := tac_side.end.y
	buttons = {"sup_go": Rect2(x, y - p(94), w, p(36)),
		"map_close": Rect2(x, y - p(36), w * 0.5, p(36)), "tac_in": Rect2(x + w * 0.5 + gap, y - p(36), w * 0.25 - gap, p(36)), "tac_out": Rect2(x + w * 0.75 + gap, y - p(36), w * 0.25 - gap, p(36))}
	var i := 0
	for kind in ["drop", "recon", "bomb", "fix"]:
		buttons["sup_" + kind] = Rect2(x + i * (bw + gap), y - p(136), bw, p(38))
		i += 1

## 展開的作戰目標清單（兩欄）：任務牌正下方，右邊不碰到敵人命中螢幕
func goals(s: Vector2, count: int) -> Rect2:
	var b: Rect2 = buttons.get("brief", Rect2(p(113), p(9), p(146), p(50)))
	return Rect2(b.position.x, b.end.y + p(2), minf(p(306), s.x - p(170) - b.position.x), ceili(count / 2.0) * p(14.5) + p(11))

## 撤離確認與座機損毀的面板
func dialog(s: Vector2) -> Rect2:
	return Rect2(s.x / 2.0 - p(170), s.y / 2.0 - p(88), p(340), p(170))

func evac(s: Vector2) -> void:
	touch = {}
	var d := dialog(s)
	buttons = {"evac_yes": Rect2(d.position.x + p(16), d.end.y - p(54), p(180), p(40)), "evac_no": Rect2(d.position.x + p(204), d.end.y - p(54), p(120), p(40))}

func cine(s: Vector2) -> void:
	touch = {}
	buttons = {"skip": Rect2(s.x - u * 8.0, s.y * 0.89 - u * 3.2, u * 7.0, u * 2.6)}

func over(s: Vector2) -> void:
	touch = {}
	var d := dialog(s)
	buttons = {"again": Rect2(d.position.x + p(80), d.end.y - p(54), p(180), p(40))}
