class_name AlliedArmour
extends Node
## 友軍 AI：上岸支援的戰車全部歸這裡管（一輛怎麼開、怎麼打在 battle/allied_tank.gd，機槍在 allied_mg.gd，找路在 allied_route.gd）。
## 主人 2026-12-31：「他們會適當的推進 如果打不到就會自己找角度打 會避開障礙物那些 然後歸友軍ai管 可以的話他們會自己推進去攻擊任務目標」
##   一、上岸先停在堤腳支援，打看得到的敵人；看不到就換個位置。
##   二、停一陣子、前面打光了、或座機已經往內陸走了，就推進：挑最近的、還沒完成的任務目標，沿公路網開過去，路上看到敵人停下來打幾砲再走。
##   三、快到了就在目標周圍找一個打得到要害的位置停下來打；打不到、被擋住就換一個角度，換了幾次都不行就改打別的目標。打掉了再找下一個。
## 傷害很低，拆掉目標要花很久；它們打掉的不算座機的戰果（combat.gd 的 allied_break），座機打過的還是算座機的。
## 敵人把戰車和座機一樣看待，誰近打誰（battle/ai/prey.gd）：戰車替座機分擔火力，也會因此被打壞。
## 總共只來三批（battle/beach_ambience.gd），同時在場的不超過 MOST 輛。

const MOST := 5                  # 場上（含船上正要下來的）最多幾輛還能動的
const HULKS := 4                 # 殘骸留幾輛，太多就把最舊、離座機遠的收掉
const MANY := 6                  # 挑目標時一次看最近的幾個
const HARMLESS := "yjo"          # 機庫、油庫、雷達、導彈井這些設施：是任務目標才打
const BACKS := [0.0, 10.0, 22.0]     # 挑堤腳的停車位置時，往後挪、往兩邊挪幾公尺
const ASIDES := [0.0, 9.0, -9.0, 18.0, -18.0]
const HIGH := [0.0, 0.8, 1.6, 2.4]      # 本體從中心往上看哪幾個高度：堤擋住下半截的時候，打露出來的上半截
const HELD := 0.25               # 大口徑沒打穿，震波還是扣這麼多（和座機一樣，combat.gd 的 hurt）
const BLOWN := 3.0               # 爆風同時掃到車體、砲塔、履帶：座機是每個部位各算一次，戰車只有一個耐久，一次算三份

const SUPPORT := 40.0            # 在堤腳支援多久就推進
const ANGLES := 3                # 同一個目標換幾個角度
const AHEAD := 70.0              # 座機比它往內陸多幾公尺，就跟上去
const RINGS := [68.0, 52.0, 86.0, 38.0]      # 打任務目標停在多遠
const TURNS := [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.6, -1.6, 2.2, -2.2]      # 從來的方向往兩邊繞幾弧度
const NEAR := 105.0              # 離目標這麼近就不再沿路走，開始挑位置
const DIRECT := 170.0            # 同在灘頭的目標，這麼近就直接找位置，不必繞公路
const LEG := 46.0                # 沿路一次規畫幾公尺
const SHUT := 90.0               # 走不通的路口記幾秒
const PASS := 120.0              # 打不到的目標幾秒之內不再考慮
const BREACH := 6.0              # 擋在路上、打得壞的東西離開得到的最近處多近，就開砲轟開

var battle: Node
var tanks: Array[AlliedTank] = []
var hulks: Array[AlliedTank] = []
var landed := 0                  # 上岸幾輛、損失幾輛、打掉幾個敵人（測試與數據用）
var lost := 0
var killed := 0
var _jobs: Array[AlliedRoute] = []       # 排隊等著找路的，一次算一件
var _shut := {}                  # 走不通的地方 → 到什麼時候

## 裝一輛到船上
func board(kit: String, boat: LandingCraft) -> AlliedTank:
	var t := AlliedTank.new(kit)
	t.battle = battle
	t.armour = self
	battle.view.world.add_child(t)
	t.board(boat)
	tanks.append(t)
	return t

func _process(dt: float) -> void:
	if not _jobs.is_empty():
		var job := _jobs[0]
		if not is_instance_valid(job.tank) or job.tank.job != job:
			_jobs.remove_at(0)           # 被打掉了，或是改變主意
		else:
			job.step()
			if job.done:
				_jobs.remove_at(0)
				job.tank.job = null
				_routed(job.tank, job)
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

# ---- 推進 ----

func _at(t: AlliedTank) -> Vector2:
	return Vector2(t.position.x, t.position.z)

func _flat(u: Unit) -> Vector2:
	return Vector2(u.pos.x, u.pos.z)

## 停著的時候每幀問一次：留在這裡、換個角度、還是往前推
func orders(t: AlliedTank, dt: float) -> void:
	if t.job:
		return
	t.stay += dt
	if t.stay < 0.0:                       # 暫時沒有地方可去：就地支援
		return
	var stuck := t.idle > AlliedTank.BORED or t.vain > AlliedTank.VAIN
	if not t.pushing:
		if t.stay > SUPPORT or stuck and t.tried.size() >= ANGLES or battle.player.pos.z > t.position.z + AHEAD and not battle.landing.active:
			advance(t)
		elif stuck:
			post(t)
	elif not holds(t.prize):
		advance(t)
	elif t.vain <= AlliedTank.VAIN and stuck and sighted(t, t.eye(), t.prize) != Vector3.INF:
		t.idle = 0.0                       # 這裡打得到，只是先收拾更近的，不必換位置
	elif stuck:
		t.tried.append(_at(t))
		if t.tried.size() >= ANGLES:
			pass_over(t)
		else:
			perch(t, _at(t))

## 還活著、還在場上。不寫型別：離開戰場的單位過一陣子會真的刪掉，刪掉的傳進有型別的參數會出錯
func holds(u: Variant) -> bool:
	return is_instance_valid(u) and u.alive

## 這個目標打不到：先不考慮它，換一個
func pass_over(t: AlliedTank) -> void:
	if holds(t.prize):
		t.skipped[t.prize] = battle.ai.now() + PASS
	advance(t)

## 挑下一個任務目標，開過去
func advance(t: AlliedTank) -> void:
	t.prize = _objective(t)
	t.tried.clear()
	t.road.clear()
	t.by_road = false
	t.idle = 0.0
	t.vain = 0.0
	t.stay = 0.0
	if t.prize == null:                    # 都打完了，或是都打不到：留在原地，過一陣子再問
		t.stay = -20.0
		return
	t.pushing = true
	var gap := _at(t).distance_to(_flat(t.prize))
	if gap < NEAR or gap < DIRECT and t.prize.pos.z < MapGeo.beach_back and t.position.z < MapGeo.beach_back:
		perch(t, _at(t))
	else:
		_follow(t, _at(t))

## 還沒完成的任務目標裡，路程最近的那一座；別輛正在去打的那一組優先，火力才集中
func _objective(t: AlliedTank) -> Unit:
	var mission: Mission = battle.mission
	var best: Unit = null
	var least := INF
	var here := _at(t)
	var todo := {}                         # 小隊名 → 那一項目標；目標 → 離這裡最近的那一座
	for ob: Mission.Objective in mission.objectives:
		if not ob.done() and ob.total > 0:
			todo[ob.squad] = ob
	var closest := {}
	for u: Unit in battle.combat.units:
		var b: EnemyAI.Brain = battle.ai.brain(u)
		if b == null or not u.alive or not todo.has(b.squad.name) or battle.ai.now() < float(t.skipped.get(u, -1.0)):
			continue
		var ob: Mission.Objective = todo[b.squad.name]
		if mission._counts(u, ob, battle.ai) and (not closest.has(ob) or _flat(u).distance_to(here) < _flat(closest[ob]).distance_to(here)):
			closest[ob] = u
	for ob: Mission.Objective in closest:
		var near: Unit = closest[ob]
		var gap := here.distance_to(_flat(near))
		if gap > DIRECT or near.pos.z > MapGeo.beach_back:
			gap = maxf(gap, _length(RoadNet.path(here, _flat(near))))
		if tanks.any(func(o: AlliedTank) -> bool: return o != t and holds(o.prize) and mission._counts(o.prize, ob, battle.ai)):
			gap *= 0.7
		if gap < least:
			least = gap
			best = near
	return best

func _length(line: PackedVector2Array) -> float:
	var sum := 0.0
	for i in range(1, line.size()):
		sum += line[i].distance_to(line[i - 1])
	return sum

## 照公路網走：路線先定好，再一段一段找怎麼開
func _follow(t: AlliedTank, from: Vector2) -> void:
	var shut := _shut.keys().filter(func(p: Vector2) -> bool: return _shut[p] > battle.ai.now())
	t.road = RoadNet.path(from, _flat(t.prize), shut)
	t.leg = 0
	t.by_road = true
	if t.road.is_empty():
		perch(t, from)
	else:
		_next_leg(t, from)

## 路線的下一段：從 from 到路上離它 LEG 公尺左右的地方
func _next_leg(t: AlliedTank, from: Vector2) -> void:
	var i := mini(t.leg + 1, t.road.size() - 1)
	while i < t.road.size() - 1 and t.road[i].distance_to(from) < LEG:
		i += 1
	t.leg = i
	var spots: Array[Vector2] = [t.road[i]]
	for back: int in [1, 2, 3]:            # 那一點停了別人或有東西：前後挪一點
		for k: int in [i + back, i - back]:
			if k > 0 and k < t.road.size() and t.road[k].distance_to(from) > LEG * 0.4:
				spots.append(t.road[k])
	_ask(t, "leg", from, spots)

## 從現在的位置重新找路。shut＝剛剛走不通的地方
func reroute(t: AlliedTank, shut := Vector2.INF) -> void:
	if shut != Vector2.INF:
		_shut[shut] = battle.ai.now() + SHUT
	t.road.clear()
	if not holds(t.prize):
		t.halt_here()
	elif _at(t).distance_to(_flat(t.prize)) < NEAR:
		perch(t, _at(t))
	else:
		_follow(t, _at(t))

## 快開到這一段的盡頭了：先算下一段，才不會一段一停
func press_on(t: AlliedTank) -> void:
	var from := t.path_end()
	if not holds(t.prize):
		return
	if from.distance_to(_flat(t.prize)) < NEAR or t.leg >= t.road.size() - 1:
		perch(t, from)
	else:
		_next_leg(t, from)

## 停在哪裡打任務目標：四周試一圈，要打得到它的要害
func perch(t: AlliedTank, from: Vector2) -> void:
	var c := _flat(t.prize)
	var way := (from - c).angle()
	var spots: Array[Vector2] = []
	for r: float in RINGS:
		for a: float in TURNS:
			spots.append(c + Vector2.from_angle(way + a) * r)
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(from) + absf(a.distance_to(c) - 60.0) * 0.6 < b.distance_to(from) + absf(b.distance_to(c) - 60.0) * 0.6)
	_ask(t, "perch", from, spots, func(at: Vector2) -> bool: return sighted(t, _eye(at), t.prize) != Vector3.INF)

## 停在堤腳哪裡：先試正前方，再往兩邊、往後挪，要打得到敵人；都打不到就停在正前方。
func post(t: AlliedTank) -> void:
	var from := t.path_end()
	var spots: Array[Vector2] = []
	for back: float in BACKS:
		for aside: float in ASIDES:
			spots.append(t.goal_near(from.x + aside) - Vector2(0, back))
	if t.state == "hold":
		t.tried.append(_at(t))
	else:
		spots.append(t.goal_near(from.x))
	var last := spots[-1]
	_ask(t, "post", from, spots, func(at: Vector2) -> bool:
		return t.state != "hold" and at == last or _near(t, at).any(func(u: Unit) -> bool: return sighted(t, _eye(at), u) != Vector3.INF))

func _eye(at: Vector2) -> Vector3:
	return Vector3(at.x, Gfx.height(at.x, at.y) + AlliedTank.EYE, at.y)

func _ask(t: AlliedTank, plan: String, from: Vector2, spots: Array[Vector2], good := Callable()) -> void:
	var job := AlliedRoute.new()
	job.tank = t
	job.armour = self
	job.plan = plan
	job.from = from
	job.spots = spots
	job.good = good
	if plan == "leg":
		job.road = t.road.slice(maxi(0, t.leg - 12), t.leg + 6)
	t.job = job
	_jobs.append(job)

## 一段路算好了
func _routed(t: AlliedTank, job: AlliedRoute) -> void:
	if t.pushing and not holds(t.prize):
		return                             # 要打的已經沒了，停下來重新挑（orders）
	if job.reached or job.plan == "post" and not job.path.is_empty():
		t.go(job.path, job.plan)
		return
	match job.plan:
		"leg": _blocked(t, job)
		"perch":
			if t.leg < t.road.size() - 1:     # 這裡看不到，再往前開一段
				_next_leg(t, job.from)
			elif t.state == "hold" or t.path_end().distance_to(_at(t)) < 3.0:
				if not t.by_road:
					_follow(t, _at(t))        # 直接過去不行，改走公路
				else:
					pass_over(t)

## 路被擋住：擋著的打得壞就開砲轟開，不然記下來繞別條
func _blocked(t: AlliedTank, job: AlliedRoute) -> void:
	var to := job.to if job.to != Vector2.INF else t.road[t.leg]
	var end := job.path[-1] if not job.path.is_empty() else job.from
	var best := -1
	var least := INF
	for i: int in battle.map.props_near(end.x, end.y):
		var p: Dictionary = battle.map.prop_info[i]
		if battle.map.props[i] == null or not p.has("hp") or p.has("tank") or soft(p):
			continue
		var at := Vector2(p.x, p.z)
		var d := at.distance_to(end)
		if d < BREACH and (to - end).dot(at - end) > 0.0 and d < least:
			least = d
			best = i
	if best >= 0:
		t.breach = best
		t.breach_since = battle.ai.now()
		t.go(job.path, "leg")
		return
	_shut[to] = battle.ai.now() + SHUT
	t.detours += 1
	if t.detours > 3:                      # 四面都不通：就地支援，過一陣子再試
		t.detours = 0
		t.stay = -20.0
		t.halt_here()
	else:
		_follow(t, _at(t))

# ---- 找路要避開的東西 ----

## 停不停得下：沒有東西擋著、不是坑、水、陡坡，沒有別輛要停這裡
func fits(t: AlliedTank, at: Vector2) -> bool:
	if absf(at.x) > MapGeo.half_x - 6.0 or absf(at.y) > MapGeo.half_z - 6.0 or at.y < MapGeo.shore(at.x) + 2.0 or battle.map.terrain_data.deep(at.x, at.y):
		return false
	if absf(Gfx.height(at.x + 2, at.y) - Gfx.height(at.x - 2, at.y)) > 1.6 or absf(Gfx.height(at.x, at.y + 2) - Gfx.height(at.x, at.y - 2)) > 1.6:
		return false
	if t.tried.any(func(o: Vector2) -> bool: return o.distance_to(at) < 9.0) or tanks.any(func(o: AlliedTank) -> bool: return o != t and o.ashore() and o.path_end().distance_to(at) < 9.0):
		return false
	return obstacles(t, Rect2(at, Vector2.ZERO)).all(func(b: Vector3) -> bool: return Vector2(b.x, b.y).distance_to(at) > b.z)

## 這個範圍裡擋路的東西：[x, z, 半徑（加上半個車寬）]
func obstacles(t: AlliedTank, area: Rect2) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var wide := area.grow(14.0)
	var map: GameMap = battle.map
	var seen := {}
	var gx := wide.position.x
	while gx <= wide.end.x + GameMap.CELL:
		var gz := wide.position.y
		while gz <= wide.end.y + GameMap.CELL:
			for i in map.props_near(gx, gz):
				if seen.has(i) or map.props[i] == null:
					continue
				seen[i] = true
				var p: Dictionary = map.prop_info[i]
				if p.kind == "flat" or i == t._prop or soft(p) or p.has("tank") and p.tank.alive() and p.tank.speed > 0.1:
					continue
				if p.has("seg"):              # 石牆這種長條的：沿著它擺一排
					var a := Vector2(p.seg[0], p.seg[1])
					var b := Vector2(p.seg[2], p.seg[3])
					for k in ceili(a.distance_to(b) / 1.5) + 1:
						var q := a.move_toward(b, k * 1.5)
						out.append(Vector3(q.x, q.y, AlliedTank.WIDE + 0.6))
				else:
					out.append(Vector3(p.x, p.z, float(p.get("reach", p.r)) + AlliedTank.WIDE))
			gz += GameMap.CELL * 2.0
		gx += GameMap.CELL * 2.0
	for m: Array in MapGeo.mines:
		out.append(Vector3(m[0], m[1], AlliedTank.WIDE + 0.6))
	for u: Unit in battle.combat.units + battle.combat.wrecks:      # 工事、停著的車輛、殘骸
		if is_instance_valid(u) and not (u.data.get("air", false) and not u.has_meta("crashed")) and (u.is_static or not u.alive or u.vel.length() < 0.3):
			out.append(Vector3(u.pos.x, u.pos.z, _girth(u) + AlliedTank.WIDE))
	if t.waited > 0.0:                     # 被座機擋住了才繞；平常座機自己會走開
		out.append(Vector3(battle.player.pos.x, battle.player.pos.z, 3.0 + AlliedTank.WIDE))
	return out.filter(func(b: Vector3) -> bool: return wide.grow(b.z).has_point(Vector2(b.x, b.y)))

## 一座工事、一台車擋多寬（半徑）
func _girth(u: Unit) -> float:
	if not u.has_meta("girth"):
		var r := 2.6
		if Mover.solid(u):
			for part: Array in Mover._unit_boxes(u):
				r = maxf(r, Footprint.reach(part[1]))
		u.set_meta("girth", r)
	return u.get_meta("girth")

## 輾得過去的：木樁、鐵絲網、灌木這些
func soft(p: Dictionary) -> bool:
	return p.has("seg") and p.kind != "solid" or p.kind != "solid" and float(p.r) <= 0.5 and p.has("hp") or p.kind in ["tree", "bush", "wire"]

## 前面有座機、別的戰車、敵人的車：停下來等
func in_the_way(t: AlliedTank) -> bool:
	var ahead := Vector3(sin(t.yaw), 0, cos(t.yaw))
	var gap := 12.0 if t.pushing else 7.0      # 行軍時前後車拉開一點
	var others: Array[Vector3] = [battle.player.pos]
	for o in tanks:
		if o != t and o.ashore():
			others.append(o.position)
	for u: Unit in battle.combat.units:
		if not u.is_static and u.mobile and not u.data.get("air", false) and u.pos.distance_squared_to(t.position) < 100.0:
			others.append(u.pos)
	for p in others:
		var d := p - t.position
		d.y = 0.0
		if d.dot(ahead) > 0.0 and d.length() < gap and absf(d.cross(ahead).y) < 3.2:
			return true
	return false

# ---- 戰車打敵人 ----

func enemies() -> Array[Unit]:
	return battle.combat.units

## 射程內最近的幾個敵人：正在打它的、任務目標排前面。主砲打不到天上的，那是機槍的事
func _near(t: AlliedTank, at: Vector2) -> Array[Unit]:
	var list := []
	for u: Unit in battle.combat.units:
		if not u.alive or u.data.get("air", false) or u.kind != "" and HARMLESS.contains(u.kind) and u != t.prize:
			continue
		var d := _flat(u).distance_to(at)
		if d > AlliedTank.REACH:
			continue
		var b: EnemyAI.Brain = battle.ai.brain(u)
		if u == t.prize and t.state == "hold":
			d *= 0.35
		elif b and b.foe == t:
			d *= 0.5
		list.append([d, u])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out: Array[Unit] = []
	for x: Array in list.slice(0, MANY):
		out.append(x[1])
	return out

## 打哪裡有用：打不穿的混凝土工事挑射口裡的砲、控制櫃這些（和座機的自動瞄準同一套，weak_spot.gd），其他的先打車體
func vitals(u: Unit) -> Array[Part]:
	var out: Array[Part] = []
	if not WeakSpot.needed(u):
		out.append(u.hull())
	for keys: Array in WeakSpot.tiers(u):
		for k: String in keys:
			if u.parts.has(k) and not out.has(u.parts[k]):
				out.append(u.parts[k])
	return out

## 從 from 打得到它的哪裡。都被擋住就是 INF
func sighted(t: AlliedTank, from: Vector3, u: Unit) -> Vector3:
	var spots: Array[Vector3] = []
	for p in vitals(u):
		if p.main:
			for up: float in HIGH:
				spots.append(p.center() + Vector3(0, up, 0))
		else:
			spots.append(p.aim_point())
	for at in spots:
		if first_hit(t, from, at, u):
			return at
	return Vector3.INF

## 挑一個打得到的敵人，順便決定瞄哪裡
func pick(t: AlliedTank) -> Unit:
	for u in _near(t, _at(t)):
		var at := sighted(t, t.eye(), u)
		if at != Vector3.INF:
			t.spot = at - u.pos
			return u
	return null

## 從 from 打 to 那一點，先碰到的是不是 u、而且碰到的不是打不穿的牆：中間沒有地形、障礙物、座機、別的戰車
func first_hit(t: AlliedTank, from: Vector3, to: Vector3, u: Unit) -> bool:
	for i in range(1, 24):
		var p := from.lerp(to, i / 24.0)
		if from.distance_to(p) > 2.0 and p.distance_to(to) > 3.5 and p.y < Gfx.height(p.x, p.z) + 0.15:
			return false
	battle.map.ensure_line(from, to)
	to += (to - from).normalized() * 2.0
	var hit: Dictionary = battle.view.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Gfx.HIT_UNIT | Gfx.HIT_PROP, t.rids))
	if hit.is_empty() or not hit.collider.has_meta("part"):
		return false
	var part: Part = hit.collider.get_meta("part")
	return part.unit == u and not (part.main and WeakSpot.needed(u))

## 開砲前最後看一次砲線：u＝要打的敵人，null＝要轟開擋路的東西（前面沒有座機、友軍就行）
func free_to_fire(t: AlliedTank, from: Vector3, to: Vector3, u: Unit) -> bool:
	if u:
		return first_hit(t, from, to, u)
	battle.map.ensure_line(from, to)
	var hit: Dictionary = battle.view.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Gfx.HIT_UNIT | Gfx.HIT_PROP, t.rids))
	if hit.is_empty():
		return true
	if hit.collider.has_meta("part"):
		return not (hit.collider.get_meta("part") as Part).unit.is_player
	return not battle.map.prop_info[int(hit.collider.get_meta("prop"))].has("tank")

## 戰車的砲彈、機槍子彈打中一個部位（battle/shots.gd 呼叫）：穿深比裝甲，和座機同一套規則；主砲每發扣得很少
func struck(s: Shots.Shot, p: Part, at: Vector3, n: Vector3) -> void:
	var u := p.unit
	var tone := Color(0.6, 0.58, 0.52)
	var wall := Pierce.masonry(p)
	if u.is_player:                      # 射線查過才開火，這是飛到一半自己走進來的：只有火花，不扣血
		Impact.stopped(battle.fx, at, n, s.tier, tone, false)
		return
	if s.mount:
		s.mount.hits += 1
	else:
		s.ally.hits += 1
	if not p.alive and u.alive:
		p = u.hull()
	var result := Pierce.judge(s.pen, battle.combat._armor(p, n), clampf(-n.dot(s.d), 0.12, 1.0), wall)
	if result == Pierce.THROUGH:
		Impact.pierce(battle.fx, at, n, s.tier, tone)
		if s.big:
			Sound.i.hit(at, s.tier)
	elif result == Pierce.GLANCE:
		Impact.ricochet(battle.fx, at, s.d - n * 2.0 * s.d.dot(n), s.tier)
		Sound.i.ricochet(at, s.tier)
	else:
		Impact.stopped(battle.fx, at, n, s.tier, tone, wall)
		Sound.i.stopped(at, s.tier, wall)
	var dmg: float = AlliedTank.DATA[s.ally.kit].damage if s.big else s.dmg
	if result != Pierce.THROUGH:
		dmg *= HELD if s.big else 0.0     # 機槍打不穿就只有火花
	if not u.alive or dmg <= 0.0:
		return
	p.set_hit(0.5)
	u.wake()
	u.struck = s.d
	p.hp -= dmg
	p.raise_burn((1.0 - maxf(p.hp, 0.0) / p.max_hp) * 0.5)
	if p.hp > 0.0:
		return
	var c := u.hull().center() + Vector3(0, 2.5, 0)
	battle.combat.allied_break(p, s.d)
	if not u.alive:
		killed += 1
		if u.by_ally:
			battle.combat.noted.emit(c, "友軍擊毀", "y")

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
