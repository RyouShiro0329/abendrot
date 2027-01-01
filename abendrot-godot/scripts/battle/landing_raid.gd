class_name LandingRaid
extends Node3D
## 搶灘過場裡的空戰，順序是主人 2026-12-31 排的：「我覺得可以加一段是敵人戰鬥機聯隊護航要來俯衝轟炸的飛機　然後軍艦發現了然後我方戰鬥機聯隊去攔截他們　然後開始纏鬥」
## （之前一抬頭就已經打成一團：「少一個過度突然就打起來了」）。
##   戰艦齊射的時候，戰艦後面的天上就有噴火編隊在巡邏（「一開始艦炮的時候就可以讓戰鬥機在遠景開始過來了　不然看起來就像他們突然出現」）
##   → 座機開機，羅德尼號的瞭望喊「左舷警報」（她左舷朝岸），座機轉頭 → 鏡頭繞到座機背後往岸上看：三架禿鷲（俯衝轟炸機）、五架渡鴉護航，從懸崖後面飛過來 → 五架噴火從外海、鏡頭頭上飛過去迎上，渡鴉先散開，對頭開火；岸上的防空砲也打噴火（battle/landing_flak.gd）
##   敵機一定從岸上來、友機一定從海上來（主人 2026-12-31：「敵人轟炸機的方向為什麼從友軍的方向來不是從沙灘的方向來」）：岸上是德軍的，海上是登陸船團。
##   → 五對五纏鬥。三架禿鷲：一架被迎頭打中、起火掉進海裡，一架丟掉炸彈逃走，帶頭的闖過來俯衝，炸彈落在登陸艇旁邊，被咬在後面的噴火打下來
##   （同一天稍早：「應該要安排一下敵人飛機來攻擊登陸艇　然後被噴火戰鬥機打下來」）；戰鬥機各打各的，一直打到交還操作（「我希望空中纏鬥可以是五台vs五台　就讓他們各自在空中纏鬥就好了」）。
## 史實：登陸日早上，第 26 戰鬥機聯隊的普里勒和僚機以十幾公尺的高度掃射劍灘一趟；噴火中隊整天在灘頭上空低空巡邏，擊落了好幾架飛過來的德軍轟炸機。出處在 docs/HISTORY_SOURCES.md。
## 只有畫面和聲音，不是場上的單位：不會打到座機，船也不會沉，不算戰果。
## 這裡管演什麼，每一架飛哪裡在 battle/landing_flight.gd。
## 誰去打誰、什麼時候開火是排好的；打不打得中、哪裡先壞、怎麼掉下來不是（主人 2027-01-01：「我是希望像是真的遊戲中兩個模組打起來的樣子」）：
## 曳光彈真的飛過去，碰到哪個部位傷哪個部位，壞掉的部位決定它怎麼掉（battle/plane_wounds.gd）。
## 衝到鏡頭前面的那一對（帶頭的禿鷲、咬它的噴火長機）和會被打下來的那兩架用完整模型，每個部位一個節點；其他的用減過面的（tools/bake_far_planes.gd），同一種一次畫完。

const SHOWN := ["dawn", "bismarck", "rodney", "nevada", "guns", "over", "eye", "inbound", "raid", "chase", "battery", "well", "shore", "bow", "walk", "follow", "hand"]      # 哪些鏡頭裡有飛機。戰艦近景裡只有遠方天上那幾個小點：戰艦是縮小的，照實際大小畫的東西不能靠近它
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
const SPRAY := 0.008             # 子彈最多散開多少弧度
## 打哪裡（飛機的座標）：從正面打第二架的機身，從後面打帶頭那架的左翼根
const AIM_AT := [Vector3(2.4, 0.5, 0.2), Vector3(0, 0.2, 0.5)]
const LAST_WORD := 0.5           # 排定的時間過了這麼多秒還沒打下來，就再補到打下來為止
const RELEASE := 3.7             # 帶頭的禿鷲投彈
const FUSE := 1.25               # 炸彈落幾秒
const MISS := Vector3(-11.5, 0, 5.0)     # 落在登陸艇旁邊多遠（朝著海看，右邊是 +x）
const PLUME := 1.05              # 水柱多大
const RACK := 3.0                # 兩枚炸彈離中間多遠
const CLEAR := 32.0              # 被打下來的飛機至少掉在離登陸艇多遠的地方
const DITCH := 0.25              # 第三架丟掉炸彈逃走
const CLOSE_BY := -1.1           # 在這之前噴火編隊從鏡頭旁邊飛過，用完整模型
const FLAMES := Vector3(0, 0.3, -1.6)    # 引擎在機身後半
const NOSE := Vector3(0, 0.2, 1.6)       # 噴火的引擎在機頭
const BURSTS := [Vector2(2.7, 3.3), Vector2(4.65, 9.0)]        # 低空那架噴火開火的時間：第一次前置量不夠，都從後面過去；第二次打到它掉下去為止
const RATE := 0.05
const GAP := 0.13                # 渡鴉幾秒一發：兩門 3.7 公分砲輪流打
const TORN := 7.0                # 扯下來的機翼，每秒轉幾弧度
const ANSWER := Vector2(2.6, 5.0)        # 船上的機槍從第幾秒往上打到第幾秒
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
	var wreck: Node3D            # 一個部位一個節點的模型：打壞了才換上來（噴火）
	var parts := {}              # 部位 → 節點：機翼斷了要拿下來
	var wounds: PlaneWounds      # 打得到、打得壞的才有
	var struck := -INF           # 第幾秒壞掉第一個部位
	var gone := false            # 掉進海裡了

	## 還好好的在飛
	func up_there() -> bool:
		return struck == -INF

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
var grazed := 0                  # 其他四架噴火中了幾發（測試用）
var crashed: Array[Array] = []   # 其他四架裡被打下來的：[掉在哪裡, 離最近的船多遠]（測試用）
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
var _spin := 0.0
var _rounds: Array[Dictionary] = []      # 飛行中的子彈：{dot 曳光, kind 機砲或機槍, by 誰打的}
var _loose: Array[Array] = []    # 扯下來的機翼：[節點, 速度]
var _grave := Vector3.ZERO       # 掉在哪裡
var _smoke := 0.0
var _far := {}                   # 遠的那些：哪一種零件 → 一次畫完的那一份

func setup(owner: Landing) -> void:
	landing = owner
	flak = LandingFlak.new(self)
	doomed = not flak.marksmen.is_empty()
	visible = false
	bombers.append(_bomber(LandingFlight.along.bind(LandingFlight.ROUTE)))
	bombers.append(_bomber(LandingFlight.inbound.bind(LandingFlight.BOMBERS[1])))
	bombers.append(_flyer(LandingFlight.along.bind(LandingFlight.FLEE)))
	for i in LandingFlight.PATROL.size():
		var flight := LandingFlight.new(true, i, Game.drop_zone if i == SHOT and doomed else -1)
		spits.append(_spitfire(flight.at) if i == 0 else _flyer(flight.at))
		spits[i].flight = flight
		_target(spits[i])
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
	_enemies(unit, "bomber", BOMBER, "res://assets/far/b_far.res", red, 1)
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
			"bomb":
				if _bombs == null:      # 只有帶頭那架投得到彈
					_bombs = piece
		p.parts[q[0]] = piece
	p.wounds = LandingRaid.target(unit)
	unit.free()
	return p

## 禿鷲的部位在哪裡、多耐打。耐久照戰場上的；引擎和機身同一件模型，範圍另外分開。尾桁長在機翼上，一起斷
static func target(unit: Unit) -> PlaneWounds:
	var life := {"eng": 45.0}
	for key: String in ["hull", "wingL", "wingR"]:
		life[key] = (unit.parts[key] as Part).max_hp if unit.parts.has(key) else float(unit.data.parts[key].hp)
	var room := {"hull": [AABB(Vector3(-0.65, 29.1, -0.9), Vector3(1.3, 2.0, 4.0))], "eng": [AABB(Vector3(-0.7, 29.2, -2.3), Vector3(1.4, 1.4, 1.4))]}
	for side: float in [1.0, -1.0]:
		var wing := AABB(Vector3(0.65 if side > 0.0 else -5.3, 29.75, -1.3), Vector3(4.65, 0.75, 3.0))
		var boom := AABB(Vector3(0.9 if side > 0.0 else -1.9, 29.8, -5.1), Vector3(1.0, 1.5, 3.8))
		room["wingL" if side > 0.0 else "wingR"] = [wing, boom]
	for key: String in room:
		room[key] = room[key].map(func(b: AABB) -> AABB: return AABB((b.position - PIVOT[BOMBER]) * BIG, b.size * BIG))
	return PlaneWounds.new(room, life)

## 噴火每一架都打得壞：部位壞了就換成一個部位一個節點的模型
func _target(p: Flyer) -> void:
	p.wreck = Node3D.new()
	p.wreck.visible = false
	add_child(p.wreck)
	var skin := ShaderMaterial.new()
	skin.shader = Gfx.UNIT_SHADER
	p.parts = Allies.build("spitfire", p.wreck, skin, Gfx.ident_material(Gfx.next_obj(), 0.0), ["glass"])
	var room := {}
	for key: String in ["hull", "eng", "tail", "wingL", "wingR"]:
		room[key] = [(p.parts[key] as MeshInstance3D).mesh.get_aabb()]
		for mi: Node in p.parts[key].get_children() + [p.parts[key]]:
			if mi is GeometryInstance3D:
				(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.wounds = PlaneWounds.new(room, {"hull": 150.0, "eng": 50.0, "tail": 50.0, "wingL": 60.0, "wingR": 60.0})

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
	for p in spits:
		p.flight.sweep = clock < LandingFlight.SWEPT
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
	var both := 1.0 - smoothstep(0.0, 0.7, clock - diver.struck) if is_finite(diver.struck) else 1.0
	var chase := diver.at.origin.lerp(spits[0].at.origin, 0.3 * both)
	chase += diver.vel * AHEAD
	chase.y -= 5.0 * smoothstep(3.0, 4.2, clock) * both      # 往下帶一點，看得到炸彈往船掉
	chase = chase.lerp(bombers[1].at.origin, 0.53 * (1.0 - smoothstep(3.15, 3.7, clock)))      # 第二架禿鷲掉進海裡之前，兩架都留在畫面裡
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
	for p: Flyer in spits + ravens + bombers:
		if p.wounds == null or p.wounds.lost.is_empty():
			_put(p, clock)
		elif not p.gone:
			_sink(p, dt)
	_shells(dt)
	_wreck(dt)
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
			if spits[i].gone:
				continue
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
			if p.node:
				p.node.global_transform = p.shown
	for p: Flyer in [bombers[0], bombers[1]]:
		p.node.visible = sighted() and not p.gone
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
		if spits[i + 1].node:      # 打壞了，換成完整模型
			spit = Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -50, 0))
		_far.spit.set_instance_transform(i, spit)
		_far.hub.set_instance_transform(i, spit.translated_local(nose))
		_far.disc.set_instance_transform(i, spit.translated_local(nose).rotated_local(Vector3.BACK, _spin + i))
	var big := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * BIG), Vector3.ZERO)
	for i in ravens.size():
		var raven := ravens[i].shown * big
		_far.raven.set_instance_transform(i, raven.translated_local(-PIVOT[ESCORT]))
		_far.raven_prop.set_instance_transform(i, raven.translated_local(_far.raven_at_prop).rotated_local(Vector3.BACK, _spin * Rotor.PROP / Allies.WHIRL + i))
	var last := bombers[2].shown * big
	_far.bomber.set_instance_transform(0, last.translated_local(-PIVOT[BOMBER]))
	_far.bomber_prop.set_instance_transform(0, last.translated_local(_far.bomber_at_prop).rotated_local(Vector3.BACK, _spin * Rotor.PROP / Allies.WHIRL))
	_far.bomber_bomb.set_instance_transform(0, last.translated_local(_far.bomber_at_bomb) if clock < DITCH else Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -50, 0)))

## 兩架會被打下來的禿鷲：螺旋槳（引擎壞了就慢慢停下來）、引擎聲
func _wreck(dt: float) -> void:
	for p: Flyer in [bombers[0], bombers[1]]:
		var dead := p.wounds.lost.has("eng") or p.wounds.lost.has("hull")
		p.prop.rotation.z += Rotor.PROP * dt * (maxf(0.0, 1.0 - (clock - p.struck)) if dead else 1.0)
	var lead := bombers[0]
	if clock > HEAR and not lead.gone:
		var hurt := not lead.wounds.lost.is_empty()
		Sound.i.engine(lead.node.get_instance_id(), "dive" if clock > 2.0 else "prop", 1.0, 1.25 if hurt else 1.0, lead.at.origin, dt)
	_drop_wings(dt)
	if lead.gone:
		_blaze(dt)
	if bombers[1].gone:
		lost += dt
	if spits[SHOT].gone:
		ours += dt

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
	if clock < ANSWER.x or clock > ANSWER.y or _reply > 0.0 or bombers[0].gone:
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
## real＝這一陣的曳光彈會打中東西（別的只是從旁邊飛過去，不必每幀比對）
func _fire(p: Flyer, to: Vector3, reach: float, close: bool, real := false) -> void:
	var fx: Fx = landing.battle.fx
	_tick += 1
	flashes += 1
	var side := _tick % 2
	var way := (to - p.at.origin).normalized()
	var k := _scale(p.at.origin)
	var barrel: Vector3 = p.at * (CANNON[side] as Vector3)
	_flare(barrel, p, 1.4)
	_streak(barrel, p, _spray(to - barrel) if real else way, reach, 0.2 * k, 30.0, "cannon" if real else "")
	var small: Vector3 = p.at * (BROWNING[randi() % 4] as Vector3)
	fx.dot(small - p.vel * _dt, p.vel, 0.6 * k, Color(1, 0.8, 0.45), 0.07, 1).fade = false
	if close or side == 0:
		_streak(small, p, _spray(to - small) if real else way, reach, 0.11 * k, 34.0, "mg" if real else "")
	if close:
		for i in 2:
			var shell := fx.dot(p.at * (EJECT[(side + i) % 2] as Vector3), p.vel * 0.93 + Vector3(randf_range(-1, 1), randf_range(-3, -1), randf_range(-1, 1)), 0.13 * k, GOLD, 0.9, 2)
			shell.stretch = 1.6
			shell.gravity = -14.0

## 子彈不會每一發都打在同一點
func _spray(way: Vector3) -> Vector3:
	var out := way.normalized()
	var loose: float = SPRAY * sqrt(randf())
	return out.rotated(out.cross(Vector3.UP).normalized().rotated(out, randf() * TAU), loose)

## 瞄飛機的某一點要往哪裡打：子彈飛到的時候它已經飛到前面去了。子彈帶著自己飛機的速度
func _lead(p: Flyer, foe: Flyer, spot: Vector3) -> Vector3:
	var time := 0.0
	var to := Vector3.ZERO
	for k in 4:
		var then := foe.at * spot + foe.vel * time
		if foe.wounds.lost.is_empty():
			then = _home + foe.curve.call(clock + time) + foe.at.basis * spot
		to = then - p.vel * time
		time = p.at.origin.distance_to(to) / REACH
	return to

func _streak(from: Vector3, p: Flyer, way: Vector3, reach: float, size: float, long: float, kind := "") -> void:
	var d := landing.battle.fx.dot(from + way * size * long * 0.5, way * REACH + p.vel, size, Color(1, 0.7, 0.34), reach / REACH, 2) as Particles.Dot
	d.stretch = long
	d.fade = false
	if kind != "":
		_rounds.append({"at": from, "vel": d.vel, "left": d.life, "kind": kind, "by": p})

## 子彈往前飛一格，碰到敵機就打在那個部位上。兩邊都在動，用飛機的座標比
func _shells(dt: float) -> void:
	for r in _rounds.duplicate():
		r.left -= dt
		var was: Vector3 = r.at
		r.at += r.vel * dt
		for p: Flyer in [bombers[0], bombers[1]]:
			if p.gone:
				continue
			var back := p.at.affine_inverse()
			var hit := p.wounds.struck(back * (was + p.vel * dt), back * (r.at as Vector3))
			if not hit.is_empty():
				r.left = 0.0
				_strike(p, hit[0], hit[1], PlaneWounds.DAMAGE[r.kind] * _mercy(p), Gunfire.AUTO if r.kind == "cannon" else Gunfire.MG)
				break
		if r.left <= 0.0:
			_rounds.erase(r)

## 鏡頭等不了太久：排定的時間過了還沒打下來，後面的子彈就重一點
func _mercy(p: Flyer) -> float:
	if p in spits and p != spits[SHOT]:
		return 1.0
	var due: float = {bombers[0]: BURSTS[1].x + 0.5, bombers[1]: LandingFlight.LOST}.get(p, HIT_BY_FLAK)
	return 1.0 if clock < due + LAST_WORD else 4.0

## 打在 key 那個部位的 spot（飛機的座標）：和戰場上打穿裝甲同一個爆閃，部位壞了就起火、斷掉
func _strike(p: Flyer, key: String, spot: Vector3, dmg: float, tier: int) -> void:
	var fx: Fx = landing.battle.fx
	var at := p.at * spot
	flak.flak.seen(at, 5.0, func() -> void: Impact.pierce(fx, at, p.at.basis.y.normalized(), tier, Color(0.3, 0.31, 0.29)))
	if tier == Gunfire.AUTO:
		Sound.i.hit(at, tier)
	if p == bombers[0]: hits += 1
	elif p == bombers[1]: holed += 1
	elif p == spits[SHOT]: pierced += 1
	else: grazed += 1
	if p in spits and dmg >= float(p.wounds.health[key]) and key not in p.wounds.lost and _spared(p, key):
		dmg = float(p.wounds.health[key]) - 1.0
	if p.wounds.hurt(key, dmg):      # 之前就飛在路上的砲彈照樣會再打壞別的地方
		if p.struck == -INF:
			p.struck = clock
		_fail(p, key)

## 噴火的這個部位現在壞掉的話不行，先撐著：長機還沒把帶頭的禿鷲打下來、第五架還沒飛到岬角前面，或是會掉在登陸艇上
func _spared(p: Flyer, key: String) -> bool:
	if p == spits[0] and not bombers[0].wounds.doomed():
		return true
	if p == spits[SHOT] and doomed:
		return clock < HIT_BY_FLAK - 0.5
	var w := PlaneWounds.new({}, {})
	w.lost = p.wounds.lost.duplicate()
	w.lost.append(key)
	var at := p.at
	var vel := p.vel
	for i in 80:                     # 照同一套算法先算它會掉在哪裡
		var now := w.fall(at, vel, 0.1)
		at = now[0]
		vel = now[1]
		if at.origin.y < maxf(0.0, Gfx.height(at.origin.x, at.origin.z)):
			return _nearest_boat(at.origin - Vector3(0, 0, CraftRun.CRUISE * i * 0.1)) < CLEAR
	return true

## 離最近的登陸艇幾公尺
func _nearest_boat(at: Vector3) -> float:
	var near := INF
	for r: Node in [landing.craft] + landing.fleet.runs.map(func(q: CraftRun) -> Node: return q.craft):
		if is_instance_valid(r):
			near = minf(near, Vector2(r.position.x - at.x, r.position.z - at.z).length())
	return near

## 一個部位壞了
func _fail(p: Flyer, key: String) -> void:
	var fx: Fx = landing.battle.fx
	if p.wreck and p.node != p.wreck:
		if p.node:
			p.node.visible = false
		p.node = p.wreck
		p.node.visible = true
		p.node.global_transform = p.at
	match key:
		"wingL", "wingR", "tail":
			var torn := p.parts[key] as Node3D
			p.node.global_transform = p.at
			torn.reparent(self)
			_loose.append([torn, p.vel * 0.8 + p.at.basis.x * (3.0 if key == "wingL" else -3.0 if key == "wingR" else 0.0) + p.at.basis.y * 6.0])
			fx.splinter(p.at * (p.wounds.boxes[key][0] as AABB).get_center(), 10, Color(0.3, 0.31, 0.29), 12.0, 0.6)
			Sound.i.play("xboom", 0.9, 1.0, torn.global_position)
		_:
			fx.flash(_hearth(p), 3.0, 6.0)
			fx.splinter(_hearth(p), 8, Color(0.3, 0.31, 0.29), 12.0, 0.6)
			Sound.i.play("xboom", 0.8, 1.1, p.at.origin)

## 火從哪裡冒：引擎
func _hearth(p: Flyer) -> Vector3:
	return p.at * (NOSE if p in spits else FLAMES)

## 中彈之後：照剩下的機翼、尾翼、引擎算它怎麼掉，掉進海裡為止
func _sink(p: Flyer, dt: float) -> void:
	var fx: Fx = landing.battle.fx
	var now := p.wounds.fall(p.at, p.vel, dt)
	p.at = now[0]
	p.vel = now[1]
	p.up = p.at.basis.y
	if p.wounds.lost.has("eng") or p.wounds.lost.has("hull"):
		_trail(_hearth(p), -p.vel.normalized(), 1.2, dt)
	else:                                    # 油箱在翼根：斷口拖著火
		_trail(p.at * Vector3(1.2 if p.wounds.lost.has("wingL") else -1.2 if p.wounds.lost.has("wingR") else 0.0, 0.1, -0.3 if p.wounds.boxes.has("tail") == false else 0.0), -p.vel.normalized(), 0.9, dt)
	if p in spits and not (p.wounds.lost.has("eng") or p.wounds.lost.has("hull")):
		(p.parts.prop as Node3D).rotation.z += Rotor.PROP * dt
	var ground := Gfx.height(p.at.origin.x, p.at.origin.z)
	if p.at.origin.y > maxf(0.0, ground) + 0.6:
		return
	p.gone = true
	var at := p.at.origin * Vector3(1, 0, 1)
	if p in spits and p != spits[SHOT]:
		crashed.append([Vector3(at.x, maxf(0.0, ground), at.z), _nearest_boat(at)])
	if ground > 0.0:                         # 掉在岸上：炸開、散成各部位，和戰場上的飛機一樣
		at.y = ground + 0.5
		fx.boom(at, 2.6)
		Wreckage.scatter(p.node, fx, p.vel * 0.3)
		p.node.visible = false
		return
	p.node.visible = false                   # 衝進水裡：水柱蓋住它
	NavalBlast.geyser(fx, at, 1.7)
	fx.flash(at + Vector3(0, 1.5, 0), 4.0, 6.0)
	if p == spits[SHOT]:
		ours = 0.0
		sunk = at
		var late := at.distance_to(Sound.i.listener) / 343.0      # 一百多公尺外，照距離衰減就聽不到了；聲音晚到
		Sound.i.play("xboom", 0.4, 0.8, Vector3.INF, late)
		Sound.i.play("spray", 0.3, 0.7, Vector3.INF, late + 0.2)
		return
	Sound.i.boom(at, 1.4)
	Sound.i.play("spray", 0.6, 0.7, at, 0.3)
	if p == bombers[0]:
		down = 0.0
		_grave = at
		landing.battle.rig.shake = maxf(landing.battle.rig.shake, 0.35)
	elif p == bombers[1]:
		lost = 0.0

## 對頭開火：每架只打機頭前面看得到的那一架。最對得準的那架噴火一直打第二架禿鷲，打到它往下掉
func _charge(dt: float) -> void:
	_clash -= dt
	var foe := bombers[1]
	var alive := not foe.wounds.doomed()
	if clock < CHARGE.x or (clock > CHARGE.y and not alive) or _clash > 0.0:
		return
	_clash = RATE * 0.5
	_turn += 1
	var flying := spits.filter(func(p: Flyer) -> bool: return p.up_there())
	if flying.is_empty():
		return
	if alive and (_turn % 4 > 0 or clock > CHARGE.y):
		var best := _nearest(flying, foe)
		var to := _lead(best, foe, AIM_AT[1])
		_fire(best, to, best.at.origin.distance_to(to) * 1.3, false, true)
		Gunfire.sound(best.at.origin, Gunfire.MG)
	elif clock < CHARGE.y:
		var p: Flyer = flying[(_turn / 2) % flying.size()]
		var other: Flyer = null
		for q in ravens:
			if _off(p, q) < (FACING if other == null else _off(p, other)):
				other = q
		if other:
			_fire(p, other.at.origin, p.at.origin.distance_to(other.at.origin) * 1.4, false)
			Gunfire.sound(p.at.origin, Gunfire.MG)
	if clock > CHARGE.y:
		return
	if _turn % 3 == 0:
		var r := ravens[randi() % ravens.size()]
		var at: Flyer = null
		for q: Flyer in flying:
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
func _nearest(who: Array, foe: Flyer) -> Flyer:
	var best: Flyer = who[0]
	for p: Flyer in who:
		if _off(p, foe) < _off(best, foe):
			best = p
	return best

## 噴火長機咬在後面開火：第一陣照著它現在的位置打，前置量不夠，都落在後面；第二陣瞄前面，打到它掉下去
func _hunt(dt: float) -> void:
	_shot -= dt
	var foe := bombers[0]
	if _shot > 0.0 or foe.gone or foe.wounds.doomed() or not BURSTS.any(func(b: Vector2) -> bool: return clock > b.x and clock < b.y):
		return
	_shot = RATE
	var p := spits[0]
	var on: bool = clock > BURSTS[1].x
	var to := _lead(p, foe, AIM_AT[0]) if on else foe.at.origin - foe.vel * 0.12 + Vector3(0, 3.0, 0)
	_fire(p, to, p.at.origin.distance_to(to) * (1.3 if on else 1.8), true, true)
	Gunfire.sound(p.at.origin, Gunfire.MG)
	if _tick % 2 == 0:
		Gunfire.sound(p.at.origin, Gunfire.AUTO)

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
		if not spit.up_there():          # 被打下來了
			continue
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

## 起火的飛機後面拖的火和黑煙
func _trail(at: Vector3, back: Vector3, size: float, dt: float) -> void:
	var fx: Fx = landing.battle.fx
	for i in maxi(1, roundi(dt / 0.022)):
		var d := fx.dot(at + back * randf_range(0.0, 3.0), back * 6.0 + Vector3(randf_range(-1, 1), randf_range(0.2, 1.6), randf_range(-1, 1)), randf_range(1.0, 1.7) * size, Color(0.12, 0.11, 0.1, 0.3), randf_range(1.8, 2.8), 4)
		d.grow = 1.8
		d.drag = 1.5
		fx.fire(at + back * randf_range(0.0, 1.8), 1.3 * size)

## 扯下來的機翼：打著轉飄下去
func _drop_wings(dt: float) -> void:
	for w in _loose.duplicate():
		var wing: Node3D = w[0]
		w[1] = ((w[1] as Vector3) + Vector3.DOWN * G * dt) * exp(-dt * 0.5)
		wing.global_position += w[1] * dt
		wing.rotate_object_local(Vector3(0.3, 0.2, 1.0).normalized(), TORN * dt)
		var ground := Gfx.height(wing.global_position.x, wing.global_position.z)
		if wing.global_position.y < maxf(0.0, ground):
			if ground > 0.0:
				landing.battle.fx.splinter(wing.global_position, 10, Color(0.3, 0.31, 0.29), 7.0, 0.5)
			else:
				Impact.water(landing.battle.fx, wing.global_position, 2.0)
			wing.queue_free()
			_loose.erase(w)

## 掉下去的地方：浮在海面上的油在燒
func _blaze(dt: float) -> void:
	down += dt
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
