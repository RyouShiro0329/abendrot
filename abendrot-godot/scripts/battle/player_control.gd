class_name PlayerControl
extends Node
## 座機操控：移動（含擋路）、車體與砲塔轉向、瞄準、兩臂武器開火。數值照舊版的預設配備。
## 鎖定與部位選擇在 battle/targeting.gd。主砲鍵放開時開火，機砲鍵按住連射。
## 還沒搬：背部飛彈、彈種切換、改裝與天賦的修正、開火鍵拖曳瞄準。

const SPEED := 5.4
const LOCK_RANGE := 90.0

## 一隻手臂上的武器
class Slot:
	var kind := ""               # can 主砲、gat 旋轉機砲、rkt 火箭莢艙
	var part: Part
	var muzzle: Node3D
	var barrel: Node3D
	var rotor: Node3D
	var side := 1.0              # 右臂 -1、左臂 +1（拋殼方向）
	var cooldown := 0.0
	var recoil := 0.0
	var spin := 0.0
	var ammo := 0
	var want := 0.0              # 輕點開火的指令保留多久

var battle: Node                 # battle.gd
var unit: Unit
var controls: TouchControls
var rig: CameraRig
var shots: Shots
var fx: Fx
var map: GameMap
var combat: Combat
var slots: Array[Slot] = []
var shell := "ap"
var targeting := Targeting.new()

func setup() -> void:
	for d: Dictionary in unit.data.get("slots", []):
		var s := Slot.new()
		s.kind = str(d.get("w", ""))
		s.part = unit.parts.get(str(d.get("key", "")))
		s.muzzle = unit.get_node_or_null(d.get("muz", ^""))
		s.barrel = unit.get_node_or_null(d.get("barrel", ^""))
		s.rotor = unit.get_node_or_null(d.get("rot", ^""))
		s.side = -1.0 if str(d.get("side", "R")) == "R" else 1.0
		s.ammo = Arsenal.CANNON_AMMO if s.kind == "can" else Arsenal.GATLING_AMMO
		slots.append(s)
	targeting.combat = combat
	targeting.ai = battle.ai
	controls.button_up.connect(_on_button_up)
	controls.button_down.connect(_on_button_down)

func _on_button_up(name: String, inside: bool) -> void:
	if name == "cannon" and inside:
		_pulse("can")

func _on_button_down(name: String) -> void:
	if unit == null or not unit.alive:
		return
	match name:
		"lock": targeting.toggle_auto(unit, rig.orbit)
		"part": targeting.next_part()
		"target": targeting.next_foe(unit, rig.orbit)

## 主砲目前彈種的裝填秒數
func reload_time() -> float:
	return float(Arsenal.SHELLS[shell].cd)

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
	var off := unit.aim_at(aim, 2.6, dt)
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
			_gatling(s, controls.is_held("gatling"), ready, aim, dt)

func _move(dt: float) -> void:
	var inp := controls.move()
	var a := rig.orbit
	var lame := 0
	for k in unit.parts:
		if (unit.parts[k] as Part).lame:
			lame += 1
	var speed := SPEED * (1.0 - lame * 0.3) * (1.0 - 0.42 * map.terrain_data.slow(unit.pos.x, unit.pos.z))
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
	if targeting.foe and part:
		var c := part.center()
		return c + targeting.foe.vel * (c.distance_to(unit.pos) / float(Arsenal.SHELLS[shell].v))
	return unit.pos + Vector3(sin(a), 0, cos(a)) * 40.0 + Vector3(0, 2.4, 0)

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
	if not (s.part and s.part.alive and s.ammo > 0 and on and s.cooldown <= 0.0 and ready and s.muzzle):
		return
	var sh: Dictionary = Arsenal.SHELLS[shell]
	s.cooldown = sh.cd
	s.want = 0.0
	s.ammo -= 1
	var m := s.muzzle.global_position
	shots.fire(unit, m, aim, sh.sp, sh.v, sh.pen, sh.dmg, true, sh.he)
	fx.flash(m, 2.3, 4.5)
	fx.smoke(m, 5, 0.6, Color(0.62, 0.58, 0.5), 0.8, 1.0, 1.6, 0.8)
	fx.dust(Vector3(m.x, Gfx.height(m.x, m.z), m.z), 9, 1.0)
	s.recoil = 1.0
	unit.recoil = 0.7
	rig.shake = maxf(rig.shake, 0.28)
	_eject(s, Vector3(0.16, 0.16, 0.5), Color(0.85, 0.66, 0.3))

func _gatling(s: Slot, on: bool, ready: bool, aim: Vector3, dt: float) -> void:
	s.cooldown -= dt
	var g := Arsenal.GATLINGS["std"] as Dictionary
	var firing := s.part and s.part.alive and s.ammo > 0 and on
	s.spin += ((1.0 if firing else 0.0) - s.spin) * minf(1.0, dt * 5.0)
	if s.rotor and s.part and s.part.alive:
		s.rotor.rotation.z += s.spin * dt * 26.0
	if not (firing and s.spin > 0.5 and s.cooldown <= 0.0 and ready and s.muzzle):
		return
	s.cooldown = g.cd
	s.ammo = maxi(0, s.ammo - 2)
	var m := s.muzzle.global_position
	shots.fire(unit, m, aim, g.sp, Arsenal.GATLING_SPEED, g.pen, g.dmg)
	fx.flash(m, 0.95, 1.2)
	rig.shake = maxf(rig.shake, 0.05)
	_eject(s, Vector3(0.07, 0.07, 0.24), Color(0.95, 0.76, 0.34))
