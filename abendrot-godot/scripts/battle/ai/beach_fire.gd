class_name BeachFire
extends Node
## 灘頭預先標定火力（照舊版，主人 2026-12-19：登陸要有搶灘的感覺）：
## 座機在低潮線到卵石堤後之間時，灘頭還能打的機槍朝座機周圍掃射、迫擊砲朝座機周圍落彈，不必先看到座機。
## 迫擊砲選好要打哪裡之後，先把砲轉過去再打，砲彈沿著砲管飛（units/gun_lay.gd）。
## 卵石堤背面是死角：機槍打不到，只剩曲射。打掉一座就少一份火力。
## 簡化：舊版每挺機槍有固定射線與遮蔽檢查，這裡用「在射界內且視線沒被擋住」代替。

const MACHINE_GUNS := ["tbmg", "fmg"]
const MORTARS := ["tbmo", "gw34"]
var _tipped := false
const SHINGLE := 14.0            # 卵石堤寬

class Round:
	var by: Unit
	var at: Vector3
	var wait: float
	var damage: float

var combat: Combat
var ai: EnemyAI
var shots: Shots
var rockets: Rockets
var fx: Fx
var _on := false
var _mg := 2.0
var _mortar := 4.0
var _laying: Array[Unit] = []    # 正在轉過去的迫擊砲
const SLOW := 8.0                # 迫擊砲轉太久（方向機壞了）就算了
var _queue: Array[Round] = []

func _shore(x: float) -> float:
	return MapGeo.shore(x)

## 灘頭上還能打、離座機 radius 公尺內的指定工事
func _sources(ids: Array, radius: float) -> Array[Unit]:
	var out: Array[Unit] = []
	var p := combat.player.pos
	for u in combat.units:
		var b := ai.brain(u)
		if u.alive and u.kind == "e" and ids.has(str(u.data.get("eid", ""))) and b and Spec.armed(u, b.reserve) and u.pos.z < MapGeo.beach_back and Vector2(u.pos.x - p.x, u.pos.z - p.z).length() < radius:
			out.append(u)
	return out

func _process(dt: float) -> void:
	var player := combat.player
	if player == null or not player.alive:
		_queue.clear()
		return
	_fire_queue(dt)
	_lay_mortars(dt)
	var u := player.pos.z - _shore(player.pos.x)
	if u < -6.0 or u > MapGeo.tide(player.pos.x) + SHINGLE + 4.0:
		_on = false
		return
	var safe := ai.is_safe()
	if not _on and not safe:
		_on = true
		_mg = randf_range(0.6, 1.4)
		_mortar = randf_range(2.0, 3.5)
		for m in _sources(MACHINE_GUNS + MORTARS + ["c677", "r667"], 300.0):
			ai.alert(m)
		if not _tipped:                    # 提示每次出擊只出一次
			_tipped = true
			combat.announced.emit("潮間帶在預先標定的火網裡：快衝到卵石堤後面")
	var cover := u > MapGeo.tide(player.pos.x) + 2.0
	_mg -= dt
	if _mg <= 0.0 and not cover:
		var guns: Array[Unit] = []
		var eye := player.pos + Vector3(0, 1.6, 0)
		for m in _sources(MACHINE_GUNS, 300.0):
			var b := ai.brain(m)
			if (not b.spec.has("lift") or b.lift >= 1.0) and b.muzzle and ai.line_of_sight(b.muzzle.global_position, eye):
				guns.append(m)
		_mg = randf_range(1.4, 2.6) / sqrt(float(guns.size())) if not guns.is_empty() else 3.0
		if not guns.is_empty():
			_burst(guns[randi() % guns.size()], player.pos, 14.0 if safe else 8.0, 9.0, 0.0 if safe else 2.4)
	_mortar -= dt
	if _mortar <= 0.0 and not safe:
		var tubes: Array[Unit] = []
		for m in _sources(MORTARS, 340.0):      # 每門只打自己射程內、安全距離外的地方
			if Spec.in_reach(ai.brain(m).spec, Vector2(m.pos.x - player.pos.x, m.pos.z - player.pos.z).length()) and not ai.brain(m).mem.has("beach"):
				tubes.append(m)
		_mortar = randf_range(3.5, 6.0) / sqrt(float(tubes.size())) if not tubes.is_empty() else 5.0
		if not tubes.is_empty():
			var m := tubes[randi() % tubes.size()]
			var a := randf() * TAU
			var r := randf_range(5.0, 28.0)
			ai.brain(m).mem.beach = {"off": Vector3(cos(a) * r, 0, sin(a) * r), "ahead": randf_range(0.5, 1.5), "left": SLOW}
			_laying.append(m)

## 輪到的迫擊砲：轉過去，對準了才打。落點跟著座機走，和以前一樣是打出去那一刻的位置
func _lay_mortars(dt: float) -> void:
	var player := combat.player
	var keep: Array[Unit] = []
	for m in _laying:
		var b := ai.brain(m) if is_instance_valid(m) and m.alive else null
		if b == null or not b.mem.has("beach"):
			continue
		var o: Dictionary = b.mem.beach
		o.left -= dt
		if o.left < 0.0 or ai.is_safe() or b.muzzle == null or not Spec.armed(m, b.reserve):
			b.mem.erase("beach")
			continue
		var t: Vector3 = player.pos + o.off + Vector3(0, 0, player.vel.z * float(o.ahead))
		var off := ai.gunnery._turn_to(m, b, ai.gunnery._toward(m, b, t), float(b.spec.tr) if Spec.role_ok(m, "tur") else 0.0, dt)
		m.wake()
		if absf(off) > GunLay.AIMED:
			keep.append(m)
			continue
		b.mem.erase("beach")
		var he: Array = b.spec.get("he", [7.1, 48.0])
		var muzzle := b.muzzle.global_position
		var dir := GunLay.bore(b.muzzle)
		t = GunLay.fall(muzzle, dir, t)
		t.y = maxf(0.0, t.y)
		if rockets.lob(m, muzzle, dir, t, GunLay.hang("mort", Vector2(t.x - muzzle.x, t.z - muzzle.z).length()), true, float(he[0]), float(he[1])):
			Sound.i.cannon(muzzle, 0.7)
			Gunfire.lob(fx, muzzle, dir, "mort")
	_laying = keep

## 登陸過場用：灘頭看得到船頭的機槍朝 at 掃一串（升降坑口的先把槍升起來）。回傳有沒有打。
func rake(at: Vector3) -> bool:
	var guns: Array[Unit] = []
	for m in _sources(MACHINE_GUNS, 300.0):
		var b := ai.brain(m)
		if b.spec.has("lift") and b.lift < 1.0:
			continue
		if b.muzzle and ai.line_of_sight(b.muzzle.global_position, at):
			guns.append(m)
	if guns.is_empty():
		return false
	_burst(guns[randi() % guns.size()], at, 5.0, 8.0, 0.6)
	return true

## 過場期間一般的敵方行為不會跑（保護時間），坑口裡的機槍要在這裡升起來
func raise(dt: float) -> void:
	for m in _sources(MACHINE_GUNS, 300.0):
		var b := ai.brain(m)
		if b.spec.has("lift") and b.turret and b.lift < 1.0:
			b.lift = minf(1.0, b.lift + 0.7 * dt)
			b.turret.position.y = b.turret_home.y + b.lift * float(b.spec.lift) / 2.0
			m.wake()

## 一串機槍彈：打向 center 周圍、橫掃 width 公尺
func _burst(by: Unit, center: Vector3, spread: float, width: float, damage: float) -> void:
	by.aim_yaw = atan2(center.x - by.pos.x, center.z - by.pos.z)
	by.wake()
	var a := randf() * TAU
	var r := randf_range(0.0, spread)
	var sweep := 1.0 if randf() < 0.5 else -1.0
	var n := 8 + randi() % 6
	for i in n:
		var k := float(i) / (n - 1) - 0.5
		var q := Round.new()
		q.by = by
		q.at = Vector3(center.x + cos(a) * r + sweep * k * width, 0, center.z + sin(a) * r + k * 3.0)
		q.at.y = maxf(0.0, Gfx.height(q.at.x, q.at.z)) + randf_range(0.5, 2.4)
		q.wait = i * 0.055
		q.damage = damage
		_queue.append(q)

func _fire_queue(dt: float) -> void:
	var keep: Array[Round] = []
	for q in _queue:
		q.wait -= dt
		if q.wait > 0.0:
			keep.append(q)
			continue
		if not is_instance_valid(q.by) or not q.by.alive:
			continue
		var b := ai.brain(q.by)
		if b == null or b.muzzle == null:
			continue
		var m := b.muzzle.global_position
		shots.fire(q.by, m, q.at, 0.003, 180.0, 15.0, q.damage, false, 0.0, 3.5)
		b.next_barrel()
		Sound.i.gatling(m, false)
	_queue = keep
