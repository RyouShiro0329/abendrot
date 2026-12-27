class_name AirAI
extends RefCounted
## 敵方飛行單位的行為（照舊版 mobile.js／game.js）：
## 報死鳥（觀測機）：繞著座機盤旋，連續看到 2.5 秒就替砲兵報座標，而且算一座會飛的觀測所。
## 渡鴉（俯衝攻擊機）：盤旋 → 拉開距離 → 對準後俯衝，用兩門機砲打頂部 → 拉起。
## 禿鷲 Geier（轟炸無人機，機場空襲用）：同樣的俯衝，但投兩枚炸彈，投完要飛走 25 秒補彈。
## 鬼臉天蛾、大黃蜂 Hornisse（攻擊直升機）：繞圈、機槍點射，每隔一陣子低空衝過座機頭上；天蛾會丟小炸彈，大黃蜂另有火箭莢艙。
## 機翼或旋翼被打掉就墜落，落地爆炸（9 公尺內的座機受傷）。飛行單位不受地面障礙物阻擋。
## 機身姿勢、低空揚塵與墜落的樣子在 flight_pose.gd，螺旋槳與旋翼在 units/rotor.gd；這裡只決定往哪飛、什麼時候打。

var ai: EnemyAI
var _falling := {}               # 正在墜落的單位 → 它怎麼翻、轉速剩多少（flight_pose.gd 用）

## 直升機兩種機型的數值
const HELI := {
	"th": {"alt": 9.0, "near": 36.0, "far": 28.0, "far_d": 60.0, "v_near": 9.0, "v_far": 9.0, "run_d": 70.0, "run_wait": [5.0, 9.0], "run_after": [9.0, 13.0], "run_back": 28.0, "run_v": 13.0, "run_alt": 6.0,
		"gun_d": 55.0, "gun_off": 0.3, "burst": 10, "gap": 0.1, "sp": 0.035, "spd": 85.0, "lead": 0.6, "pen": 22.0, "dmg": 2.6, "run_cd": 0.6, "bombs": true, "label": "低空掃射", "apart": 12.0},
	"v": {"alt": 13.0, "near": 42.0, "far": 30.0, "far_d": 70.0, "v_near": 8.0, "v_far": 12.0, "run_d": 75.0, "run_wait": [6.0, 10.0], "run_after": [11.0, 15.0], "run_back": 32.0, "run_v": 14.0, "run_alt": 8.5,
		"gun_d": 75.0, "gun_off": 0.15, "burst": 6, "gap": 0.12, "sp": 0.03, "spd": 90.0, "lead": 0.5, "pen": 45.0, "dmg": 8.0, "run_cd": 0.55, "bombs": false, "label": "俯衝掃射", "apart": 14.0},
}

func _crowd() -> float:
	return sqrt(float(ai.fighting_near()))

func _body(u: Unit) -> Vector3:
	return u.pos + Vector3(0, u.fly_height, 0)

## 每幀：一台飛行單位
func step(u: Unit, b: EnemyAI.Brain, dt: float, d: float, bearing: float) -> void:
	var m := b.mem
	if m.is_empty():
		m.merge({"speed": 0.0, "state": "circle", "t": randf_range(5.0, 9.0), "cd": randf_range(2.5, 3.5), "burst": 0, "tick": 0.0, "run": randf_range(5.0, 9.0), "mark": 0.0, "sight": 0.0,
			"bombs": 2, "side": 1.0, "pod": randf_range(10.0, 13.0), "lock": -1.0, "salvo": 0, "warned": false})
	if u.fly_height < 0.0:
		u.fly_height = float(u.data.get("bodyH", 10.0))
	if not u.mobile or not u.alive:
		return                         # 正在墜落，由 tick() 處理
	Rotor.spin(u, dt)
	var mid := str(u.data.get("mid", ""))
	_engine(u, m, dt, d, mid)
	if not b.squad.fighting or ai.is_safe():
		_idle(u, b, dt, mid == "th" or u.kind == "v")
	elif b.squad.info.has("pilot"):    # 有任務的飛機由派它的程式飛（列車砲的偵察機，battle/gun_recon.gd）
		b.squad.info.pilot.fly(u, b, dt, d)
	elif mid == "tv":
		_spotter(u, b, dt, d)
	elif mid == "rb":
		_diver(u, b, dt, d, bearing, false)
	elif u.kind == "b":
		_diver(u, b, dt, d, bearing, true)
	elif mid == "th" or u.kind == "v":
		_heli(u, b, dt, d, bearing, HELI["th" if mid == "th" else "v"])
	else:
		_orbit(u, b, ai.combat.player.pos, 40.0, 0.6, u.fly_height, 8.0, 0.7, dt)

## 每幀一次：被打下來的飛行單位往下掉、落地爆炸並解體（battle/wreckage.gd）、壓壞底下的東西
func tick(dt: float) -> void:
	var c := ai.combat
	for u: Unit in c.units + c.wrecks:
		if not is_instance_valid(u) or not u.data.get("air", false) or (u.alive and u.mobile) or u.has_meta("crashed"):
			continue
		if not _falling.has(u):
			_falling[u] = {}
			if not u.alive and u.burnt:
				Wreckage.shed(u, ai.fx, 0.8)      # 油料或彈藥在空中殉爆：翅膀、螺旋槳當場掉下來
		if not u.grounded():
			FlightPose.fall(u, _falling[u], ai.fx, dt)
			continue
		var speed := u.vel
		FlightPose.land(u)
		_falling.erase(u)
		u.set_meta("crashed", true)
		for i in ai.map.props_near(u.pos.x, u.pos.z):
			var p: Dictionary = ai.map.prop_info[i]
			if p.has("hp") and Vector2(p.x - u.pos.x, p.z - u.pos.z).length() < 4.0:
				c.hit_prop(i, u.pos + Vector3(0, 1, 0), 99.0, true)
		var at := u.pos + Vector3(0, 0.5, 0)
		var big := u.kind == "v" or u.kind == "b"     # 攻擊直升機、轟炸機：滿載的油料與彈藥一起炸；輕型機只有一小團火
		ai.fx.boom(at, 2.4 if big else 0.8)
		Sound.i.boom(at, 1.3 if big else 0.5)
		if big and c.player.alive and c.player.pos.distance_to(u.pos) < 9.0:
			c.splash(c.player, at, 8.0, 60.0, null, BattleStats.name_of(u) + " 墜機")
		if u.alive:
			c.kill(u, false)
		u.vel = speed
		Wreckage.crash(u, ai.fx, 0.7)
		u.vel = Vector3.ZERO

## 引擎聲聽得到多遠（公尺）。畫面邊緣的紅色方位箭頭也用這個距離：聽得到聲音，才知道它在哪個方向（ui/battle/pointers.gd）
static func hear_range(u: Unit) -> float:
	return 110.0 if u.kind == "v" else (100.0 if str(u.data.get("mid", "")) == "th" else 140.0)

static func is_heli(u: Unit) -> bool:
	return u.kind == "v" or str(u.data.get("mid", "")) == "th"

## 是不是正在攻擊座機：俯衝、低空衝過來掃射、火箭鎖定中
static func attacking(b: EnemyAI.Brain) -> bool:
	return b != null and (["dive", "run"].has(str(b.mem.get("state", ""))) or float(b.mem.get("lock", -1.0)) >= 0.0 or int(b.mem.get("salvo", 0)) > 0)

## 引擎聲：一連串很短的低音（直升機是「噗噗噗」的三角波，定翼機是比較尖的鋸齒波），離座機越近越大聲
func _engine(u: Unit, m: Dictionary, dt: float, d: float, mid: String) -> void:
	m.eng = float(m.get("eng", 0.0)) - dt
	if float(m.eng) > 0.0:
		return
	var at := _body(u)
	var far := hear_range(u)
	if u.kind == "v":
		m.eng = 0.12
		if d < far:
			Sound.i.tone(64, 44, 0.07, 0.05 * clampf(1.2 - d / far, 0.0, 1.0), "triangle", at)
	elif mid == "th":
		m.eng = 0.13
		if d < far:
			Sound.i.tone(58, 42, 0.08, 0.045 * clampf(1.2 - d / far, 0.0, 1.0), "triangle", at)
	else:
		m.eng = 0.07
		if d < far:
			Sound.i.tone(randf_range(95.0, 110.0), 80, 0.06, 0.03 * clampf(1.2 - d / far, 0.0, 1.0), "sawtooth", at)

## 定翼機的飛法：慢慢轉向目標點，速度與高度逐漸靠過去（爬升每秒最多 6 公尺、下降 10 公尺）
func _fly(u: Unit, b: EnemyAI.Brain, tx: float, tz: float, alt: float, v: float, rate: float, dt: float) -> void:
	var want := atan2(tx - u.pos.x, tz - u.pos.z)
	var turn := clampf(angle_difference(u.yaw, want) * 1.5, -rate, rate)
	u.yaw += turn * dt
	b.mem.speed = float(b.mem.speed) + (v - float(b.mem.speed)) * minf(1.0, dt * 0.8)
	u.vel = Vector3(sin(u.yaw), 0, cos(u.yaw)) * float(b.mem.speed)
	u.pos += u.vel * dt
	var climb := clampf(alt - u.fly_height, -10.0 * dt, 6.0 * dt)
	u.fly_height += climb
	u.climb = climb / maxf(dt, 0.001)
	u.aim_yaw = u.yaw
	FlightPose.wing(u, climb / maxf(dt, 0.001), turn)

func _orbit(u: Unit, b: EnemyAI.Brain, c: Vector3, radius: float, lead: float, alt: float, v: float, rate: float, dt: float) -> void:
	var a := atan2(u.pos.x - c.x, u.pos.z - c.z) + lead
	_fly(u, b, c.x + sin(a) * radius, c.z + cos(a) * radius, alt, v, rate, dt)

## 直升機的飛法：直接往目標點飄過去，機頭另外轉
func _hover(u: Unit, tx: float, tz: float, alt: float, v: float, face: float, dt: float) -> float:
	var to := Vector3(tx - u.pos.x, 0, tz - u.pos.z)
	var left := to.length()
	var want := to / left * v if left > 1.0 else Vector3.ZERO
	u.vel = u.vel.lerp(want, minf(1.0, dt * 1.6))
	u.pos += u.vel * dt
	var climb := clampf(alt - u.fly_height, -6.0 * dt, 5.0 * dt)
	u.fly_height += climb
	u.climb = climb / maxf(dt, 0.001)
	u.yaw = rotate_toward(u.yaw, face, 1.5 * dt)
	FlightPose.heli(u)
	FlightPose.wash(u, ai.fx, dt)
	return left

## 沒交戰：定翼機繞著巡邏點盤旋，直升機一個點一個點飛
func _idle(u: Unit, b: EnemyAI.Brain, dt: float, heli: bool) -> void:
	var route: Array = b.squad.info.get("r", [])
	var alt := float(u.data.get("bodyH", 10.0))
	if route.is_empty():
		if not heli:
			_orbit(u, b, u.pos + Vector3(sin(u.yaw + 1.2), 0, cos(u.yaw + 1.2)) * 50.0, 50.0, 0.6, alt, 10.0, 0.7, dt)
		return
	var w: Array = route[b.squad.waypoint % route.size()]
	var v := float(b.spec.get("v", 12.0))
	if heli:
		var slot := b.squad.members.find(u)
		if _hover(u, float(w[0]) + slot * 8.0, float(w[1]), alt, 5.0, atan2(u.vel.x, u.vel.z) if u.vel.length() > 0.5 else u.yaw, dt) < 6.0:
			b.squad.waypoint += 1
	else:
		_orbit(u, b, Vector3(float(w[0]), 0, float(w[1])), 50.0, 0.6, alt, v * 0.8, 0.7, dt)
		if randf() < 0.04 * dt:
			b.squad.waypoint += 1

## 報死鳥
func _spotter(u: Unit, b: EnemyAI.Brain, dt: float, d: float) -> void:
	var player := ai.combat.player
	var m := b.mem
	_orbit(u, b, player.pos, 70.0, 0.5, 30.0, 13.0, 0.5, dt)
	m.sight = float(m.sight) - dt
	if float(m.sight) > 0.0:
		return
	m.sight = 0.5
	if d < float(b.spec.get("see", 160.0)) and ai.line_of_sight(_body(u), player.hull().center()):
		m.mark = float(m.mark) + 0.5
		ai.spotter_time = ai.now()         # 看得到的時候，它就是一座觀測所
		if float(m.mark) >= 2.5:
			ai.report_time = ai.now()
			ai.report_pos = player.pos
			if not m.warned:
				m.warned = true
				ai.combat.noted.emit(_body(u), "座標標定完成", "r")
				ai.combat.announced.emit("報死鳥在頭上盤旋，替砲兵報你的座標")
				Sound.i.tone(1200, 900, 0.35, 0.07, "square")
				Morse.send(Morse.POSITION, b.squad.name, 0.45)
	else:
		m.mark = maxf(0.0, float(m.mark) - 1.0)
		if float(m.mark) <= 0.0:
			m.warned = false

## 渡鴉與禿鷲：盤旋 → 拉開 → 接近 → 俯衝 → 拉起（禿鷲投完彈還要飛走補彈）
func _diver(u: Unit, b: EnemyAI.Brain, dt: float, d: float, bearing: float, bomber: bool) -> void:
	var player := ai.combat.player
	var m := b.mem
	var high := 30.0 if bomber else 32.0
	m.t = float(m.t) - dt
	match str(m.state):
		"circle":
			_orbit(u, b, player.pos, 85.0 if bomber else 90.0, 0.7, high, 26.0, 0.7, dt)
			if float(m.t) <= 0.0:
				m.state = "in" if d > (95.0 if bomber else 100.0) else "out"
		"out":
			_fly(u, b, u.pos.x - sin(bearing) * 60.0, u.pos.z - cos(bearing) * 60.0, high, 28.0, 0.9, dt)
			if d > (130.0 if bomber else 140.0):
				m.state = "in"
		"in":
			_fly(u, b, player.pos.x, player.pos.z, high, 28.0, 0.9, dt)
			if not bomber and not Spec.role_ok(u, "gun"):      # 砲被打掉的渡鴉不會空手俯衝，留在上空盤旋
				m.state = "circle"
				m.t = 8.0
				return
			if absf(angle_difference(u.yaw, bearing)) < 0.25 and d < (130.0 if bomber else 140.0):
				m.state = "dive"
				ai.combat.noted.emit(_body(u), "俯衝轟炸" if bomber else "俯衝攻擊", "r")
				ai.combat.announced.emit("Geier 俯衝轟炸！" if bomber else "渡鴉俯衝：瞄準你的頂部裝甲")
				Sound.i.tone(520, 1150, 1.6, 0.07, "sawtooth")      # 俯衝警報
				Sound.i.tone(530, 1160, 1.6, 0.05, "square")
		"dive":
			var lead := player.pos + player.vel * (1.1 if bomber else 0.6)
			_fly(u, b, lead.x, lead.z, 10.0 if bomber else 7.0, 32.0 if bomber else 34.0, 0.45 if bomber else 0.7, dt)
			if bomber:
				if (d < 30.0 and u.fly_height < 15.0) or d < 10.0:
					for i in int(m.bombs):
						var t := lead + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
						t.y = Gfx.height(t.x, t.z)
						ai.rockets.launch(u, _body(u), t, 0.12, false, 7.0, 55.0)
						ai.combat.noted.emit(t + Vector3(0, 1, 0), "炸彈落點", "r")
					m.bombs = 0
					m.state = "pull"
					m.t = 5.0
			else:
				m.tick = float(m.tick) - dt
				if d > 14.0 and d < 75.0 and float(m.tick) <= 0.0 and b.muzzle and Spec.role_ok(u, "gun"):
					m.tick = 0.32
					m.side = -float(m.side)
					var from := b.muzzle.global_position + Vector3(cos(u.yaw), 0, -sin(u.yaw)) * 1.6 * float(m.side)
					ai.shots.fire(u, from, player.hull().center() + player.vel * 0.6, 0.025, 95.0, 70.0, 30.0, true)      # 抓 0.6 秒的前置量：站著不動會中，橫著跑才躲得掉
					Gunfire.sound(from, Gunfire.tier(30.0, true))
				if d < 16.0 or u.fly_height < 9.0:
					m.state = "pull"
					m.t = 4.0
		"pull":
			_fly(u, b, u.pos.x + sin(u.yaw) * 60.0, u.pos.z + cos(u.yaw) * 60.0, 32.0, 30.0, 0.7, dt)
			if float(m.t) <= 0.0:
				if bomber:
					m.state = "away"
					m.t = 25.0
					ai.combat.noted.emit(_body(u), "返航補彈", "y")
				else:
					m.state = "circle"
					m.t = randf_range(6.0, 10.0) * _crowd()
		"away":
			_fly(u, b, player.pos.x - sin(bearing) * 170.0, player.pos.z - cos(bearing) * 170.0, 40.0, 28.0, 0.7, dt)
			if float(m.t) <= 0.0:
				m.bombs = 2
				m.state = "circle"
				m.t = randf_range(4.0, 7.0) * _crowd()

## 攻擊直升機
func _heli(u: Unit, b: EnemyAI.Brain, dt: float, d: float, bearing: float, k: Dictionary) -> void:
	var player := ai.combat.player
	var m := b.mem
	var running := str(m.state) == "run"
	m.run = float(m.run) - dt
	if running:
		var t: Vector3 = m.to
		var left := _hover(u, t.x, t.z, float(k.run_alt), float(k.run_v), atan2(u.vel.x, u.vel.z) if u.vel.length() > 1.0 else u.yaw, dt)
		if k.bombs and int(m.bombs) > 0 and d < 7.0:
			for i in 2:
				var p := player.pos + Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5))
				ai.rockets.launch(u, _body(u), p, 0.12, false, 5.0, 40.0)
			m.bombs = 0
			ai.combat.noted.emit(_body(u), "炸彈", "r")
		if left < 4.0 or float(m.run) < -12.0:
			m.state = "circle"
			m.bombs = 2
			m.run = randf_range(k.run_after[0], k.run_after[1]) * _crowd()
	else:
		var far := d > float(k.far_d)
		var radius := float(k.far) if far else float(k.near)
		var a := atan2(u.pos.x - player.pos.x, u.pos.z - player.pos.z) + 0.5
		_hover(u, player.pos.x + sin(a) * radius, player.pos.z + cos(a) * radius, float(k.alt), float(k.v_far) if far else float(k.v_near), bearing, dt)
		if float(m.run) <= 0.0:
			if d < float(k.run_d):
				m.state = "run"
				m.to = player.pos + Vector3(sin(bearing), 0, cos(bearing)) * float(k.run_back)
				ai.combat.noted.emit(_body(u), str(k.label), "r")
			else:
				m.run = randf_range(k.run_wait[0], k.run_wait[1])
	for o in ai.combat.units:              # 和別的飛行單位保持間隔
		if o != u and o.data.get("air", false) and o.pos.distance_to(u.pos) < float(k.apart):
			var away := (u.pos - o.pos).normalized() if u.pos.distance_to(o.pos) > 0.1 else Vector3.RIGHT
			u.pos += Vector3(away.x, 0, away.z) * 3.0 * dt
	# 機槍／機砲塔：一串一串點射
	var has_turret := u.kind == "v"
	var off := u.aim_at(player.hull().center(), 2.0, dt) if has_turret else absf(angle_difference(u.yaw, bearing))
	if not has_turret:
		u.aim_yaw = u.yaw
	m.cd = float(m.cd) - dt
	m.tick = float(m.tick) - dt
	var gun_ok := (not u.parts.has("gun") or (u.parts["gun"] as Part).alive) and (not u.parts.has("tur") or (u.parts["tur"] as Part).alive)
	if int(m.burst) <= 0 and float(m.cd) <= 0.0 and d < float(k.gun_d) and off < float(k.gun_off) and gun_ok:
		m.burst = int(k.burst)
		m.cd = randf_range(2.5, 3.5) * _crowd() * (float(k.run_cd) if running else 1.0)
	if int(m.burst) > 0 and float(m.tick) <= 0.0 and b.muzzle:
		m.tick = float(k.gap)
		m.burst = int(m.burst) - 1
		var from := b.muzzle.global_position
		ai.shots.fire(u, from, player.hull().center() + player.vel * (d / float(k.spd) * float(k.lead)), float(k.sp), float(k.spd), float(k.pen), float(k.dmg))
		Sound.i.gatling(from, false)
	if u.kind != "v" or not (u.data.get("muzP") is Dictionary):
		return
	# 大黃蜂的火箭莢艙：鎖定 2.6 秒後齊射 6 發
	m.pod = float(m.pod) - dt
	if float(m.lock) < 0.0 and float(m.pod) <= 0.0 and d < 75.0:
		m.lock = 2.6
		ai.combat.noted.emit(_body(u), "火箭鎖定", "r")
	if float(m.lock) >= 0.0:
		m.lock = float(m.lock) - dt
		if float(m.lock) < 0.0:
			m.salvo = 6
			m.pod = randf_range(10.0, 13.0)
	if int(m.salvo) > 0 and float(m.tick) <= 0.0:
		var pods := []
		for key: String in u.data.muzP:
			var part: Part = u.parts.get(key)
			if part and part.alive:
				pods.append(u.data.muzP[key])
		m.salvo = int(m.salvo) - 1
		if not pods.is_empty():
			var muzzle := u.get_node_or_null(pods[int(m.salvo) % pods.size()]) as Node3D
			if muzzle:
				ai.rockets.launch(u, muzzle.global_position, player.pos + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), 0.2)
