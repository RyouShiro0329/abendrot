class_name Gunnery
extends RefCounted
## 敵方的射擊（接管火砲、工事，以及載具上的武器）：照各單位的規格表瞄準、等裝填、開火。
## 直射砲、速射砲、機槍、迫擊砲、火箭砲、海岸砲、噴火各有自己的打法；托布魯克坑的升降柱、PaK 40 換陣地也在這裡。
## 誰在交戰、看不看得到座機由 enemy_ai.gd 決定；載具怎麼走在 driving.gd。

var ai: EnemyAI

## 座機放煙幕時，28 公尺內的射手散布變 1.8 倍
func _smoke(u: Unit) -> float:
	return 1.8 if ai.combat.clock < ai.combat.player_smoke_until and u.pos.distance_to(ai.combat.player.pos) < 28.0 else 1.0

const HEAVE := 0.5               # 整門砲轉向的速度是砲架轉速的幾倍（要抬架尾、挪槍架，比搖方向輪慢，繞到側面還是佔便宜）
const OVER_BELLY := 0.2          # 重榴彈砲平射瞄車體中心上方幾公尺：座機車體底下、兩腿之間是空的，瞄正中央時飛低的砲彈會從胯下穿過去（實測 58 發有 13 發）

func _facing(u: Unit, b: EnemyAI.Brain) -> float:
	return u.yaw if (not u.is_static or is_nan(b.facing)) else b.facing

func _clamp_arc(u: Unit, b: EnemyAI.Brain) -> void:
	if b.spec.get("arc") != null:
		var arc := float(b.spec.arc)
		var f := _facing(u, b)
		u.aim_yaw = f + clampf(angle_difference(f, u.aim_yaw), -arc, arc)

## 打不打得到那個方向。只有從射口往外打的砲廓與無砲塔／有限射界機動載具會打不到；露天固定砲位可以整門轉過去
func _in_arc(u: Unit, b: EnemyAI.Brain, bearing: float) -> bool:
	if b.spec.get("arc") == null:
		return true
	if u.is_static and not Spec.casemate(u):
		return true
	return absf(angle_difference(_facing(u, b), bearing)) < float(b.spec.arc) + 0.05

## 露天的固定砲位：目標在砲架轉得到的範圍外，就把整門砲慢慢轉過去（主人 2026-12-26：沙包後面的機槍明明很空曠卻不會轉過來射）。機動載具由 driving.gd 轉車身，不動虛擬 facing。
func _lay(u: Unit, b: EnemyAI.Brain, bearing: float, turn: float, dt: float) -> void:
	if b.spec.get("arc") == null or Spec.casemate(u) or not u.is_static:
		return
	var f := _facing(u, b)
	if absf(angle_difference(f, bearing)) > float(b.spec.arc) * 0.9:
		b.facing = rotate_toward(f, bearing, turn * HEAVE * dt)

## 打一發之後：動力壞了就扣存量，扣完就失去戰力
func _used(u: Unit, b: EnemyAI.Brain) -> void:
	if not Spec.role_ok(u, "pow"):
		b.reserve -= 1
		if not Spec.armed(u, b.reserve):
			ai.combat.kill(u, false)

## 瞄得準：被壓制時和觀測鏡壞掉一樣打不準
func _eye(u: Unit, b: EnemyAI.Brain) -> bool:
	return Spec.role_ok(u, "eye") and ai.combat.clock >= b.suppressed_until

## 供彈機構壞了，裝填變慢
func _feed(u: Unit) -> float:
	return 1.0 if Spec.role_ok(u, "feed") else 2.5

## 同時交戰的越多，每台打得越慢
func _crowd() -> float:
	return sqrt(float(ai.fighting_near()))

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
	var eye := _eye(u, b)
	var feed := _feed(u)
	var mode := str(s.get("mode", ""))
	var near := Spec.direct(u)
	var rng := float(near.get("rng", s.get("rng", 0)))
	var part: Part = player.parts.get(b.aim_part)
	var tp := part.center() if part and part.works() else player.hull().center()
	var crowd := _crowd()
	if live and d < maxf(rng, Spec.see(u)) + 40.0:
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
	if mode == "how":                 # 重砲：座機走到跟前就放平直接打；遠的只把砲口轉過去，開火由戰區連動決定（battle/theater.gd）
		if live and not near.is_empty() and d < rng + 15.0:
			_gun(u, b, near, dt, d, bearing, float(near.tr) if turn > 0.0 else 0.0)
		elif ai.now() - ai.report_time < 10.0 and turn > 0.0:
			u.aim_yaw = rotate_toward(u.aim_yaw, bearing, turn * dt)
		return
	if mode == "gun" or mode == "auto":
		_gun(u, b, s, dt, d, bearing, turn)
		return
	if mode == "mg":
		if not live or d > rng or not _in_arc(u, b, bearing) or not Spec.role_ok(u, "gun"):      # 哨站的機槍壞了，還有探照燈
			return
		_lay(u, b, bearing, turn, dt)
		u.aim_at(tp, turn, dt)
		_clamp_arc(u, b)
		var off := absf(angle_difference(u.aim_yaw, bearing))
		b.burst -= dt
		if b.burst < -1.3:
			b.burst = randf_range(1.2, 2.0)
		if b.burst > 0.0 and off < 0.2:
			b.tick -= dt
			if b.tick <= 0.0:
				b.tick = float(s.get("mt", 0.1)) * feed
				var m := _muzzle(u, b)
				ai.shots.fire(u, m, tp, float(s.sp) * _smoke(u) * (1.0 if eye else 2.0), 70.0, float(s.pen), float(s.dmg))
				Sound.i.gatling(m, false)
				b.next_barrel()
				b.shots += 1
				if b.shots % 40 == 0:
					_used(u, b)
		return
	# 曲射：迫擊砲、火箭砲、海岸砲。裝填隨時在進行，不必等有人回報座標；火箭一旦點火就停不下來，沒人回報也照原來的座標打完
	b.cooldown -= dt
	var salvo := mode == "rock" and b.salvo > 0
	if not salvo and not Spec.in_reach(s, d):
		return
	if mode == "coast" and not _in_arc(u, b, bearing):
		return
	var see := float(s.get("see", 0))
	if live and d < see:
		b.sight_tick -= dt
		if b.sight_tick <= 0.0:
			b.sight_tick = 0.5
			b.sees = ai.line_of_sight(_muzzle(u, b), tp)
			if b.sees and b.squad.fighting:
				ai.contact.seen(u)
	else:
		b.sees = false
	var exact := b.sees or ai.observer_sees("fcp", 420.0) and mode == "coast" or ai.observer_sees("ost", 150.0)
	var reported := ai.now() - ai.report_time < 10.0
	if not exact and not reported and not salvo:
		return
	if exact or reported:
		if ai.now() - float(b.mem.get("told", -1e9)) > LOST:      # 剛收到新的座標：先算諸元，不會一露面砲彈就來
			b.cooldown = maxf(b.cooldown, randf_range(1.5, 4.0))
		b.mem.told = ai.now()
		b.mem.aim = tp if exact else Vector3(ai.report_pos.x, Gfx.height(ai.report_pos.x, ai.report_pos.z) + 1.0, ai.report_pos.z)
	var base: Vector3 = b.mem.aim
	if turn > 0.0:
		u.aim_yaw = rotate_toward(u.aim_yaw, bearing, turn * dt)
		_clamp_arc(u, b)
	u.pitch = 0.7 if mode == "rock" else (0.25 if mode == "coast" else 0.0)
	u.wake()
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
			b.next_barrel()
			if b.salvo == 0:
				b.cooldown = float(s.cd) * (1.0 if u.is_static else crowd) if Spec.role_ok(u, "feed") else 1e9      # 後方的火箭陣地離戰場很遠，前線多熱鬧都不影響裝填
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
		if b.cooldown <= 0.0 and aimed and (not u.is_static or _my_turn(b)):
			b.salvo = int(s.get("salvo", 6))
			b.salvo_tick = 0.0
			b.warned = false
			ai.combat.announced.emit("火箭齊射來襲")
			Sound.i.alert("howl", 0.32)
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
		ai.rockets.launch(u, m, t, 1.15, true, float(he[0]), float(he[1]))
		Sound.i.cannon(m, 0.7)
		Gunfire.lob(ai.fx, m, (t - m + Vector3(0, m.distance_to(t), 0)).normalized(), Gunfire.lob_style(s))
		ai.combat.noted.emit(t + Vector3(0, 1, 0), str(s.get("lbl", "迫擊砲落點")), "r")
		_used(u, b)
	elif mode == "coast":
		var control := ai.observer_alive("fcp")     # 射擊指揮所還在，海岸砲才打得準
		var t := _fall_point(base, exact, scatter * (1.0 if control else 3.0) * (1.0 + d / 400.0))
		b.cooldown = float(s.cd) * feed * randf_range(0.95, 1.25) * 1.3
		ai.rockets.launch(u, m, t, 0.32, true, float(he[0]), float(he[1]))
		Sound.i.artillery(m, 1.6)
		Gunfire.lob(ai.fx, m, (t - m + Vector3(0, m.distance_to(t) * 0.3, 0)).normalized(), Gunfire.lob_style(s))
		ai.combat.noted.emit(t + Vector3(0, 1, 0), "海岸砲落點", "r")
		_used(u, b)

## 火箭陣地輪流齊射：同一個陣地的幾門一起打算一輪，下一輪（不管哪個陣地）至少隔 SPREAD 秒，中間是玩家的喘息時間
const SPREAD := 60.0
const LOST := 5.0                # 這麼久沒有座標，再收到就要重新算諸元
var _battery: Squad
var _volley := -1e9

func _my_turn(b: EnemyAI.Brain) -> bool:
	if ai.now() - _volley < 8.0 and _battery == b.squad:
		return true
	if ai.now() - _volley < SPREAD:
		return false
	_battery = b.squad
	_volley = ai.now()
	return true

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

## 直射砲與機關砲：轉過去、算提前量、等裝填、開火。s 規格（平時就是單位的規格表，榴彈砲平射時是 Spec.DIRECT）、turn 轉速
func _gun(u: Unit, b: EnemyAI.Brain, s: Dictionary, dt: float, d: float, bearing: float, turn: float) -> void:
	var auto := str(s.get("mode", "")) == "auto"
	var player := ai.combat.player
	var rng := float(s.get("rng", 0))
	if not b.squad.fighting or d > rng + 15.0:
		return
	if not _in_arc(u, b, bearing):
		_clamp_arc(u, b)
		return
	var part: Part = player.parts.get(b.aim_part)
	var tp := part.center() if part and part.works() else player.hull().center()
	if not Spec.direct(u).is_empty():
		tp.y += OVER_BELLY
	var eye := _eye(u, b)
	var feed := _feed(u)
	var crowd := _crowd()
	var big: bool = s.get("big", false)
	var t := tp + player.vel * (d / float(s.spd)) * randf_range(0.3, 0.9)
	_lay(u, b, bearing, turn, dt)
	u.aim_at(t, turn, dt)
	_clamp_arc(u, b)
	if big or auto:
		u.pitch = maxf(u.pitch, -float(s.get("dn", 0.15)))      # dn＝砲口最低能壓幾弧度（Opel 要掃得過自己的車頂）
	var at := b.turret.global_position if b.turret else u.pos       # PaK 40 會往旁邊挪，從砲現在的位置算才知道對準了沒
	var off := absf(angle_difference(u.aim_yaw, atan2(t.x - at.x, t.z - at.z)))
	b.cooldown -= dt
	if d > rng:
		return
	if b.cooldown < 1.3 and not b.warned and off < 0.4:
		b.warned = true
		ai.combat.noted.emit(_muzzle(u, b), "反戰車砲瞄準" if big else "瞄準中", "r" if big else "y")
	var m := _muzzle(u, b)
	if auto:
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
		b.next_barrel()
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
		# 十幾秒才一發的重榴彈砲平射時瞄車體正中央，不賭手臂這種小目標；裝填快的砲才輪流挑部位打
		b.aim_part = "hull" if not Spec.direct(u).is_empty() else _next_spot(m)
		var burst: Array = s.get("burst", [3.0, 0.0])       # 榴彈平射：[爆風半徑, 爆風傷害]
		ai.shots.fire(u, m, t, float(s.sp) * _smoke(u) * (1.0 if eye else 3.0), float(s.spd), float(s.pen), float(s.dmg), true, float(burst[1]), 0.0, float(burst[0]))
		Gunfire.sound(m, Gunfire.HEAVY if s.has("burst") else Gunfire.tier(float(s.dmg), true))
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

## 裝填快的砲下一發瞄哪個部位：只挑露出來的。座機半身在樹籬後面，就打露在上面的，不會一直往樹籬上打；
## 整台都被擋住才照樣挑一個，把遮蔽物轟開。中心和往下 0.3 公尺都看得到才算露出來，免得剛好擦到樹籬頂
const SPOTS: Array[String] = ["hull", "plL", "plR", "legL", "legR", "gat", "cannon", "plF"]

func _next_spot(m: Vector3) -> String:
	var me := ai.combat.player
	var open := SPOTS.filter(func(k: String) -> bool:
		var q: Part = me.parts.get(k)
		return q != null and q.works() and ai.line_of_sight(m, q.center()) and ai.line_of_sight(m, q.center() - Vector3(0, 0.3, 0)))
	if open.is_empty():
		return SPOTS[randi() % SPOTS.size()]
	return open[randi() % open.size()]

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
			Sound.i.play("flame", 0.4, 1.0, m)
			if not b.warned:
				b.warned = true
				ai.combat.noted.emit(m, "噴火", "r")
	else:
		b.warned = false
