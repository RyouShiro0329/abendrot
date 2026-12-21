class_name PlayerControl
extends Node
## 座機操控：移動（含擋路）、車體與砲塔轉向、瞄準、兩臂武器開火。數值照舊版的預設配備。
## 鎖定與部位選擇在 battle/targeting.gd。主砲鍵放開時開火（最多等 1 秒讓砲塔對準），機砲鍵按住連射；按住開火鍵可以拖曳轉鏡頭，拖回原位放開＝取消。
## 自由瞄準：不管鎖定，兩臂都打畫面中心對到的那一點（free_point），飛彈追準星對到的部位（free_part）。
## 配備與數值來自 battle/loadout.gd：兩臂武器（主砲、88 長砲、機砲、火箭莢艙）、背部（飛彈、曲射砲、維修與彈藥背包）、彈種切換。
## 還沒搬：細部改裝、天賦與各國套件的修正。

const SPEED := 5.4
const LOCK_RANGE := 90.0

## 一隻手臂上的武器
class Slot:
	var kind := ""               # can 主砲（long＝88 長砲管）、gat 旋轉機砲、rkt 火箭莢艙
	var long := false
	var arm := "R"
	var part: Part
	var muzzle: Node3D
	var barrel: Node3D
	var rotor: Node3D
	var side := 1.0              # 右臂 -1、左臂 +1（拋殼方向）
	var cooldown := 0.0
	var recoil := 0.0
	var spin := 0.0
	var ammo := 0
	var shells := {}             # 主砲各彈種剩幾發
	var want := 0.0              # 按一下開火的指令保留多久
	var salvo := 0               # 火箭莢艙這一輪還剩幾發
	var salvo_tick := 0.0
	var salvo_at := Vector3.ZERO
	var heavy := false           # 武器超過手臂承重：散布 ×1.6、裝填 ×1.15

var battle: Node                 # battle.gd
var unit: Unit
var controls: TouchControls
var rig: CameraRig
var shots: Shots
var rockets: Rockets
var fx: Fx
var map: GameMap
var combat: Combat
var loadout: Loadout
var stats := {}                  # loadout.derive() 的結果
var slots: Array[Slot] = []
var shell := "ap"
var targeting := Targeting.new()
# 背部：msl 飛彈、how 曲射砲、rep 維修背包、amm 彈藥背包、空字串＝沒有
var back := ""
var back_ammo := 0
var back_cooldown := 0.0
var back_charge := 0.0           # 背包使用中的倒數
var _back_salvo := 0
var _back_tick := 0.0
var _back_at := Vector3.ZERO
var _back_home: Part
var _back_want := false
var _era := 0
var _gat_count := 0
var free_point := Vector3.ZERO   # 自由瞄準：畫面中心對到的點
var free_part: Part              # 自由瞄準：準星對到的敵方部位

func setup() -> void:
	stats = loadout.derive()
	for d: Dictionary in unit.data.get("slots", []):
		var s := Slot.new()
		s.kind = str(d.get("w", ""))
		s.long = bool(d.get("l", false))
		s.arm = str(d.get("side", "R"))
		s.part = unit.parts.get(str(d.get("key", "")))
		s.muzzle = unit.get_node_or_null(d.get("muz", ^"")) if d.get("muz") is NodePath else null
		s.barrel = unit.get_node_or_null(d.get("barrel", ^"")) if d.get("barrel") is NodePath else null
		s.rotor = unit.get_node_or_null(d.get("rot", ^"")) if d.get("rot") is NodePath else null
		s.side = -1.0 if s.arm == "R" else 1.0
		s.heavy = bool(stats.arm_heavy[s.arm])
		_fill(s)
		slots.append(s)
	for k in ["ap", "he", "apds"]:
		if shells_left(k) > 0:
			shell = k
			break
	if unit.data.get("muzP") is Dictionary:
		back = "msl"
		back_ammo = 18 if Progress.has("s3") else 12
	elif unit.data.get("muzH") is NodePath:
		back = "how"
		back_ammo = 14 if Progress.has("s3") else 10
	elif unit.parts.has("pack"):
		back = str(loadout.mod.back)
		back_ammo = (4 if Progress.has("aY") else 3) if back == "rep" else 2
	_era = 3 if Progress.has("aX") else 0
	combat.player_era = _era
	targeting.combat = combat
	targeting.ai = battle.ai
	controls.button_up.connect(_on_button_up)
	controls.button_down.connect(_on_button_down)
	controls.aimed.connect(func(d: Vector2): rig.aim_drag(d, targeting.foe != null))

func _fill(s: Slot) -> void:
	var a := loadout.ammo_for(s.kind, s.long)
	if s.kind == "can":
		s.shells = a
		s.ammo = int(a.ap) + int(a.he) + int(a.apds)
	else:
		s.ammo = int(a.n)

## 所有主砲合計，這個彈種還剩幾發
func shells_left(kind: String) -> int:
	var n := 0
	for s in slots:
		if s.kind == "can" and s.part and s.part.alive:
			n += int(s.shells.get(kind, 0))
	return n

## 換下一種還有彈的彈種
func cycle_shell() -> void:
	var order := ["ap", "he", "apds"]
	for i in range(1, 4):
		var k: String = order[(order.find(shell) + i) % 3]
		if shells_left(k) > 0:
			shell = k
			return

## 給介面用：某隻手臂的按鍵名稱
func button_of(s: Slot) -> String:
	return "armR" if s.arm == "R" else "armL"

func _on_button_up(name: String, inside: bool) -> void:
	if unit == null or not unit.alive:
		return
	for s in slots:
		if name != button_of(s) or s.part == null or not s.part.alive:
			continue
		if not inside:
			combat.noted.emit(unit.pos + Vector3(0, 4, 0), "取消射擊", "g")
		elif s.kind == "gat":
			s.want = 0.0 if s.spin > 0.5 else 0.21     # 短按：補一小段射擊；按住夠久就放開即停
		elif s.cooldown > 0.0 or s.salvo > 0:
			combat.noted.emit(unit.pos + Vector3(0, 4, 0), "裝填中", "g")   # 不排隊，這次命令直接作廢
		else:
			s.want = 1.0
	if not inside:
		return
	if name == "back" and (back == "msl" or back == "how"):
		_back_want = true

func _on_button_down(name: String) -> void:
	if unit == null or not unit.alive:
		return
	match name:
		"lock": targeting.toggle_auto(unit, rig.orbit)
		"part": targeting.next_part()
		"target": targeting.next_foe(unit, rig.orbit)
		"shell": cycle_shell()
		"free": rig.set_free(not rig.free)
		"shoulder":
			if rig.free:
				rig.shoulder = -rig.shoulder

## 主砲目前彈種的裝填秒數
func reload_time(s: Slot = null) -> float:
	if s and s.kind == "rkt":
		return 4.5 if Progress.has("s2") else 6.0
	return float(Arsenal.SHELLS[shell].cd) * (1.15 if s and s.heavy else 1.0) * (0.92 if Progress.has("f1") else 1.0)

func _pulse(kind: String) -> void:
	for s in slots:
		if s.kind == kind:
			s.want = 0.4

func _process(dt: float) -> void:
	if unit == null:
		return
	if not unit.alive:
		unit.vel *= 0.9
		return
	_move(dt)
	var aim := _aim_point()
	var off := unit.aim_at(aim, 2.6 * float(stats.turn), dt)
	# 車體朝行進方向，但不離砲塔方向超過 0.9 弧度；倒著走時車尾朝行進方向
	var body := atan2(unit.vel.x, unit.vel.z) if unit.vel.length() > 0.8 else unit.aim_yaw
	if absf(angle_difference(unit.aim_yaw, body)) > PI / 2.0:
		body += PI
	body = unit.aim_yaw + clampf(angle_difference(unit.aim_yaw, body), -0.9, 0.9)
	unit.yaw = rotate_toward(unit.yaw, body, 2.4 * dt)
	var ready := off < 0.12
	for s in slots:
		s.want = maxf(0.0, s.want - dt)
		if s.kind == "can":
			_cannon(s, s.want > 0.0, ready, aim, dt)
		elif s.kind == "gat":
			_gatling(s, controls.is_held(button_of(s)) or s.want > 0.0, ready, aim, dt)
		elif s.kind == "rkt":
			_rocket_pod(s, s.want > 0.0, ready, aim, dt)
	_back(aim, dt)

func _move(dt: float) -> void:
	var inp := controls.move()
	var a := rig.orbit
	var lame := 0
	for k in unit.parts:
		if (unit.parts[k] as Part).lame:
			lame += 1
	var speed := SPEED * (1.0 - lame * float(stats.lame)) * float(stats.speed) * (1.0 - (0.21 if Progress.has("m1") else 0.42) * map.terrain_data.slow(unit.pos.x, unit.pos.z))
	var hull := unit.hull()
	if Progress.has("mX") and hull.hp < hull.max_hp * 0.35:
		speed *= 1.3                       # 急速脫離
	if Progress.has("a3") and battle.clock() - combat.player_hit_time > 5.0 and hull.hp < hull.max_hp * 0.6:
		hull.hp = minf(hull.max_hp * 0.6, hull.hp + 2.0 * dt)   # 戰場損管
	# 搖桿方向以鏡頭為準：往上推＝往畫面深處走
	var want := (Vector3(sin(a), 0, cos(a)) * -inp.y + Vector3(-cos(a), 0, sin(a)) * inp.x) * speed
	if battle.dev_walk > 0.0:
		want = Vector3(sin(a), 0, cos(a)) * battle.dev_walk
	unit.vel = unit.vel.lerp(want, minf(1.0, dt * 5.0))
	unit.pos.x += unit.vel.x * dt
	unit.pos.z += unit.vel.z * dt
	for i in Mover.block(unit, 1.5, map, combat.units + combat.wrecks, dt):
		var p: Dictionary = map.prop_info[i]
		combat.hit_prop(i, Vector3(p.x, Gfx.height(p.x, p.z) + 1.2, p.z), 99.0, p.has("seg"))
		if p.has("seg"):
			combat.noted.emit(unit.pos + Vector3(0, 3.5, 0), {"wire": "壓垮鐵絲網", "sand": "推倒沙包牆", "brick": "推倒石牆"}.get(p.kind, "推倒樹籬"), "y")

## 瞄準點：有鎖定就瞄選定的部位（算上砲彈飛行時間的提前量），沒有就瞄砲口前方 40 公尺
func _aim_point() -> Vector3:
	var a := rig.orbit
	targeting.update(unit, a)
	var part := targeting.part()
	if rig.free:
		_free_ray()
		combat.focus = free_part
		return free_point
	if targeting.foe and part:
		var c := part.center()
		combat.focus = part
		var shell_speed := float(Arsenal.SHELLS[shell].v) if Progress.has("f5") else 62.0   # 沒有火控計算機時一律用 62 公尺／秒估前置量
		return c + targeting.foe.vel * (c.distance_to(unit.pos) / shell_speed)
	combat.focus = null
	return unit.pos + Vector3(sin(a), 0, cos(a)) * 40.0 + Vector3(0, 2.4, 0)

## 自由瞄準：從鏡頭沿畫面中心打一條 200 公尺的射線，打到單位、場景物件或地面的那一點就是瞄準點
func _free_ray() -> void:
	var from := rig.view.camera.global_position
	var d := rig.aim_dir
	free_part = null
	var hit := unit.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * 200.0, Gfx.HIT_UNIT | Gfx.HIT_PROP, unit.hit_rids))
	var far := 200.0
	if not hit.is_empty():
		far = from.distance_to(hit.position)
		if (hit.collider as Object).has_meta("part"):
			free_part = (hit.collider as Object).get_meta("part")
	var t := 1.5
	while t < far:                     # 地面比物件近就用地面
		var q := from + d * t
		if q.y < Gfx.height(q.x, q.z):
			far = t
			free_part = null
			break
		t += 1.5
	free_point = from + d * far

## 給介面畫散布圈：目前會用的那隻手臂的散布半徑（公尺，在瞄準點上）
func spread_radius() -> float:
	var use: Slot = null
	for s in slots:
		if s.part and s.part.alive and (use == null or controls.is_held(button_of(s))):
			if use == null or controls.is_held(button_of(s)):
				use = s
	if use == null or use.muzzle == null:
		return 0.0
	if use.kind == "rkt":
		return sqrt(2.0) * 1.3
	var sp := float(stats.gatling.sp) if use.kind == "gat" else float(Arsenal.SHELLS[shell].sp) * (0.8 if use.long else 1.0)
	return sqrt(3.0) * sp * (1.6 if use.heavy else 1.0) * use.muzzle.global_position.distance_to(free_point)

func _eject(s: Slot, size: Vector3, color: Color) -> void:
	if s.muzzle == null:
		return
	var p := s.muzzle.global_position - Vector3(sin(unit.aim_yaw), 0, cos(unit.aim_yaw)) * 3.0
	fx.chips.add(p, Vector3(cos(unit.aim_yaw) * s.side * randf_range(2, 3.5), randf_range(2.5, 4), -sin(unit.aim_yaw) * s.side * randf_range(2, 3.5)), size, color)

func _cannon(s: Slot, on: bool, ready: bool, aim: Vector3, dt: float) -> void:
	s.cooldown -= dt
	s.recoil *= exp(-dt * 6.0)
	if s.barrel:
		s.barrel.position.z = -s.recoil * 0.6
	if int(s.shells.get(shell, 0)) <= 0 and shells_left(shell) <= 0:
		cycle_shell()                  # 這種彈打完了，自動換下一種
	if not (s.part and s.part.alive and int(s.shells.get(shell, 0)) > 0 and on and s.cooldown <= 0.0 and ready and s.muzzle):
		return
	var sh: Dictionary = Arsenal.SHELLS[shell]
	s.cooldown = reload_time(s)
	s.want = 0.0
	s.ammo -= 1
	s.shells[shell] = int(s.shells[shell]) - 1
	var m := s.muzzle.global_position
	var spread := float(sh.sp) * (0.8 if s.long else 1.0) * (1.6 if s.heavy else 1.0)
	if Progress.has("f3"): spread *= 0.8
	if Progress.has("m2") and unit.vel.length() > 1.0: spread *= 0.6
	if Progress.has("m5") and targeting.foe: spread *= 0.95
	var boost := Progress.has("f2")
	shots.fire(unit, m, aim, spread, sh.v, float(sh.pen) + (10.0 if boost else 0.0), float(sh.dmg) * (1.08 if boost else 1.0), true, sh.he, 1.6, 3.9 if Progress.has("fB") else Arsenal.HE_RADIUS)
	Sound.i.cannon(m, 1.15 if s.long else 1.0, true)
	fx.flash(m, 2.8 if s.long else 2.3, 5.5 if s.long else 4.5)
	fx.smoke(m, 5, 0.6, Color(0.62, 0.58, 0.5), 0.8, 1.0, 1.6, 0.8)
	fx.dust(Vector3(m.x, Gfx.height(m.x, m.z), m.z), 9, 1.0)
	s.recoil = 1.0
	unit.recoil = 0.9 if s.long else 0.7
	rig.shake = maxf(rig.shake, 0.36 if s.long else 0.28)
	_eject(s, Vector3(0.16, 0.16, 0.5), Color(0.85, 0.66, 0.3))

func _gatling(s: Slot, on: bool, ready: bool, aim: Vector3, dt: float) -> void:
	s.cooldown -= dt
	var g: Dictionary = stats.gatling
	var firing := s.part and s.part.alive and s.ammo > 0 and on
	s.spin += ((1.0 if firing else 0.0) - s.spin) * minf(1.0, dt * 5.0)
	if s.rotor and s.part and s.part.alive:
		s.rotor.rotation.z += s.spin * dt * 26.0
	if not (firing and s.spin > 0.5 and s.cooldown <= 0.0 and ready and s.muzzle):
		return
	s.cooldown = g.cd
	s.ammo = maxi(0, s.ammo - 2)
	var m := s.muzzle.global_position
	_gat_count += 1
	var chain := 20.0 if Progress.has("sY") and _gat_count % 4 == 0 else 0.0   # 穿甲彈鏈
	shots.fire(unit, m, aim, float(g.sp) * (1.6 if s.heavy else 1.0), Arsenal.GATLING_SPEED, float(g.pen) + chain, g.dmg)
	Sound.i.gatling(m, true)
	fx.flash(m, 0.95, 1.2)
	rig.shake = maxf(rig.shake, 0.05)
	_eject(s, Vector3(0.07, 0.07, 0.24), Color(0.95, 0.76, 0.34))

## 火箭莢艙：一輪 6 發連射，之後裝填 6 秒
func _rocket_pod(s: Slot, on: bool, ready: bool, aim: Vector3, dt: float) -> void:
	s.cooldown -= dt
	var alive := s.part and s.part.alive
	if alive and s.ammo > 0 and on and s.cooldown <= 0.0 and ready and s.salvo == 0:
		s.want = 0.0
		s.salvo = mini(6, s.ammo)
		s.salvo_tick = 0.0
		s.cooldown = reload_time(s)
		s.salvo_at = aim
	if s.salvo > 0 and alive and s.muzzle:
		s.salvo_tick -= dt
		if s.salvo_tick <= 0.0:
			s.salvo_tick = 0.1
			s.salvo -= 1
			s.ammo -= 1
			rockets.launch(unit, s.muzzle.global_position, s.salvo_at + Vector3(randf_range(-1.3, 1.3), 0, randf_range(-1.3, 1.3)), 0.1)
			rig.shake = maxf(rig.shake, 0.12)

## 背部：飛彈一輪 4 發會追蹤鎖定的部位；曲射砲打到瞄準點；背包要停下來按住才會完成（維修 4 秒、補彈 3 秒）
func _back(aim: Vector3, dt: float) -> void:
	back_cooldown -= dt
	var want := _back_want
	_back_want = false
	if back == "rep" or back == "amm":
		var pack: Part = unit.parts.get("pack")
		var live := pack != null and pack.alive and back_ammo > 0
		if not live:
			back_charge = 0.0
			return
		if controls.is_held("back") and back_charge <= 0.0 and back_cooldown <= 0.0:
			back_charge = (3.0 if Progress.has("aY") else 4.0) if back == "rep" else 3.0
			combat.noted.emit(unit.pos + Vector3(0, 4, 0), "維修中，別移動" if back == "rep" else "補彈中，別移動", "y")
		if back_charge > 0.0:
			if unit.vel.length() > 1.2 or not controls.is_held("back"):
				back_charge = 0.0
				back_cooldown = 0.6
				combat.noted.emit(unit.pos + Vector3(0, 4, 0), "中斷", "r")
				return
			back_charge -= dt
			if back_charge <= 0.0:
				back_cooldown = 0.6
				back_ammo -= 1
				if back == "rep":
					for k in unit.parts:
						var q: Part = unit.parts[k]
						if q.alive:
							q.hp = minf(q.max_hp, q.hp + q.max_hp * (0.38 if Progress.has("a5") else 0.3))
					combat.noted.emit(unit.pos + Vector3(0, 4, 0), "維修完成", "y")
				else:
					for s in slots:
						if s.part and s.part.alive:
							_fill(s)
					combat.noted.emit(unit.pos + Vector3(0, 4, 0), "補彈完成", "y")
		return
	if back == "how":
		var p: Part = unit.parts.get("how")
		var muzzle := unit.get_node_or_null(unit.data.muzH) as Node3D
		if p and p.alive and back_ammo > 0 and want and back_cooldown <= 0.0 and muzzle:
			back_cooldown = 7.0 * (0.85 if Progress.has("fY") else 1.0)
			back_ammo -= 1
			var t := aim + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
			t.y = Gfx.height(t.x, t.z)
			rockets.launch(unit, muzzle.global_position, t, 0.85, true, 11.0 * 1.25 if Progress.has("fY") else 0.0)
			Sound.i.cannon(muzzle.global_position, 1.1, false)
			fx.flash(muzzle.global_position, 2.2, 4.0)
			rig.shake = maxf(rig.shake, 0.25)
		return
	if back != "msl":
		return
	var pods := []
	for k in ["podL", "podR"]:
		var q: Part = unit.parts.get(k)
		if q and q.alive:
			pods.append(k)
	if not pods.is_empty() and back_ammo > 0 and want and back_cooldown <= 0.0 and _back_salvo == 0:
		_back_salvo = mini(4, back_ammo)
		_back_tick = 0.0
		back_cooldown = 9.0 * (0.85 if Progress.has("fY") else 1.0)
		_back_at = aim
		_back_home = free_part if rig.free else targeting.part()
	if _back_salvo > 0 and not pods.is_empty():
		_back_tick -= dt
		if _back_tick <= 0.0:
			_back_tick = 0.18
			var k: String = pods[_back_salvo % pods.size()]
			_back_salvo -= 1
			back_ammo -= 1
			var muzzle := unit.get_node_or_null((unit.data.muzP as Dictionary).get(k, ^"")) as Node3D
			if muzzle:
				rockets.launch(unit, muzzle.global_position, _back_at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), 0.5, false, 0.0, 0.0, _back_home if _back_home and _back_home.alive else null) if not Progress.has("fY") else rockets.launch(unit, muzzle.global_position, _back_at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), 0.5, false, 4.5 * 1.25, 0.0, _back_home if _back_home and _back_home.alive else null)
			rig.shake = maxf(rig.shake, 0.1)
