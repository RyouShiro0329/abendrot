class_name Shots
extends Node
## 直射彈（主砲、機砲）：每幀沿彈道往前掃一段，打到單位的部位、場景物件或地面就結束。
## 砲彈會下墜（Arsenal.GRAVITY）：每幀速度的垂直分量往下加一點，所以彈道是一條低伸的弧線，命中時的方向也略為朝下。

class Shot:
	var by: Unit
	var p: Vector3
	var d: Vector3               # 現在的飛行方向
	var speed: float             # 現在的速率
	var pen: float
	var dmg: float
	var he := 0.0                # 高爆彈的爆風傷害（0＝沒有）
	var big := false
	var t := 0.0
	var life := 1.6               # 飛多久沒打到東西就消失
	var he_radius := 3.0
	var exclude: Array[RID] = []

var combat: Combat
var fx: Fx
var world: Node3D                # 用它取得物理空間
var _shots: Array[Shot] = []

## 開一槍。spread＝散布（方向上加的亂數幅度）。sight＝false：火控算好仰角，打得到 to（鎖定射擊、敵方）；
## sight＝true：歸零直瞄，to 只是視線對到的點，比歸零距離遠就會偏低（自由瞄準、瞄準鏡）
func fire(by: Unit, from: Vector3, to: Vector3, spread: float, speed: float, pen: float, dmg: float, big := false, he := 0.0, life := 1.6, he_radius := 3.0, sight := false) -> void:
	var d := Arsenal.zeroed(to - from, speed) if sight else Arsenal.launch(from, to, speed)
	d = (d + Vector3(randf_range(-spread, spread), randf_range(-spread, spread), randf_range(-spread, spread))).normalized()
	fx.muzzle(from, d, big)
	var s := Shot.new()
	s.by = by; s.p = from; s.d = d; s.speed = speed; s.pen = pen; s.dmg = dmg; s.big = big; s.he = he; s.life = life; s.he_radius = he_radius
	if by:
		s.exclude = by.hit_rids.duplicate()
	_shots.append(s)

func _process(dt: float) -> void:
	if _shots.is_empty():
		return
	var space := world.get_world_3d().direct_space_state
	var keep: Array[Shot] = []
	for s in _shots:
		var step := s.speed * dt
		var q := PhysicsRayQueryParameters3D.create(s.p, s.p + s.d * step, Gfx.HIT_UNIT | Gfx.HIT_PROP, s.exclude)
		var hit := space.intersect_ray(q)
		s.t += dt
		var dead := s.t > s.life
		if not hit.is_empty():
			dead = true
			_impact(s, hit)
		else:
			s.p += s.d * step
			var v := s.d * s.speed + Vector3(0, -Arsenal.GRAVITY * dt, 0)      # 下墜
			s.speed = v.length()
			s.d = v / s.speed
			var ground := Gfx.height(s.p.x, s.p.z)
			if s.p.y < ground:
				dead = true
				s.p.y = ground + 0.1
				_ground(s)
			_tracer(s, step, dt)
		if not dead:
			keep.append(s)
	_shots = keep

func _impact(s: Shot, hit: Dictionary) -> void:
	var at: Vector3 = hit.position
	var n: Vector3 = hit.normal
	var body: Object = hit.collider
	if body.has_meta("part"):
		var part: Part = body.get_meta("part")
		fx.dot(at, Vector3.ZERO, 1.3 if s.big else 0.5, Color(1, 0.75, 0.35), 0.07, 1).fade = false
		combat.hurt(part, s.pen, s.dmg, n, s.d, at, s.big, s.by)
		if s.he > 0.0:
			combat.splash(part.unit, at, s.he_radius, s.he, part)
			fx.boom(at, 0.6)
	elif body.has_meta("prop"):
		combat.hit_prop(int(body.get_meta("prop")), at, s.dmg, s.big)

func _ground(s: Shot) -> void:
	fx.dust(s.p, 14 if s.big else 3, 1.2 if s.big else 0.5)
	if s.big:
		fx.scorch(s.p, 1.9)
		fx.splinter(s.p, 9, Color(0.55, 0.43, 0.3), 6.0, 0.2)
		fx.flash(s.p, 1.0, 1.6)
		for j in 8:
			var d := fx.dot(s.p, Vector3(randf_range(-1, 1) + s.d.x * 2.0, randf_range(5, 10), randf_range(-1, 1) + s.d.z * 2.0), randf_range(0.35, 0.6), Color(0.42, 0.35, 0.26, 0.85), randf_range(0.7, 1.2))
			d.grow = 2.0; d.drag = 2.4
	else:
		for j in 2:
			var d := fx.dot(s.p, Vector3(randf_range(-0.5, 0.5), randf_range(2, 4), randf_range(-0.5, 0.5)), 0.22, Color(0.5, 0.42, 0.32, 0.8), randf_range(0.3, 0.5))
			d.grow = 1.6; d.drag = 3.0

## 曳光：彈頭亮線、彈頭光點、後面拖一小段橘色尾巴
func _tracer(s: Shot, step: float, dt: float) -> void:
	var head := fx.dot(s.p, s.d, 0.28 if s.big else 0.1, Color(1, 0.74, 0.3), dt * 1.01, 2)
	head.stretch = 12.0 if s.big else 9.0
	head.fade = false
	fx.dot(s.p, Vector3.ZERO, 0.4 if s.big else 0.16, Color(1, 0.85, 0.5), dt * 1.01, 3).fade = false
	if s.big or randf() < 0.5:
		var tail := fx.dot(s.p - s.d * step * 0.5, s.d * 0.01, 0.14 if s.big else 0.06, Color(0.95, 0.45, 0.14, 0.9), 0.16 if s.big else 0.09, 2)
		tail.stretch = 16.0 if s.big else 14.0
	if s.big:
		fx.smoke(s.p, 1, 0.32, Color(0.78, 0.75, 0.68), 0.9, 0.15, 1.6, 0.6)
