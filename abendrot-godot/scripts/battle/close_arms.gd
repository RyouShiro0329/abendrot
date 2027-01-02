class_name CloseArms
extends RefCounted
## 座機的近距離重火力組（主人 2027-01-02 挑的第一批新武器）：霰彈砲 sct、噴火器 flm、打樁機 pil。數值在 arsenal.gd 的 CLOSE。
## 三種都只有貼近才有用，各做一件主砲和機砲做不到的事：
##   霰彈砲  一發九顆鋼珠散開，打輕型的和重型的側面、背後；轉輪六發，打空要重裝，停火一下會自己補
##   噴火器  按住就噴，不看裝甲厚薄，還會繼續燒；混凝土燒不動。油瓶被打到停擺會燒到自己
##   打樁機  走到貼身才打得到，幾乎什麼都打得穿，打混凝土加倍；搆不到就不會打，不浪費樁
## 由 player_control.gd 每幀呼叫 step()；背部的多管火箭在 player_control.gd 的 _back。

const IDLE := 1.5                # 霰彈砲停火幾秒後開始補轉輪
const LEAK := 0.3                # 油瓶被打穿漏掉幾成燃料
const UNLIT := 0.4               # 噴火器停了這麼久才算熄掉，再噴會先聽到點著的那一下
const SELF := 6.0                # 自己身上著火，車體每秒扣多少

var pilot: PlayerControl
var unit: Unit
var combat: Combat
var _lit := {}                   # 身上還在燒的單位 → 剩幾秒
var _tell := {}                  # 單位 → 還沒跳出來的傷害
var _tell_wait := 0.0
var _jet := {}                   # 哪一隻手臂 → 火焰已經噴出去幾公尺
var _roar := 0.0                 # 噴火聲的下一段幾時接
var _stone := 0.0

static func has(kind: String) -> bool:
	return Arsenal.CLOSE.has(kind)

func setup(p: PlayerControl) -> void:
	pilot = p
	unit = p.unit
	combat = p.combat
	combat.stalled.connect(_on_stalled)

func step(s: PlayerControl.Slot, on: bool, ready: bool, aim: Vector3, dt: float) -> void:
	match s.kind:
		"sct": _shotgun(s, on, ready, aim, dt)
		"flm": _flame(s, on, ready, aim, dt)
		"pil": _pile(s, on, ready, aim, dt)

## 這隻手臂裝填慢幾倍：手臂吃力、受損
static func _slow(s: PlayerControl.Slot) -> float:
	return (1.15 if s.heavy else 1.0) * float(Repair.RELOAD[Repair.level(s.part)])

# ───────────── 霰彈砲 ─────────────

## 轉輪還缺幾發
static func lacking(s: PlayerControl.Slot) -> int:
	return maxi(0, mini(int(Arsenal.CLOSE.sct.drum), s.ammo) - s.drum)

## 按了「裝彈」：不等停火，馬上開始一格一格補（再開火就停）
func reload(s: PlayerControl.Slot) -> void:
	s.idle = maxf(s.idle, IDLE)

func _shotgun(s: PlayerControl.Slot, on: bool, ready: bool, aim: Vector3, dt: float) -> void:
	var w: Dictionary = Arsenal.CLOSE.sct
	s.cooldown -= dt
	s.idle += dt
	s.recoil *= exp(-dt * 7.0)
	if s.barrel:
		s.barrel.position.z = -s.recoil * 0.32
	if s.rotor and s.spin > 0.0:             # 轉輪一格一格轉：每打一發、每補一發轉六十度
		var turn := minf(s.spin, dt * 7.0)
		s.spin -= turn
		s.rotor.rotation.z += turn
	if not pilot.usable(s) or s.muzzle == null:
		return
	if s.drum <= 0 and s.ammo > 0:                            # 打空了：一格一格裝滿才能再打
		if s.idle > float(w.load) * _slow(s):
			s.idle -= float(w.load) * _slow(s)
			s.spin += TAU / 6.0
			Sound.i.play("breech", 0.16)
		if s.cooldown <= 0.0:
			s.drum = mini(int(w.drum), s.ammo)
	elif lacking(s) > 0 and s.drum > 0 and s.idle > IDLE:
		s.idle -= float(w.load) * _slow(s)
		s.drum += 1
		s.spin += TAU / 6.0
		Sound.i.play("breech", 0.16)
	if not (on and ready and s.cooldown <= 0.0 and s.drum > 0 and s.ammo > 0):
		return
	s.want = 0.0
	s.idle = 0.0
	s.ammo -= 1
	s.drum -= 1
	s.spin += TAU / 6.0
	s.cooldown = (float(w.cd) if s.drum > 0 else float(w.load) * int(w.drum)) * _slow(s)
	s.reload = s.cooldown
	var m := s.muzzle.global_position
	var v := Shots.Volley.new()
	v.left = int(w.pellets)
	for i in int(w.pellets):
		var p := pilot.shots.fire(unit, m, aim, pilot._spread(s, aim), float(w.v), float(w.pen), float(w.dmg), false, 0.0, float(w.far) / float(w.v), 3.0, pilot.rig.free, false, str(w.name))
		p.near = float(w.near)
		p.volley = v
	Gunfire.fire(pilot.fx, m, (aim - m).normalized(), Gunfire.LIGHT)
	pilot.bloom = minf(3.4, pilot.bloom + 0.6)
	pilot._noise(3.0)
	Sound.i.shotgun(m)
	s.recoil = 1.0
	unit.recoil = 0.6
	pilot.rig.shake = maxf(pilot.rig.shake, 0.24)
	pilot._eject(s, Vector3(0.13, 0.13, 0.3), Color(0.72, 0.2, 0.14))

# ───────────── 噴火器 ─────────────

## 按住就噴：火焰以每秒 v 公尺往前伸，碰到東西就停在那裡；火頭周圍 wide 公尺內的部位都會燒到
func _flame(s: PlayerControl.Slot, on: bool, ready: bool, aim: Vector3, dt: float) -> void:
	var w: Dictionary = Arsenal.CLOSE.flm
	s.cooldown -= dt
	var live := pilot.usable(s) and s.muzzle != null
	if live and s.ammo > 0 and randf() < dt * 14.0:          # 噴口的點火火苗
		pilot.fx.fire(s.muzzle.global_position, 0.13)
	if not (live and s.ammo > 0 and on and ready):
		_jet[s.arm] = 0.0
		return
	var m := s.muzzle.global_position
	var dir := (aim - m).normalized()
	var hit := _probe(m, dir, float(w.rng))
	var end: float = hit.far
	var jet := minf(end, float(_jet.get(s.arm, 0.0)) + float(w.v) * dt)
	_jet[s.arm] = jet
	stream(pilot.fx, m, dir, jet, jet >= end and end < float(w.rng), dt)
	if s.cooldown > 0.0:
		return
	s.cooldown = maxf(s.cooldown, -dt) + float(w.cd) * float(Repair.RATE[Repair.level(s.part)])
	s.ammo -= 1
	pilot._noise(1.5)
	pilot.rig.shake = maxf(pilot.rig.shake, 0.04)
	pilot.fx.light(m + dir * 2.0, 2.2)
	if combat.clock >= _roar:
		Sound.i.burner(m, combat.clock - _roar > UNLIT)
		_roar = combat.clock + 0.2
	if jet >= end:
		_burn(hit, m + dir * end, dir)

## 沿著 dir 找第一個擋住的東西（單位、場景物件、地面）：{far 幾公尺, part, prop}
func _probe(m: Vector3, dir: Vector3, reach: float) -> Dictionary:
	combat.map.ensure_line(m, m + dir * reach)
	var out := {"far": reach, "part": null, "prop": -1, "normal": -dir}
	var ray := unit.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(m, m + dir * reach, Gfx.HIT_UNIT | Gfx.HIT_PROP, unit.hit_rids))
	if not ray.is_empty():
		out.far = m.distance_to(ray.position)
		out.normal = ray.normal
		var body: Object = ray.collider
		if body.has_meta("part"):
			out.part = body.get_meta("part")
		elif body.has_meta("prop"):
			out.prop = int(body.get_meta("prop"))
	var t := 1.0
	while t < float(out.far):
		var q := m + dir * t
		if q.y < Gfx.bottom(q.x, q.z):
			return {"far": t, "part": null, "prop": -1, "normal": Vector3.UP}
		t += 1.0
	return out

## 火舌：噴口是又細又亮的一道，越遠越粗越紅，末端翻捲往上；打在東西上往四周潑開。百科的示範也用這一份
static func stream(fx: Fx, m: Vector3, dir: Vector3, far: float, splash: bool, dt: float) -> void:
	for i in 2 + int(randf() < 0.5):               # 噴口前兩公尺：每一幀都有，火才是從管口接出來的
		var t := randf() * minf(1.0, 2.5 / maxf(far, 0.1))
		fx.dot(m + dir * far * t, dir * 7.0, lerpf(0.26, 0.5, randf()), Color(1, 0.8, 0.4), randf_range(0.08, 0.16), 3).grow = 1.0
	var n := 320.0 * dt * clampf(far / 18.0, 0.35, 1.3)
	for i in int(n) + int(randf() < n - floorf(n)):
		var t := lerpf(randf(), sqrt(randf()), 0.45)     # 遠的那一頭火比較多
		var q := m + dir * far * t + Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * t * 0.55
		q.y += sin(PI * t) * far * 0.03
		var d := fx.dot(q, dir * lerpf(9.0, 6.0, t) + Vector3(randf_range(-0.8, 0.8), randf_range(0.2, 2.2) * t, randf_range(-0.8, 0.8)), lerpf(0.28, 1.7, t) * randf_range(0.7, 1.2), Color(1, lerpf(0.78, 0.4, t * randf_range(0.7, 1.0)), lerpf(0.34, 0.06, t)), randf_range(0.16, 0.38), 3)
		d.grow = 0.9
		d.drag = 2.5
	var e := m + dir * far
	if splash:
		for i in 2:
			var a := randf() * TAU
			var d := fx.dot(e + Vector3(cos(a), randf_range(-0.2, 0.6), sin(a)) * 0.6 - dir * 0.5, Vector3(cos(a) * 4.5, randf_range(1.0, 3.5), sin(a) * 4.5), randf_range(0.9, 1.6), Color(1, 0.48, 0.1), randf_range(0.25, 0.5), 3)
			d.grow = 0.5
			d.drag = 3.0
		if randf() < dt * 7.0:
			fx.smoke(e + Vector3(0, 1.6, 0), 1, 1.0, Color(0.24, 0.21, 0.18), 1.8, 1.4)

func _burn(hit: Dictionary, at: Vector3, dir: Vector3) -> void:
	var w: Dictionary = Arsenal.CLOSE.flm
	var main: Part = hit.part
	if int(hit.prop) >= 0 and randf() < 0.34:                # 樹籬、木箱、油桶：三份燃料算一次，才不會每一下都噴塵土
		combat.hit_prop(int(hit.prop), at, float(w.dmg) * 3.0, false, false, dir)
	for u: Unit in combat.units.duplicate():
		if not is_instance_valid(u) or not u.alive or u.pos.distance_to(at) > 14.0:
			continue
		var got := 0.0
		for k: String in u.parts.keys():
			var p: Part = u.parts[k]
			if not p.alive or not u.alive:
				continue
			if p == main:
				got += combat.scorch(p, float(w.dmg), str(w.name))
			elif p.center().distance_to(at) < float(w.wide):
				got += combat.scorch(p, float(w.dmg) * 0.4, str(w.name))
		if got > 0.0:
			_lit[u] = float(w.after)
			_tell[u] = float(_tell.get(u, 0.0)) + got
			if main and main.unit == u:
				combat.last_hit = {unit = u, text = "燃燒", style = "o", at = combat.clock, pos = at}
		elif main and main.unit == u and Pierce.masonry(main) and combat.clock > _stone:
			_stone = combat.clock + 3.0
			combat.noted.emit(at, "燒不動混凝土　燒射口或砲", "g")

## 每幀一次：燒著的單位繼續掉耐久，傷害每半秒合起來跳一次
func tick(dt: float) -> void:
	for u: Variant in _lit.keys():
		if not is_instance_valid(u) or not u.alive:
			_lit.erase(u)
			_tell.erase(u)
			continue
		_lit[u] = float(_lit[u]) - dt
		var hull: Part = u.hull()
		if u == unit:
			var d := SELF * dt
			combat.stats.took("油瓶起火", d)
			hull.hp -= d
			combat.player_hit_time = combat.clock
			if hull.hp <= 0.0:
				combat.break_part(hull, Vector3.UP)
		elif float(_lit[u]) < float(Arsenal.CLOSE.flm.after) - 0.3:      # 火焰已經移開：餘火
			_tell[u] = float(_tell.get(u, 0.0)) + combat.scorch(hull, float(Arsenal.CLOSE.flm.burn) * dt, str(Arsenal.CLOSE.flm.name))
		if randf() < dt * 16.0:
			pilot.fx.fire(hull.center() + Vector3(randf_range(-1.2, 1.2), randf_range(-0.2, 0.9), randf_range(-1.2, 1.2)), 0.7)
		if float(_lit[u]) <= 0.0:
			_lit.erase(u)
	_tell_wait -= dt
	if _tell_wait > 0.0:
		return
	_tell_wait = 0.5
	for u: Variant in _tell.keys():
		if is_instance_valid(u) and float(_tell[u]) >= 1.0:
			combat.noted.emit(u.hull().center() + Vector3(0, 1, 0), "燃燒 -%d" % roundi(_tell[u]), "o")
	_tell.clear()

## 這台身上還在燒嗎
func burning(u: Unit) -> bool:
	return _lit.has(u)

## 油瓶（噴火器那隻手臂）被打到停擺：漏掉一部分燃料，燒到自己
func _on_stalled(p: Part) -> void:
	for s in pilot.slots:
		if s.part == p and s.kind == "flm" and s.ammo > 0:
			s.ammo = roundi(s.ammo * (1.0 - LEAK))
			_lit[unit] = float(Arsenal.CLOSE.flm.after)
			pilot.fx.boom(p.center(), 0.5)
			combat.announced.emit("油瓶被打穿　起火")

# ───────────── 打樁機 ─────────────

## 從手臂的根部往瞄準點找（貼得很近時砲口已經頂進對方身體裡，從砲口找會找不到）
func contact(s: PlayerControl.Slot, aim: Vector3) -> Dictionary:
	if s.muzzle == null or s.barrel == null:
		return {"far": INF, "part": null, "prop": -1, "normal": Vector3.UP}
	var root := s.barrel.to_global(Vector3(s.muzzle.position.x, s.muzzle.position.y, 0.0))
	var dir := (aim - root).normalized()
	var reach := root.distance_to(s.muzzle.global_position) + float(Arsenal.CLOSE.pil.rng)
	var hit := _probe(root, dir, reach)
	hit["at"] = root + dir * float(hit.far)
	hit["dir"] = dir
	return hit

func _pile(s: PlayerControl.Slot, on: bool, ready: bool, aim: Vector3, dt: float) -> void:
	var w: Dictionary = Arsenal.CLOSE.pil
	s.cooldown -= dt
	s.spin = maxf(0.0, s.spin - dt)          # 鋼樁：一瞬間打出去，停一下再慢慢收回來
	if s.barrel:
		s.barrel.position.z = minf(1.0, s.spin / 0.8) * 1.15
	if not (pilot.usable(s) and s.ammo > 0 and on and ready and s.cooldown <= 0.0 and s.muzzle):
		return
	s.want = 0.0
	var hit := contact(s, aim)
	if hit.part == null and int(hit.prop) < 0:
		if s.idle <= 0.0:
			combat.noted.emit(unit.pos + Vector3(0, 4, 0), "搆不到　砲口前 %d 公尺內才打得到" % int(w.rng), "g")
		s.idle = 1.0
		return
	s.ammo -= 1
	s.cooldown = float(w.cd) * _slow(s)
	s.reload = s.cooldown
	s.spin = 1.1
	var at: Vector3 = hit.at
	var dir: Vector3 = hit.dir
	var m := s.muzzle.global_position
	combat.stats.fired(str(w.name))
	Gunfire.fire(pilot.fx, m - dir * 1.4, dir, Gunfire.LIGHT)
	if hit.part:
		var p: Part = hit.part
		var live := p.unit.alive
		var had := maxf(0.0, p.hp)
		combat.hurt(p, float(w.pen), float(w.dmg) * (float(w.wall) if Pierce.masonry(p) else 1.0), -dir, dir, at, true, true, str(w.name), true)
		if live:
			combat.stats.landed(str(w.name), combat.last_result)
			var over := float(w.dmg) - had               # 頂到的是砲管、履帶這類小零件：樁穿過去，剩下的力道落在車體上
			var hull := p.unit.hull()
			if not p.main and not p.alive and p.unit.alive and over > 20.0:
				combat.hurt(hull, float(w.pen), over * (float(w.wall) if Pierce.masonry(hull) else 1.0), -dir, dir, at + dir, true, true, str(w.name), true)
			p.unit.recoil = maxf(p.unit.recoil, 1.2)          # 被頂得晃一下
	else:
		combat.hit_prop(int(hit.prop), at, float(w.dmg), true, false, dir)
	pilot.fx.sparks(at, 18, -dir, 11.0)
	pilot.fx.jolt(at, 0.35, 25.0)
	pilot._noise(3.0)
	Sound.i.ram(m)
	unit.vel += Vector3(dir.x, 0, dir.z).normalized() * float(w.lunge)      # 往前踏一步，讓鋼樁真的頂到
	pilot.rig.shake = maxf(pilot.rig.shake, 0.45)
	pilot._eject(s, Vector3(0.14, 0.14, 0.3), Color(0.85, 0.66, 0.3))
