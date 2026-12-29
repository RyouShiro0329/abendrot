class_name NavalSupport
extends Node
## 外海戰艦對登陸部隊的支援（主人 2026-12-29：「齊射第一輪先打掉登陸點的一邊砲墎　第二輪齊射是打掉另一個　幫忙掃除登陸障礙」、「然後背景還會再聽到艦炮的聲音」）。
## 第一輪：開進來的路上，炸垮登陸點一側的灘頭砲廓。第二輪：座機走下跳板時，炸垮另一側的一座。先打哪一側、每一側打哪一座都是隨機的。
## 這是真的打掉，作戰目標跟著少，但不算座機的戰果（沒有功勳、補給券，不列入擊毀數）。
## 之後整場在背景隔一陣子響一輪遠方的艦砲，離海越遠越小聲。過場演到一半按跳過：還沒打的照樣來，在接手之後才落下。
## 只打灘頭砲廓；瓦勒岬的海岸砲台、內陸的東西都留給玩家。

const FORTS := ["c677", "h669", "r667"]      # 灘頭砲廓的三種（單位資料的 eid）
const REACH := 150.0             # 離航道兩側多遠以內
const NEAR := [Vector2(-13, -15), Vector2(12, 11), Vector2(-6, -9)]      # 試射：落在目標前後，把它夾住
const HIT := [Vector2.ZERO, Vector2(11, -7), Vector2(-9, 6)]             # 修正之後：第一發直接命中，其餘落在旁邊
const RIPPLE := [0.0, 0.16, 0.34]        # 同一艘的三發，每一發晚幾秒
const GAP := 0.95                # 第二艘比第一艘晚幾秒
const LOUD := [1.0, 0.8, 0.7]
const LOUDEST := 1.5             # 直接命中那一發
const WATCH := 1.2               # 被打中之後，鏡頭再停幾秒看它垮
const LATE := 2.0                # 過場被跳過：先聽到砲聲，隔幾秒砲彈才到
const FIRST := Vector2(7.0, 12.0)       # 接手之後幾秒，背景第一次聽到艦砲
const EVERY := Vector2(14.0, 30.0)      # 之後隔幾秒一輪
const GUNS := Vector2i(2, 4)     # 一輪響幾聲：各砲塔依序打
const NEAR_SEA := 0.6            # 在水邊聽多大聲
const INLAND := 0.22             # 在最內陸聽多大聲
const DEPTH := 1300.0            # 離海多遠算最內陸

var battle: Node
var targets: Array[Unit] = []    # 第一輪、第二輪各要打的砲廓
var fired := false               # 第二輪打出去了
var rounds := 0                  # 背景響過幾輪
var _shells: LandingShells
var _hits := {}                  # 第二輪：第幾發 → 直接命中哪一座
var _since := 0.0                # 最後一次直接命中後幾秒
var _rumble := INF               # 幾秒後背景再響一輪

## gun＝過場裡要拍它還擊的那門岸砲：第一輪不能先把它打掉
func setup(owner: Node, x: float, gun: Unit) -> void:
	battle = owner
	targets = NavalSupport.choose(battle.combat.units, x, gun)

## 隨機挑兩座：登陸點左右各一座，先打哪一側也是隨機的
static func choose(units: Array[Unit], x: float, gun: Unit = null) -> Array[Unit]:
	var all: Array[Unit] = []
	for u in units:
		if u.alive and str(u.data.get("eid", "")) in FORTS and absf(u.pos.x - x) < REACH:
			all.append(u)
	var side := 1.0 if randi() % 2 else -1.0
	var out: Array[Unit] = []
	for s: float in [side, -side]:
		var some := all.filter(func(u: Unit) -> bool: return signf(u.pos.x - x) == s and (u != gun or not out.is_empty()))
		if not some.is_empty():
			out.append(some.pick_random())
	return out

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

## 第二輪的砲彈飛進來，打還站著的那幾座。boat＝從哪艘登陸艇的頭上過去、wait＝幾秒後第一發出現。
## 只剩一座（平常）：一艘先試射夾住它，另一艘直接命中。兩座都還在（過場一開始就跳過）：兩艘各打一座
func salvo(boat: Vector3, wait: float) -> void:
	if fired:
		return
	fired = true
	var left := targets.filter(func(u: Unit) -> bool: return is_instance_valid(u) and u.alive)
	if left.is_empty():
		return
	var at: Array[Vector3] = []
	var after: Array[float] = []
	var loud: Array[float] = []
	for ship in 2:
		var u: Unit = left[mini(ship, left.size() - 1)]
		var hit: bool = ship == 1 or left.size() > 1
		if hit:
			_hits[at.size()] = u
		for i in RIPPLE.size():
			var off: Vector2 = HIT[i] if hit else NEAR[i]
			var p := u.pos + Vector3(off.x, 0, off.y)
			p.y = Gfx.height(p.x, p.z)
			at.append(p)
			after.append(ship * GAP + RIPPLE[i])
			loud.append(LOUDEST if hit and i == 0 else LOUD[i])
	_shells = LandingShells.new()
	_shells.landed = func(i: int) -> void:
		if _hits.has(i):
			strike(_hits[i])
	_shells.launch(battle, boat + LandingShells.FROM, at, after, loud, wait)

## 第二輪打到了沒有
func done() -> bool:
	return fired and (_shells == null or _hits.keys().all(func(i: int) -> bool: return _shells.progress(i) >= 1.0))

## 打完，也看夠了：可以交還鏡頭
func watched() -> bool:
	return second() == null or done() and _since > WATCH

## 過場結束（boat＝座機那艘登陸艇）：還沒打的這時候打，背景的艦砲從這裡開始
func stay(boat: Vector3) -> void:
	_rumble = randf_range(FIRST.x, FIRST.y)
	if not fired:
		_thunder()
		salvo(boat, LATE)

func _process(dt: float) -> void:
	_since += dt
	if _shells:
		_shells.step(dt)
		if _shells.over():
			_shells = null
	_rumble -= dt
	if _rumble <= 0.0:
		_rumble = randf_range(EVERY.x, EVERY.y)
		_thunder()

## 站在 p 聽，外海的艦砲多大聲
static func loudness(p: Vector3) -> float:
	return lerpf(NEAR_SEA, INLAND, clampf((p.z - MapGeo.shore(p.x)) / DEPTH, 0.0, 1.0))

## 背景的一輪齊射：看不到火光，只有海面上滾過來的悶響
func _thunder() -> void:
	rounds += 1
	var loud := NavalSupport.loudness(battle.player.pos)
	var wait := 0.0
	for i in randi_range(GUNS.x, GUNS.y):
		Sound.i.play("naval_far", loud * (1.0 if i == 0 else 0.6), randf_range(0.86, 1.0), Vector3.INF, wait)
		wait += randf_range(Warships.RIPPLE.x, Warships.RIPPLE.y)
