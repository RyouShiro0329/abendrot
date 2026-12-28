class_name TrainStrike
extends Node
## 行駛中的列車遇到座機（主人 2026-12-28：只要碰到行駛中的列車就會被撞毀）。武裝列車、送葬列車、開往轉車台的列車砲都算。
## 前面有座機時列車不煞車（上百噸煞不住，也不會為敵人停）：先鳴汽笛警告，再撞上來。車身任何一面碰到都算，殘骸被撞飛到路基旁邊。
## 停著、快停住的列車只擋路（mover.gd）；轉車台上轉動的列車砲很慢，也只是推開（rail_gun.gd）。

const FAST := 1.0                # 每秒 1 公尺以上才算行駛中
const TOUCH := 1.75              # 座機中心離車身這麼近就是碰到：mover.gd 把座機擋在 1.5 公尺外，多留一點，貼著車身就算
const SOON := 8.0                # 幾秒內會開到座機這裡就鳴笛
const LANE := 4.0                # 座機離軌道中心這麼近，列車過來就會撞到
const HORN := 2.6                # 隔幾秒鳴一次
const LOOK := 90.0

var combat: Combat
var _lines: Array[PackedVector2Array] = []
var _tick := 0.0
var _horn := 0.0
var _warned := 0.0               # 還要幾秒才能再出一次橫幅
var _fling := Vector3.ZERO       # 被撞飛的殘骸現在的速度
var _train: Unit

func _process(dt: float) -> void:
	var me := combat.player
	if me == null:
		return
	if not me.alive:
		_slide(me, dt)
		return
	_horn -= dt
	_warned -= dt
	if me.riding():                      # 還在登陸艇上
		return
	_tick -= dt
	for u: Unit in combat.units + combat.wrecks:      # 脫鉤後還在滑的車廂殘骸一樣撞死人
		if not is_instance_valid(u) or absf(u.pos.x - me.pos.x) > LOOK or absf(u.pos.z - me.pos.z) > LOOK or not RailTraffic.on_rails(u):
			continue
		if speed(u) < FAST:
			continue
		if _touch(u, me):
			_strike(u, me)
			return
		if _tick <= 0.0:
			_warn(u, me)
	if _tick <= 0.0:
		_tick = 0.2

## 列車現在每秒走幾公尺。毀掉的只有武裝列車會繼續滑（armored_train.gd 照樣更新它的速度）
static func speed(u: Unit) -> float:
	return u.vel.length() if u.alive or u.kind == "r" else 0.0

## 座機在車身座標裡的位置：x 左右、z 前後（都從車身中心量）
static func _local(u: Unit, p: Vector3) -> Vector2:
	return Vector2(p.x - u.pos.x, p.z - u.pos.z).rotated(u.yaw)

static func _touch(u: Unit, me: Unit) -> bool:
	var p := _local(u, me.pos)
	return absf(p.x) < WIDE + TOUCH and absf(p.y) < RailTraffic.half(u) + TOUCH

const WIDE := 1.6                # 車身半寬（mover.gd 擋路用的外框）

func _strike(u: Unit, me: Unit) -> void:
	_train = u
	var p := _local(u, me.pos)
	var side := signf(p.x) if absf(p.x) > 0.2 else (1.0 if randf() < 0.5 else -1.0)
	_fling = Vector3(cos(u.yaw), 0, -sin(u.yaw)) * side * 6.5 + u.vel * 0.8
	var hull := me.hull()
	var at := hull.center()
	combat.stats.took(BattleStats.name_of(u) + " 撞擊", maxf(hull.hp, 0.0))
	combat.announced.emit("被行駛中的列車撞毀")
	combat.fx.boom(at, 1.6)
	combat.fx.sparks(at, 30, -u.vel.normalized())
	combat.fx.dust(me.pos, 14, 1.6)
	combat.shaken.emit(1.0)
	Sound.i.boom(at, 1.2)
	Sound.i.play("thump", 1.0, 0.5, at)
	combat.break_part(hull, u.vel.normalized())
	if me.alive:                         # 車體沒了就是整台沒了，不看有沒有殉爆
		combat.kill(me, false)

## 殘骸滑到路基旁邊停下，不會卡在車廂裡
func _slide(me: Unit, dt: float) -> void:
	if _fling.length() < 0.15:
		return
	me.pos += _fling * dt
	_fling *= exp(-dt * 1.5)
	if is_instance_valid(_train) and _touch(_train, me):
		var p := _local(_train, me.pos)
		me.pos += Vector3(cos(_train.yaw), 0, -sin(_train.yaw)) * (signf(p.x) if p.x != 0.0 else 1.0) * 6.0 * dt
	me.wake()

func _warn(u: Unit, me: Unit) -> void:
	var to := Vector2(me.pos.x - u.pos.x, me.pos.z - u.pos.z)
	var v := Vector2(u.vel.x, u.vel.z)
	var closing := v.dot(to.normalized())
	if not u.alive or closing < FAST * 0.7 or (to.length() - RailTraffic.half(u)) / closing > SOON or not _on_track(me.pos):
		return
	if _horn <= 0.0:
		_horn = HORN
		for f: float in [415.0, 494.0, 622.0]:      # 蒸汽汽笛：三個音一起響
			Sound.i.tone(f * 0.94, f, 1.1, 0.12, "triangle", u.pos)
	if _warned <= 0.0:
		combat.announced.emit("列車接近　離開鐵軌")
	_warned = 6.0

func _on_track(p: Vector3) -> bool:
	if _lines.is_empty():
		var all: Array = MapGeo.routes.map(func(r: Dictionary) -> Array: return r.q)
		for q: Array in all + [MapGeo.rail, MapGeo.gun_track]:
			var line := PackedVector2Array()
			for a: Array in q:
				line.append(Vector2(a[0], a[1]))
			_lines.append(line)
	var at := Vector2(p.x, p.z)
	for line in _lines:
		for i in range(1, line.size()):
			if absf(line[i].x - at.x) < 30.0 and absf(line[i].y - at.y) < 30.0 and Geometry2D.get_closest_point_to_segment(at, line[i - 1], line[i]).distance_to(at) < LANE:
				return true
	return false
