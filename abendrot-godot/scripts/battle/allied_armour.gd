class_name AlliedArmour
extends Node
## 上岸支援的友軍戰車全部歸這裡管（一輛怎麼動在 battle/allied_tank.gd）：找路、挑目標、敵人什麼時候轉過來打它們。
## 敵人照舊先打座機。座機躲起來了、還在保護時間、或那門砲打不到座機的時候，才改打看得到的戰車：戰車替座機分擔火力，也會因此被打壞。
## 開場跟著來的那幾輛之後，後續波次的登陸艇也會載來補充（battle/beach_ambience.gd），同時在岸上的不超過 MOST 輛。

const MOST := 5                  # 岸上（含船上正要下來的）最多幾輛還能動的
const HULKS := 4                 # 殘骸留幾輛，太多就把最舊、離座機遠的收掉
const GUNS := ["r667", "c677", "h669", "tbr35", "pak40"]      # 會打戰車的砲
const MACHINE_GUNS := ["tbmg", "fmg"]            # 機槍也會掃，打不穿
const TARGETS := ["r667", "c677", "h669", "tbmg", "tbr35", "tbmo", "fmg", "pak40", "gw34"]      # 戰車挑哪些工事打
const PACE := 1.5                # 敵人打戰車比打座機慢幾倍：不會一上岸就被清光
const FLOOR := 0.45              # 戰車最多把工事的部位打到剩幾成：拆掉工事是座機的事（主人：傷害很低）
const MANY := 5                  # 一次看最近的幾座工事
const BACKS := [0.0, 10.0, 22.0]     # 挑停車位置時，從堤腳往後挪、往兩邊挪幾公尺
const ASIDES := [0.0, 9.0, -9.0, 18.0, -18.0]
const HIGH := [0.0, 0.8, 1.6, 2.4]      # 工事本體從中心往上看哪幾個高度：堤擋住下半截的時候，打露出來的上半截
const FAR := 90.0                # 敵人打多遠以內的戰車
const CORRIDOR := 26.0           # 找路的範圍：航道左右各多寬

var battle: Node
var tanks: Array[AlliedTank] = []
var hulks: Array[AlliedTank] = []
var landed := 0                  # 上岸幾輛、損失幾輛（測試與數據用）
var lost := 0

## 裝一輛到船上
func board(kit: String, boat: LandingCraft) -> AlliedTank:
	var t := AlliedTank.new(kit)
	t.battle = battle
	t.armour = self
	battle.view.world.add_child(t)
	t.board(boat)
	tanks.append(t)
	return t

## 還有沒有位子再來一輛
func room() -> bool:
	return tanks.size() < MOST

func _process(dt: float) -> void:
	for t: AlliedTank in tanks + hulks:
		var was := t.state
		t.step(dt)
		if was == "roll" and t.state == "drive":
			landed += 1

## 這輛沒了：還留著殘骸的記下來
func drop(t: AlliedTank) -> void:
	tanks.erase(t)
	lost += 1
	if not t.visible:
		t.queue_free()
		return
	hulks.append(t)
	if hulks.size() > HULKS:
		for old in hulks:
			if old.position.distance_to(battle.player.pos) > PixelView.FAR:      # 看不到的才收，不會在眼前消失
				hulks.erase(old)
				old.retire()
				break

# ---- 找路 ----

## 停在哪裡：堤腳附近、看得到工事的地方。先試正前方，再往兩邊、往後挪；都看不到就停在正前方
func post(t: AlliedTank, x: float) -> Vector2:
	var best := t.goal_near(x)
	for back: float in BACKS:
		for aside: float in ASIDES:
			var at := t.goal_near(x + aside) - Vector2(0, back)
			if tanks.any(func(o: AlliedTank) -> bool: return o != t and o.ashore() and Vector2(o.goal.x - at.x, o.goal.z - at.y).length() < 8.0) or not _fits(at):
				continue
			var from := Vector3(at.x, Gfx.height(at.x, at.y) + AlliedTank.EYE, at.y)
			if _near(at).any(func(u: Unit) -> bool: return sighted(t, from, u) != Vector3.INF):
				return at
	return best

func _fits(at: Vector2) -> bool:
	for i: int in battle.map.props_near(at.x, at.y):
		var p: Dictionary = battle.map.prop_info[i]
		if battle.map.props[i] and p.kind != "flat" and not soft(p) and Vector2(p.x - at.x, p.z - at.y).length() < float(p.get("reach", p.r)) + AlliedTank.WIDE:
			return false
	return true

## 輾得過去的：木樁、鐵絲網、灌木這些
func soft(p: Dictionary) -> bool:
	return p.has("seg") and p.kind != "solid" or p.kind != "solid" and float(p.r) <= 0.5 and p.has("hp") or p.kind in ["tree", "bush", "wire"]

## 從 a 開到 b，繞過打不穿的障礙物、殘骸、地雷。走不通就開到最近的地方
func route(a: Vector2, b: Vector2) -> PackedVector2Array:
	var grid := AStarGrid2D.new()
	var lo := Vector2i(floori(minf(a.x, b.x) - CORRIDOR), floori(minf(a.y, b.y) - 4.0))
	var hi := Vector2i(ceili(maxf(a.x, b.x) + CORRIDOR), ceili(maxf(a.y, b.y) + 6.0))
	grid.region = Rect2i(lo, hi - lo)
	grid.cell_size = Vector2.ONE
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var map: GameMap = battle.map
	var seen := {}
	for gx in range(lo.x, hi.x + 24, 24):
		for gz in range(lo.y, hi.y + 24, 24):
			for i in map.props_near(gx, gz, 2):
				if seen.has(i) or map.props[i] == null:
					continue
				seen[i] = true
				var p: Dictionary = map.prop_info[i]
				if p.kind == "flat" or soft(p) or p.has("tank") and p.tank.alive() and p.tank.speed > 0.1:
					continue
				_block(grid, Vector2(p.x, p.z), float(p.get("reach", p.r)) + AlliedTank.WIDE)
	for m: Array in MapGeo.mines:
		_block(grid, Vector2(m[0], m[1]), AlliedTank.WIDE + 0.6)
	for x in range(lo.x, hi.x):          # 海堤、陡坡
		for z in range(lo.y, hi.y):
			if absf(Gfx.height(x + 1.0, z) - Gfx.height(x - 1.0, z)) > 1.1 or absf(Gfx.height(x, z + 1.0) - Gfx.height(x, z - 1.0)) > 1.1:
				grid.set_point_solid(Vector2i(x, z))
	var from := Vector2i(a.round())
	var to := Vector2i(b.round())
	grid.set_point_solid(from, false)
	var out := PackedVector2Array()
	var way := grid.get_point_path(from, to, true)
	for i in way.size():                 # 直線上的點拿掉，車子才不會一格一格扭
		if i == 0 or i == way.size() - 1 or (way[i] - way[i - 1]).normalized().distance_to((way[i + 1] - way[i]).normalized()) > 0.05:
			out.append(way[i])
	if out.is_empty():
		out.append(a)
	return out

func _block(grid: AStarGrid2D, at: Vector2, r: float) -> void:
	for x in range(ceili(at.x - r), floori(at.x + r) + 1):
		for z in range(ceili(at.y - r), floori(at.y + r) + 1):
			var q := Vector2i(x, z)
			if grid.region.has_point(q) and Vector2(q).distance_to(at) < r:
				grid.set_point_solid(q)

## 前面有座機或別的戰車：停下來等
func in_the_way(t: AlliedTank) -> bool:
	var ahead := Vector3(sin(t.yaw), 0, cos(t.yaw))
	var others: Array[Vector3] = [battle.player.pos]
	for o in tanks:
		if o != t and o.ashore():
			others.append(o.position)
	for p in others:
		var d := p - t.position
		d.y = 0.0
		if d.dot(ahead) > 0.0 and d.length() < 7.0 and absf(d.cross(ahead).y) < 3.2:
			return true
	return false

# ---- 戰車打工事 ----

## 射程內最近的幾座工事，近的排前面
func _near(at: Vector2) -> Array[Unit]:
	var list: Array[Unit] = []
	for u: Unit in battle.combat.units:
		if u.alive and TARGETS.has(str(u.data.get("eid", ""))) and Vector2(u.pos.x - at.x, u.pos.z - at.y).length() < AlliedTank.REACH:
			list.append(u)
	list.sort_custom(func(a: Unit, b: Unit) -> bool: return Vector2(a.pos.x - at.x, a.pos.z - at.y).length_squared() < Vector2(b.pos.x - at.x, b.pos.z - at.y).length_squared())
	return list.slice(0, MANY)

## 從 from 看得到這座工事的哪裡：先看砲塔，再由低往高看工事本體。都被擋住就是 INF
func sighted(t: AlliedTank, from: Vector3, u: Unit) -> Vector3:
	var b: EnemyAI.Brain = battle.ai.brain(u)
	var spots: Array[Vector3] = []
	if b and b.turret:
		spots.append(b.turret.global_position)
	for up: float in HIGH:
		spots.append(u.hull().center() + Vector3(0, up, 0))
	for at in spots:
		if clear_shot(t, from, at, u):
			return at
	return Vector3.INF

## 挑最近、看得到的工事，順便決定瞄哪裡（t.mark）
func pick(t: AlliedTank) -> Unit:
	for u in _near(Vector2(t.position.x, t.position.z)):
		t.mark = sighted(t, t.eye(), u)
		if t.mark != Vector3.INF:
			return u
	return null

## 從 from 打得到 u 的 to 那一點：中間沒有地形、障礙物、座機、別的戰車，而且真的打在它身上
func clear_shot(t: AlliedTank, from: Vector3, to: Vector3, u: Unit) -> bool:
	for i in range(1, 24):
		var p := from.lerp(to, i / 24.0)
		if from.distance_to(p) > 2.0 and p.distance_to(to) > 3.5 and p.y < Gfx.height(p.x, p.z) + 0.15:
			return false
	battle.map.ensure_line(from, to)
	to += (to - from).normalized() * 2.0
	var hit: Dictionary = battle.view.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Gfx.HIT_UNIT | Gfx.HIT_PROP, t.rids))
	return not hit.is_empty() and hit.collider.has_meta("part") and (hit.collider.get_meta("part") as Part).unit == u

## 戰車的砲彈打中一個部位：有火花、有聲音、扣一點點血，但不會打壞（battle/shots.gd 呼叫）
func struck(t: AlliedTank, p: Part, at: Vector3, n: Vector3) -> void:
	if p.unit.is_player:                 # 射線查過才開火，這是飛到一半自己走進來的：只有火花，不扣血
		return
	t.hits += 1
	Impact.stopped(battle.fx, at, n, Gunfire.LIGHT, Color(0.6, 0.58, 0.52), Pierce.masonry(p))
	Sound.i.stopped(at, Gunfire.LIGHT, Pierce.masonry(p))
	if not p.unit.alive or not p.alive:
		return
	p.set_hit(0.5)
	p.hp = maxf(minf(p.hp, p.max_hp * FLOOR), p.hp - AlliedTank.DATA[t.kit].damage)

# ---- 工事打戰車 ----

## 這座工事現在該打戰車就打，回傳 true（這一幀不用再管座機）。enemy_ai.gd 每幀對工事呼叫
func draw_fire(u: Unit, b: EnemyAI.Brain, dt: float) -> bool:
	if tanks.is_empty() or b.muzzle == null:
		return false
	var eid := str(u.data.get("eid", ""))
	var mg := MACHINE_GUNS.has(eid)
	if not mg and not GUNS.has(eid) or not Spec.armed(u, b.reserve):
		return false
	var m: Dictionary = b.mem.get_or_add("tank", {"it": null, "look": randf_range(0.3, 1.2), "wait": randf_range(1.5, 4.0), "burst": 0.0})
	m.look -= dt
	m.wait -= dt
	if m.look <= 0.0 or m.it != null and not is_instance_valid(m.it):
		m.look = 0.8
		m.it = _prey(u, b)
	var t: AlliedTank = m.it
	if t == null or not t.alive():
		return false
	if b.spec.has("lift") and b.turret and b.lift < 1.0:      # 升降柱先升起來
		b.lift = minf(1.0, b.lift + 0.7 * dt)
		b.turret.position.y = b.turret_home.y + b.lift * float(b.spec.lift) / 2.0
		u.wake()
		return true
	var at := t.center()
	var turn := float(b.spec.get("tr", 0.0)) if Spec.role_ok(u, "tur") else 0.0
	u.wake()
	u.aim_at(at, turn, dt)
	battle.ai.gunnery._clamp_arc(u, b)
	var from := b.turret.global_position if b.turret else u.pos
	if absf(angle_difference(u.aim_yaw, atan2(at.x - from.x, at.z - from.z))) > 0.07:
		return true
	var gun := b.muzzle.global_position
	if mg:
		m.burst -= dt
		if m.burst < -1.6:
			m.burst = randf_range(0.7, 1.3)
		if m.burst > 0.0:
			b.tick -= dt
			if b.tick <= 0.0:
				b.tick = 0.09
				battle.shots.fire(u, gun, at, float(b.spec.sp) * 0.6, 180.0, 15.0, 2.4, false, 0.0, 3.5)
				b.next_barrel()
				Sound.i.gatling(gun, false)
		return true
	if m.wait <= 0.0:
		m.wait = float(b.spec.cd) * PACE * randf_range(0.85, 1.35)
		battle.shots.fire(u, gun, at, float(b.spec.sp) * 1.6, float(b.spec.spd), float(b.spec.pen), float(b.spec.dmg), b.spec.get("big", false) or float(b.spec.dmg) > 40.0)
		Gunfire.sound(gun, Gunfire.tier(float(b.spec.dmg), true))
		u.recoil = 1.1
	return true

## 這座工事該打哪一輛戰車。打得到座機就不分心
func _prey(u: Unit, b: EnemyAI.Brain) -> AlliedTank:
	var ai: EnemyAI = battle.ai
	var gun := b.muzzle.global_position
	var rng := minf(FAR, float(b.spec.get("rng", 0)) + 15.0)
	var me: Unit = battle.player
	if not ai.is_safe() and me.alive and b.squad.fighting and me.pos.distance_to(u.pos) < float(b.spec.get("rng", 0)) and ai.gunnery._in_arc(u, b, atan2(me.pos.x - u.pos.x, me.pos.z - u.pos.z)) and ai.line_of_sight(gun, me.hull().center()):
		return null
	var best: AlliedTank = null
	for t in tanks:
		if not t.ashore() or t.position.distance_to(u.pos) > rng or best and t.position.distance_to(u.pos) > best.position.distance_to(u.pos):
			continue
		if ai.gunnery._in_arc(u, b, atan2(t.position.x - u.pos.x, t.position.z - u.pos.z)) and _sees(gun, t):
			best = t
	return best

func _sees(gun: Vector3, t: AlliedTank) -> bool:
	var to := t.center()
	for i in range(1, 24):
		var p := gun.lerp(to, i / 24.0)
		if gun.distance_to(p) > 3.0 and p.y < Gfx.height(p.x, p.z) + 0.1:
			return false
	battle.map.ensure_line(gun, to)
	var hit: Dictionary = battle.view.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(gun, to, Gfx.HIT_PROP))
	return hit.is_empty() or t.rids.has(hit.rid)
