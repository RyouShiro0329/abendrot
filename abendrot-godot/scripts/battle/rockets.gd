class_name Rockets
extends Node
## 曲射彈（迫擊砲、火箭砲、海岸砲、重砲）：拋物線飛行，落地爆炸，爆風波及半徑內的目標。照舊版。

class Shell:
	var by: Unit
	var p: Vector3
	var v: Vector3
	var t := 0.0
	var big := false             # 大口徑砲彈（沒有尾焰，落地爆炸較大）
	var radius := 0.0            # 爆風半徑（0＝用預設）
	var damage := 0.0            # 爆風傷害（0＝用預設）
	var home: Part               # 追蹤的部位（沒有＝照拋物線飛）
	var whistled := false        # 落下前的呼嘯聲播過了沒
	var exclude: Array[RID] = []

var combat: Combat
var fx: Fx
var world: Node3D
var _shells: Array[Shell] = []

## 發射。theta＝仰角（弧度），越大彈道越高
func launch(by: Unit, from: Vector3, to: Vector3, theta := 0.55, big := false, radius := 0.0, damage := 0.0, home: Part = null) -> void:
	var dx := to.x - from.x
	var dz := to.z - from.z
	var d := maxf(Vector2(dx, dz).length(), 0.01)
	var speed := sqrt(9.8 * maxf(d, 6.0) / sin(2.0 * theta))
	var s := Shell.new()
	s.by = by
	s.p = from
	s.v = Vector3(dx / d * cos(theta) * speed, sin(theta) * speed + (to.y - from.y) / maxf(0.5, d / speed), dz / d * cos(theta) * speed)
	s.big = big
	s.radius = radius
	s.damage = damage
	s.home = home
	if by:
		s.exclude = by.hit_rids.duplicate()
	_shells.append(s)
	if big:
		return
	Sound.i.missile(from)
	Sound.i.noise(1800, 0.3, 0.12, "bandpass", 380, from)
	fx.flash(from, 1.2, 2.0)
	fx.smoke(from, 4, 0.6, Color(0.66, 0.62, 0.55), 0.7, 1.0, 1.6, 0.8)
	var back := -s.v.normalized()
	for i in 7:
		var q := fx.dot(from, back * randf_range(4, 9) + Vector3(randf_range(-1, 1), randf_range(-0.5, 1), randf_range(-1, 1)), randf_range(0.4, 0.7), Color(0.7, 0.67, 0.6, 0.8), randf_range(0.6, 1.1))
		q.grow = 2.4; q.drag = 3.0

func _process(dt: float) -> void:
	if _shells.is_empty():
		return
	var space := world.get_world_3d().direct_space_state
	var keep: Array[Shell] = []
	for s in _shells:
		s.t += dt
		if s.home and s.t > 0.35 and s.home.alive and s.home.unit.alive:   # 飛彈：發射 0.35 秒後轉向追蹤鎖定的部位
			var want := (s.home.center() - s.p).normalized() * maxf(34.0, s.v.length())
			s.v = s.v.lerp(want, minf(1.0, dt * 3.2))
		else:
			s.v.y -= 9.8 * dt
		var step := s.v.length() * dt
		var dir := s.v.normalized()
		# 大口徑砲彈快落到座機附近（60 公尺內、1.4 秒內落地）時有呼嘯聲
		var pl := combat.player
		if s.big and not s.whistled and s.v.y < 0.0 and pl and Vector2(s.p.x - pl.pos.x, s.p.z - pl.pos.z).length() < 60.0 and (s.p.y - Gfx.height(s.p.x, s.p.z)) / -s.v.y < 1.4:
			s.whistled = true
			Sound.i.whistle()
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(s.p, s.p + dir * step, Gfx.HIT_UNIT | Gfx.HIT_PROP, s.exclude))
		var at := Vector3.INF
		var from_player := s.by != null and s.by.is_player
		if not hit.is_empty():
			at = hit.position
			var body: Object = hit.collider
			if body.has_meta("prop"):
				combat.hit_prop(int(body.get_meta("prop")), at, 40.0, true)
			elif body.has_meta("part"):
				combat.hurt(body.get_meta("part"), 110.0 if s.big else (100.0 if from_player else 80.0), 60.0 if s.big else (55.0 if from_player else 30.0), hit.normal, dir, at, true, s.by)
		else:
			s.p += dir * step
			var ground := Gfx.height(s.p.x, s.p.z)
			if s.p.y < ground:
				at = Vector3(s.p.x, ground + 0.1, s.p.z)
		if at != Vector3.INF or s.t > (25.0 if s.big else 6.0):
			if at != Vector3.INF:
				_explode(s, at, from_player)
			continue
		_trail(s, dir, step, dt)
		keep.append(s)
	_shells = keep

func _explode(s: Shell, at: Vector3, from_player: bool) -> void:
	fx.boom(at, 1.7 if s.radius > 0.0 else (2.6 if s.big else 0.85))
	fx.scorch(at, 2.4 if s.big else 1.6)
	var radius := s.radius if s.radius > 0.0 else (11.0 if s.big else (4.5 if from_player else 5.0))
	if from_player and Progress.has("fY"):
		radius *= 1.25                     # 彈幕支援：座機所有曲射彈、火箭、飛彈的爆風半徑
	var damage := s.damage if s.damage > 0.0 else (75.0 if s.big else (55.0 if from_player else 40.0))
	var targets: Array[Unit] = combat.units.duplicate() if from_player else ([combat.player] as Array[Unit])
	for u in targets:
		if is_instance_valid(u) and u.alive and u.pos.distance_to(at) < 16.0:
			combat.splash(u, at, radius, damage)

func _trail(s: Shell, dir: Vector3, step: float, dt: float) -> void:
	if s.big:                      # 砲彈：發光彈體，下墜時轉紅
		var b := fx.dot(s.p, s.v, 0.24, Color(1, 0.55, 0.3) if s.v.y < 0.0 else Color(1, 0.85, 0.5), 0.05, 2)
		b.stretch = 5.0
		return
	var head := fx.dot(s.p, s.v * -0.25, 0.2, Color(1, 0.8, 0.4), dt * 1.01, 2)
	head.stretch = 4.0
	head.fade = false
	fx.dot(s.p - dir * 0.4, Vector3.ZERO, randf_range(0.3, 0.45), Color(1, 0.6, 0.2), 0.07, 3)
	for j in 2:
		var q := fx.dot(s.p - dir * step * (j + 0.5) / 2.0, Vector3(randf_range(-0.3, 0.3) + 0.2, randf_range(0, 0.4), randf_range(-0.3, 0.3)), randf_range(0.28, 0.42), Color(0.74, 0.72, 0.67, 0.7), randf_range(1.4, 2.2))
		q.grow = 2.6; q.drag = 0.6
