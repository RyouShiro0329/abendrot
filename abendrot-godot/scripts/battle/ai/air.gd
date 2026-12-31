class_name AirAI
extends RefCounted
## 敵方飛行單位的行為（照舊版 mobile.js／game.js）：
## 報死鳥（彈著觀測機）：繞著座機盤旋，連續看到 2.5 秒就開始替砲兵觀測彈著（spotting.gd）。
## 渡鴉（俯衝攻擊機）：盤旋 → 拉開距離 → 對準後俯衝，用兩邊機翼下的機砲莢艙輪流打頂部 → 拉起。打掉一具莢艙就只剩一半的火力。
## 禿鷲 Geier（轟炸無人機，機場空襲用）：同樣的俯衝，但投兩枚炸彈，投完要飛走 25 秒補彈。
## 鬼臉天蛾（攻擊直升機）：繞圈、機頭槍塔點射，每隔一陣子低空衝過座機頭上丟小炸彈。
## 大黃蜂 Hornisse（第三代攻擊直升機）：離座機三、四十公尺繞圈，機砲點射與火箭齊射輪流；座機走近就邊橫移邊退開，不衝過頭上
## （主人 2026-12-29：「保持距離用機槍跟火箭攻擊玩家就好了 雙螺旋槳為了投彈才需要俯衝」）。
## 盤旋都繞著座機；要俯衝、投彈、開火之前挑離自己最近的打，座機或上岸的友軍戰車（prey.gd，主人 2026-12-31：「讓他們跟玩家一樣會被打」）。
## 返航（mem.home＝機場在哪）：飛離座機、降低高度，到了就標 mem.landed，由派它的程式收掉（battle/air_raid.gd、battle/gun_recon.gd）。
## 機翼或旋翼被打掉就墜落，落地爆炸（9 公尺內的座機受傷）。飛行單位不受地面障礙物阻擋。
## 機身姿勢、低空揚塵與墜落的樣子在 flight_pose.gd，螺旋槳與旋翼在 units/rotor.gd；這裡只決定往哪飛、什麼時候打。

const CLEAR := 200.0             # 返航的飛機離座機這麼遠才消失，不在眼前憑空不見

var ai: EnemyAI
var _falling := {}               # 正在墜落的單位 → 它怎麼翻、轉速剩多少（flight_pose.gd 用）

## 平常離地幾公尺。樹和民房高約 11 公尺、教堂 21 公尺：巡航要在這上面，攻擊時最低也不能低於樹頂，不然會穿過樹冠和屋頂
## （主人 2026-12-29：「現在的飛行單位感覺有點太多貼地面了 我覺得可以合理的調整一下」）。也不要再高：平常的視角往下看，越高越容易跑出畫面上緣，挨打卻看不到是誰。把關：tests/air-height.gd。直升機的在下面 HELI
const HIGH := {"tv": 32.0, "rb": 34.0, "geier": 32.0}
const CLEAR_OF := 12.0            # 低飛時離前方的地面至少這麼高：正好在樹頂上面
const DIVE_LOW := {"rb": 13.0, "geier": 13.0}      # 俯衝最低降到多高

## 直升機兩種機型的數值。near／far：繞圈時往多遠的圓上飛（實際穩定在比 near 少幾公尺的地方；離座機超過 far_d 才用 far 趕過來），v_near／v_far 是那時的速度。
## rest：每隔幾秒點射一串（從這一串開始打算到下一串）。bombs：掛了小炸彈，每隔一陣子要衝過座機頭上投彈（run_* 都是那一段）。
## keep、v_back：座機走進 keep 公尺內就邊橫移邊退開，越近越快，最快 v_back。座機走得再快也追不到它底下（平常每秒 5.4 公尺、最快約 9）。把關：tests/air-raid.gd 的 range
const HELI := {
	"th": {"alt": 14.6, "near": 36.0, "far": 28.0, "far_d": 60.0, "v_near": 9.0, "v_far": 9.0, "run_d": 70.0, "run_wait": [5.0, 9.0], "run_after": [9.0, 13.0], "run_back": 28.0, "run_v": 13.0, "run_alt": 12.5,
		"gun_d": 55.0, "gun_off": 0.3, "burst": 10, "gap": 0.1, "sp": 0.035, "spd": 85.0, "lead": 0.6, "rest": [2.5, 3.5], "pen": 22.0, "dmg": 2.6, "run_cd": 0.6, "bombs": true, "label": "低空掃射", "apart": 12.0},
	"v": {"alt": 18.0, "near": 42.0, "far": 30.0, "far_d": 70.0, "v_near": 8.0, "v_far": 12.0, "keep": 35.0, "v_back": 14.0,
		"gun_d": 75.0, "gun_off": 0.15, "burst": 6, "gap": 0.12, "sp": 0.03, "spd": 90.0, "lead": 0.5, "rest": [1.5, 2.1], "pen": 45.0, "dmg": 8.0, "bombs": false, "apart": 14.0},
}

## 渡鴉的兩具機砲莢艙：每門 gap 秒一發，兩門輪流
const DIVE := {"gap": 0.64, "pen": 70.0, "dmg": 30.0, "spd": 95.0, "sp": 0.025}
## 投彈：左右兩枚同時放
const BOMB := {"count": 2, "gap": 0.0}
## 大黃蜂的火箭莢艙：一次 6 發，up 發射仰角
const PODS := {"count": 6, "gap": 0.15, "up": 0.2}

func _crowd() -> float:
	return sqrt(float(ai.fighting_near()))

func _body(u: Unit) -> Vector3:
	return u.pos + Vector3(0, u.fly_height, 0)

## 每幀：一台飛行單位
func step(u: Unit, b: EnemyAI.Brain, dt: float, d: float, bearing: float) -> void:
	var m := b.mem
	if m.is_empty():
		m.merge({"speed": 0.0, "state": "circle", "t": randf_range(5.0, 9.0), "cd": randf_range(2.5, 3.5), "burst": 0, "tick": 0.0, "run": randf_range(5.0, 9.0), "mark": 0.0, "sight": 0.0,
			"bombs": 2, "pod": randf_range(10.0, 13.0), "lock": -1.0, "salvo": 0, "warned": false})
	if u.fly_height < 0.0:
		u.fly_height = cruise(u)
	if not u.mobile or not u.alive:
		return                         # 正在墜落，由 tick() 處理
	Rotor.spin(u, dt)
	var mid := flies_as(u)
	_engine(u, dt, d, mid)
	if m.has("over"):
		_linger(u, b, dt)
	elif not b.squad.fighting or ai.is_safe():
		_idle(u, b, dt, mid == "th" or u.kind == "v")
	elif m.has("home"):
		_go_home(u, b, dt)
	elif b.squad.info.has("pilot"):    # 有任務的飛機由派它的程式飛（列車砲的偵察機，battle/gun_recon.gd）
		b.squad.info.pilot.fly(u, b, dt, d)
	elif mid == "tv":
		_spotter(u, b, dt, d)
	elif mid == "rb":
		_diver(u, b, dt, d, bearing, false)
	elif u.kind == "b":
		_diver(u, b, dt, d, bearing, true)
	elif mid == "th" or u.kind == "v":
		_heli(u, b, dt, d, bearing, HELI["v" if u.kind == "v" else "th"])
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
				c.hit_prop(i, u.pos + Vector3(0, 1, 0), 99.0, true, false, Vector3(p.x - u.pos.x, 0, p.z - u.pos.z))
		var at := u.pos + Vector3(0, 0.5, 0)
		var big := u.kind == "v" or u.kind == "b"     # 攻擊直升機、轟炸機：滿載的油料與彈藥一起炸；輕型機只有一小團火
		ai.fx.boom(at, 2.4 if big else 0.8)
		if big and c.player.alive and c.player.pos.distance_to(u.pos) < 9.0:
			c.splash(c.player, at, 8.0, 60.0, null, BattleStats.name_of(u) + " 墜機")
		if big:
			c.blast_allies(at, 8.0, 60.0)
		if u.alive:
			c.kill(u, false)
		u.vel = speed
		Wreckage.crash(u, ai.fx, 0.7)
		u.vel = Vector3.ZERO

## 引擎聲聽得到多遠（公尺）。畫面邊緣的紅色方位箭頭也用這個距離：聽得到聲音，才知道它在哪個方向（ui/battle/pointers.gd）
static func hear_range(u: Unit) -> float:
	return 110.0 if u.kind == "v" else (100.0 if flies_as(u) == "th" else 140.0)

## 平常飛多高
static func cruise(u: Unit) -> float:
	if is_heli(u):
		return float(HELI["v" if u.kind == "v" else "th"].alt)
	return float(HIGH.get("geier" if u.kind == "b" else flies_as(u), u.data.get("bodyH", 10.0)))

static func is_heli(u: Unit) -> bool:
	return u.kind == "v" or flies_as(u) == "th"

## 直升機機槍的穿深與傷害（pen、dmg）：有自己規格的照規格，大黃蜂照上面的表
static func bite(u: Unit) -> Dictionary:
	return HELI.v if u.kind == "v" else Spec.of(u)

## 照哪一種的飛法：報死鳥與鬼臉天蛾的試做版本（第三代）沿用原本的行為，規格另計（abendrot-game/mobile.js 的 fly）
static func flies_as(u: Unit) -> String:
	return str(Spec.of(u).get("fly", u.data.get("mid", "")))

## 是不是正在攻擊座機（打友軍的不算）：俯衝、低空衝過來掃射、火箭鎖定中
static func attacking(b: EnemyAI.Brain) -> bool:
	return b != null and b.foe == null and (["dive", "run"].has(str(b.mem.get("state", ""))) or float(b.mem.get("lock", -1.0)) >= 0.0 or int(b.mem.get("salvo", 0)) > 0)

## 引擎聲：旋翼機的拍打聲、螺旋槳飛機的轟鳴（audio/engines.gd），離座機越近越大聲。雙旋翼的比較大架，聲音沉一點
func _engine(u: Unit, dt: float, d: float, mid: String) -> void:
	var gain := clampf(1.2 - d / hear_range(u), 0.0, 1.0)
	if u.kind == "v":
		Sound.i.engine(u.get_instance_id(), "heli", gain, 1.0, _body(u), dt)
	elif mid == "th":
		Sound.i.engine(u.get_instance_id(), "heli", gain, 0.84, _body(u), dt)
	else:
		Sound.i.engine(u.get_instance_id(), "prop", gain, 1.0, _body(u), dt)
		_scream(u, dt, gain)

## 俯衝時的尖嘯：從那架飛機身上發出，越衝越尖，拉起後慢慢收掉。渡鴉比較小架，聲音高一點
func _scream(u: Unit, dt: float, gain: float) -> void:
	var b := ai.brain(u)
	var m := b.mem
	var diving := str(m.state) == "dive" and b.squad.fighting and not m.has("home")
	var s := move_toward(float(m.get("scream", 0.0)), 1.0 if diving else 0.0, dt * (0.35 if diving else 0.8))
	m.scream = s
	if s > 0.0:
		Sound.i.engine(-u.get_instance_id(), "dive", gain * minf(1.0, s * 4.0), (1.12 if flies_as(u) == "rb" else 1.0) * (1.0 + 0.35 * s), _body(u), dt)

## 定翼機的飛法：慢慢轉向目標點，速度與高度逐漸靠過去（爬升每秒最多 6 公尺、下降 10 公尺）
func _fly(u: Unit, b: EnemyAI.Brain, tx: float, tz: float, alt: float, v: float, rate: float, dt: float) -> void:
	var want := atan2(tx - u.pos.x, tz - u.pos.z)
	var turn := clampf(angle_difference(u.yaw, want) * 1.5, -rate, rate)
	u.yaw += turn * dt
	b.mem.speed = float(b.mem.speed) + (v - float(b.mem.speed)) * minf(1.0, dt * 0.8)
	u.vel = Vector3(sin(u.yaw), 0, cos(u.yaw)) * float(b.mem.speed)
	_level(u, alt, 6.0, 10.0, 8.0, dt)
	u.aim_yaw = u.yaw
	FlightPose.wing(u, u.climb, turn)

## 往前移動這一幀，並把高度往「附近地勢上方 alt 公尺」帶（flight_level.gd）。up／down＝每秒最多爬升、下降幾公尺，pull＝每秒最多改變多少。
## fly_height 是離正下方地面多高；地面起伏時改的是它，飛機本身的海拔不會跟著跳
func _level(u: Unit, alt: float, up: float, down: float, pull: float, dt: float) -> void:
	var at := u.pos.y + u.fly_height
	u.pos += u.vel * dt
	u.pos.y = Gfx.height(u.pos.x, u.pos.z)
	var want := maxf(FlightLevel.ground(u.pos.x, u.pos.z) + alt, Gfx.height(u.pos.x + u.vel.x, u.pos.z + u.vel.z) + minf(alt, CLEAR_OF))
	u.climb = FlightLevel.climb(at, want, u.climb, up, down, pull, dt)
	u.fly_height = maxf(1.0, at + u.climb * dt - u.pos.y)

func _orbit(u: Unit, b: EnemyAI.Brain, c: Vector3, radius: float, lead: float, alt: float, v: float, rate: float, dt: float) -> void:
	var a := atan2(u.pos.x - c.x, u.pos.z - c.z) + lead
	_fly(u, b, c.x + sin(a) * radius, c.z + cos(a) * radius, alt, v, rate, dt)

## 直升機的飛法：直接往目標點飄過去，機頭另外轉
func _hover(u: Unit, tx: float, tz: float, alt: float, v: float, face: float, dt: float) -> float:
	var to := Vector3(tx - u.pos.x, 0, tz - u.pos.z)
	var left := to.length()
	var want := to / left * v if left > 1.0 else Vector3.ZERO
	u.vel = u.vel.lerp(want, minf(1.0, dt * 1.6))
	_level(u, alt, 5.0, 6.0, 5.0, dt)
	u.yaw = rotate_toward(u.yaw, face, 1.5 * dt)
	FlightPose.heli(u)
	FlightPose.wash(u, ai.fx, dt)
	return left

## 返航要飛去哪：機場；座機正好在機場附近，就往座機的反方向飛到看不見
func exit_point(u: Unit, base: Vector3) -> Vector3:
	var me := ai.combat.player.pos
	if Vector2(base.x - me.x, base.z - me.z).length() > CLEAR + 30.0:
		return base
	var way := u.pos - me
	way.y = 0.0
	return me + way.normalized() * (CLEAR + 60.0)

func _go_home(u: Unit, b: EnemyAI.Brain, dt: float) -> void:
	var base: Vector3 = b.mem.home
	var to := exit_point(u, base)
	var left := Vector2(to.x - u.pos.x, to.z - u.pos.z).length()
	var high := cruise(u)
	var alt := clampf(left * 0.16, 3.0, high) if to == base else high      # 快到跑道時降低高度
	if is_heli(u):
		_hover(u, to.x, to.z, alt, 16.0, atan2(u.vel.x, u.vel.z) if u.vel.length() > 1.0 else u.yaw, dt)
		u.aim_yaw = u.yaw
	else:
		_fly(u, b, to.x, to.z, alt, 28.0, 0.7, dt)
	if left < 25.0 and u.pos.distance_to(ai.combat.player.pos) > CLEAR:
		b.mem.landed = true

## 座機被擊毀，正在打它的這一架收手（enemy_ai.gd 的 _stand_down）
func stand_down(b: EnemyAI.Brain) -> void:
	b.foe = null
	if not b.mem.is_empty():           # 還沒飛過第一幀的照平常巡邏
		b.mem.merge({"over": true, "state": "circle", "lock": -1.0, "salvo": 0, "burst": 0}, true)

## 沒有目標了：回到平常的高度，在座機殘骸上空盤旋；已經在返航的照樣回機場
func _linger(u: Unit, b: EnemyAI.Brain, dt: float) -> void:
	if b.mem.has("home"):
		_go_home(u, b, dt)
		return
	var at := ai.combat.player.pos
	if is_heli(u):
		var k: Dictionary = HELI["v" if u.kind == "v" else "th"]
		_around(u, k, false, dt)
		_apart(u, k, dt)
	elif flies_as(u) == "tv":
		_orbit(u, b, at, 70.0, 0.5, cruise(u), 13.0, 0.5, dt)
	else:
		_orbit(u, b, at, 90.0, 0.7, cruise(u), 26.0, 0.7, dt)

## 飛走了（不是被打掉）：從戰場上收掉
func remove(u: Unit) -> void:
	ai.withdraw(u)

## 現在放手，炸彈幾秒後落地（帶著飛機下降的速度往下掉）。照這個時間提早放手，炸彈才是自己掉下去的，不是被往下射
static func _fall(u: Unit) -> float:
	var down := maxf(0.0, -u.climb)
	return (sqrt(down * down + 19.6 * maxf(u.fly_height, 1.0)) - down) / 9.8

## 投彈：兩枚從左右掛架掉下去（模型上標了 bombQ），落在 center 附近 spread 公尺內；回傳兩個落點
func _drop(u: Unit, center: Vector3, spread: float, radius: float, damage: float) -> Array[Vector3]:
	var racks: Array = u.data.bombQ if u.data.get("bombQ") is Array else []
	var out: Array[Vector3] = []
	for i in int(BOMB.count):
		var t := center + Vector3(randf_range(-spread, spread), 0, randf_range(-spread, spread))
		t.y = Gfx.height(t.x, t.z)
		var from := (u.get_node(racks[i % racks.size()]) as Node3D).global_position if not racks.is_empty() else _body(u) + Vector3(0, -0.6, 0)
		var s := ai.rockets.launch(u, from, t, 0.12, true, radius, damage)
		var sec := _fall(u)
		s.bomb = FallingBomb.drop(u, i, ai.rockets.world)
		s.v = Vector3(t.x - from.x, t.y - from.y + 4.9 * sec * sec, t.z - from.z) / sec
		out.append(t)
	return out

## 掛架上看不看得到炸彈
func _hang(u: Unit, full: bool) -> void:
	var load := FallingBomb.carried(u)
	if load:
		load.visible = full

## 還在的武器莢艙的砲口（渡鴉的機砲、大黃蜂的火箭）
func _pods(u: Unit) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if u.data.get("muzP") is Dictionary:
		for key: String in u.data.muzP:
			var part: Part = u.parts.get(key)
			var tip := u.get_node_or_null(u.data.muzP[key]) as Node3D
			if tip and part and part.alive:
				out.append(tip)
	return out

## 沒交戰：定翼機繞著巡邏點盤旋，直升機一個點一個點飛
func _idle(u: Unit, b: EnemyAI.Brain, dt: float, heli: bool) -> void:
	var route: Array = b.squad.info.get("r", [])
	var alt := cruise(u)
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
	_orbit(u, b, player.pos, 70.0, 0.5, cruise(u), 13.0, 0.5, dt)
	m.sight = float(m.sight) - dt
	if float(m.sight) > 0.0:
		return
	m.sight = 0.5
	if d < float(b.spec.get("see", 160.0)) and ai.line_of_sight(_body(u), player.hull().center()):
		m.mark = float(m.mark) + 0.5
		if float(m.mark) >= 2.5:
			ai.spotting.watch(u, "彈著觀測機在頭上盤旋")
	else:
		m.mark = maxf(0.0, float(m.mark) - 1.0)

## 對著現在的目標多遠、在哪個方位
func _range_to(u: Unit, b: EnemyAI.Brain) -> Vector2:
	var to := ai.prey.at(b) - u.pos
	return Vector2(to.length(), atan2(to.x, to.z))

## 渡鴉與禿鷲：盤旋 → 拉開 → 接近 → 俯衝 → 拉起（禿鷲投完彈還要飛走補彈）
func _diver(u: Unit, b: EnemyAI.Brain, dt: float, d: float, bearing: float, bomber: bool) -> void:
	var player := ai.combat.player
	var m := b.mem
	if m.get("hunt", false) and b.foe == null:      # 正要打的友軍戰車半路上沒了：拉起來重挑
		m.hunt = false
		if ["out", "in", "dive"].has(str(m.state)):
			m.state = "pull"
			m.t = 4.0
	if str(m.state) == "circle" and float(m.t) <= dt:
		b.foe = ai.prey.from_air(u)
		m.hunt = b.foe != null
		b.foe_up = 1.5
	if b.foe:
		var to := _range_to(u, b)
		d = to.x
		bearing = to.y
	var mark := ai.prey.at(b)
	var drift := ai.prey.vel(b)
	var high := cruise(u)
	var low: float = DIVE_LOW["geier" if bomber else "rb"]
	m.t = float(m.t) - dt
	if bomber:                             # 炸彈丟掉之後翼下就空了，補好彈才又掛上
		_hang(u, int(m.bombs) > 0)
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
			_fly(u, b, mark.x, mark.z, high, 28.0, 0.9, dt)
			if absf(angle_difference(u.yaw, bearing)) < 0.25 and d < (130.0 if bomber else 140.0):
				m.state = "dive"
				if b.foe:
					ai.combat.announced.emit("%s友軍戰車" % ("Geier 俯衝轟炸" if bomber else "渡鴉俯衝：瞄準"))
				else:
					ai.combat.noted.emit(_body(u), "俯衝轟炸" if bomber else "俯衝攻擊", "r")
					ai.combat.announced.emit("Geier 俯衝轟炸！" if bomber else "渡鴉俯衝：瞄準你的頂部裝甲")
		"dive":
			var fall := _fall(u)
			var lead := mark + drift * (fall if bomber else 0.6)
			# 渡鴉沿著固定的下滑線飛（每前進 100 公尺降 21 公尺，約 12 度），機鼻一路指著座機；以前是一口氣降到底，離七十公尺就得拉起，一趟打不到兩發
			_fly(u, b, lead.x, lead.z, low + (0.0 if bomber else maxf(0.0, d - 20.0) * 0.21), 32.0 if bomber else 34.0, 0.45 if bomber else 0.7, dt)
			if bomber:
				if d < maxf(10.0, u.vel.length() * fall):
					for t in _drop(u, lead, 4.0, 7.0, 55.0):
						ai.combat.noted.emit(t + Vector3(0, 1, 0), "炸彈落點", "r")
					m.bombs = 0
					_let_go(b, 5.0)
			else:
				m.tick = float(m.tick) - dt
				var pods := _pods(u)
				if d < 75.0 and float(m.tick) <= 0.0 and not pods.is_empty():
					m.tick = float(DIVE.gap) / pods.size()
					m.turn = int(m.get("turn", 0)) + 1
					var from := pods[int(m.turn) % pods.size()].global_position
					ai.shots.fire(u, from, ai.prey.center(b) + drift * 0.6, DIVE.sp, DIVE.spd, DIVE.pen, DIVE.dmg, true)      # 抓 0.6 秒的前置量：站著不動會中，橫著跑才躲得掉
					Gunfire.sound(from, Gunfire.tier(DIVE.dmg, true))
				if d < 20.0:
					_let_go(b, 4.0)
		"pull":
			_fly(u, b, u.pos.x + sin(u.yaw) * 60.0, u.pos.z + cos(u.yaw) * 60.0, high, 30.0, 0.7, dt)
			if float(m.t) <= 0.0:
				if bomber:
					m.state = "away"
					m.t = 25.0
					ai.combat.noted.emit(_body(u), "返航補彈", "y")
				else:
					m.state = "circle"
					m.t = randf_range(6.0, 10.0) * _crowd()
		"away":
			_fly(u, b, player.pos.x - sin(bearing) * 170.0, player.pos.z - cos(bearing) * 170.0, high + 8.0, 28.0, 0.7, dt)
			if float(m.t) <= 0.0:
				m.bombs = 2
				m.state = "circle"
				m.t = randf_range(4.0, 7.0) * _crowd()

## 這一趟打完了，拉起來 seconds 秒。下一趟再挑目標
func _let_go(b: EnemyAI.Brain, seconds: float) -> void:
	b.mem.state = "pull"
	b.mem.t = seconds
	b.mem.hunt = false
	b.foe = null

## 直升機繞著座機飄，機頭朝著它；正在打友軍就朝 face 那個方位
func _around(u: Unit, k: Dictionary, far: bool, dt: float, face := NAN) -> void:
	var at := ai.combat.player.pos
	var radius := float(k.far) if far else float(k.near)
	var v := float(k.v_far) if far else float(k.v_near)
	var out := atan2(u.pos.x - at.x, u.pos.z - at.z)
	var side := 0.5                        # 往圓上偏多少弧度的那一點飛：越小越是直直往外退
	if k.has("keep"):
		var close := clampf((float(k.keep) - Vector2(u.pos.x - at.x, u.pos.z - at.z).length()) / 8.0, 0.0, 1.0)
		v = lerpf(v, float(k.v_back), close)
		side = lerpf(side, 0.2, close)
	_hover(u, at.x + sin(out + side) * radius, at.z + cos(out + side) * radius, float(k.alt), v, out + PI if is_nan(face) else face, dt)

## 和別的飛行單位保持間隔
func _apart(u: Unit, k: Dictionary, dt: float) -> void:
	for o in ai.combat.units:
		if o != u and o.data.get("air", false) and o.pos.distance_to(u.pos) < float(k.apart):
			var away := (u.pos - o.pos).normalized() if u.pos.distance_to(o.pos) > 0.1 else Vector3.RIGHT
			u.pos += Vector3(away.x, 0, away.z) * 3.0 * dt

## 攻擊直升機
func _heli(u: Unit, b: EnemyAI.Brain, dt: float, d: float, bearing: float, k: Dictionary) -> void:
	var m := b.mem
	var running := str(m.state) == "run"
	var wide := d > float(k.far_d)          # 盤旋繞的是座機，打的可能是友軍
	b.look -= dt
	if b.look <= 0.0 and not running and int(m.burst) <= 0 and float(m.lock) < 0.0 and int(m.salvo) <= 0:
		b.look = 1.0
		b.foe = ai.prey.from_air(u, float(k.gun_d))
		b.foe_up = 1.5
	if b.foe:
		var to := _range_to(u, b)
		d = to.x
		bearing = to.y
	var mark := ai.prey.at(b)
	m.run = float(m.run) - dt
	if k.bombs:                            # 丟掉就空了；飛出畫面、或下一趟要衝過來了才又掛上，不會當著面憑空長出來
		var cam := u.get_viewport().get_camera_3d()
		if int(m.bombs) == 0 or running or cam == null or not cam.is_position_in_frustum(u.global_position):
			_hang(u, int(m.bombs) > 0)
	if running:
		var t: Vector3 = m.to
		var left := _hover(u, t.x, t.z, float(k.run_alt), float(k.run_v), atan2(u.vel.x, u.vel.z) if u.vel.length() > 1.0 else u.yaw, dt)
		if int(m.bombs) > 0 and d < maxf(7.0, u.vel.length() * _fall(u)):
			_drop(u, mark, 2.5, 5.0, 40.0)
			m.bombs = 0
			if b.foe == null:              # 這些字是警告座機用的
				ai.combat.noted.emit(_body(u), "炸彈", "r")
		if left < 4.0 or float(m.run) < -12.0:
			m.state = "circle"
			m.bombs = 2
			m.run = randf_range(k.run_after[0], k.run_after[1]) * _crowd()
	else:
		_around(u, k, wide, dt, bearing if b.foe else NAN)
		if k.bombs and float(m.run) <= 0.0:
			if d < float(k.run_d):
				m.state = "run"
				m.to = mark + Vector3(sin(bearing), 0, cos(bearing)) * float(k.run_back)
				if b.foe == null:
					ai.combat.noted.emit(_body(u), str(k.label), "r")
			else:
				m.run = randf_range(k.run_wait[0], k.run_wait[1])
	_apart(u, k, dt)
	# 機槍／機砲塔：一串一串點射
	var has_turret := u.kind == "v" or u.parts.has("gun")
	var off := u.aim_at(ai.prey.center(b), 2.0, dt) if has_turret else absf(angle_difference(u.yaw, bearing))
	if not has_turret:
		u.aim_yaw = u.yaw
	elif u.kind != "v":                 # 鬼臉天蛾的槍塔裝在機頭下，左右只轉得到 70 度
		u.aim_yaw = u.yaw + clampf(angle_difference(u.yaw, u.aim_yaw), -1.22, 1.22)
	m.cd = float(m.cd) - dt
	m.tick = float(m.tick) - dt
	var gun_ok := (not u.parts.has("gun") or (u.parts["gun"] as Part).alive) and (not u.parts.has("tur") or (u.parts["tur"] as Part).alive)
	var rockets := float(m.lock) >= 0.0 or int(m.salvo) > 0       # 火箭鎖定到打完之間，機砲先停
	if int(m.burst) <= 0 and float(m.cd) <= 0.0 and d < float(k.gun_d) and off < float(k.gun_off) and gun_ok and not rockets:
		m.burst = int(k.burst)
		m.cd = randf_range(k.rest[0], k.rest[1]) * _crowd() * (float(k.run_cd) if running else 1.0)
	if int(m.burst) > 0 and float(m.tick) <= 0.0 and b.muzzle:
		m.tick = float(k.gap)
		m.burst = int(m.burst) - 1
		var from := b.muzzle.global_position
		var hit := bite(u)
		ai.shots.fire(u, from, ai.prey.center(b) + ai.prey.vel(b) * (d / float(k.spd) * float(k.lead)), float(k.sp), float(k.spd), float(hit.pen), float(hit.dmg))
		Gunfire.sound(from, Gunfire.tier(float(hit.dmg), false))
		b.next_barrel()                # 大黃蜂的機砲是兩管，輪流打
	if u.kind != "v":
		return
	# 大黃蜂的火箭莢艙：等機砲這一串打完，鎖定 2.6 秒後齊射 6 發
	m.pod = float(m.pod) - dt
	if float(m.lock) < 0.0 and float(m.pod) <= 0.0 and int(m.burst) <= 0 and d < 75.0 and not _pods(u).is_empty():
		m.lock = 2.6
		if b.foe == null:
			ai.combat.noted.emit(_body(u), "火箭鎖定", "r")
	if float(m.lock) >= 0.0:
		m.lock = float(m.lock) - dt
		if float(m.lock) < 0.0:
			m.salvo = int(PODS.count)
			m.podgap = 0.0
			m.pod = randf_range(10.0, 13.0)
	m.podgap = float(m.get("podgap", 0.0)) - dt
	if int(m.salvo) > 0 and float(m.podgap) <= 0.0:
		m.podgap = PODS.gap
		var pods := _pods(u)
		m.salvo = int(m.salvo) - 1
		if not pods.is_empty():
			ai.rockets.launch(u, pods[int(m.salvo) % pods.size()].global_position, mark + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), PODS.up)
