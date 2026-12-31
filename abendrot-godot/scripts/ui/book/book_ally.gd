class_name BookAlly
extends RefCounted
## 友軍在百科裡會做哪些動作（單位怎麼組在 world/ally_roster.gd）。戰車、飛機走一般單位那一套（book_demo.gd），這裡管的是別的單位沒有的：
##   軍艦：瞄準（主砲、副砲朝同一個目標轉，抬到射擊仰角；防空砲朝天上找）、開火（照這艘船真正的打法，砲塔分批齊射）。
##     砲塔怎麼轉、射界到哪裡讀船自己的資料（units/warship.gd）；砲塔分批照搶灘開場那一份（world/warships.gd 的 HALVES）；火光是 fx/naval_blast.gd。
##   戰車登陸艦：開艙門（先開門，再放跳板，收的時候反過來）。登陸艇：放跳板（倒下的快慢和戰場同一份）。
## 示範時主砲塔轉得比實船快（真的內華達號每秒兩度，轉到舷側要四十幾秒），其他照實船。

const HURRY := 0.36              # 示範時砲塔每秒至少轉幾弧度（二十度）
const BEAM := 1.35               # 目標在船頭往左舷幾弧度（左舷正橫是 1.57，偏前面一點，所有主砲塔都轉得到）
const FAR := 400.0
const LOFT := {"main": 0.24, "side": 0.2}        # 主砲、副砲抬多高（弧度）
const SKYWARD := 0.75            # 防空砲抬多高
const TURN_GAP := 2.6            # 同一輪裡，前後兩批差幾秒（world/warships.gd 的開場是一秒多，這裡讓人看得清楚）
const CYCLE := 9.0               # 兩輪之間（實際要 20～40 秒，百科的重砲一律縮短成 9 秒）
const SIDE_GAP := 4.5
const SPEED := 155.0
## 哪一艘照 Warships.HALVES 的第幾份；沒寫的（貝爾法斯特號）前兩座、後兩座分兩批
const PLAN := {"bismarck": 0, "rodney": 1, "nevada": 2}
const PAIRS := [[[0, [0, 1, 2]], [1, [0, 1, 2]]], [[2, [0, 1, 2]], [3, [0, 1, 2]]]]
## 防空砲：種類 → [口徑等級, 每發間隔, 一串幾發, 停幾秒]
const FLAK := {"heavy": [Gunfire.HEAVY, 2.6, 1, 0.0], "twin": [Gunfire.AUTO, 0.22, 8, 1.8], "single": [Gunfire.MG, 0.12, 12, 1.4]}
const BOFORS := [Gunfire.AUTO, 0.25, 6, 1.6]      # 戰車登陸艦的「重」砲是 40 公厘
const DOOR := [8.0, 8.0, 4.0]                     # 開門、放跳板、停著各幾秒（照 HURRY 算過：門轉 75 度、跳板 74 度）

var stage: BookStage
var guns: BookFire
var unit: Unit
var ship: Warship
var volleys := 0                 # 打了幾批（測試用）
var _halves: Array = []
var _next := 0
var _wait := 0.0
var _side := 0.0
var _queue: Array[Array] = []    # [幾秒後, 第幾座砲塔, 第幾根, 是不是這座的第一根]
var _flak := {}                  # 哪一座 → [幾秒後打下一發, 這一串還剩幾發, 輪到哪個砲口]
var _swing := 0.0

func attach(u: Unit) -> void:
	unit = u
	ship = u as Warship
	reset()
	if ship:
		var name := str(u.data.ally)
		_halves = Warships.HALVES[PLAN[name]] if PLAN.has(name) else PAIRS

func reset() -> void:
	_next = 0
	_wait = 0.6
	_side = 1.5
	_swing = 0.0
	volleys = 0
	_queue.clear()
	_flak.clear()
	if unit == null or not is_instance_valid(unit):
		return
	if ship:
		ship.hurry = 0.0
		for g: String in ship.batteries:
			ship.rest(g)
	elif unit.data.has("ramp"):
		AllyRoster.set_ramp(unit, LandingCraft.RAMP_UP)

## 有主砲的打海上、岸上的目標；沒有的（運輸艦、登陸艦）只有防空砲
func _big() -> bool:
	return ship.batteries.has("main_f")

func actions() -> Array:
	if ship:
		var list := [["stop", "靜止"], ["aim", "瞄準"], ["fire", "開火"]]
		list.append(["door", "開艙門"] if ship.batteries.has("gate") else ["show", "展示"])
		return list
	if unit.data.has("ramp"):
		return [["stop", "靜止"], ["door", "放跳板"]]
	if unit.data.get("air", false):
		var list := [["stop", "靜止"], ["move", "飛行"]]
		if not guns.weapons.is_empty():
			list.append(["fire", {"bomb": "投彈", "crate": "空投"}.get(guns.weapons[0].kind, "開火")])
			list.append(["show", "展示"])
		return list
	return []

## 這個動作歸這裡管就做，回傳 true
func step(action: String, t: float, dt: float) -> bool:
	if ship == null and not unit.data.has("ramp"):
		return false
	if ship:
		ship.hurry = HURRY
		if action == "show":
			action = "aim" if fmod(t, 26.0) < 11.0 else "fire"
		if action == "door":
			_doors(t)
		else:
			_lay(t, action == "fire")
			if action == "fire":
				_fight(dt)
		_play_queue(dt)
	elif action == "door":
		_ramp(t, dt)
	return true

# ---- 軍艦 ----

## 目標在哪裡：瞄準時沿著左舷前後掃，開火時停在左舷；右舷的砲看右舷同樣的位置
func _lay(t: float, firing: bool) -> void:
	var course := BEAM if firing else BEAM + sin(t * 0.32) * 0.55
	for g: String in ship.batteries:
		var group: Array = ship.batteries[g]
		var kind: String = (group[0] as Warship.Mount).kind
		if not (group[0] as Warship.Mount).spec.has("muz") and not g.begins_with("eyes"):      # 吊車、小艇、艙蓋不跟著瞄
			continue
		var side := -1.0 if g.ends_with("R") else 1.0
		var at := ship.global_transform * (Vector3(sin(course) * side, 0, cos(course)) * FAR)
		if _big() and not LOFT.has(kind) and not g.begins_with("eyes"):
			ship.rest(g)                       # 打海上目標時，防空砲不動
			continue
		ship.aim(g, at, float(LOFT.get(kind, SKYWARD)))

func _fight(dt: float) -> void:
	if not _big():
		_shoot_up(dt)
		return
	_wait -= dt
	var batch: Array = _halves[_next % _halves.size()]
	if _wait <= 0.0 and batch.all(func(t: Array) -> bool: return ship.laid(ship.mount("main%d" % t[0]))):
		var late := 0.0
		for t: Array in batch:
			for j: int in t[1].size():
				_queue.append([late + j * Warships.STAGGER, t[0], t[1][j], j == 0, late == 0.0])
			late += Warships.RIPPLE
		_next += 1
		volleys += 1
		_wait = TURN_GAP if _next % _halves.size() else CYCLE - TURN_GAP * (_halves.size() - 1)
	_side -= dt
	if _side <= 0.0:                       # 左舷副砲：一座接一座
		_side = SIDE_GAP
		var late := 0.0
		for m: Warship.Mount in ship.batteries.get("sideL", []):
			if m.kind == "side" and ship.laid(m):
				_queue.append([late, m, 0, true, false])
				late += 0.35

func _play_queue(dt: float) -> void:
	for q in _queue.duplicate():
		q[0] -= dt
		if q[0] > 0.0:
			continue
		_queue.erase(q)
		if q[1] is Warship.Mount:
			for mouth in ship.muzzles(q[1]):
				guns.shoot(mouth.origin, mouth.basis.z.normalized(), Gunfire.HEAVY, mouth == ship.muzzles(q[1])[0])
		else:
			_salvo(ship.mount("main%d" % q[1]), q[2], q[3], q[4])

## 主砲一根砲管：火長什麼樣子和開場同一份，大小照這艘船的砲管
func _salvo(m: Warship.Mount, j: int, lead: bool, first: bool) -> void:
	var mouths := ship.muzzles(m)
	var p := mouths[j].origin
	var dir := mouths[j].basis.z.normalized()
	var k := float((m.spec.muz[0] as Vector3).z) / 3.0
	NavalBlast.muzzle(stage.fx, p, dir, k)
	var shell := stage.fx.dot(p, dir * SPEED, 0.5 * k, Color(1, 0.75, 0.4), 1.6, 2)
	shell.gravity = -22.0
	shell.stretch = 2.2
	shell.fade = false
	ship.kick(m, j)
	if lead:
		NavalBlast.gust(stage.fx, (p + mouths[-1].origin) * 0.5, dir, k)
		Sound.i.play("naval", (Warships.FIRST if first else Warships.REST) * 1.3)

## 防空砲朝天上打：五吋砲單發，機砲一串一串，每座各跑各的
func _shoot_up(dt: float) -> void:
	for m in ship.mounts:
		if not FLAK.has(m.kind) or not ship.laid(m) or m.battery.ends_with("R"):
			continue
		var how: Array = BOFORS if m.kind == "heavy" and ship.data.ally == "lst" else FLAK[m.kind]
		if not _flak.has(m):
			_flak[m] = [randf_range(0.0, 1.5), 0, 0]
		var s: Array = _flak[m]
		s[0] -= dt
		if s[0] > 0.0:
			continue
		var mouths := ship.muzzles(m)
		var mouth := mouths[int(s[2]) % mouths.size()]
		s[2] += 1
		s[1] = (s[1] if s[1] > 0 else how[2]) - 1
		s[0] = how[1] if s[1] > 0 or how[2] == 1 else how[3] * randf_range(0.8, 1.3)
		guns.shoot(mouth.origin, mouth.basis.z.normalized(), how[0], m.kind != "single" or s[1] % 3 == 0)
		volleys += 1

## 戰車登陸艦的艏門與跳板。門開著跳板才放得下去，跳板收好門才關得起來
func _doors(t: float) -> void:
	var at := fmod(t, DOOR[0] * 2.0 + DOOR[1] * 2.0 + DOOR[2] + 2.0)
	var down: bool = at > DOOR[0] * 0.8 and at < DOOR[0] + DOOR[1] + DOOR[2]
	var open: bool = at < DOOR[0] + DOOR[1] * 2.0 + DOOR[2]
	for m in ship.mounts:
		if m.kind == "gate" or m.kind == "gater":
			m.lift = float(m.spec.high if open else m.spec.low)
		elif m.kind == "ramp":
			m.lift = float(m.spec.low if down else m.spec.high)
	ship.wake()

# ---- 登陸艇 ----

## 鬆開絞盤，跳板靠自己的重量倒下去，停一下再用絞盤慢慢拉起來
func _ramp(t: float, dt: float) -> void:
	var node: Node3D = unit.get_node(unit.data.ramp)
	var a := node.rotation.x
	var at := fmod(t, 11.0)
	if at < 5.0:
		var flat := 0.24                    # 跳板前端碰到沙灘時的角度
		_swing = 0.0 if a >= flat else _swing + LandingCraft.FALL * sin(maxf(a + PI * 0.5, 0.05)) * dt
		if a < flat and a + _swing * dt >= flat:
			Sound.i.play("thud", 0.8)
		a = minf(flat, a + _swing * dt)
	else:
		_swing = 0.0
		a = maxf(LandingCraft.RAMP_UP, a - LandingCraft.WINCH * dt)
	AllyRoster.set_ramp(unit, a)
