class_name LandingFlak
extends RefCounted
## 搶灘過場的空戰裡，岸上的防空砲對噴火開火（主人 2026-12-31：「可以讓範圍內的敵人對空武器可以去攻擊戰鬥機」）。
## 用的是登陸點附近真的有的那幾座（戰場上會打友軍支援機的同一批，battle/flak.gd 的 GUNS），曳光彈從它們的砲口飛上來。
## 噴火一飛近就打；打成一團之後，離目標太近的地方有自己的飛機就不打，免得打到自己人。
## 前置量不夠，砲彈都在飛機後面炸開：只有畫面和聲音，噴火不會被打下來。

const REACH := 460.0             # 離空戰中心多遠的防空砲會加入。真的 2 公分砲打飛機有效射程兩公里，3.7 公分砲更遠
const MOST := 4                  # 最多幾座一起打
const FROM := -3.6               # 噴火從船隊頭上過去、快到沙灘的時候開始打
const SPEED := 330.0             # 曳光彈（畫面上的）飛多快
const BURST := [1.1, 0.8]        # 打幾秒、停幾秒
const RATE := {"flak88": 1.6, "opel": 0.24, "fv38": 0.08, "q151": 0.09}      # 幾秒一發
const HEAVY := ["flak88", "opel"]                # 每一發都看得到炸開的小黑團；2 公分以下的每三發一團
const OURS := 30.0               # 自己的飛機離目標這麼近就不打

var raid: LandingRaid
var guns: Array[Unit] = []
var fired := 0                   # 打了幾發（測試用）
var held := 0                    # 因為自己的飛機在旁邊，停手幾次
var _wait: Array[float] = []
var _aim: Array[LandingRaid.Flyer] = []      # 每一座這一陣打哪一架
var _bursts: Array[Array] = []   # 還沒炸開的：[在哪裡, 還有幾秒, 是不是大的]

func _init(owner: LandingRaid) -> void:
	raid = owner
	var flak := Flak.new()
	flak.combat = raid.landing.battle.combat
	var middle := Vector3(raid.landing._x, 0, MapGeo.shore(raid.landing._x))
	for u: Unit in raid.landing.battle.combat.units:
		if flak.ready(u) and Vector2(u.pos.x - middle.x, u.pos.z - middle.z).length() < REACH:
			guns.append(u)
	guns.sort_custom(func(a: Unit, b: Unit) -> bool: return a.pos.distance_squared_to(middle) < b.pos.distance_squared_to(middle))
	guns.resize(mini(guns.size(), MOST))
	for i in guns.size():
		_wait.append(0.0)
		_aim.append(null)

func step(dt: float) -> void:
	for b in _bursts.duplicate():
		b[1] -= dt
		if b[1] <= 0.0:
			_bursts.erase(b)
			_puff(b[0], b[2])
	if raid.clock < FROM or not raid.visible:
		return
	for i in guns.size():
		if not is_instance_valid(guns[i]) or not guns[i].alive:
			continue
		var turn := fposmod(raid.clock + i * 0.7, BURST[0] + BURST[1])
		if turn > BURST[0]:
			_aim[i] = null             # 停下來找下一架
			continue
		if _aim[i] == null or not _alone(_aim[i]):
			_aim[i] = _pick(i)
		_wait[i] -= dt
		if _aim[i] == null or _wait[i] > 0.0:
			continue
		var kind := str(guns[i].data.eid)
		_wait[i] = RATE[kind]
		_shoot(guns[i], _aim[i], kind in HEAVY)

## 附近沒有自己人的噴火裡，每一座挑不一樣的
func _pick(i: int) -> LandingRaid.Flyer:
	var free := raid.spits.filter(_alone)
	if free.is_empty():
		held += 1
		return null
	return free[i % free.size()]

func _alone(p: LandingRaid.Flyer) -> bool:
	return (raid.ravens + raid.bombers).all(func(q: LandingRaid.Flyer) -> bool: return q.at.origin.distance_to(p.at.origin) > OURS)

func _shoot(gun: Unit, at: LandingRaid.Flyer, big: bool) -> void:
	fired += 1
	var b: EnemyAI.Brain = raid.landing.battle.ai.brain(gun)
	var from := b.muzzle.global_position if b.muzzle else gun.pos + Vector3(0, 2.5, 0)
	var time := from.distance_to(at.at.origin) / SPEED
	var to: Vector3 = at.at.origin + at.vel * time - at.vel.normalized() * randf_range(5.0, 18.0) + Vector3(randf_range(-6, 6), randf_range(-5, 5), randf_range(-6, 6))
	var way := to - from
	var k := raid._scale(from)
	var fx: Fx = raid.landing.battle.fx
	var d := fx.dot(from, way.normalized() * SPEED, (0.2 if big else 0.13) * k, Color(1, 0.42, 0.24), way.length() / SPEED, 2)
	d.stretch = 12.0
	d.fade = false
	fx.dot(from, Vector3.ZERO, (1.1 if big else 0.7) * k, Color(1, 0.7, 0.32), 0.07, 1).fade = false
	Gunfire.sound(from, Gunfire.AUTO if big else Gunfire.MG)
	if big or fired % 3 == 0:
		_bursts.append([to, way.length() / SPEED, big])

## 在飛機後面炸開：閃一下，留一小團黑煙，很快散掉
func _puff(at: Vector3, big: bool) -> void:
	var fx: Fx = raid.landing.battle.fx
	var k := raid._scale(at) * (1.0 if big else 0.6)
	fx.dot(at, Vector3.ZERO, 0.9 * k, Color(1, 0.72, 0.36), 0.07, 1).fade = false
	var d := fx.dot(at, Vector3(1.0, 0.4, 0.3), 0.75 * k, Color(0.17, 0.16, 0.16), randf_range(0.8, 1.2), 0)
	d.grow = 0.7
	if big:
		Sound.i.boom(at, 0.18)
