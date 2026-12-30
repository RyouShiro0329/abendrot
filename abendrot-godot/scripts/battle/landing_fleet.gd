class_name LandingFleet
extends RefCounted
## 和座機一起衝灘的登陸艇，以及外海的戰艦（world/warships.gd）。
## 左右各兩艘，各差幾公尺，不會排成一直線；其中一艘在岸上那個鏡頭裡中彈，停在淺水裡變成殘骸。
## 其他的照常靠岸、推下補給、退灘離開（battle/craft_run.gd）。

const LANES := [[-27.0, 7.0], [26.0, 11.0], [-54.0, 16.0], [53.0, 4.0]]      # 離座機那艘多遠、落後多少

var battle: Node
var runs: Array[CraftRun] = []
var runs_x := 0.0                # 座機那艘的航道
var ships: Warships
var armada: LandingArmada
var _tracer := 0.0

## 這次搶灘會用到的航道（灘頭的殘骸要避開）
static func lanes(x: float) -> Array[float]:
	var out: Array[float] = [x]
	for l: Array in LANES:
		if x + l[0] > MapGeo.bay.x + 6.0 and x + l[0] < MapGeo.bay.y - 6.0:
			out.append(x + l[0])
	return out

func start(owner: Node, x: float, gap: float) -> void:
	battle = owner
	runs_x = x
	ships = Warships.new(battle.fx)
	ships.lane = x
	battle.view.world.add_child(ships)
	armada = LandingArmada.new()
	battle.view.world.add_child(armada)
	for l: Array in LANES:
		if not lanes(x).has(x + l[0]):
			continue
		var boat := LandingCraft.new()
		boat.stow()
		var r := CraftRun.new(battle, boat, x + l[0], gap + l[1])
		r.set_meta("lag", l[1])
		runs.append(r)

## 換鏡頭：全部移到新的距離
func jump(gap: float) -> void:
	for r in runs:
		r.jump(gap + float(r.get_meta("lag")))

func show_boats(on: bool) -> void:
	for r in runs:
		if not r.done:
			r.craft.visible = on

## 岸上那個鏡頭裡，離座機最近的兩艘有一艘會中彈。avoid＝被前景擋住的那一側（不要挑那邊）
func lose_one(avoid := 0.0) -> void:
	var near := runs.slice(0, 2)
	if near.is_empty() or near.any(func(r: CraftRun) -> bool: return r.burning):
		return
	var seen := near.filter(func(r: CraftRun) -> bool: return signf(r.x - runs_x) != avoid)
	(near if seen.is_empty() else seen).pick_random().strike()

func step(dt: float) -> void:
	for r in runs.duplicate():
		r.step(dt)
		if r.done:
			runs.erase(r)

## 船上的機槍朝灘頭壓制射擊（只有畫面）
func suppress(dt: float, own: LandingCraft) -> void:
	_tracer -= dt
	if _tracer > 0.0:
		return
	_tracer = 0.09
	var boats: Array[LandingCraft] = []
	if Sound.i.shelter >= 1.0:           # 鏡頭在自己船艙裡等放跳板：頭頂那兩挺先停火，留一段安靜
		boats.append(own)
	for r in runs:
		if not r.burning:
			boats.append(r.craft)
	if boats.is_empty():
		return
	var boat := boats[randi() % boats.size()]
	var p := boat.to_global(LandingCraft.GUNS[randi() % 2])
	var at := Vector3(boat.position.x + randf_range(-22, 22), randf_range(5, 13), MapGeo.beach_back)
	var dir := (at - p).normalized()
	var d: Particles.Dot = battle.fx.dot(p, dir * 260.0, 0.075, Color(1, 0.7, 0.3), 0.55, 2)
	d.stretch = 3.2
	d.fade = false
	battle.fx.dot(p, Vector3.ZERO, 0.45, Color(1, 0.7, 0.3), 0.05, 1).fade = false
	Sound.i.gatling(p, false)

## 鏡頭這一幀的位置定了：戰艦擺到這個鏡頭看得到的海面上
func sight(scene: String, cam: Camera3D) -> void:
	if ships:
		ships.sight(scene, cam)

## 戰艦剛開砲，鏡頭要震多大
func jolt() -> float:
	if ships == null:
		return 0.0
	var k := ships.jolt
	ships.jolt = 0.0
	return k

func dismiss_ships() -> void:
	if ships:
		ships.queue_free()
		ships = null
		armada.queue_free()
		armada = null
