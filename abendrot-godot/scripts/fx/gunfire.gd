class_name Gunfire
extends RefCounted
## 開火特效：砲口、彈道、落地，照口徑分等級，每一級長得不一樣（主人 2026-12-23：現在的開火像只是一個東西飛過來；品質要高一點，不同口徑的特效都不一樣）。
## 戰場（battle/shots.gd、ai/gunnery.gd、player_control.gd…）和戰地百科的開火展示（ui/book/book_demo.gd）都叫這一份，所以兩邊看到的一定相同。
## 等級由武器的傷害判斷（tier()），不用替每件武器另外標，新增的武器自動套用：
##   MG     機槍（7.92 公釐級）：一閃一閃的小星芒、細細的黃白曳光、幾乎沒有煙
##   AUTO   機砲（2～3.7 公分）：星芒加短火舌、橘紅曳光、時不時一小團灰煙
##   LIGHT  輕砲（3.7～5 公分）：小號的砲口火球與硝煙，沒有制退器側噴
##   MEDIUM 中口徑（7.5 公分級）：六角星芒、長火舌、制退器往兩側噴的火與煙、砲口前一大團慢慢散開的硝煙、地面一圈揚塵
##   HEAVY  大口徑（8.8 公分以上）：兩段閃光、噴得更遠、又濃又久的煙把砲口整個罩住、地面掀起一道塵土、碎石彈起
## 火砲的骨架在 _gun()，份量照舊版（game.js 的 muzzle() 加上每種砲另外補的閃光、硝煙、揚塵），再依口徑放大或加料。
## 曲射另外三種：lob()——迫擊砲（往上的一口煙）、榴彈砲與海岸砲（舊版的 gunBlast()：更大的火球加一圈煙環）；rocket()——火箭（往後噴的尾焰與白煙）。

enum {MG, AUTO, LIGHT, MEDIUM, HEAVY}

const COAST := 1.5               # 15 公分海岸砲的火有多大（見 coast_blast.gd）
const RAIL := 2.2                # 28 公分列車砲
const GREY := Color(0.64, 0.6, 0.52)
const PALE := Color(0.78, 0.75, 0.68)
const FLAME := Color(1, 0.62, 0.2)
const LINGER := 1.35             # 火焰停留的時間是舊版的幾倍
const TRAIL_FAR := 190.0           # 曲射砲彈離鏡頭這麼遠以內才畫（主鏡頭看得到 170 公尺；開場的鏡頭看得更遠，就畫到那麼遠）
const SMOKE_LAG := 0.09          # 先看到火光，硝煙晚這麼多秒才漫開（砲口正對著鏡頭時，煙才不會一出來就把火光擋住）

## 這一發算哪一級。big＝主砲等級（會擊發後座、畫面震動的那種）
static func tier(dmg: float, big: bool) -> int:
	if not big:
		return MG if dmg < 5.0 else AUTO
	return LIGHT if dmg < 70.0 else (MEDIUM if dmg < 115.0 else HEAVY)

## 開火的聲音：口徑越大越低沉、越響
static func sound(at: Vector3, t: int, own := false, gap := 0.07) -> void:      # gap＝座機的機砲幾秒一發
	if t == MG:
		Sound.i.gatling(at, own, gap)
	elif t == AUTO:
		Sound.i.cannon(at, 0.42)
	else:
		Sound.i.cannon(at, [0.0, 0.0, 0.72, 1.0, 1.35][t])

static func _flame(fx: Fx, p: Vector3, v: Vector3, size: float, life: float, grow := 1.2, drag := 6.0, color := FLAME) -> void:
	var d := fx.dot(p, v, size, color, life * LINGER, 3)      # 照舊版的長度在手機（每秒 30 幀）上只有兩三幀，稍微拉長
	d.grow = grow
	d.drag = drag / LINGER

static func _star(fx: Fx, p: Vector3, size: float, life := 0.09, delay := 0.0) -> void:
	var d := fx.dot(p, Vector3.ZERO, size, Color(1, 0.62, 0.22), life, 1)
	d.fade = false
	d.grow = -0.25
	d.delay = delay

static func _puff(fx: Fx, p: Vector3, v: Vector3, size: float, life: float, color: Color, grow := 1.8, drag := 2.0, delay := 0.0) -> void:
	var d := fx.dot(p, v, size, color, life, 0)
	d.grow = grow
	d.drag = drag
	d.delay = delay

## 從砲口飛出去的火星（沒燒完的發射藥）
static func _embers(fx: Fx, at: Vector3, dir: Vector3, count: int, speed: float) -> void:
	for i in count:
		var d := fx.dot(at, dir * speed * randf_range(0.55, 1.0) + _jitter(2.0), 0.085, Color(1, 0.75, 0.35), randf_range(0.16, 0.38), 2)
		d.stretch = 4.0
		d.gravity = -9.0

static func _jitter(k: float) -> Vector3:
	return Vector3(randf_range(-k, k), randf_range(-k, k), randf_range(-k, k))

## 砲口。at 砲口位置、dir 射向
static func fire(fx: Fx, at: Vector3, dir: Vector3, t: int) -> void:
	match t:
		MG:
			_star(fx, at + dir * 0.2, randf_range(0.5, 0.72), 0.06)
			for i in 3:
				_flame(fx, at + dir * randf_range(0.1, 0.4), dir * randf_range(2, 8) + _jitter(0.8), randf_range(0.13, 0.24), randf_range(0.04, 0.09), 1.7, 7.0)
			if randf() < 0.3:
				_puff(fx, at + dir * 0.3, dir * 1.2 + Vector3(0, 0.5, 0), 0.18, randf_range(0.4, 0.7), Color(PALE, 0.6), 2.2)
			fx.light(at, 0.9)
		AUTO:
			_star(fx, at + dir * 0.3, randf_range(0.95, 1.25), 0.07)
			for i in 5:
				_flame(fx, at + dir * randf_range(0.2, 0.9), dir * randf_range(4, 13) + _jitter(0.9), randf_range(0.2, 0.36), randf_range(0.05, 0.11), 1.7, 7.0)
			if randf() < 0.4:                      # 連射時每發都冒煙會把火光蓋住
				_puff(fx, at + dir * 1.0, dir * 3.0 + Vector3(0.5, 0.9, 0.2), randf_range(0.22, 0.34), randf_range(0.5, 0.9), Color(GREY, 0.65), 2.2, 2.0, 0.05)
			fx.light(at, 1.8)
		LIGHT:
			_gun(fx, at, dir, 0.78, false)
			fx.light(at, 3.6)
		MEDIUM:
			_gun(fx, at, dir, 1.0, true)
			fx.light(at, 5.5)
		_:
			_gun(fx, at, dir, 1.35, true)
			_star(fx, at + dir * 1.9, 2.0, 0.07, 0.06)     # 第二段閃光：火藥氣體在砲口外又燒一次
			for i in 6:                            # 煙的中心顏色比較深，罩在砲口久久不散
				_puff(fx, at + dir * randf_range(0.6, 2.4), dir * randf_range(1.5, 4) + Vector3(0.3, 0.7, 0.2) + _jitter(0.4), randf_range(0.9, 1.3), randf_range(1.8, 2.8), Color(0.42, 0.39, 0.34, 0.85), 1.7, 1.6, SMOKE_LAG + 0.04)
			var ground := Vector3(at.x, Gfx.height(at.x, at.z), at.z)
			if at.y - ground.y < 4.5:
				_cone(fx, ground, dir, 10, 10.0, 1.1)
				fx.splinter(ground + dir * 1.5, 5, Color(0.5, 0.42, 0.3), 3.5, 0.1)
			fx.light(at, 7.5)

## 火砲的砲口。k＝口徑大小（1＝7.5 公分級）；brake＝有砲口制退器，火和煙會往兩側噴
static func _gun(fx: Fx, at: Vector3, dir: Vector3, k: float, brake: bool) -> void:
	_star(fx, at + dir * 0.4 * k, 3.0 * k)                 # 六角星芒，加前方一團比較短的
	_star(fx, at + dir * 1.2 * k, 1.7 * k, 0.06)
	for i in int(8 * k):                                   # 往前噴的火舌
		_flame(fx, at + dir * randf_range(0.35, 1.2) * k, dir * randf_range(4, 16) * k + _jitter(1.0), randf_range(0.45, 0.9) * k, randf_range(0.05, 0.13), 1.7, 7.0)
	for i in int(5 * k):                                   # 火球的主體，停在砲口前
		_flame(fx, at + dir * randf_range(0.6, 2.2) * k, dir * randf_range(1, 3), randf_range(0.6, 1.0) * k, randf_range(0.08, 0.16), 0.8, 4.0, Color(1, 0.55, 0.15))
	_embers(fx, at, dir, int(8 * k), 28.0 * k)
	for i in int(6 * k):                                   # 硝煙：先被砲口風帶著往前，再膨脹、慢慢飄散
		_puff(fx, at + dir * randf_range(0.8, 3.0) * k, dir * randf_range(1.5, 4) + Vector3(0.3, randf_range(0.0, 0.6), 0.1) + _jitter(0.4), randf_range(0.7, 1.1) * k, randf_range(1.5, 2.5) * k, Color(0.72, 0.69, 0.63, 0.82), 2.2, 1.2, randf_range(SMOKE_LAG, SMOKE_LAG + 0.05))
	for i in int(6 * k):                                   # 留在砲口的一團
		_puff(fx, at + _jitter(0.2), Vector3(randf_range(0.1, 0.9), randf_range(0.8, 1.8), randf_range(-0.1, 0.7)), randf_range(0.5, 0.85) * k, randf_range(0.9, 1.5) * k, Color(GREY, 0.85), 1.6, 0.5, SMOKE_LAG * 0.8)
	if brake:
		var side := dir.cross(Vector3.UP)
		side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
		for s: float in [-1.0, 1.0]:
			for i in 3:
				_flame(fx, at + dir * 0.1, side * s * randf_range(5, 9) * k + dir * randf_range(-1.5, 1.0) + _jitter(0.5), randf_range(0.3, 0.5) * k, randf_range(0.06, 0.1), 1.5, 7.0)
				_puff(fx, at, side * s * randf_range(3, 6) * k + dir * 1.5 + Vector3(0, randf_range(0.2, 1.0), 0), randf_range(0.5, 0.8) * k, randf_range(0.7, 1.2) * k, Color(0.7, 0.66, 0.58, 0.85), 2.4, 3.0, SMOKE_LAG * 0.5)
	var ground := Vector3(at.x, Gfx.height(at.x, at.z), at.z)
	if at.y - ground.y < 4.5:                              # 離地近，砲口風才吹得到地面
		_ring(fx, ground + dir * 1.5, int(14 * k), 8.0 * k, 0.6 * k, 0.65)
		fx.dust(ground, int(9 * k), 1.0 * k)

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
			if t >= MEDIUM:        # 彈底拖一道煙：沿著這一幀飛過的路補滿，連成一條線，看得出是從哪裡打過來的
				_smoke_line(fx, p, dir, step, 0.9, 0.27 * k, Color(PALE, 0.72), 1.1 * k, 2.0)
			if t == HEAVY and randf() < 0.35:         # 大口徑：偶爾掉一點火星
				var s := fx.dot(p, _jitter(1.5), 0.08, Color(1, 0.6, 0.2), 0.3, 2)
				s.stretch = 4.0
				s.gravity = -9.0

## 曲射砲彈飛行中，每幀叫一次。wide＝看起來多粗（公尺）：真正的砲彈每秒一百多公尺，照實際大小畫在畫面上不到一個像素、只閃一兩格，
## 看起來就像憑空爆炸（主人 2026-12-28）。所以越大的砲彈畫得越粗，彈體後面拖一條燒紅的尾巴和一道留在空中幾秒的煙，看得出從哪裡飛過來。
static func shell_trail(fx: Fx, p: Vector3, v: Vector3, step: float, wide := 0.26) -> void:
	var cam := fx.get_viewport().get_camera_3d()
	var away := cam.global_position.distance_to(p) if cam else 0.0
	if away > (maxf(TRAIL_FAR, cam.far) if cam else TRAIL_FAR):
		return                          # 遠到鏡頭畫不出來，不浪費粒子
	var w := maxf(wide, away * 0.005)   # 再遠也至少有兩個像素寬
	var dir := v.normalized()
	var falling := v.y < 0.0
	fx.dot(p, v, w, Color(1, 0.62, 0.34) if falling else Color(1, 0.85, 0.5), 0.05, 2).stretch = 6.0
	fx.dot(p, Vector3.ZERO, w * 1.15, Color(1, 0.6, 0.2), 0.06, 3)
	var tail := fx.dot(p - dir * step * 0.5, dir * 0.01, w * 0.9, Color(1, 0.55, 0.2), 0.08 + wide * 0.45, 2)      # 尾巴一段一段接起來，慢慢變細
	tail.stretch = step / tail.size * 1.15
	tail.grow = -0.8
	_smoke_line(fx, p, dir, step, 0.36, wide * 1.5 if wide > 0.3 else 0.27, Color(0.72, 0.7, 0.66, 0.8), 1.8 + (wide - 0.26) * 5.0, 2.0 if wide > 0.3 else 3.0)

## 炸彈往下掉，每幀叫一次：一枚暗色的彈體，沒有尾焰也不發光
static func bomb_fall(fx: Fx, p: Vector3, v: Vector3, size: float, dt: float) -> void:
	var d := fx.dot(p, v.normalized(), size, Color(0.12, 0.12, 0.13), dt * 1.01, 2)
	d.stretch = 2.6
	d.fade = false

## 這種曲射武器開火長什麼樣（lob() 的 kind）：迫擊砲 mort、榴彈砲 how、海岸砲 coast、28 公分列車砲 rail。s＝單位規格表
static func lob_style(s: Dictionary) -> String:
	return "rail" if s.get("blast", false) else "coast" if s.get("mode", "") == "coast" else ("mort" if s.get("mode", "") == "mort" else "how")

## 火箭、飛彈飛行中，每幀叫一次：彈尾一直燒，白煙比砲彈粗
static func rocket_trail(fx: Fx, p: Vector3, dir: Vector3, step: float, dt: float) -> void:
	var head := fx.dot(p, -dir, 0.2, Color(1, 0.8, 0.4), dt * 1.01, 2)
	head.stretch = 4.0
	head.fade = false
	fx.dot(p - dir * 0.4, Vector3.ZERO, randf_range(0.34, 0.5), Color(1, 0.6, 0.2), 0.08, 3)
	_smoke_line(fx, p, dir, step, 0.6, 0.36, Color(0.78, 0.76, 0.71, 0.8), 1.8, 2.5)

## 沿著這一幀飛過的路（從 p 往回 step 公尺）每隔 gap 公尺補一口煙，連成一條線；和每秒幾幀無關，掉幀時也不會斷
static func _smoke_line(fx: Fx, p: Vector3, dir: Vector3, step: float, gap: float, size: float, color: Color, life: float, grow: float) -> void:
	var n := ceili(step / gap) if step >= gap else (1 if randf() < step / gap else 0)
	n = mini(n, 6)
	for i in n:
		_puff(fx, p - dir * step * (i + randf()) / n, _jitter(0.13) + Vector3(0.22, 0.12, 0.1), size * randf_range(0.8, 1.2), life * randf_range(0.75, 1.2), color, grow, 0.5)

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
			if Sound.i:
				Sound.i.hit(p, t)              # 大口徑砲彈鑽進土裡的悶響
			for j in int(8 * k):               # 土柱：順著彈道的方向往前上方噴
				_puff(fx, p, Vector3(randf_range(-1, 1) + dir.x * 2.0, randf_range(5, 10) * k, randf_range(-1, 1) + dir.z * 2.0), randf_range(0.35, 0.6) * k, randf_range(0.7, 1.2), Color(0.42, 0.35, 0.26, 0.85), 2.0, 2.4)
			if t == HEAVY:
				_ring(fx, p, 14, 8.0, 0.55, 0.45)

## 曲射砲開火。kind：mort 迫擊砲、how 榴彈砲、coast 海岸砲、rail 列車砲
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
	if kind == "coast" or kind == "rail":      # 海岸砲、列車砲：整套另外做（fx/coast_blast.gd）
		var big := RAIL if kind == "rail" else COAST
		CoastBlast.fire(fx, at, dir, ground, big)
		fx.jolt(at, 0.6 * big)
		fx.light(at, 12.0)
		return
	var k := 1.05
	fx.jolt(at, 0.6 * k)             # 重砲開火連地都在震，70 公尺外才感覺不到
	var side := dir.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
	var up := side.cross(dir).normalized()
	_star(fx, at, 4.4 * k, 0.1)
	_star(fx, at + dir * 1.8 * k, 2.5 * k, 0.08, 0.03)
	for i in int(16 * k):          # 往上衝的火柱
		_flame(fx, at + dir * randf_range(0, 2.6) * k, dir * randf_range(6, 24) * k + _jitter(1.5), randf_range(0.6, 1.3) * k, randf_range(0.1, 0.3), 1.4, 6.0)
	for i in int(7 * k):
		_flame(fx, at + dir * randf_range(0.8, 3.0) * k, dir * randf_range(1, 4) + Vector3(0, 0.5, 0), randf_range(1.3, 2.1) * k, randf_range(0.14, 0.28), 0.6, 4.0, Color(1, 0.5, 0.12))
	for s: float in [-1.0, 1.0]:   # 制退器往兩側噴
		for i in 5:
			_flame(fx, at, side * s * randf_range(6, 12) * k + dir * 3.0 + _jitter(0.7), randf_range(0.4, 0.75) * k, randf_range(0.09, 0.18), 1.6, 7.0)
	for i in 18:                   # 砲口外的一圈煙環，邊往上飄邊擴大
		var a := i / 18.0 * TAU
		_puff(fx, at + dir * 2.0 * k, (side * cos(a) + up * sin(a)) * randf_range(2.6, 3.6) * k + dir * randf_range(4, 6), 0.85 * k, randf_range(1.6, 2.4), Color(0.76, 0.72, 0.66, 0.85), 2.2, 1.3, SMOKE_LAG)
	for i in int(13 * k):          # 濃煙柱
		_puff(fx, at + dir * randf_range(0.5, 6.0) * k, dir * randf_range(2, 8) + _jitter(0.6) + Vector3(0.4, 0.4, 0.2), randf_range(1.1, 1.8) * k, randf_range(2.6, 4.2), Color(0.64, 0.6, 0.54, 0.9), 2.0, 0.8, SMOKE_LAG)
	_embers(fx, at, dir, int(14 * k), 30.0)
	if at.y - ground.y < 8.0:      # 砲口風把整片塵土掀起來
		_ring(fx, ground, int(22 * k), 13.0 * k, 0.85 * k, 0.9)
		_cone(fx, ground, dir, int(8 * k), 6.0, 1.2 * k)
	fx.light(at, 8.0 * k)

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
