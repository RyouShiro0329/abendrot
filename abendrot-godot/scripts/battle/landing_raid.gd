class_name LandingRaid
extends Node3D
## 搶灘過場裡的空戰：兩架渡鴉從懸崖後面飛出來，低空掃射登陸艇；兩架噴火從右邊切進來咬住，帶頭那架渡鴉引擎起火、掉了一邊機翼，栽進海裡，另一架被趕走
## （主人 2026-12-31：「應該要安排一下敵人飛機來攻擊登陸艇　然後被噴火戰鬥機打下來」）。
## 史實：登陸日早上，第 26 戰鬥機聯隊的普里勒和僚機以十幾公尺的高度掃射劍灘一趟；噴火中隊整天在灘頭上空低空巡邏，擊落了好幾架飛過來的德軍轟炸機。出處在 docs/HISTORY_SOURCES.md。
## 只有畫面和聲音，不是場上的單位：不會打到座機，船也不會沉，不算戰果。兩個鏡頭（raid 朝岸上看、chase 朝海上看）連著演，時間、位置都接得上；演完就整組拿掉。
## 飛機照航線飛：機頭順著航跡，壓坡度照向心力算（升力要同時托住重量、把飛機拉過彎，所以機背朝著「加速度＋重力」的方向）。

const SCENES := ["raid", "chase"]
const FOE := "mob_rb"
const BIG := 1.45                # 渡鴉放大：戰場上的模型翼展只有 7.5 公尺（和座機的比例配的），旁邊的噴火是照實際的 11.2 公尺畫，不放大看起來像玩具
const PIVOT := Vector3(0, 1.0, 0)        # 渡鴉的模型原點在肚子底下，繞著機身中間轉才對
const G := 9.8
## 航線：[第幾秒, 在哪裡]。原點是空戰開始時座機那艘船的中心，+z 朝岸上、+x 是看著海的右邊；中間用平滑的曲線接起來。僚機照長機的航線錯開
const RAVEN := [[0.0, Vector3(13, 56, 214)], [0.8, Vector3(11, 41, 156)], [1.6, Vector3(8, 26, 98)], [2.2, Vector3(6, 17, 54)], [2.8, Vector3(3, 15, 8)],
	[3.3, Vector3(-1, 18, -27)], [3.8, Vector3(-9, 22, -53)], [4.3, Vector3(-22, 25, -71)], [4.8, Vector3(-40, 26, -81)], [5.3, Vector3(-60, 25, -83)]]
const MATE := [[0.0, Vector3(34, 64, 236)], [0.8, Vector3(30, 48, 178)], [1.6, Vector3(25, 32, 120)], [2.2, Vector3(21, 22, 76)], [2.8, Vector3(18, 18, 30)],
	[3.3, Vector3(19, 21, -8)], [3.8, Vector3(26, 28, -44)], [4.4, Vector3(44, 38, -84)], [5.0, Vector3(70, 48, -116)], [5.8, Vector3(110, 58, -150)], [6.6, Vector3(156, 66, -182)]]
const LEADER := [[3.0, Vector3(104, 52, -18)], [3.5, Vector3(63, 45, -33)], [4.0, Vector3(27, 37, -47)], [4.4, Vector3(1, 32, -59)], [4.8, Vector3(-19, 30, -71)], [5.2, Vector3(-37, 30, -78)],
	[5.7, Vector3(-60, 34, -78)], [6.2, Vector3(-82, 43, -66)], [6.8, Vector3(-99, 56, -40)], [7.4, Vector3(-105, 68, -2)], [8.0, Vector3(-100, 74, 40)]]
const SECOND := [[3.2, Vector3(128, 62, -4)], [3.8, Vector3(84, 56, -28)], [4.4, Vector3(60, 50, -56)], [5.0, Vector3(66, 52, -90)], [5.8, Vector3(98, 58, -128)], [6.6, Vector3(144, 66, -162)]]
const STRAFE := Vector2(0.75, 2.45)      # 渡鴉從第幾秒掃射到第幾秒
const GAP := 0.13                # 每架幾秒一發：兩門 3.7 公分砲輪流打
const TRACK := [Vector2(74.0, 0.0), Vector2(-14.0, 0.0)]      # 彈著從船前面多遠一路掃到船後面多遠
const WIDE := 2.6                # 彈著左右散多開
const SHELL := 230.0             # 曳光彈每秒幾公尺（畫面上的）
const BURST := Vector2(4.3, 5.1)        # 噴火長機開火的時間
const RATE := 0.05
const HIT := 4.6                # 第一發打中
const FLAME := 4.75              # 引擎起火
const SNAP := 5.15                # 機翼斷掉，從這裡開始往下栽
const DROP := 21.0               # 沒了升力，往下掉多快（公尺／秒平方；比真的快一倍，鏡頭等不了那麼久）
const DRAG := 0.8                # 往前的速度每秒掉幾成
const ANSWER := Vector2(0.9, 3.9)        # 船上的機槍從第幾秒往上打到第幾秒
const ROLL := 4.6                # 少了一邊機翼，每秒翻幾弧度
const HULL_FIRE := 4.0           # 海面上的油燒幾秒

class Flyer:
	var node: Node3D
	var path: Array
	var prop: Node3D
	var foe := false
	var wings := {}              # 渡鴉的左右機翼：掉的時候要拿下來
	var muzzles: Array[Vector3] = []

var landing: Landing
var clock := 0.0                 # 空戰演了幾秒
var down := -1.0                 # 掉進海裡之後幾秒（負的＝還沒）
var splashed := 0                # 打在水裡、船上幾發（測試用）
var struck := 0
var hits := 0                    # 噴火打中幾發
var ravens: Array[Flyer] = []
var spits: Array[Flyer] = []
var prey: CraftRun               # 渡鴉掃射的是哪一艘
var _home := Vector3.INF         # 空戰開始時座機那艘船的中心
var _next := [0.0, 0.0]          # 兩架渡鴉下一發
var _reply := 0.0                # 船上的機槍下一發
var _shot := 0.0                 # 噴火下一發
var _flying: Array[Array] = []   # 還在飛的砲彈：[幾秒後落下, 落點, 打中船]
var _fall := Vector3.ZERO        # 被打掉之後的速度
var _spin := 0.0
var _wing: Node3D                # 斷掉的機翼
var _wing_vel := Vector3.ZERO
var _grave := Vector3.ZERO       # 掉在哪裡
var _smoke := 0.0

func setup(owner: Landing) -> void:
	landing = owner
	visible = false
	for p: Array in [RAVEN, MATE]:
		ravens.append(_raven(p))
	for p: Array in [LEADER, SECOND]:
		spits.append(_spitfire(p))

## 渡鴉的模型從單位檔拆出來：每個部位一個節點，機翼連著底下的機砲莢艙，才掉得下來
func _raven(path: Array) -> Flyer:
	var p := Flyer.new()
	p.path = path
	p.foe = true
	p.node = Node3D.new()
	add_child(p.node)
	var body := Node3D.new()
	body.scale = Vector3.ONE * BIG
	body.position = -PIVOT * BIG
	p.node.add_child(body)
	var unit: Unit = load("res://assets/units/%s.scn" % FOE).instantiate()
	var ident := Gfx.ident_material(Gfx.next_obj(), 1.0)      # 敵人的紅框，和戰場上一樣
	for mi: MeshInstance3D in unit.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Ident" or mi.mesh == null:
			continue
		var piece := MeshInstance3D.new()
		piece.mesh = mi.mesh
		var at := Vector3.ZERO
		var up: Node = mi
		while up != unit:
			at += (up as Node3D).position
			up = up.get_parent()
		piece.position = at
		Gfx.dress(piece, Gfx.surface_material(mi.get_meta("pal", unit.data.pal)), ident)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(piece)
		var key := mi.mesh.resource_path.get_file().get_basename().trim_prefix("rb_")
		if key == "prop":
			p.prop = piece
		elif key.begins_with("wing"):
			p.wings[key.right(1)] = piece
		elif key.begins_with("gun"):
			p.wings["gun" + key.right(1)] = piece
			for m in mi.get_children():
				if m is Node3D and m.name.begins_with("muz"):
					p.muzzles.append(((m as Node3D).position - PIVOT) * BIG)
					break
	unit.free()
	for k in ["L", "R"]:
		(p.wings["gun" + k] as Node3D).reparent(p.wings[k])
	return p

func _spitfire(path: Array) -> Flyer:
	var p := Flyer.new()
	p.path = path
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
	for x: float in [-2.6, 2.6]:         # 兩門 20 公釐機砲
		p.muzzles.append(Vector3(x, -0.3, 1.6))
	return p

## 換鏡頭了
func sight(scene: String) -> void:
	visible = scene in SCENES
	if visible and _home == Vector3.INF:
		_home = landing.craft.position * Vector3(1, 0, 1)
		prey = _target()
		step(0.0)

## 掃射哪一艘：離座機最近的友軍船（玩家坐的不打）
func _target() -> CraftRun:
	var best: CraftRun = null
	for r in landing.fleet.runs:
		if r.state == "in" and not r.has_meta("player") and (best == null or absf(r.x - _home.x) < absf(best.x - _home.x)):
			best = r
	return best

## 這條航線第 t 秒在哪裡（空戰的座標）。每一點的速度取前後兩點的平均，兩點之間用三次曲線接，所以不會忽快忽慢
static func along(path: Array, t: float) -> Vector3:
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

## 第 t 秒的姿勢：機頭順著航跡，機背朝著加速度加重力的方向
static func pose(path: Array, t: float) -> Transform3D:
	const D := 0.12
	var a := along(path, t - D)
	var b := along(path, t)
	var c := along(path, t + D)
	var ahead := (c - a).normalized()
	var lift := (a + c - 2.0 * b) / (D * D) + Vector3.UP * G
	var up := (lift - ahead * lift.dot(ahead)).normalized()
	return Transform3D(Basis(up.cross(ahead), up, ahead), b)

## 鏡頭跟著看哪裡：帶頭那架敵機和咬在後面的噴火中間；掉下去之後看水柱
func focus() -> Vector3:
	if down >= 0.0:
		return _grave + Vector3(0, 7.0, 0)
	return ravens[0].node.global_position.lerp(spits[0].node.global_position, 0.3 * smoothstep(3.9, 4.6, clock) * (1.0 - smoothstep(SNAP, SNAP + 0.5, clock)))

func step(dt: float) -> void:
	if not visible:
		return
	clock += dt
	_spin += Allies.WHIRL * dt
	for i in ravens.size():
		_fly_raven(i, dt)
	for i in spits.size():
		var p := spits[i]
		_put(p, clock)
		p.prop.rotation.z = _spin + i
		if clock > float(p.path[0][0]) - 0.4:
			Sound.i.engine(p.node.get_instance_id(), "prop", 0.9, 1.2, p.node.global_position, dt)
	_strafe(dt)
	_answer(dt)
	_hunt(dt)

func _put(p: Flyer, t: float) -> void:
	var at := pose(p.path, t)
	p.node.global_transform = Transform3D(at.basis, _home + at.origin)

func _fly_raven(i: int, dt: float) -> void:
	var p := ravens[i]
	p.prop.rotation.z += Rotor.PROP * dt * (1.0 if i > 0 or clock < FLAME else maxf(0.0, 1.0 - (clock - FLAME)))      # 引擎中彈，螺旋槳轉不動了
	if i > 0 or clock < SNAP:
		_put(p, clock)
		Sound.i.engine(p.node.get_instance_id(), "dive" if clock < STRAFE.y + 0.4 else "prop", 1.0, 1.0, p.node.global_position, dt)
		if i == 0:
			_burn(dt)
	elif down < 0.0:
		_tumble(p, dt)
	else:
		_blaze(dt)

## 掃射：兩門機砲輪流打，彈著在水面上一路往船走過去；打在船身上的濺火花
func _strafe(dt: float) -> void:
	for i in ravens.size():
		_next[i] -= dt
		if clock < STRAFE.x + i * 0.2 or clock > STRAFE.y + i * 0.15 or _next[i] > 0.0:
			continue
		_next[i] = GAP
		var p := ravens[i]
		var u := (clock - STRAFE.x - i * 0.2) / (STRAFE.y - STRAFE.x)
		var lane := prey.x - _home.x if prey and i == 0 else -7.5 * signf(prey.x - _home.x if prey else 1.0)      # 長機打隔壁那艘，僚機從座機的船邊掃過去
		var at := _home + Vector3(lane + randf_range(-WIDE, WIDE), 0.1, lerpf(TRACK[0].x, TRACK[1].x, u) + randf_range(-2.0, 2.0))
		at.y = maxf(0.1, Gfx.height(at.x, at.z))
		var boat := prey.craft.global_transform.affine_inverse() * at if prey else Vector3.INF
		var on := absf(boat.x) < 3.2 and absf(boat.z) < 9.0
		if on:
			at.y = 2.6
		var from: Vector3 = p.node.global_transform * p.muzzles[int(clock / GAP) % p.muzzles.size()]
		_tracer(from, at, SHELL, 0.32)
		landing.battle.fx.dot(from, Vector3.ZERO, 1.5, Color(1, 0.72, 0.32), 0.06, 1).fade = false
		Gunfire.sound(from, Gunfire.LIGHT)
		_flying.append([from.distance_to(at) / SHELL, at, on])
	for s: Array in _flying.duplicate():
		s[0] -= dt
		if s[0] > 0.0:
			continue
		_flying.erase(s)
		if s[2]:
			struck += 1
			landing.battle.fx.sparks(s[1], 9, Vector3(0, 0.8, -0.5), 9.0)
			Sound.i.hit(s[1], Gunfire.AUTO)
		elif s[1].y > 0.2:               # 還沒到水邊：打在沙灘上
			landing.battle.fx.dust(s[1], 5, 0.9)
		else:
			Impact.water(landing.battle.fx, s[1], 1.15)
		splashed += 1

## 每艘登陸艇後面的兩挺機槍對著帶頭那架往上打（沒打中：飛得太低太快）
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
	var foe := ravens[randi() % ravens.size()].node.global_position
	var at := foe + Vector3(randf_range(-7, 7), randf_range(-4, 7), randf_range(-7, 7))
	_tracer(from, from + (at - from).normalized() * minf(from.distance_to(at) * 1.3, 190.0), 260.0, 0.15)
	landing.battle.fx.dot(from, Vector3.ZERO, 0.45, Color(1, 0.7, 0.3), 0.05, 1).fade = false
	Sound.i.gatling(from, false)

func _tracer(from: Vector3, to: Vector3, speed: float, size: float) -> void:
	var d := landing.battle.fx.dot(from, (to - from).normalized() * speed, size, Color(1, 0.66, 0.3), from.distance_to(to) / speed, 2) as Particles.Dot
	d.stretch = 5.0
	d.fade = false

## 噴火咬在後面開火：曳光彈打進渡鴉，先冒火花、再起火
func _hunt(dt: float) -> void:
	_shot -= dt
	if clock < BURST.x or clock > BURST.y or _shot > 0.0:
		return
	_shot = RATE
	var p := spits[0]
	var foe := ravens[0].node.global_position
	for m in p.muzzles:
		var from: Vector3 = p.node.global_transform * m
		_tracer(from, foe + Vector3(randf_range(-1.6, 1.6), randf_range(-1.0, 1.0), randf_range(-1.6, 1.6)) + (foe - from).normalized() * 14.0, 330.0, 0.3)
		landing.battle.fx.dot(from, Vector3.ZERO, 0.8, Color(1, 0.8, 0.45), 0.05, 1).fade = false
	Gunfire.sound(p.node.global_position, Gunfire.MG)
	if clock > HIT:
		hits += 1
		landing.battle.fx.sparks(foe + Vector3(randf_range(-1.5, 1.5), randf_range(-0.5, 0.8), randf_range(-1.5, 1.5)), 5, Vector3.UP, 8.0)
		if hits % 3 == 1:
			Sound.i.hit(foe, Gunfire.AUTO)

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
		_fall = (along(p.path, SNAP) - along(p.path, SNAP - 0.1)) / 0.1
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
