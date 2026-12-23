class_name BookDemo
extends Node
## 戰地百科的動作展示（主人 2026-12-23：增加讓模型動起來的按鈕，表演完整的動態還有攻擊）。
## 能做哪些動作是從單位自己的資料判斷的，不是每個單位另外寫，所以以後新增的單位自動有對應的按鍵：
##   移動：有腿的「行走」（腳會照步態邁步）、履帶與輪車「行駛」、飛行器「飛行」（旋翼與螺旋槳會轉）、列車「行駛」（來回開）。固定的工事沒有。
##   瞄準：砲塔左右掃、火砲上下擺（工事照它的射界；曲射的迫擊砲、榴彈砲、火箭砲抬高砲口）。
##   開火：每件武器各照自己的節奏與聲音（主砲照裝填時間一發一發打，機槍一串一串掃，火箭齊射後等裝填，見 _arm()），有砲口焰、硝煙、後座與曳光。沒有武器的（觀測所、設施）沒有這顆鍵。
##   展示：瞄準 → 開火 → 移動，循環播放。
## 單位照常由 units/unit.gd 自己算步態與姿勢，這裡只是扮演「操控它的人」，餵位置、速度、砲塔角度進去。

const INDIRECT := ["mort", "how", "rock", "coast"]      # 曲射：開火時砲口抬高

var stage: BookStage
var unit: Unit
var action := "stop"
var _t := 0.0                    # 這個動作播了多久
var _angle := 0.0                # 繞圈走到哪裡
var _muzzles: Array[Node3D] = []
var _spec := {}
var _weapons: Array[Weapon] = []

func attach(u: Unit) -> void:
	unit = u
	_spec = u.data.get("sp") if u.data.get("sp") is Dictionary else {}
	_muzzles.clear()
	for n: Node in u.find_children("*", "Node3D", true, false):
		if not (n is MeshInstance3D) and str(n.name).to_lower().contains("muz"):
			_muzzles.append(n)
	_arm()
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
	for w: Weapon in _weapons:       # 每件武器從頭開始算自己的節奏
		w.left = 0
		w.timer = w.first
		w.shots = 0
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

## 一件武器：砲口、怎麼打、多久一發、什麼聲音。開火展示時每件武器各跑各的節奏
## （主人 2026-12-23：主砲和機槍射速一樣、音效一樣、一直瘋狂開火——原本是所有砲口共用一個節奏）
class Weapon:
	var muzzles: Array[Node3D] = []
	var kind := "gun"            # gun 單發砲、burst 機槍機砲（一串之後停）、salvo 火箭飛彈齊射、lob 曲射砲、flame 噴火
	var gap := 4.0               # gun/lob：裝填秒數；burst/salvo：一串裡每發的間隔
	var count := 1               # burst/salvo：一串幾發
	var rest := 3.0              # burst/salvo：兩串之間停多久
	var big := false
	var first := 0.6             # 按下開火後多久打第一發
	var timer := 0.6
	var left := 0
	var next := 0
	var shots := 0               # 這次展示打了幾發（測試用）

func _weapon(paths: Array, kind: String, gap: float, count := 1, rest := 3.0, big := false, first := 0.6) -> void:
	var w := Weapon.new()
	for path: Variant in paths:
		var n := unit.get_node_or_null(path) as Node3D if path is NodePath else null
		if n and not w.muzzles.has(n):
			w.muzzles.append(n)
	if w.muzzles.is_empty():
		return
	w.kind = kind
	w.gap = gap
	w.count = count
	w.rest = rest
	w.big = big
	w.first = first
	_weapons.append(w)

## 從單位資料列出它的武器，數值盡量用戰場上真正的：
##   敵方有規格表的：主武器照 sp 的 mode、cd（裝填）、clip（一夾幾發）、mt（機槍每發間隔）；車體機槍照 ai/driving.gd（0.11 秒一發，掃約一秒，停 2.5～4.5 秒）
##   飛行器：照 ai/air.gd（一串 6～10 發、間隔 0.1 秒、兩串之間約 3 秒）
##   座機：主砲照穿甲彈的裝填，旋轉機砲照標準型的射速（battle/arsenal.gd）
##   沒有規格表的（二、三、四代，目前還沒上戰場，沒有真正的數值）：主砲 4 秒一發，副機槍同車體機槍
func _arm() -> void:
	_weapons.clear()
	var d := unit.data
	var mode := str(_spec.get("mode", ""))
	if unit.is_player:
		for sl: Dictionary in d.get("slots", []):
			if str(sl.get("w", "")) == "gat":
				_weapon([sl.get("muz")], "burst", float(Arsenal.GATLINGS.std.cd), 28, 1.6, false, 2.2)
			else:
				_weapon([sl.get("muz")], "gun", float(Arsenal.SHELLS.ap.cd), 1, 0.0, true)
	else:
		var main: Array = [d.get("muz")]
		for key: String in ["muzQ", "muzW"]:
			if d.get(key) is Array:
				main = d[key]
		var cd := float(_spec.get("cd", 4.0))
		if mode == "flame":
			_weapon(main, "flame", 0.05)
		elif mode == "mg":
			_weapon(main, "burst", float(_spec.get("mt", 0.1)), 15, 1.3)
		elif mode == "auto" or d.get("muzQ") is Array:
			_weapon(main, "burst", 0.14, int(_spec.get("clip", 8)), maxf(cd, 2.0))
		elif d.get("air", false):
			_weapon(main, "burst", 0.1, 8, 3.0)
		elif mode == "rock":
			_weapon(main, "salvo", 0.3, 6, minf(cd, 9.0), true, 1.0)
		elif INDIRECT.has(mode):
			_weapon(main, "lob", clampf(cd, 2.0, 9.0), 1, 0.0, mode != "mort" or float(_spec.get("dmg", 0.0)) >= 80.0)
		else:
			_weapon(main, "gun", clampf(cd, 1.5, 9.0), 1, 0.0, bool(d.get("big", false)) or float(_spec.get("dmg", 90.0)) >= 80.0)
		if d.get("muz2") is NodePath and d.get("muz2") != d.get("muz") and unit.parts.has("mg"):
			_weapon([d.muz2], "burst", 0.11, 9, 3.5, false, 1.8)
		if d.get("muzP") is Dictionary:
			_weapon((d.muzP as Dictionary).values(), "salvo", 0.35, 4, 7.0, false, 2.6)
	if d.get("muzH") is NodePath:
		_weapon([d.muzH], "lob", 6.0, 1, 0.0, true, 2.0)
	for key: String in ["muzR", "bmuz"]:
		if d.get(key) is NodePath:
			_weapon([d[key]], "salvo", 0.5, 2, 8.0, true, 1.5)
	if _weapons.is_empty() and not _muzzles.is_empty():      # 資料裡沒有標砲口的：把找到的砲口當一門單發砲
		_weapon(_muzzles.map(func(n: Node3D) -> NodePath: return unit.get_path_to(n)), "gun", 4.0)

func _fire(dt: float) -> void:
	for w: Weapon in _weapons:
		w.timer -= dt
		if w.timer > 0.0:
			continue
		var m := w.muzzles[w.next % w.muzzles.size()]
		w.next += 1
		if not is_instance_valid(m) or not m.is_inside_tree():
			w.timer = 1.0
			continue
		_shoot(w, m)
		w.shots += 1
		if w.kind == "burst" or w.kind == "salvo":
			w.left = (w.left if w.left > 0 else w.count) - 1
			w.timer = w.gap if w.left > 0 else w.rest
		else:
			w.timer = w.gap

func _shoot(w: Weapon, m: Node3D) -> void:
	var at := m.global_position
	var dir := Vector3(sin(unit.aim_yaw) * cos(unit.pitch), sin(unit.pitch), cos(unit.aim_yaw) * cos(unit.pitch))
	var fx := stage.fx
	match w.kind:
		"flame":                   # 噴火：一道往前噴的火舌
			for i in 3:
				fx.fire(at + dir * randf_range(1.0, 9.0) + Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.5), randf_range(-0.4, 0.4)), randf_range(0.5, 1.1))
		"burst":
			fx.flash(at, 0.6, 0.9)
			_tracer(at, dir * 110.0, 0.12)
			Sound.i.gatling(at, unit.is_player)
		"salvo":
			fx.flash(at, 2.0, 3.0)
			fx.smoke(at - dir * 0.6, 6, 0.8, Color(0.74, 0.72, 0.68), 1.4, 1.0, 1.8, 0.8)
			_tracer(at, (dir + Vector3(0, 0.25, 0)) * 55.0, 0.34)
			Sound.i.missile(at)
		_:
			fx.muzzle(at, dir, w.big)
			fx.flash(at, 3.6 if w.big else 2.6, 7.0 if w.big else 5.0)
			fx.smoke(at, 10 if w.big else 6, 1.1 if w.big else 0.75, Color(0.64, 0.6, 0.52), 1.2, 1.0, 1.6, 0.85)
			fx.dust(Vector3(at.x, Gfx.height(at.x, at.z), at.z), 18 if w.big else 10, 1.5 if w.big else 1.1)
			_tracer(at, dir * (60.0 if w.kind == "lob" else 110.0), 0.3)
			unit.recoil = 1.5 if w.big else 1.1
			if w.kind == "lob" and w.big:
				Sound.i.artillery(at, 1.6)
			else:
				Sound.i.cannon(at, 1.3 if w.big else 1.0, unit.is_player)

func _tracer(at: Vector3, vel: Vector3, size: float) -> void:
	var t := stage.fx.dot(at, vel, size, Color(1, 0.76, 0.32), 0.5, 2)
	t.stretch = 12.0
	t.fade = false
