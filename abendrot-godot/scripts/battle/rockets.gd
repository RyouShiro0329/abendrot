class_name Rockets
extends Node
## 曲射彈（迫擊砲、火箭砲、海岸砲、重砲）：拋物線飛行，落地爆炸，爆風波及半徑內的目標。照舊版。

class Shell:
	var by: Unit                 # 誰射的。落地時那台可能已經離開戰場被刪掉，所以只看 mine 與 src，不要再讀它
	var mine := false            # 座機射的
	var src := ""                # 誰打的（數據報告用）：座機的武器名稱、敵方單位或砲兵陣地的名稱
	var landed := false          # 直接打中還能動的敵人
	var p: Vector3
	var v: Vector3
	var t := 0.0
	var life := 6.0              # 保險：飛這麼久還沒落地就收掉。照拋物線算出飛行時間再加寬，射程多遠都飛得到
	var big := false             # 大口徑砲彈（沒有尾焰，落地爆炸較大）
	var radius := 0.0            # 爆風半徑（0＝用預設）
	var damage := 0.0            # 爆風傷害（0＝用預設）
	var home: Part               # 追蹤的部位（沒有＝照拋物線飛）
	var fall := 9.8              # 每秒往下掉多快。大多是 9.8；照砲管方向打的曲射砲每發不同，見 lob()
	var bomb: FallingBomb        # 飛機丟下來的炸彈：畫模型，沒有尾焰與曳光（null＝不是炸彈）
	var whistled := false        # 落下前的呼嘯聲播過了沒
	var mark := Vector3.INF      # 座機自己打的曲射砲：落點在地上閃紅光，看得到會打在哪
	var exclude: Array[RID] = []

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE and is_instance_valid(bomb):      # 落地了、戰場收掉了：模型跟著不見
			bomb.queue_free()

var combat: Combat
var fx: Fx
var world: Node3D
var _shells: Array[Shell] = []

## 發射。theta＝仰角（弧度），越大彈道越高。src＝數據報告上的名稱，沒給就用發射單位的名稱
func launch(by: Unit, from: Vector3, to: Vector3, theta := 0.55, big := false, radius := 0.0, damage := 0.0, home: Part = null, src := "") -> Shell:
	var dx := to.x - from.x
	var dz := to.z - from.z
	var d := maxf(Vector2(dx, dz).length(), 0.01)
	var speed := sqrt(9.8 * maxf(d, 6.0) / sin(2.0 * theta))
	var s := Shell.new()
	s.by = by
	s.mine = by != null and by.is_player
	s.p = from
	s.v = Vector3(dx / d * cos(theta) * speed, sin(theta) * speed + (to.y - from.y) / maxf(0.5, d / speed), dz / d * cos(theta) * speed)
	s.life = maxf(25.0 if big else 6.0, 0.0 if home else 1.5 * d / (cos(theta) * speed) + 4.0)
	s.big = big
	s.radius = radius
	s.damage = damage
	s.home = home
	s.src = src if src != "" else BattleStats.name_of(by)
	if s.mine:
		combat.stats.fired(s.src)
	if by:
		s.exclude = by.hit_rids.duplicate()
	if big and s.mine:
		s.mark = to
	_shells.append(s)
	if big:
		return s
	Sound.i.missile(from)
	Gunfire.rocket(fx, from, s.v.normalized())
	return s

## 敵方的曲射砲：砲彈從砲口 from 沿著砲管的方向 dir 飛出去，time 秒後落在 to（要在砲管的方位上，見 units/gun_lay.gd 的 fall）。
## 方向、落點、飛行時間都定了，剩下能配合的只有「掉得多快」，所以每一發的 fall 不一樣。目標比砲管指的還高、打不到時回傳 null。
func lob(by: Unit, from: Vector3, dir: Vector3, to: Vector3, time: float, big: bool, radius: float, damage: float, src := "") -> Shell:
	var way := Vector2(dir.x, dir.z)
	var d := Vector2(to.x - from.x, to.z - from.z).length()
	var rise := d * dir.y / maxf(way.length(), 0.01)      # 不往下掉的話，飛到落點時有多高
	var fall := 2.0 * (rise - (to.y - from.y)) / (time * time)
	if fall < 1.0:
		return null
	var s := Shell.new()
	s.by = by
	s.p = from
	s.v = Vector3(way.x, 0, way.y).normalized() * d / time + Vector3(0, rise / time, 0)
	s.fall = fall
	s.life = maxf(25.0 if big else 6.0, 1.5 * time + 4.0)
	s.big = big
	s.radius = radius
	s.damage = damage
	s.src = src if src != "" else BattleStats.name_of(by)
	s.exclude = by.hit_rids.duplicate()
	_shells.append(s)
	if not big:
		Sound.i.missile(from)
		Gunfire.rocket(fx, from, dir)
	return s

## 照拋物線算，還有幾秒落地
static func _left(s: Shell) -> float:
	return (s.v.y + sqrt(s.v.y * s.v.y + 2.0 * s.fall * maxf(0.0, s.p.y - Gfx.height(s.p.x, s.p.z)))) / s.fall

## 這一發還在飛嗎
func flying(s: Shell) -> bool:
	return _shells.has(s)

## 這一發已經打中東西了，收掉（登陸艇在海上沒有擋彈外形，由 battle/craft_run.gd 判斷）
func spend(s: Shell) -> void:
	_shells.erase(s)

func _process(dt: float) -> void:
	if _shells.is_empty():
		return
	var space := world.get_world_3d().direct_space_state
	var keep: Array[Shell] = []
	for s in _shells:
		s.t += dt
		if s.home and not is_instance_valid(s.home.unit):          # 追的那一台離開戰場了：照慣性飛下去
			s.home = null
		if s.home and not s.home.alive and s.home.unit.alive:      # 追蹤的部位半路上被打掉了：改追本體，不要還往壞掉的地方飛
			s.home = s.home.unit.hull()
		if s.home and s.t > 0.35 and s.home.alive and s.home.unit.alive:   # 飛彈：發射 0.35 秒後轉向追蹤鎖定的部位
			var want := (s.home.aim_point() - s.p).normalized() * maxf(34.0, s.v.length())
			s.v = s.v.lerp(want, minf(1.0, dt * 3.2))
		else:
			s.v.y -= s.fall * dt
		var step := s.v.length() * dt
		var dir := s.v.normalized()
		# 大口徑砲彈、敵方火箭快落到座機附近（60 公尺內）時有呼嘯聲，落地那一刻剛好收尾
		var pl := combat.player
		if (s.big or not s.mine and s.home == null) and not s.whistled and s.v.y < 0.0 and pl and Vector2(s.p.x - pl.pos.x, s.p.z - pl.pos.z).length() < 60.0 and _left(s) < Sound.FALLING:
			s.whistled = true
			if s.big:
				Sound.i.whistle()
			else:
				Sound.i.rocket_fall(s.p)
		if s.p.y - Gfx.height(s.p.x, s.p.z) < 30.0:      # 飛得比樹還高的時候不用管底下有什麼
			combat.map.ensure_line(s.p, s.p + dir * GameMap.LOOK_AHEAD)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(s.p, s.p + dir * step, Gfx.HIT_UNIT | Gfx.HIT_PROP, s.exclude))
		var at := Vector3.INF
		var from_player := s.mine
		if not hit.is_empty():
			at = hit.position
			var body: Object = hit.collider
			if body.has_meta("prop"):
				combat.hit_prop(int(body.get_meta("prop")), at, 40.0, true, false, dir)
			elif body.has_meta("part"):
				var part: Part = body.get_meta("part")
				s.landed = part.unit.alive and not part.unit.is_player
				combat.hurt(part, 110.0 if s.big else (100.0 if from_player else 80.0), 60.0 if s.big else (55.0 if from_player else 30.0), hit.normal, dir, at, true, from_player, s.src, true)
		else:
			s.p += dir * step
			var ground := Gfx.bottom(s.p.x, s.p.z)
			if s.p.y < ground:
				at = Vector3(s.p.x, ground + 0.1, s.p.z)
		if at != Vector3.INF or s.t > s.life:
			if at != Vector3.INF:
				_explode(s, at, from_player)
			continue
		_trail(s, dir, step, dt)
		if s.mark != Vector3.INF and randf() < dt * 30.0:
			fx.dot(s.mark + Vector3(0, 0.3, 0), Vector3.ZERO, 1.1, Color(1, 0.25, 0.15), 0.07, 1).fade = false
		keep.append(s)
	_shells = keep

func _explode(s: Shell, at: Vector3, from_player: bool) -> void:
	var radius := s.radius if s.radius > 0.0 else (11.0 if s.big else (4.5 if from_player else 5.0))
	if from_player and Progress.has("fY"):
		radius *= 1.25                     # 彈幕支援：座機所有曲射彈、火箭、飛彈的爆風半徑
	Impact.blast(fx, at, radius, not s.big)
	var damage := s.damage if s.damage > 0.0 else (75.0 if s.big else (55.0 if from_player else 40.0))
	var targets: Array[Unit] = combat.units.duplicate() if from_player else ([combat.player] as Array[Unit])
	for u in targets:
		if is_instance_valid(u) and u.alive and u.pos.distance_to(at) < 16.0:
			s.landed = combat.splash(u, at, radius, damage, null, s.src) > 0.0 or s.landed
	if not from_player:
		combat.blast_allies(at, radius, damage)
	if from_player and s.landed:
		combat.stats.landed(s.src)

func _trail(s: Shell, dir: Vector3, step: float, dt: float) -> void:
	if is_instance_valid(s.bomb):
		s.bomb.fly(s.p, s.v, dt)
	elif s.big:
		Gunfire.shell_trail(fx, s.p, s.v, step, clampf(0.12 + s.radius * 0.035, 0.26, 0.7))      # 爆風越大的砲彈越粗
	else:
		Gunfire.rocket_trail(fx, s.p, dir, step, dt)
