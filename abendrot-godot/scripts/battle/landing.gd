class_name Landing
extends Node
## 開場的搶灘過場：座機搭登陸艇和船隊一起衝灘，五個鏡頭、約 21 秒，可以按「跳過」。這裡只管先後順序與座機，其他各有檔案：
##   鏡頭 landing_cams.gd、並排的船與軍艦 landing_fleet.gd、打過來的砲彈與機槍 landing_fire.gd、每艘船的全程 craft_run.gd、
##   看不到的東西先不畫 landing_stage.gd。
## 船速照真的 LCM(6)（最高約 11 節），靠換鏡頭省掉中間的路程，不讓船飆速。
## 過場期間敵人不會發現座機；結束後還有 6 秒保護時間。
## 基地的音樂在靠岸前淡出，跳板開始放下時戰場曲從頭播放。灘頭的機槍坑在岸上那個鏡頭升起來。
## 連線時每人一艘船的部分沒有搬（連線合作延後，見 docs/HANDOFF.md T-017）。

const SCENES := [["sea", 4.2, 150.0], ["well", 3.8, 72.0], ["shore", 3.9, 36.0], ["bow", 0.0, 6.5]]      # 鏡頭、幾秒、開始時船頭離岸幾公尺（bow 演到座機下船為止）
const STAND := 2.6               # 座機站在船中心往前幾公尺
const WALK := 3.6
const END := 9.0                 # 座機走到靠岸點前面幾公尺，交出操作

var battle: Node
var player: Unit
var active := false
var caption := ""
var craft: LandingCraft
var fleet := LandingFleet.new()
var fire := LandingFire.new()
var scene := ""
var _cams := LandingCams.new()
var _stage := LandingStage.new()
var _x := 0.0
var _gap := 0.0                  # 船頭離靠岸點還有幾公尺
var _t := 0.0                    # 整段演了幾秒
var _left := 0.0                 # 這個鏡頭還剩幾秒
var _index := -1
var _aground := -1.0             # 擱淺後幾秒（負的＝還沒）
var _ramp_down := -1.0           # 跳板放下後幾秒（負的＝還沒）
var _engine := 0.0               # 引擎下一響還要多久
var _spray := 0.0
var _own: CraftRun               # 過場結束後，座機那艘自己退灘

func _init() -> void:
	process_priority = -10       # 先移動船和座機，單位再算姿勢：反過來的話換鏡頭那一幀，腳還留在幾十公尺外，腿會被拉長

func start(x: float, zone_name: String) -> void:
	_x = x
	caption = "搶灘登陸　" + zone_name
	craft = LandingCraft.new(false, 27)
	battle.view.world.add_child(craft)
	_cams.landing = self
	fire.landing = self
	active = true
	battle.pilot.set_process(false)
	battle.rig.set_process(false)
	battle.ai.grace = 1e9
	battle.hud.cine = caption
	player.yaw = 0.0
	player.aim_yaw = 0.0
	player.floor_at = craft.floor_y
	_stage.clear(battle, x)
	fleet.start(battle, x, SCENES[0][2])
	_cut()
	_process(0.0)

func berth_z() -> float:
	return CraftRun.berth(_x)

func _cut() -> void:
	_index += 1
	scene = SCENES[_index][0]
	_left = SCENES[_index][1]
	_gap = SCENES[_index][2]
	fleet.jump(_gap)
	_float()
	_ride()
	_cams.cut(scene)

func _show(next: String) -> void:
	scene = next
	_cams.cut(next)

func _process(dt: float) -> void:
	fleet.step(dt)
	if not active:
		if _own:
			_own.step(dt)
			if _own.done:
				_own = null
				craft = null
		return
	_t += dt
	_left -= dt
	if DevArgs.has("cinelog") and int(_t * 30.0) % 30 == 0:
		print("cine t=%.1f %s gap=%.1f z=%.1f" % [_t, scene, _gap, player.pos.z])
	if _left <= 0.0 and scene != "bow" and _index < SCENES.size() - 1:
		_cut()
	_engine_sound(dt)
	fire.step(dt)
	if _aground < 0.0:
		_sail(dt)
	else:
		_beached(dt)
	if active:
		_cams.frame(scene, dt)
	battle.rig.shake *= exp(-dt * 6.0)

func _float() -> void:
	var s := CraftRun.swell(_t, _gap)
	craft.float_at(Vector3(_x, s.x, berth_z() - _gap), 0.0, s.y, s.z)

## 座機站在甲板上，跟著船搖
func _ride() -> void:
	player.pos = Vector3(_x, craft.floor_y(_x, craft.position.z + STAND), craft.position.z + STAND)
	player.vel = Vector3.ZERO
	player.tilt_target = Vector3(craft.rotation.x, 0, craft.rotation.z)

# ---- 開進來 ----

func _sail(dt: float) -> void:
	_gap -= CraftRun.speed(_gap) * dt
	craft.set_wake(CraftRun.speed(_gap) / CraftRun.CRUISE)
	fire.approach(dt)
	_bow_spray(dt)
	if scene == "shore" or scene == "bow":
		battle.beach.raise(dt)
		fleet.suppress(dt, craft)
		if scene == "shore" and _left < 2.5:
			Sound.i.music("")
			if _left < 2.2:
				fleet.lose_one(_cams.gate_side)
	if scene == "well":                # 座機開機：砲塔左右轉一下，歸零朝前
		player.aim_yaw = sin(clampf((3.8 - _left - 0.6) / 2.2, 0.0, 1.0) * TAU) * 0.22
	else:
		player.aim_yaw = 0.0
	if _gap <= 0.0:
		_gap = 0.0
		_aground = 0.0
		craft.obstruct(battle.map)
		battle.map.ensure_bodies(_x, craft.position.z)
		battle.rig.shake = 0.45
		Sound.i.noise(210, 1.1, 0.4, "lowpass", 70, craft.position)      # 鋼底磨過沙子
		Sound.i.play("thump", 0.7, 0.5, craft.position)
	_float()
	_ride()

## 船頭撞碎的浪：水珠往上噴，被風往船尾吹
func _bow_spray(dt: float) -> void:
	_spray -= dt
	if _spray > 0.0:
		return
	_spray = randf_range(0.25, 0.7)
	var side := randf_range(-2.8, 2.8)
	for i in 9:
		var p := craft.to_global(Vector3(side + randf_range(-0.7, 0.7), randf_range(1.4, 2.9), LandingCraft.BOW + 0.7))
		var d: Particles.Dot = battle.fx.dot(p, Vector3(randf_range(-1.6, 1.6), randf_range(2.2, 5.0), randf_range(-2.0, 1.5)), randf_range(0.12, 0.32), Impact.FOAM.darkened(randf() * 0.12), randf_range(0.6, 1.0), 0)
		d.gravity = -9.8
	if randf() < 0.5:
		Sound.i.noise(900, 0.4, 0.05, "lowpass", 300, craft.position)

# ---- 擱淺、放跳板、下船 ----

func _beached(dt: float) -> void:
	_aground += dt
	craft.set_wake(0.0)
	battle.beach.raise(dt)
	fleet.suppress(dt, craft)
	craft.float_at(Vector3(_x, 0.0, berth_z()), 0.0, 0.035 * exp(-_aground * 3.5) * cos(_aground * 9.0))      # 撞上去往前點頭，晃兩下停住
	if _ramp_down < 0.0:
		_ride()
		player.tilt_target.x += 0.09 * exp(-_aground * 4.0)      # 座機跟著往前晃
		if _aground > 0.5:
			if craft.angle <= LandingCraft.RAMP_UP:
				Sound.i.music("combat")
				Sound.i.tone(180, 70, 0.8, 0.12, "sawtooth", craft.position)      # 絞盤鬆開，鋼索一路跑
				Sound.i.noise(1400, 0.8, 0.08, "bandpass", 700, craft.position)
			if craft.drop_ramp(dt):
				_ramp_down = 0.0
				battle.rig.shake = 0.5
				CraftRun.slam(battle.fx, craft)
		return
	_ramp_down += dt
	if _ramp_down < 4.6:
		fire.rake(dt)
	if _ramp_down < 0.25:
		_ride()
		return
	player.tilt_target = Vector3.ZERO
	var goal := CraftRun.berth(_x) + LandingCraft.BOW + END
	if player.pos.z < goal:            # 座機自己走下跳板
		player.vel = Vector3(0, 0, WALK)
		player.pos.z = minf(goal, player.pos.z + WALK * dt)
	else:
		player.vel = player.vel.lerp(Vector3.ZERO, minf(1.0, dt * 4.0))
	var out := player.pos.z - berth_z() - LandingCraft.BOW      # 離船頭多遠
	match scene:
		"bow":
			if _ramp_down > 0.95:
				_show("walk")
		"walk":
			if out > 2.2:
				_show("follow")
		"follow":
			if out > 5.6:
				_show("hand")
		"hand":
			if _cams.handed():
				_finish()

## 柴油引擎：一連串很低的短音加一點悶悶的水聲。開進來時轉得快，靠岸後降成怠速
func _engine_sound(dt: float) -> void:
	_engine -= dt
	if _engine > 0.0:
		return
	var rev := 1.0 if _aground < 0.0 else 0.55
	_engine = 0.075 / rev
	Sound.i.tone(randf_range(52.0, 58.0) * lerpf(0.8, 1.0, rev), 40, 0.09, 0.05 * rev, "triangle", craft.position)
	if randf() < 0.25:
		Sound.i.noise(150, 0.35, 0.02 * rev, "lowpass", 90, craft.position)

## 跳過過場：直接站到沙灘上
func skip() -> void:
	if not active:
		return
	if _aground < 0.0:
		craft.obstruct(battle.map)
	craft.float_at(Vector3(_x, 0.0, berth_z()))
	craft.set_ramp(craft.ramp_floor())
	fleet.jump(3.0)
	if scene in ["sea", "well", "shore"]:
		fleet.lose_one()
	_finish()

func _finish() -> void:
	active = false
	Sound.i.music("combat")
	_stage.restore()
	fleet.dismiss_ships()
	_own = CraftRun.new(battle, craft, _x, 0.0).leave_after(7.0)
	var z := berth_z() + LandingCraft.BOW + END
	player.floor_at = Callable()
	player.tilt_target = Vector3.ZERO
	player.place(_x, z, 0.0)
	player.vel = Vector3.ZERO
	battle.pilot.set_process(true)
	battle.rig.set_process(true)
	battle.ai.grace = battle.ai.now() + 6.0
	battle.hud.cine = ""
	battle.hud.fade_in()
	var cam: Camera3D = battle.view.camera
	cam.near = 2.0
	cam.far = PixelView.FAR
	battle.combat.announced.emit("%s　開始" % battle.mission.title)
