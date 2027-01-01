class_name LandingFlak
extends RefCounted
## 搶灘過場的空戰裡，岸上的防空砲對噴火開火（主人 2026-12-31：「可以讓範圍內的敵人對空武器可以去攻擊戰鬥機」）。
## 開火的是登陸點附近真的有的那幾座，轉砲塔、砲口火光、曳光、砲彈的速度、聲音都是戰場上打支援機的同一份程式（battle/flak.gd），
## 打中飛機的爆閃和戰場上機砲打穿裝甲一樣（fx/impact.gd）。以前另外畫了一套，主人一眼就看出來（2026-12-31：「那個攻擊特效是遊戲內真實的嗎」）。
## 只有兩個地方不同，都是因為鏡頭在幾百公尺外：遠的等比例放大，不然畫不到一個像素；四聯裝的打得密一倍，曳光才連得成一條線，看得出從哪裡打上來。
## 噴火一進射程就打；打成一團之後，離目標太近的地方有自己的飛機就不打，免得打到自己人。
## 五架都會被打，打得中就真的會壞（主人 2027-01-01：「我覺得可以不用硬要只被擊墜一台友軍飛機　到範圍就該被攻擊」）：每一陣先落在機尾後面，越修越近，
## 砲彈照彈著散布飛過去，穿過哪個部位就傷哪個部位（_engage），部位打壞了才往下掉（battle/plane_wounds.gd）。88 砲是定時引信，在旁邊炸成黑煙，破片傷人。所以每次掉幾架、掉在哪裡都不一樣。
## 第五架脫離纏鬥、低空飛過岬角前面，海岸砲旁邊的防空砲（marksmen）追著它打，越打越準（_catch）：什麼時候開始打準是排好的（LandingFlight.HIT），鏡頭正看著那裡；哪裡先壞、怎麼掉一樣照挨打的部位算。

const REACH := 460.0             # 離空戰中心多遠的防空砲會加入。真的 2 公分砲打飛機有效射程兩公里，3.7 公分砲更遠
const MOST := 3                  # 沙灘這邊、岬角上，各最多幾座一起打。再多就是滿天短線，看不出誰打的
const RANGE := 430.0             # 噴火離砲口這麼近就打
const EARLIEST := -6.0           # 戰艦近景裡的噴火只是遠處的小點，還沒有照實際的位置畫
const STEADY := 0.12             # 砲塔離瞄準點幾弧度以內才打
const SPREAD := 0.038            # 彈著散開多少弧度（標準差）：兩百多公尺外約九公尺
const SHORT := 15.0              # 每一陣的第一發落在機尾後面幾公尺，之後一路修到零
const SPLINTER := 9.0            # 88 砲在這麼近的地方炸開，破片打得到
const QUAD := ["fv38", "q151"]   # 四聯裝：四管一起打。真的 2 公分四聯裝每分鐘約 800 發
const BURST := [1.1, 0.8]        # 打幾秒、停幾秒
const PAST := 0.6                # 沒打中的再飛幾秒才看不見
const OURS := 30.0               # 自己的飛機離目標這麼近就不打
const GUARD := 130.0             # 離海岸砲多近的防空砲算「岬角上的」
const EARLY := 2.4               # 它中彈之前幾秒，砲彈開始從後面掠過
const CLOSING := 1.0            # 起火之前這麼多秒開始打中
const HEAVY := 3.5               # 噴火的部位比支援機小得多，同一發砲彈傷得重
const STRAY := 1.5               # 它已經掉離原本的航線這麼遠，照原本航線打的砲彈就落空
const LAY := 5.0                 # 起火之前幾秒，岬角上的砲塔開始轉過去

var raid: LandingRaid
var flak := Flak.new()           # 戰場上那一份防空砲程式
var guns: Array[Unit] = []
var marksmen: Array[Unit] = []   # 岬角上的防空砲
var fired := 0                   # 打了幾發（測試用）
var _chased := 0                 # 追著第五架打了幾發
var held := 0                    # 因為自己的飛機在旁邊，停手幾次
var _wait: Array[float] = []
var _aim: Array[LandingRaid.Flyer] = []      # 每一座這一陣打哪一架
var _next: Array[float] = []     # 岬角上每一座的下一發
var _dice := RandomNumberGenerator.new()      # 打中哪裡用固定的骰子：每次進場掉的地方差不多，不會砸在登陸艇上
var _boom := 0.0                 # 岬角的砲聲隔多久再響

func _init(owner: LandingRaid) -> void:
	raid = owner
	_dice.seed = 7
	flak.combat = raid.landing.battle.combat
	flak.fx = raid.landing.battle.fx
	flak.eye = LandingRaid.NEAR
	var middle := Vector3(raid.landing._x, 0, MapGeo.shore(raid.landing._x))
	for u: Unit in raid.landing.battle.combat.units:
		if flak.ready(u) and Vector2(u.pos.x - middle.x, u.pos.z - middle.z).length() < REACH:
			guns.append(u)
	guns.sort_custom(func(a: Unit, b: Unit) -> bool: return a.pos.distance_squared_to(middle) < b.pos.distance_squared_to(middle))
	guns.resize(mini(guns.size(), MOST))
	for i in guns.size():
		_wait.append(0.0)
		_aim.append(null)
	for u: Unit in raid.landing.battle.combat.units:
		if flak.ready(u) and raid.landing.fire.guns.any(func(g: Unit) -> bool: return g.pos.distance_to(u.pos) < GUARD):
			marksmen.append(u)

## 岬角上離第五架噴火中彈的地方最近的幾座（航線排好才知道在哪裡，landing_raid.gd 叫）
func choose(spot: Vector3) -> void:
	marksmen.sort_custom(func(a: Unit, b: Unit) -> bool: return a.pos.distance_squared_to(spot) < b.pos.distance_squared_to(spot))
	marksmen.resize(mini(marksmen.size(), MOST))
	_next.resize(marksmen.size())
	_next.fill(0.0)

func step(dt: float) -> void:
	flak.step(dt)
	if raid.clock < EARLIEST or not raid.visible:
		return
	if raid.doomed:
		_catch(dt)
	for i in guns.size():
		if not is_instance_valid(guns[i]) or not guns[i].alive or (raid.doomed and guns[i] in marksmen and raid.clock > LandingFlight.HIT - LAY):      # 岬角上的專心打那一架
			_aim[i] = null
			continue
		var turn := fposmod(raid.clock + i * 0.7, BURST[0] + BURST[1])
		if turn > BURST[0]:
			_aim[i] = null             # 停下來找下一架
			continue
		if _aim[i] == null or not _alone(_aim[i]) or not _reach(guns[i], _aim[i]):
			_aim[i] = _pick(i)
		_wait[i] -= dt
		if _aim[i] and _engage(guns[i], _aim[i], dt, _wait[i] <= 0.0, SHORT * (1.0 - turn / BURST[0])):
			_wait[i] = _gap(guns[i])

## 這一型幾秒一發
func _gap(gun: Unit) -> float:
	return float(Flak.GUNS[str(gun.data.eid)][1]) * (0.5 if str(gun.data.eid) in QUAD else 1.0)

## 附近沒有自己人的噴火裡，每一座挑不一樣的
func _pick(i: int) -> LandingRaid.Flyer:
	var near := raid.spits.filter(func(p: LandingRaid.Flyer) -> bool: return _reach(guns[i], p))
	if near.is_empty():
		return null
	var free := near.filter(_alone)
	if raid.doomed and raid.clock > LandingFlight.HIT - 2.0:
		free.erase(raid.spits[LandingRaid.SHOT])      # 岬角上的在打
	if free.is_empty():
		held += 1
		return null
	return free[i % free.size()]

func _alone(p: LandingRaid.Flyer) -> bool:
	return (raid.ravens + raid.bombers).all(func(q: LandingRaid.Flyer) -> bool: return q.at.origin.distance_to(p.at.origin) > OURS)

## 還在飛、進了射程
func _reach(gun: Unit, p: LandingRaid.Flyer) -> bool:
	return p.up_there() and gun.pos.distance_to(p.at.origin) < RANGE

## 砲塔追著它轉，對準了、輪到這一座了就打一發。behind＝還差多少沒修到。彈著照散布落在瞄準點四周，砲彈那條線穿過機身哪個部位就打中哪裡
func _engage(gun: Unit, p: LandingRaid.Flyer, dt: float, due: bool, behind: float) -> bool:
	var time := _flight(gun, p)
	var then := LandingFlight.course(p.curve, raid.clock + time)      # 砲彈飛到的時候它在哪裡、什麼姿勢
	var lead := raid._home + then[0]
	if not flak.lay(gun, lead, dt) or not due or absf(angle_difference(gun.aim_yaw, atan2(lead.x - gun.pos.x, lead.z - gun.pos.z))) > STEADY:
		return false
	fired += 1
	var wide := SPREAD * flak.muzzle(gun).distance_to(lead)
	var to := lead - then[1] * minf(behind, wide * 2.0) + Vector3(randfn(0.0, wide), randfn(0.0, wide), randfn(0.0, wide))
	var dmg: float = float(Flak.GUNS[str(gun.data.eid)][2])
	var up := then[2].normalized()
	var back := Transform3D(Basis(up.cross(then[1]), up, then[1]), lead).affine_inverse()
	var way := (to - flak.muzzle(gun)).normalized()
	if _fused(gun):
		var key := p.wounds.nearest(back * to)
		if to.distance_to(lead) < SPLINTER:
			flak.shoot(gun, to, time, null, func() -> void:
				flak.burst(to, true)
				_struck(p, key, (p.wounds.boxes[key][0] as AABB).get_center(), dmg))
		else:
			_miss(gun, to, true)
		return true
	var hit := p.wounds.struck(back * (to - way * 12.0), back * (to + way * 12.0))
	if hit.is_empty():
		_miss(gun, to, true)
	else:
		flak.shoot(gun, raid._home + then[0] + back.affine_inverse().basis * (hit[1] as Vector3), time, null, _struck.bind(p, hit[0], hit[1], dmg * HEAVY))
	return true

## 打出一發不會中的：從 to 飛過去；88 砲在那裡炸開
func _miss(gun: Unit, to: Vector3, heard: bool) -> void:
	flak.shoot(gun, to, flak.muzzle(gun).distance_to(to) / _speed(gun), null, Callable(), 0.0 if _fused(gun) else PAST, heard)

## 砲彈飛多快：和戰場上一樣
func _speed(gun: Unit) -> float:
	return float(Flak.GUNS[str(gun.data.eid)][3])

## 飛機再過 time 秒會在哪裡
func _ahead(p: LandingRaid.Flyer, time: float) -> Vector3:
	return raid._home + p.curve.call(raid.clock + time)

## 砲彈要飛幾秒才追得到它。它一直在動，多算幾次才準：近的砲算兩次，砲彈的速度會差到四成
func _flight(gun: Unit, p: LandingRaid.Flyer) -> float:
	var from := flak.muzzle(gun)
	var time := from.distance_to(p.at.origin) / _speed(gun)
	for k in 5:
		time = from.distance_to(_ahead(p, time)) / _speed(gun)
	return time

## 88 砲的砲彈是定時引信，飛到算好的距離就炸；2、3.7 公分的要打中才炸
func _fused(gun: Unit) -> bool:
	return str(gun.data.eid) == "flak88"

## 岬角上的防空砲追著第五架噴火打：曳光彈連成一串，先落在它後面，越來越近，最後打在機身上
func _catch(dt: float) -> void:
	var p := raid.spits[LandingRaid.SHOT]
	if raid.clock < LandingFlight.HIT - LAY or p.wounds.doomed():      # 打到它往下掉為止
		return
	_boom -= dt
	for i in marksmen.size():
		var gun := marksmen[i]
		_next[i] -= dt
		if not gun.alive:
			continue
		var time := _flight(gun, p)
		var to := _ahead(p, time)
		var left: float = LandingFlight.HIT + LandingFlight.LATE[Game.drop_zone] - raid.clock - time      # 這一發飛到的時候，離它起火還有幾秒
		if not flak.lay(gun, to, dt) or _next[i] > 0.0 or left > EARLY:
			continue
		_next[i] = _gap(gun)
		fired += 1
		_chased += 1
		if left > CLOSING or _chased % 3 > 0:      # 打準了也只有三分之一真的打中，其他的擦著機尾過去
			var behind := maxf(0.0, left - CLOSING) * 18.0 + 3.0
			_miss(gun, to - p.vel.normalized() * behind + Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-2, 2)), false)
		else:
			var key: String = ["wingL", "wingR", "hull"][_dice.randi() % 3]      # 瞄機身中間，彈著散在翼根和機身
			var box: AABB = p.wounds.boxes[key][0]
			var spot := box.position + box.size * Vector3(_dice.randf(), _dice.randf_range(0.3, 0.7), _dice.randf_range(0.4, 0.9))
			if key != "hull":
				spot.x = signf(spot.x) * _dice.randf_range(0.7, 2.4)
			flak.shoot(gun, to, time, null, _struck.bind(p, key, spot, float(Flak.GUNS[str(gun.data.eid)][2]) * HEAVY), 0.0, false)
		if _boom <= 0.0:                   # 離鏡頭四、五百公尺，照距離衰減就聽不到了：同一個砲聲，小小聲，照音速晚到
			_boom = 0.16
			Sound.i.play("rf", 0.1, 1.35, Vector3.INF, gun.pos.distance_to(Sound.i.listener) / 343.0)

## 打在機身上：哪個部位挨打就傷哪裡，壞了就往下掉（battle/landing_raid.gd）
func _struck(p: LandingRaid.Flyer, key: String, spot: Vector3, dmg: float) -> void:
	if not p.gone and p.at.origin.distance_to(_ahead(p, 0.0)) < STRAY:
		raid._strike(p, key, spot, dmg * raid._mercy(p), Gunfire.AUTO)
