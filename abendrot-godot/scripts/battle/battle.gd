extends Node
## 戰場：把畫面、地圖、鏡頭、操作、特效、單位、戰鬥規則組起來。各部分的做法在各自的檔案裡。
## 目前能做的：在等級一戰區走動（有擋路）、用主砲和機砲打敵方單位與場景物件；敵方的工事與載具會發現座機、開火、移動。

var MAP := DevArgs.text("map") if DevArgs.has("map") else Game.MAP   # 開發用 --map=代號 可以指定

## 這場作戰結束（結果已寫進 Game.result，見 settlement.gd），要回基地看結算
signal finished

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
var events := BattleEvents.new()
var gun_recon := GunRecon.new()
var trains := TrainStrike.new()    # 行駛中的列車撞到座機
var support := Support.new()
var landing := Landing.new()
var armour := AlliedArmour.new()
var ambience := BeachAmbience.new()
var damage_smoke := DamageSmoke.new()
var engine_fire := EngineFire.new()
var mines := Mines.new()
var beach := BeachFire.new()
var hud := Hud.new()
var mouse := MouseLook.new()        # 電腦的滑鼠視角
var mission := Mission.new()
var _clock := 0.0
var _mission_tick := 0.0
var _ended := false
var ledger := BattleLedger.new()   # 這場得到的功勳與補給券
var frames_log := FrameLog.new()   # 這場的幀數
var _keep_tick := 0.0              # 再幾秒把目前的戰果寫下來（settlement.gd）
var pilot := PlayerControl.new()
var player: Unit
var _trace_deck := -1
var _trace_side := 0.0
var dev_walk := 0.0              # 開發用：自動往鏡頭方向走的速度
var _frames := 0
var _spin_t := 0
var _body_tick := 0.0

func _ready() -> void:
	Combat.own_armor = not DevArgs.has("oldarmor")
	add_child(view)
	Game.apply(view)
	add_child(controls)
	view.add_sun()
	view.world.add_child(map)
	map.build(MAP)
	view.world.add_child(fx)

	var dz := map.drop_zone(Game.drop_zone)
	if DevArgs.has("at"):              # 開發用：--at=x,z 直接從指定位置出發
		var xz := DevArgs.text("at").split(",")
		dz.x = float(xz[0])
		dz.z = float(xz[1])
	Game.load_settings()
	player = PlayerBuilder.build(Game.loadout.mod)      # 依整備畫面的配備組出座機
	view.world.add_child(player)
	Game.loadout.apply_to(player)
	player.place(dz.x, dz.z, dz.yaw)
	_wire(player)
	fx.jolted.connect(_on_jolt)
	Pits.clear()
	if not (DevArgs.has("nofoes") or Game.edit_layout):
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
			if u.kind == "y" and u.hull() and not u.hull().meshes.is_empty():
				var hb := u.hull().meshes[0].mesh.get_aabb()
				map.grass.clear_rect(u.pos, u.yaw, maxf(absf(hb.position.x), absf(hb.end.x)) + 0.8, maxf(absf(hb.position.z), absf(hb.end.z)) + 0.8)
			_wire(u)
			combat.units.append(u)
			ai.enlist(u, f)
		if not DevArgs.has("near"):        # 只留一台的拍照模式：等別台拿掉之後再挖，不然地上會留著空的洞
			_dig(combat.units)

	rig.view = view
	rig.target = player
	rig.orbit = DevArgs.number("orbit", dz.yaw)
	rig.zoom = DevArgs.number("zoom", 1.0)
	add_child(rig)
	controls.looked.connect(rig.look)
	controls.mouse_looked.connect(rig.mouse_look)

	combat.fx = fx
	combat.map = map
	combat.player = player
	ledger.combat = combat
	if DevArgs.has("log"):             # 開發用：把戰場訊息也印到主控台
		combat.noted.connect(func(at: Vector3, text: String, _style: String): print("［戰場］", text, " @ ", at.round()))
		combat.announced.connect(func(text: String): print("［橫幅］", text))
	combat.shaken.connect(func(v: float): rig.shake = maxf(rig.shake, v))
	add_child(combat)
	damage_smoke.combat = combat
	damage_smoke.fx = fx
	add_child(damage_smoke)
	engine_fire.combat = combat
	add_child(engine_fire)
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
	events.battle = self
	events.combat = combat
	events.ai = ai
	events.theater = theater
	events.view = view
	events.world = view.world
	theater.events = events
	if not (DevArgs.has("nofoes") or Game.edit_layout):
		add_child(events)
		trains.combat = combat
		add_child(trains)
		gun_recon.battle = self
		gun_recon.combat = combat
		gun_recon.ai = ai
		gun_recon.theater = theater
		add_child(gun_recon)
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
	pilot.rockets = rockets
	pilot.loadout = Game.loadout
	pilot.fx = fx
	pilot.map = map
	pilot.combat = combat
	add_child(pilot)
	pilot.carried = Supply.issue()     # 從庫存拿出這次要帶的任務物資（要在 setup 之前：搶修備件算進備件數）
	pilot.setup()
	support.battle = self
	support.combat = combat
	support.fx = fx
	support.world = view.world
	add_child(support)
	hud.support = support
	hud.theater = theater
	hud.events = events
	hud.view = view
	hud.controls = controls
	hud.pilot = pilot
	hud.combat = combat
	hud.rig = rig
	hud.map = map
	add_child(hud)
	hud.mission = mission
	mission.setup((map.info.get("ms", [{}]) as Array)[0])
	mission.refresh(combat.units, ai, true)
	controls.button_up.connect(_on_button)
	mouse.battle = self
	controls.mouse = mouse
	add_child(mouse)
	armour.battle = self
	ai.armour = armour
	add_child(armour)
	landing.battle = self
	landing.player = player
	add_child(landing)
	ambience.battle = self
	ambience.combat = combat
	ambience.ai = ai
	ambience.fx = fx
	ambience.theater = theater
	ambience.world = view.world
	if not (DevArgs.has("nofoes") or Game.edit_layout):
		add_child(ambience)
		mines.combat = combat
		mines.fx = fx
		mines.factor = float(pilot.kf.mine)
		add_child(mines)
	# 從登陸點出擊：先演登陸艇搶灘。開發用的 --at（指定位置）與 --nocine 不演
	hud.editing = Game.edit_layout
	hud.edit_done.connect(func(saved: bool):
		if Game.edit_layout:           # 從選單進來編輯的：回設定頁
			_ended = true
			finished.emit()
			return
		hud.editing = false            # 戰鬥中編輯的：回到戰場的設定，按「繼續作戰」才接著打
		get_tree().paused = false
		open_settings("按鍵配置改好了，按「繼續作戰」接著打" if saved else "按鍵配置沒有更動"))
	if not DevArgs.has("at") and not DevArgs.has("nocine") and not Game.edit_layout and (map.info.dz[Game.drop_zone] as Dictionary).get("land", 0):
		landing.start(dz.x, str(map.info.dz[Game.drop_zone].n))
	else:
		Sound.i.music("combat")          # 有登陸過場時，第一輪齊射才響（landing.gd）
	frames_log.battle = self
	add_child(frames_log)
	dev_walk = DevArgs.number("walk", 5.5) if DevArgs.has("walk") else 0.0
	if DevArgs.has("near"):            # 開發用（新舊畫面比對）：--near=單位代號或名稱，只留那一台不動地擺著，座機隱形站在它南邊 6 公尺
		var key := DevArgs.text("near")
		var target: Unit = null
		for u in combat.units:
			if target == null and (str(u.data.get("eid", "")) == key or str(u.data.get("name", "")) == key):
				target = u
		for u in combat.units:
			if u != target:
				u.queue_free()
		combat.units.clear()
		if target:
			_dig([target])
			if target.data.get("air", false):
				target.fly_height = 0.0
			player.place(target.pos.x, target.pos.z - 6.0, 0.0)
			print("［比對］", key, " 在 ", target.pos.snapped(Vector3.ONE * 0.1), " 朝向 ", snappedf(target.yaw, 0.01))
		else:
			print("［比對］找不到 ", key)
		player.visible = false
		rig.orbit = DevArgs.number("orbit", 0.0)     # 可以加 --orbit= 繞到側面或背面看
		_ended = true                  # 敵人都拿掉了，不要被當成作戰目標全部完成
		if target and DevArgs.has("probe"):   # 命中外形有沒有跟著模型（鏡像後也要對）：從上往下打幾條射線，印出各點高度
			await get_tree().physics_frame
			await get_tree().physics_frame
			var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
			for z in range(10, -11, -2):       # 一列一列印成小圖：# 是打得到外形的地方（上面是前方，左邊是模型的 -x）
				var row := ""
				for x in range(-12, 13):
					var at := target.pos + Vector3(x, 0.0, z).rotated(Vector3.UP, target.yaw)
					var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 30, 0), at - Vector3(0, 5, 0), Gfx.HIT_UNIT)
					row += "#" if space.intersect_ray(q) else "."
				print("［外形］", row)

## 迫擊砲坑、托布魯克坑這類挖在地裡的工事：照坑口把地面剪開
func _dig(units: Array) -> void:
	Pits.dig(units)
	map.terrain.open_pits()
	Bunkers.warm(units)

func clock() -> float:
	return combat.clock

func _on_killed(u: Unit, _ammo: bool) -> void:
	if u == player:
		Sound.i.music("")                 # 座機被擊毀：音樂淡出
		Sound.i.release()
		_keep_tick = 0.0                  # 馬上記下來：這時候關掉遊戲，維修費照付
	if u != player and not u.by_ally:
		ledger.kill(u)
	if u == player and DevArgs.has("log"):
		print("［戰場］座機被擊毀")

func _on_button(name: String, inside: bool) -> void:
	if not inside:
		return
	match name:
		"skip": landing.skip()
		"set": open_settings()
		"again":
			Sound.i.click()
			end(mission.completed(), lost_text())
		"evac": hud.asking_evac = true
		"evac_no": hud.asking_evac = false
		"evac_yes":
			if hud.evac_blocked():
				return
			end(mission.completed(), "已撤離" if mission.completed() else "作戰目標沒有全部完成就撤離")

## 座機被擊毀時結算頁要寫的原因
func lost_text() -> String:
	return "目標達成後座機被擊毀" if mission.completed() else "座機被擊毀"

## 戰場裡的設定：暫停、疊上面板；關掉後按鍵配置可能換了，介面重排。notice＝面板標題旁邊的提示
func open_settings(notice := "") -> void:
	if _ended or not player.alive or Game.edit_layout or get_tree().paused:
		return
	controls.release_all()
	var page := BattleSettings.new()
	page.notice = notice
	page.view = view
	page.closed.connect(hud._layout)
	page.restyled.connect(hud.restyle)
	page.edit_asked.connect(func():
		get_tree().paused = true
		hud.editing = true)
	add_child(page)

## 切到背景、接電話、拉下通知欄：把目前的戰果記下來，並自動暫停，回來時按「繼續作戰」才接著打。
## 這是單人才有的：日後連線時戰場在隊長手機上算、不能停（docs/DESIGN.md「一口氣打完」）。過場中不暫停（結束後本來就有保護時間）
func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_PAUSED and what != NOTIFICATION_APPLICATION_FOCUS_OUT and what != NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		return
	if not is_node_ready() or _ended or Game.edit_layout:
		return
	Settlement.keep(self)
	if not landing.active:
		open_settings("剛才離開畫面，已自動暫停")

## 額外的功勳（偵察有發現）
func add_xp(n: int) -> void:
	ledger.add_xp(n)

## 結束這場作戰，回基地看結算
func end(won: bool, reason: String) -> void:
	if _ended:
		return
	_ended = true
	Settlement.apply(Settlement.draft(self, won, reason))
	finished.emit()

## 產生一台單位並放到地圖上。which 是單位序號或檔名
func spawn(which: Variant, x: float, z: float, facing: float) -> Unit:
	var u := UnitCatalog.make(which)
	view.world.add_child(u)
	u.place(x, z, facing)
	_wire(u)
	return u

## 每台單位的動靜（落腳、摔到地上）接到特效、聲音與震動
func _wire(u: Unit) -> void:
	u.stepped.connect(_on_step.bind(u))
	u.fell.connect(_on_fell.bind(u))

func _on_step(at: Vector3, foot_yaw: float, u: Unit) -> void:
	if u.kind == "z" or u.kind == "n":     # 自爆車、自走蜘蛛很輕：只有一小撮塵土
		fx.dust(at, 1, 0.3)
		return
	if u.riding():                         # 踩在登陸艇的鋼板上：沒有塵土和腳印
		Sound.i.step(at, 1.2)
		Sound.i.play("hit", 0.14, 0.55, at)
		return
	fx.dust(at, 4 if u.is_player else 6, 0.55 if u.is_player else 0.8)
	fx.footprint(at, foot_yaw, u.is_player)
	Sound.i.step(at, 1.0 if u.is_player else 1.25)
	if u.is_player:
		rig.shake = maxf(rig.shake, 0.035)
	else:
		fx.jolt(at, 0.08, 45.0)            # 步行戰車走近時，地面跟著腳步一下一下震

## 腿斷了或被擊毀，整台重重摔在地上
func _on_fell(u: Unit) -> void:
	fx.dust(u.pos, 10, 1.1)
	fx.jolt(u.pos, 0.35, 60.0)
	Sound.i.hit(u.pos)

## 某處的震動傳到座機這裡：能量往四面八方散開，所以越遠掉得越快（距離平方）
func _on_jolt(at: Vector3, strength: float, reach: float) -> void:
	var near := clampf(1.0 - at.distance_to(player.pos) / reach, 0.0, 1.0)
	rig.shake = maxf(rig.shake, minf(1.0, strength * near * near))

func _process(dt: float) -> void:
	_clock += dt
	Sound.i.listener = view.camera.global_position
	fx.particles.see_through(0.0 if rig.scope else view.camera.global_position.distance_to(player.hull().center()), player.hull().center())
	_mission_tick -= dt
	if _mission_tick <= 0.0 and not _ended:        # 每半秒檢查一次作戰目標
		_mission_tick = 0.5
		combat.stats.hull_low = minf(combat.stats.hull_low, player.hull().ratio())
		var todo := mission.objectives.filter(func(ob: Mission.Objective): return not ob.done())
		mission.refresh(combat.units, ai)
		for ob: Mission.Objective in todo:
			if not ob.done():
				continue
			combat.stats.goals.append([ob.name, int(_clock)])
			_keep_tick = 0.0
			ledger.objective()
			combat.announced.emit("作戰目標完成：%s　（%d／%d）" % [ob.name, mission.done_count(), mission.objectives.size()])
			Sound.i.chime(mission.completed())
			if mission.completed():            # 不會自己結束：想繼續打、回收彈藥都可以，按「撤離」才回基地（照舊版）
				combat.announced.emit("作戰勝利　作戰目標全部完成　可以撤離")
	_keep_tick -= dt
	if _keep_tick <= 0.0 and not _ended and not Game.edit_layout:
		_keep_tick = Settlement.EVERY
		Settlement.keep(self)
	map.grass.follow(player.pos)
	var flight := support.nearest_flight() if controls.is_held("fly") else null
	rig.watch = flight.node if flight else null
	_body_tick -= dt
	if _body_tick <= 0.0:              # 陸續幫座機附近的場景物件建好命中外形
		_body_tick = 0.1
		map.ensure_bodies(player.pos.x, player.pos.z)
	_dev()

## 開發用：--walk[=速度] 自動往前走；--fire 每秒開一砲、--gat 機砲連射；--report 當成座標一直被回報（測砲擊）；--log 把戰場訊息印到主控台；--shot=檔名 跑 --frames 幀後截圖結束
func _dev() -> void:
	_frames += 1
	if DevArgs.has("nohud"):              # 開發用（畫面比對）：不畫介面，免得訊息條出現的時機影響比對
		hud.visible = false
	if _frames == 5:                       # 開發用：--free 自由瞄準（--pitch= 俯仰）、--tacmap 開戰術地圖、--brief 展開作戰目標
		if DevArgs.has("free") or DevArgs.has("scope"):
			rig.set_free(true)
		if DevArgs.has("range"):
			rig.sight_range = DevArgs.number("range", 50.0)
		if DevArgs.has("scope"):          # 開發用：--scope=倍率 直接進瞄準鏡
			rig.set_scope(true)
			rig.scope_k = 1.0
			rig.scope_mag = clampf(DevArgs.number("scope", 3.0), CameraRig.SCOPE_MIN, CameraRig.SCOPE_MAX)
			rig.sight_range = DevArgs.number("range", 50.0)      # --range=裝定的距離
			rig.free_pitch = DevArgs.number("pitch", rig.free_pitch)
		hud.map_open = DevArgs.has("tacmap")
		if DevArgs.has("taczoom"):         # 開發用：戰術地圖放大兩級
			hud._tac.zoom_by(1.96)
		hud.brief_open = DevArgs.has("brief")
		if DevArgs.has("support"):         # 開發用：--support=drop|recon|bomb 往座機所在的格子派機
			support.send(DevArgs.text("support"), MapGeo.cell_of(player.pos).x, MapGeo.cell_of(player.pos).y)
	if DevArgs.has("tapfoe") and _frames == 40:    # 開發用：點一下畫面上「不是目前目標」的最近一台敵人，印出換到誰、瞄哪個部位
		var pick: Unit = null
		for u in combat.units:
			if u.alive and u != pilot.targeting.foe and view.is_in_front(u.pos) and (pick == null or u.pos.distance_to(player.pos) < pick.pos.distance_to(player.pos)):
				var sp := view.to_screen(u.hull().center())
				if Rect2(Vector2.ZERO, hud.get_viewport_rect().size).has_point(sp):
					pick = u
		if pick:
			var before: Variant = pilot.targeting.foe.data.get("name") if pilot.targeting.foe else null
			var ok := pilot.tap(view.to_screen(pick.hull().center()))
			print("［點選］原本 ", before, " 點 ", pick.data.get("name"), " → ", "成功" if ok and pilot.targeting.foe == pick else "失敗", " 目標 ", pilot.targeting.foe.data.get("name") if pilot.targeting.foe else null, " 部位 ", pilot.targeting.part_key)
	if DevArgs.has("look") and _frames == 10:      # 開發用：--look=dx,dy 模擬拖曳畫面（舊版 CSS 像素），印出俯角
		var d := DevArgs.text("look").split(",")
		rig.look(Vector2(float(d[0]), float(d[1])))
		print("［鏡頭］俯角修正 ", snappedf(rig.pitch_off, 0.01))
	if DevArgs.has("fire") and _frames % 50 == 10:
		for sl in pilot.slots:
			if sl.kind != "gat":
				sl.want = 0.4
	if DevArgs.has("smoke") and _frames == 60:      # 開發用：--smoke 放一次煙幕
		pilot._smoke()
	if DevArgs.has("backfire") and _frames % 120 == 30:
		pilot._back_want = true
	if DevArgs.has("evac") and _frames == 40:      # 開發用：直接撤離，測結算流程
		end(mission.completed(), "測試撤離")
	if DevArgs.has("report"):
		ai.force_report()
	if DevArgs.has("trace") and player and player.alive:      # 開發用：--trace 座機走上橋、過了橋各印一行（測橋走不走得過去）
		var td: TerrainData = Gfx.terrain.data
		var k := td.deck_at(player.pos.x, player.pos.z)
		if k >= 0 and _trace_deck < 0:
			_trace_deck = k
			_trace_side = signf((player.pos.x - td.decks[k]) * td.decks[k + 2] + (player.pos.z - td.decks[k + 1]) * td.decks[k + 3])
			print("［橋］座機走上橋面　高度 %.2f（橋面 %.2f）" % [player.pos.y, td.decks[k + 6]])
		elif k < 0 and _trace_deck >= 0:
			var side := signf((player.pos.x - td.decks[_trace_deck]) * td.decks[_trace_deck + 2] + (player.pos.z - td.decks[_trace_deck + 1]) * td.decks[_trace_deck + 3])
			print("［橋］座機%s" % ("過橋了，到了對岸" if side != _trace_side else "退回原來那一岸"))
			_trace_deck = -1
	if DevArgs.has("trace") and _frames % 60 == 59:      # 縮圈與穿深指示（測瞄準用）
		print("［瞄準］縮圈 %.2f　穿深指示 %d　時速 %d%s" % [pilot.bloom, pilot.pen_hint, roundi(player.vel.length() * 3.6), "　瞄準鏡 %.1f 倍 視角 %.1f 度　裝定 %d 公尺%s" % [rig.scope_mag, view.camera.fov, int(rig.sight_range), "　有距離鍵" if controls.buttons.has("rng_up") else ""] if rig.scope else ("　自由瞄準%s%s" % ["　有瞄準鏡鍵" if controls.buttons.has("scope") else "", "　有距離鍵" if controls.buttons.has("rng_up") else ""] if rig.free else "")])
	if DevArgs.has("wheel") and _frames > 30 and _frames % 5 == 0 and _frames <= 30 + 5 * int(DevArgs.number("wheel", 0.0)):      # 開發用：--wheel=格數 模擬滾輪往前滾（負的往後）
		rig.wheel(1.1 if DevArgs.number("wheel", 0.0) > 0.0 else 1.0 / 1.1)
	if DevArgs.has("wreck") and _frames == 40:      # 開發用：--wreck=名稱 直接毀掉某個設施（小隊名、hit 的種類、或「觀測所」），測打掉之後的效果
		var what := DevArgs.text("wreck")
		for sq in ai.squads:
			if sq.name == what or str(sq.info.get("hit", "")) == what:
				for u: Unit in sq.members.duplicate():
					if u.alive:
						combat.kill(u, false)
		for i in map.prop_info.size():
			var pi: Dictionary = map.prop_info[i]
			if map.props[i] != null and (str(pi.get("hit", "")) == what or (what == "觀測所" and pi.has("op"))):
				combat.hit_prop(i, Vector3(pi.x, Gfx.height(pi.x, pi.z) + 1.0, pi.z), 99999.0, true)
	if DevArgs.has("spin"):                # 開發用：--spin[=每幀弧度] 鏡頭一直轉，每 10 幀印出畫面負擔，單幀超過 0.25 秒印出［卡頓］（找轉鏡頭卡頓用，可配 --nopreheat 比對）
		rig.orbit += DevArgs.number("spin", 0.03)
		var now := Time.get_ticks_usec()
		if _spin_t > 0 and now - _spin_t > 250000:
			print("［卡頓］幀 %d 方位 %.2f 這一幀 %d ms" % [_frames, fposmod(rig.orbit, TAU), (now - _spin_t) / 1000])
		_spin_t = now
		if _frames % 10 == 0:
			print("［負擔］幀 %d 方位 %.2f 繪製 %d 物件 %d 頂點 %d" % [_frames, fposmod(rig.orbit, TAU), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	if DevArgs.has("gat"):
		controls.set_held("armL", true)
	if DevArgs.has("supshot") and support.nearest(player.pos + Vector3(0, 0, 25)) < 12.0:   # 開發用：支援機飛到座機前方時就截圖
		_frames = int(DevArgs.number("frames", 90))
	if DevArgs.has("shot") and _frames == int(DevArgs.number("frames", 90)):
		var hp := []
		for k in player.parts:
			var pt: Part = player.parts[k]
			hp.append("%s %d/%d" % [k, roundi(pt.hp), roundi(pt.max_hp)])
		print("［音效］播放次數 ", Sound.i.played, " 音樂 戰場曲播放中=", (Sound.i._music["combat"] as AudioStreamPlayer).playing, " 音量=", snappedf(float(Sound.i._music_gain["combat"]), 0.01))
		var fighting := 0
		for sq in ai.squads:
			if sq.fighting:
				fighting += 1
		print("［戰場］座機位置 ", player.pos.snapped(Vector3.ONE * 0.1), " 右臂彈 ", pilot.slots[0].ammo, " 左臂彈 ", pilot.slots[1].ammo, " 背部 ", pilot.back, pilot.back_ammo, " 交戰小隊 ", fighting, " 剩餘敵方 ", combat.units.size(), " 補給券 ", ledger.tp, " 煙幕剩 ", pilot.smoke_left, " 物資 ", pilot.carried, " 被發現倍率 ", snappedf(combat.player_loud, 0.001), " 座機 ", "存活" if player.alive else "擊毀", " ", ", ".join(hp))
		if DevArgs.has("prof"):          # 開發用：--prof 印出每幀的運算時間花在哪（找卡頓用）
			print("［耗時］每幀平均　敵方 AI %.2f ms　單位更新 %.2f ms　（共 %d 幀、%d 個單位）" % [ai.prof_usec / 1000.0 / _frames, Unit.prof_usec / 1000.0 / _frames, _frames, combat.units.size()])
		view.save_shot(DevArgs.text("shot"))
		get_tree().quit()
