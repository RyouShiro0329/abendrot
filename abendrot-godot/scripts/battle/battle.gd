extends Node
## 戰場：把畫面、地圖、鏡頭、操作、特效、單位、戰鬥規則組起來。各部分的做法在各自的檔案裡。
## 目前能做的：在等級一戰區走動（有擋路）、用主砲和機砲打敵方單位與場景物件。敵人還不會動、不會還手（階段 5）。

const MAP := "l1n"

var view := PixelView.new()
var rig := CameraRig.new()
var controls := TouchControls.new()
var fx := Fx.new()
var map := GameMap.new()
var combat := Combat.new()
var shots := Shots.new()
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
		for f: Dictionary in map.foes:
			combat.units.append(spawn(int(f.id), f.x, f.z, f.yaw))

	rig.view = view
	rig.target = player
	rig.orbit = DevArgs.number("orbit", dz.yaw)
	rig.zoom = DevArgs.number("zoom", 1.0)
	add_child(rig)
	controls.looked.connect(rig.look)

	combat.fx = fx
	combat.map = map
	combat.player = player
	combat.noted.connect(func(at: Vector3, text: String, _style: String): print("［戰場］", text, " @ ", at.round()))
	combat.shaken.connect(func(v: float): rig.shake = maxf(rig.shake, v))
	add_child(combat)
	shots.combat = combat
	shots.fx = fx
	shots.world = view.world
	add_child(shots)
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
	dev_walk = DevArgs.number("walk", 5.5) if DevArgs.has("walk") else 0.0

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

## 開發用：--walk[=速度] 自動往前走；--fire 每秒開一砲、--gat 機砲連射；--shot=檔名 跑 --frames 幀後截圖結束
func _dev() -> void:
	_frames += 1
	if DevArgs.has("fire") and _frames % 50 == 10:
		pilot._pulse("can")
	if DevArgs.has("gat"):
		controls.force_hold = true
	if DevArgs.has("shot") and _frames == int(DevArgs.number("frames", 90)):
		print("［戰場］座機位置 ", player.pos.snapped(Vector3.ONE * 0.1), " 主砲彈 ", pilot.slots[0].ammo, " 機砲彈 ", pilot.slots[1].ammo)
		view.save_shot(DevArgs.text("shot"))
		get_tree().quit()
