extends Node
## 戰場：把畫面、地圖、鏡頭、操作、特效、單位組起來。各部分的做法在各自的檔案裡。
## 目前能做的：在等級一戰區走動、看敵方單位的開場佈置。碰撞、戰鬥、敵人行為在之後的階段。

const MAP := "l1n"

var view := PixelView.new()
var rig := CameraRig.new()
var controls := TouchControls.new()
var fx := Fx.new()
var map := GameMap.new()
var player: Unit
var _frames := 0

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
			spawn(int(f.id), f.x, f.z, f.yaw)

	rig.view = view
	rig.target = player
	rig.orbit = DevArgs.number("orbit", dz.yaw)
	rig.zoom = DevArgs.number("zoom", 1.0)
	add_child(rig)
	controls.looked.connect(rig.look)
	controls.tapped.connect(_demo_fire)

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

## 展示用（還沒有武器系統）：輕點畫面右側或按空白鍵，主砲口冒砲口焰，前方 20 公尺炸一發
func _demo_fire(_at: Vector2) -> void:
	var dir := Vector3(sin(player.aim_yaw), 0, cos(player.aim_yaw))
	fx.muzzle(player.pos + Vector3(0, 3.2, 0) + dir * 3.5, dir, true)
	var hit := player.pos + dir * 20.0
	fx.boom(Vector3(hit.x, Gfx.height(hit.x, hit.z) + 0.3, hit.z), 1.0)

func _process(dt: float) -> void:
	var inp := controls.move()
	var a := rig.orbit
	# 搖桿方向以鏡頭為準：往上推＝往畫面深處走
	var dir := Vector3(sin(a), 0, cos(a)) * -inp.y + Vector3(-cos(a), 0, sin(a)) * inp.x
	player.vel = player.vel.lerp(dir * 5.5, minf(1.0, dt * 4.0))
	if dir.length() > 0.1:
		player.yaw = rotate_toward(player.yaw, atan2(dir.x, dir.z), dt * 2.2)
	player.aim_yaw = rig.orbit
	if map.grass:
		map.grass.follow(player.pos)
	_dev(dt)

## 開發用：--fx 每隔一陣子在座機前方放一次特效；--walk 自動往前走；--shot=檔名 跑一段時間後截圖結束
func _dev(_dt: float) -> void:
	_frames += 1
	if DevArgs.has("walk"):
		player.vel = Vector3(sin(rig.orbit), 0, cos(rig.orbit)) * DevArgs.number("walk", 5.5)
	if DevArgs.has("fx") and _frames % 45 == 20:
		var p := player.pos + Vector3(-9, 0, 12)
		fx.boom(p + Vector3(0, 0.3, 0), 1.0)
		fx.muzzle(player.pos + Vector3(3, 3, 3), Vector3(0, 0, 1), true)
		fx.sparks(player.pos + Vector3(8, 2, 10), 14, Vector3(0, 1, 0))
		fx.smoke(player.pos + Vector3(12, 1, 16), 6, 1.2)
		for i in 6:
			fx.fire(player.pos + Vector3(5, 0.3, 16), 0.9)
	if DevArgs.has("shot") and _frames == int(DevArgs.number("frames", 90)):
		view.save_shot(DevArgs.text("shot"))
		get_tree().quit()
