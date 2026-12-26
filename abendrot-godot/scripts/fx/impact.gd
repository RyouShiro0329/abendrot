class_name Impact
extends RefCounted
## 命中特效：擊穿、跳彈、沒打穿、打中場景物件、高爆彈與曲射彈落地，照口徑分等級（等級見 fx/gunfire.gd 的 tier()）。只管長相，傷害規則在 battle/combat.gd。
## 等級之間的差別照真實的樣子來分，不是同一個特效放大縮小：
##   MG     機槍：一個小亮點加兩三顆火星，不冒煙
##   AUTO   機砲：彈頭裡有少量炸藥，每一發一個小爆閃、一小口灰煙
##   LIGHT  輕砲：一團火花加一小股黑煙，掉幾塊漆皮
##   MEDIUM 中口徑：白熱閃光、往外噴的赤熱破片、火焰與黑煙
##   HEAVY  大口徑：兩段閃光、沿著裝甲面濺開的一圈火花、往下滴的熔融金屬、又濃又久的黑煙
## 跳彈則是彈頭沿反射方向飛走：口徑越大，飛走的那條光越粗越遠，裝甲面上擦出的火花也越長。
## 沒打穿的彈頭碎在表面：鋼板上是貼著面濺開的一圈火花加彈頭碎片，混凝土是崩下來的碎塊與粉塵；兩種都沒有飛走的光、也不冒黑煙。

const HOT := Color(1, 0.55, 0.2)
const SOOT := Color(0.2, 0.19, 0.18)
const STEEL := Color(0.7, 0.68, 0.64)
const EARTH := Color(0.4, 0.33, 0.24)

## 沿著法線 n 半球形往外噴的方向；lift＝多偏向法線
static func _away(n: Vector3, lift: float) -> Vector3:
	return (Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() + n * lift).normalized()

static func _star(fx: Fx, p: Vector3, size: float, life: float, delay := 0.0) -> void:
	var d := fx.dot(p, Vector3.ZERO, size, Color(1, 0.75, 0.35), life, 1)
	d.fade = false
	d.delay = delay

## 赤熱的碎屑：拖著光尾飛出去、往下掉
static func _streak(fx: Fx, p: Vector3, v: Vector3, size: float, life: float, color := HOT) -> void:
	var d := fx.dot(p, v, size, color, life, 2)
	d.stretch = 5.0
	d.gravity = -14.0
	d.drag = 0.4

static func _fire(fx: Fx, p: Vector3, v: Vector3, size: float, life: float) -> void:
	var d := fx.dot(p, v, size, Color(1, 0.5, 0.12), life, 3)
	d.grow = 0.7
	d.drag = 3.0

## 飛走的彈頭（跳彈）
static func _glance(fx: Fx, p: Vector3, v: Vector3, size: float, life: float, long: float) -> void:
	var d := fx.dot(p, v, size, Color(1, 0.82, 0.45), life, 2)
	d.stretch = long
	d.gravity = -9.8

## 擊穿。n 命中面的法線、tone 那一面的漆色（崩下來的碎片用）
static func pierce(fx: Fx, at: Vector3, n: Vector3, t: int, tone: Color) -> void:
	match t:
		Gunfire.MG:
			_star(fx, at, 0.42, 0.07)
			fx.sparks(at, 3, n, 7.0)
		Gunfire.AUTO:
			_star(fx, at, 0.85, 0.08)
			fx.sparks(at, 7, n, 8.0)
			_fire(fx, at + n * 0.1, n * 1.5, 0.24, 0.14)
			fx.smoke(at + n * 0.15, 1, 0.3, Color(0.42, 0.4, 0.37), 0.7)
			fx.light(at, 1.0)
		Gunfire.LIGHT:
			_star(fx, at, 1.25, 0.09)
			fx.sparks(at, 16, n)
			for i in 5:
				_streak(fx, at, _away(n, 1.2) * randf_range(5, 11), 0.09, randf_range(0.35, 0.7))
			for i in 2:
				_fire(fx, at, n * 1.2 + Vector3(0, 0.4, 0), randf_range(0.25, 0.4), randf_range(0.15, 0.28))
			fx.smoke(at, 2, 0.55, SOOT, 1.4)
			fx.splinter(at, 4, tone, 4.0, 0.1)
			fx.light(at, 2.0)
		Gunfire.MEDIUM:
			_star(fx, at, 1.9, 0.1)
			fx.sparks(at, 26, n)
			for i in 10:
				_streak(fx, at, _away(n, 1.2) * randf_range(6, 14), 0.1, randf_range(0.4, 0.9))
			for i in 4:
				_fire(fx, at, n * 1.4 + Vector3(0, 0.4, 0), randf_range(0.35, 0.6), randf_range(0.18, 0.34))
			fx.smoke(at, 4, 0.75, SOOT, 1.8)
			fx.splinter(at, 6, tone, 4.5, 0.13)
			fx.light(at, 3.2)
		_:
			_star(fx, at, 2.7, 0.1)
			_star(fx, at + n * 0.5, 1.7, 0.09, 0.07)
			fx.sparks(at, 32, n, 11.0)
			_spray(fx, at, n, 18, 13.0)
			for i in 14:
				_streak(fx, at, _away(n, 1.3) * randf_range(8, 19), 0.12, randf_range(0.5, 1.1))
			for i in 8:                    # 熔融金屬：慢慢往下滴，紅得比較久
				_streak(fx, at, _away(n, 0.8) * randf_range(1.5, 4.5) + Vector3(0, 2.0, 0), 0.13, randf_range(0.8, 1.4), Color(1, 0.36, 0.1))
			for i in 7:
				_fire(fx, at + _away(n, 1.0) * 0.4, n * 2.0 + Vector3(0, 0.6, 0), randf_range(0.5, 0.95), randf_range(0.22, 0.45))
			fx.smoke(at, 7, 1.0, SOOT, 2.6)
			fx.splinter(at, 10, tone, 6.0, 0.17)
			fx.light(at, 5.0)
	if t >= Gunfire.MEDIUM and at.y - Gfx.height(at.x, at.z) < 3.0:      # 打在低處，震起車底一整排塵土
		var side := Vector3(-n.z, 0, n.x)
		for i in (5 if t == Gunfire.MEDIUM else 10):
			var p := at + Vector3(n.x, 0, n.z) * 0.5 + side * randf_range(-2.0, 2.0)
			fx.dust(Vector3(p.x, Gfx.height(p.x, p.z), p.z), 1, 0.6)

## 沿著裝甲面往四周濺開的一圈火花
static func _spray(fx: Fx, at: Vector3, n: Vector3, count: int, speed: float) -> void:
	var a := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var b := n.cross(a)
	for i in count:
		var w := TAU * (i + randf() * 0.6) / count
		_streak(fx, at + n * 0.05, (a * cos(w) + b * sin(w) + n * 0.25) * speed * randf_range(0.7, 1.1), 0.09, randf_range(0.16, 0.3), Color(1, 0.8, 0.4))

## 跳彈。r＝彈頭反射出去的方向
static func ricochet(fx: Fx, at: Vector3, r: Vector3, t: int) -> void:
	match t:
		Gunfire.MG:
			_star(fx, at, 0.3, 0.05)
			fx.sparks(at, 2, r, 9.0)
			if randf() < 0.35:
				_glance(fx, at, r * 22.0, 0.05, 0.2, 8.0)
		Gunfire.AUTO:
			_star(fx, at, 0.55, 0.06)
			fx.sparks(at, 5, r, 11.0)
			_glance(fx, at, r * 26.0 + Vector3(0, 2, 0), 0.08, 0.3, 9.0)
		_:
			var k: float = [0.0, 0.0, 0.75, 1.0, 1.4][t]
			_star(fx, at, 1.3 * k, 0.08)
			fx.sparks(at, int(20 * k), r, 13.0 * k)
			fx.light(at, 1.8 * k)
			_glance(fx, at, r * 26.0 * k + Vector3(0, 3, 0), 0.16 * k, 0.3 + 0.2 * k, 9.0)
			_glance(fx, at, r * 18.0 * k + Vector3(0, 2, 0), 0.11 * k, 0.35, 7.0)
			for i in int(5 * k):           # 彈頭刮過裝甲：順著反射方向擦出一道長火花
				_streak(fx, at, (r + _away(r, 1.0) * 0.25) * randf_range(8, 17) * k, 0.08 * k, randf_range(0.2, 0.45), Color(1, 0.8, 0.4))
			fx.smoke(at, int(2 * k) + 1, 0.42 * k, STEEL, 0.8)

## 沒打穿（未擊穿、無法擊穿）：彈頭在表面撞碎。n 命中面的法線、tone 那一面的漆色、wall 混凝土或沙包（battle/pierce.gd）
static func stopped(fx: Fx, at: Vector3, n: Vector3, t: int, tone: Color, wall: bool) -> void:
	var k: float = [0.28, 0.5, 0.75, 1.0, 1.4][t]
	_star(fx, at, 1.1 * k, 0.06)
	if t >= Gunfire.LIGHT:
		fx.light(at, 1.4 * k)
	if wall:
		var c := tone.lerp(Color(0.62, 0.6, 0.56), 0.6)
		fx.dust(at + n * 0.2, maxi(1, int(5 * k)), 0.8 * k, c)
		if t > Gunfire.MG or randf() < 0.4:
			fx.splinter(at + n * 0.1, maxi(1, int(9 * k)), c, 4.5 * sqrt(k), 0.1 + 0.08 * k)
		fx.sparks(at, maxi(1, int(5 * k)), n, 6.0)
		return
	_spray(fx, at, n, maxi(2, int(14 * k)), 11.0 * k)
	fx.sparks(at, maxi(1, int(8 * k)), n, 6.0)
	if t > Gunfire.MG:
		fx.splinter(at + n * 0.1, maxi(1, int(5 * k)), STEEL, 4.0, 0.06 + 0.05 * k)

## 打中場景物件（房屋、樹籬、工事…）。col＝那個物件的顏色；soft＝樹木、樹籬這種不會濺出火星的東西
static func scenery(fx: Fx, at: Vector3, t: int, col: Color, soft := false) -> void:
	var c := Color(col.r * 0.95, col.g * 0.95, col.b * 0.95)
	match t:
		Gunfire.MG:
			fx.dust(at, 1, 0.4, c)
		Gunfire.AUTO:
			if not soft:
				_star(fx, at, 0.6, 0.06)
			fx.dust(at, 3, 0.5, c)
			fx.splinter(at, 1, col, 3.0, 0.1)
		_:
			var k: float = [0.0, 0.0, 0.75, 1.0, 1.4][t]
			_star(fx, at, 1.3 * k, 0.08)
			fx.light(at, 1.8 * k)
			fx.dust(at, int(9 * k), 0.95 * k, c)
			if not soft:
				fx.sparks(at, int(6 * k), Vector3.UP, 7.0)
			fx.smoke(at, int(3 * k), 0.7 * k, c, 1.4 * k)
			fx.splinter(at, int((9 if soft else 6) * k), col, 4.5 * k, 0.2)

const FOAM := Color(0.92, 0.95, 0.95)

## 砲彈落海：中間一股往上衝、再落下來的水柱，底下一圈往外推的水花。size 1＝迫擊砲，2＝海岸砲
static func water(fx: Fx, at: Vector3, size: float) -> void:
	var p := Vector3(at.x, maxf(at.y, 0.1), at.z)
	for i in int(11 * size):
		var up := randf_range(3.5, 9.5) * sqrt(size)
		var d := fx.dot(p + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)) * size, Vector3(randf_range(-0.8, 0.8), up, randf_range(-0.8, 0.8)) * size ** 0.4,
			randf_range(0.6, 1.1) * size * (1.15 - up * 0.04), FOAM.darkened(randf() * 0.14), 0.5 + up * 0.12, 0)
		d.gravity = -9.8
		d.drag = 0.25
		d.grow = 0.7
	for i in int(7 * size):
		var w := randf() * TAU
		var d := fx.dot(p, Vector3(cos(w) * 3.4, 1.6, sin(w) * 3.4) * sqrt(size), 0.5 * size, FOAM.darkened(0.08), randf_range(0.45, 0.8), 0)
		d.gravity = -6.0
		d.drag = 1.8
		d.grow = 1.2

## 被車體輾過、撞開的東西：只有塵土和碎塊，沒有火光
static func crush(fx: Fx, at: Vector3, big: bool, col: Color) -> void:
	fx.dust(at, 6 if big else 1, 0.9 if big else 0.4, Color(col.r * 0.95, col.g * 0.95, col.b * 0.95))
	if big:
		fx.splinter(at, 5, col, 4.0, 0.2)

## 高爆彈打中目標時的爆炸：大小照口徑
static func shell(fx: Fx, at: Vector3, t: int) -> void:
	fx.boom(at, [0.3, 0.35, 0.5, 0.7, 0.95][t])

## 曲射彈、火箭落地：爆炸的大小照爆風半徑（公尺），看到多大的火球就代表多大的範圍會受傷。rocket＝火箭（火多煙白），否則是砲彈（掀土）
static func blast(fx: Fx, at: Vector3, radius: float, rocket: bool) -> void:
	var k := clampf(radius * 0.24, 0.85, 2.8)      # 迫擊砲（7 公尺）1.7、大口徑（11 公尺）2.6，和舊版一樣大；塵環大約就吹到爆風半徑
	fx.boom(at, k)
	var ground := Gfx.height(at.x, at.z)
	if at.y - ground > 2.5:                # 打在高處，沒有土可以掀
		return
	var p := Vector3(at.x, ground + 0.2, at.z)
	if rocket:
		for i in int(6 * k):
			_fire(fx, p, _away(Vector3.UP, 0.6) * randf_range(5, 11) * k, randf_range(0.5, 0.9) * k, randf_range(0.25, 0.45))
		return
	if radius < 6.0:                       # 小口徑迫擊砲：貼地噴開的破片，土掀得不多
		for i in 12:
			var w := randf() * TAU
			_streak(fx, p, Vector3(cos(w), randf_range(0.15, 0.5), sin(w)) * randf_range(9, 16), 0.08, randf_range(0.2, 0.4))
		fx.splinter(p, 5, EARTH, 4.5, 0.12)
		return
	fx.splinter(p, int(8 * k), EARTH, 5.0 * k, 0.16 + 0.05 * k)
	if radius < 10.0:                      # 中口徑到這裡為止
		return
	for i in 12:                           # 大口徑：高高掀起、再落下來的土柱
		var d := fx.dot(p, Vector3(randf_range(-2.0, 2.0), randf_range(13, 22), randf_range(-2.0, 2.0)), randf_range(0.9, 1.5), Color(EARTH, 0.9), randf_range(1.6, 2.4), 0)
		d.grow = 1.4
		d.drag = 0.5
		d.gravity = -14.0
	fx.smoke(p + Vector3(0, 1.5, 0), 6, 1.9, Color(0.34, 0.31, 0.27), 4.2, 0.7, 1.2, 0.8)      # 散得很慢的殘煙
