class_name Driving
extends RefCounted
## 敵方地面單位的移動：機動載具保持距離邊走邊打、平時沿小隊路線巡邏；特殊走位（誘敵後撤、側翼包抄、卡住繞路）；
## Opel 卡車開車換位置；送葬列車沿鐵軌走。開火交給 gunnery.gd。

var ai: EnemyAI
## 送葬列車走的鐵軌（舊版 l1ter.js 的 F.rail）
static var RAIL: Array:            # 裝甲列車的路線（地圖的地理資料 MapGeo）
	get:
		return MapGeo.rail

## 特殊走位的目標點（沒有就回傳 INF）：繞路 ＞ 誘敵後撤 ＞ 側翼包抄
func _special_goal(u: Unit, b: EnemyAI.Brain, d: float) -> Vector3:
	var player := ai.combat.player
	if b.detour != Vector3.INF:
		return b.detour
	var sq := b.squad
	var lure: Variant = sq.info.get("lure")
	if lure is Dictionary and not sq.lured:
		var slot := sq.members.find(u)
		var to := Vector3(float(lure.to[0]) + slot * 5.0, 0, float(lure.to[1]))
		if not sq.lure_said:
			sq.lure_said = true
			for m in sq.alive_members():
				ai.combat.noted.emit(m.pos + Vector3(0, 3, 0), "後撤", "y")
		if Vector2(to.x - u.pos.x, to.z - u.pos.z).length() < 6.0 or d < 12.0 or ai.now() - sq.fight_time > 70.0:
			sq.lured = true                # 到伏擊點了、被追上了，或退太久了：回頭打
		else:
			return to
	if str(b.spec.get("role", "")) == "hu" and d > 10.0 and not b.flanked:
		var slot := sq.members.find(u)
		var side := 1.0 if slot % 2 == 0 else -1.0
		var want := player.yaw + side * 1.8                       # 繞到座機車體的側後方
		var now_at := atan2(u.pos.x - player.pos.x, u.pos.z - player.pos.z)
		var diff := angle_difference(now_at, want)
		var goal: Vector3
		if absf(diff) > 0.8:
			var r := maxf(26.0, minf(d, 40.0))
			var a := now_at + signf(diff) * 0.8
			goal = player.pos + Vector3(sin(a), 0, cos(a)) * r
		else:
			goal = player.pos + Vector3(sin(want), 0, cos(want)) * 24.0
		if not b.flank_said:
			b.flank_said = true
			ai.combat.noted.emit(u.pos + Vector3(0, 3, 0), "側翼包抄", "y")
		if Vector2(goal.x - u.pos.x, goal.z - u.pos.z).length() < 5.0 and absf(diff) <= 0.8:
			b.flanked = true
		else:
			return goal
	return Vector3.INF

## 這一點有沒有撞不開的東西（房屋、工事、反戰車牆、油桶堆）
func _solid_at(q: Vector3) -> bool:
	for i in ai.map.props_near(q.x, q.z):
		var p: Dictionary = ai.map.prop_info[i]
		if p.kind != "solid" and p.kind != "drum" and p.kind != "truck" and p.kind != "brick":
			continue
		if p.has("seg"):
			var a := Vector2(p.seg[0], p.seg[1])
			var c := Vector2(p.seg[2], p.seg[3])
			var t := clampf((Vector2(q.x, q.z) - a).dot(c - a) / maxf((c - a).length_squared(), 0.01), 0.0, 1.0)
			if (a + (c - a) * t).distance_to(Vector2(q.x, q.z)) < 3.0:
				return true
		elif Vector2(float(p.x) - q.x, float(p.z) - q.z).length() < float(p.r) + 2.5:
			return true
	return false

## 卡住時繞路：每 1.2 秒看一次，想走卻幾乎沒動就挑一個方向繞出去（避開深水、陡坡與撞不開的東西），連續卡住就繞遠一點
func _unstick(u: Unit, b: EnemyAI.Brain, dt: float) -> void:
	if b.detour != Vector3.INF:
		b.detour_left -= dt
		if b.detour_left <= 0.0 or Vector2(b.detour.x - u.pos.x, b.detour.z - u.pos.z).length() < 3.0:
			b.detour = Vector3.INF
	b.stuck_tick -= dt
	if b.stuck_tick > 0.0:
		return
	b.stuck_tick = 1.2
	var moved := u.pos.distance_to(b.stuck_from) if b.stuck_from != Vector3.INF else 99.0
	b.stuck_from = u.pos
	if moved > 3.0:
		b.stuck_n = 0
	if b.wants < 0.8 or moved > 0.6 or b.detour != Vector3.INF:
		return
	b.stuck_n += 1
	var length := minf(30.0, 12.0 + 6.0 * (b.stuck_n - 1))
	var flip := 1.0 if (u.obj + b.stuck_n) % 2 == 0 else -1.0
	for turn: float in [1.6 * flip, -1.6 * flip, 2.3 * flip, -2.3 * flip, 0.8 * flip, -0.8 * flip, 3.1]:
		var a := u.yaw + turn
		var ok := true
		var step := 4.0
		while step <= length:
			var q := u.pos + Vector3(sin(a), 0, cos(a)) * step
			if ai.map.terrain_data.deep(q.x, q.z) and not u.data.get("amph", false) or ai.map.terrain_data.steep(q.x, q.z) or _solid_at(q):
				ok = false
				break
			step += 4.0
		if ok:
			b.detour = u.pos + Vector3(sin(a), 0, cos(a)) * length
			b.detour_left = 3.0 + length / 6.0
			return

## Opel 卡車：平時在出生點附近開來開去（沿跑道方向 ±30 公尺）；交戰時停車射擊，打完一個彈夾就換位置。回傳是不是正在開車
func _truck(u: Unit, b: EnemyAI.Brain, dt: float, d: float) -> bool:
	var m := b.mem
	if m.is_empty():
		m.merge({"home": u.pos, "to": Vector3.INF, "wait": randf_range(3.0, 8.0), "clip": b.clip})
	var fighting := b.squad.fighting and d <= float(b.spec.get("rng", 110.0)) + 15.0
	var pick := false
	if fighting:
		if b.clip > int(m.clip) and int(m.clip) >= 0:      # 彈夾剛換新＝剛打完一夾
			pick = true
			ai.combat.noted.emit(u.pos + Vector3(0, 3, 0), "換位置", "y")
		m.clip = b.clip
	elif (m.to as Vector3) == Vector3.INF:
		m.wait = float(m.wait) - dt
		if float(m.wait) <= 0.0:
			m.wait = randf_range(6.0, 12.0)
			pick = true
	if pick and u.mobile:
		var home: Vector3 = m.home
		m.to = Vector3(home.x + randf_range(-30.0, 30.0), 0, home.z + randf_range(-6.0, 6.0))
	var to: Vector3 = m.to
	var parked := to == Vector3.INF or not u.mobile
	if u.data.get("jack") is NodePath:                      # 四支千斤頂：停妥了才放到地上，開車時收起來（模型是一半比例）
		var jack := u.get_node(u.data.jack as NodePath) as Node3D
		jack.position.y = move_toward(jack.position.y, 0.0 if parked else 0.13, dt * 0.2)
	if parked:
		u.vel = u.vel.lerp(Vector3.ZERO, minf(1.0, dt * 3.0))
		return false
	var heading := atan2(to.x - u.pos.x, to.z - u.pos.z)
	var old_yaw := u.yaw
	u.yaw = rotate_toward(u.yaw, heading, 1.1 * dt)
	u.aim_yaw += u.yaw - old_yaw
	var v := 4.5 * maxf(0.0, cos(angle_difference(u.yaw, heading)))
	u.vel = Vector3(sin(u.yaw), 0, cos(u.yaw)) * v
	u.pos.x += u.vel.x * dt
	u.pos.z += u.vel.z * dt
	u.wake()
	if v > 1.0 and randf() < dt * 6.0:
		ai.fx.dust(u.pos - Vector3(sin(u.yaw), 0, cos(u.yaw)) * 1.5, 2, 0.8)
	if Vector2(to.x - u.pos.x, to.z - u.pos.z).length() < 1.5:
		m.to = Vector3.INF
	return true

## 巡邏：照小隊路線一個點一個點走，隊員依序號排開；領隊到點就換下一點。回傳想要的速度
func _patrol(u: Unit, b: EnemyAI.Brain, dt: float) -> Vector3:
	var route: Array = b.squad.info.get("r", [])
	if route.size() < 2:
		return Vector3.ZERO            # 只有一個點＝原地待命
	var w: Array = route[b.squad.waypoint % route.size()]
	var slot := b.squad.members.find(u)
	var light: bool = u.data.get("fod", false)
	var tx := float(w[0]) + ((slot % 4) * 2.2 if light else slot * -6.0)
	var tz := float(w[1]) + ((slot >> 2) * 2.2 if light else slot * -4.0)
	var dx := tx - u.pos.x
	var dz := tz - u.pos.z
	var d := maxf(Vector2(dx, dz).length(), 0.001)
	var lead := b.squad.alive_members()
	if not lead.is_empty() and lead[0] == u and d < 4.0:
		b.squad.waypoint += 1
	var sp := 0.8 if u.lost > 0 else 1.5
	var want := Vector3(dx / d * sp, 0, dz / d * sp) if d >= 2.0 else Vector3.ZERO
	if u.data.get("trk", false):       # 履帶車要先轉向才走
		var heading := atan2(dx, dz)
		u.yaw = rotate_toward(u.yaw, heading, 0.5 * dt)
		var f := 0.0 if d < 2.0 else sp * 1.5 * maxf(0.0, cos(angle_difference(u.yaw, heading)))
		want = Vector3(sin(u.yaw), 0, cos(u.yaw)) * f
	elif u.vel.length() > 0.3:
		u.yaw = rotate_toward(u.yaw, atan2(u.vel.x, u.vel.z), 0.6 * dt)
	u.aim_yaw = rotate_toward(u.aim_yaw, u.yaw, 0.8 * dt)
	u.pitch *= exp(-dt)
	return want

## 鐵軌上離某一點最近的位置（回傳沿著鐵軌的距離）、某個距離的座標與方向
func _rail_near(x: float, z: float) -> float:
	var best := 0.0
	var best_d := INF
	var run := 0.0
	for i in RAIL.size() - 1:
		var a := Vector2(RAIL[i][0], RAIL[i][1])
		var c := Vector2(RAIL[i + 1][0], RAIL[i + 1][1])
		var t := clampf((Vector2(x, z) - a).dot(c - a) / (c - a).length_squared(), 0.0, 1.0)
		var dd := (a + (c - a) * t).distance_to(Vector2(x, z))
		if dd < best_d:
			best_d = dd
			best = run + (c - a).length() * t
		run += (c - a).length()
	return best

func _rail_at(dist: float) -> Array:
	var run := 0.0
	for i in RAIL.size() - 1:
		var a := Vector2(RAIL[i][0], RAIL[i][1])
		var c := Vector2(RAIL[i + 1][0], RAIL[i + 1][1])
		var l := (c - a).length()
		if dist <= run + l or i == RAIL.size() - 2:
			var q := a + (c - a) * clampf((dist - run) / l, 0.0, 1.0)
			return [q, atan2(c.x - a.x, c.y - a.y)]
		run += l
	return [Vector2.ZERO, 0.0]

func _rail_length() -> float:
	var run := 0.0
	for i in RAIL.size() - 1:
		run += Vector2(RAIL[i][0], RAIL[i][1]).distance_to(Vector2(RAIL[i + 1][0], RAIL[i + 1][1]))
	return run

## 送葬列車：沿鐵軌走。平時在整條線上來回巡邏；交戰時開到離座機最近的那一段，太遠就靠過去，進射程就停車開火。
## 起步、煞車都很慢（每秒變 1.3 公尺，照舊版），所以會先滑一段才停。車輪被打掉就停
func _rail(u: Unit, b: EnemyAI.Brain, dt: float, d: float, bearing: float) -> void:
	var m := b.mem
	var total := _rail_length()
	if m.is_empty():
		m.at = _rail_near(u.pos.x, u.pos.z)
		m.dir = 1.0
		m.v = 0.0
	var wheels: Part = u.parts.get("whl")
	var want := 0.0
	if (wheels == null or wheels.alive) and u.mobile:
		if b.squad.fighting:
			var goal := clampf(_rail_near(ai.combat.player.pos.x, ai.combat.player.pos.z), 20.0, total - 20.0)
			if d > float(b.spec.get("rng", 110.0)) * 0.8 and absf(goal - float(m.at)) > 1.0:
				want = 5.0 * signf(goal - float(m.at))
		else:
			if float(m.at) <= 24.0:
				m.dir = 1.0
			elif float(m.at) >= total - 24.0:
				m.dir = -1.0
			want = 5.0 * float(m.dir)
	m.v = move_toward(float(m.v), want, 1.3 * dt)
	var speed := float(m.v)
	m.at = clampf(float(m.at) + speed * dt, 0.0, total)
	var q: Array = _rail_at(float(m.at))
	var old_yaw := u.yaw
	u.vel = Vector3((q[0].x - u.pos.x) / maxf(dt, 0.001), 0, (q[0].y - u.pos.z) / maxf(dt, 0.001)).limit_length(6.0)
	u.pos.x = q[0].x
	u.pos.z = q[0].y
	u.yaw = float(q[1])
	u.aim_yaw += u.yaw - old_yaw
	if absf(speed) < 0.1:
		ai.gunnery._emplacement(u, b, dt, d, bearing)

## 交戰時想保持的距離［近, 遠］
func _range_band(u: Unit) -> Array:
	var rr: Variant = u.data.get("rr")
	if rr is Array and rr.size() >= 2:
		return rr
	return [10.0, 17.0]

## 報喪人（雲梯觀測車，照舊版）：看得到座機的距離內就停下來放支腳、花 8 秒升起雲梯，升到頂後觀測頭連續看到座機 2.5 秒，
## 就持續替砲兵回報座標；脫離接觸、梯子或觀測頭被打掉就收梯。回傳現在是不是停著不能開（支腳放著的時候開車會翻）。
func _observe(u: Unit, b: EnemyAI.Brain, dt: float, d: float) -> bool:
	var player := ai.combat.player
	var able := Spec.role_ok(u, "key")
	if not able and u.parts.has("head") and (u.parts.head as Part).alive:      # 梯子或轉盤斷了，頂上的觀測頭跟著垮下來
		ai.combat.break_part(u.parts.head, Vector3.UP, true)
	var stop := b.squad.fighting and not ai.is_safe() and able and d < float(b.spec.get("see", 0))
	if stop and u.vel.length() < 0.4:
		if b.lift <= 0.0:
			ai.combat.noted.emit(u.pos + Vector3(0, 6, 0), "放下支腳、升起雲梯", "y")
		b.lift = minf(1.0, b.lift + dt / Mast.SECONDS)
	elif not stop:
		b.lift = maxf(0.0, b.lift - dt / Mast.SECONDS)
	var target := player.hull().center()
	Mast.pose(u, b.lift, dt, ai.now(), target if b.mark > 0.0 else Vector3.INF)
	if stop and b.lift >= Mast.EYE_AT and ai.line_of_sight(Mast.eye(u), target):
		b.mark += dt
		ai.spotter_time = ai.now()           # 看得到的時候，它就是一座觀測所
		if b.mark > 2.5:
			ai.report_time = ai.now()
			ai.report_pos = player.pos
			if not b.warned:
				b.warned = true
				ai.combat.noted.emit(Mast.eye(u), "座標標定完成", "r")
				ai.combat.announced.emit("報喪人升起雲梯，把你的座標報給砲兵")
				Sound.i.tone(1200, 900, 0.35, 0.07, "square")
				Morse.send(Morse.POSITION, b.squad.name, 0.45)
	else:
		b.mark = maxf(0.0, b.mark - dt * 2.0)
		if b.mark <= 0.0:
			b.warned = false
	return stop or b.lift > 0.0

## 火箭車快裝填好、有人回報座標、座機在射程內：該停車對準了（不然倒車卡到樹籬去繞路的時候，會一路背對著目標開走，整輪不打）
func _laying(u: Unit, b: EnemyAI.Brain, d: float) -> bool:
	var s := b.spec
	return str(s.get("mode", "")) == "rock" and (b.salvo > 0 or b.cooldown < 4.0) and Spec.in_reach(s, d) and ai.reported() and Spec.armed(u, b.reserve)

## 機動載具：保持距離、邊走邊打
func _vehicle(u: Unit, b: EnemyAI.Brain, dt: float, d: float, bearing: float) -> void:
	var s := b.spec
	var player := ai.combat.player
	var engine_ok := not u.parts.has("eng") or (u.parts["eng"] as Part).alive
	var mode := str(s.get("mode", ""))
	var settled := mode == "obs" and _observe(u, b, dt, d)      # 觀測車放下支腳、升著梯子的時候不能開
	var go := u.mobile and engine_ok and b.squad.fighting and not settled
	var want := Vector3.ZERO
	var speed := 0.0
	if RoadMarch.on(b.squad) and b.squad.fighting:      # 行軍途中接敵
		RoadMarch.halt(b.squad, u.pos, player.pos)
	b.weave_tick -= dt
	if b.weave_tick < 0.0:
		b.weave_tick = randf_range(3.0, 7.0)
		b.weave = -1.0 if randf() < 0.5 else 1.0
	_unstick(u, b, dt)
	var lay := go and _laying(u, b, d)
	if lay:
		b.detour = Vector3.INF
	var special := _special_goal(u, b, d) if go and not lay else Vector3.INF
	if lay:                               # 火箭車：停下來把車頭對準，齊射完再走
		var before := u.yaw
		u.yaw = rotate_toward(u.yaw, bearing, 0.5 * dt)
		u.aim_yaw += u.yaw - before
	elif special != Vector3.INF:            # 特殊走位：先轉向那個點再開過去（安魂彌撒包抄時跑得比較快）
		var heading := atan2(special.x - u.pos.x, special.z - u.pos.z)
		var v := float(s.get("v", 3.0)) * (0.7 if ai.fuel_short else 1.0) * (1.3 if str(s.get("role", "")) == "hu" and b.detour == Vector3.INF else 1.0)
		if u.data.get("fod", false):
			want = Vector3(sin(heading), 0, cos(heading)) * v
			u.yaw = rotate_toward(u.yaw, heading, 2.4 * dt)
		else:
			var old_yaw := u.yaw
			u.yaw = rotate_toward(u.yaw, heading, (0.5 if u.data.get("trk", false) else 0.7) * dt)
			u.aim_yaw += u.yaw - old_yaw
			want = Vector3(sin(u.yaw), 0, cos(u.yaw)) * v * maxf(0.0, cos(angle_difference(u.yaw, heading)))
		speed = v
	elif go:
		var band := _range_band(u)
		var k := 1.0 if d > float(band[1]) else (-1.0 if d < float(band[0]) else 0.0)
		var v := float(s.get("v", 3.0)) * (0.7 if ai.fuel_short else 1.0)
		if u.data.get("fod", false):   # 輕型：邊繞邊接近
			speed = v
			want = Vector3((player.pos.x - u.pos.x) / d * k + (player.pos.z - u.pos.z) / d * b.weave * 0.7, 0, (player.pos.z - u.pos.z) / d * k - (player.pos.x - u.pos.x) / d * b.weave * 0.7).normalized() * speed
			if u.vel.length() > 0.5:
				u.yaw = rotate_toward(u.yaw, atan2(u.vel.x, u.vel.z), 2.4 * dt)
		else:                          # 車體要先轉向目標才走得快；太近就倒車
			var support := "fs cm sn sc".contains(str(u.data.get("role", "x"))) and k < 0.0
			var kk := (-0.9 if support else -0.6) if k < 0.0 else k
			var f := kk * v * maxf(0.0, cos(angle_difference(u.yaw, bearing)))
			var old_yaw := u.yaw
			u.yaw = rotate_toward(u.yaw, bearing, (0.5 if u.data.get("trk", false) else 0.7) * dt)
			u.aim_yaw += u.yaw - old_yaw
			want = Vector3(sin(u.yaw), 0, cos(u.yaw)) * f
			speed = absf(f)
			if speed > 1.0 and randf() < dt * 6.0:
				ai.fx.dust(u.pos - Vector3(sin(u.yaw), 0, cos(u.yaw)) * 1.5, 2, 0.8)
	elif u.mobile and engine_ok and not b.squad.fighting and not settled:
		want = RoadMarch.step(u, b, dt, float(s.get("v", 3.0)) * (0.7 if ai.fuel_short else 1.0)) if RoadMarch.on(b.squad) else _patrol(u, b, dt)       # 行軍，或平時沿小隊的路線巡邏
		speed = want.length()
	b.wants = speed
	if not u.data.get("amph", false):
		want *= 1.0 - 0.4 * ai.map.terrain_data.slow(u.pos.x, u.pos.z)
	u.vel = u.vel.lerp(want, minf(1.0, dt * 2.0))
	u.pos.x += u.vel.x * dt
	u.pos.z += u.vel.z * dt
	if speed > 0.0 or u.vel.length() > 0.2:
		var all: Array = ai.units_near(u.pos)      # 只跟附近的單位、殘骸、座機比（不必把全場掃一遍）
		for i in Mover.block(u, 0.9 if u.data.get("fod", false) else 2.6, ai.map, all, dt):
			var p: Dictionary = ai.map.prop_info[i]
			ai.combat.hit_prop(i, Vector3(p.x, Gfx.height(p.x, p.z) + 1.2, p.z), 99.0, p.has("seg"), true)
	if mode == "obs":
		return                         # 觀測車沒有武器
	if mode == "flame":
		ai.gunnery._flame(u, b, dt, d)
		return
	ai.gunnery._emplacement(u, b, dt, d, bearing)
	# 車體機槍：28 公尺內另外掃射
	var mg: Part = u.parts.get("mg")
	if mg and mg.alive and mode != "mg" and b.squad.fighting and d < 28.0 and b.muzzle2:
		b.hull_mg -= dt
		if b.hull_mg < 0.0 and absf(angle_difference(u.yaw, bearing)) < 0.6:
			b.hull_mg_tick -= dt
			if b.hull_mg_tick <= 0.0:
				b.hull_mg_tick = 0.11
				var m := b.muzzle2.global_position
				ai.shots.fire(u, m, player.hull().center(), 0.045, 60.0, 26.0, 1.8)
				Sound.i.gatling(m, false)
			if b.hull_mg < -1.0:
				b.hull_mg = randf_range(2.5, 4.5)
	# 車體副砲（墓碑 7.5 公分短砲）：獨立裝填與開火（照舊版 game.js）
	var sc: Variant = s.get("sec")
	if sc is Dictionary and b.muzzle_h and b.squad.fighting and not ai.is_safe() and d < float(sc.rng):
		var sp_part: Part = u.parts.get(str(sc.part))
		if sp_part and sp_part.alive:
			if b.sec_cd < 0.0:
				b.sec_cd = randf_range(1.0, float(sc.cd))
			b.sec_cd -= dt
			if b.sec_cd <= 0.0 and absf(angle_difference(u.yaw, bearing)) < float(sc.arc):
				var m := b.muzzle_h.global_position
				var tp := player.hull().center()
				var eye := ai.gunnery._eye(u, b)
				ai.shots.fire(u, m, tp, float(sc.sp) * ai.gunnery._smoke(u) * (1.0 if eye else 2.0), float(sc.spd), float(sc.pen), float(sc.dmg), true)
				Gunfire.sound(m, Gunfire.tier(float(sc.dmg), true))
				if d < 50.0:
					ai.combat.shaken.emit(0.1)
				b.sec_cd = float(sc.cd) * ai.gunnery._feed(u)

