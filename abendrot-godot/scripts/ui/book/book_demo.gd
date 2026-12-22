class_name BookDemo
extends Node
## 戰地百科的動作展示（主人 2026-12-23：增加讓模型動起來的按鈕，表演完整的動態還有攻擊）。
## 能做哪些動作是從單位自己的資料判斷的，不是每個單位另外寫，所以以後新增的單位自動有對應的按鍵：
##   移動：有腿的「行走」（腳會照步態邁步）、履帶與輪車「行駛」、飛行器「飛行」（旋翼與螺旋槳會轉）、列車「行駛」（來回開）。固定的工事沒有。
##   瞄準：砲塔左右掃、火砲上下擺（工事照它的射界；曲射的迫擊砲、榴彈砲、火箭砲抬高砲口）。
##   開火：照它的射擊方式——單發砲、機槍與機砲連發、火箭齊射、噴火——有砲口焰、硝煙、後座與曳光。沒有武器的（觀測所、設施）沒有這顆鍵。
##   展示：瞄準 → 開火 → 移動，循環播放。
## 單位照常由 units/unit.gd 自己算步態與姿勢，這裡只是扮演「操控它的人」，餵位置、速度、砲塔角度進去。

const INDIRECT := ["mort", "how", "rock", "coast"]      # 曲射：開火時砲口抬高
const RAPID := ["mg", "auto", "heli", "dive"]           # 連發

var stage: BookStage
var unit: Unit
var action := "stop"
var _t := 0.0                    # 這個動作播了多久
var _angle := 0.0                # 繞圈走到哪裡
var _shot := 0.0                 # 下一發還要多久
var _burst := 0
var _muzzles: Array[Node3D] = []
var _next := 0
var _spec := {}

func attach(u: Unit) -> void:
	unit = u
	_spec = u.data.get("sp") if u.data.get("sp") is Dictionary else {}
	_muzzles.clear()
	for n: Node in u.find_children("*", "Node3D", true, false):
		if not (n is MeshInstance3D) and str(n.name).to_lower().contains("muz"):
			_muzzles.append(n)
	play("stop")

## 這台單位怎麼移動：legs 行走、drive 行駛、fly 飛行、rail 列車，空字串＝不會動
static func move_kind(u: Unit) -> String:
	var sp: Dictionary = u.data.get("sp") if u.data.get("sp") is Dictionary else {}
	var kind := str(u.data.get("kind", ""))
	if u.data.get("air", false):
		return "fly"
	if kind == "r" or str(sp.get("mv", "")) == "rail":
		return "rail"
	if not (u.data.get("legs", []) as Array).is_empty():
		return "legs"
	if "tusz".contains(kind) and kind != "" or ["trk", "whl", "amph"].has(str(sp.get("mv", ""))):
		return "drive"
	return ""

func _can_fire() -> bool:
	if "yjo".contains(str(unit.data.get("kind", "-"))):      # 機庫、油庫、指揮所、雷達站、發射井這類設施沒有武器
		return false
	return not _muzzles.is_empty() and str(_spec.get("mode", "")) != "obs"

## 這台單位有哪些動作可以播：[[代號, 按鍵上的字], …]
func actions() -> Array:
	var list := [["stop", "靜止"]]
	var mv := move_kind(unit)
	if mv != "":
		list.append(["move", {"legs": "行走", "drive": "行駛", "fly": "飛行", "rail": "行駛"}[mv]])
	if _can_fire():
		list.append(["aim", "瞄準"])
		list.append(["fire", "開火"])
	if list.size() > 2:
		list.append(["show", "展示"])
	return list

func play(key: String) -> void:
	action = key
	_t = 0.0
	_shot = 0.4
	_burst = 0
	if key == "stop" and unit:
		unit.pos = Vector3.ZERO
		unit.vel = Vector3.ZERO
		unit.yaw = 0.0
		unit.aim_yaw = 0.0
		unit.pitch = 0.0
		_angle = 0.0
		unit.wake()

func _process(dt: float) -> void:
	if unit == null or not is_instance_valid(unit) or action == "stop":
		return
	_t += dt
	unit.wake()                    # 固定工事平常不更新姿勢，要叫醒它
	var act := action
	if act == "show":              # 瞄準 4 秒 → 開火 6 秒 → 移動 8 秒（不會動的就只有前兩段）
		var cycle := 18.0 if move_kind(unit) != "" else 10.0
		var at := fmod(_t, cycle)
		act = "aim" if at < 4.0 else ("fire" if at < 10.0 else "move")
	if act == "move":
		_move(dt)
	else:
		unit.vel = unit.vel.lerp(Vector3.ZERO, minf(1.0, dt * 4.0))
		if move_kind(unit) == "fly":
			_spin(dt)
	if act == "aim" or act == "fire":
		_aim(dt, act == "fire")
	else:
		unit.aim_yaw = rotate_toward(unit.aim_yaw, unit.yaw, dt * 1.5)
		unit.pitch = lerpf(unit.pitch, 0.0, minf(1.0, dt * 3.0))
	if act == "fire":
		_fire(dt)

func _move(dt: float) -> void:
	var mv := move_kind(unit)
	if mv == "rail":               # 列車：前後來回開
		var z := 11.0 * sin(_t * 0.45)
		unit.vel = Vector3(0, 0, (z - unit.pos.z) / maxf(dt, 0.001))
		unit.pos.z = z
		return
	var speed := float(_spec.get("v", 5.4 if unit.is_player else 3.6))
	var radius := 16.0 if mv == "fly" else maxf(8.0, stage._radius * 2.2)
	if mv == "fly":
		speed = clampf(speed, 6.0, 12.0)
		_spin(dt)
	_angle += speed / radius * dt
	unit.pos = Vector3(radius * (1.0 - cos(_angle)), unit.pos.y, radius * sin(_angle))      # 從原地出發繞一個圈
	unit.yaw = _angle
	unit.vel = Vector3(sin(_angle), 0, cos(_angle)) * speed

## 螺旋槳與旋翼（照 battle/ai/air.gd 的轉法）
func _spin(dt: float) -> void:
	for key: String in ["propM", "prop", "fanP"]:
		var n := unit.get_node_or_null(unit.data[key]) as Node3D if unit.data.get(key) is NodePath else null
		if n:
			n.rotation.z += 45.0 * dt
	var i := 0
	for key: String in ["bladeA", "bladeB"]:
		var n := unit.get_node_or_null(unit.data[key]) as Node3D if unit.data.get(key) is NodePath else null
		if n:
			n.rotation.y += (24.0 if i == 0 else -24.0) * dt
		i += 1
	if unit.data.get("rotG") is Array:
		i = 0
		for path: NodePath in unit.data.rotG:
			var n := unit.get_node_or_null(path) as Node3D
			if n:
				n.rotation.y += (20.0 if i == 0 else -20.0) * dt
			i += 1

func _aim(dt: float, firing: bool) -> void:
	var mode := str(_spec.get("mode", ""))
	var arc := float(_spec.get("arc", 1.1))
	if unit.is_static and float(_spec.get("tr", 0.0)) <= 0.0 and not _spec.is_empty():
		arc = 0.0                    # 不能轉向的工事只打正前方
	var sweep := sin(_t * (0.35 if firing else 0.7)) * minf(arc, 1.3)
	unit.aim_yaw = rotate_toward(unit.aim_yaw, unit.yaw + sweep, dt * 2.0)
	var want := 0.72 if INDIRECT.has(mode) else 0.1 + 0.1 * sin(_t * 1.1)
	unit.pitch = lerpf(unit.pitch, want, minf(1.0, dt * 2.5))

func _fire(dt: float) -> void:
	_shot -= dt
	if _shot > 0.0 or _muzzles.is_empty():
		return
	var mode := str(_spec.get("mode", ""))
	var label := ""
	for k: String in unit.parts:
		if ["gun", "mg", "head"].has(k):
			label = (unit.parts[k] as Part).label
	var rapid := RAPID.has(mode) or (_spec.is_empty() and (label.contains("機槍") or label.contains("機砲") or label.contains("公釐")))
	var m := _muzzles[_next % _muzzles.size()]
	_next += 1
	if not is_instance_valid(m) or not m.is_inside_tree():
		return
	var at := m.global_position
	var dir := Vector3(sin(unit.aim_yaw) * cos(unit.pitch), sin(unit.pitch), cos(unit.aim_yaw) * cos(unit.pitch))
	var fx := stage.fx
	if mode == "flame":            # 噴火：一道往前噴的火舌
		for i in 3:
			fx.fire(at + dir * randf_range(1.0, 9.0) + Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.5), randf_range(-0.4, 0.4)), randf_range(0.5, 1.1))
		_shot = 0.05
		return
	var big := not rapid and (bool(unit.data.get("big", false)) or float(_spec.get("dmg", 90.0)) >= 80.0 or INDIRECT.has(mode))
	fx.muzzle(at, dir, big)
	fx.flash(at, 3.4 if big else (2.2 if not rapid else 1.0), 6.5 if big else (4.0 if not rapid else 1.4))
	if not rapid:
		fx.smoke(at, 9 if big else 5, 1.0 if big else 0.7, Color(0.64, 0.6, 0.52), 1.2, 1.0, 1.6, 0.85)
		fx.dust(Vector3(at.x, Gfx.height(at.x, at.z), at.z), 14 if big else 8, 1.3 if big else 0.9)
	var tracer := fx.dot(at, dir * (60.0 if INDIRECT.has(mode) else 110.0), 0.3 if not rapid else 0.12, Color(1, 0.76, 0.32), 0.5, 2)
	tracer.stretch = 12.0
	tracer.fade = false
	unit.recoil = 1.5 if big else (1.0 if not rapid else 0.25)
	if rapid:
		Sound.i.gatling(at, false)
	else:
		Sound.i.cannon(at, 1.25 if big else 0.95)
	# 下一發：連發是一串打完停一下；火箭是齊射；單發砲照它的裝填時間（展示用，壓在 1.2～2.6 秒之間）
	_burst += 1
	if rapid:
		var clip := int(_spec.get("clip", 10))
		_shot = 0.1 if _burst % clip != 0 else 1.1
	elif mode == "rock":
		_shot = 0.28 if _burst % 6 != 0 else 3.2
	else:
		_shot = clampf(float(_spec.get("cd", 4.0)) * 0.45, 1.2, 2.6)
