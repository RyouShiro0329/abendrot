class_name Shots
extends Node
## 直射彈（主砲、機砲）：每幀沿彈道往前掃一段，打到單位的部位、場景物件或地面就結束。
## 砲彈會下墜（Arsenal.GRAVITY）：每幀速度的垂直分量往下加一點，所以彈道是一條低伸的弧線，命中時的方向也略為朝下。

class Shot:
	var by: Unit
	var src := ""                # 誰打的（數據報告用）：座機的武器名稱或敵方單位的名稱
	var p: Vector3
	var d: Vector3               # 現在的飛行方向
	var speed: float             # 現在的速率
	var pen: float
	var dmg: float
	var he := 0.0                # 高爆彈的爆風傷害（0＝沒有）
	var big := false
	var tier := 0                # 口徑等級（fx/gunfire.gd），決定砲口、曳光、落地特效長什麼樣
	var t := 0.0
	var life := 1.6               # 飛多久沒打到東西就消失
	var he_radius := 3.0
	var exclude: Array[RID] = []

var combat: Combat
var fx: Fx
var world: Node3D                # 用它取得物理空間
var _shots: Array[Shot] = []

## 開一槍（砲口特效一起放；show＝false 不放，噴火器用）。spread＝散布（方向上加的亂數幅度）。sight＝false：火控算好仰角，打得到 to（鎖定射擊、敵方）；
## sight＝true：歸零直瞄，to 只是視線對到的點，比歸零距離遠就會偏低（自由瞄準、瞄準鏡）
func fire(by: Unit, from: Vector3, to: Vector3, spread: float, speed: float, pen: float, dmg: float, big := false, he := 0.0, life := 1.6, he_radius := 3.0, sight := false, show := true) -> void:
	var d := Arsenal.zeroed(to - from, speed) if sight else Arsenal.launch(from, to, speed)
	d = (d + Vector3(randf_range(-spread, spread), randf_range(-spread, spread), randf_range(-spread, spread))).normalized()
	var s := Shot.new()
	s.tier = Gunfire.tier(dmg, big)
	if show:
		Gunfire.fire(fx, from, d, s.tier)
	s.by = by; s.p = from; s.d = d; s.speed = speed; s.pen = pen; s.dmg = dmg; s.big = big; s.he = he; s.life = life; s.he_radius = he_radius
	s.src = BattleStats.name_of(by) if by == null or not by.is_player else ("主砲" if big else "旋轉機砲")
	if by and by.is_player:
		combat.stats.fired(s.src)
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
		combat.map.ensure_line(s.p, s.p + s.d * GameMap.LOOK_AHEAD)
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
		var live := part.unit.alive
		combat.hurt(part, s.pen, s.dmg, n, s.d, at, s.big, s.by, s.src, s.he > 0.0)
		if live and s.by and s.by.is_player:
			combat.stats.landed(s.src, combat.last_result)
		if s.he > 0.0:
			combat.splash(part.unit, at, s.he_radius, s.he, part, s.src)
			Impact.shell(fx, at, s.tier)
	elif body.has_meta("prop"):
		combat.hit_prop(int(body.get_meta("prop")), at, s.dmg, s.big)

func _ground(s: Shot) -> void:
	Gunfire.ground(fx, s.p, s.d, s.tier)

func _tracer(s: Shot, step: float, dt: float) -> void:
	Gunfire.trace(fx, s.p, s.d, step, dt, s.tier, s.he > 0.0)
