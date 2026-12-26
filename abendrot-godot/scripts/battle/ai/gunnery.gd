class_name Gunnery
extends RefCounted
## 敵方的射擊（接管火砲、工事，以及載具上的武器）：照各單位的規格表瞄準、等裝填、開火。
## 直射砲、速射砲、機槍、迫擊砲、火箭砲、海岸砲、噴火各有自己的打法；托布魯克坑的升降柱、PaK 40 換陣地也在這裡。
## 誰在交戰、看不看得到座機由 enemy_ai.gd 決定；載具怎麼走在 driving.gd。

var ai: EnemyAI

## 座機放煙幕時，28 公尺內的射手散布變 1.8 倍
func _smoke(u: Unit) -> float:
	return 1.8 if ai.combat.clock < ai.combat.player_smoke_until and u.pos.distance_to(ai.combat.player.pos) < 28.0 else 1.0

func _clamp_arc(u: Unit, b: EnemyAI.Brain) -> void:
	if b.spec.get("arc") != null:
		var arc := float(b.spec.arc)
		u.aim_yaw = u.yaw + clampf(angle_difference(u.yaw, u.aim_yaw), -arc, arc)

func _in_arc(u: Unit, b: EnemyAI.Brain, bearing: float) -> bool:
	return b.spec.get("arc") == null or absf(angle_difference(u.yaw, bearing)) < float(b.spec.arc) + 0.05

## 打一發之後：動力壞了就扣存量，扣完就失去戰力
func _used(u: Unit, b: EnemyAI.Brain) -> void:
	if not Spec.role_ok(u, "pow"):
		b.reserve -= 1
		if not Spec.armed(u, b.reserve):
			ai.combat.kill(u, false)

func _muzzle(u: Unit, b: EnemyAI.Brain) -> Vector3:
	return b.muzzle.global_position if b.muzzle else u.pos + Vector3(0, 2, 0)

## 接管火砲與工事
func _emplacement(u: Unit, b: EnemyAI.Brain, dt: float, d: float, bearing: float) -> void:
	var s := b.spec
	var player := ai.combat.player
	if not Spec.armed(u, b.reserve) or ai.is_safe():
		return
	var live := b.squad.fighting
	var turn := float(s.get("tr", 0)) if Spec.role_ok(u, "tur") else 0.0
	var eye := Spec.role_ok(u, "eye") and ai.combat.clock >= b.suppressed_until   # 被壓制時和觀測鏡壞掉一樣打不準
	var feed := 1.0 if Spec.role_ok(u, "feed") else 2.5
	var rng := float(s.get("rng", 0))
	var mode := str(s.get("mode", ""))
	var part: Part = player.parts.get(b.aim_part)
	var tp := part.center() if part and part.works() else player.hull().center()
	var crowd := sqrt(float(ai.fighting_near()))      # 同時交戰的越多，每台打得越慢
	if live and d < maxf(rng, float(s.get("see", 0))) + 40.0:
		u.wake()
	# 托布魯克坑：武器裝在升降柱上，交戰時才升出坑口，升到頂才能射擊
	if s.has("lift") and b.turret:
		var up := live and d < rng + 20.0
		b.lift = clampf(b.lift + (0.7 if up else -0.4) * dt, 0.0, 1.0)
		b.turret.position.y = b.turret_home.y + b.lift * float(s.lift) / 2.0
		if b.lift > 0.0 and b.lift < 1.0:
			u.wake()
		if up and b.lift < 1.0:
			return
	# PaK 40：每打兩發往旁邊挪幾公尺，移動中不能開火
	if s.has("shift") and not is_nan(b.shift_to) and b.turret:
		var step := signf(b.shift_to - b.shift_at) * minf(absf(b.shift_to - b.shift_at), 1.2 * dt)
		b.shift_at += step
		b.turret.position.x = b.turret_home.x + b.shift_at / 2.0
		if absf(b.shift_to - b.shift_at) < 0.05:
			b.shift_to = NAN
		if live and turn > 0.0:
			u.aim_at(tp, turn * 0.5, dt)
		return
	if mode == "obs":
		if live and d < float(s.get("see", 0)) and turn > 0.0:
			u.aim_at(tp, turn, dt)
		return
	if mode == "how":                 # 重砲：只把砲口轉過來，開火由戰區連動決定（battle/theater.gd）
		if ai.now() - ai.report_time < 10.0 and turn > 0.0:
			u.aim_yaw = rotate_toward(u.aim_yaw, bearing, turn * dt)
		return
	if mode == "gun" or mode == "auto":
		if not live or d > rng + 15.0 or not _in_arc(u, b, bearing):
			return
		var big: bool = s.get("big", false)
		var t := tp + player.vel * (d / float(s.spd)) * randf_range(0.3, 0.9)
		u.aim_at(t, turn, dt)
		_clamp_arc(u, b)
		if big or mode == "auto":
			u.pitch = maxf(u.pitch, -0.15)
		var off := absf(angle_difference(u.aim_yaw, atan2(t.x - u.pos.x, t.z - u.pos.z)))
		b.cooldown -= dt
		if d > rng:
			return
		if b.cooldown < 1.3 and not b.warned and off < 0.4:
			b.warned = true
			ai.combat.noted.emit(_muzzle(u, b), "反戰車砲瞄準" if big else "瞄準中", "r" if big else "y")
		var m := _muzzle(u, b)
		if mode == "auto":
			if b.cooldown > 0.0 or off > 0.12:
				return
			b.tick -= dt
			if b.tick > 0.0:
				return
			b.tick = float(s.get("mt", 0.15))
			if b.clip < 0:
				b.clip = int(s.get("clip", 6))
			b.clip -= 1
			ai.shots.fire(u, m, t, float(s.sp) * _smoke(u) * (1.0 if eye else 3.0), float(s.spd), float(s.pen), float(s.dmg))
			Gunfire.sound(m, Gunfire.tier(float(s.dmg), false))
			if b.clip <= 0:
				b.clip = int(s.get("clip", 6))
				b.cooldown = float(s.cd) * feed * crowd
				b.warned = false
				_used(u, b)
			return
		if b.cooldown <= 0.0 and off < (0.06 if big else 0.1):
			if d > 60.0 and not ai.line_of_sight(m, tp):
				b.cooldown = 0.8
				return
			b.cooldown = float(s.cd) * feed * randf_range(0.9, 1.15) * crowd
			b.warned = false
			b.aim_part = ["hull", "plL", "plR", "legL", "legR", "gat", "cannon", "plF"][randi() % 8]
			ai.shots.fire(u, m, t, float(s.sp) * _smoke(u) * (1.0 if eye else 3.0), float(s.spd), float(s.pen), float(s.dmg), true)
			Gunfire.sound(m, Gunfire.tier(float(s.dmg), true))
			if float(s.get("har", 0)) < 100.0:
				u.recoil = 1.5 if big else 1.1
			if s.has("shift"):
				b.shots += 1
				if b.shots % 2 == 0:
					b.shift_to = clampf(b.shift_at + (-1.0 if randf() < 0.5 else 1.0) * randf_range(3.0, float(s.shift)), -float(s.shift), float(s.shift))
					ai.combat.noted.emit(m + Vector3(0, 1.5, 0), "換陣地", "y")
			if d < 50.0:
				ai.combat.shaken.emit(0.1)
			_used(u, b)
		return
	if mode == "mg":
		if not live or d > rng or not _in_arc(u, b, bearing):
			return
		u.aim_at(tp, turn, dt)
		_clamp_arc(u, b)
		var off := absf(angle_difference(u.aim_yaw, bearing))
		b.burst -= dt
		if b.burst < -1.3:
			b.burst = randf_range(1.2, 2.0)
		if b.burst > 0.0 and off < 0.2:
			b.tick -= dt
			if b.tick <= 0.0:
				b.tick = float(s.get("mt", 0.1))
				var m := _muzzle(u, b)
				ai.shots.fire(u, m, tp, float(s.sp) * _smoke(u) * (1.0 if eye else 2.0), 70.0, float(s.pen), float(s.dmg))
				Sound.i.gatling(m, false)
				b.shots += 1
				if b.shots % 40 == 0:
					_used(u, b)
		return
	# 曲射：迫擊砲、火箭砲、海岸砲
	if d > rng or d < float(s.get("min", 0)):
		return
	if mode == "coast" and not _in_arc(u, b, bearing):
		return
	var see := float(s.get("see", 0))
	if live and d < see:
		b.sight_tick -= dt
		if b.sight_tick <= 0.0:
			b.sight_tick = 0.5
			b.sees = ai.line_of_sight(_muzzle(u, b), tp)
	else:
		b.sees = false
	var exact := b.sees or ai.observer_sees("fcp", 420.0) and mode == "coast" or ai.observer_sees("ost", 150.0)
	var reported := ai.now() - ai.report_time < 10.0
	if not exact and not reported:
		return
	var base := tp if exact else Vector3(ai.report_pos.x, Gfx.height(ai.report_pos.x, ai.report_pos.z) + 1.0, ai.report_pos.z)
	if turn > 0.0:
		u.aim_yaw = rotate_toward(u.aim_yaw, bearing, turn * dt)
		_clamp_arc(u, b)
	u.pitch = 0.7 if mode == "rock" else (0.25 if mode == "coast" else 0.0)
	u.wake()
	b.cooldown -= dt
	var he: Array = s.get("he", [5.0, 40.0])
	var scatter := float(s.get("sc", 8))
	var aimed := absf(angle_difference(u.aim_yaw, bearing)) < 0.15
	if mode == "rock":
		if b.salvo > 0:
			b.salvo_tick -= dt
			if b.salvo_tick > 0.0:
				return
			b.salvo_tick = float(s.get("st", 0.3))
			b.salvo -= 1
			var m := _muzzle(u, b)
			ai.rockets.launch(u, m, _fall_point(base, exact, scatter * (1.0 if eye else 2.0)), 0.7, false, float(he[0]), float(he[1]))
			ai.fx.smoke(m, 8, 1.4, Color(0.8, 0.78, 0.72), 3.0, 1.0, 1.6, 0.9)
			if b.salvo == 0:
				b.cooldown = float(s.cd) * crowd if Spec.role_ok(u, "feed") else 1e9
				_used(u, b)
			return
		if u.data.get("rkF") is Array:     # 火箭框：快要齊射與齊射中抬起來，打完放下
			var raise := b.cooldown < 4.0 or b.salvo > 0
			b.lift = clampf(b.lift + (0.5 if raise else -0.4) * dt, 0.0, 1.0)
			for path: NodePath in u.data.rkF:
				var frame := u.get_node_or_null(path) as Node3D
				if frame:
					frame.rotation.x = -(0.15 + 0.5 * b.lift)
		if b.cooldown < 4.0 and not b.warned and d < 60.0:
			b.warned = true
			ai.combat.noted.emit(_muzzle(u, b) + Vector3(0, 2, 0), "火箭砲裝填完成", "r")
		if b.cooldown <= 0.0 and aimed:
			b.salvo = int(s.get("salvo", 6))
			b.salvo_tick = 0.0
			b.warned = false
			ai.combat.announced.emit("火箭齊射來襲")
			Sound.i.tone(300, 140, 0.8, 0.06, "sawtooth")
		return
	if b.cooldown < 1.5 and not b.warned and d < 60.0:
		b.warned = true
		ai.combat.noted.emit(_muzzle(u, b) + Vector3(0, 1.5, 0), "海岸砲裝填" if mode == "coast" else str(s.get("wl", "迫擊砲裝填")), "y")
	if b.cooldown > 0.0 or not aimed:
		return
	b.warned = false
	var m := _muzzle(u, b)
	if mode == "mort":
		if _registered(base):
			scatter = minf(scatter, 3.0)
		var t := _fall_point(base, exact, scatter * (1.0 if eye else 2.0))
		b.cooldown = float(s.cd) * feed * randf_range(0.9, 1.2) * crowd
		var heavy: bool = s.get("blast", false)           # 陵寢列車砲
		ai.rockets.launch(u, m, t, 0.9 if heavy else 1.15, true, float(he[0]), float(he[1]))
		Sound.i.artillery(m, 1.8) if heavy else Sound.i.cannon(m, 0.7)
		Gunfire.lob(ai.fx, m, (t - m + Vector3(0, m.distance_to(t), 0)).normalized(), "coast" if heavy else "mort")
		ai.combat.noted.emit(t + Vector3(0, 1, 0), str(s.get("lbl", "迫擊砲落點")), "r")
		if heavy:
			ai.combat.shaken.emit(0.1)
			ai.combat.announced.emit("陵寢列車砲開火：注意紅色落點")
		_used(u, b)
	elif mode == "coast":
		var control := ai.observer_alive("fcp")     # 射擊指揮所還在，海岸砲才打得準
		var t := _fall_point(base, exact, scatter * (1.0 if control else 3.0) * (1.0 + d / 400.0))
		b.cooldown = float(s.cd) * feed * randf_range(0.95, 1.25) * 1.3
		ai.rockets.launch(u, m, t, 0.32, true, float(he[0]), float(he[1]))
		Sound.i.artillery(m, 1.6)
		Gunfire.lob(ai.fx, m, (t - m + Vector3(0, m.distance_to(t) * 0.3, 0)).normalized(), "coast")
		ai.combat.noted.emit(t + Vector3(0, 1, 0), "海岸砲落點", "r")
		_used(u, b)

## 迫擊砲預先標定過的點：灘頭通往內陸的谷口是必經之路，開戰前就試射量好諸元，所以特別準（照舊版：散布 3 公尺）
func _registered(at: Vector3) -> bool:
	for g: Array in MapGeo.draws:
		var x := float(g[0])
		if Vector2(at.x - x, at.z - MapGeo.cliff(x)).length() < 14.0:
			return true
	return false

## 落點：看得到座機就抓提前量，再加上散布
func _fall_point(base: Vector3, exact: bool, scatter: float) -> Vector3:
	var t := base + (ai.combat.player.vel * randf_range(0.4, 1.4) if exact else Vector3.ZERO)
	if Progress.has("mY"):               # 電子反制網：落點偏移 3～5 公尺
		var ea := randf() * TAU
		var er := randf_range(3.0, 5.0)
		t += Vector3(cos(ea) * er, 0, sin(ea) * er)
	var r := randf_range(0.0, scatter)
	var q := randf() * TAU
	t.x += cos(q) * r
	t.z += sin(q) * r
	t.y = Gfx.height(t.x, t.z)
	return t

## 噴火載具：30 公尺內往座機噴，一次噴 2.5 秒、停 2 秒（泵浦補壓）
func _flame(u: Unit, b: EnemyAI.Brain, dt: float, d: float) -> void:
	if not Spec.armed(u, b.reserve) or ai.is_safe() or not b.squad.fighting:
		return
	var tp := ai.combat.player.hull().center()
	var off := u.aim_at(tp, float(b.spec.get("tr", 0)) if Spec.role_ok(u, "tur") else 0.0, dt)
	u.pitch = maxf(u.pitch, 0.05)
	b.burst -= dt
	if b.burst < -2.0:
		b.burst = 2.5
	if d < float(b.spec.get("rng", 30)) and off < 0.25 and b.burst > 0.0:
		var m := _muzzle(u, b)
		var line := tp - m
		for i in 3:
			var q := m + line * randf()
			q.y += sin(PI * (q.distance_to(m) / maxf(line.length(), 0.01))) * 1.2
			ai.fx.fire(q, 0.9)
		b.tick -= dt
		if b.tick <= 0.0:
			b.tick = 0.22
			ai.shots.fire(u, m, tp, 0.05, 32.0, 60.0, 3.0, false, 0.0, 1.6, 3.0, false, false)
			Sound.i.noise(500, 0.3, 0.05, "lowpass", 200, m)
			if not b.warned:
				b.warned = true
				ai.combat.noted.emit(m, "噴火", "r")
	else:
		b.warned = false
