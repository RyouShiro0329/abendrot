class_name LandingFire
extends RefCounted
## 搶灘過場裡打過來的東西：瓦勒岬海岸砲的砲彈、四周的落彈、跳板放下後灘頭機槍的掃射。
## 岸砲的砲彈從那一門砲的砲口飛出來，彈道和戰場上同一門砲一樣（units/gun_lay.gd 的仰角與飛行時間、battle/rockets.gd 的 lob），從開火到落地全程看得到
## （主人 2026-12-30：「遠處看到岸防砲開火　然後直接用遊戲中炮彈軌跡打過來　打到旁邊或者是被擊毀的都能看到整個彈道」）。
## 一趟四發，一門砲一發：第一發落在座機和隔壁的船中間、第二發打中隔壁的船、第三發落在座機船邊（這三發是演出，不傷座機）、第四發才照機會算。
## 機會和舊版一樣：射擊指揮所還在就打得準；落在船 5 公尺內座機車體受傷 48，不會低於三成。

const FIRST := 0.35              # 鏡頭帶到岸砲之後幾秒，第一門開火
const RIPPLE := 0.65             # 第二門晚幾秒
const TAIL := 1.6                # 隔壁的船中彈之後，鏡頭再停幾秒
const NEAR_MISS := 2.5           # 艙內那個鏡頭第幾秒，第三發落在船邊
const LAST := 2.4                # 岸上那個鏡頭第幾秒，第四發落下
const RISK := {true: 0.23, false: 0.085}     # 第四發打中座機那艘船的機會：射擊指揮所還在、被打掉了（tests/landing-scene.gd 拿舊版抽樣比）
const HIT := 5.0                 # 落在船多近算中彈
const WIDE := 0.6                # 砲彈畫多粗（同 battle/rockets.gd：爆風越大越粗）
const TALL := 5.0                # 砲口往上幾公尺還看得到就算看得到：砲廓頂和火光的高度
const MORTAR := 0.8              # 四周落彈從畫面上方掉下來要幾秒

## 空中的一發
class Round:
	var gun: Unit                # 哪一門打的（沒有＝灘頭的迫擊砲，只看得到掉下來的那一段）
	var wait := 0.0              # 幾秒後開火
	var time := 0.0              # 飛幾秒
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var rise := 0.0              # 不往下掉的話，飛到落點時會高多少
	var t := 0.0
	var wide := WIDE
	var whistled := false
	var land := Callable()       # 落地時呼叫

	func at(k: float) -> Vector3:
		var p := from.lerp(to, k)
		p.y = from.y + rise * k - (rise - (to.y - from.y)) * k * k
		return p

var landing: Landing
var guns: Array[Unit] = []       # 瓦勒岬的海岸砲，近的排前面
var victim: CraftRun             # 第二發打中的那艘
var rounds: Array[Round] = []
var first := -1.0                # 第一門開火後幾秒（負的＝還沒）
var lost := -1.0                 # 隔壁的船中彈後幾秒
var missed := false              # 第三發落在船邊了
var hits := 0                    # 第四發打中座機那艘船
var fired := 0                   # 岸砲打了幾發
var _splash := 0.8
var _mg := 0.3

## 點名：哪幾門海岸砲會朝這裡打
func muster() -> void:
	for u: Unit in landing.battle.combat.units:
		var b: EnemyAI.Brain = landing.battle.ai.brain(u)
		if u.alive and str(u.data.get("eid", "")) == "m272" and b and b.muzzle and Spec.armed(u, b.reserve):
			guns.append(u)
	guns.sort_custom(func(a: Unit, b: Unit) -> bool: return absf(a.pos.x - landing._x) < absf(b.pos.x - landing._x))

## 岸砲在航道的哪一側（1＝+x）
func side() -> float:
	return -1.0 if guns.is_empty() or guns[0].pos.x < landing._x else 1.0

## 換到看岸砲的鏡頭時叫一次：四發各從哪一門、幾秒後開火、落在哪裡全部排好，回傳這個鏡頭要演幾秒。
## 砲彈飛多久由距離決定，所以是先算好船那時候會開到哪裡，再決定落點；船從多遠開始也在這裡定，演到岸上那個鏡頭結束剛好快靠岸
func plan() -> float:
	var rest := 0.0                    # 這個鏡頭之後，到船頭撞上沙灘之前還有幾秒
	for s: Array in Landing.SCENES.slice(Landing.FIRED_ON + 1):
		rest += s[1]
	victim = _neighbour()
	var length := 4.0                  # 沒有砲了：只剩四周的落彈
	for i in 3:                        # 飛多久和船在哪裡互相影響，算幾次就收斂
		landing._gap = CraftRun.before(Landing.TOUCHING, length + rest)
		landing._float()
		rounds.clear()
		if guns.is_empty():
			break
		var near := side()
		var a := _shoot(0, FIRST, func(t: float) -> Vector3: return _boat(t) + Vector3(13.0 * near, 0.1, 9.0), _short)
		if victim:
			var b := _shoot(1, FIRST + RIPPLE, func(t: float) -> Vector3: return _theirs(t) + Vector3(0, 1.6, -1.5), _struck)
			length = b.wait + b.time + TAIL
		else:
			length = a.wait + a.time + TAIL
		_arrive(2, length + NEAR_MISS, func(t: float) -> Vector3: return _boat(t) + Vector3(5.8 * near, 0.1, 4.5), near_miss)
		var o := LandingFire.last(landing.battle.ai.observer_alive("fcp"))
		_arrive(3, length + rest - float(Landing.SCENES[-2][1]) + LAST, func(t: float) -> Vector3: return _boat(t) + Vector3(o.x, 0.1, o.y), _land.bind(o))
	return length

## 第 i 門在 wait 秒後開火。aim＝第幾秒的時候要打的地方在哪裡
func _shoot(i: int, wait: float, aim: Callable, land: Callable) -> Round:
	var r := Round.new()
	r.gun = guns[i % guns.size()]
	r.from = landing.battle.ai.brain(r.gun).muzzle.global_position
	r.wait = wait
	r.land = land
	for k in 3:
		r.to = aim.call(wait + r.time)
		_lay(r)
	rounds.append(r)
	return r

## 照落點多遠算彈道：飛幾秒、拱多高（和 battle/rockets.gd 的 lob 同一條）
func _lay(r: Round) -> void:
	var d := Vector2(r.to.x - r.from.x, r.to.z - r.from.z).length()
	r.time = GunLay.hang("coast", d)
	r.rise = d * tan(float(GunLay.LAY.m272[1]))

## 第 i 門要在第 when 秒落地：倒回去算幾秒開火
func _arrive(i: int, when: float, aim: Callable, land: Callable) -> void:
	var r := _shoot(i, when, aim, land)
	r.to = aim.call(when)
	_lay(r)
	r.wait = when - r.time

## 座機那艘船，t 秒後的船中心
func _boat(t: float) -> Vector3:
	return Vector3(landing._x, 0, landing.berth_z() - CraftRun.after(landing._gap, t))

## 隔壁那艘，t 秒後的船中心
func _theirs(t: float) -> Vector3:
	return Vector3(victim.x, 0, CraftRun.berth(victim.x) - CraftRun.after(landing._gap + float(victim.get_meta("lag")), t))

## 會中彈的那艘：岸砲那一側、離座機最近的。那一側沒有船就挑另一側
func _neighbour() -> CraftRun:
	var best: CraftRun = null
	for r in landing.fleet.runs:
		if r.state == "in" and (best == null or _rank(r) < _rank(best)):
			best = r
	return best

func _rank(r: CraftRun) -> float:
	return absf(r.x - landing._x) + (0.0 if signf(r.x - landing._x) == side() else 1000.0)

func approach(dt: float) -> void:
	_splash -= dt
	if _splash > 0.0:                  # 四周的落彈，不會打中船
		return
	_splash = randf_range(0.7, 1.5)
	var c := _boat(MORTAR)
	var q := Vector3(c.x + randf_range(9.0, 40.0) * (1.0 if randf() < 0.5 else -1.0), 0.1, c.z + randf_range(-14, 34))
	for r in landing.fleet.runs:           # 不要剛好落在旁邊那艘船上
		if absf(q.x - r.x) < 5.0:
			q.x += 10.0
	if q.z > MapGeo.shore(q.x) - 2.0:
		return
	var r := Round.new()
	r.time = MORTAR
	r.wide = 0.3
	r.from = q + Vector3(randf_range(-5, 5), 46.0, 13.0)      # 迫擊砲彈從岸上那邊陡陡地掉下來，只看得到最後這一段
	r.to = q
	r.land = func(at: Vector3) -> void:
		Impact.water(landing.battle.fx, at, randf_range(0.8, 1.3))
		Sound.i.boom(at, 0.35)
	rounds.append(r)

## 每幀：該開火的開火，在飛的往前飛
func step(dt: float) -> void:
	if first >= 0.0:
		first += dt
	if lost >= 0.0:
		lost += dt
	for r: Round in rounds.duplicate():
		if r.wait > 0.0:
			r.wait -= dt
			_point(r)
			if r.wait > 0.0:
				continue
			r.t = -r.wait
			_bang(r)
		r.t += dt
		if r.gun and not r.whistled and r.time - r.t < Sound.FALLING:
			r.whistled = true
			Sound.i.whistle()
		if r.t >= r.time:
			rounds.erase(r)
			r.land.call(r.to)
			continue
		var p := r.at(r.t / r.time)
		var v := (p - r.at(maxf(0.0, r.t - dt) / r.time)) / dt
		Gunfire.shell_trail(landing.battle.fx, p, v, v.length() * dt, r.wide)

## 開火前把砲轉過去（射口轉得到的範圍內）
func _point(r: Round) -> void:
	if r.gun == null:
		return
	var b: EnemyAI.Brain = landing.battle.ai.brain(r.gun)
	var face := r.gun.yaw if is_nan(b.facing) else b.facing
	var arc := float(Spec.of(r.gun).get("arc", 1.0))
	r.gun.aim_yaw = face + clampf(angle_difference(face, atan2(r.to.x - r.from.x, r.to.z - r.from.z)), -arc, arc)
	r.gun.wake()

## 岸砲開火：火光和砲聲同一刻（主人 2026-12-29：「艦炮開火的音效要配合畫面」，岸砲也一樣）
func _bang(r: Round) -> void:
	if r.gun == null:
		return
	fired += 1
	r.from = landing.battle.ai.brain(r.gun).muzzle.global_position      # 砲已經轉過來了，砲口比排定的時候偏了一點：從現在的砲口重算
	_lay(r)
	var dir := (r.at(0.01) - r.from).normalized()
	var fx: Fx = landing.battle.fx
	Gunfire.lob(fx, r.from, dir, "coast")
	_beacon(fx, r.from, dir)
	r.gun.recoil = 1.0
	Sound.i.play("rf", 0.85, 0.6)
	Sound.i.play("xboom", 0.5, 0.7)
	if first < 0.0:
		first = 0.0
		landing.battle.combat.announced.emit("瓦勒岬海岸砲正在打登陸艇")

## 幾百公尺外，照實際大小畫的火光只剩幾個像素，還會被砲廓自己擋住、被霧蓋掉：補一團大的，沿著視線挪到霧前面，畫面上還是在砲口那裡，一眼就看得到是哪裡開火。
## 整座砲都被地形擋住的不畫（不然火光會貼在懸崖上）
func _beacon(fx: Fx, at: Vector3, dir: Vector3) -> void:
	var eye: Vector3 = landing.battle.view.camera.global_position
	for i in range(1, 40):
		var q := eye.lerp(at + Vector3(0, TALL, 0), i / 40.0)
		if q.y < Gfx.height(q.x, q.z):
			return
	var away := minf(at.distance_to(eye) - 9.0, 240.0)
	var big := away * 0.02
	var p := eye + (at - eye).normalized() * away + Vector3(0, big * 0.3, 0)
	fx.dot(p, Vector3.ZERO, big * 3.2, Color(1, 0.86, 0.5), 0.14, 1).fade = false
	for i in 7:
		fx.dot(p + dir * randf_range(0.0, 1.6) * big, dir * randf_range(4.0, 14.0) + Vector3(0, randf_range(0.5, 3.0), 0), big * randf_range(0.7, 1.3), Color(1, randf_range(0.5, 0.72), 0.2), randf_range(0.2, 0.42), 3)
	for i in 8:
		var d := fx.dot(p + dir * randf_range(0.2, 2.2) * big, dir * randf_range(1.0, 5.0) + Vector3(0.6, randf_range(0.6, 2.0), 0), big * randf_range(0.5, 0.9), Color(0.7, 0.66, 0.6, 0.9), randf_range(1.6, 2.6), 0)
		d.grow = 1.2
		d.drag = 1.2
		d.delay = 0.12

## 第一發：落在座機和隔壁的船中間
func _short(at: Vector3) -> void:
	Sound.i.boom(at, 1.5)
	NavalBlast.geyser(landing.battle.fx, at, 1.2)
	landing.battle.rig.shake = maxf(landing.battle.rig.shake, 0.4)

## 第二發：直接打中隔壁那艘
func _struck(at: Vector3) -> void:
	lost = 0.0
	Sound.i.boom(at, 2.2)
	Sound.i.hit(at, Gunfire.HEAVY)
	victim.strike()
	landing.battle.rig.shake = maxf(landing.battle.rig.shake, 0.6)

## 第三發：差一點點，落在座機船邊。水柱衝得比船還高，水灑進艙裡，船被推歪，耳朵一時聽不見。演出用，不傷座機
func near_miss(at: Vector3) -> void:
	missed = true
	var fx: Fx = landing.battle.fx
	var c := landing.craft
	Sound.i.boom(at, 1.6)
	Sound.i.play("spray", 0.9, 0.8, c.position, 0.25)
	Sound.i.daze(2.2)
	fx.flash(at + Vector3(0, 1.0, 0), 3.0, 6.0)
	NavalBlast.geyser(fx, at, 1.25, c.global_basis.x * -side())
	for n in 90:                       # 晚一點灑下來的水珠：掉進船艙，也掉在鏡頭前面
		var d := fx.dot(c.to_global(Vector3(randf_range(-3.0, 3.4), randf_range(6.5, 10.0), randf_range(-5.5, 8.0))), Vector3(randf_range(0.5, 2.5) * -side(), randf_range(-3.0, 0.0), randf_range(-1.0, 1.0)), randf_range(0.07, 0.2), Impact.FOAM.darkened(randf() * 0.2), 1.0, 0)
		d.gravity = -14.0
		d.fade = false
		d.delay = randf_range(0.35, 1.3)
	landing.battle.rig.shake = 1.0
	landing.shove = 1.0

## 第四發落在離船中心多遠：照機會抽，沒打中的至少離船身兩三公尺
static func last(directed: bool) -> Vector2:
	var side := 1.0 if randf() < 0.5 else -1.0
	if randf() < RISK[directed]:
		return Vector2(4.2 * side, randf_range(-2.0, 2.0))      # 貼著船舷炸開，水柱從船邊衝上來
	return Vector2(randf_range(8.0, 20.0) * side, randf_range(-10.0, 12.0))

func _land(at: Vector3, o: Vector2) -> void:
	var battle := landing.battle
	var c := landing.craft.position
	Sound.i.boom(at, 1.0)
	battle.rig.shake = maxf(battle.rig.shake, 0.25)
	Impact.water(battle.fx, at, 2.0)
	if o.length() >= HIT:
		return
	hits += 1
	battle.fx.sparks(Vector3(c.x + signf(o.x) * 3.3, 1.6, at.z), 14, Vector3(signf(o.x), 0.5, 0), 10.0)      # 破片打在船身
	var hull: Part = landing.player.hull()
	hull.hp = maxf(hull.max_hp * 0.3, hull.hp - 48.0)
	battle.rig.shake = 0.7
	battle.fx.flash(at + Vector3(0, 1.5, 0), 3.0, 6.0)
	Sound.i.hit(c)
	battle.combat.noted.emit(landing.player.pos + Vector3(0, 4, 0), "登陸艇中彈", "r")

## 跳板放下後，灘頭看得到船頭的機槍朝艙口掃（ai/beach_fire.gd）；打在鋼殼上的會濺火花
func rake(dt: float) -> void:
	_mg -= dt
	if _mg > 0.0:
		return
	_mg = randf_range(0.5, 1.1)
	landing.battle.beach.rake(landing.craft.to_global(Vector3(0, 1.6, LandingCraft.BOW + 1.0)))
