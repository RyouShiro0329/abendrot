class_name LandingRaid
extends Node3D
## 搶灘過場裡的空戰，順序是主人 2026-12-31 排的：「我覺得可以加一段是敵人戰鬥機聯隊護航要來俯衝轟炸的飛機　然後軍艦發現了然後我方戰鬥機聯隊去攔截他們　然後開始纏鬥」
## （之前一抬頭就已經打成一團：「少一個過度突然就打起來了」）。
##   戰艦齊射的時候，戰艦後面的天上就有噴火編隊在巡邏（「一開始艦炮的時候就可以讓戰鬥機在遠景開始過來了　不然看起來就像他們突然出現」）
##   → 座機開機，羅德尼號的瞭望喊「左舷警報」（她左舷朝岸），座機轉頭 → 鏡頭繞到座機背後往岸上看：三架禿鷲（俯衝轟炸機）、五架渡鴉護航，從懸崖後面飛過來 → 五架噴火從外海、鏡頭頭上飛過去迎上，渡鴉先散開，對頭開火；岸上的防空砲也打噴火（battle/landing_flak.gd）
##   敵機一定從岸上來、友機一定從海上來（主人 2026-12-31：「敵人轟炸機的方向為什麼從友軍的方向來不是從沙灘的方向來」）：岸上是德軍的，海上是登陸船團。
##   → 五對五纏鬥。三架禿鷲：一架被迎頭打中、起火掉進海裡，一架丟掉炸彈逃走，帶頭的闖過來俯衝，炸彈落在登陸艇旁邊，被咬在後面的噴火打掉引擎、斷了一邊機翼，栽進海裡
##   （同一天稍早：「應該要安排一下敵人飛機來攻擊登陸艇　然後被噴火戰鬥機打下來」）；戰鬥機各打各的，一直打到交還操作（「我希望空中纏鬥可以是五台vs五台　就讓他們各自在空中纏鬥就好了」）。
## 史實：登陸日早上，第 26 戰鬥機聯隊的普里勒和僚機以十幾公尺的高度掃射劍灘一趟；噴火中隊整天在灘頭上空低空巡邏，擊落了好幾架飛過來的德軍轟炸機。出處在 docs/HISTORY_SOURCES.md。
## 只有畫面和聲音，不是場上的單位：不會打到座機，船也不會沉，不算戰果。
## 這裡管演什麼，每一架飛哪裡在 battle/landing_flight.gd。
## 衝到鏡頭前面的那一對（帶頭的禿鷲、咬它的噴火長機）用完整模型，每個部位一個節點；其他的用減過面的（tools/bake_far_planes.gd），同一種一次畫完。

const SHOWN := ["bismarck", "rodney", "nevada", "guns", "over", "eye", "inbound", "raid", "chase", "battery", "well", "shore", "bow", "walk", "follow", "hand"]      # 哪些鏡頭裡有飛機。戰艦近景裡只有遠方天上那幾個小點：戰艦是縮小的，照實際大小畫的東西不能靠近它
## 噴火編隊在戰艦後面的時候畫大一點：一公里外的戰鬥機照實際大小不到兩個像素，看不出是飛機。[從幾公尺外開始放大, 每遠幾公尺多一倍, 最多幾倍, 到空戰第幾秒為止]。
## 往鏡頭飛過來的時候不能放大：越近放得越少，剛好把「越飛越近、越來越大」抵消掉，看起來像停在天上
const LOOM := [340.0, 240.0, 6.5, -10.0]
const SWAY := [1.3, 0.05]        # 編隊飛行，每一架自己上下左右浮動幾公尺、壓幾弧度坡度：整隊一動也不動很像貼上去的
const SIGHT := 280.0             # 再遠就拉到這麼近來畫（大小照比例縮，畫面上看起來一樣）：不然會被霧染成天空的顏色，也超出鏡頭看得到的距離
const LOOSE := -2.0              # 從這一秒開始，飛機都近了，照實際的位置大小畫
const ROLLING := 2.5             # 真的戰鬥機一秒最多滾一百多度，不會一瞬間翻過去（主人 2026-12-31：「他們被襲擊的時候突然開始抖動很奇怪」）
const HEAR := -7.0               # 之前還太遠，聽不到引擎
const ESCORT := "mob_rb"
const BOMBER := "geier"
const BIG := 1.45                # 敵機放大：戰場上的渡鴉翼展只有 7.5 公尺（和座機的比例配的），旁邊的噴火是照實際的 11.2 公尺畫，不放大看起來像玩具
const PIVOT := {"mob_rb": Vector3(0, 1.0, 0), "geier": Vector3(0, 30.35, 0)}        # 模型的原點不在機身上，繞著機身中間轉才對
const MIDDLE := Vector3(0, 66, 150)     # 整片空戰的中心
const G := LandingFlight.G
## 纏鬥的五組：[第幾架噴火, 第幾架渡鴉, 是不是噴火在追]。最後兩架渡鴉一起追同一架噴火，噴火長機去咬帶頭的禿鷲
const DUELS := [[1, 0, true], [4, 1, false], [3, 2, true], [2, 3, false], [2, 4, false]]
const SHOT := LandingFlight.SHOT      # 被岸上防空砲打下來的是第幾架噴火
const HIT_BY_FLAK := LandingFlight.HIT
const TURNS := [2.3, 0.8]        # 每隔幾秒咬上一次、每次打幾秒
const OPEN := 0.5                # 散開之後第幾秒開始咬
const AIMED := 0.6               # 機頭離目標多少弧度以內才開火
const CHARGE := Vector2(-1.45, -0.45)     # 對頭開火
const FACING := 0.4              # 目標離機頭幾弧度以內才打得到
const LOST := LandingFlight.LOST      # 第二架禿鷲在這時候起火：之前 PELT 秒一直被打中，看得出是誰打下來的
const PELT := 0.5
const RELEASE := 3.7             # 帶頭的禿鷲投彈
const FUSE := 1.25               # 炸彈落幾秒
const MISS := Vector3(-11.5, 0, 5.0)     # 落在登陸艇旁邊多遠（朝著海看，右邊是 +x）
const PLUME := 1.05              # 水柱多大
const RACK := 3.0                # 兩枚炸彈離中間多遠
const DITCH := 0.25              # 第三架丟掉炸彈逃走
const CLOSE_BY := -1.1           # 在這之前噴火編隊從鏡頭旁邊飛過，用完整模型
const FLAMES := Vector3(0, 0.3, -1.6)    # 引擎在機身後半
const NOSE := Vector3(0, 0.2, 1.6)       # 噴火的引擎在機頭
const BURSTS := [Vector2(2.7, 3.3), Vector2(4.2, 5.55)]        # 低空那架噴火開火的時間：第一次沒打中，第二次打下來
const RATE := 0.05
const GAP := 0.13                # 渡鴉幾秒一發：兩門 3.7 公分砲輪流打
const HIT := 4.85                # 第一發打中
const FLAME := 5.1               # 引擎起火
const SNAP := 5.5                # 機翼斷掉，從這裡開始往下栽
const DROP := 21.0               # 沒了升力，往下掉多快（公尺／秒平方；比真的快一倍，鏡頭等不了那麼久）
const DRAG := 0.8                # 往前的速度每秒掉幾成
const ANSWER := Vector2(2.6, 5.0)        # 船上的機槍從第幾秒往上打到第幾秒
const ROLL := 4.6                # 少了一邊機翼，每秒翻幾弧度
const HULL_FIRE := 4.0           # 海面上的油燒幾秒
## 噴火 Mk IX（C 翼）的槍口：左右各一門 20 公釐機砲（伸出前緣的那兩根管子）、兩挺 .303 機槍（紅膠布封住的兩個孔）。位置量自模型（tools/blender/spitfire.py）
const CANNON := [Vector3(2.07, -0.57, 1.6), Vector3(-2.07, -0.57, 1.6)]
const BROWNING := [Vector3(3.09, -0.48, 0.55), Vector3(-3.09, -0.48, 0.55), Vector3(3.78, -0.42, 0.45), Vector3(-3.78, -0.42, 0.45)]
const EJECT := [Vector3(2.04, -0.75, 0.3), Vector3(-2.04, -0.75, 0.3)]      # 機砲的拋殼口在翼下
const REACH := 320.0             # 噴火的曳光彈每秒比飛機快幾公尺（畫面上的）
const NEAR := 45.0               # 槍口的火光、曳光在這個距離照實際大小畫，更遠的跟著距離放大：不然一百多公尺外只剩不到一個像素
const GOLD := Color(0.85, 0.66, 0.3)
const AHEAD := 0.05              # 鏡頭搖過去會慢一點點，所以看飛機前面這麼多秒的地方

class Flyer:
	var curve := Callable()      # 第幾秒在哪裡（空戰的座標）
	var flight: LandingFlight    # 自己的航線（留著，不然 curve 會失效）；共用同一條的沒有
	var at := Transform3D()      # 現在的位置與姿勢
	var shown := Transform3D()   # 畫在哪裡、畫多大（遠的才和 at 不一樣）
	var vel := Vector3.ZERO
	var up := Vector3.ZERO       # 機背朝哪裡，滾得多快
	var rolling := 0.0
	var muzzles: Array[Vector3] = []
	var node: Node3D             # 只有低空那一對有自己的節點，其他的合起來畫
	var prop: Node3D
	var wings := {}              # 帶頭那架禿鷲的左右機翼：掉的時候要拿下來

	## 滾到該有的坡度：用滾的過去，有加速、有極限；升力很小的時候機翼往哪邊都一樣，就不急著滾
	func bank(ahead: Vector3, lift: Vector3, dt: float) -> Basis:
		if up == Vector3.ZERO:
			up = lift.normalized()
		up = (up - ahead * up.dot(ahead)).normalized()
		var off := up.signed_angle_to(lift, ahead)
		rolling = lerpf(rolling, clampf(off * 3.0, -ROLLING, ROLLING) * smoothstep(0.25, 1.0, lift.length() / G), 1.0 - exp(-dt * 6.0))
		up = up.rotated(ahead, rolling * dt)
		return Basis(up.cross(ahead), up, ahead)

var landing: Landing
var flak: LandingFlak             # 岸上的防空砲
var clock := 0.0                 # 空戰演了幾秒（散開、開始纏鬥的那個鏡頭是 0）
var down := -1.0                 # 帶頭的禿鷲掉進海裡之後幾秒（負的＝還沒）
var splashed := 0                # 炸彈落下幾枚、各落在哪裡（測試用）
var bombed: Array[Vector3] = []
var hits := 0                    # 噴火長機打中幾發
var holed := 0                   # 第二架禿鷲起火之前被打中幾發（測試用）
var flashes := 0                 # 噴火的槍口閃了幾次
var bombers: Array[Flyer] = []   # 第一架是帶頭、會俯衝的那一架
var ravens: Array[Flyer] = []
var spits: Array[Flyer] = []     # 第一架是長機
var prey: CraftRun               # 禿鷲炸的是哪一艘
var lost := -1.0                 # 第二架禿鷲被打下來之後，掉進海裡幾秒（負的＝還沒）
var doomed := false              # 岸上的防空砲還在，會打下一架噴火
var ours := -1.0                 # 那架噴火掉進海裡幾秒（負的＝還沒）
var pierced := 0                 # 它起火之前中了幾發（測試用）
var sunk := Vector3.INF          # 它掉在哪裡
var _home := Vector3.INF         # 0 秒時座機那艘船的中心
var _on := false
var _reply := 0.0                # 船上的機槍下一發
var _shot := 0.0                 # 噴火長機下一發
var _volley: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]      # 另外五組，追的那一架下一發
var _clash := 0.0                # 對頭開火，下一發、輪到誰
var _turn := 0
var _tick := 0
var _dt := 0.0                   # 這一幀多長：粒子第一次畫出來就已經走了一幀，跟著飛機的要從一幀之前的地方出發
var _bombs: Node3D               # 帶頭那架掛的兩枚炸彈
var _bombs_vel := Vector3.ZERO
var _fall := Vector3.ZERO        # 被打掉之後的速度
var _spin := 0.0
var _wing: Node3D                # 斷掉的機翼
var _wing_vel := Vector3.ZERO
var _grave := Vector3.ZERO       # 掉在哪裡
var _smoke := 0.0
var _far := {}                   # 遠的那些：哪一種零件 → 一次畫完的那一份

func setup(owner: Landing) -> void:
	landing = owner
	flak = LandingFlak.new(self)
	doomed = not flak.marksmen.is_empty()
	visible = false
	bombers.append(_bomber(LandingFlight.along.bind(LandingFlight.ROUTE)))
	bombers.append(_flyer(LandingFlight.inbound.bind(LandingFlight.BOMBERS[1])))
	bombers.append(_flyer(LandingFlight.along.bind(LandingFlight.FLEE)))
	for i in LandingFlight.PATROL.size():
		var flight := LandingFlight.new(true, i, Game.drop_zone if i == SHOT and doomed else -1)
		spits.append(_spitfire(flight.at) if i == 0 else _flyer(flight.at))
		spits[i].flight = flight
	var unit: Unit = load("res://assets/units/%s.scn" % ESCORT).instantiate()
	for i in LandingFlight.ESCORT.size():
		var flight := LandingFlight.new(false, i)
		ravens.append(_flyer(flight.at))
		ravens[i].flight = flight
		ravens[i].muzzles = _muzzles(unit)
	var skin := ShaderMaterial.new()
	skin.shader = Gfx.UNIT_SHADER
	var ident := Gfx.ident_material(Gfx.next_obj(), 0.0)
	var red := Gfx.ident_material(Gfx.next_obj(), 1.0)      # 敵人的紅框，和戰場上一樣
	var whirl := Allies.whirling("spitfire")
	_far = {"spit": LandingArmada.crowd(self, Allies.fused("spitfire", ["hull", "eng", "tail", "wingL", "wingR", "glass"]), skin, ident), "hub": LandingArmada.crowd(self, whirl[0], skin, ident), "disc": LandingArmada.crowd(self, whirl[1], null, null)}
	for k: String in _far:
		(_far[k] as MultiMesh).instance_count = spits.size() - 1
	_enemies(unit, "raven", ESCORT, "res://assets/far/rb_far.res", red, ravens.size())
	unit.free()
	unit = load("res://assets/units/%s.scn" % BOMBER).instantiate()
	_enemies(unit, "bomber", BOMBER, "res://assets/far/b_far.res", red, 2)
	unit.free()

## 一種敵機的機身、螺旋槳（禿鷲還有炸彈）各一次畫完
func _enemies(unit: Unit, key: String, kind: String, body: String, ident: Material, many: int) -> void:
	var paint := Gfx.surface_material(unit.data.pal)
	_far[key] = LandingArmada.crowd(self, load(body), paint, ident)
	for p: Array in LandingRaid.pieces(unit):
		if p[0] in ["prop", "bomb"]:
			_far[key + "_" + p[0]] = LandingArmada.crowd(self, p[1], paint, ident)
			_far[key + "_at_" + p[0]] = (p[2] as Vector3) - PIVOT[kind]
	for k: String in _far:
		if k.begins_with(key) and _far[k] is MultiMesh:
			(_far[k] as MultiMesh).instance_count = many

func _flyer(curve: Callable) -> Flyer:
	var p := Flyer.new()
	p.curve = curve
	return p

## 敵機的模型拆成一件一件：[部位, 網格, 在機身上的位置, 原本的節點]
static func pieces(unit: Node3D) -> Array[Array]:
	var out: Array[Array] = []
	for mi: MeshInstance3D in unit.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Ident" or mi.mesh == null:
			continue
		var at := Vector3.ZERO
		var up: Node = mi
		while up != unit:
			at += (up as Node3D).position
			up = up.get_parent()
		out.append([mi.mesh.resource_path.get_file().get_basename().get_slice("_", 1), mi.mesh, at, mi])
	return out

## 渡鴉兩門機砲莢艙的砲口，照放大後的機身算
func _muzzles(unit: Node3D) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for q: Array in LandingRaid.pieces(unit):
		if (q[0] as String).begins_with("gun"):
			for m in (q[3] as Node).get_children():
				if m is Node3D and m.name.begins_with("muz"):
					out.append(((m as Node3D).position + Vector3(q[2]) - PIVOT[ESCORT]) * BIG)
					break
	return out

## 帶頭的禿鷲：每個部位一個節點，炸彈丟得下去、機翼掉得下來
func _bomber(curve: Callable) -> Flyer:
	var p := _flyer(curve)
	p.node = Node3D.new()
	add_child(p.node)
	var body := Node3D.new()
	body.scale = Vector3.ONE * BIG
	body.position = -PIVOT[BOMBER] * BIG
	p.node.add_child(body)
	var unit: Unit = load("res://assets/units/%s.scn" % BOMBER).instantiate()
	var ident := Gfx.ident_material(Gfx.next_obj(), 1.0)
	for q: Array in LandingRaid.pieces(unit):
		var piece := MeshInstance3D.new()
		piece.mesh = q[1]
		piece.position = q[2]
		Gfx.dress(piece, Gfx.surface_material((q[3] as Node).get_meta("pal", unit.data.pal)), ident)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(piece)
		match q[0]:
			"prop": p.prop = piece
			"bomb": _bombs = piece
			"wingL", "wingR": p.wings[(q[0] as String).right(1)] = piece
	unit.free()
	return p

func _spitfire(curve: Callable) -> Flyer:
	var p := _flyer(curve)
	p.node = Node3D.new()
	add_child(p.node)
	var surface := ShaderMaterial.new()
	surface.shader = Gfx.UNIT_SHADER
	var ident := Gfx.ident_material(Gfx.next_obj(), 0.0)
	var body := MeshInstance3D.new()
	body.mesh = Allies.fused("spitfire", ["hull", "eng", "tail", "wingL", "wingR", "glass"])
	var whirl := Allies.whirling("spitfire")
	var hub := MeshInstance3D.new()
	hub.mesh = whirl[0]
	for mi: MeshInstance3D in [body, hub]:
		Gfx.dress(mi, surface, ident)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.node.add_child(mi)
	hub.position = Allies.place("spitfire", "prop")
	p.prop = MeshInstance3D.new()
	(p.prop as MeshInstance3D).mesh = whirl[1]
	(p.prop as MeshInstance3D).layers = Gfx.LAYER_COLOR
	(p.prop as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.prop.position = hub.position
	p.node.add_child(p.prop)
	return p

## 從第一個鏡頭就開始算：噴火在外海的天上巡邏，敵機在內陸的天上往這裡飛。船換了位置就重新對一次。lead＝幾秒後打成一團
func begin(lead: float) -> void:
	_on = true
	clock = -lead
	_home = landing.craft.position * Vector3(1, 0, 1) + Vector3(0, 0, CraftRun.CRUISE * lead)
	flak.choose(_home + spits[SHOT].flight.at(HIT_BY_FLAK))
	prey = landing.fire.victim
	for p: Flyer in spits + ravens + bombers:
		p.up = Vector3.ZERO
	step(0.0)

## 換鏡頭了
func sight(scene: String) -> void:
	visible = _on and scene in SHOWN

## 鏡頭看哪裡：先看飛過來的編隊，再看整片空戰，看著第二架禿鷲起火掉進海裡，再跟著俯衝的那一對；它也掉下去之後看水柱
func focus() -> Vector3:
	if down >= 0.0:
		return _grave + Vector3(0, 7.0, 0)
	var diver := bombers[0]
	var chase := diver.at.origin.lerp(spits[0].at.origin, 0.3 * (1.0 - smoothstep(SNAP - 0.4, SNAP + 0.3, clock)))
	chase += diver.vel * AHEAD
	chase.y -= 5.0 * smoothstep(3.0, 4.2, clock) * (1.0 - smoothstep(SNAP - 0.4, SNAP + 0.3, clock))      # 往下帶一點，看得到炸彈往船掉
	chase = chase.lerp(bombers[1].at.origin, 0.53 * (1.0 - smoothstep(2.75, 3.3, clock)))      # 第二架禿鷲掉進海裡之前，兩架都留在畫面裡
	var coming := _home + LandingFlight.inbound(clock, Vector3(0, -24.0 * (1.0 - smoothstep(-2.2, -0.8, clock)), 0))      # 一開始壓低一點，沙灘和懸崖留在畫面裡，看得出是從岸上飛過來的
	return coming.lerp(_home + MIDDLE, smoothstep(-1.5, 0.6, clock)).lerp(chase, smoothstep(0.8, 2.6, clock))

func step(dt: float) -> void:
	if not _on:
		return
	clock += dt
	_dt = dt
	_spin += Allies.WHIRL * dt
	if clock > LandingFlight.REJOIN and clock - dt <= LandingFlight.REJOIN:
		spits[0].curve = func(t: float) -> Vector3: return LandingFlight.ring(t - LandingFlight.COVER[1], LandingFlight.RINGS[LandingFlight.COVER[0]])
		spits[0].up = Vector3.ZERO       # 換過去的那一刻在畫面外，直接擺成那一圈該有的坡度，不用從原本的坡度滾過去
	_dive(dt)
	for p: Flyer in spits + ravens + [bombers[2]]:
		if p != spits[SHOT] or not doomed or clock < HIT_BY_FLAK:
			_put(p, clock)
	_go_down(dt)
	_lose(dt)
	if clock >= DITCH and clock - dt < DITCH:      # 丟掉的炸彈：這麼遠只剩兩個小黑點
		for side: float in [-1.0, 1.0]:
			var egg := landing.battle.fx.dot(bombers[2].at.origin + bombers[2].at.basis * Vector3(RACK * side, -1.5, 0), bombers[2].vel, 0.9, Color(0.14, 0.14, 0.13), 3.9, 2) as Particles.Dot
			egg.gravity = -G
			egg.fade = false
			egg.stretch = 2.2
	if clock >= CLOSE_BY and clock - dt < CLOSE_BY:
		_far.spit.mesh = load("res://assets/allies/spitfire_far.res")
	spits[0].prop.rotation.z = _spin
	if clock > HEAR and clock < LandingFlight.REJOIN:     # 之後在幾百公尺外打，蓋過去了
		for i in 3:                      # 只有最近的幾架聽得清楚
			Sound.i.engine(spits[i].get_instance_id(), "prop", 0.9, [1.2, 1.1, 0.95][i], spits[i].at.origin, dt)
	_bombing(dt)
	_answer(dt)
	_charge(dt)
	_hunt(dt)
	_duel(dt)
	flak.step(dt)

func _put(p: Flyer, t: float) -> void:
	var way := p.curve
	var now := LandingFlight.course(way, t)
	var soon: Vector3 = LandingFlight.course(way, t + 0.3)[2]      # 先壓坡度再轉彎
	p.at = Transform3D(p.bank(now[1], soon - now[1] * soon.dot(now[1]), _dt), _home + now[0])
	p.vel = (way.call(t + 0.05) - way.call(t - 0.05)) / 0.1

## 鏡頭站好之後才畫。還遠的那兩個編隊，整隊以帶頭的為中心放大、拉近，畫面上的方向不變
func draw() -> void:
	if not visible:
		return
	var eye: Vector3 = landing.battle.view.camera.global_position
	for group: Array in [spits, ravens + bombers]:
		var center: Vector3 = (spits if group == spits else bombers)[0].at.origin
		var away := eye.distance_to(center)
		var big := clampf(1.0 + (away - LOOM[0]) / LOOM[1], 1.0, LOOM[2]) if clock < LOOM[3] else 1.0
		var near := minf(1.0, SIGHT / away)
		for p: Flyer in group:
			p.shown = p.at
			if clock < LOOSE:
				var n := group.find(p) * 2.4
				var loose := smoothstep(LOOSE, LOOSE - 2.0, clock)      # 快打起來的時候收掉，接得上照航線飛的樣子
				var drift := Vector3(sin(clock * 1.1 + n), sin(clock * 1.7 + n * 1.3), 0) * SWAY[0] * loose
				var pose := p.at.basis.rotated(p.at.basis.z.normalized(), sin(clock * 1.1 + n + 1.2) * SWAY[1] * loose)
				p.shown = Transform3D(pose.scaled(Vector3.ONE * big * near), eye + (center + (p.at.origin + pose * drift - center) * big - eye) * near)
			if p.node and (p != bombers[0] or clock < SNAP):      # 斷翼之後由 _tumble 管
				p.node.global_transform = p.shown
	bombers[0].node.visible = sighted()
	_crowd()

## 敵機被發現了沒：羅德尼號的瞭望喊「左舷警報」的那一刻才出現（主人 2027-01-01：「敵人的乾脆真的通報他們出現的時候再出現也可以」）
func sighted() -> bool:
	return landing.radio.said.has("alarm")

## 遠的那些：每架一個位置，同一種一次畫完
func _crowd() -> void:
	var nose := Allies.place("spitfire", "prop")
	for k: String in _far:
		if _far[k] is MultiMesh and (k.begins_with("raven") or k.begins_with("bomber")):
			(_far[k] as MultiMesh).visible_instance_count = -1 if sighted() else 0
	for i in spits.size() - 1:
		var spit := spits[i + 1].shown
		if i + 1 == SHOT and ours >= 0.0:      # 已經掉進海裡
			spit = Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -50, 0))
		_far.spit.set_instance_transform(i, spit)
		_far.hub.set_instance_transform(i, spit.translated_local(nose))
		_far.disc.set_instance_transform(i, spit.translated_local(nose).rotated_local(Vector3.BACK, _spin + i))
	var big := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * BIG), Vector3.ZERO)
	for i in ravens.size():
		var raven := ravens[i].shown * big
		_far.raven.set_instance_transform(i, raven.translated_local(-PIVOT[ESCORT]))
		_far.raven_prop.set_instance_transform(i, raven.translated_local(_far.raven_at_prop).rotated_local(Vector3.BACK, _spin * Rotor.PROP / Allies.WHIRL + i))
	for i in 2:
		var bomber := bombers[i + 1].shown * big
		if i == 0 and lost >= 0.0:           # 已經掉進海裡
			bomber = Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -50, 0))
		_far.bomber.set_instance_transform(i, bomber.translated_local(-PIVOT[BOMBER]))
		_far.bomber_prop.set_instance_transform(i, bomber.translated_local(_far.bomber_at_prop).rotated_local(Vector3.BACK, _spin * Rotor.PROP / Allies.WHIRL + i))
		_far.bomber_bomb.set_instance_transform(i, bomber.translated_local(_far.bomber_at_bomb) if i == 0 or clock < DITCH else Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -50, 0)))

## 帶頭的禿鷲
func _dive(dt: float) -> void:
	var p := bombers[0]
	p.prop.rotation.z += Rotor.PROP * dt * (1.0 if clock < FLAME else maxf(0.0, 1.0 - (clock - FLAME)))      # 引擎中彈，螺旋槳轉不動了
	if clock < SNAP:
		_put(p, clock)
		if clock > HEAR:
			Sound.i.engine(p.node.get_instance_id(), "dive" if clock > 2.0 else "prop", 1.0, 1.0, p.at.origin, dt)
		_burn(dt)
	elif down < 0.0:
		_tumble(p, dt)
		p.at = p.node.global_transform
		p.vel = _fall
	else:
		_blaze(dt)

## 俯衝投彈：兩枚炸彈從翼下脫離，機頭慢慢朝下，落在登陸艇旁邊的海裡
func _bombing(dt: float) -> void:
	if _bombs == null or clock < RELEASE:
		return
	if _bombs.get_parent() != self:
		_bombs.reparent(self)
		var boat := prey.craft.global_position if prey else landing.craft.global_position + Vector3(-14, 0, 0)
		var spot := (boat + Vector3(0, 0, CraftRun.CRUISE * FUSE)) * Vector3(1, 0, 1) + MISS
		_bombs_vel = (spot - _bombs.global_position) / FUSE + Vector3(0, G * FUSE * 0.5, 0)
	_bombs_vel.y -= G * dt
	_bombs.global_position += _bombs_vel * dt
	var turn := _bombs.global_basis.orthonormalized().slerp(Basis.looking_at(_bombs_vel, Vector3.UP, true), 1.0 - exp(-dt * 2.5))
	_bombs.global_basis = turn.scaled_local(Vector3.ONE * BIG)
	Sound.i.engine(_bombs.get_instance_id(), "dive", 0.6, 1.5, _bombs.global_position, dt)      # 落下的呼嘯
	if _bombs.global_position.y > 0.3:
		return
	for side: float in [-1.0, 1.0]:
		var at := _bombs.global_position + turn.x * RACK * side
		at.y = 0.0
		NavalBlast.geyser(landing.battle.fx, at, PLUME)
		landing.battle.fx.flash(at + Vector3(0, 1.0, 0), 3.0, 5.0)
		splashed += 1
		bombed.append(at)
	Sound.i.boom(_bombs.global_position, 1.3)
	Sound.i.play("spray", 0.6, 0.8, _bombs.global_position, 0.25)
	landing.battle.rig.shake = maxf(landing.battle.rig.shake, 0.4)
	_bombs.queue_free()
	_bombs = null

## 每艘登陸艇後面的兩挺機槍對著衝下來的那架往上打（沒打中：飛得太低太快）
func _answer(dt: float) -> void:
	_reply -= dt
	if clock < ANSWER.x or clock > ANSWER.y or _reply > 0.0:
		return
	_reply = 0.06
	var boats: Array[LandingCraft] = [landing.craft]
	for r in landing.fleet.runs:
		if not r.burning:
			boats.append(r.craft)
	var from := boats[randi() % boats.size()].to_global(LandingCraft.GUNS[randi() % 2])
	var at := bombers[0].at.origin + Vector3(randf_range(-7, 7), randf_range(-4, 7), randf_range(-7, 7))
	_tracer(from, from + (at - from).normalized() * minf(from.distance_to(at) * 1.3, 190.0), 260.0, 0.15)
	landing.battle.fx.dot(from, Vector3.ZERO, 0.45, Color(1, 0.7, 0.3), 0.05, 1).fade = false
	Sound.i.gatling(from, false)

func _tracer(from: Vector3, to: Vector3, speed: float, size: float, long := 5.0) -> void:
	var d := landing.battle.fx.dot(from, (to - from).normalized() * speed, size, Color(1, 0.66, 0.3), from.distance_to(to) / speed, 2) as Particles.Dot
	d.stretch = long
	d.fade = false

## 遠的跟著距離放大幾倍
func _scale(at: Vector3) -> float:
	return clampf(at.distance_to(landing.battle.view.camera.global_position) / NEAR, 0.8, 4.0)

## 槍口的火光：一團星芒，前面吐一截火舌。跟著飛機一起往前飛，不會掉在後面
func _flare(from: Vector3, p: Flyer, size: float) -> void:
	var fx: Fx = landing.battle.fx
	var k := size * _scale(from)
	var at := from - p.vel * _dt
	fx.dot(at + p.at.basis.z * 0.2 * k, p.vel, k, Color(1, 0.72, 0.32), 0.08, 1).fade = false
	for i in 2:
		var tongue := fx.dot(at + p.at.basis.z * (0.35 + 0.35 * i) * k, p.vel + p.at.basis.z * (3.0 + 5.0 * i) * k, (0.6 - 0.15 * i) * k, Color(1, 0.66, 0.28), 0.1, 3)
		tongue.grow = 0.4

## 噴火開火（主人 2026-12-31：「我軍戰鬥機開火是不是沒有特效　可以做一下　不然看起來有點莫名其妙」）：
## 兩門機砲輪流噴火舌、打出粗的曳光，四挺機槍在翼面前緣一閃一閃、打出細的曳光，翼下掉彈殼。to＝往哪裡打，reach＝打多遠
func _fire(p: Flyer, to: Vector3, reach: float, close: bool) -> void:
	var fx: Fx = landing.battle.fx
	_tick += 1
	flashes += 1
	var side := _tick % 2
	var way := (to - p.at.origin).normalized()
	var k := _scale(p.at.origin)
	var barrel: Vector3 = p.at * (CANNON[side] as Vector3)
	_flare(barrel, p, 1.4)
	_streak(barrel, p, way, reach, 0.2 * k, 30.0)
	var small: Vector3 = p.at * (BROWNING[randi() % 4] as Vector3)
	fx.dot(small - p.vel * _dt, p.vel, 0.6 * k, Color(1, 0.8, 0.45), 0.07, 1).fade = false
	if close or side == 0:
		_streak(small, p, way, reach, 0.11 * k, 34.0)
	if close:
		for i in 2:
			var shell := fx.dot(p.at * (EJECT[(side + i) % 2] as Vector3), p.vel * 0.93 + Vector3(randf_range(-1, 1), randf_range(-3, -1), randf_range(-1, 1)), 0.13 * k, GOLD, 0.9, 2)
			shell.stretch = 1.6
			shell.gravity = -14.0

func _streak(from: Vector3, p: Flyer, way: Vector3, reach: float, size: float, long: float) -> void:
	var d := landing.battle.fx.dot(from + way * size * long * 0.5, way * REACH + p.vel, size, Color(1, 0.7, 0.34), reach / REACH, 2) as Particles.Dot
	d.stretch = long
	d.fade = false

## 對頭開火：每架只打機頭前面看得到的那一架。最對得準的那架噴火一直打第二架禿鷲，打到它起火
func _charge(dt: float) -> void:
	_clash -= dt
	if clock < CHARGE.x or clock > CHARGE.y or _clash > 0.0:
		return
	_clash = RATE * 0.5
	var foe := bombers[1]
	_turn += 1
	var p := _nearest(spits, foe) if clock < LOST and _turn % 2 == 0 else spits[(_turn / 2) % spits.size()]
	if clock >= LOST or _off(p, foe) > FACING:
		foe = null
		for q in ravens:
			if _off(p, q) < (FACING if foe == null else _off(p, foe)):
				foe = q
	if foe:
		_fire(p, foe.at.origin, p.at.origin.distance_to(foe.at.origin) * (1.0 if foe == bombers[1] else 1.4), false)
		Gunfire.sound(p.at.origin, Gunfire.MG)
		if foe == bombers[1] and clock > LOST - PELT:
			holed += 1
			_pelt(foe, dt)
	if _turn % 3 == 0:
		var r := ravens[randi() % ravens.size()]
		var at: Flyer = null
		for q in spits:
			if _off(r, q) < (FACING if at == null else _off(r, at)):
				at = q
		if at:
			var from := r.at * r.muzzles[randi() % r.muzzles.size()]
			_flare(from, r, 1.5)
			_streak(from, r, (at.at.origin - from).normalized(), 230.0, 0.2 * _scale(from), 26.0)
			Gunfire.sound(from, Gunfire.AUTO)

## q 離 p 的機頭幾弧度
func _off(p: Flyer, q: Flyer) -> float:
	return p.at.basis.z.angle_to(q.at.origin - p.at.origin)

## 哪一架最對得準 foe
func _nearest(who: Array[Flyer], foe: Flyer) -> Flyer:
	var best := who[0]
	for p in who:
		if _off(p, foe) < _off(best, foe):
			best = p
	return best

## 被打中：機身上冒火花、碎片往下掉
func _pelt(p: Flyer, dt: float) -> void:
	var spot := p.at * Vector3(randf_range(-2.6, 2.6), randf_range(-0.4, 0.7), randf_range(-1.5, 2.0))
	landing.battle.fx.dot(spot - p.vel * dt, p.vel, randf_range(0.8, 1.5) * _scale(spot), Color(1, 0.75, 0.35), 0.07, 1).fade = false
	landing.battle.fx.sparks(spot, 6, p.vel.normalized() * 0.4 + Vector3.UP * 0.6, 12.0)
	landing.battle.fx.splinter(spot, 2, Color(0.3, 0.31, 0.29), 7.0, 0.3)

## 第二架禿鷲：對頭那一輪被打中，引擎起火，往左側翻，拖著火斜斜栽進沙灘前面的海裡
## （主人 2026-12-31：「有一架戰鬥機掉落的時候看起來有點奇怪……我不知道為什麼會突然墜機」：以前鏡頭還沒轉過去就中彈，又正對著鏡頭掉，看起來像停在空中冒煙）
func _go_down(dt: float) -> void:
	var p := bombers[1]
	if lost >= 0.0:
		lost += dt
		return
	if clock < LOST:
		_put(p, clock)
		return
	if clock - dt < LOST:
		Sound.i.play("xboom", 0.9, 0.9, p.at.origin)
	if _sink(p, LandingFlight.falling, FLAMES, LOST, 1.8, dt):
		lost = 0.0
		Sound.i.boom(p.at.origin, 1.2)

## 中彈起火，照算好的弧線翻著掉下去，掉進海裡回傳 true。nozzle＝火從哪裡冒，since＝第幾秒中彈，plume＝水柱多大
func _sink(p: Flyer, curve: Callable, nozzle: Vector3, since: float, plume: float, dt: float) -> bool:
	var fx: Fx = landing.battle.fx
	p.vel = (curve.call(clock + 0.05) - curve.call(clock - 0.05)) / 0.1
	var ahead := p.vel.normalized()
	if clock - dt < since:
		fx.flash(p.at * nozzle, 4.0, 6.0)
		fx.splinter(p.at.origin, 8, Color(0.3, 0.31, 0.29), 12.0, 0.6)
	p.up = (p.up - ahead * p.up.dot(ahead)).normalized()
	p.rolling = move_toward(p.rolling, -ROLLING, dt * 1.6)      # 左邊的升力先沒了，越翻越快
	p.up = p.up.rotated(ahead, p.rolling * dt)
	p.at = Transform3D(Basis(p.up.cross(ahead), p.up, ahead), _home + curve.call(clock))
	_trail(p.at * nozzle, -ahead, 1.3, dt)
	if p.at.origin.y > 0.6:
		return false
	NavalBlast.geyser(fx, p.at.origin * Vector3(1, 0, 1), plume)
	return true

## 第五架噴火：岬角的防空砲打中它，引擎起火，拖著火栽進沙灘前面的海裡（主人 2026-12-31：「可以讓一架噴火被打下來」）。
## 誰打的要看得出來：曳光彈從岬角的砲口一路飛過來（battle/landing_flak.gd 的 _catch），先落在後面、越來越近，打在機身上冒火花，然後才起火
func _lose(dt: float) -> void:
	if not doomed or clock < HIT_BY_FLAK:
		return
	if ours >= 0.0:
		ours += dt
		return
	var p := spits[SHOT]
	if clock - dt < HIT_BY_FLAK:
		Sound.i.play("xboom", 0.5, 1.0, Vector3.INF, p.at.origin.distance_to(Sound.i.listener) / 343.0)      # 一百多公尺外，照距離衰減就聽不到了；聲音晚到
	if _sink(p, p.curve, NOSE, HIT_BY_FLAK, 1.6, dt):
		ours = 0.0
		sunk = p.at.origin * Vector3(1, 0, 1)
		Sound.i.play("xboom", 0.4, 0.8, Vector3.INF, sunk.distance_to(Sound.i.listener) / 343.0)
		Sound.i.play("spray", 0.3, 0.7, Vector3.INF, sunk.distance_to(Sound.i.listener) / 343.0 + 0.2)

## 噴火長機咬在後面開火：先一陣沒打中，第二陣打進禿鷲，先冒火花、再起火
func _hunt(dt: float) -> void:
	_shot -= dt
	if _shot > 0.0 or not BURSTS.any(func(b: Vector2) -> bool: return clock > b.x and clock < b.y):
		return
	_shot = RATE
	var p := spits[0]
	var foe := bombers[0].at.origin
	var on := clock > HIT
	var off := Vector3(randf_range(-1.6, 1.6), randf_range(-1.0, 1.0), randf_range(-1.6, 1.6)) if on else Vector3(randf_range(-4, 4), randf_range(2, 6), randf_range(-4, 4))
	_fire(p, foe + bombers[0].vel * p.at.origin.distance_to(foe) / (REACH + 70.0) + off, p.at.origin.distance_to(foe) * (1.1 if on else 1.8), true)
	Gunfire.sound(p.at.origin, Gunfire.MG)
	if _tick % 2 == 0:
		Gunfire.sound(p.at.origin, Gunfire.AUTO)
	if on and down < 0.0:
		hits += 1
		_pelt(bombers[0], dt)
		if hits % 3 == 1:
			Sound.i.hit(foe, Gunfire.AUTO)

## 另外五組：追的那一架每隔幾秒打一陣，前面那架一直拉彎，打不到
func _duel(dt: float) -> void:
	if not visible or clock < OPEN:
		return
	for i in DUELS.size():
		_volley[i] -= dt
		if _volley[i] > 0.0 or fposmod(clock + i * 0.9, TURNS[0]) > TURNS[1]:
			continue
		var spit := spits[DUELS[i][0]]
		var raven := ravens[DUELS[i][1]]
		if DUELS[i][0] == SHOT and doomed and clock > LandingFlight.DODGE[0] * LandingFlight.STEP:
			if clock < LandingFlight.REJOIN:
				continue                 # 它脫離了，沒人可打；之後長機來咬這架渡鴉
			spit = spits[0]
		var chasing: bool = DUELS[i][2] or spit == spits[0]
		var hunter := spit if chasing else raven
		var hunted := raven if chasing else spit
		if hunter.at.basis.z.angle_to(hunted.at.origin - hunter.at.origin) > AIMED:
			continue
		var way := hunter.at.basis.z.slerp((hunted.at.origin - hunter.at.origin).normalized(), 0.35)      # 機槍跟著機頭，前置量不夠，都從後面過去
		var to := hunter.at.origin + way * 100.0
		if not chasing:
			_volley[i] = GAP
			var from := hunter.at * hunter.muzzles[randi() % hunter.muzzles.size()]
			_flare(from, hunter, 1.5)
			_streak(from, hunter, way, 150.0, 0.24 * _scale(from), 22.0)
			Gunfire.sound(from, Gunfire.AUTO)
		else:
			_volley[i] = RATE * 1.4
			_fire(hunter, to, 150.0, false)
			Gunfire.sound(hunter.at.origin, Gunfire.MG)

## 引擎起火：火舌往後拉，黑煙留在飛過的路上
func _burn(dt: float) -> void:
	if clock < FLAME:
		return
	var fx: Fx = landing.battle.fx
	var at: Vector3 = bombers[0].node.global_transform * FLAMES
	if clock - dt < FLAME:
		fx.flash(at, 2.6, 5.0)
		Sound.i.play("xboom", 0.7, 1.2, at)
	_trail(at, -bombers[0].node.global_basis.z, 1.0, dt)

## 起火的飛機後面拖的火和黑煙
func _trail(at: Vector3, back: Vector3, size: float, dt: float) -> void:
	var fx: Fx = landing.battle.fx
	for i in maxi(1, roundi(dt / 0.022)):
		var d := fx.dot(at + back * randf_range(0.0, 3.0), back * 6.0 + Vector3(randf_range(-1, 1), randf_range(0.2, 1.6), randf_range(-1, 1)), randf_range(1.0, 1.7) * size, Color(0.12, 0.11, 0.1, 0.3), randf_range(1.8, 2.8), 4)
		d.grow = 1.8
		d.drag = 1.5
		fx.fire(at + back * randf_range(0.0, 1.8), 1.3 * size)

## 掉了一邊機翼：剩下那邊的升力把飛機掀翻，機頭越栽越低。機翼自己打著轉落下
func _tumble(p: Flyer, dt: float) -> void:
	if _wing == null:
		_fall = (LandingFlight.along(SNAP, LandingFlight.ROUTE) - LandingFlight.along(SNAP - 0.1, LandingFlight.ROUTE)) / 0.1
		_wing = p.wings["L"]
		_wing.reparent(self)
		_wing_vel = _fall * 0.55 + Vector3(0, 9.0, 0)
		landing.battle.fx.flash(_wing.global_position, 2.0, 4.0)
		Sound.i.play("xboom", 0.9, 1.0, p.node.global_position)
		for mi in p.node.find_children("*", "MeshInstance3D", true, false):
			if mi.name != "Ident" and mi.material_override is ShaderMaterial:
				mi.material_override.set_shader_parameter("burn", 0.6)
	_fall = Vector3(_fall.x * exp(-DRAG * dt), _fall.y - DROP * dt, _fall.z * exp(-DRAG * dt))
	p.node.global_position += _fall * dt
	var nose := _fall.normalized()
	var side := p.node.global_basis.z.cross(nose)
	if side.length() > 0.001:
		p.node.global_rotate(side.normalized(), minf(p.node.global_basis.z.angle_to(nose), 1.4 * dt))
	p.node.rotate_object_local(Vector3.BACK, ROLL * dt)
	Sound.i.engine(p.node.get_instance_id(), "dive", 1.0, 1.25, p.node.global_position, dt)
	_burn(dt)
	_drop_wing(dt)
	if p.node.global_position.y < 0.6:
		down = 0.0
		_grave = p.node.global_position * Vector3(1, 0, 1)
		p.node.visible = false           # 衝進水裡：水柱蓋住它
		NavalBlast.geyser(landing.battle.fx, _grave, 1.7)
		landing.battle.fx.flash(_grave + Vector3(0, 1.5, 0), 4.0, 6.0)
		Sound.i.boom(_grave, 1.5)
		Sound.i.play("spray", 0.6, 0.7, _grave, 0.3)
		landing.battle.rig.shake = maxf(landing.battle.rig.shake, 0.35)

func _drop_wing(dt: float) -> void:
	if _wing == null or not _wing.visible:
		return
	_wing_vel.y -= G * dt
	_wing_vel *= exp(-dt * 0.5)
	_wing.global_position += _wing_vel * dt
	_wing.rotate_object_local(Vector3(0.3, 0.2, 1.0).normalized(), 7.0 * dt)
	if _wing.global_position.y < 0.0:
		_wing.visible = false
		Impact.water(landing.battle.fx, _wing.global_position, 2.0)

## 掉下去的地方：浮在海面上的油在燒
func _blaze(dt: float) -> void:
	down += dt
	_drop_wing(dt)
	if down > HULL_FIRE:
		return
	_smoke -= dt
	while _smoke <= 0.0:
		_smoke += 0.05
		var fx: Fx = landing.battle.fx
		var at := _grave + Vector3(randf_range(-3, 3), 0.3, randf_range(-3, 3))
		fx.fire(at, 1.6)
		var d := fx.dot(at + Vector3(0, 1.0, 0), Vector3(1.6, randf_range(3.0, 5.0), 0.4), randf_range(1.4, 2.2), Color(0.12, 0.11, 0.1, 0.2), randf_range(2.0, 3.0), 4)
		d.grow = 1.6
		d.drag = 0.4
