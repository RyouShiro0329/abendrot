extends Node
## 戰場：把畫面、地圖、鏡頭、操作、特效、單位、戰鬥規則組起來。各部分的做法在各自的檔案裡。
## 目前能做的：在等級一戰區走動（有擋路）、用主砲和機砲打敵方單位與場景物件；敵方的工事與載具會發現座機、開火、移動。

const MAP := "l1n"

var view := PixelView.new()
var rig := CameraRig.new()
var controls := TouchControls.new()
var fx := Fx.new()
var map := GameMap.new()
var combat := Combat.new()
var shots := Shots.new()
var rockets := Rockets.new()
var ai := EnemyAI.new()
var theater := Theater.new()
var beach := BeachFire.new()
var hud := Hud.new()
var pilot := PlayerControl.new()
var player: Unit
var dev_walk := 0.0              # 開發用：自動往鏡頭方向走的速度
var _frames := 0
var _body_tick := 0.0

func _ready() -> void:
	add_child(view)
	add_child(controls)
	view.add_sun()
	view.world.add_child(map)
	map.build(MAP)
	view.world.add_child(fx)

	var dz := map.drop_zone(int(DevArgs.number("dz", 0)))
	if DevArgs.has("at"):              # 開發用：--at=x,z 直接從指定位置出發
		var xz := DevArgs.text("at").split(",")
		dz.x = float(xz[0])
		dz.z = float(xz[1])
	player = spawn("player", dz.x, dz.z, dz.yaw)
	if not DevArgs.has("nofoes"):
		ai.map = map
		if DevArgs.has("seed"):
			seed(int(DevArgs.number("seed")))
		for f: Dictionary in map.roster():
			var u := UnitCatalog.make(int(f.id))
			view.world.add_child(u)
			var x: float = f.x
			var z: float = f.z
			if not f.placed:               # 沒指定位置的小隊：從基準點依序排開（輕型排成方陣，其他排成斜線）
				var j: int = f.slot
				if u.data.get("fod", false) or "zdn".contains(u.kind) and u.kind != "":
					x += (j % 4) * 2.4
					z += (j >> 2) * 2.4
				else:
					x -= j * 7.0
					z -= j * 5.0
			var yaw: float = f.yaw
			if is_nan(yaw):
				yaw = -PI / 2.0 if u.kind == "a" or u.kind == "g" or u.kind == "k" else 0.0
			u.place(x, z, yaw)
			u.stepped.connect(_on_step.bind(u))
			combat.units.append(u)
			ai.enlist(u, f)

	rig.view = view
	rig.target = player
	rig.orbit = DevArgs.number("orbit", dz.yaw)
	rig.zoom = DevArgs.number("zoom", 1.0)
	add_child(rig)
	controls.looked.connect(rig.look)

	combat.fx = fx
	combat.map = map
	combat.player = player
	if DevArgs.has("log"):             # 開發用：把戰場訊息也印到主控台
		combat.noted.connect(func(at: Vector3, text: String, _style: String): print("［戰場］", text, " @ ", at.round()))
		combat.announced.connect(func(text: String): print("［橫幅］", text))
	combat.shaken.connect(func(v: float): rig.shake = maxf(rig.shake, v))
	add_child(combat)
	shots.combat = combat
	shots.fx = fx
	shots.world = view.world
	add_child(shots)
	rockets.combat = combat
	rockets.fx = fx
	rockets.world = view.world
	add_child(rockets)
	ai.combat = combat
	ai.shots = shots
	ai.rockets = rockets
	ai.fx = fx
	ai.map = map
	ai.world = view.world
	ai.grace = DevArgs.number("grace", 3.0)
	ai.process_priority = -10          # 先決定行動，單位再更新姿勢
	combat.ai = ai
	add_child(ai)
	combat.killed.connect(_on_killed)
	theater.combat = combat
	theater.ai = ai
	theater.rockets = rockets
	add_child(theater)
	beach.combat = combat
	beach.ai = ai
	beach.shots = shots
	beach.rockets = rockets
	beach.fx = fx
	add_child(beach)
	pilot.battle = self
	pilot.unit = player
	pilot.controls = controls
	pilot.rig = rig
	pilot.shots = shots
	pilot.fx = fx
	pilot.map = map
	pilot.combat = combat
	add_child(pilot)
	pilot.setup()
	hud.view = view
	hud.controls = controls
	hud.pilot = pilot
	hud.combat = combat
	hud.rig = rig
	hud.map = map
	add_child(hud)
	controls.button_up.connect(func(name: String, inside: bool):
		if name == "again" and inside:
			get_tree().reload_current_scene())
	dev_walk = DevArgs.number("walk", 5.5) if DevArgs.has("walk") else 0.0

func _on_killed(u: Unit, _ammo: bool) -> void:
	if u == player and DevArgs.has("log"):
		print("［戰場］座機被擊毀")

## 產生一台單位並放到地圖上。which 是單位序號或檔名
func spawn(which: Variant, x: float, z: float, facing: float) -> Unit:
	var u := UnitCatalog.make(which)
	view.world.add_child(u)
	u.place(x, z, facing)
	u.stepped.connect(_on_step.bind(u))
	return u

func _on_step(at: Vector3, foot_yaw: float, u: Unit) -> void:
	fx.dust(at, 4 if u.is_player else 6, 0.55 if u.is_player else 0.8)
	fx.footprint(at, foot_yaw, u.is_player)
	if u.is_player:
		rig.shake = maxf(rig.shake, 0.035)

func _process(dt: float) -> void:
	if map.grass:
		map.grass.follow(player.pos)
	_body_tick -= dt
	if _body_tick <= 0.0:              # 陸續幫座機附近的場景物件建好命中外形
		_body_tick = 0.1
		map.ensure_bodies(player.pos.x, player.pos.z)
	_dev()

## 開發用：--walk[=速度] 自動往前走；--fire 每秒開一砲、--gat 機砲連射；--report 當成座標一直被回報（測砲擊）；--log 把戰場訊息印到主控台；--shot=檔名 跑 --frames 幀後截圖結束
func _dev() -> void:
	_frames += 1
	if DevArgs.has("fire") and _frames % 50 == 10:
		pilot._pulse("can")
	if DevArgs.has("report"):
		ai.force_report()
	if DevArgs.has("gat"):
		controls.set_held("gatling", true)
	if DevArgs.has("shot") and _frames == int(DevArgs.number("frames", 90)):
		var hp := []
		for k in player.parts:
			var pt: Part = player.parts[k]
			hp.append("%s %d/%d" % [k, roundi(pt.hp), roundi(pt.max_hp)])
		var fighting := 0
		for sq in ai.squads:
			if sq.fighting:
				fighting += 1
		print("［戰場］座機位置 ", player.pos.snapped(Vector3.ONE * 0.1), " 主砲彈 ", pilot.slots[0].ammo, " 機砲彈 ", pilot.slots[1].ammo, " 交戰小隊 ", fighting, " 剩餘敵方 ", combat.units.size(), " 座機 ", "存活" if player.alive else "擊毀", " ", ", ".join(hp))
		view.save_shot(DevArgs.text("shot"))
		get_tree().quit()
