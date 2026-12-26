class_name HudLayout
extends RefCounted
## 戰場介面的版面：算出每顆按鍵與兩個受損圖在螢幕上的範圍。介面（ui/hud.gd）只管畫，按鍵擺哪裡都問這裡。
## 版面單位 u＝螢幕短邊的 1/30；字級 fs 是 12 的整數倍（像素字型放大才不會糊）。
## 按鍵配置（系統設定選）：雙指是原位；三指把左臂鍵移到左上、小地圖與撤離鍵下移；四指再把右臂鍵移到右上、敵機受損圖縮小左移；
## 左撇子左右對調；自訂是玩家在編輯模式（ui/layout_editor.gd）自己擺的。

const LAYOUTS := [[0, "雙指"], [1, "三指"], [2, "四指"], [3, "左撇子"], [4, "自訂一"], [5, "自訂二"], [6, "自訂三"]]
## 自訂配置可以搬動的項目（搖桿是按哪裡就出現在哪裡，不用搬）
const EDITABLE := {"armR": "右臂", "armL": "左臂", "back": "背部", "shell": "彈種", "free": "自由瞄準", "lock": "鎖定", "part": "部位", "target": "換目標", "evac": "撤離", "map": "小地圖", "repair": "維修",
	"foe_view": "敵機受損圖", "self_view": "座機受損圖"}

var u := 20.0
var fs := 12
var buttons := {}                # 名稱 → Rect2
var foe_rect := Rect2()
var self_rect := Rect2()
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
	base.battle(s, ["repair"], 0, {})
	var l := HudLayout.new()
	l.battle(s, ["repair"], which, {})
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

## 戰鬥中的版面。extra＝這一刻才有的鍵（repair、smoke、store、shoulder、scope、rng_up／rng_dn、set、fly）；which＝按鍵配置；custom＝自訂配置的內容；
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
		# 以下照舊版 800×360 畫面上的位置（p() 是舊版的 CSS 像素）
		"back": Rect2(s.x - p(135), s.y - p(161), p(111), p(44)),
		"shell": Rect2(s.x - p(205), s.y - p(161), p(63), p(44)),
		"target": Rect2(p(152), s.y - p(219), p(48), p(46)),
		"lock": Rect2(p(152), s.y - p(167), p(48), p(46)),
		"part": Rect2(p(152), s.y - p(115), p(48), p(46)),
		"free": Rect2(p(152), s.y - p(64), p(48), p(46)),
		"evac": Rect2(p(16), p(110), p(88), p(36)),
		"map": Rect2(p(16), p(13), p(88), p(88)),
		"brief": Rect2(p(120), p(11), p(168), p(50)),
	}
	if extra.has("repair"):          # 座機受傷才出現的「維修」：左臂鍵的左邊
		buttons["repair"] = Rect2(s.x - p(273), s.y - p(94), p(62), p(46))
	stick_right = which == 3 or (which >= 4 and bool((custom.get("stick", {}) as Dictionary).get("right", false)))
	if which == 1 or which == 2:
		move("armL", s, 0.075, 0.145)
		move("map", s, 0.074, 0.46, 0.85)
		move("evac", s, 0.225, 0.305)
	if which == 2:
		move("armR", s, 0.922, 0.145)
		move("foe_view", s, 0.718, 0.19, 0.8)
	if which == 3:
		for name in ["armR", "armL", "back", "shell", "free", "lock", "part", "target", "repair"]:
			if not buttons.has(name):
				continue
			var b: Rect2 = buttons[name]
			buttons[name] = Rect2(Vector2(s.x - b.end.x, b.position.y), b.size)
	if which >= 4:
		for name: String in custom:
			if EDITABLE.has(name) and (buttons.has(name) or name.ends_with("_view")):
				var c: Dictionary = custom[name]
				move(name, s, float(c.x), float(c.y), float(c.k))
				if c.get("hide", false) and not keep_hidden:      # 隱藏：不畫、也按不到
					_put(name, Rect2())
					buttons.erase(name)
					continue
				if c.has("a"):
					fades[name] = clampf(float(c.a), 0.2, 1.0)
				if c.has("h") and buttons.has(name):       # 觸控範圍是外觀的幾倍，中心不變
					var b: Rect2 = buttons[name]
					var area := b.size * clampf(float(c.h), 0.6, 2.0)
					touch[name] = Rect2(b.get_center() - area / 2.0, area)
	if extra.has("set"):             # 擊毀數旁邊的「設定」
		buttons["set"] = Rect2(p(176), p(63), p(52), p(26))
	if extra.has("fly"):             # 支援機在天上時：羅盤右下方的「按住看」
		buttons["fly"] = Rect2(s.x / 2.0 + p(92), p(90), p(152), p(28))
	if extra.has("smoke"):
		buttons["smoke"] = Rect2(s.x - p(275), s.y - p(161), p(63), p(44))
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
	_make_room(s, (["repair"] if not custom.has("repair") or which < 4 else []) + ["rng_up", "rng_dn", "scope", "shoulder", "set", "fly"])

## 臨時出現的鍵（距離＋／－、退出瞄準鏡、換肩、設定、按住看）不能壓到別的鍵或兩張受損圖，也不能蓋住畫面中央的準星與分劃
## （主人 2026-12-22：不要被其他的按鈕擋住）。按鍵配置有好幾種、還能自訂，固定位置一定會有撞到的時候，
## 所以擺好之後檢查：有重疊就在原位附近找最近的空位（先上下、再左右，一次挪半顆鍵的距離）。
func _make_room(s: Vector2, names: Array) -> void:
	var keep := minf(s.x, s.y) * 0.23                  # 準星與分劃佔的範圍（半徑）
	var centre := Rect2(s / 2.0 - Vector2(keep, keep), Vector2(keep, keep) * 2.0)
	for name: String in names:
		if not buttons.has(name):
			continue
		var r: Rect2 = buttons[name]
		var best := r
		var found := false
		for ring in range(0, 14):
			for d: Vector2 in ([Vector2.ZERO] if ring == 0 else [Vector2(0, -ring), Vector2(0, ring), Vector2(ring, 0), Vector2(-ring, 0), Vector2(ring, -ring), Vector2(ring, ring), Vector2(-ring, -ring), Vector2(-ring, ring)]):
				var t := Rect2(r.position + d * r.size * 0.5, r.size)
				if t.position.x < 0.0 or t.position.y < 0.0 or t.end.x > s.x or t.end.y > s.y or t.intersects(centre):
					continue
				var hit := t.intersects(foe_rect) or t.intersects(self_rect)
				for other: String in buttons:
					if other != name and touch_of(other).grow(u * 0.15).intersects(t):
						hit = true
				if not hit:
					best = t
					found = true
					break
			if found:
				break
		buttons[name] = best

## 戰術地圖本體的範圍（aspect＝地圖的寬除以高）
func tac_rect(s: Vector2, aspect: float) -> Rect2:
	var h := s.y * 0.86
	return Rect2(s.x * 0.08, s.y * 0.07, h * aspect, h)

## 戰術地圖開著時的按鍵（地圖本體右邊的一欄）
func tac(s: Vector2, aspect: float) -> void:
	touch = {}
	var tr := tac_rect(s, aspect)
	var px := tr.end.x + u * 2.0
	var bw := u * 7.0
	buttons = {"tac_in": Rect2(px + (bw + u * 0.5) * 2.0, tr.end.y - u * 2.8, u * 3.2, u * 2.8), "tac_out": Rect2(px + (bw + u * 0.5) * 2.0 + u * 3.6, tr.end.y - u * 2.8, u * 3.2, u * 2.8),
		"sup_drop": Rect2(px, tr.end.y - u * 11.4, bw, u * 2.6), "sup_recon": Rect2(px + bw + u * 0.5, tr.end.y - u * 11.4, bw, u * 2.6), "sup_bomb": Rect2(px + (bw + u * 0.5) * 2.0, tr.end.y - u * 11.4, bw, u * 2.6), "sup_fix": Rect2(px + (bw + u * 0.5) * 3.0, tr.end.y - u * 11.4, bw, u * 2.6),
		"sup_go": Rect2(px, tr.end.y - u * 8.2, bw * 2.0 + u * 0.5, u * 2.8), "map_close": Rect2(px, tr.end.y - u * 2.8, bw * 2.0 + u * 0.5, u * 2.8)}

func evac(s: Vector2) -> void:
	touch = {}
	buttons = {"evac_yes": Rect2(s.x / 2.0 - u * 10.5, s.y / 2.0 + u * 1.5, u * 10.0, u * 3.2), "evac_no": Rect2(s.x / 2.0 + u * 0.5, s.y / 2.0 + u * 1.5, u * 10.0, u * 3.2)}

func cine(s: Vector2) -> void:
	touch = {}
	buttons = {"skip": Rect2(s.x - u * 8.0, s.y * 0.89 - u * 3.2, u * 7.0, u * 2.6)}

func over(s: Vector2) -> void:
	touch = {}
	buttons = {"again": Rect2(s.x / 2.0 - u * 5.0, s.y / 2.0 + u * 1.5, u * 10.0, u * 3.2)}
