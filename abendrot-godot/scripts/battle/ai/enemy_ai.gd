class_name EnemyAI
extends Node
## 敵方行為（等級一戰區用到的兩種）：接管火砲與工事、機動載具。照各單位的規格表行動（見 spec.gd）。
## 規則照舊版：小隊發現座機才交戰，交戰的小隊會叫附近的小隊；曲射火力要真的有人看到座機才打
## （自己看到、觀測所看到，或別的部隊把座標回報上來——回報的是當時的位置，座機走開了就打空）。
## 戰區連動在 battle/theater.gd、灘頭預先標定火力在 beach_fire.gd。
## 飛行單位在 air.gd；送葬列車沿鐵軌走（_rail）。
## 還沒搬：誘敵與埋伏的特殊走位、側翼包抄、卡住時的繞路，以及等級一以外單位（掘墓者、送葬者等）的行為。

## 每台單位的行為狀態
class Brain:
	var squad: Squad
	var spec := {}
	var muzzle: Node3D
	var muzzle2: Node3D
	var turret: Node3D
	var turret_home := Vector3.ZERO
	var reserve := 0             # 動力壞掉後還能打幾發
	var cooldown := 2.0
	var burst := 0.0             # 機槍：正的時候在掃射，負的是停火
	var tick := 0.0              # 連發武器兩發之間的間隔
	var clip := -1               # 機關砲彈夾剩幾發
	var salvo := 0               # 火箭齊射還剩幾發
	var salvo_tick := 0.0
	var warned := false
	var lift := 0.0              # 升降柱升到哪（0～1）
	var shots := 0
	var shift_to := NAN          # 換陣地的目標偏移
	var shift_at := 0.0
	var sight_tick := 0.0
	var sees := false
	var aim_part := "hull"
	var weave := 1.0             # 載具迂迴的方向
	var weave_tick := 0.0
	var hull_mg := 0.0
	var hull_mg_tick := 0.0
	var mark := 0.0              # 觀測車連續看到座機多久
	var suppressed_until := 0.0  # 被機砲壓制到什麼時候（散布變 2.5 倍）
	var mem := {}                # 飛行單位與列車自己的狀態（air.gd、_rail 用）

var combat: Combat
var shots: Shots
var rockets: Rockets
var fx: Fx
var map: GameMap
var world: Node3D
var squads: Array[Squad] = []
var report_time := -1e9          # 最近一次有人把座機座標回報給砲兵的時間
var report_pos := Vector3.ZERO
var grace := 0.0                 # 開場保護時間（秒）：這段期間敵人不會發現座機
var command := 1.0               # 指揮中樞還在時是 0.8：支援來得更快、叫得更遠

var spotter_time := -1e9         # 最近一次有會飛或升高的觀測單位（報死鳥、報喪人）看到座機的時間
var air := AirAI.new()
## 送葬列車走的鐵軌（舊版 l1ter.js 的 F.rail）
const RAIL := [[-15, 760], [-15, 650], [-8, 560], [10, 470], [18, 400], [22, 330], [40, 250], [86, 130], [124, 10], [140, -110], [136, -200], [118, -262], [104, -300]]

var _brains := {}                # Unit → Brain
var _time := 0.0
var _fighting_near := 1
var _report_tick := 0.0

## 把一台敵方單位交給行為系統。entry 是 foes.json 的一筆
func enlist(u: Unit, entry: Dictionary) -> void:
	var gi := int(entry.get("gi", -1)) if not entry.get("gi") is String else -1
	var squad: Squad = null
	for s in squads:
		if s.index == gi and gi >= 0:
			squad = s
	if squad == null:
		squad = Squad.new()
		squad.index = gi
		squad.name = str(entry.get("grp", ""))
		var patrols: Array = map.info.get("patrols", [])
		if gi >= 0 and gi < patrols.size():
			squad.info = patrols[gi]
		squads.append(squad)
	join(u, squad)

## 戰場上臨時出現的小隊（空襲、增援）
func new_squad(name: String, info := {}) -> Squad:
	var squad := Squad.new()
	squad.index = -1
	squad.name = name
	squad.info = info
	squads.append(squad)
	return squad

## 把一台單位編進某個小隊
func join(u: Unit, squad: Squad) -> void:
	squad.members.append(u)
	var b := Brain.new()
	b.squad = squad
	b.spec = Spec.of(u)
	b.muzzle = u.get_node_or_null(u.data.get("muz", ^"")) if u.data.get("muz") is NodePath else null
	b.muzzle2 = u.get_node_or_null(u.data.get("muz2", ^"")) if u.data.get("muz2") is NodePath else null
	b.turret = u.get_node_or_null(u.data.get("tur", ^"")) if u.data.get("tur") is NodePath else null
	if b.turret:
		b.turret_home = b.turret.position
	b.reserve = int(u.data.get("res", 0))
	b.cooldown = randf_range(1.5, 4.0)
	b.hull_mg = randf_range(2.5, 4.5)
	_brains[u] = b

func brain(u: Unit) -> Brain:
	return _brains.get(u)

func _ready() -> void:
	air.ai = self
	combat.hit.connect(func(u: Unit): alert(u))

func now() -> float:
	return _time

## 座機 75 公尺內有幾台交戰中的敵人（越多，每台開火的間隔越長）
func fighting_near() -> int:
	return _fighting_near

## 小隊進入交戰，並叫附近 60 公尺內的其他小隊（越近越快趕到）
func alert(u: Unit) -> void:
	var b := brain(u)
	if b == null or b.squad.fighting:
		return
	var squad := b.squad
	squad.fighting = true
	for m in squad.alive_members():
		combat.noted.emit(m.pos + Vector3(0, 3, 0), "伏擊" if squad.info.get("amb", false) else "發現目標", "r")
	for o in squads:
		if o == squad or o.fighting or o.info.get("fixed", false) or o.info.get("amb", false):
			continue
		var nearest := INF
		for m in o.alive_members():
			nearest = minf(nearest, m.pos.distance_to(u.pos))
		if nearest < 60.0 / command:
			get_tree().create_timer((1.2 + nearest * 0.04) * command).timeout.connect(func():
				if not o.fighting and combat.player.alive:
					o.fighting = true
					o.helping = true
					for m in o.alive_members():
						combat.noted.emit(m.pos + Vector3(0, 3, 0), "趕來支援", "y"))

func _safe() -> bool:
	return _time < grace

func is_safe() -> bool:
	return _safe()

## 最近 10 秒內有沒有人把座機座標回報給砲兵
func reported() -> bool:
	return _time - report_time < 10.0

## 開發測試用：當成剛剛有人回報了座機座標
func force_report() -> void:
	report_time = _time
	report_pos = combat.player.pos

## 座機放煙幕時，28 公尺內的射手散布變 1.8 倍
func _smoke(u: Unit) -> float:
	return 1.8 if combat.clock < combat.player_smoke_until and u.pos.distance_to(combat.player.pos) < 28.0 else 1.0

func observer_sees(eid: String, radius: float) -> bool:
	return _observer_sees(eid, radius)

## 兩點之間有沒有被地形或大型物件擋住
func line_of_sight(a: Vector3, b: Vector3) -> bool:
	var d := b - a
	var length := d.length()
	var s := 2.0
	while s < length - 2.0:
		var q := a + d * (s / length)
		if q.y < Gfx.height(q.x, q.z) + 0.2:
			return false
		s += 2.0
	if length <= 2.5:
		return true
	var hit := world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + d * ((length - 2.0) / length), Gfx.HIT_PROP))
	if hit.is_empty():
		return true
	var p: Dictionary = map.prop_info[int(hit.collider.get_meta("prop"))]
	return p.kind == "flat" or float(p.r) <= 0.5

func _process(dt: float) -> void:
	_time += dt
	var player := combat.player
	if player == null or not player.alive:
		return
	_fighting_near = 0
	for u in combat.units:
		var b := brain(u)
		if b and b.squad.fighting and u.pos.distance_to(player.pos) < 75.0:
			_fighting_near += 1
	_fighting_near = maxi(1, _fighting_near)
	_report_tick -= dt
	var report := _report_tick <= 0.0
	if report:
		_report_tick = 0.5
	var aim_center := player.hull().center()
	var list: Array[Unit] = combat.units.duplicate()
	air.tick()
	for u in list:
		var b := brain(u)
		if b == null or not u.alive:
			continue
		var to_p := player.pos - u.pos
		var d := to_p.length()
		var bearing := atan2(to_p.x, to_p.z)
		if b.spec.is_empty():
			if u.data.get("air", false):   # 空襲的禿鷲、大黃蜂沒有規格表
				air.step(u, b, dt, d, bearing)
			continue
		var see := float(b.spec.get("see", 0))
		if not b.squad.fighting and see > 0.0 and d < see * (0.8 if map.terrain_data.slow(player.pos.x, player.pos.z) > 0.5 else 1.0) * (0.8 if Progress.has("m4") else 1.0) * combat.player_loud and not _safe():
			alert(u)
		# 座機開火的聲響：70 公尺內的敵人會被驚動（埋伏的小隊要 35 公尺內才動）
		if not b.squad.fighting and combat.player_noise > 0.0 and d < (35.0 if b.squad.info.get("amb", false) else 70.0) and not _safe():
			alert(u)
		# 直接看得到座機的交戰單位，會把座標回報給砲兵
		if report and b.squad.fighting and d < see and b.muzzle and line_of_sight(b.muzzle.global_position, aim_center):
			report_time = _time
			report_pos = player.pos
		if u.data.get("air", false):
			if u.mobile and not Spec.role_ok(u, "rot"):    # 螺旋槳或旋翼被打掉：墜落
				u.mobile = false
				u.drop_target = u.body_height() - 0.3
				combat.noted.emit(u.pos + Vector3(0, u.body_height(), 0), "墜落", "r")
			air.step(u, b, dt, d, bearing)
		elif u.kind == "e" or b.spec.get("stat", false):
			_emplacement(u, b, dt, d, bearing)
		elif str(b.spec.get("mv", "")) == "rail":
			_rail(u, b, dt, d, bearing)
		else:
			_vehicle(u, b, dt, d, bearing)

func _clamp_arc(u: Unit, b: Brain) -> void:
	if b.spec.get("arc") != null:
		var arc := float(b.spec.arc)
		u.aim_yaw = u.yaw + clampf(angle_difference(u.yaw, u.aim_yaw), -arc, arc)

func _in_arc(u: Unit, b: Brain, bearing: float) -> bool:
	return b.spec.get("arc") == null or absf(angle_difference(u.yaw, bearing)) < float(b.spec.arc) + 0.05

## 打一發之後：動力壞了就扣存量，扣完就失去戰力
func _used(u: Unit, b: Brain) -> void:
	if not Spec.role_ok(u, "pow"):
		b.reserve -= 1
		if not Spec.armed(u, b.reserve):
			combat.kill(u, false)

func _muzzle(u: Unit, b: Brain) -> Vector3:
	return b.muzzle.global_position if b.muzzle else u.pos + Vector3(0, 2, 0)

## 接管火砲與工事
func _emplacement(u: Unit, b: Brain, dt: float, d: float, bearing: float) -> void:
	var s := b.spec
	var player := combat.player
	if not Spec.armed(u, b.reserve) or _safe():
		return
	var live := b.squad.fighting
	var turn := float(s.get("tr", 0)) if Spec.role_ok(u, "tur") else 0.0
	var eye := Spec.role_ok(u, "eye") and combat.clock >= b.suppressed_until   # 被壓制時和觀測鏡壞掉一樣打不準
	var feed := 1.0 if Spec.role_ok(u, "feed") else 2.5
	var rng := float(s.get("rng", 0))
	var mode := str(s.get("mode", ""))
	var part: Part = player.parts.get(b.aim_part)
	var tp := part.center() if part and part.alive else player.hull().center()
	var crowd := sqrt(float(_fighting_near))      # 同時交戰的越多，每台打得越慢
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
	if mode == "how":                 # 重砲：只把砲口轉過來，開火由戰區連動決定（還沒搬）
		if _time - report_time < 10.0 and turn > 0.0:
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
			combat.noted.emit(_muzzle(u, b), "反戰車砲瞄準" if big else "瞄準中", "r" if big else "y")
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
			shots.fire(u, m, t, float(s.sp) * _smoke(u) * (1.0 if eye else 3.0), float(s.spd), float(s.pen), float(s.dmg))
			Sound.i.cannon(m, 0.6)
			fx.flash(m, 1.4, 2.2)
			if b.clip <= 0:
				b.clip = int(s.get("clip", 6))
				b.cooldown = float(s.cd) * feed * crowd
				b.warned = false
				_used(u, b)
			return
		if b.cooldown <= 0.0 and off < (0.06 if big else 0.1):
			if d > 60.0 and not line_of_sight(m, tp):
				b.cooldown = 0.8
				return
			b.cooldown = float(s.cd) * feed * randf_range(0.9, 1.15) * crowd
			b.warned = false
			b.aim_part = ["hull", "plL", "plR", "legL", "legR", "gat", "cannon", "plF"][randi() % 8]
			shots.fire(u, m, t, float(s.sp) * _smoke(u) * (1.0 if eye else 3.0), float(s.spd), float(s.pen), float(s.dmg), true)
			Sound.i.cannon(m, 1.3 if big else 1.0)
			fx.flash(m, 3.6 if big else 2.6, 7.0 if big else 5.0)
			fx.smoke(m, 10 if big else 6, 1.1 if big else 0.75, Color(0.64, 0.6, 0.52), 1.2, 1.0, 1.6, 0.85)
			fx.dust(Vector3(m.x, Gfx.height(m.x, m.z), m.z), 18 if big else 10, 1.5 if big else 1.1)
			if float(s.get("har", 0)) < 100.0:
				u.recoil = 1.5 if big else 1.1
			if s.has("shift"):
				b.shots += 1
				if b.shots % 2 == 0:
					b.shift_to = clampf(b.shift_at + (-1.0 if randf() < 0.5 else 1.0) * randf_range(3.0, float(s.shift)), -float(s.shift), float(s.shift))
					combat.noted.emit(m + Vector3(0, 1.5, 0), "換陣地", "y")
			if d < 50.0:
				combat.shaken.emit(0.1)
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
				shots.fire(u, m, tp, float(s.sp) * _smoke(u) * (1.0 if eye else 2.0), 70.0, float(s.pen), float(s.dmg))
				Sound.i.gatling(m, false)
				fx.flash(m, 0.6, 0.9)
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
			b.sees = line_of_sight(_muzzle(u, b), tp)
	else:
		b.sees = false
	var exact := b.sees or _observer_sees("fcp", 420.0) and mode == "coast" or _observer_sees("ost", 150.0)
	var reported := _time - report_time < 10.0
	if not exact and not reported:
		return
	var base := tp if exact else Vector3(report_pos.x, Gfx.height(report_pos.x, report_pos.z) + 1.0, report_pos.z)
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
			rockets.launch(u, m, _fall_point(base, exact, scatter * (1.0 if eye else 2.0)), 0.7, false, float(he[0]), float(he[1]))
			fx.smoke(m, 8, 1.4, Color(0.8, 0.78, 0.72), 3.0, 1.0, 1.6, 0.9)
			if b.salvo == 0:
				b.cooldown = float(s.cd) * crowd if Spec.role_ok(u, "feed") else 1e9
				_used(u, b)
			return
		if b.cooldown < 4.0 and not b.warned and d < 60.0:
			b.warned = true
			combat.noted.emit(_muzzle(u, b) + Vector3(0, 2, 0), "火箭砲裝填完成", "r")
		if b.cooldown <= 0.0 and aimed:
			b.salvo = int(s.get("salvo", 6))
			b.salvo_tick = 0.0
			b.warned = false
			combat.announced.emit("火箭齊射來襲")
		return
	if b.cooldown < 1.5 and not b.warned and d < 60.0:
		b.warned = true
		combat.noted.emit(_muzzle(u, b) + Vector3(0, 1.5, 0), "海岸砲裝填" if mode == "coast" else str(s.get("wl", "迫擊砲裝填")), "y")
	if b.cooldown > 0.0 or not aimed:
		return
	b.warned = false
	var m := _muzzle(u, b)
	if mode == "mort":
		var t := _fall_point(base, exact, scatter * (1.0 if eye else 2.0))
		b.cooldown = float(s.cd) * feed * randf_range(0.9, 1.2) * crowd
		var heavy: bool = s.get("blast", false)           # 陵寢列車砲
		rockets.launch(u, m, t, 0.9 if heavy else 1.15, true, float(he[0]), float(he[1]))
		Sound.i.artillery(m, 1.8) if heavy else Sound.i.cannon(m, 0.7)
		fx.flash(m, 4.0 if heavy else 1.2, 8.0 if heavy else 2.0)
		fx.smoke(m, 12 if heavy else 4, 1.4 if heavy else 0.6)
		combat.noted.emit(t + Vector3(0, 1, 0), str(s.get("lbl", "迫擊砲落點")), "r")
		if heavy:
			combat.shaken.emit(0.1)
			combat.announced.emit("陵寢列車砲開火：注意紅色落點")
		_used(u, b)
	elif mode == "coast":
		var control := _observer_alive("fcp")     # 射擊指揮所還在，海岸砲才打得準
		var t := _fall_point(base, exact, scatter * (1.0 if control else 3.0) * (1.0 + d / 400.0))
		b.cooldown = float(s.cd) * feed * randf_range(0.95, 1.25) * 1.3
		rockets.launch(u, m, t, 0.32, true, float(he[0]), float(he[1]))
		Sound.i.artillery(m, 1.6)
		fx.flash(m, 3.6, 7.0)
		fx.smoke(m, 10, 1.2, Color(0.64, 0.6, 0.52), 1.4)
		combat.noted.emit(t + Vector3(0, 1, 0), "海岸砲落點", "r")
		_used(u, b)

## 落點：看得到座機就抓提前量，再加上散布
func _fall_point(base: Vector3, exact: bool, scatter: float) -> Vector3:
	var t := base + (combat.player.vel * randf_range(0.4, 1.4) if exact else Vector3.ZERO)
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

func _observer_alive(eid: String) -> bool:
	for u in combat.units:
		var b := brain(u)
		if u.alive and str(u.data.get("eid", "")) == eid and b and Spec.armed(u, b.reserve):
			return true
	return false

## 觀測所（ost）或射擊指揮所（fcp）有沒有看到座機
func _observer_sees(eid: String, radius: float) -> bool:
	if eid == "ost" and _time - spotter_time < 0.7:
		return true                    # 報死鳥、報喪人看到也算
	var tp := combat.player.hull().center()
	for u in combat.units:
		var b := brain(u)
		if not u.alive or str(u.data.get("eid", "")) != eid or b == null or not Spec.armed(u, b.reserve):
			continue
		if u.pos.distance_to(combat.player.pos) > radius:
			continue
		var eye: Part = u.parts.get("sch" if eid == "ost" else "rf")
		if eye and line_of_sight(eye.center(), tp):
			return true
	return false

## 巡邏：照小隊路線一個點一個點走，隊員依序號排開；領隊到點就換下一點。回傳想要的速度
func _patrol(u: Unit, b: Brain, dt: float) -> Vector3:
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

## 送葬列車：沿鐵軌走。平時來回巡 50 公尺；交戰時開到離座機最近的那一段，太遠就靠過去，進射程就停車開火。車輪被打掉就停
func _rail(u: Unit, b: Brain, dt: float, d: float, bearing: float) -> void:
	var m := b.mem
	var total := _rail_length()
	if m.is_empty():
		m.at = _rail_near(u.pos.x, u.pos.z)
		m.home = m.at
		m.dir = 1.0
	var wheels: Part = u.parts.get("whl")
	var speed := 0.0
	if (wheels == null or wheels.alive) and u.mobile:
		if b.squad.fighting:
			var goal := clampf(_rail_near(combat.player.pos.x, combat.player.pos.z), 20.0, total - 20.0)
			if d > float(b.spec.get("rng", 110.0)) * 0.8 and absf(goal - float(m.at)) > 1.0:
				speed = 5.0 * signf(goal - float(m.at))
		else:
			if absf(float(m.at) - float(m.home)) > 50.0 or float(m.at) <= 20.0 or float(m.at) >= total - 20.0:
				m.dir = -signf(float(m.at) - float(m.home)) if absf(float(m.at) - float(m.home)) > 1.0 else -float(m.dir)
			speed = 3.0 * float(m.dir)
	m.at = clampf(float(m.at) + speed * dt, 0.0, total)
	var q: Array = _rail_at(float(m.at))
	var old_yaw := u.yaw
	u.vel = Vector3((q[0].x - u.pos.x) / maxf(dt, 0.001), 0, (q[0].y - u.pos.z) / maxf(dt, 0.001)).limit_length(6.0)
	u.pos.x = q[0].x
	u.pos.z = q[0].y
	u.yaw = float(q[1])
	u.aim_yaw += u.yaw - old_yaw
	if absf(speed) < 0.1:
		_emplacement(u, b, dt, d, bearing)

## 噴火載具：30 公尺內往座機噴，一次噴 2.5 秒、停 2 秒（泵浦補壓）
func _flame(u: Unit, b: Brain, dt: float, d: float) -> void:
	if not Spec.armed(u, b.reserve) or _safe() or not b.squad.fighting:
		return
	var tp := combat.player.hull().center()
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
			fx.fire(q, 0.9)
		b.tick -= dt
		if b.tick <= 0.0:
			b.tick = 0.22
			shots.fire(u, m, tp, 0.05, 32.0, 60.0, 3.0)
			if not b.warned:
				b.warned = true
				combat.noted.emit(m, "噴火", "r")
	else:
		b.warned = false

## 交戰時想保持的距離［近, 遠］
func _range_band(u: Unit) -> Array:
	var rr: Variant = u.data.get("rr")
	if rr is Array and rr.size() >= 2:
		return rr
	return [10.0, 17.0]

## 機動載具：保持距離、邊走邊打
func _vehicle(u: Unit, b: Brain, dt: float, d: float, bearing: float) -> void:
	var s := b.spec
	var player := combat.player
	var engine_ok := not u.parts.has("eng") or (u.parts["eng"] as Part).alive
	var mode := str(s.get("mode", ""))
	var go := u.mobile and engine_ok and b.squad.fighting and mode != "obs"
	var want := Vector3.ZERO
	var speed := 0.0
	b.weave_tick -= dt
	if b.weave_tick < 0.0:
		b.weave_tick = randf_range(3.0, 7.0)
		b.weave = -1.0 if randf() < 0.5 else 1.0
	if go:
		var band := _range_band(u)
		var k := 1.0 if d > float(band[1]) else (-1.0 if d < float(band[0]) else 0.0)
		var v := float(s.get("v", 3.0))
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
				fx.dust(u.pos - Vector3(sin(u.yaw), 0, cos(u.yaw)) * 1.5, 2, 0.8)
	elif u.mobile and engine_ok and not b.squad.fighting and mode != "obs":
		want = _patrol(u, b, dt)       # 平時沿小隊的路線巡邏
		speed = want.length()
	if not u.data.get("amph", false):
		want *= 1.0 - 0.4 * map.terrain_data.slow(u.pos.x, u.pos.z)
	u.vel = u.vel.lerp(want, minf(1.0, dt * 2.0))
	u.pos.x += u.vel.x * dt
	u.pos.z += u.vel.z * dt
	if speed > 0.0 or u.vel.length() > 0.2:
		var all: Array = [player] + combat.units + combat.wrecks
		for i in Mover.block(u, 0.9 if u.data.get("fod", false) else 2.6, map, all, dt):
			var p: Dictionary = map.prop_info[i]
			combat.hit_prop(i, Vector3(p.x, Gfx.height(p.x, p.z) + 1.2, p.z), 99.0, p.has("seg"))
	if mode == "obs":                  # 觀測車：連續看到座機 2.5 秒，就持續回報座標
		if b.squad.fighting and d < float(s.get("see", 0)) and Spec.role_ok(u, "key") and line_of_sight(u.pos + Vector3(0, 6, 0), player.hull().center()):
			b.mark += dt
			spotter_time = _time           # 看得到的時候，它就是一座觀測所
			if b.mark > 2.5:
				report_time = _time
				report_pos = player.pos
				if not b.warned:
					b.warned = true
					combat.noted.emit(u.pos + Vector3(0, 7, 0), "座標標定完成", "r")
		else:
			b.mark = maxf(0.0, b.mark - dt * 2.0)
			if b.mark <= 0.0:
				b.warned = false
		return
	if mode == "flame":
		_flame(u, b, dt, d)
		return
	_emplacement(u, b, dt, d, bearing)
	# 車體機槍：28 公尺內另外掃射
	var mg: Part = u.parts.get("mg")
	if mg and mg.alive and mode != "mg" and b.squad.fighting and d < 28.0 and b.muzzle2:
		b.hull_mg -= dt
		if b.hull_mg < 0.0 and absf(angle_difference(u.yaw, bearing)) < 0.6:
			b.hull_mg_tick -= dt
			if b.hull_mg_tick <= 0.0:
				b.hull_mg_tick = 0.11
				var m := b.muzzle2.global_position
				shots.fire(u, m, player.hull().center(), 0.045, 60.0, 26.0, 1.8)
				Sound.i.gatling(m, false)
				fx.flash(m, 0.6, 0.7)
			if b.hull_mg < -1.0:
				b.hull_mg = randf_range(2.5, 4.5)
