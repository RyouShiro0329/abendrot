class_name Landing
extends Node
## 開場的登陸艇搶灘過場（照舊版 landStart）：座機搭登陸艇從外海 100 公尺開進來（7.5 秒），途中海岸砲會打登陸艇；
## 靠岸後放下跳板，座機自己走下船，走到沙灘上鏡頭才移回平常的位置、交出操作。全長約 15 秒，可以按「跳過」。
## 過場期間敵人不會發現座機；結束後還有 6 秒保護時間。
## 基地的音樂在靠岸前淡出，跳板開始放下時戰場曲從頭播放。
## 靠岸前 2 秒灘頭的機槍坑升起來，跳板一放下就朝船頭掃射（ai/beach_fire.gd）。引擎聲一路低沉地響，靠岸後熄成怠速。
## 連線時每人一艘船的部分沒有搬（連線合作延後，見 docs/HANDOFF.md T-017）。

const APPROACH := 7.5            # 開到岸邊要幾秒

var battle: Node
var player: Unit
var active := false
var caption := ""
var craft: LandingCraft
var _t := 0.0
var _x := 0.0
var _zb := 0.0                   # 船頭靠岸的位置
var _out := false                # 座機開始下船了
var _end := -1.0                 # 鏡頭移回去的進度
var _from := Transform3D()
var _shell := 2.0
var _mg := 0.3                   # 灘頭機槍下一串還要多久
var _engine := 0.0               # 引擎下一響還要多久
var _spray := 0.0
var _warned := false
var _ramp_down := false
var _leave := 0.0                # 過場結束後登陸艇還要留多久

func start(x: float, zone_name: String) -> void:
	_x = x
	_zb = battle.theater.shore(x) - 1.0
	caption = "搶灘登陸　" + zone_name
	craft = LandingCraft.new()
	battle.view.world.add_child(craft)
	active = true
	battle.pilot.set_process(false)
	battle.rig.set_process(false)
	battle.ai.grace = 1e9
	battle.hud.cine = caption
	battle.view.camera.far = 320.0
	player.yaw = 0.0
	player.aim_yaw = 0.0
	_step(0.0)

func _craft_z() -> float:
	var k := minf(1.0, _t / APPROACH)
	return _zb - 7.5 - 100.0 * pow(1.0 - k, 1.7)

func _process(dt: float) -> void:
	if active:
		_step(dt)
	elif craft and _leave > 0.0:
		_leave -= dt
		if _leave <= 0.0:
			craft.queue_free()
			craft = null

func _step(dt: float) -> void:
	_t += dt
	if DevArgs.has("cinelog") and int(_t * 30.0) % 30 == 0: print("cine t=", snappedf(_t, 0.1), " z=", snappedf(player.pos.z, 0.1), " out=", _out, " end=", _end, " ramp=", craft.ramp.rotation.x)
	var fx: Fx = battle.fx
	var k := minf(1.0, _t / APPROACH)
	var cz := _craft_z()
	var sway := 1.0 - k
	craft.position = Vector3(_x, -0.35 + sin(_t * 1.8) * 0.15 * sway, cz)
	craft.rotation = Vector3(sin(_t * 1.3) * 0.03 * sway, 0, sin(_t * 0.9) * 0.04 * sway)
	if not _out:
		player.pos = Vector3(_x, craft.position.y + 0.9, cz)
		player.ride_y = craft.position.y + 0.9
		player.vel = Vector3.ZERO
	_engine_sound(dt, k)
	if _t > APPROACH - 2.5 and k < 1.0:
		Sound.i.music("")
	if _t > APPROACH - 2.0:
		battle.beach.raise(dt)
	if _ramp_down and _t < APPROACH + 5.0:
		_mg -= dt
		if _mg <= 0.0:
			_mg = randf_range(0.5, 1.1)
			battle.beach.rake(craft.global_transform * Vector3(0, 1.0, 9.0))
	if k < 1.0:
		_spray -= dt
		if _spray <= 0.0:              # 船頭的水花、四周的水柱
			_spray = randf_range(0.4, 0.9)
			fx.smoke(Vector3(_x + randf_range(-2.5, 2.5), 0.3, cz + 7.6), 3, 0.7, Color(0.9, 0.93, 0.93), 0.7, 1.6)
			var q := Vector3(_x + randf_range(-34, 34), 0.2, cz + randf_range(-8, 46))
			if absf(q.x - _x) > 6.0 or absf(q.z - cz) > 10.0:
				_column(q, 1.0)
				Sound.i.boom(q, 0.35)
		_shell -= dt
		if _shell <= 0.0:
			_shell = randf_range(1.8, 3.2)
			_coastal_shot(cz)
	else:
		if not _ramp_down:
			Sound.i.music("combat")
			craft.ramp.rotation.x = minf(0.35, craft.ramp.rotation.x + 1.6 * dt)
			if craft.ramp.rotation.x >= 0.349:
				_ramp_down = true
				battle.rig.shake = 0.4
				fx.dust(Vector3(_x, Gfx.height(_x, _zb + 3.0), _zb + 3.0), 14, 1.2)
				Sound.i.hit(Vector3(_x, 1, _zb + 3.0))
		if _ramp_down and _t > APPROACH + 1.2:
			_out = true
	if _out and _end < 0.0:            # 座機自己走下跳板
		player.vel = Vector3(0, 0, 3.6)
		player.pos.z += 3.6 * dt
		var ground := Gfx.height(_x, player.pos.z)
		var deck := craft.position.y + 0.9
		player.ride_y = maxf(ground, lerpf(deck, ground, clampf((player.pos.z - (_zb - 0.1)) / 3.6, 0.0, 1.0)))
		if player.pos.z > _zb + 9.0:
			_end = 0.0
			_from = battle.view.camera.global_transform
	if _end < 0.0:
		var cam: Camera3D = battle.view.camera
		cam.look_at_from_position(craft.global_transform * Vector3(9, 5.2, -19), craft.global_transform * Vector3(0, 2.2, 8))
		battle.rig.shake *= exp(-dt * 8.0)          # 這時平常的鏡頭停著，震動在這裡處理
		if Game.settings.get("shk", true):
			var sk: float = battle.rig.shake
			cam.position += Vector3(randf_range(-sk, sk), randf_range(-sk, sk), 0.0)
	else:
		_end += dt
		player.vel = player.vel.lerp(Vector3.ZERO, minf(1.0, dt * 4.0))
		player.ride_y = NAN
		battle.rig._process(dt)        # 先讓平常的鏡頭算好位置，再從過場鏡頭滑過去
		var s := clampf(_end / 1.5, 0.0, 1.0)
		s = s * s * (3.0 - 2.0 * s)
		battle.view.camera.global_transform = _from.interpolate_with(battle.view.camera.global_transform, s)
		if _end >= 1.5:
			_finish()

## 柴油引擎：一連串很低的短音加一點悶悶的水聲。開進來時轉得快，靠岸後降成怠速
func _engine_sound(dt: float, k: float) -> void:
	_engine -= dt
	if _engine > 0.0:
		return
	var rev := 1.0 if k < 1.0 else 0.55
	_engine = 0.075 / rev
	Sound.i.tone(randf_range(52.0, 58.0) * lerpf(0.8, 1.0, rev), 40, 0.09, 0.05 * rev, "triangle", craft.position)
	if randf() < 0.25:
		Sound.i.noise(150, 0.35, 0.02 * rev, "lowpass", 90, craft.position)

## 白色水柱
func _column(at: Vector3, size: float) -> void:
	var fx: Fx = battle.fx
	fx.smoke(at, 5, 1.1 * size, Color(0.92, 0.95, 0.95), 1.0, 4.0)
	fx.smoke(at + Vector3(0, 1.5, 0), 4, 0.8 * size, Color(0.85, 0.9, 0.9), 1.3, 6.0)
	fx.smoke(at + Vector3(0, 3.0, 0), 3, 0.6 * size, Color(0.8, 0.86, 0.88), 1.6, 7.0)

## 海岸砲打登陸艇：射擊指揮所還在就打得準；落在船 5 公尺內座機車體受傷（不會低於三成）
func _coastal_shot(cz: float) -> void:
	var guns: Array[Unit] = []
	for u: Unit in battle.combat.units:
		var b: EnemyAI.Brain = battle.ai.brain(u)
		if u.alive and str(u.data.get("eid", "")) == "m272" and b and Spec.armed(u, b.reserve):
			guns.append(u)
	if guns.is_empty():
		return
	var gun: Unit = guns.pick_random()
	Sound.i.artillery(gun.pos, 0.5)           # 遠方岬角上的砲聲，砲彈隨後才到
	if not _warned:
		_warned = true
		battle.combat.announced.emit("瓦勒岬海岸砲正在打登陸艇")
	var r := randf_range(2.0, 24.0) if battle.ai.observer_alive("fcp") else randf_range(7.0, 40.0)
	var a := randf() * TAU
	var at := Vector3(_x + cos(a) * r * 0.7, 0.2, cz + 6.0 + sin(a) * r)
	get_tree().create_timer(1.6, false).timeout.connect(func():
		if not active or craft == null:
			return
		_column(at, 1.8)
		Sound.i.boom(at, 1.0)
		battle.rig.shake = maxf(battle.rig.shake, 0.25)
		if Vector2(at.x - craft.position.x, at.z - craft.position.z).length() < 5.0:
			var hull := player.hull()
			hull.hp = maxf(hull.max_hp * 0.3, hull.hp - 48.0)
			battle.rig.shake = 0.7
			battle.fx.flash(at + Vector3(0, 1.5, 0), 3.0, 6.0)
			Sound.i.hit(craft.position)
			battle.combat.noted.emit(player.pos + Vector3(0, 4, 0), "登陸艇中彈", "r"))

## 跳過過場：直接站到沙灘上
func skip() -> void:
	if not active:
		return
	_t = APPROACH + 2.0
	craft.position = Vector3(_x, -0.35, _zb - 7.5)
	craft.rotation = Vector3.ZERO
	craft.ramp.rotation.x = 0.35
	player.pos = Vector3(_x, Gfx.height(_x, _zb + 9.0), _zb + 9.0)
	_finish()

func _finish() -> void:
	active = false
	Sound.i.music("combat")
	_leave = 40.0
	player.ride_y = NAN
	player.vel = Vector3.ZERO
	battle.pilot.set_process(true)
	battle.rig.set_process(true)
	battle.ai.grace = battle.ai.now() + 6.0
	battle.hud.cine = ""
	battle.hud.fade_in()
	battle.view.camera.far = 170.0
	battle.combat.announced.emit("%s　開始" % battle.mission.title)
