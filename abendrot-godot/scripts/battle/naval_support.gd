class_name NavalSupport
extends Node
## 外海戰艦對登陸部隊的支援（主人 2026-12-29：「齊射第一輪先打掉登陸點的一邊砲墎　第二輪齊射是打掉另一個　幫忙掃除登陸障礙」、「然後背景還會再聽到艦炮的聲音」）。
## 三艘各打各的（主人 2026-12-31：「可以讓三艘戰艦攻擊不同的岸邊設施砲墎　例如俾斯麥就攻擊最右邊的但是第一次會打偏　中間的打中央的　左邊的打左邊　這樣玩家不管選哪一個登陸點登陸的時候面前兩個砲墎就被掃除了」）：
##   看著岸上，俾斯麥號在右邊打最右邊的、羅德尼號在中間打中間的、內華達號在左邊打最左邊的，彈道不會交叉。
## 第一輪：開進來的路上，照開火的順序一艘一艘落下（同一則：「炮彈飛到岸邊的時候一下左一下右　明明船開火的時機不同　但是炮彈落點順序有夠亂」）。俾斯麥號 8 發全部打遠一百公尺；
##   羅德尼號九發一次落下，前後夾住目標，其中一發正中；內華達號第一批就直接命中，第二批補在旁邊。
## 第二輪：跳板放下之後，另外兩艘還在裝填，只有俾斯麥號打：第一批跨射剛才打遠的那一座，第二批直接命中。
## 落點照觀測員報的樣子（主人 2026-12-30：「射過去的畫面效果也要符合台詞　例如說是跨射之類的」）：
##   遠彈＝一次齊射全部落在目標後面；跨射＝同一次齊射有的近、有的遠，目標夾在中間，表示距離對了；命中＝砸在目標上。
## 開幾門砲就飛過幾發，分幾批、隔多久也和砲口噴火一樣（主人 2026-12-30：「光俾斯麥就應該飛八發出去」、2026-12-31：「炮彈要對的上門數」）：都照 Warships.HALVES 與 CUES。
## 沒命中的砲彈落在空地上，不炸毀東西（主人 2026-12-30：「可以是打去其他地方但是不用炸毀東西　就當作打偏」）。
## 打掉的是真的打掉，作戰目標跟著少，但不算座機的戰果（沒有功勳、補給券，不列入擊毀數）。
## 之後整場在背景隔一陣子響一輪遠方的艦砲，離海越遠越小聲；三艘各照自己的裝填時間，不會打得比真的快。過場演到一半按跳過：還沒打的照樣來，在接手之後才落下。
## 只打灘頭砲廓（中間那座附近沒有砲廓的，改打那裡的戰車砲塔碉堡之類）；瓦勒岬的海岸砲台、內陸的東西都留給玩家。

const FORTS := ["c677", "h669", "r667"]      # 灘頭砲廓的三種（單位資料的 eid）
const REACH := 150.0             # 離航道兩側多遠以內
const THIRD := 90.0              # 第三座砲廓也在這麼近，就三座都是砲廓；沒有就挑左右兩座中間的別種工事
const APART := 20.0              # 三個目標左右至少隔多遠，才分得出誰打誰
const FIRST_ROUND := ["bismarck", "rodney", "nevada", "guns"]      # 第一輪是在哪幾個鏡頭裡打出去的（Warships.CUES）
const SECOND := ["again"]                # 第二輪
const PAUSE := 1.7               # 第一輪：上一艘的最後一批落下之後幾秒，換下一艘的第一批。三艘開火前後差十秒，演的時候集中到看灘頭的鏡頭裡；同一艘的兩批隔多久照開火的樣子，不縮
const PLAN := [["long", "long"], ["caught"], ["hit", "more"]]      # 第一輪每艘船的每一批打成什麼樣
## 落點（離目標左右、前後幾公尺）。遠彈：全部落在目標後面約一百公尺（德國海軍的修正以一百公尺為單位）；跨射：有近有遠，左右都有；命中（bang、hit）：一發砸在目標上，其餘落在旁邊；caught：一次齊射就夾住，有近有遠、中間一發正中（羅德尼號九門一起打）；more：再補一批在旁邊。
## 近的那幾發不落在目標正前方：土柱會把垮下來的工事整個擋住（主人 2027-01-01：「要以遊戲真正的情況下去演繹」）。
## 一次齊射的彈著，前後散得比左右開。頭幾個數字是第一批用的，接著是第二批用的
const SPREAD := {
	"long": [Vector2(-11, 98), Vector2(-3, 103), Vector2(4, 96), Vector2(12, 101), Vector2(-14, 104), Vector2(-5, 97), Vector2(5, 105), Vector2(13, 99)],
	"straddle": [Vector2(-18, -21), Vector2(-9, 24), Vector2(11, 21), Vector2(20, -20), Vector2(-30, -25), Vector2(2, 27)],
	"caught": [Vector2(-18, -21), Vector2(-9, 24), Vector2(11, 21), Vector2(20, -20), Vector2(31, -25), Vector2(2, 27), Vector2(-21, 9), Vector2.ZERO, Vector2(22, 7)],
	"bang": [Vector2(-13, 19), Vector2.ZERO, Vector2(19, -18), Vector2(21, 20)],
	"hit": [Vector2(-17, 12), Vector2(-20, -16), Vector2.ZERO, Vector2(10, 17), Vector2(20, -13), Vector2(-3, 25)],
	"more": [Vector2(-22, -6), Vector2(-7, 19), Vector2(27, -19), Vector2(13, 16), Vector2(24, 14)],
}
const LOUD := {"hit": [1.5, 0.75], "bang": [1.4, 0.7], "long": [1.0, 0.55], "straddle": [1.1, 0.7], "caught": [1.4, 0.7], "more": [0.95, 0.5]}      # 落地多大聲：第一發、其他幾發
const SPARE := ["tbr35", "tbmo", "gw34", "tbmg"]      # 附近沒有第三座砲廓的時候可以打的，照這裡的種類找最近的一座
const INMOST_FORT := 230.0       # 離水邊多遠以內算灘頭的工事
const CLEAR := 16.0              # 沒命中的離別的工事至少多遠
const OPEN := 3.0                # 離樹、障礙物、房子的邊緣至少多遠
const WAIT := 0.25               # 第一輪：換到看灘頭的鏡頭後幾秒，第一發飛進來
const WATCH := 1.2               # 被打中之後，鏡頭再停幾秒看它垮
const LATE := 2.0                # 過場被跳過：先聽到砲聲，隔幾秒砲彈才到
const FIRST := [Vector2(28.0, 40.0), Vector2(10.0, 16.0), Vector2(19.0, 25.0)]      # 接手之後幾秒，背景第一次聽到這艘的艦砲：俾斯麥號剛打完，要先裝填
const EVERY := [Vector2(40.0, 60.0), Vector2(55.0, 80.0), Vector2(50.0, 70.0)]      # 之後隔幾秒一輪：比裝填慢，打完要等觀測回報再修正
const PITCH := [1.0, 0.9, 0.96]        # 三艘的砲聲高低：聽得出是不同的船
const NEAR_SEA := 0.6            # 在水邊聽多大聲
const INMOST := 0.22             # 在最內陸聽多大聲
const DEPTH := 1300.0            # 離海多遠算最內陸

var battle: Node
var targets: Array[Unit] = []    # 每艘船打哪一座（照 Warships.LINE 的順序；找不到的是 null）
var opened := false              # 第一輪飛進來了
var fired := false               # 第二輪飛進來了
var rounds := [0, 0, 0]             # 背景響過幾輪，每艘船各算各的
var shells: LandingShells        # 正在飛的那一輪
var _x := 0.0
var _hits := {}                  # 這一輪：第幾發 → 直接命中哪一座
var _since := 0.0                # 最後一次直接命中後幾秒
var _due: Array[float] = []      # 這一輪每一批的第一發，還有幾秒落地
var _rumble := [INF, INF, INF]        # 幾秒後背景再響一輪，每艘船各算各的

func setup(owner: Node, x: float) -> void:
	battle = owner
	_x = x
	targets = NavalSupport.choose(battle.combat.units, x)

## 每艘船打哪一座，由右到左（−x 到 +x）：登陸點左右最近的砲廓各一座，加上附近的第三座
static func choose(units: Array[Unit], x: float) -> Array[Unit]:
	var near: Array[Unit] = []       # 灘頭的工事，由近到遠
	for u in units:
		if u.alive and u.is_static and absf(u.pos.x - x) < REACH and u.pos.z < MapGeo.shore(u.pos.x) + INMOST_FORT:
			near.append(u)
	near.sort_custom(func(a: Unit, b: Unit) -> bool: return absf(a.pos.x - x) < absf(b.pos.x - x))
	var forts := near.filter(func(u: Unit) -> bool: return str(u.data.get("eid", "")) in FORTS)
	var out: Array[Unit] = []
	for side: float in [-1.0, 1.0]:
		for u: Unit in forts:
			if signf(u.pos.x - x) == side:
				out.append(u)
				break
	var clear := func(u: Unit) -> bool: return out.all(func(o: Unit) -> bool: return absf(o.pos.x - u.pos.x) > APART)
	var third: Array = forts.filter(func(u: Unit) -> bool: return absf(u.pos.x - x) < THIRD and clear.call(u))
	if third.is_empty():
		third = near.filter(func(u: Unit) -> bool: return str(u.data.get("eid", "")) in SPARE and out.size() == 2 and u.pos.x > out[0].pos.x and u.pos.x < out[1].pos.x and clear.call(u))
	if not third.is_empty():
		out.append(third[0])
	out.sort_custom(func(a: Unit, b: Unit) -> bool: return a.pos.x < b.pos.x)
	if out.size() == 2:                  # 只有兩座：中間那艘打空地
		out.insert(1, null)
	while out.size() < 3:
		out.append(null)
	return out

## 俾斯麥號那一座：第一輪打遠，第二輪才打掉
func last() -> Unit:
	return targets[0] if not targets.is_empty() and is_instance_valid(targets[0]) else null

## 直接命中：整座炸垮
func strike(u: Unit) -> void:
	if not is_instance_valid(u) or not u.alive:
		return
	_since = 0.0
	u.by_ally = true
	u.struck = Vector3(0, 0, 1)            # 從海上打過來的
	battle.combat.kill(u, true)
	battle.combat.announced.emit("艦砲命中　灘頭%s摧毀" % ("砲廓" if str(u.data.get("eid", "")) in FORTS else "碉堡"))

## 一輪齊射分幾批：[[哪艘船, 第幾批, 比第一批晚幾秒]…]。照砲口噴火的劇本算，所以噴幾次火就飛過幾批；同一艘的兩批隔多久和開火一樣，不同的船之間縮成 PAUSE
static func groups(scenes: Array) -> Array[Array]:
	var out: Array[Array] = []
	var start := 0.0                   # 這個鏡頭從第幾秒開始
	var was := 0.0                     # 上一批第幾秒開火
	var at := 0.0
	for name: String in scenes:
		for cue: Array in Warships.CUES[name]:
			var now: float = start + cue[0]
			if not out.is_empty():
				at += now - was if out[-1][0] == cue[1] else PAUSE
			was = now
			out.append([cue[1], cue[2], at])
		for s: Array in Landing.SCENES:
			start += s[1] if s[0] == name else 0.0
	return out

## 第一輪飛進來。boat＝從哪艘登陸艇的頭上過去
func open_fire(boat: Vector3) -> void:
	opened = true
	var parts := groups(FIRST_ROUND)
	_volley(boat, WAIT, parts, parts.map(func(g: Array) -> Array: return [PLAN[g[0]][g[1]], targets[g[0]]]))

## 第二輪飛進來，打還站著的那幾座。wait＝幾秒後第一發出現。
## 平常只剩俾斯麥號那一座：第一批跨射，第二批直接命中。過場一開始就跳過，三座都還在：三艘各打一批，各自命中
func salvo(boat: Vector3, wait: float) -> void:
	if fired:
		return
	fired = true
	var left: Array = range(targets.size()).filter(func(i: int) -> bool: return is_instance_valid(targets[i]) and targets[i].alive)
	if left == [0]:
		_volley(boat, wait, groups(SECOND), [["straddle", targets[0]], ["bang", targets[0]]])
	elif not left.is_empty():
		_volley(boat, wait, left.map(func(i: int) -> Array: return [i, 0, left.find(i) * PAUSE]), left.map(func(i: int) -> Array: return ["caught" if PLAN[i].size() == 1 else "hit", targets[i]]))

## 一輪齊射：parts＝每一批是哪艘船的第幾批、晚幾秒；plan＝每一批打成什麼樣、打哪一座（SPREAD）。沒有目標的打在那一側的空地上
func _volley(boat: Vector3, wait: float, parts: Array, plan: Array) -> void:
	if shells:
		shells.clear()
	shells = LandingShells.new()
	_hits = {}
	_due.clear()
	for g in parts.size():
		var how: String = plan[g][0]
		var u: Unit = plan[g][1]
		var ship: int = parts[g][0]
		var from := u.pos if u else Vector3(_x + 45.0 * (ship - 1), 0, MapGeo.shore(_x) + 125.0)
		var barrels := Warships.barrels(ship, parts[g][1])
		var count: int = barrels.reduce(func(sum: int, n: int) -> int: return sum + n)
		var spread: Array = SPREAD[how]
		var skip: int = count if how == "long" and parts[g][1] == 1 else 0      # 遠彈分兩批落下，落點不要重複
		var at: Array[Vector3] = []
		for i in count:
			var o: Vector2 = spread[skip + i]
			var p := from + Vector3(o.x, 0, o.y)
			if u == null or o != Vector2.ZERO:
				p = _open(p, u if how in ["hit", "bang", "caught", "more"] else null, from.z)
			p.y = Gfx.height(p.x, p.z)
			at.append(p)
		_due.append(wait + parts[g][2] + LandingShells.FLIGHT)
		var first := shells.shells.size()
		shells.add(barrels, at, parts[g][2], ship, LOUD[how][0], LOUD[how][1])
		if u and how in ["hit", "bang", "caught"]:
			for i in range(first, shells.shells.size()):
				if Vector2(shells.shells[i].at.x - u.pos.x, shells.shells[i].at.z - u.pos.z).length() < 0.1:
					_hits[i] = u
	shells.direct = _hits
	shells.landed = func(i: int) -> void:
		if _hits.has(i):
			strike(_hits[i])
	shells.launch(battle, boat, wait)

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
	return last() == null or done() and _since > WATCH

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
