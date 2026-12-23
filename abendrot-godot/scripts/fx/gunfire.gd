class_name Gunfire
extends RefCounted
## 開火特效：砲口、彈道、落地，照口徑分等級，每一級長得不一樣（主人 2026-12-23：現在的開火像只是一個東西飛過來；品質要高一點，不同口徑的特效都不一樣）。
## 戰場（battle/shots.gd、ai/gunnery.gd、player_control.gd…）和戰地百科的開火展示（ui/book/book_demo.gd）都叫這一份，所以兩邊看到的一定相同。
## 等級由武器的傷害判斷（tier()），不用替每件武器另外標，新增的武器自動套用：
##   MG     機槍（7.92 公釐級）：一閃一閃的小星芒、細細的黃白曳光、幾乎沒有煙
##   AUTO   機砲（2～3.7 公分）：十字星芒加短火舌、橘紅曳光帶光點、每發一小團灰煙
##   LIGHT  輕砲（3.7～5 公分）：小火球、往前的火舌、一團硝煙、砲口下揚一點塵
##   MEDIUM 中口徑（7.5 公分級）：火球加長火舌、砲口制退器往兩側噴的火、硝煙往前衝再散開、地面一圈揚塵
##   HEAVY  大口徑（8.8 公分以上）：兩段閃光的大火球、兩側噴得更遠、又濃又久的煙、地面衝擊環加前方一道塵土、碎石彈起
## 曲射另外三種：lob()——迫擊砲（往上的一口煙）、榴彈砲與海岸砲（比 HEAVY 更大的火球、整片塵土）；rocket()——火箭（往後噴的尾焰與白煙）。

enum {MG, AUTO, LIGHT, MEDIUM, HEAVY}

const GREY := Color(0.64, 0.6, 0.52)
const PALE := Color(0.78, 0.75, 0.68)
const FLAME := Color(1, 0.62, 0.2)
const LINGER := 1.9              # 火焰停留的時間是舊版的幾倍

## 這一發算哪一級。big＝主砲等級（會擊發後座、畫面震動的那種）
static func tier(dmg: float, big: bool) -> int:
	if not big:
		return MG if dmg < 5.0 else AUTO
	return LIGHT if dmg < 70.0 else (MEDIUM if dmg < 115.0 else HEAVY)

## 開火的聲音：口徑越大越低沉、越響
static func sound(at: Vector3, t: int, own := false) -> void:
	if t == MG:
		Sound.i.gatling(at, own)
	elif t == AUTO:
		Sound.i.cannon(at, 0.42, false)
	else:
		Sound.i.cannon(at, [0.0, 0.0, 0.72, 1.0, 1.35][t], own)

static func _flame(fx: Fx, p: Vector3, v: Vector3, size: float, life: float, grow := 1.2, drag := 6.0, color := FLAME) -> void:
	var d := fx.dot(p, v, size, color, life * LINGER, 3)      # 火焰照舊版的長度只有三四幀，手機上幾乎看不到
	d.grow = grow
	d.drag = drag / LINGER

static func _star(fx: Fx, p: Vector3, size: float, life := 0.06, delay := 0.0) -> void:
	var d := fx.dot(p, Vector3.ZERO, size, Color(1, 0.7, 0.3), life * 1.5, 1)
	d.fade = false
	d.delay = delay

static func _puff(fx: Fx, p: Vector3, v: Vector3, size: float, life: float, color: Color, grow := 1.8, drag := 2.0, delay := 0.0) -> void:
	var d := fx.dot(p, v, size * 0.78, Color(color, color.a * 0.82), life, 0)
	d.grow = grow
	d.drag = drag
	d.delay = delay

static func _jitter(k: float) -> Vector3:
	return Vector3(randf_range(-k, k), randf_range(-k, k), randf_range(-k, k))

## 砲口。at 砲口位置、dir 射向
static func fire(fx: Fx, at: Vector3, dir: Vector3, t: int) -> void:
	var side := dir.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
	var ground := Vector3(at.x, Gfx.height(at.x, at.z), at.z)
	var low := at.y - ground.y < 4.5           # 離地近，砲口風才吹得到地面
	match t:
		MG:
			_star(fx, at + dir * 0.25, randf_range(0.38, 0.6), 0.035)
			for i in 2:
				_flame(fx, at + dir * randf_range(0.1, 0.4), dir * randf_range(3, 8) + _jitter(0.6), randf_range(0.1, 0.2), randf_range(0.04, 0.08), 1.5, 8.0)
			if randf() < 0.25:
				_puff(fx, at + dir * 0.3, dir * 1.2 + Vector3(0, 0.5, 0), 0.16, randf_range(0.4, 0.7), Color(PALE, 0.4), 2.2)
			fx.light(at, 0.8)
		AUTO:
			_star(fx, at + dir * 0.35, randf_range(0.8, 1.05), 0.045)
			for i in 4:
				_flame(fx, at + dir * randf_range(0.2, 0.8), dir * randf_range(5, 12) + _jitter(0.8), randf_range(0.18, 0.32), randf_range(0.05, 0.1), 1.6, 7.0)
			for s: float in [-1.0, 1.0]:
				_flame(fx, at + dir * 0.2, side * s * randf_range(2.5, 4.0) + dir * 1.5, 0.16, 0.06, 1.4, 8.0)
			_puff(fx, at + dir * 0.6, dir * 2.2 + Vector3(0.3, 0.6, 0.2), randf_range(0.22, 0.32), randf_range(0.6, 1.0), Color(GREY, 0.6), 2.4)
			fx.light(at, 1.5)
		LIGHT:
			_star(fx, at + dir * 0.6, 1.15)
			for i in 7:
				_flame(fx, at + dir * randf_range(0.3, 1.0), dir * randf_range(5, 14) + _jitter(1.0), randf_range(0.3, 0.55), randf_range(0.06, 0.12), 1.7, 7.0)
			for i in 3:
				_flame(fx, at + dir * randf_range(0.6, 1.6), dir * randf_range(1, 3), randf_range(0.4, 0.6), randf_range(0.08, 0.13), 0.8, 4.0, Color(1, 0.55, 0.15))
			for i in 5:
				_puff(fx, at + dir * randf_range(0.3, 1.2), dir * randf_range(2, 5) + Vector3(0.4, randf_range(0.5, 1.2), 0.25) + _jitter(0.5), randf_range(0.4, 0.6), randf_range(0.9, 1.4), Color(GREY, 0.8), 1.9, 2.4, 0.03)
			if low:
				fx.dust(ground + dir * 1.0, 6, 0.8)
			fx.light(at, 3.2)
		MEDIUM:
			_star(fx, at + dir * 0.9, 1.7)
			for i in 9:
				_flame(fx, at + dir * randf_range(0.3, 1.4), dir * randf_range(6, 18) + _jitter(1.0), randf_range(0.45, 0.85), randf_range(0.06, 0.13), 1.8, 7.0)
			for i in 5:
				_flame(fx, at + dir * randf_range(0.8, 2.6), dir * randf_range(1, 3), randf_range(0.6, 0.95), randf_range(0.09, 0.16), 0.8, 4.0, Color(1, 0.55, 0.15))
			for s: float in [-1.0, 1.0]:           # 砲口制退器：火往兩側噴
				for i in 3:
					_flame(fx, at + dir * 0.15, side * s * randf_range(5, 9) + dir * randf_range(-1.5, 1.0) + _jitter(0.5), randf_range(0.3, 0.5), randf_range(0.06, 0.11), 1.6, 7.0)
				_puff(fx, at + side * s * 0.6, side * s * 3.2 + Vector3(0, 0.5, 0), 0.45, randf_range(0.8, 1.2), Color(PALE, 0.7), 2.0, 3.0, 0.05)
			for i in 9:                            # 硝煙先被砲口風帶著往前衝，再慢慢飄散
				_puff(fx, at + dir * randf_range(0.4, 2.0), dir * randf_range(3, 9) + Vector3(0.4, randf_range(0.4, 1.3), 0.25) + _jitter(0.7), randf_range(0.55, 0.85), randf_range(1.2, 1.9), Color(GREY, 0.85), 1.9, 2.6, 0.04)
			if low:
				_ring(fx, ground + dir * 0.6, 14, 9.0, 0.6, 0.5)
				_cone(fx, ground, dir, 6, 7.0, 0.8)
			fx.light(at, 5.5)
		_:
			_star(fx, at + dir * 1.1, 2.4)
			_star(fx, at + dir * 1.6, 1.5, 0.05, 0.05)     # 第二段閃光：火藥氣體在砲口外又燒一次
			for i in 12:
				_flame(fx, at + dir * randf_range(0.3, 1.8), dir * randf_range(7, 22) + _jitter(1.2), randf_range(0.6, 1.1), randf_range(0.07, 0.15), 1.9, 7.0)
			for i in 7:
				_flame(fx, at + dir * randf_range(1.0, 3.6), dir * randf_range(1, 3.5), randf_range(0.8, 1.25), randf_range(0.1, 0.19), 0.8, 4.0, Color(1, 0.5, 0.13))
			for s: float in [-1.0, 1.0]:
				for i in 5:
					_flame(fx, at + dir * 0.15, side * s * randf_range(6, 13) + dir * randf_range(-2.5, 1.0) + _jitter(0.6), randf_range(0.4, 0.7), randf_range(0.07, 0.13), 1.7, 6.5)
				for i in 2:
					_puff(fx, at + side * s * randf_range(0.5, 1.2), side * s * randf_range(3, 5) + Vector3(0, 0.6, 0), randf_range(0.55, 0.75), randf_range(1.0, 1.6), Color(PALE, 0.75), 2.0, 3.0, 0.05)
			for i in 14:
				_puff(fx, at + dir * randf_range(0.4, 3.0), dir * randf_range(3, 11) + Vector3(0.4, randf_range(0.4, 1.5), 0.25) + _jitter(0.9), randf_range(0.7, 1.15), randf_range(1.7, 2.6), Color(GREY, 0.88), 1.9, 2.4, 0.04)
			for i in 4:                            # 煙的中心顏色比較深
				_puff(fx, at + dir * randf_range(0.8, 2.2), dir * randf_range(2, 5) + Vector3(0.3, 0.8, 0.2), randf_range(0.6, 0.9), randf_range(1.4, 2.0), Color(0.36, 0.33, 0.29, 0.8), 1.7, 2.2, 0.08)
			if low:
				_ring(fx, ground + dir * 0.8, 24, 13.0, 0.75, 0.55)
				_cone(fx, ground, dir, 12, 10.0, 1.1)
				fx.splinter(ground + dir * 1.5, 5, Color(0.5, 0.42, 0.3), 3.5, 0.1)
			fx.light(at, 8.0)

## 貼地往四周衝開的一圈塵（砲口風）
static func _ring(fx: Fx, p: Vector3, count: int, speed: float, size: float, life: float) -> void:
	for i in count:
		var a := float(i) / count * TAU + randf() * 0.2
		_puff(fx, p + Vector3(0, 0.2, 0), Vector3(cos(a), 0, sin(a)) * speed * randf_range(0.7, 1.1) + Vector3(0, randf_range(0.1, 0.5), 0), size, life * randf_range(0.8, 1.2), Color(0.8, 0.73, 0.58, 0.8), 2.6, 5.0)

## 砲口前方地面被掀起來的一道塵土
static func _cone(fx: Fx, p: Vector3, dir: Vector3, count: int, speed: float, size: float) -> void:
	var flat := Vector3(dir.x, 0, dir.z).normalized()
	for i in count:
		_puff(fx, p + flat * randf_range(0.5, 2.5) + Vector3(0, 0.2, 0), flat * speed * randf_range(0.5, 1.1) + Vector3(randf_range(-1.5, 1.5), randf_range(0.8, 2.4), randf_range(-1.5, 1.5)), size * randf_range(0.7, 1.1), randf_range(0.8, 1.4), Color(Fx.DUST, 0.8), 2.2, 3.2)

## 飛行中的彈頭，每幀叫一次。he＝高爆彈（彈底偏紅）
static func trace(fx: Fx, p: Vector3, dir: Vector3, step: float, dt: float, t: int, he := false) -> void:
	match t:
		MG:                    # 細細的黃白線，沒有光球
			var a := fx.dot(p, dir, 0.075, Color(1, 0.9, 0.55), dt * 1.01, 2)
			a.stretch = 16.0
			a.fade = false
		AUTO:                  # 橘紅曳光彈：亮頭、短尾
			var a := fx.dot(p, dir, 0.13, Color(1, 0.5, 0.22), dt * 1.01, 2)
			a.stretch = 11.0
			a.fade = false
			fx.dot(p, Vector3.ZERO, 0.2, Color(1, 0.78, 0.42), dt * 1.01, 3).fade = false
			var b := fx.dot(p - dir * step * 0.5, dir * 0.01, 0.07, Color(0.95, 0.36, 0.12, 0.85), 0.1, 2)
			b.stretch = 15.0
		_:
			var k: float = [0.0, 0.0, 0.8, 1.0, 1.3][t]
			var head := fx.dot(p, dir, 0.26 * k, Color(1, 0.6, 0.26) if he else Color(1, 0.8, 0.4), dt * 1.01, 2)
			head.stretch = 12.0
			head.fade = false
			fx.dot(p, Vector3.ZERO, 0.38 * k, Color(1, 0.72, 0.4) if he else Color(1, 0.9, 0.6), dt * 1.01, 3).fade = false
			var tail := fx.dot(p - dir * step * 0.5, dir * 0.01, 0.14 * k, Color(0.95, 0.45, 0.14, 0.9), 0.14 + 0.05 * k, 2)
			tail.stretch = 17.0
			if t >= MEDIUM:        # 彈底拖一道細煙
				_puff(fx, p - dir * step * randf(), _jitter(0.2) + Vector3(0.25, 0.15, 0.1), 0.26 * k, randf_range(0.8, 1.3) * k, Color(PALE, 0.55), 1.8, 0.5)
			if t == HEAVY:         # 大口徑：煙更濃，偶爾掉一點火星
				_puff(fx, p - dir * step * randf(), _jitter(0.2), 0.34, randf_range(1.2, 1.7), Color(0.6, 0.57, 0.52, 0.5), 1.6, 0.5)
				if randf() < 0.3:
					var s := fx.dot(p, _jitter(1.5), 0.08, Color(1, 0.6, 0.2), 0.3, 2)
					s.stretch = 4.0
					s.gravity = -9.0

## 打在地上
static func ground(fx: Fx, p: Vector3, dir: Vector3, t: int) -> void:
	match t:
		MG:
			_puff(fx, p, Vector3(randf_range(-0.4, 0.4), randf_range(1.5, 3), randf_range(-0.4, 0.4)), 0.18, randf_range(0.25, 0.4), Color(0.6, 0.52, 0.4, 0.8), 1.8, 3.0)
			if randf() < 0.4:
				fx.sparks(p, 1, Vector3.UP, 4.0)
		AUTO:
			fx.dust(p, 4, 0.55)
			for i in 3:
				_puff(fx, p, Vector3(randf_range(-0.6, 0.6), randf_range(2.5, 5), randf_range(-0.6, 0.6)), 0.28, randf_range(0.35, 0.6), Color(0.5, 0.42, 0.32, 0.85), 1.8, 3.0)
			fx.sparks(p, 3, Vector3.UP, 5.0)
			fx.splinter(p, 2, Color(0.55, 0.43, 0.3), 3.0, 0.08)
		_:
			var k: float = [0.0, 0.0, 0.75, 1.0, 1.35][t]
			fx.dust(p, int(14 * k), 1.2 * k)
			fx.scorch(p, 1.9 * k)
			fx.splinter(p, int(9 * k), Color(0.55, 0.43, 0.3), 6.0 * k, 0.2)
			fx.flash(p, 1.0 * k, 1.6 * k)
			for j in int(8 * k):               # 土柱：順著彈道的方向往前上方噴
				_puff(fx, p, Vector3(randf_range(-1, 1) + dir.x * 2.0, randf_range(5, 10) * k, randf_range(-1, 1) + dir.z * 2.0), randf_range(0.35, 0.6) * k, randf_range(0.7, 1.2), Color(0.42, 0.35, 0.26, 0.85), 2.0, 2.4)
			if t == HEAVY:
				_ring(fx, p, 14, 8.0, 0.55, 0.45)

## 曲射砲開火。kind：mort 迫擊砲、how 榴彈砲、coast 海岸砲與列車砲
static func lob(fx: Fx, at: Vector3, dir: Vector3, kind: String) -> void:
	var ground := Vector3(at.x, Gfx.height(at.x, at.z), at.z)
	if kind == "mort":             # 迫擊砲：砲口往上「噗」一口煙，砲座周圍一小圈塵
		_star(fx, at + dir * 0.3, 0.9, 0.05)
		for i in 4:
			_flame(fx, at + dir * randf_range(0.1, 0.5), dir * randf_range(3, 8) + _jitter(0.6), randf_range(0.22, 0.4), randf_range(0.05, 0.1), 1.6, 7.0)
		for i in 6:
			_puff(fx, at + dir * randf_range(0.2, 1.0), dir * randf_range(2, 6) + _jitter(0.8), randf_range(0.35, 0.55), randf_range(0.9, 1.5), Color(PALE, 0.8), 2.2, 2.6, 0.03)
		_ring(fx, ground, 8, 4.0, 0.4, 0.4)
		fx.light(at, 2.2)
		return
	var k := 1.7 if kind == "coast" else 1.25
	fire(fx, at, dir, HEAVY)
	_star(fx, at + dir * 1.4, 2.6 * k, 0.07)
	for i in int(10 * k):          # 比戰車砲更大的一團火與濃煙
		_flame(fx, at + dir * randf_range(0.5, 3.0 * k), dir * randf_range(2, 9) + _jitter(1.6), randf_range(0.9, 1.5) * k, randf_range(0.1, 0.22), 0.9, 4.0, Color(1, 0.5, 0.12))
	for i in int(12 * k):
		_puff(fx, at + dir * randf_range(0.5, 3.5), dir * randf_range(2, 8) + Vector3(0.5, randf_range(0.6, 2.0), 0.3) + _jitter(1.2), randf_range(0.9, 1.5) * k, randf_range(2.4, 3.6), Color(0.5, 0.47, 0.42, 0.88), 1.8, 1.8, 0.06)
	if at.y - ground.y < 8.0:
		_ring(fx, ground, int(22 * k), 15.0 * k, 0.9, 0.7)
		for i in int(10 * k):
			_puff(fx, ground + Vector3(randf_range(-2, 2), 0.3, randf_range(-2, 2)), Vector3(randf_range(-1, 1), randf_range(1.5, 3.5), randf_range(-1, 1)), randf_range(0.8, 1.3), randf_range(1.2, 2.0), Color(Fx.DUST, 0.7), 2.0, 2.0, 0.05)

## 火箭離架：尾焰往後噴，白煙往後捲開，地面被吹起塵土
static func rocket(fx: Fx, at: Vector3, dir: Vector3) -> void:
	var back := -dir
	_star(fx, at + back * 0.3, 1.0, 0.05)
	for i in 6:
		_flame(fx, at + back * randf_range(0.1, 0.8), back * randf_range(6, 14) + _jitter(1.0), randf_range(0.3, 0.55), randf_range(0.08, 0.16), 1.6, 5.0)
	for i in 10:
		_puff(fx, at + back * randf_range(0.2, 1.2), back * randf_range(4, 10) + _jitter(1.2) + Vector3(0, 0.6, 0), randf_range(0.45, 0.8), randf_range(1.0, 1.8), Color(0.84, 0.82, 0.78, 0.85), 2.4, 3.0, 0.02)
	var ground := Vector3(at.x, Gfx.height(at.x, at.z), at.z)
	if at.y - ground.y < 4.0:
		_cone(fx, ground, back, 6, 6.0, 0.7)
	fx.light(at, 2.4)
