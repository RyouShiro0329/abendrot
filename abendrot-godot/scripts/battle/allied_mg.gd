class_name AlliedMg
extends RefCounted
## 友軍戰車上的一挺機槍（主人 2026-12-31：「坦克上面的機槍也要會開火」）。每一挺自己挑目標、一串一串點射，和主砲打的不一定是同一個。
##   雪曼    同軸 .30（跟著主砲）、車首 .30、車頂 .50（車長操作：他縮進去的時候沒有人打）
##   邱吉爾  同軸、車體各一挺 7.92 公厘貝沙
## 主要對付雜魚：鬼火、哭喪婦、無人機這些薄皮的，飛得低的也打；打裝甲、混凝土只有火花（穿深比裝甲，算法在 allied_armour.gd 的 struck）。
## 槍口火光、曳光、聲音用戰場上同一套（fx/gunfire.gd）。

## 射速照真槍：M1919A4 每分鐘 500 發、M2 約 500 發、貝沙 750 發。穿深是一百公尺上下的普通彈
const GUNS := {
	"m1919": {"gap": 0.12, "pen": 9.0, "dmg": 1.6, "reach": 85.0, "spread": 0.011},
	"m2": {"gap": 0.125, "pen": 22.0, "dmg": 3.2, "reach": 105.0, "spread": 0.010},
	"besa": {"gap": 0.08, "pen": 9.0, "dmg": 1.1, "reach": 85.0, "spread": 0.011},
}
## 每種車有哪幾挺：裝在哪一組模型上（AlliedTank 的 _nodes）、槍口在那一組的位置、左右轉幾弧度、往下與往上幾弧度。
## turns＝那一組模型就是這挺槍，會跟著轉；crew＝要車長探頭出來才能打
const MOUNTS := {
	"sherman": [
		{"key": "coax", "gun": "m1919", "on": "gun", "muzzle": Vector3(0.29, 0.02, 0.645), "yaw": 0.06, "drop": 0.06, "lift": 0.06},
		{"key": "bow", "gun": "m1919", "on": "hull", "muzzle": Vector3(-0.5, 1.457, 2.52), "yaw": 0.38, "drop": 0.17, "lift": 0.35},
		{"key": "roof", "gun": "m2", "on": "mg", "muzzle": Vector3(0, 0.075, 1.34), "yaw": 0.9, "drop": 0.12, "lift": 0.75, "turns": true, "crew": true}],
	"churchill": [
		{"key": "coax", "gun": "besa", "on": "gun", "muzzle": Vector3(0.175, 0.02, 0.5), "yaw": 0.06, "drop": 0.06, "lift": 0.06},
		{"key": "bow", "gun": "besa", "on": "mg", "muzzle": Vector3(0, 0, 0.625), "yaw": 0.38, "drop": 0.17, "lift": 0.3, "turns": true}],
}
const BURST := Vector2(0.7, 1.4)     # 一串打幾秒、停幾秒
const REST := Vector2(0.9, 2.2)
const SWING := 1.6                   # 槍轉多快（弧度／秒）
const SPARING := 3.0                 # 打不穿的目標只偶爾掃一串：停的時間拉長幾倍
const LOOKS := 4                     # 一次最多看幾個目標
const ARMOURED := 2.5                # 打不穿的目標當成遠幾倍：有薄皮的就先打薄皮的

var tank: AlliedTank
var key := ""
var at: Dictionary                   # MOUNTS 裡的那一筆
var spec: Dictionary
var target: Unit
var rounds := 0                      # 打了幾發、中了幾發（測試用）
var hits := 0
var _part: Part                      # 瞄它的哪個部位
var _spot := Vector3.ZERO            # 那個部位上的哪一點（相對目標的位置）
var _look := 0.0
var _burst := 0.0
var _rest := 0.0
var _tick := 0.0
var _yaw := 0.0
var _pitch := 0.0

func _init(of: AlliedTank, mount: Dictionary) -> void:
	tank = of
	at = mount
	key = mount.key
	spec = GUNS[mount.gun]
	_look = randf()
	_rest = randf_range(REST.x, REST.y)

func manned() -> bool:
	return not at.get("crew", false) or tank._duck <= 0.0

func muzzle() -> Vector3:
	return (tank._nodes[at.on] as Node3D).global_transform * (at.muzzle as Vector3)

## 槍座朝正前方時的座標（會轉的槍看它的底座）
func _frame() -> Basis:
	var on: Node3D = tank._nodes[at.on]
	return ((on.get_parent() as Node3D) if at.get("turns", false) else on).global_basis.orthonormalized()

func step(dt: float) -> void:
	if not is_instance_valid(target):
		target = null
	_look -= dt
	if _look <= 0.0:
		_look = randf_range(0.5, 0.9)
		_pick()
	var want := Vector2.ZERO
	var ready := false
	if target and target.alive and manned():
		var way := _way(aim())
		want = way
		ready = fits(way)
	else:
		target = null
	if at.get("turns", false):
		_yaw = move_toward(_yaw, clampf(want.x, -at.yaw, at.yaw), SWING * dt)
		_pitch = move_toward(_pitch, clampf(want.y, -at.drop, at.lift), SWING * dt)
		(tank._nodes[at.on] as Node3D).rotation = Vector3(-_pitch, _yaw, 0)
		ready = ready and absf(_yaw - want.x) < 0.04 and absf(_pitch - want.y) < 0.04
	_fire(ready, dt)

## 朝 p 打要轉到哪裡：左右、上下幾弧度
func _way(p: Vector3) -> Vector2:
	var d := _frame().inverse() * Arsenal.launch(muzzle(), p, Arsenal.GATLING_SPEED)
	return Vector2(atan2(d.x, d.z), asin(clampf(d.y, -1.0, 1.0)))

func fits(way: Vector2) -> bool:
	return absf(way.x) <= at.yaw and way.y >= -at.drop and way.y <= at.lift

## 瞄哪裡：目標現在的位置加前置量
func aim() -> Vector3:
	var p := target.pos + _spot
	return p + target.vel * (muzzle().distance_to(p) / Arsenal.GATLING_SPEED)

## 近的、打得穿的優先
func _pick() -> void:
	var was := target
	target = null
	if not manned():
		return
	var near := []
	var here := muzzle()
	for u: Unit in tank.armour.enemies():
		var d := u.pos.distance_to(here)
		if d < spec.reach:
			var p := _soft(u)
			near.append([d * (0.8 if u == was else 1.0) * (1.0 if p.armor <= spec.pen else ARMOURED), u, p])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var left := LOOKS
	for n: Array in near:
		var p: Vector3 = (n[2] as Part).aim_point()
		if not fits(_way(p)):
			continue
		if tank.armour.first_hit(tank, here, p, n[1]):
			target = n[1]
			_part = n[2]
			_spot = p - target.pos
			return
		left -= 1
		if left <= 0:
			return

## 這個目標上最值得掃的部位：打得穿的裡面最關鍵的；都打不穿就掃砲塔或車體
func _soft(u: Unit) -> Part:
	var best: Part = null
	for p: Part in tank.armour.vitals(u):
		if p.armor <= spec.pen:
			return p
		if best == null:
			best = p
	return best if best else u.hull()

func _fire(ready: bool, dt: float) -> void:
	if _rest > 0.0:
		_rest -= dt
		if _rest <= 0.0:
			_burst = randf_range(BURST.x, BURST.y)
		return
	_burst -= dt
	if _burst <= 0.0:
		_rest = randf_range(REST.x, REST.y) * (SPARING if _part and _part.armor > spec.pen else 1.0)
		return
	if not ready:
		_burst += dt                  # 還沒瞄好：這一串先留著
		return
	_tick -= dt
	if _tick > 0.0:
		return
	_tick = spec.gap
	rounds += 1
	var m := muzzle()
	var s: Shots.Shot = tank.battle.shots.fire(null, m, aim(), spec.spread * (1.0 if tank.speed < 0.2 else 2.0), Arsenal.GATLING_SPEED, spec.pen, spec.dmg)
	s.ally = tank
	s.mount = self
	s.exclude = tank.rids.duplicate()
	Sound.i.gatling(m, false)
