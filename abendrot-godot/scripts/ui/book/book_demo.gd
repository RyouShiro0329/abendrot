class_name BookDemo
extends Node
## 戰地百科的動作展示（主人 2026-12-23：增加讓模型動起來的按鈕，表演完整的動態還有攻擊）。
## 能做哪些動作是從單位自己的資料判斷的，不是每個單位另外寫，所以以後新增的單位自動有對應的按鍵：
##   移動：有腿的「行走」（腳會照步態邁步）、履帶與輪車「行駛」、飛行器「飛行」（旋翼與螺旋槳會轉）、列車「行駛」（來回開）。固定的工事沒有。
##   瞄準：砲塔左右掃、火砲上下擺（工事照它的射界；曲射的迫擊砲、榴彈砲、火箭砲抬高砲口）。
##   開火：每件武器各照自己的節奏與聲音（主砲照裝填時間一發一發打，機槍一串一串掃，火箭齊射後等裝填，見 _arm()），有砲口焰、硝煙、後座與曳光。沒有武器的（觀測所、設施）沒有這顆鍵。
##   升梯：報喪人觀測車的雲梯，放支腳 → 抬起 → 伸出三節 → 掃視，停一下再收回來（units/mast.gd，和戰場同一份）。
##   展示：瞄準 → 開火 → 移動，循環播放。感測罩（units/sensor_eye.gd）播任何動作時都會左右掃視。
## 單位照常由 units/unit.gd 自己算步態與姿勢，這裡只是扮演「操控它的人」，餵位置、速度、砲塔角度進去。

const INDIRECT := ["mort", "how", "rock", "coast"]      # 曲射

var stage: BookStage
var unit: Unit
var action := "stop"
var _t := 0.0                    # 這個動作播了多久
var _lift := 0.0                 # 雲梯升到哪（0 收好、1 到頂）
var _angle := 0.0                # 繞圈走到哪裡
var _muzzles: Array[Node3D] = []
var _spec := {}
var _weapons: Array[Weapon] = []
var test_speed := 0.0            # 測試用：指定行走速度
var _rounds: Array[Dictionary] = []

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
	var kind := str(unit.data.get("kind", "-"))
	if "yjoz".contains(kind):       # 機庫、油庫、指揮所、雷達站、發射井與自爆車（Igel）沒有武器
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
	if Mast.has(unit):
		list.append(["mast", "升梯"])
	if _can_fire():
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
		_lift = 0.0
		Mast.pose(unit, 0.0, 1.0, 0.0)
		unit.aim_yaw = 0.0
		unit.pitch = 0.0
		_angle = 0.0
		unit.wake()

func _process(dt: float) -> void:
	if not _rounds.is_empty() and stage:
		_fly(dt)
	if unit == null or not is_instance_valid(unit) or action == "stop":
		return
	_t += dt
	unit.wake()                    # 固定工事平常不更新姿勢，要叫醒它
	SensorEye.track(unit, dt, _t)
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
	if act == "fire":
		_fire(dt)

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
	var radius := 16.0 if mv == "fly" else maxf(8.0, stage._radius * 2.2)
	if mv == "fly":
		speed = clampf(speed, 6.0, 12.0)
		Rotor.spin(unit, dt)
	_angle += speed / radius * dt
	unit.pos = Vector3(radius * (1.0 - cos(_angle)), unit.pos.y, radius * sin(_angle))      # 從原地出發繞一個圈
	unit.yaw = _angle
	unit.vel = Vector3(sin(_angle), 0, cos(_angle)) * speed

## 瞄準：角度照戰場上真正的來（主人 2026-12-23：碉堡裡的砲往天空打、砲管穿出去——原本自己編了仰角）
##   方向：左右掃，範圍是規格表的射界 arc；沒有全向砲塔的固定戰鬥室／無砲塔載具不亂擺砲管，改用轉車身示意。
##   仰角：照 ai/gunnery.gd——火箭砲 0.7、海岸砲 0.25、其餘（直射砲、迫擊砲、榴彈砲）都是平的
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
	var mode := str(_spec.get("mode", ""))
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
	var want := 0.7 if mode == "rock" else (0.25 if mode == "coast" else 0.0)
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
	var tier := 0                # 口徑等級（fx/gunfire.gd）
	var lob := "how"             # 曲射砲的種類：mort、how、coast
	var fixed_hull := false      # 固定在車體上的副砲（例如墓碑 7.5 cm）：只沿車體朝向 unit.yaw 發射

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
	# 口徑等級：有規格表的照它的傷害算（和戰場同一條規則）；沒有的，單發砲當中口徑（大型的當大口徑），連發當機槍
	var dmg := float(_spec.get("dmg", 0.0))
	if unit.is_player:
		w.tier = Gunfire.MEDIUM if kind == "gun" else Gunfire.AUTO
	elif dmg > 0.0 and _weapons.is_empty():
		w.tier = Gunfire.tier(dmg, kind == "gun")
	else:
		w.tier = (Gunfire.HEAVY if big else Gunfire.MEDIUM) if kind == "gun" else Gunfire.MG
	var mode := str(_spec.get("mode", ""))
	w.lob = "mort" if mode == "mort" and not big else ("coast" if mode == "coast" or _spec.get("blast", false) else "how")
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
		var kind := str(d.get("kind", ""))
		var sub := str(d.get("sub", ""))
		for key: String in ["muzQ", "muzW"]:
			if d.get(key) is Array:
				main = d[key]
		var cd := float(_spec.get("cd", 4.0))
		if kind == "r" and sub == "M":
			pass                           # 導彈車廂（Raketenwagen）只有 muzR 大型導彈，沒有主砲
		elif mode == "flame":
			_weapon(main, "flame", 0.05)
		elif mode == "mg" or kind == "g":
			_weapon(main, "burst", float(_spec.get("mt", 0.06 if kind == "g" else 0.1)), 15, 1.3)
		elif kind == "n":
			_weapon(main, "burst", 0.08, 10, 1.4)       # Spinne 雙聯機槍
		elif kind == "r" and sub == "L":
			_weapon(main, "burst", 0.1, 12, 2.0)        # Panzerlok 車頂小機槍塔
		elif kind == "c" or kind == "s":
			_weapon(main, "burst", 0.12, 8, 2.4)        # 指揮機／偵察艇自衛機槍
		elif mode == "auto" or d.get("muzQ") is Array:
			_weapon(main, "burst", 0.14, int(_spec.get("clip", 8)), maxf(cd, 2.0))
		elif d.get("air", false):
			_weapon(main, "burst", 0.1, 8, 3.0)
		elif mode == "rock":
			_weapon(main, "salvo", 0.3, 6, minf(cd, 9.0), true, 1.0)
		elif d.get("muzW") is Array:
			_weapon(main, "burst", 0.28, 3, 4.0, true)  # Dreizack 三聯裝火砲
			if not _weapons.is_empty():
				_weapons[_weapons.size() - 1].tier = Gunfire.HEAVY
		elif INDIRECT.has(mode) or kind == "a":
			_weapon(main, "lob", clampf(cd if kind != "a" else 5.5, 2.0, 9.0), 1, 0.0, kind == "a" or mode != "mort" or float(_spec.get("dmg", 0.0)) >= 80.0)
		else:
			_weapon(main, "gun", clampf(cd, 1.5, 9.0), 1, 0.0, bool(d.get("big", false)) or float(_spec.get("dmg", 90.0)) >= 80.0)
		if d.get("muz2") is NodePath and d.get("muz2") != d.get("muz") and unit.parts.has("mg"):
			_weapon([d.muz2], "burst", 0.11, 9, 3.5, false, 1.8)
		if d.get("muzP") is Dictionary:
			_weapon((d.muzP as Dictionary).values(), "salvo", 0.35, 4, 7.0, false, 2.6)
	if d.get("muzH") is NodePath:
		var sc: Variant = _spec.get("sec")
		if sc is Dictionary:
			var sc_dmg := float(sc.get("dmg", 88.0))
			_weapon([d.muzH], "gun", clampf(float(sc.get("cd", 5.2)), 1.5, 9.0), 1, 0.0, sc_dmg >= 80.0, 2.0)
			if not _weapons.is_empty():
				var sw := _weapons[_weapons.size() - 1]
				sw.fixed_hull = true
				sw.tier = Gunfire.tier(sc_dmg, true)
		else:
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

## 打一發：砲口特效、聲音、後座都叫戰場用的那一份（fx/gunfire.gd），所以和實戰看到的一樣；彈頭飛出去的樣子也照畫
func _shoot(w: Weapon, m: Node3D) -> void:
	var at := m.global_position
	var mode := str(_spec.get("mode", ""))
	if (mode == "mort" or mode == "rock") and m.get_parent() is MeshInstance3D:
		var pm := m.get_parent() as MeshInstance3D
		if pm.mesh:
			var bb := pm.mesh.get_aabb()
			if bb.end.z - m.position.z > 0.15:
				at = pm.to_global(Vector3(m.position.x, bb.get_center().y, bb.end.z))
	var yaw_use := unit.yaw if w.fixed_hull else unit.aim_yaw
	var pitch_use := 0.0 if w.fixed_hull else unit.pitch
	var dir := Vector3(sin(yaw_use) * cos(pitch_use), sin(pitch_use), cos(yaw_use) * cos(pitch_use))
	var fx := stage.fx
	match w.kind:
		"flame":                   # 噴火：一道往前噴的火舌
			for i in 3:
				fx.fire(at + dir * randf_range(1.0, 9.0) + Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.5), randf_range(-0.4, 0.4)), randf_range(0.5, 1.1))
			return
		"salvo":
			Gunfire.rocket(fx, at, dir)
			Sound.i.missile(at)
			_rounds.append({"p": at, "d": (dir + Vector3(0, 0.2, 0)).normalized(), "v": 45.0, "tier": -1, "t": 0.0})
			return
		"lob":
			Gunfire.lob(fx, at, dir, w.lob)
			if w.lob == "mort":
				Sound.i.cannon(at, 0.7)
			else:
				Sound.i.artillery(at, 1.6)
			unit.recoil = 1.5
			_rounds.append({"p": at, "d": dir, "v": 55.0, "tier": Gunfire.HEAVY if w.lob != "mort" else Gunfire.LIGHT, "t": 0.0})
			return
	Gunfire.fire(fx, at, dir, w.tier)
	Gunfire.sound(at, w.tier, unit.is_player)
	if w.tier >= Gunfire.LIGHT:
		unit.recoil = [0.0, 0.0, 0.9, 1.1, 1.5][w.tier]
	_rounds.append({"p": at, "d": dir, "v": 110.0 if w.tier >= Gunfire.LIGHT else 75.0, "tier": w.tier, "t": 0.0})

## 飛行中的彈頭（只是畫面，不會打到東西）：照戰場的畫法拖曳光，落地有落地的樣子
func _fly(dt: float) -> void:
	var keep: Array[Dictionary] = []
	for r: Dictionary in _rounds:
		var step: float = r.v * dt
		r.p += r.d * step
		r.d = (r.d * r.v + Vector3(0, -Arsenal.GRAVITY * dt, 0)).normalized()
		r.t += dt
		if r.p.y < Gfx.height(r.p.x, r.p.z):
			if int(r.tier) >= 0:
				Gunfire.ground(stage.fx, Vector3(r.p.x, Gfx.height(r.p.x, r.p.z) + 0.1, r.p.z), r.d, int(r.tier))
			continue
		if r.t > 1.4:
			continue
		if int(r.tier) >= 0:
			Gunfire.trace(stage.fx, r.p, r.d, step, dt, int(r.tier))
		else:                      # 火箭：尾焰加一道白煙
			stage.fx.dot(r.p, Vector3.ZERO, 0.4, Color(1, 0.7, 0.3), dt * 1.01, 3).fade = false
			var q := stage.fx.dot(r.p, Vector3(randf_range(-0.3, 0.3), 0.3, randf_range(-0.3, 0.3)), 0.4, Color(0.84, 0.82, 0.78, 0.8), randf_range(0.8, 1.3), 0)
			q.grow = 2.0
		keep.append(r)
	_rounds = keep
