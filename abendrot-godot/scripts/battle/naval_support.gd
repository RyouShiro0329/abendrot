class_name NavalSupport
extends Node
## 外海戰艦對登陸部隊的支援（主人 2026-12-29：「齊射第一輪先打掉登陸點的一邊砲墎　第二輪齊射是打掉另一個　幫忙掃除登陸障礙」、「然後背景還會再聽到艦炮的聲音」）。
## 第一輪：開進來的路上，三艘的主砲全打（8 門＋9 門＋10 門）。內華達號前面兩座砲塔直接命中登陸點一側的灘頭砲廓，後面兩座打內陸；羅德尼號 9 發跨射另一座；俾斯麥號 8 發全部打遠一百公尺。
## 第二輪：座機走下跳板時，另外兩艘還在裝填，只有俾斯麥號打：前面兩座跨射剛才打遠的那一座，後面兩座直接命中。先打哪一側、每一側打哪一座都是隨機的。
## 落點照觀測員報的樣子（主人 2026-12-30：「射過去的畫面效果也要符合台詞　例如說是跨射之類的」）：
##   遠彈＝一次齊射全部落在目標後面；跨射＝同一次齊射有的近、有的遠，目標夾在中間，表示距離對了；命中＝砸在目標上。
## 開幾門砲就飛過幾發，間隔也和砲口噴火一樣（主人 2026-12-30：「光俾斯麥就應該飛八發出去」）：都照 Warships.CUES。
## 沒命中的砲彈落在空地上，不炸毀東西（同一則：「可以是打去其他地方但是不用炸毀東西　就當作打偏」）。
## 打掉的那兩座是真的打掉，作戰目標跟著少，但不算座機的戰果（沒有功勳、補給券，不列入擊毀數）。
## 之後整場在背景隔一陣子響一輪遠方的艦砲，離海越遠越小聲；三艘各照自己的裝填時間，不會打得比真的快。過場演到一半按跳過：還沒打的照樣來，在接手之後才落下。
## 只打灘頭砲廓；瓦勒岬的海岸砲台、內陸的東西都留給玩家。

const FORTS := ["c677", "h669", "r667"]      # 灘頭砲廓的三種（單位資料的 eid）
const REACH := 150.0             # 離航道兩側多遠以內
const IN_SIGHT := 0.24           # 和第一輪命中的那座差幾弧度以內，才在同一個畫面裡
const OPENING := ["bismarck", "rodney", "nevada", "guns"]      # 第一輪是在哪幾個鏡頭裡打出去的（Warships.CUES）
## 第一輪落在岸上的先後：[哪艘船, 哪幾座砲塔, 比第一發晚幾秒, 打成什麼樣]。三艘開火前後差十幾秒，離岸遠近不同，演的時候集中到看灘頭的鏡頭裡，一艘落完、觀測員報完，下一艘才落
const FIRST_ROUND := [[2, [0, 1], 0.0, "hit"], [2, [2, 3], 0.55, "inland"], [1, [0, 1, 2], 2.4, "straddle"], [0, [0, 1], 4.2, "long"], [0, [2, 3], 4.7, "long"]]
const SECOND := ["walk"]                 # 第二輪
const HIT := [Vector2.ZERO, Vector2(11, -7), Vector2(-9, 6), Vector2(4, -17), Vector2(-13, -12)]              # 打中：第一發直接命中，其餘落在旁邊
const LONG := [Vector2(-8, 97), Vector2(5, 103), Vector2(-3, 100), Vector2(11, 105), Vector2(-17, 101), Vector2(19, 97), Vector2(-24, 105), Vector2(27, 102)]           # 遠彈：全部落在目標後面約一百公尺（德國海軍的修正以一百公尺為單位）
const STRADDLE := [Vector2(-15, -20), Vector2(13, -22), Vector2(-12, 21), Vector2(17, 20), Vector2(-24, -24), Vector2(25, -20), Vector2(4, 26), Vector2(-24, 21), Vector2(24, 20)] # 跨射：四發的時候前一座砲塔兩發近、後一座兩發遠；九發的時候四近五遠。左右讓開，才看得到目標夾在中間還站著
const INLAND := [Vector2(-10, 238), Vector2(18, 246), Vector2(42, 234), Vector2(-46, 252), Vector2(-28, 230)]      # 打內陸：離航道偏左右、離水邊多遠
const SIDES := [0.0, -8.0, 5.0, -3.0, 8.0]          # 每一組砲彈在空中往旁邊錯開多遠
const LOUD := {"hit": [1.5, 0.75], "long": [1.0, 0.55], "straddle": [1.1, 0.7], "inland": [0.95, 0.4]}      # 落地多大聲：第一發、其他幾發
const CLEAR := 16.0              # 沒命中的離別的工事至少多遠
const OPEN := 3.0                # 離樹、障礙物、房子的邊緣至少多遠
const WAIT := 0.55               # 第一輪：換到看灘頭的鏡頭後幾秒，第一發飛進來
const WATCH := 1.2               # 被打中之後，鏡頭再停幾秒看它垮
const LATE := 2.0                # 過場被跳過：先聽到砲聲，隔幾秒砲彈才到
const FIRST := [Vector2(28.0, 40.0), Vector2(10.0, 16.0), Vector2(19.0, 25.0)]      # 接手之後幾秒，背景第一次聽到這艘的艦砲：俾斯麥號剛打完，要先裝填
const EVERY := [Vector2(40.0, 60.0), Vector2(55.0, 80.0), Vector2(50.0, 70.0)]      # 之後隔幾秒一輪：比裝填慢，打完要等觀測回報再修正
const PITCH := [1.0, 0.9, 0.96]        # 三艘的砲聲高低：聽得出是不同的船
const NEAR_SEA := 0.6            # 在水邊聽多大聲
const INMOST := 0.22             # 在最內陸聽多大聲
const DEPTH := 1300.0            # 離海多遠算最內陸

var battle: Node
var targets: Array[Unit] = []    # 第一輪、第二輪各要打的砲廓
var bracket := Vector3.INF       # 第一輪羅德尼號跨射哪裡：看得到的另一座工事，沒有就是空地
var opened := false              # 第一輪飛進來了
var fired := false               # 第二輪飛進來了
var rounds := [0, 0, 0]             # 背景響過幾輪，每艘船各算各的
var shells: LandingShells        # 正在飛的那一輪
var _hits := {}                  # 這一輪：第幾發 → 直接命中哪一座
var _since := 0.0                # 最後一次直接命中後幾秒
var _due: Array[float] = []      # 這一輪每一組的第一發，還有幾秒落地
var _rumble := [INF, INF, INF]        # 幾秒後背景再響一輪，每艘船各算各的

func setup(owner: Node, x: float) -> void:
	battle = owner
	targets = NavalSupport.choose(battle.combat.units, x)
	bracket = _beside(x)

## 隨機挑兩座：登陸點左右各一座，先打哪一側也是隨機的
static func choose(units: Array[Unit], x: float) -> Array[Unit]:
	var all: Array[Unit] = []
	for u in units:
		if u.alive and str(u.data.get("eid", "")) in FORTS and absf(u.pos.x - x) < REACH:
			all.append(u)
	var side := 1.0 if randi() % 2 else -1.0
	var out: Array[Unit] = []
	for s: float in [side, -side]:
		var some := all.filter(func(u: Unit) -> bool: return signf(u.pos.x - x) == s)
		if not some.is_empty():
			out.append(some.pick_random())
	return out

## 羅德尼號跨射的那一座：和第一輪命中的那座在同一個畫面裡、離它 25 公尺以上、離水邊差不多遠。沒有合適的就挑它旁邊的空地
func _beside(x: float) -> Vector3:
	var to := first()
	if to == null:
		return Vector3(x + 20.0, 0, MapGeo.shore(x) + 125.0)
	var eye := Vector2(x, CraftRun.berth(x) - CraftRun.CRUISE * 20.0)      # 看灘頭那個鏡頭大約站在哪裡
	var way := (Vector2(to.pos.x, to.pos.z) - eye).normalized()
	var best := Vector3.INF
	for u: Unit in battle.combat.units:
		var off := Vector2(u.pos.x, u.pos.z) - eye
		if u in targets or not u.alive or not u.is_static or u.pos.z > MapGeo.shore(u.pos.x) + 200.0 or absf(way.angle_to(off)) > IN_SIGHT or Vector2(u.pos.x - to.pos.x, u.pos.z - to.pos.z).length() < 25.0:
			continue
		if best == Vector3.INF or absf(u.pos.x - to.pos.x) < absf(best.x - to.pos.x):
			best = u.pos
	return best if best != Vector3.INF else to.pos + Vector3(-38.0 * signf(to.pos.x - x), 0, 4.0)

## 第一輪要打的砲廓（沒有就是 null）
func first() -> Unit:
	return targets[0] if not targets.is_empty() else null

## 第二輪要打的砲廓
func second() -> Unit:
	return targets[1] if targets.size() > 1 else null

## 直接命中：整座炸垮
func strike(u: Unit) -> void:
	if not is_instance_valid(u) or not u.alive:
		return
	_since = 0.0
	u.by_navy = true
	u.struck = Vector3(0, 0, 1)            # 從海上打過來的
	battle.combat.kill(u, true)
	battle.combat.announced.emit("艦砲命中　灘頭砲廓摧毀")

## 一輪齊射分幾組：[[哪艘船, 哪幾座砲塔, 比第一組晚幾秒]…]。照砲口噴火的劇本算，所以噴幾次火就有幾發
static func groups(scenes: Array) -> Array[Array]:
	var out: Array[Array] = []
	var start := 0.0
	var zero := INF
	for name: String in scenes:
		for cue: Array in Warships.CUES[name]:
			zero = minf(zero, start + cue[0])
			out.append([cue[1], cue[2], start + cue[0] - zero])
		for s: Array in Landing.SCENES:
			start += s[1] if s[0] == name else 0.0
	return out

## 第一輪飛進來。boat＝從哪艘登陸艇的頭上過去
func open_fire(boat: Vector3) -> void:
	opened = true
	var to := {"hit": first(), "inland": null, "straddle": null, "long": second()}
	_volley(boat, WAIT, FIRST_ROUND, FIRST_ROUND.map(func(g: Array) -> Array: return [g[3], to[g[3]]]))

## 第二輪飛進來，打還站著的那幾座。wait＝幾秒後第一發出現。
## 只剩一座（平常）：前兩座砲塔跨射，後兩座直接命中。兩座都還在（過場一開始就跳過）：各打一座
func salvo(boat: Vector3, wait: float) -> void:
	if fired:
		return
	fired = true
	var left := targets.filter(func(u: Unit) -> bool: return is_instance_valid(u) and u.alive)
	if left.is_empty():
		return
	_volley(boat, wait, groups(SECOND), [["hit" if left.size() > 1 else "straddle", left[0]], ["hit", left[-1]]])

## 一輪齊射：parts＝每一組是誰打的、幾座砲塔、晚幾秒；plan＝每一組打哪裡 [[hit 命中｜long 遠彈｜straddle 跨射｜inland 打內陸, 目標]…]。
## 跨射沒給目標的，就夾住 bracket 那一點
func _volley(boat: Vector3, wait: float, parts: Array, plan: Array) -> void:
	if shells:
		shells.clear()
	shells = LandingShells.new()
	_hits = {}
	_due.clear()
	var used := {}                     # 同一種打法分兩組落下的，落點接著排，不要重複
	for g in parts.size():
		var how: String = plan[g][0]
		var u: Unit = plan[g][1]
		var spread: Array = {"hit": HIT, "long": LONG, "straddle": STRADDLE, "inland": INLAND}[how]
		var from := Vector3(boat.x, 0, MapGeo.shore(boat.x) + (0.0 if how == "inland" else 125.0))
		if u:
			from = u.pos
		elif how == "straddle":
			from = bracket
		var barrels := Warships.barrels(parts[g][0], parts[g][1])
		var at: Array[Vector3] = []
		var skip: int = used.get(how, 0) if how == "long" else 0
		_due.append(wait + parts[g][2] + LandingShells.FLIGHT)
		for i: int in barrels.reduce(func(sum: int, n: int) -> int: return sum + n):
			var p := from + Vector3(spread[skip + i].x, 0, spread[skip + i].y)
			if how == "hit" and i == 0 and u:
				_hits[shells.shells.size()] = u
			else:
				p = _open(p, u if how == "hit" else null, 0.0 if how in ["hit", "inland"] else from.z)
			p.y = Gfx.height(p.x, p.z)
			at.append(p)
		used[how] = skip + at.size()
		shells.add(barrels, at, parts[g][2], SIDES[g], LOUD[how][0], LOUD[how][1], how == "inland")
	shells.landed = func(i: int) -> void:
		if _hits.has(i):
			strike(_hits[i])
	shells.launch(battle, boat + LandingShells.FROM, wait)

## 沒命中的要落在空地上：砸在別的工事、障礙物、樹上卻什麼都沒壞，就不合理了。從原本那一點往外繞著找，skip＝正要被炸垮的那一座，不用避開。
## target＝目標的 z：近的那一發不能繞到目標後面去，遠近也不能差太多，不然和觀測員報的對不上（0＝不管）
func _open(p: Vector3, skip: Unit, target := 0.0) -> Vector3:
	for i in 60:
		var q := p + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.75 * i
		if target != 0.0:                # 往離開目標的方向可以多挪一點，往目標靠近只能挪一點點
			var off := (q.z - p.z) * signf(p.z - target)
			q.z = p.z + clampf(off if off > 0.0 else off * 0.27, -9.0, 10.0) * signf(p.z - target)
		if room(q, skip):
			return q
	return p

## 第 g 組的第一發還有幾秒落地（負的＝已經落下幾秒）
func eta(g: int) -> float:
	return _due[g] if g < _due.size() else INF

## 這一點四周有沒有東西會被波及
func room(p: Vector3, skip: Unit = null) -> bool:
	for u: Unit in battle.combat.units:
		if u != skip and u.alive and Vector2(u.pos.x - p.x, u.pos.z - p.z).length() < CLEAR:
			return false
	var map: GameMap = battle.map
	for i in map.props_near(p.x, p.z, 2):
		if map.props[i] == null:
			continue
		var info: Dictionary = map.prop_info[i]
		var at := Vector2(info.x, info.z)
		if info.has("seg"):                # 線狀的：樹籬、鐵絲網、沙包牆
			at = Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(info.seg[0], info.seg[1]), Vector2(info.seg[2], info.seg[3]))
		if at.distance_to(Vector2(p.x, p.z)) - float(info.get("reach", info.r)) < OPEN:
			return false
	return true

## 第二輪打到了沒有
func done() -> bool:
	return fired and (shells == null or _hits.keys().all(func(i: int) -> bool: return shells.progress(i) >= 1.0))

## 打完，也看夠了：可以交還鏡頭
func watched() -> bool:
	return second() == null or done() and _since > WATCH

## 過場結束（boat＝座機那艘登陸艇）：還沒打的這時候打，背景的艦砲從這裡開始
func stay(boat: Vector3) -> void:
	for i in _rumble.size():
		_rumble[i] = randf_range(FIRST[i].x, FIRST[i].y)
	if not fired:
		_thunder(0)
		salvo(boat, LATE)

func _process(dt: float) -> void:
	_since += dt
	for g in _due.size():
		_due[g] -= dt
	if shells:
		shells.step(dt)
		if shells.over():
			shells = null
	for i in _rumble.size():
		_rumble[i] -= dt
		if _rumble[i] <= 0.0:
			_rumble[i] = randf_range(EVERY[i].x, EVERY[i].y)
			rounds[i] += 1
			_thunder(i)

## 站在 p 聽，外海的艦砲多大聲
static func loudness(p: Vector3) -> float:
	return lerpf(NEAR_SEA, INMOST, clampf((p.z - MapGeo.shore(p.x)) / DEPTH, 0.0, 1.0))

## 背景的一輪齊射：看不到火光，只有海面上滾過來的悶響。幾座砲塔就響幾聲
func _thunder(ship: int) -> void:
	var loud := NavalSupport.loudness(battle.player.pos)
	for i in Battleship.CLASSES[Warships.LINE[ship][0]].seats.size():
		Sound.i.play("naval_far", loud * (1.0 if i == 0 else 0.6), PITCH[ship] * randf_range(0.95, 1.0), Vector3.INF, i * Warships.RIPPLE)
