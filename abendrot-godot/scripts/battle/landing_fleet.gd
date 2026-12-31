class_name LandingFleet
extends RefCounted
## 和座機一起衝灘的登陸艇、外海的戰艦（world/warships.gd）、更遠的船團與飛機（battle/landing_armada.gd）。
## 正中間 PLAYERS 條航道留給玩家，一人一艘（主人 2026-12-30：「要記得預留玩家的船 玩家最多四人」）；沒有人坐的由友軍的船補上，才不會缺一塊。
## 友軍的船一艘載一輛戰車（這艘船載重約 46 噸，見 tools/blender/boats.py；雪曼約 30 噸、邱吉爾約 40 噸），靠岸後戰車開到堤腳支援（battle/allied_armour.gd），船退灘離開（battle/craft_run.gd）。
## 其中一艘被岸砲打中（battle/landing_fire.gd）、起火沉掉，只會是友軍的，不會是玩家的。

const ROCK := 1.8                # 水邊的地面比海平面高這麼多，船就靠不上去
const PLAYERS := 4               # 最多幾位玩家
## 每條航道：離座機那艘多遠、落後多少、友軍的船載哪一種戰車（空的＝補給雪橇）。前 PLAYERS 條是玩家的，第一條是座機自己；左右各差幾公尺，不會排成一直線
const LANES := [[0.0, 0.0, ""], [-27.0, 7.0, "sherman"], [26.0, 11.0, "churchill"], [53.0, 4.0, "sherman"], [-54.0, 16.0, "churchill"], [79.0, 14.0, "sherman"], [-81.0, 8.0, "sherman"]]

var battle: Node
var runs: Array[CraftRun] = []
var runs_x := 0.0                # 座機那艘的航道
var ships: Warships
var armada: LandingArmada
var _tracer := 0.0

## 這條航道能不能靠岸：在有沙灘的海灣裡，水邊沒有突出來的岩石或防波堤
static func _open(x: float) -> bool:
	if x < MapGeo.bay.x + 6.0 or x > MapGeo.bay.y - 6.0:
		return false
	for side: float in [-3.5, 0.0, 3.5]:
		for along in range(-12, 37, 4):
			if Gfx.height(x + side, MapGeo.shore(x) + along) > ROCK:
				return false
	return true

## 這次搶灘會用到的航道（灘頭的殘骸要避開）
static func lanes(x: float) -> Array[float]:
	var out: Array[float] = []
	for l: Array in LANES:
		if l[0] == 0.0 or _open(x + l[0]):
			out.append(x + l[0])
	return out

## players＝幾位玩家。別的玩家那艘先標記起來（meta 的 player），由連線那邊接手；現在只有單人，一律是 1
func start(owner: Node, x: float, gap: float, players := 1) -> void:
	battle = owner
	runs_x = x
	ships = Warships.new(battle.fx)
	ships.lane = x
	battle.view.world.add_child(ships)
	armada = LandingArmada.new(x)
	battle.view.world.add_child(armada)
	for i in range(1, LANES.size()):
		var l: Array = LANES[i]
		if not _open(x + l[0]):
			continue
		var boat := LandingCraft.new()
		var r := CraftRun.new(battle, boat, x + l[0], gap + l[1])
		r.set_meta("lag", l[1])
		if i < players:
			r.set_meta("player", i)
		elif l[2] == "":
			boat.stow()
		else:
			r.carry(battle.armour.board(l[2], boat))
		runs.append(r)

## 換鏡頭：全部移到新的距離
func jump(gap: float) -> void:
	for r in runs:
		r.jump(gap + float(r.get_meta("lag")))

## 船和友軍戰車一起藏、一起放回來。戰車會在俾斯麥號的近景裡開下船，不一起管的話，下了船的就再也沒人把它顯示回來
func show_boats(on: bool) -> void:
	for r in runs:
		if not r.done:
			r.craft.visible = on
	for t in battle.armour.tanks:
		t.visible = on

## 過場被跳過，還沒有船中彈：離座機最近的兩艘挑一艘
func lose_one() -> void:
	var near := runs.filter(func(r: CraftRun) -> bool: return not r.has_meta("player")).slice(0, 2)
	if not near.is_empty() and not runs.any(func(r: CraftRun) -> bool: return r.burning):
		near.pick_random().strike()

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
		armada.sight(scene, cam)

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
