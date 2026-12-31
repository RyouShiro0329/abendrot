class_name LandingRaid
extends Node3D
## 搶灘過場裡的空戰：五架噴火對五架渡鴉，鏡頭抬起來的時候已經在船隊上空纏鬥，沒有人進場、退場（主人 2026-12-31：「我希望空中纏鬥可以是五台vs五台　最後戰機進場也不需要　就讓他們各自在空中纏鬥就好了」）。
## 其中一架渡鴉被咬著往下俯衝，從登陸艇頭上掃射過去，被後面那架噴火打掉引擎、斷了一邊機翼，栽進海裡（同一天稍早：「應該要安排一下敵人飛機來攻擊登陸艇　然後被噴火戰鬥機打下來」）；另外四對各打各的，一直打到交還操作。
## 史實：登陸日早上，第 26 戰鬥機聯隊的普里勒和僚機以十幾公尺的高度掃射劍灘一趟；噴火中隊整天在灘頭上空低空巡邏，擊落了好幾架飛過來的德軍轟炸機。出處在 docs/HISTORY_SOURCES.md。
## 只有畫面和聲音，不是場上的單位：不會打到座機，船也不會沉，不算戰果。
## 飛機照航線飛：機頭順著航跡，壓坡度照向心力算（升力要同時托住重量、把飛機拉過彎，所以機背朝著「加速度＋重力」的方向）。
## 衝到鏡頭前面的那一對用完整模型，每個部位一個節點；一百公尺外的四對用減過面的（tools/bake_far_planes.gd），同一種一次畫完。

const SHOWN := ["raid", "chase", "battery", "well", "shore", "bow", "walk", "follow", "hand"]      # 哪些鏡頭裡有飛機。戰艦近景沒有：戰艦是縮小的，旁邊不能有照實際大小畫的東西
const FOE := "mob_rb"
const BIG := 1.45                # 渡鴉放大：戰場上的模型翼展只有 7.5 公尺（和座機的比例配的），旁邊的噴火是照實際的 11.2 公尺畫，不放大看起來像玩具
const PIVOT := Vector3(0, 1.0, 0)        # 渡鴉的模型原點在肚子底下，繞著機身中間轉才對
const G := 9.8
## 低空那一對的航線：[第幾秒, 在哪裡]。0 秒＝鏡頭抬起來的那一刻，原點是那時座機那艘船的中心，+z 朝岸上、+x 是看著海的右邊；中間用平滑的曲線接起來。
## 渡鴉飛這一條，斷翼之後就往下掉；噴火晚 LAG 秒跟著飛同一條，打完順著拉起來回到海上
const ROUTE := [[-4.0, Vector3(-10, 84, -447)], [-2.0, Vector3(-40, 85, -331)], [-1.0, Vector3(-46, 85, -272)], [0.0, Vector3(-36, 84, -214)], [1.0, Vector3(-14, 80, -160)], [1.8, Vector3(16, 73, -123)], [2.6, Vector3(34, 61, -82)],
	[3.3, Vector3(26, 47, -43)], [4.0, Vector3(-2, 33, -12)], [4.65, Vector3(-32, 20, 19)], [5.2, Vector3(-58, 15, 43)], [5.7, Vector3(-90, 17, 56)], [6.2, Vector3(-123, 22, 61)], [6.8, Vector3(-162, 31, 55)],
	[7.6, Vector3(-206, 46, 26)], [8.6, Vector3(-236, 64, -26)], [9.8, Vector3(-232, 78, -96)], [11.0, Vector3(-186, 84, -150)], [12.2, Vector3(-120, 86, -180)]]
const LAG := 0.62
const HIGHER := Vector3(0, 2.0, 0)       # 噴火比渡鴉的航線高一點，不會吃到它的尾流
const REJOIN := 12.0             # 打完那一架，從這一秒開始在船隊上空盤旋（這時鏡頭看著岸上）
const ORBIT := [Vector3(0, 60, -96), Vector3(52, 4, 0), Vector3(0, 6, 40), 1.1, 0.0, 1]
## 另外四對在上空繞著打：[噴火咬渡鴉還是反過來, 前後差幾秒, 航線]。航線＝[中心, 橫的半軸, 直的半軸, 每秒轉幾弧度, 從哪裡開始, 1 繞圈／2 八字]
const DUELS := [
	[true, 0.80, [Vector3(-90, 70, -130), Vector3(46, 8, 6), Vector3(4, 18, 40), 1.18, 3.4, 1]],
	[false, 0.85, [Vector3(89, 79, -127), Vector3(44, -10, 8), Vector3(-6, 18, -42), 1.20, 4.81, 1]],
	[true, 0.95, [Vector3(0, 133, -158), Vector3(54, 6, 0), Vector3(0, -14, 42), 1.06, 3.48, 1]],
	[false, 0.80, [Vector3(21, 52, -258), Vector3(96, 0, 0), Vector3(0, 9, 33), 0.60, 1.21, 2]],
]
const TURNS := [2.3, 0.8]        # 那四對：每隔幾秒咬上一次、每次打幾秒
const STRAFE := Vector2(3.2, 4.75)        # 渡鴉從第幾秒掃射到第幾秒
const GAP := 0.13                # 渡鴉幾秒一發：兩門 3.7 公分砲輪流打
const TRACK := Vector2(-72.0, 30.0)      # 彈著從船後面多遠一路掃到船前面多遠
const WIDE := 2.6                # 彈著左右散多開
const SHELL := 230.0             # 渡鴉的曳光彈每秒幾公尺（畫面上的）
const BURSTS := [Vector2(2.7, 3.3), Vector2(4.2, 5.55)]        # 低空那架噴火開火的時間：第一次沒打中，第二次打下來
const RATE := 0.05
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
	var at := Transform3D()      # 現在的位置與姿勢
	var vel := Vector3.ZERO
	var foe := false
	var muzzles: Array[Vector3] = []
	var node: Node3D             # 只有低空那一對有自己的節點，其他的合起來畫
	var prop: Node3D
	var wings := {}              # 渡鴉的左右機翼：掉的時候要拿下來

var landing: Landing
var clock := 0.0                 # 空戰演了幾秒（鏡頭抬起來是 0，在那之前就已經在打了）
var down := -1.0                 # 掉進海裡之後幾秒（負的＝還沒）
var splashed := 0                # 打在水裡、船上幾發（測試用）
var struck := 0
var hits := 0                    # 噴火打中幾發
var flashes := 0                 # 噴火的槍口閃了幾次
var ravens: Array[Flyer] = []    # 第一架是低空那一對的
var spits: Array[Flyer] = []
var prey: CraftRun               # 渡鴉掃射的是哪一艘
var _home := Vector3.INF         # 0 秒時座機那艘船的中心
var _on := false
var _next := 0.0                 # 渡鴉下一發
var _reply := 0.0                # 船上的機槍下一發
var _shot := 0.0                 # 低空那架噴火下一發
var _volley: Array[float] = [0.0, 0.0, 0.0, 0.0]      # 另外四對，追的那一架下一發
var _tick := 0
var _dt := 0.0                   # 這一幀多長：粒子第一次畫出來就已經走了一幀，跟著飛機的要從一幀之前的地方出發
var _flying: Array[Array] = []   # 還在飛的砲彈：[幾秒後落下, 落點, 打中船]
var _fall := Vector3.ZERO        # 被打掉之後的速度
var _spin := 0.0
var _wing: Node3D                # 斷掉的機翼
var _wing_vel := Vector3.ZERO
var _grave := Vector3.ZERO       # 掉在哪裡
var _smoke := 0.0
var _far := {}                   # 遠的那四對：哪一種零件 → 一次畫完的那一份

func setup(owner: Landing) -> void:
	landing = owner
	visible = false
	ravens.append(_raven(LandingRaid.along.bind(ROUTE)))
	spits.append(_spitfire(func(t: float) -> Vector3: return LandingRaid.along(t - LAG, ROUTE) + HIGHER))
	for d: Array in DUELS:
		var pair: Array[Flyer] = []
		for behind: float in [0.0, d[1]]:
			var p := Flyer.new()
			p.curve = func(t: float) -> Vector3: return LandingRaid.ring(t - behind, d[2])
			pair.append(p)
		var hunted: Flyer = pair[0]
		var hunter: Flyer = pair[1]
		var raven := hunted if d[0] else hunter
		var spit := hunter if d[0] else hunted
		raven.foe = true
		raven.muzzles = ravens[0].muzzles
		ravens.append(raven)
		spits.append(spit)
	var skin := ShaderMaterial.new()
	skin.shader = Gfx.UNIT_SHADER
	var ident := Gfx.ident_material(Gfx.next_obj(), 0.0)
	var red := Gfx.ident_material(Gfx.next_obj(), 1.0)      # 敵人的紅框，和戰場上一樣
	var whirl := Allies.whirling("spitfire")
	var unit: Unit = load("res://assets/units/%s.scn" % FOE).instantiate()
	var paint := Gfx.surface_material(unit.data.pal)
	var blades: Array = LandingRaid.pieces(unit).filter(func(p: Array) -> bool: return p[0] == "prop")[0]
	unit.free()
	_far = {"spit": LandingArmada.crowd(self, load("res://assets/allies/spitfire_far.res"), skin, ident), "hub": LandingArmada.crowd(self, whirl[0], skin, ident), "disc": LandingArmada.crowd(self, whirl[1], null, null),
		"raven": LandingArmada.crowd(self, load("res://assets/models/rb_far.res"), paint, red), "prop": LandingArmada.crowd(self, blades[1], paint, red), "nose": blades[2]}
	for k: String in _far:
		if _far[k] is MultiMesh:
			(_far[k] as MultiMesh).instance_count = DUELS.size()

## 渡鴉的模型拆成一件一件：[部位, 網格, 在機身上的位置, 原本的節點]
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
		out.append([mi.mesh.resource_path.get_file().get_basename().trim_prefix("rb_"), mi.mesh, at, mi])
	return out

## 低空那一架渡鴉：每個部位一個節點，機翼連著底下的機砲莢艙，才掉得下來
func _raven(curve: Callable) -> Flyer:
	var p := Flyer.new()
	p.curve = curve
	p.foe = true
	p.node = Node3D.new()
	add_child(p.node)
	var body := Node3D.new()
	body.scale = Vector3.ONE * BIG
	body.position = -PIVOT * BIG
	p.node.add_child(body)
	var unit: Unit = load("res://assets/units/%s.scn" % FOE).instantiate()
	var ident := Gfx.ident_material(Gfx.next_obj(), 1.0)
	for q: Array in LandingRaid.pieces(unit):
		var key: String = q[0]
		var piece := MeshInstance3D.new()
		piece.mesh = q[1]
		piece.position = q[2]
		Gfx.dress(piece, Gfx.surface_material((q[3] as Node).get_meta("pal", unit.data.pal)), ident)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(piece)
		if key == "prop":
			p.prop = piece
		elif key.begins_with("wing"):
			p.wings[key.right(1)] = piece
		elif key.begins_with("gun"):
			p.wings["gun" + key.right(1)] = piece
			for m in (q[3] as Node).get_children():
				if m is Node3D and m.name.begins_with("muz"):
					p.muzzles.append(((m as Node3D).position + Vector3(q[2]) - PIVOT) * BIG)
					break
	unit.free()
	for k in ["L", "R"]:
		(p.wings["gun" + k] as Node3D).reparent(p.wings[k])
	return p

func _spitfire(curve: Callable) -> Flyer:
	var p := Flyer.new()
	p.curve = curve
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

## 座機開機的時候就開始算（那時鏡頭還沒抬起來，先聽到引擎聲）。lead＝幾秒後鏡頭抬起來
func begin(lead: float) -> void:
	_on = true
	clock = -lead
	_home = landing.craft.position * Vector3(1, 0, 1) + Vector3(0, 0, CraftRun.CRUISE * lead)
	prey = landing.fire.victim
	step(0.0)

## 換鏡頭了
func sight(scene: String) -> void:
	visible = _on and scene in SHOWN

## 照幾個點排出來的航線，第 t 秒在哪裡。每一點的速度取前後兩點的平均，兩點之間用三次曲線接，所以不會忽快忽慢
static func along(t: float, path: Array) -> Vector3:
	var n := path.size()
	var slope := func(k: int) -> Vector3:
		var a: Array = path[maxi(k - 1, 0)]
		var b: Array = path[mini(k + 1, n - 1)]
		return (b[1] - a[1]) / (b[0] - a[0])
	for end: int in [0, n - 1]:          # 還沒開始、已經飛完：照那一頭的速度直直飛
		if (t - path[end][0]) * (1.0 if end > 0 else -1.0) >= 0.0:
			return path[end][1] + slope.call(end) * (t - path[end][0])
	var i := 0
	while t > path[i + 1][0]:
		i += 1
	var span: float = path[i + 1][0] - path[i][0]
	var u: float = (t - path[i][0]) / span
	var from: Vector3 = path[i][1]
	var to: Vector3 = path[i + 1][1]
	return from * (2.0 * u ** 3 - 3.0 * u * u + 1.0) + slope.call(i) * span * (u ** 3 - 2.0 * u * u + u) + to * (3.0 * u * u - 2.0 * u ** 3) + slope.call(i + 1) * span * (u ** 3 - u * u)

## 繞圈、八字的航線（DUELS、ORBIT 裡的那六個數字）
static func ring(t: float, q: Array) -> Vector3:
	var a: float = t * q[3] + q[4]
	return q[0] + q[1] * cos(a) + q[2] * sin(a * q[5])

## 第 t 秒的姿勢：機頭順著航跡，機背朝著加速度加重力的方向
static func pose(curve: Callable, t: float) -> Transform3D:
	const D := 0.12
	var a: Vector3 = curve.call(t - D)
	var b: Vector3 = curve.call(t)
	var c: Vector3 = curve.call(t + D)
	var ahead := (c - a).normalized()
	var lift := (a + c - 2.0 * b) / (D * D) + Vector3.UP * G
	var up := (lift - ahead * lift.dot(ahead)).normalized()
	return Transform3D(Basis(up.cross(ahead), up, ahead), b)

## 鏡頭看哪裡：先看整片空戰，再跟著往下俯衝的那一對；掉下去之後看水柱
func focus() -> Vector3:
	if down >= 0.0:
		return _grave + Vector3(0, 7.0, 0)
	var chase := ravens[0].at.origin.lerp(spits[0].at.origin, 0.3 * (1.0 - smoothstep(SNAP - 0.4, SNAP + 0.3, clock)))
	chase += ravens[0].vel * AHEAD
	chase.y -= 5.0 * smoothstep(3.0, 4.2, clock) * (1.0 - smoothstep(SNAP - 0.4, SNAP + 0.3, clock))      # 往下帶一點，看得到彈著往船上掃
	return (_home + Vector3(0, 66, -150)).lerp(chase, smoothstep(0.8, 2.6, clock))

func step(dt: float) -> void:
	if not _on:
		return
	clock += dt
	_dt = dt
	_spin += Allies.WHIRL * dt
	if clock > REJOIN and clock - dt <= REJOIN:
		spits[0].curve = LandingRaid.ring.bind(ORBIT)
	_fly_raven(dt)
	for p: Flyer in spits + ravens.slice(1):
		_put(p, clock)
	spits[0].prop.rotation.z = _spin
	_crowd()
	if clock < REJOIN:                   # 之後在幾百公尺外打，蓋過去了
		for i in 3:                      # 只有最近的幾架聽得清楚
			Sound.i.engine(spits[i].get_instance_id(), "prop", 0.9, [1.2, 1.1, 0.95][i], spits[i].at.origin, dt)
	_strafe(dt)
	_answer(dt)
	_hunt(dt)
	_duel(dt)

func _put(p: Flyer, t: float) -> void:
	var at := pose(p.curve, t)
	p.at = Transform3D(at.basis, _home + at.origin)
	p.vel = (p.curve.call(t + 0.05) - p.curve.call(t - 0.05)) / 0.1
	if p.node:
		p.node.global_transform = p.at

## 遠的那四對：每架一個位置，同一種一次畫完
func _crowd() -> void:
	var nose := Allies.place("spitfire", "prop")
	var body := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * BIG), -PIVOT * BIG)
	for i in DUELS.size():
		var spit := spits[i + 1].at
		_far.spit.set_instance_transform(i, spit)
		_far.hub.set_instance_transform(i, spit.translated_local(nose))
		_far.disc.set_instance_transform(i, spit.translated_local(nose).rotated_local(Vector3.BACK, _spin + i))
		var raven := ravens[i + 1].at * body
		_far.raven.set_instance_transform(i, raven)
		_far.prop.set_instance_transform(i, raven.translated_local(_far.nose).rotated_local(Vector3.BACK, _spin * Rotor.PROP / Allies.WHIRL + i))

func _fly_raven(dt: float) -> void:
	var p := ravens[0]
	p.prop.rotation.z += Rotor.PROP * dt * (1.0 if clock < FLAME else maxf(0.0, 1.0 - (clock - FLAME)))      # 引擎中彈，螺旋槳轉不動了
	if clock < SNAP:
		_put(p, clock)
		Sound.i.engine(p.node.get_instance_id(), "dive" if clock > 2.0 else "prop", 1.0, 1.0, p.at.origin, dt)
		_burn(dt)
	elif down < 0.0:
		_tumble(p, dt)
		p.at = p.node.global_transform
		p.vel = _fall
	else:
		_blaze(dt)

## 掃射：兩門機砲輪流打，彈著在水面上一路往船走過去；打在船身上的濺火花
func _strafe(dt: float) -> void:
	_next -= dt
	if clock > STRAFE.x and clock < STRAFE.y and _next <= 0.0:
		_next = GAP
		_tick += 1
		var p := ravens[0]
		var boat := prey.craft.global_transform if prey else landing.craft.global_transform.translated(Vector3(-14, 0, 0))
		var at := boat.origin + Vector3(randf_range(-WIDE, WIDE), 0, lerpf(TRACK.x, TRACK.y, (clock - STRAFE.x) / (STRAFE.y - STRAFE.x)) + randf_range(-2.0, 2.0))
		at.y = 0.1
		var off := boat.affine_inverse() * at
		var on := prey != null and absf(off.x) < 3.2 and absf(off.z) < 9.0
		if on:
			at.y = 2.6
		var from := p.at * p.muzzles[_tick % p.muzzles.size()]
		_flare(from, p, 1.7)
		_tracer(from, at, SHELL, 0.3)
		Gunfire.sound(from, Gunfire.LIGHT)
		_flying.append([from.distance_to(at) / SHELL, at, on])
	for s: Array in _flying.duplicate():
		s[0] -= dt
		if s[0] > 0.0:
			continue
		_flying.erase(s)
		if s[2]:
			struck += 1
			landing.battle.fx.sparks(s[1], 9, Vector3(0, 0.8, 0.5), 9.0)
			Sound.i.hit(s[1], Gunfire.AUTO)
		else:
			Impact.water(landing.battle.fx, s[1], 1.15)
		splashed += 1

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
	var at := ravens[0].at.origin + Vector3(randf_range(-7, 7), randf_range(-4, 7), randf_range(-7, 7))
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

## 低空那架噴火咬在後面開火：先一陣沒打中，第二陣打進渡鴉，先冒火花、再起火
func _hunt(dt: float) -> void:
	_shot -= dt
	if _shot > 0.0 or not BURSTS.any(func(b: Vector2) -> bool: return clock > b.x and clock < b.y):
		return
	_shot = RATE
	var p := spits[0]
	var foe := ravens[0].at.origin
	var on := clock > HIT
	var off := Vector3(randf_range(-1.6, 1.6), randf_range(-1.0, 1.0), randf_range(-1.6, 1.6)) if on else Vector3(randf_range(-4, 4), randf_range(2, 6), randf_range(-4, 4))
	_fire(p, foe + ravens[0].vel * p.at.origin.distance_to(foe) / (REACH + 70.0) + off, p.at.origin.distance_to(foe) * (1.1 if on else 1.8), true)
	Gunfire.sound(p.at.origin, Gunfire.MG)
	if _tick % 2 == 0:
		Gunfire.sound(p.at.origin, Gunfire.AUTO)
	if on and down < 0.0:
		hits += 1
		var spot := ravens[0].at * Vector3(randf_range(-2.6, 2.6), randf_range(-0.4, 0.7), randf_range(-1.5, 2.0))
		landing.battle.fx.dot(spot - ravens[0].vel * dt, ravens[0].vel, randf_range(0.8, 1.5) * _scale(spot), Color(1, 0.75, 0.35), 0.07, 1).fade = false
		landing.battle.fx.sparks(spot, 6, ravens[0].vel.normalized() * 0.4 + Vector3.UP * 0.6, 12.0)
		landing.battle.fx.splinter(spot, 2, Color(0.3, 0.31, 0.29), 7.0, 0.3)
		if hits % 3 == 1:
			Sound.i.hit(foe, Gunfire.AUTO)

## 另外四對：追的那一架每隔幾秒打一陣，前面那架一直拉彎，打不到
func _duel(dt: float) -> void:
	if not visible:
		return
	for i in DUELS.size():
		_volley[i] -= dt
		if _volley[i] > 0.0 or fposmod(clock + i * 0.9, TURNS[0]) > TURNS[1]:
			continue
		var hunter: Flyer = spits[i + 1] if DUELS[i][0] else ravens[i + 1]
		var hunted: Flyer = ravens[i + 1] if DUELS[i][0] else spits[i + 1]
		var way := hunter.at.basis.z.slerp((hunted.at.origin - hunter.at.origin).normalized(), 0.35)      # 機槍跟著機頭，前置量不夠，都從後面過去
		var to := hunter.at.origin + way * 100.0
		if hunter.foe:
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
	var at: Vector3 = ravens[0].node.global_transform * Vector3(0, 0.2, 1.6)
	if clock - dt < FLAME:
		fx.flash(at, 2.6, 5.0)
		Sound.i.play("xboom", 0.7, 1.2, at)
	_smoke -= dt
	while _smoke <= 0.0:
		_smoke += 0.022
		var back := -ravens[0].node.global_basis.z
		var d := fx.dot(at + back * randf_range(0.0, 3.0), back * 6.0 + Vector3(randf_range(-1, 1), randf_range(0.2, 1.6), randf_range(-1, 1)), randf_range(1.0, 1.7), Color(0.12, 0.11, 0.1, 0.3), randf_range(1.8, 2.8), 4)
		d.grow = 1.8
		d.drag = 1.5
		fx.fire(at + back * randf_range(0.0, 1.8), 1.3)

## 掉了一邊機翼：剩下那邊的升力把飛機掀翻，機頭越栽越低。機翼自己打著轉落下
func _tumble(p: Flyer, dt: float) -> void:
	if _wing == null:
		_fall = (along(SNAP, ROUTE) - along(SNAP - 0.1, ROUTE)) / 0.1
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
