class_name AlliedArmour
extends Node
## 上岸支援的友軍戰車全部歸這裡管（一輛怎麼動在 battle/allied_tank.gd）：找路、挑目標、挨打怎麼算。
## 敵人把戰車和座機一樣看待，誰近打誰（battle/ai/prey.gd）：戰車替座機分擔火力，也會因此被打壞。
## 開場跟著來的那幾輛之後，後續波次的登陸艇也會載來補充（battle/beach_ambience.gd），同時在岸上的不超過 MOST 輛。

const MOST := 5                  # 岸上（含船上正要下來的）最多幾輛還能動的
const HULKS := 4                 # 殘骸留幾輛，太多就把最舊、離座機遠的收掉
const TARGETS := ["r667", "c677", "h669", "tbmg", "tbr35", "tbmo", "fmg", "pak40", "gw34"]      # 戰車挑哪些工事打
const FLOOR := 0.45              # 戰車最多把工事的部位打到剩幾成：拆掉工事是座機的事（主人：傷害很低）
const MANY := 5                  # 一次看最近的幾座工事
const BACKS := [0.0, 10.0, 22.0]     # 挑停車位置時，從堤腳往後挪、往兩邊挪幾公尺
const ASIDES := [0.0, 9.0, -9.0, 18.0, -18.0]
const HIGH := [0.0, 0.8, 1.6, 2.4]      # 工事本體從中心往上看哪幾個高度：堤擋住下半截的時候，打露出來的上半截
const HELD := 0.25               # 大口徑沒打穿，震波還是扣這麼多（和座機一樣，combat.gd 的 hurt）
const BLOWN := 3.0               # 爆風同時掃到車體、砲塔、履帶：座機是每個部位各算一次，戰車只有一個耐久，一次算三份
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

# ---- 戰車挨打 ----
# 和座機同一套規則（combat.gd 的 hurt、splash）：穿深比裝甲、角度越斜越厚；打穿扣全部，大口徑沒打穿也震掉四分之一。

## 一發直射彈打在戰車上（battle/shots.gd 呼叫）。n＝命中面的法線，dir＝砲彈的方向
func hurt(t: AlliedTank, pen: float, dmg: float, n: Vector3, dir: Vector3, at: Vector3, big: bool) -> void:
	var ca := clampf(-n.dot(dir), 0.12, 1.0)
	var result := Pierce.judge(pen, t.plate(n), ca)
	var size := Gunfire.tier(dmg, big)
	var tone := Color(0.33, 0.34, 0.25)
	t.duck()
	if result == Pierce.THROUGH:
		Impact.pierce(battle.fx, at, n, size, tone)
		if big:
			Sound.i.hit(at, size)
	elif result == Pierce.GLANCE:
		Impact.ricochet(battle.fx, at, dir - n * 2.0 * dir.dot(n), size)
		Sound.i.ricochet(at, size)
	else:
		Impact.stopped(battle.fx, at, n, size, tone, false)
		Sound.i.stopped(at, size, false)
	if result == Pierce.THROUGH:
		wound(t, dmg * randf_range(0.85, 1.15), dir)
	elif big:                            # 機槍、機砲打不穿就只有火花
		wound(t, dmg * randf_range(0.85, 1.15) * HELD, dir)

## 敵方的爆風：半徑內的戰車都分到，越近越重，頂部裝甲抵掉一部分（battle/combat.gd 的 blast_allies 呼叫）
func blast(at: Vector3, radius: float, dmg: float) -> void:
	for t: AlliedTank in tanks.duplicate():
		if not t.ashore():
			continue
		var d := t.gap_to(at)
		if d > radius:
			continue
		t.duck()
		wound(t, dmg * (1.0 - d / radius) * 60.0 / (60.0 + float(AlliedTank.DATA[t.kit].armor.top)) * BLOWN * randf_range(0.85, 1.15), t.center() - at)

## 扣耐久，打光了就炸開
func wound(t: AlliedTank, dmg: float, push: Vector3) -> void:
	var p: Dictionary = battle.map.prop_info[t._prop]
	if not p.has("hp"):
		return
	p.hp -= dmg
	if p.hp <= 0.0:
		p.erase("hp")                      # 殘骸留在原地擋路、擋砲彈，之後打不壞
		t.destroy(push)
