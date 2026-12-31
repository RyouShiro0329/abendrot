class_name BookDemo
extends Node
## 戰地百科的動作展示（主人 2026-12-23：增加讓模型動起來的按鈕，表演完整的動態還有攻擊）。
## 能做哪些動作是從單位自己的資料判斷的，不是每個單位另外寫，所以以後新增的單位自動有對應的按鍵：
##   移動：有腿的「行走」（腳會照步態邁步）、履帶與輪車「行駛」、飛行器「飛行」（旋翼與螺旋槳會轉）、列車「行駛」（來回開）。固定的工事沒有。
##   瞄準：砲塔左右掃、火砲上下擺（工事照它的射界；曲射的迫擊砲、榴彈砲、火箭砲抬高砲口）。
##   開火：每件武器各照自己的節奏與聲音，攻擊方式和戰場上一樣（武器清單 book_arms.gd、怎麼播 book_fire.gd）。沒有武器的（觀測所、設施）沒有這顆鍵。
##   升梯：報喪人觀測車的雲梯，放支腳 → 抬起 → 伸出三節 → 掃視，停一下再收回來（units/mast.gd，和戰場同一份）。
##   照明：哨站的探照燈左右掃（book_lamp.gd，光柱和戰場同一份）；瞄準與開火時也亮著。
##   展示：瞄準 → 開火 → 移動，循環播放。感測罩（units/sensor_eye.gd）播任何動作時都會左右掃視。
## 單位照常由 units/unit.gd 自己算步態與姿勢，這裡只是扮演「操控它的人」，餵位置、速度、砲塔角度進去。

var stage: BookStage
var unit: Unit
var action := "stop"
var _t := 0.0                    # 這個動作播了多久
var _lift := 0.0                 # 雲梯升到哪（0 收好、1 到頂）
var _angle := 0.0                # 繞圈走到哪裡
var _spec := {}
var guns := BookFire.new()       # 開火示範
var lamp := BookLamp.new()       # 探照燈示範
var ally := BookAlly.new()       # 友軍專用的動作（軍艦齊射、放跳板）
var test_speed := 0.0            # 測試用：指定行走速度

func attach(u: Unit) -> void:
	unit = u
	_spec = Spec.of(u)
	guns.stage = stage
	guns.arm(u)
	lamp.arm(u, stage.fx)
	ally.stage = stage
	ally.guns = guns
	if AllyRoster.is_ally(u):
		ally.attach(u)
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
	return not guns.weapons.is_empty()

## 這台單位有哪些動作可以播：[[代號, 按鍵上的字], …]
func actions() -> Array:
	if AllyRoster.is_ally(unit) and not ally.actions().is_empty():
		return ally.actions()
	var list := [["stop", "靜止"]]
	var mv := move_kind(unit)
	if mv != "":
		list.append(["move", {"legs": "行走", "drive": "行駛", "fly": "飛行", "rail": "行駛"}[mv]])
	if _can_fire():
		list.append(["aim", "瞄準"])
		list.append(["fire", "開火"])
	if Mast.has(unit):
		list.append(["mast", "升梯"])
	if BookLamp.has(unit):
		list.append(["lamp", "照明"])
	if _can_fire():
		list.append(["show", "展示"])
	return list

func play(key: String) -> void:
	action = key
	_t = 0.0
	guns.reset()
	if unit and AllyRoster.is_ally(unit):
		ally.reset()
		unit.tilt_target = Vector3.ZERO
	if key == "stop" and unit:
		unit.pos = Vector3.ZERO
		unit.vel = Vector3.ZERO
		unit.yaw = 0.0
		_lift = 0.0
		Mast.pose(unit, 0.0, 1.0, 0.0)
		unit.aim_yaw = 0.0
		unit.pitch = 0.0
		_angle = 0.0
		unit.wake()

func _process(dt: float) -> void:
	if guns.stage:
		guns.fly(dt)
	if unit == null or not is_instance_valid(unit):
		return
	lamp.step(unit, action != "stop", _t, dt)
	if action == "stop":
		guns.pose(1.0, false)
		return
	_t += dt
	unit.wake()                    # 固定工事平常不更新姿勢，要叫醒它
	SensorEye.track(unit, dt, _t)
	if AllyRoster.is_ally(unit) and ally.step(action, _t, dt):
		return
	if Mast.has(unit):             # 升 8 秒、在頂上掃 5 秒、收 8 秒、停 2 秒；播別的動作就先收起來
		var at := fmod(_t, Mast.SECONDS * 2.0 + 7.0)
		_lift = move_toward(_lift, 1.0 if action == "mast" and at < Mast.SECONDS + 5.0 else 0.0, dt / Mast.SECONDS)
		Mast.pose(unit, _lift, dt, _t)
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
			Rotor.spin(unit, dt)
	if act == "aim" or act == "fire":
		_aim(dt, act == "fire")
	else:
		unit.aim_yaw = rotate_toward(unit.aim_yaw, unit.yaw, dt * 1.5)
		unit.pitch = lerpf(unit.pitch, 0.0, minf(1.0, dt * 3.0))
	guns.pose(dt, act == "fire")
	if act == "fire":
		guns.step(dt)

func _move(dt: float) -> void:
	var mv := move_kind(unit)
	if mv == "rail":               # 列車：前後來回開
		var z := 11.0 * sin(_t * 0.45)
		unit.vel = Vector3(0, 0, (z - unit.pos.z) / maxf(dt, 0.001))
		unit.pos.z = z
		return
	var speed := float(_spec.get("v", 5.4 if unit.is_player else 3.0))
	if test_speed > 0.0:
		speed = test_speed
	var radius := maxf(16.0, stage._radius * 1.6) if mv == "fly" else maxf(8.0, stage._radius * 2.2)
	if mv == "fly":
		speed = clampf(speed, 6.0, 12.0)
		Rotor.spin(unit, dt)
	_angle += speed / radius * dt
	unit.pos = Vector3(radius * (1.0 - cos(_angle)), unit.pos.y, radius * sin(_angle))      # 從原地出發繞一個圈
	unit.yaw = _angle
	unit.vel = Vector3(sin(_angle), 0, cos(_angle)) * speed

## 瞄準：角度照戰場上真正的來（主人 2026-12-23：碉堡裡的砲往天空打、砲管穿出去——原本自己編了仰角）
##   方向：左右掃，範圍是規格表的射界 arc；沒有全向砲塔的固定戰鬥室／無砲塔載具不亂擺砲管，改用轉車身示意。
##   仰角：直射砲是平的；能俯仰的曲射砲（榴彈砲、火箭砲、海岸砲）照 units/gun_lay.gd——瞄準時抬著，開火時快打了才抬起來、打完放平裝填
func _is_fallbeil() -> bool:
	return str(unit.data.get("name", "")) == "Fallbeil"

func _gun_arc() -> float:
	var mode := str(_spec.get("mode", ""))
	if mode == "rock" and str(_spec.get("tg", "")) == "":
		return 0.0                          # 固定火箭架（輓歌 mob_tk 等）：鎖死在車體兩側，只靠轉車身
	if _spec.get("arc") != null:
		return float(_spec.arc)
	if _is_fallbeil():                      # 斷頭台（Fallbeil）固定戰鬥室重型驅逐戰車：fallbeil.scn 的 kind 是 "t"，用名稱辨識，限制在 ±9°
		return 0.16
	if unit.kind == "g" or unit.kind == "z":
		return 0.35                         # 固定機槍碉堡／刺蝟
	if unit.is_static and str(_spec.get("tg", "")) == "":
		return 0.0
	if unit.data.get("tur") is NodePath:
		var tur := unit.get_node_or_null(unit.data.tur)
		if tur and tur.get_child_count() == 1 and not (tur.get_child(0) is MeshInstance3D) and tur.get_child(0).get_child_count() == 0:
			return 0.0                      # 空的虛擬砲塔節點（沒有實際可轉的砲塔／砲盾）
	return 1.2

func _hull_turn_demo() -> bool:
	if move_kind(unit) != "drive":
		return false
	if _is_fallbeil():
		return true                         # 斷頭台固定戰鬥室
	if _spec.get("arc") != null and float(_spec.arc) <= 0.65:
		return true                         # 墳丘（0.20）、墓穴（0.24）、輓歌（0.60）等有限射界／固定架載具
	return false

func _aim(dt: float, firing: bool) -> void:
	var arc := _gun_arc()
	var phase := _t * (0.35 if firing else 0.7)
	if _hull_turn_demo():
		var hull_want := sin(phase) * 0.45  # 約 ±26° 轉動車身瞄準
		unit.yaw = rotate_toward(unit.yaw, _angle + hull_want, dt * (0.65 if firing else 0.9))
		var gun_sweep := sin(phase * 1.4) * minf(arc, 0.24) if arc > 0.0 else 0.0
		unit.aim_yaw = rotate_toward(unit.aim_yaw, unit.yaw + gun_sweep, dt * 1.2)
	else:
		var sweep := sin(phase) * minf(arc, 1.2)
		unit.aim_yaw = rotate_toward(unit.aim_yaw, unit.yaw + sweep, dt * 2.0)
	if GunLay.lifts(unit):
		GunLay.lay(unit, not firing or guns.raised(), dt)
	else:
		unit.pitch = lerpf(unit.pitch, 0.0, minf(1.0, dt * 2.5))
