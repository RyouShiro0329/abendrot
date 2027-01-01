extends "res://tests/battle_case.gd"
## 在真的戰場上演出一個場面，一邊錄影、一邊逐格記下遊戲實際叫了哪些聲音，給工作台的「聲音」用。
## 用法（要有畫面，所以走 xvfb）。在專案的副本裡跑，副本放一個 override.cfg，內容是
##     [display]
##     window/size/viewport_width=800
##     window/size/viewport_height=360
##   錄影固定用專案設定的大小（--resolution 沒有用）；800×360 是橫拿手機時遊戲實際畫的格數，這樣錄下來一格對一格。
##   POP="gun,gat" OUT=輸出資料夾 xvfb-run -a -s "-screen 0 800x360x24" godot --path 副本 --rendering-driver opengl3 \
##     --write-movie 影片.avi --fixed-fps 30 -s 這個檔 -- --norotate --battle --seed=3 --nocine --at=-660,660 --grace=999 --allopt --calm
##   一次可以錄好幾個場面，之後由 pack.py 照格數切開。
## 輸出 OUT/<場面>.json：from、to＝影片的第幾格；cues＝聲音：s 檔名、t 第幾秒、g 音量（已含距離衰減）、r 音高、d 提早停掉的話響了幾秒；
##   一直在響的（引擎）是 loop：c＝[[秒, 音量, 音高]…]。發報機的聲音是當場產生的，存成 OUT/<場面>_n.wav。
##   stir＝有建築在垮的場面，每一幀 [秒, 磚石動得多厲害]（重量乘速度，平均到整棟，每秒幾公尺），給 fall_sync.py 量聲音和動畫對不對得上。

const STEP := 3                  # 引擎聲每幾格記一次

var me: Unit
var pilot: PlayerControl
var out := ""
var name_now := ""
var start := -1
var cues := []
var live := {}                   # 播放器 → 正在記的那一筆
var made := 0
var stir := []
var was := {}                    # 磚石 → 上一幀在哪
var hushed := false              # 電報頻道被 _site 占住

func cases() -> void:
	out = OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	bt._ended = true
	bt.hud.visible = false
	bt.events.set_process(false)
	bt.gun_recon.set_process(false)
	Game.settings.mus = 0.0
	Sound.i.apply_settings()
	me = bt.player
	pilot = bt.pilot
	pilot.targeting.auto = false      # 沒有指定目標的場面，砲朝鏡頭看的方向
	process_frame.connect(_listen)
	for s in OS.get_environment("POP").split(","):
		if has_method("do_" + s):
			seed(7)
			await call("do_" + s)
			_cut()
		else:
			print("［沒有這個場面］", s)

# ---- 記聲音 ----

func _roll(name: String) -> void:
	for p in Sound.i.find_children("*", "AudioStreamPlayer", true, false):
		if p.get_parent() == Sound.i and p.stream and not p.stream.get("loop"):
			p.stop()
	name_now = name
	start = Engine.get_process_frames()
	cues = []
	live = {}
	made = 0
	stir = []
	was = {}

func _cut() -> void:
	if name_now == "":
		return
	var now := Engine.get_process_frames()
	for c: Dictionary in cues:
		c.erase("_pos")
	var f := FileAccess.open("%s/%s.json" % [out, name_now], FileAccess.WRITE)
	f.store_string(JSON.stringify({"from": start, "to": now, "cues": cues}.merged({} if stir.is_empty() else {"stir": stir})))
	f.close()
	var heard := {}
	for c: Dictionary in cues:
		heard[c.s] = int(heard.get(c.s, 0)) + 1
	print("［%s］%d～%d 格，%.1f 秒：%s" % [name_now, start, now, (now - start) / 30.0, heard])
	name_now = ""

func _listen() -> void:
	if name_now == "":
		return
	var t := (Engine.get_process_frames() - start) / 30.0
	_watch(t)
	for p: AudioStreamPlayer in Sound.i.find_children("*", "AudioStreamPlayer", true, false):
		if p.bus != "Sfx" or p.stream == null:
			continue
		var c: Variant = live.get(p)
		var g := snappedf(db_to_linear(p.volume_db), 0.0001)
		var r := snappedf(p.pitch_scale, 0.0001)
		if p.stream.get("loop"):
			if p.playing and c == null:
				c = {"s": _name(p.stream), "loop": true, "c": [], "at": snappedf(p.get_playback_position(), 0.01)}
				live[p] = c
				cues.append(c)
			if c and int(t * 30.0) % STEP == 0:
				c.c.append([snappedf(t, 0.01), g if p.playing else 0.0, r])
			continue
		var pos := p.get_playback_position()
		if c and (not p.playing or pos < float(c._pos) - 0.001 or c.s != _name(p.stream, c.s)):
			var ran := t - float(c.t)
			if ran < p.stream.get_length() / float(c.r) - 0.08 and c.s == _name(p.stream, c.s):
				c["d"] = snappedf(ran, 0.01)
			live.erase(p)
			c = null
		if p.playing and c == null:
			c = {"s": _name(p.stream), "t": snappedf(t, 0.001), "g": g, "r": r, "_pos": pos}
			live[p] = c
			cues.append(c)
		elif c:
			c._pos = pos

## 正在垮的那一棟，磚石動得多厲害
func _watch(t: float) -> void:
	if bt.fx.ruins._ruins.is_empty():
		return
	var r: Object = bt.fx.ruins._ruins[-1]
	var sum := 0.0
	for q: Object in r.pieces:
		if was.has(q) and not q.gone:
			sum += q.mass * (q.pos as Vector3).distance_to(was[q]) * 30.0
		was[q] = q.pos
	stir.append([snappedf(t, 0.001), snappedf(sum / maxf(r.mass, 0.001), 0.001)])

func _name(s: AudioStream, keep := "") -> String:
	if s.resource_path != "":
		return s.resource_path.get_file().get_basename()
	if keep.begins_with("*"):
		return keep
	made += 1
	if s is AudioStreamWAV:
		(s as AudioStreamWAV).save_to_wav("%s/%s_%d.wav" % [out, name_now, made])
	return "*%s_%d" % [name_now, made]

# ---- 共用 ----

func _clear() -> void:
	bt.ai.set_process(false)
	pilot.targeting.foe = null
	if hushed:
		hushed = false
		Morse._free_at = 0.0
	if pilot.repair.working:
		pilot.repair.stop("")
	for k: String in me.parts:             # 前一個場面受的傷不要帶過來（會自己開始焊）
		var p: Part = me.parts[k]
		p.hp = p.max_hp
		p.down = false
	for u: Unit in bt.combat.units.duplicate():
		if u.pos.distance_to(me.pos) < 160.0 and u.get_meta("actor", false):
			bt.combat.units.erase(u)
			u.queue_free()
	bt.ai.rockets._shells.clear()

func _stand(x: float, z: float, yaw := 0.0) -> void:
	me.place(x, z, yaw)
	me.vel = Vector3.ZERO
	bt.rig.orbit = yaw
	bt.rig.pitch_off = -0.3
	bt.rig.zoom = 1.0

func _foe(id: String, off: Vector3, yaw := PI) -> Unit:
	var u: Unit = bt.spawn(id, me.pos.x + off.x, me.pos.z + off.z, yaw)
	u.set_meta("actor", true)
	bt.combat.units.append(u)
	bt.ai.join(u, bt.ai.new_squad("演員", {"r": [[u.pos.x, u.pos.z]]}))
	return u

func _slot(kind: String) -> PlayerControl.Slot:
	return pilot.slots.filter(func(s: PlayerControl.Slot) -> bool: return s.kind == kind)[0]

func _aim(u: Unit, part := "hull") -> void:
	pilot.targeting.pick(u, part)

## 空曠的草地：前後左右都沒有東西擋著
const FIELD := Vector2(-660.0, 660.0)

func _field(settle := 70) -> void:
	_clear()
	_stand(FIELD.x, FIELD.y)
	await wait(settle)

# ---- 場面 ----

func do_gun() -> void:
	await _field(5)
	var u := _foe("mob_pz3", Vector3(3, 0, 34), PI * 0.8)
	_aim(u)
	await wait(75)
	_roll("gun")
	await seconds(0.8)
	_slot("can").want = 1.0
	await seconds(5.2)

func do_gat() -> void:
	await _field(5)
	var u := _foe("mob_pz3", Vector3(3, 0, 32), PI * 0.7)
	_aim(u)
	await wait(75)
	_roll("gat")
	await seconds(0.6)
	for i in 90:
		_slot("gat").want = 0.21
		await process_frame
	await seconds(1.2)

func do_ping() -> void:
	await _field(5)
	var u := _foe("mob_tm", Vector3(2, 0, 34), PI)
	_aim(u)
	await wait(75)
	_roll("ping")
	for k in 3:
		await seconds(0.7)
		var at := u.hull().center() + Vector3(0.6 * k - 0.6, 0.6, -2.4)
		bt.shots.fire(me, me.turret_point(Vector3(-1.4, 0.6, 3.6)), at, 0.0, 260.0, 20.0, 5.0, true)
	await seconds(1.6)

func do_kill() -> void:
	await _field(5)
	var u := _foe("mob_pz3", Vector3(3, 0, 32), PI * 0.8)
	_aim(u)
	await wait(75)
	u.hull().hp = 1.0
	_roll("kill")
	await seconds(0.8)
	_slot("can").want = 1.0
	await seconds(4.6)

func do_part() -> void:
	await _field(5)
	var u := _foe("totengraeber_ausf_a", Vector3(4, 0, 26), PI * 0.8)
	_aim(u)
	await wait(75)
	_roll("part")
	await seconds(0.8)
	for k: String in ["legRF", "legLF"]:
		if u.parts.has(k):
			bt.combat.break_part(u.parts[k], Vector3(0.3, 0, 1))
			await seconds(2.2)
	await seconds(1.0)

func do_walk() -> void:
	await _field()
	bt.dev_walk = 5.0
	await wait(20)
	_roll("walk")
	await seconds(4.0)
	bt.dev_walk = 0.0

func do_tree() -> void:
	_clear()
	var i := _first("oak_a")
	var p: Dictionary = bt.map.prop_info[i]
	_stand(p.x + 4.0, p.z - 9.0)
	await wait(75)
	_roll("tree")
	await seconds(0.7)
	bt.combat.hit_prop(i, Vector3(p.x + 0.6, Gfx.height(p.x, p.z) + 1.4, p.z - 0.4), 90.0, true, false, Vector3(0.8, 0, 0.5))
	await seconds(3.8)

## 打爛場景物件：站在旁邊，主砲一塊一塊打過去。many＝連成一排的打幾塊
const LOW := Vector2(0.3, -0.2)      # 高的建築：鏡頭繞到旁邊、壓低一點，才看得到整棟（玩家自己滑也做得到）

func _smash(name: String, i: int, back := 14.0, many := 1, sec := 3.2, look := Vector2.ZERO) -> void:
	_clear()
	var p: Dictionary = bt.map.prop_info[i]
	var way := _open_side(p, back)
	var list := [i]
	while list.size() < many:            # 接著打旁邊那一塊
		var last: Dictionary = bt.map.prop_info[list.back()]
		var next := -1
		var near := 9.0
		for k in bt.map.props_near(last.x, last.z):
			var q: Dictionary = bt.map.prop_info[k]
			var d := Vector2(q.x - last.x, q.z - last.z).length()
			if k not in list and bt.map.props[k] != null and TreeFall.species(bt.map.props[k]) == TreeFall.species(bt.map.props[i]) and d < near:
				near = d
				next = k
		if next < 0:
			break
		list.append(next)
	_stand(p.x + way.x * back, p.z + way.y * back, atan2(-way.x, -way.y))
	bt.rig.orbit += look.x
	bt.rig.pitch_off += look.y
	await wait(75)
	_roll(name)
	await seconds(0.8)
	for k: int in list:
		var q: Dictionary = bt.map.prop_info[k]
		var at := Vector3(q.x, Gfx.height(q.x, q.z) + 1.0, q.z)
		var from := me.turret_point(Vector3(-1.4, 0.6, 3.6))
		var dir := (at - from).normalized()
		Gunfire.sound(from, Gunfire.MEDIUM, true)
		Gunfire.fire(bt.fx, from, dir, Gunfire.MEDIUM)
		await seconds(0.1)
		bt.combat.hit_prop(k, at - dir * 0.8, 9000.0, true, false, dir)
		await seconds(1.5 if many > 1 else 0.0)
	await seconds(sec)

## 地圖上第 n 個這種物件是第幾號。每次現查：地圖一改，編號就會跑掉
func _first(kind: String, n := 0) -> int:
	for i in bt.map.props.size():
		var m := bt.map.props[i] as MeshInstance3D
		if m and m.mesh.resource_path.get_file().begins_with(kind):
			if n == 0:
				return i
			n -= 1
	return -1

## 從哪一邊看過去比較空：試 16 個方向，挑旁邊東西最少的
func _open_side(p: Dictionary, back: float) -> Vector2:
	var best := Vector2(0, -1)
	var score := INF
	for k in 16:
		var d := Vector2.from_angle(TAU * k / 16.0)
		var n := 0.0
		for i in bt.map.props_near(p.x + d.x * back * 0.7, p.z + d.y * back * 0.7, 3):
			var q: Dictionary = bt.map.prop_info[i]
			if bt.map.props[i] == null or q == p:
				continue
			n += maxf(0.0, 9.0 - Vector2(q.x - p.x - d.x * back, q.z - p.z - d.y * back).length())
			n += maxf(0.0, 6.0 - Vector2(q.x - p.x - d.x * back * 1.6, q.z - p.z - d.y * back * 1.6).length())
			if back > 25.0:          # 高的建築站得遠：中間也不要有樹籬擋著
				for m: float in [0.35, 0.55, 0.75]:
					n += maxf(0.0, 6.0 - Vector2(q.x - p.x - d.x * back * m, q.z - p.z - d.y * back * m).length()) * 2.0
		n += absf(Gfx.height(p.x + d.x * back, p.z + d.y * back) - Gfx.height(p.x, p.z)) * 2.0
		if n < score:
			score = n
			best = d
	_crowd = score
	return best

func do_hedge() -> void: await _smash("hedge", _row("hedge"), 13.0, 3)
func do_wall() -> void: await _smash("wall", _row("stone"), 13.0, 3)
func do_crates() -> void: await _smash("crates", _first("crates"))
func do_church() -> void: await _smash("church", _first("church"), 38.0, 1, 5.0, LOW)
func do_windmill() -> void: await _smash("windmill", _first("windmill"), 27.0, 1, 5.0, LOW * Vector2(-1, 1))
func do_bunker() -> void: await _smash("bunker", _first("ammo_bunker"), 20.0, 1, 5.0)
func do_grove() -> void: await _smash("grove", _first("grove"), 20.0)

## 站在 (x, z) 的 a 方向、退 back 公尺，朝它看。zoom、low＝鏡頭遠近與俯角；turn＝鏡頭再往旁邊轉多少，讓高的東西往畫面旁邊倒，不是往裡面倒
func _view(x: float, z: float, a: float, back: float, zoom: float, low: float, turn := 0.0) -> void:
	_clear()
	_stand(x + sin(a) * back, z + cos(a) * back, a + PI)
	bt.rig.orbit += turn
	bt.rig.zoom = zoom
	bt.rig.pitch_off = low
	hushed = true
	Morse._free_at = Sound.i.clock() + 60.0      # 先占住電報頻道：敵人這時發現座機，電報聲會疊在坍塌的尾音上，聽不出聲音收在哪裡
	await wait(75)

## 地圖上第 n 座這種建築（file＝單位檔名）：站在它的第 side 個方向（0＝正面，每 45 度一個），整座都看得到
func _site(file: String, side: float, back: float, zoom: float, low: float, turn := 0.0, n := 0) -> Unit:
	var u: Unit = bt.combat.units.filter(func(x: Unit) -> bool: return x.scene_file_path.get_file().get_basename() == file)[n]
	await _view(u.pos.x, u.pos.z, u.yaw + TAU * side / 8.0, back, zoom, low, turn)
	return u

## 主砲打一發，部位 part 的耐久只剩最後一點：主體打穿、油罐打爆都是殉爆。up＝打在離地多高，沒給就瞄那個部位
func _breach(u: Unit, up := NAN, part := "hull") -> void:
	var p: Part = u.parts[part]
	p.hp = 1.0
	var from := me.turret_point(Vector3(-1.4, 0.6, 3.6))
	Gunfire.sound(from, Gunfire.MEDIUM, true)
	bt.shots.fire(me, from, p.aim_point() if is_nan(up) else u.pos + Vector3(0, up, 0), 0.0, 260.0, 999.0, 900.0, true)

func do_bunker_fall() -> void:
	var u := await _site("emp_c677", 7, 18.0, 0.8, -0.3)
	_roll("bunker_fall")
	await seconds(0.8)
	_breach(u, 1.6)
	await seconds(7.2)

func do_post_fall() -> void:
	var u := await _site("gefechtsstand", 7, 22.0, 1.0, -0.42)
	_roll("post_fall")
	await seconds(0.8)
	_breach(u, 3.0)
	await seconds(7.7)

## 兩種毀法：用打的要先轟開裝甲百葉、再打掉裡面的計算機（失去戰力，建築還站著）；貼在牆邊的炸藥引爆，整座垮掉
func do_post_soft() -> void:
	var u := await _site("emp_fcp", 4.5, 19.0, 0.75, -0.35)      # 弱點在背後（朝陸地）的散熱口
	bt.beach.set_process(false)           # 這裡在灘頭機槍的射程內，流彈的叮叮聲會混進坍塌的尾音
	var c := Demolition.Charge.new()
	c.unit = u
	c.at = (u.get_node(u.data.root) as Node3D).global_transform * Vector3(-4.4, 0, -5.0)
	c.at.y = Gfx.height(c.at.x, c.at.z) + 0.05
	c.fuse = 7.4
	c.node = Support.crate()
	c.node.scale = Vector3.ONE * 0.7
	c.node.position = c.at
	bt.view.world.add_child(c.node)
	bt.pilot.demolition._live.append(c)
	_roll("post_soft")
	await seconds(0.8)
	await _snipe(u.parts.shut)
	await seconds(1.7)
	await _snipe(u.parts.comp)
	await seconds(10.4)
	bt.beach.set_process(true)

## 主砲打一發，直接把這個部位打掉（鏡頭站的位置不一定射得到，所以不飛砲彈，只有砲口火光與命中）
func _snipe(p: Part) -> void:
	p.hp = 1.0
	var from := me.turret_point(Vector3(-1.4, 0.6, 3.6))
	var dir := from.direction_to(p.center())
	Gunfire.sound(from, Gunfire.MEDIUM, true)
	Gunfire.fire(bt.fx, from, dir, Gunfire.MEDIUM)
	await seconds(0.1)
	bt.combat.hurt(p, 999.0, 900.0, -dir, dir, p.center(), true, true)

func do_hangar_fall() -> void:
	var u := await _site("flugzeughalle", 1, 42.0, 1.2, -0.46, 0.0, 1)
	_roll("hangar_fall")
	await seconds(0.8)
	_breach(u, 4.0)
	await seconds(8.7)

func do_tower_fall() -> void:
	var u := await _site("emp_wach", 7, 16.0, 0.75, -0.4, 0.5, 3)
	_roll("tower_fall")
	await seconds(0.8)
	_breach(u)
	await seconds(6.7)

func do_radar_fall() -> void:
	var u := await _site("radarstation", 1, 20.0, 0.8, -0.42, -0.5)
	_roll("radar_fall")
	await seconds(0.8)
	_breach(u)
	await seconds(7.2)

func do_fuel_blow() -> void:
	var u := await _site("treibstofflager", 1.7, 23.0, 0.9, -0.38, 0.0, 1)
	_roll("fuel_blow")
	await seconds(0.8)
	_breach(u, NAN, "tank")
	await seconds(7.2)

## 這張地圖上沒有導彈井，放一座在空地上
func do_silo_blow() -> void:
	var u: Unit = bt.spawn("raketensilo", FIELD.x, FIELD.y + 30.0, PI)
	bt._dig([u])
	bt.combat.units.append(u)
	await _site("raketensilo", 5, 19.0, 0.8, -0.32)
	_roll("silo_blow")
	await seconds(0.8)
	_breach(u)
	await seconds(6.2)

func do_ammo_blow() -> void:
	var i := _first("ammo_bunker")
	var p: Dictionary = bt.map.prop_info[i]
	await _view(p.x, p.z, TAU * 2.5 / 8.0, 19.0, 0.8, -0.35)
	_roll("ammo_blow")
	await seconds(0.8)
	var from := me.turret_point(Vector3(-1.4, 0.6, 3.6))
	var dir := (Vector3(p.x, Gfx.height(p.x, p.z) + 2.0, p.z) - from).normalized()
	Gunfire.sound(from, Gunfire.MEDIUM, true)
	Gunfire.fire(bt.fx, from, dir, Gunfire.MEDIUM)
	await seconds(0.1)
	bt.combat.hit_prop(i, Vector3(p.x, Gfx.height(p.x, p.z) + 1.5, p.z), 9000.0, true, false, dir)
	await seconds(6.6)

## 鏡頭離開座機，自己擺：從 at 看向 to，fov＝上下幾度。結束要叫 bt.rig.set_process(true)
func _film(at: Vector3, to: Vector3, fov: float) -> void:
	bt.rig.set_process(false)
	var cam: Camera3D = bt.rig.view.camera
	cam.global_transform = Transform3D(Basis.looking_at(to - at), at)
	cam.fov = fov

## 地圖上的重砲陣地照戰場的規則對座機打一輪（battle/theater.gd），鏡頭在陣地旁邊。先靠近看砲管抬起來、第一門開火，再退遠看砲彈飛出去和另外兩門開火
func do_gun_lay() -> void:
	_clear()
	var guns: Array = bt.combat.units.filter(func(x: Unit) -> bool: return str(x.data.get("eid", "")) == "sfh")
	var u: Unit = guns[0]                 # 最旁邊那一門
	var ahead := Vector3(sin(u.yaw), 0, cos(u.yaw))
	var side := Vector3(ahead.z, 0, -ahead.x)      # 往沒有別門砲的那一邊
	var spot: Vector3 = u.pos + ahead * 195.0      # 近到砲彈從真的砲口出去、看得到砲口火光（theater.gd 的 SEEN），遠到打得到
	_stand(spot.x, spot.z, atan2(-ahead.x, -ahead.z))
	var grp: String = bt.ai.brain(u).squad.name
	bt.ai.grace = 0.0
	bt.ai.set_process(true)
	hushed = true
	Morse._free_at = Sound.i.clock() + 60.0
	bt.theater._arty = 30.0
	for i in 60:
		_lay_shot(u.pos, ahead, side, 0.0)
		await process_frame
	bt.theater._turn = ["甲砲兵陣地", "乙砲兵陣地", "丙砲兵陣地"].find(grp) - 1
	bt.theater._arty = 7.0
	_roll("gun_lay")
	for i in 390:
		bt.ai.force_report()
		for x: Unit in bt.combat.units:       # 別的砲看到座標也會打，天上會多出不相干的砲彈
			if x not in guns:
				bt.ai.brain(x).cooldown = 9.0
		for k: String in me.parts:
			me.parts[k].hp = me.parts[k].max_hp
		_lay_shot(u.pos, ahead, side, smoothstep(7.8, 9.2, i / 30.0))
		await process_frame
	bt.ai.set_process(false)
	bt.rig.set_process(true)

func _lay_shot(at: Vector3, ahead: Vector3, side: Vector3, k: float) -> void:
	_film((at + side * 24.0 + ahead * 4.0 + Vector3(0, 7, 0)).lerp(at + side * 48.0 - ahead * 14.0 + Vector3(0, 16, 0), k), (at + ahead * 2.0 + Vector3(0, 3, 0)).lerp(at + ahead * 17.0 + Vector3(0, 26, 0), k), lerpf(34.0, 61.0, k))

## 瓦勒岬的海岸砲齊射：鏡頭在最近那一門的側前方，看得到砲口的火和旁邊那幾門
func do_coast_fire() -> void:
	_clear()
	var guns: Array = bt.combat.units.filter(func(x: Unit) -> bool: return str(x.data.get("eid", "")) == "m272")
	guns.sort_custom(func(a: Unit, b: Unit) -> bool: return a.pos.x < b.pos.x)
	var u: Unit = guns[int(OS.get_environment("GUN")) if OS.has_environment("GUN") else 1]
	var ahead := Vector3(sin(u.yaw), 0, cos(u.yaw))
	var side := Vector3(ahead.z, 0, -ahead.x) * (signf(OS.get_environment("SIDE").to_float()) if OS.has_environment("SIDE") else 1.0)
	_stand(u.pos.x - ahead.x * 60.0, u.pos.z - ahead.z * 60.0)      # 座機在砲的後面，不會入鏡
	for x: Unit in guns:
		x.wake()
	var wait := {}
	for i in guns.size():
		wait[guns[i]] = 36 + 7 * i
	for i in 30 + 180:
		if i == 30:
			_roll("coast_fire")
		_film(u.pos + side * 21.0 + ahead * 19.0 + Vector3(0, 6.5, 0), u.pos + ahead * 5.0 + Vector3(0, 3.6, 0), 50.0)
		for x: Unit in guns:
			if i == int(wait[x]) + 30:
				var b: EnemyAI.Brain = bt.ai.brain(x)
				var m := b.muzzle.global_position
				var dir := GunLay.bore(b.muzzle)
				var to := x.pos + Vector3(sin(x.yaw), 0, cos(x.yaw)) * 420.0
				bt.ai.rockets.lob(x, m, dir, Vector3(to.x, 0.0, to.z), 6.0, true, 0.0, 0.0)
				x.recoil = 1.0
				Sound.i.artillery(m, 1.6)
				Gunfire.lob(bt.fx, m, dir, "coast")
		await process_frame
	bt.rig.set_process(true)

## 大黃蜂過來打座機。鏡頭拉遠，慢慢跟著它轉
func do_hornet() -> void:
	await _field()
	bt.ai.grace = 0.0
	hushed = true
	Morse._free_at = Sound.i.clock() + 60.0
	bt.events.raid.send(["hornisse"], me.pos + Vector3(0, 0, 110), 70.0)
	var u: Unit = bt.events.raid.squad.alive_members()[-1]
	u.set_meta("actor", true)
	bt.ai.set_process(true)
	var a := 0.0
	var gap := []
	for i in 540:
		if i == 60:
			_roll("hornet")
		for k: String in me.parts:
			me.parts[k].hp = me.parts[k].max_hp
		if i >= 60 and i % 30 == 0:
			gap.append(roundi(Vector2(u.pos.x - me.pos.x, u.pos.z - me.pos.z).length()))
		a += clampf(angle_difference(a, atan2(u.pos.x - me.pos.x, u.pos.z - me.pos.z)) * 0.06, -0.014, 0.014)
		var to := Vector3(sin(a), 0, cos(a))
		_film(me.pos - to * 34.0 + Vector3(0, 9, 0), me.pos + to * 20.0 + Vector3(0, 8.5, 0), 40.0)
		await process_frame
	bt.ai.set_process(false)
	bt.rig.set_process(true)
	print("［距離］每秒量一次，水平幾公尺：", gap)

## 找一排連著的（至少五塊），而且旁邊站得開
func _row(kind: String) -> int:
	var best := -1
	var score := INF
	for i in bt.map.props.size():
		if bt.map.props[i] == null or TreeFall.species(bt.map.props[i]) != kind:
			continue
		var p: Dictionary = bt.map.prop_info[i]
		var n := 0
		for k in bt.map.props_near(p.x, p.z):
			if bt.map.props[k] != null and TreeFall.species(bt.map.props[k]) == kind and Vector2(bt.map.prop_info[k].x - p.x, bt.map.prop_info[k].z - p.z).length() < 11.0:
				n += 1
		if n < 5:
			continue
		_open_side(p, 13.0)
		if _crowd < score:
			score = _crowd
			best = i
	return best

var _crowd := 0.0

func do_drum() -> void:
	await _field()
	_roll("drum")
	await seconds(0.8)
	bt.fx.boom(me.pos + Vector3(2, 1, 16), 1.6)
	await seconds(3.4)

func do_smoke() -> void:
	await _field()
	pilot.smoke_left = 2
	combat_ready()
	_roll("smoke")
	await seconds(0.7)
	pilot.controls.button_down.emit("smoke")
	await seconds(2.2)
	me.vel = Vector3.ZERO
	for k in 150:                      # 放完往前走幾步：看煙牆留在原地、兩側一路拖出煙來
		pilot.controls.stick = Vector2(0, -0.7) if k < 90 else Vector2.ZERO
		await wait(1)

func do_shell() -> void:
	await _field()
	_slot("can").shells = {"ap": 20, "he": 10, "apds": 5}
	_roll("shell")
	for k in 2:
		await seconds(0.7)
		pilot.controls.button_down.emit("shell")
	await seconds(1.4)

## 海岸砲台、兩個觀測所的空拍：同一條路線各錄新舊一次，比地圖上多了什麼
func do_sites() -> void:
	_clear()
	bt.ai.set_process(false)
	bt.theater.set_process(false)
	me.visible = false
	me.set_process(false)            # 藏起來的座機跟著鏡頭跑，不是真的在走，不要有腳步聲
	me.set_physics_process(false)
	_fly(SITES[0], 0.0)
	await wait(40)
	Game.settings.mus = 1.0          # 戰場音樂照遊戲的大小
	Sound.i.apply_settings()
	Sound.i._music["combat"].seek(40.0)
	_roll("sites")
	for s: Array in SITES:
		var n := int(float(s[0]) * 30.0)
		for k in n:
			_fly(s, float(k) / n)
			await wait(1)
	_cut()
	Game.settings.mus = 0.0
	Sound.i.apply_settings()
	me.visible = true
	me.set_process(true)
	me.set_physics_process(true)
	bt.theater.set_process(true)
	bt.rig.set_process(true)

## 空拍的路線：[幾秒, 鏡頭起點, 鏡頭終點, 看的地方起點, 終點, 視角]，都是 (x, 離地多高, z)
const SITES := [
	[11.0, Vector3(-625, 50, -640), Vector3(-330, 46, -625), Vector3(-560, 0, -735), Vector3(-385, 0, -715), 48.0],
	[6.0, Vector3(-540, 13, -676), Vector3(-448, 9, -676), Vector3(-560, 3, -716), Vector3(-404, 3, -706), 58.0],
	[5.0, Vector3(-55, 30, -515), Vector3(-120, 28, -525), Vector3(-88, 0, -568), Vector3(-92, 0, -572), 48.0],
	[5.0, Vector3(612, 34, -640), Vector3(528, 32, -622), Vector3(566, 0, -690), Vector3(560, 0, -690), 48.0],
]

func _fly(s: Array, k: float) -> void:
	var up := func(p: Vector3) -> Vector3: return Vector3(p.x, Gfx.height(p.x, p.z) + p.y, p.z)
	var at: Vector3 = up.call(s[1]).lerp(up.call(s[2]), smoothstep(0.0, 1.0, k))
	at.y = maxf(at.y, Gfx.height(at.x, at.z) + 3.0)
	var to: Vector3 = up.call(s[3]).lerp(up.call(s[4]), smoothstep(0.0, 1.0, k))
	_film(at, to, s[5])
	me.pos = Vector3(to.x, Gfx.height(to.x, to.z), to.z)
	bt.map.grass.follow(to)

## 海岸砲台的彈藥庫殉爆：站在卸彈藥的路上看過去
func do_ammo_607() -> void:
	var i := _first("ammo_607", 1)
	var p: Dictionary = bt.map.prop_info[i]
	await _view(p.x, p.z, 0.35, 30.0, 0.95, -0.36, 0.25)
	_roll("ammo_607")
	await seconds(0.8)
	var from := me.turret_point(Vector3(-1.4, 0.6, 3.6))
	var dir := (Vector3(p.x, Gfx.height(p.x, p.z) + 2.0, p.z) - from).normalized()
	Gunfire.sound(from, Gunfire.MEDIUM, true)
	Gunfire.fire(bt.fx, from, dir, Gunfire.MEDIUM)
	await seconds(0.1)
	bt.combat.hit_prop(i, Vector3(p.x, Gfx.height(p.x, p.z) + 1.5, p.z), 9000.0, true, false, dir)
	await seconds(8.0)

## 一小段戰鬥，音樂照遊戲原本的大小開著：走路、機砲連射、主砲、敵方機槍與爆炸
func do_fight() -> void:
	await _field(5)
	var u := _foe("mob_pz3", Vector3(3, 0, 34), PI * 0.8)
	var mg := _foe("emp_fmg", Vector3(-16, 0, 34), PI)
	await wait(75)
	Game.settings.mus = 1.0
	Sound.i.apply_settings()
	Sound.i._music["combat"].seek(40.0)      # 新舊兩版從曲子的同一個地方開始
	_roll("fight")
	for k in 75:
		pilot.controls.stick = Vector2(0, -0.6)
		await wait(1)
	pilot.controls.stick = Vector2.ZERO
	_aim(u)
	await seconds(0.8)
	for k in 96:
		_slot("gat").want = 0.21
		await wait(1)
	await seconds(0.4)
	for k in 5:
		bt.shots.fire(mg, mg.pos + Vector3(0, 1.2, -1.4), me.hull().center() + Vector3(2.4, -0.6, 0), 0.04, 200.0, 12.0, 0.1)
		Gunfire.sound(mg.pos + Vector3(0, 1.2, -1.4), Gunfire.MG, false)
		await seconds(0.12)
	_slot("can").want = 1.0
	await seconds(1.6)
	bt.fx.boom(me.pos + Vector3(-9, 1, 20), 1.4)
	for k in 60:
		_slot("gat").want = 0.21
		await wait(1)
	await seconds(1.0)
	_cut()
	Game.settings.mus = 0.0
	Sound.i.apply_settings()

func do_missile() -> void:
	await _field(5)
	var u := _foe("mob_pz3", Vector3(3, 0, 40), PI * 0.8)
	_aim(u)
	await wait(75)
	_roll("missile")
	await seconds(0.8)
	pilot._back_want = true
	await seconds(4.5)

# 近距離重火力組：錄的時候要先把武器裝上去
#   --mod=armR:sct,armL:flm,back:mrl → POP=sct,flm,mrl　　--mod=armR:pil,armL:flm → POP=pil

## 釘住靶子、不讓它壞掉，一直打到場面演完
func _hold(u: Unit, at: Vector3, yaw: float) -> void:
	u.place(at.x, at.z, yaw)
	u.vel = Vector3.ZERO
	for k: String in u.parts:
		u.parts[k].hp = maxf(u.parts[k].hp, 1e5)

func do_sct() -> void:
	await _field(5)
	var at := me.pos + Vector3(2, 0, 22)
	var u := _foe("mob_pz3", at - me.pos, PI * 0.5)
	_aim(u)
	await wait(75)
	_roll("sct")
	for i in 180:
		_hold(u, at, PI * 0.5)
		if i >= 24 and i < 120:
			_slot("sct").want = 1.0
		await process_frame

func do_flm() -> void:
	await _field(5)
	var at := me.pos + Vector3(2, 0, 19)
	var u := _foe("mob_pz3", at - me.pos, PI * 0.7)
	_aim(u)
	await wait(75)
	_roll("flm")
	for i in 180:
		_hold(u, at, PI * 0.7)
		if i >= 24 and i < 90 or i >= 120 and i < 155:
			_slot("flm").want = 0.21
		await process_frame

func do_pil() -> void:
	await _field(5)
	var at := me.pos + Vector3(1.6, 0, 13)
	var u := _foe("mob_pz3", at - me.pos, PI * 0.5)
	_aim(u)
	await wait(75)
	bt.rig.orbit = 1.05               # 從側面看，鋼樁才不會被自己擋住
	await wait(40)
	_roll("pil")
	for i in 210:
		_hold(u, at, PI * 0.5)
		if i < 200 and me.pos.z < at.z - 7.0:          # 走到貼身
			me.pos.z += 0.16
		elif i < 200:
			_slot("pil").want = 1.0
		await process_frame

func do_mrl() -> void:
	await _field(5)
	var at := me.pos + Vector3(2, 0, 50)
	var u := _foe("mob_pz3", at - me.pos, PI * 0.8)
	_aim(u)
	await wait(75)
	_roll("mrl")
	for i in 190:
		_hold(u, at, PI * 0.8)
		pilot._back_want = i == 24
		await process_frame

func do_repair() -> void:
	await _field()
	for k: String in ["cannon", "legL"]:
		me.parts[k].hp = me.parts[k].max_hp * 0.55
	await wait(5)
	_roll("repair")
	await seconds(0.5)
	pilot.controls.button_down.emit("repair")
	await seconds(9.0)

func do_charge() -> void:
	_clear()
	var u := nearest("battgen")
	_beside(u)
	await wait(75)
	_roll("charge")
	await seconds(0.4)
	pilot.controls.button_down.emit("charge")
	await seconds(3.4)
	var c := Vector2(u.pos.x, u.pos.z)
	var d := (Vector2(me.pos.x, me.pos.z) - c).normalized()
	bt.rig.orbit = atan2(d.x, d.y) + PI
	for i in 120:                    # 裝好就退開，鏡頭一路跟著
		var p := c + d * (12.0 + i * 0.12)
		me.place(p.x, p.y, atan2(-d.x, -d.y))
		await process_frame
	await seconds(6.6)

func combat_ready() -> void:
	bt.combat.player_smoke_until = 0.0

## 站到目標背後、離牆約 3 公尺（和 tests/demolition.gd 同一種量法）
func _beside(u: Unit) -> void:
	var f := (u.get_node(u.data.root) as Node3D).global_transform.basis.z
	var d := -Vector2(f.x, f.z).normalized()
	for r in range(2, 60):
		_stand(u.pos.x + d.x * r, u.pos.z + d.y * r, atan2(-d.x, -d.y))
		if pilot.demolition.gap(u) >= 3.0:
			break

func do_mg() -> void:
	await _field(5)
	var u := _foe("emp_fmg", Vector3(2, 0, 30), PI)
	await wait(75)
	_roll("mg")
	await seconds(0.5)
	for k in 9:
		for n in 2:
			bt.shots.fire(u, u.pos + Vector3(0, 1.2, -1.4), me.hull().center() + Vector3(2.4, -0.6, 0), 0.04, 200.0, 12.0, 0.1)
		Gunfire.sound(u.pos + Vector3(0, 1.2, -1.4), Gunfire.MG, false)
		await seconds(0.12)
	await seconds(1.6)

func do_foegun() -> void:
	await _field(5)
	var u := _foe("emp_flak88", Vector3(4, 0, 44), PI)
	await wait(75)
	_roll("foegun")
	for k in 2:
		await seconds(0.8)
		bt.shots.fire(u, u.pos + Vector3(0, 2.0, -3.6), me.pos + Vector3(5.0, 0.0, 4.0), 0.0, 260.0, 60.0, 0.1, true)
		Gunfire.sound(u.pos + Vector3(0, 2.0, -3.6), Gunfire.HEAVY, false)
		await seconds(1.0)
	await seconds(1.6)

func do_howitzer() -> void:
	await _field(5)
	var u := _foe("emp_sfh", Vector3(20, 0, 130), PI)
	await wait(70)
	_roll("howitzer")
	await seconds(0.3)
	Sound.i.artillery(u.pos, 1.3)
	bt.ai.rockets.launch(u, u.pos + Vector3(0, 3, 0), me.pos + Vector3(6, 0, 12), 0.95, true, 3.0, 5.0)
	await seconds(9.0)

func do_rockets() -> void:
	await _field(5)
	var u := _foe("emp_nw41", Vector3(30, 0, 95), PI)
	await wait(70)
	Sound.i._alerts.clear()
	Sound.i._alert_free = 0.0
	_roll("rockets")
	await seconds(0.3)
	Sound.i.alert("howl", 0.32)
	await seconds(0.7)
	for k in 6:
		bt.ai.rockets.launch(u, u.pos + Vector3(0, 2, 0), me.pos + Vector3(7.0 - k * 2.0, 0, 11.0 + k % 3 * 2.0), 0.75)
		await seconds(0.45)
	await seconds(5.0)

func do_raid() -> void:
	await _field()
	bt.ai.grace = 0.0
	Sound.i._alerts.clear()
	Sound.i._alert_free = 0.0
	bt.events.raid.send(["geier"], me.pos + Vector3(0, 0, 120), 120.0)
	var u: Unit = bt.events.raid.squad.alive_members()[-1]
	u.set_meta("actor", true)
	bt.ai.set_process(true)
	_roll("raid")
	Sound.i.alert("siren")
	await seconds(1.0)
	u.place(me.pos.x, me.pos.z + 95.0, PI)
	bt.ai.brain(u).mem.state = "dive"
	for i in 240:
		me.hull().hp = me.hull().max_hp
		await process_frame
	bt.ai.set_process(false)

func do_heli() -> void:
	await _field()
	bt.ai.grace = 0.0
	bt.events.raid.send(["hornisse"], me.pos + Vector3(0, 0, 110), 80.0)
	(bt.events.raid.squad.alive_members()[-1] as Unit).set_meta("actor", true)
	bt.ai.set_process(true)
	_roll("heli")
	for i in 210:
		me.hull().hp = me.hull().max_hp
		await process_frame
	bt.ai.set_process(false)

func do_drop() -> void:
	_clear()
	_stand(60.0, 760.0)
	var cell := MapGeo.cell_of(me.pos)
	bt.support.send("drop", cell.x, cell.y)
	var f: Support.Flight = bt.support._flights.back()
	f.hp = 1e6
	f.node.position = Vector3(f.target.x, Gfx.height(f.target.x, f.target.z) + Support.ALTITUDE, f.target.z) - f.dir * 60.0
	_stand(f.target.x + 6.0, f.target.z - 14.0)
	await wait(8)
	_roll("drop")
	for i in 300:
		await process_frame
		if not bt.support._crates.is_empty() and not bool(bt.support.supplies()[-1].falling):
			break
	await seconds(1.2)
	var at: Vector3 = bt.support.supplies()[-1].at
	_stand(at.x, at.z)
	await seconds(1.4)

func do_train() -> void:
	_clear()
	Sound.i._alerts.clear()
	Sound.i._alert_free = 0.0
	bt.ai.set_process(true)
	bt.events._run("train")
	Sound.i._alerts.clear()
	Sound.i._alert_free = 0.0
	var tz: ArmoredTrain = bt.events._train
	if tz == null:
		print("［train］派不出列車")
		return
	var head: Unit = (tz.rakes[0] as ArmoredTrain.Rake).cars[0].unit
	for i in 60:
		me.hull().hp = me.hull().max_hp
		await process_frame
	var way := Vector2(sin(head.yaw), cos(head.yaw))
	_stand(head.pos.x + way.x * 26.0 + way.y * 17.0, head.pos.z + way.y * 26.0 - way.x * 17.0)
	bt.rig.orbit = atan2(-way.y, way.x)
	await wait(40)
	_roll("train")
	Sound.i.alert("horn", 0.14, 0.92)
	for i in 210:
		me.hull().hp = me.hull().max_hp
		await process_frame
	bt.ai.set_process(false)

func do_railgun() -> void:
	var gun: RailGun = bt.ai.rail_gun
	var u := gun.unit
	_clear()
	_stand(u.pos.x + 16.0, u.pos.z - 26.0, -0.35)
	bt.ai.set_process(true)
	await wait(60)
	_roll("railgun")
	await seconds(2.0)
	Sound.i.artillery(u.pos, 1.8)
	bt.fx.boom(u.pos + Vector3(0, 9, 12), 1.0)
	await seconds(4.0)
	bt.ai.set_process(false)

func do_fog() -> void:
	await _field()
	Sound.i._alerts.clear()
	Sound.i._alert_free = 0.0
	_roll("fog")
	await seconds(0.4)
	bt.events._run("weather")
	await seconds(5.6)
	bt.view.set_fog(-1.0, -1.0)
	bt.events.fog = false

func do_alerts() -> void:
	await _field()
	_roll("alerts")
	for k: Array in [["bell", 0.21], ["supply", 0.18], ["radio", 0.32], ["siren", 0.18], ["howl", 0.32]]:
		Sound.i._alerts.clear()
		Sound.i._alert_free = 0.0
		Sound.i.alert(k[0], k[1])
		await seconds(1.4)
	Sound.i._alerts.clear()
	Sound.i._alert_free = 0.0
	Sound.i.chime(true)
	await seconds(4.6)

func do_morse() -> void:
	await _field(5)
	var u := _foe("mob_pz3", Vector3(6, 0, 60), PI)
	await wait(70)
	_roll("morse")
	Morse.report(Morse.READY, Morse.who(u), me.pos, "演員", 0.4)
	await seconds(6.5)

## 只要聲音：一場混戰，拿來墊在候選聲音底下，聽聽看會不會被蓋掉
func do_battle() -> void:
	await _field(5)
	var list := []
	for k: Array in [["mob_pz3", 6, 45], ["mob_gw4c", -16, 60], ["emp_fmg", 18, 38], ["emp_pak40", -24, 70]]:
		list.append(_foe(k[0], Vector3(k[1], 0, k[2])))
	_aim(list[0])
	await wait(60)
	bt.ai.grace = 0.0
	for u: Unit in list:
		bt.ai.brain(u).squad.fighting = true
	bt.ai.set_process(true)
	_roll("battle")
	for i in 420:
		me.hull().hp = me.hull().max_hp
		for k: String in me.parts:
			me.parts[k].hp = me.parts[k].max_hp
		for u: Unit in list:
			if u.alive: u.hull().hp = u.hull().max_hp
		if i % 150 == 20: _slot("can").want = 1.0
		if i % 70 < 45: _slot("gat").want = 0.21
		await process_frame
	bt.ai.set_process(false)

## 開場的搶灘過場整段（battle/landing.gd），看外海的戰艦。單獨錄一批：演完座機會站在灘頭
func do_landing() -> void:
	_clear()
	bt.hud.visible = true
	await wait(20)
	var spot: Dictionary = bt.map.info.dz[int(OS.get_environment("DZ")) if OS.has_environment("DZ") else 1]
	Sound.i.hush(0.1)                      # 真的從基地出擊時，這裡只剩基地曲的尾巴
	await wait(15)
	RenderingServer.render_loop_enabled = not OS.has_environment("BLIND")      # 只要聲音時不畫（畫面用另一次錄的）。錄影一律 --fixed-fps，演出不受影響
	Game.settings.mus = 1.0                # 錄影平常不放音樂，這一段就是要聽配樂
	Sound.i.apply_settings()
	_roll("landing")                       # 要在過場開始前：_roll 會把正在響的都停掉，連配樂也會停
	bt.landing.start(float(spot.p[0]), str(spot.n))
	while bt.landing.active:
		await process_frame
	await seconds(1.0)
	bt.hud.visible = false

## 登陸艇載來的友軍戰車（battle/allied_tank.gd）：下跳板、拋掉涉水筒、邊開邊打、停在堤腳支援。過場演完才開始，所以和 landing 分開錄。DZ 選登陸點
func do_ashore() -> void:
	_clear()
	bt.hud.visible = false
	await wait(20)
	var spot: Dictionary = bt.map.info.dz[int(OS.get_environment("DZ")) if OS.has_environment("DZ") else 1]
	bt.landing.start(float(spot.p[0]), str(spot.n))
	await wait(5)
	bt.landing.skip()
	await wait(int(6.0 * 30))
	var mine: Array = bt.armour.tanks.filter(func(k: AlliedTank) -> bool: return k.kit == "sherman")            # 離座機最近的雪曼（邱吉爾太慢，要一分鐘才到堤腳）
	mine.sort_custom(func(a: AlliedTank, b: AlliedTank) -> bool: return a.position.distance_to(me.pos) < b.position.distance_to(me.pos))
	var tank: AlliedTank = mine[0]
	bt.hud.visible = false
	_roll("ashore")
	for i in 46 * 30:
		_film_tank(tank, i / 30.0)
		await process_frame

## 友軍戰車真的在打仗（battle/allied_armour.gd）：敵人會還手。分幾段錄（allies_1、allies_2…），pack_look.py 照 looks.json 的順序接起來，中間空等的不畫。
## 前三段跟著機槍正在掃雜魚的戰車，第四段是離開灘頭的，後三段是已經開到崖頂上的（MapGeo 的 z）
const ALLIES := [["mg", 6.0], ["mg", 6.0], ["mg", 6.0], ["push", 6.0], ["inland", 8.0], ["inland", 8.0], ["inland", 8.0]]
const INLAND := -700.0
func do_allies() -> void:
	_clear()
	await wait(20)
	var spot: Dictionary = bt.map.info.dz[int(OS.get_environment("DZ")) if OS.has_environment("DZ") else 1]
	bt.landing.start(float(spot.p[0]), str(spot.n))
	await wait(5)
	bt.landing.skip()
	bt.ai.set_process(true)
	var seen: Array[AlliedTank] = []
	for i in ALLIES.size():
		RenderingServer.render_loop_enabled = false            # 等戲的時候不畫（要配 --fixed-fps）
		if ALLIES[i][0] == "inland" and ALLIES[i - 1][0] != "inland":
			_beach_done()
		var k: AlliedTank = null
		var waited := 0
		while k == null and waited < 150 * 30:
			await process_frame
			waited += 1
			_keep_up()
			var pool: Array = bt.armour.tanks.filter(func(x: AlliedTank) -> bool: return x.ashore() and (_sweeping(x) if ALLIES[i][0] == "mg" else x.pushing and x.speed > 1.0 and (ALLIES[i][0] == "push" or x.position.z > INLAND)))
			var fresh := pool.filter(func(x: AlliedTank) -> bool: return not seen.has(x))
			if not fresh.is_empty(): k = fresh[0]
			elif not pool.is_empty() and waited > 8 * 30: k = pool[0]
		if k == null:
			print("［等不到］第 %d 段" % (i + 1))
			continue
		seen.append(k)
		if i == 2: seen.clear()
		RenderingServer.render_loop_enabled = true
		bt.hud.visible = false
		_roll("allies_%d" % (i + 1))
		var face := _facing_of(k)
		for f in int(ALLIES[i][1] * 30.0):
			if not is_instance_valid(k): break
			face = lerp_angle(face, _facing_of(k), 0.03)
			var ahead := Vector3(sin(face), 0, cos(face))
			var side := Vector3(ahead.z, 0, -ahead.x)
			var from := k.global_position - ahead * (8.5 if ALLIES[i][0] == "mg" else 13.0) + side * 4.5 + Vector3(0, 4.6 if ALLIES[i][0] == "mg" else 7.5, 0)
			from.y = maxf(from.y, Gfx.height(from.x, from.z) + 2.0)
			_film(from, k.global_position + ahead * 9.0 + Vector3(0, 1.6, 0), 50.0)
			_keep_up()
			await process_frame
		_cut()
	RenderingServer.render_loop_enabled = true

## 灘頭砲廓群是離得最近的任務目標，沒拆掉之前戰車會留在灘頭打它：當作座機已經拆掉了
func _beach_done() -> void:
	for ob: Mission.Objective in bt.mission.objectives:
		var them: Array = bt.combat.units.filter(func(u: Unit) -> bool: return u.alive and bt.mission._counts(u, ob, bt.ai))
		if not them.is_empty() and them.all(func(u: Unit) -> bool: return u.pos.z < MapGeo.beach_back):
			for u: Unit in them:
				bt.combat.break_part(u.hull(), Vector3.FORWARD, true)
	bt.mission.refresh(bt.combat.units, bt.ai)

## 座機在旁邊看，不搶戲；戰車補滿，免得等戲的時候被打光
func _keep_up() -> void:
	bt.ai.grace = 1e9
	for k: AlliedTank in bt.armour.tanks:
		if k._prop >= 0: bt.map.prop_info[k._prop].hp = 1e6

func _sweeping(k: AlliedTank) -> bool:
	return k.guns.any(func(g: AlliedMg) -> bool: return g.target != null and is_instance_valid(g.target) and g.target.alive and g.rounds > 0 and g._part != null and g._part.armor <= g.spec.pen and g.target.pos.distance_to(k.position) < 60.0)

## 鏡頭朝哪邊看：正在打的雜魚那邊，沒有就看車頭
func _facing_of(k: AlliedTank) -> float:
	for g: AlliedMg in k.guns:
		if g.target != null and is_instance_valid(g.target) and g.target.alive:
			return atan2(g.target.pos.x - k.position.x, g.target.pos.z - k.position.z)
	return k.yaw

## 登陸艇的船員（world/people.gd 的 2D 人物）：一艘船往灘頭開，鏡頭繞著船尾轉一圈，由低到高再拉遠
func do_crew() -> void:
	_clear()
	bt.hud.visible = false
	await wait(20)
	var spot: Dictionary = bt.map.info.dz[int(OS.get_environment("DZ")) if OS.has_environment("DZ") else 0]
	bt.landing.start(float(spot.p[0]), str(spot.n))
	await wait(5)
	bt.landing.skip()
	await wait(30)
	bt.hud.visible = false
	var boat := LandingCraft.new(false, 41)
	bt.view.world.add_child(boat)
	boat.stow()
	boat.set_wake(1.0)
	var x: float = float(spot.p[0]) + 14.0
	var from := CraftRun.berth(x) - 190.0
	_roll("crew")
	for i in 16 * 30:
		var t := i / 30.0
		boat.float_at(Vector3(x, 0.10 * sin(t * 1.9), from + 5.5 * t), 0.0, 0.022 * sin(t * 1.5 + 0.6), 0.03 * sin(t * 1.1))
		var a := deg_to_rad(150.0 - 27.0 * t)
		var el := deg_to_rad(lerpf(9.0, 48.0, smoothstep(2.0, 12.0, t)))
		var back := 8.5 + 26.0 * smoothstep(12.0, 16.0, t)
		var mid := boat.position + Vector3(0, 3.5, -5.9)
		_film(mid + Vector3(sin(a) * cos(el), sin(el), cos(a) * cos(el)) * back, mid, 40.0)
		await process_frame

## 履帶與輪子會轉（units/rolling.gd）：鏡頭貼著車側平行跟，一台幾秒。依序是上岸的雪曼、敵方四種履帶車、半履帶火箭車、輪式觀測車、武裝列車
const ROLL_BY := [["fallbeil", 5.0, 3.6], ["grabwaechter", 4.6, 3.2], ["mob_tg", 6.0, 3.4], ["mob_pz3", 5.4, 3.0], ["mob_tk", 6.0, 3.2], ["mob_lb", 6.6, 3.2]]      # 誰、每秒幾公尺、直走幾秒（之後原地轉或轉彎）
func do_roll() -> void:
	_clear()
	bt.hud.visible = false
	await wait(20)
	var spot: Dictionary = bt.map.info.dz[1]
	bt.landing.start(float(spot.p[0]), str(spot.n))
	await wait(5)
	bt.landing.skip()
	bt.hud.visible = false
	var shermans: Array = bt.armour.tanks.filter(func(k: AlliedTank) -> bool: return k.kit == "sherman")
	var tank: AlliedTank = shermans[0]
	while tank.state != "drive":
		await process_frame
	var ramp := tank.position.z
	while tank.position.z < ramp + 14.0:           # 等它離開跳板、旁邊的船不會擋住鏡頭
		await process_frame
	bt.hud.visible = false
	_roll("roll")
	for i in 5 * 30:
		_alongside(tank.global_position, tank.yaw, 5.4, i / 150.0)
		await process_frame
	for i in ROLL_BY.size():                    # 都在同一塊空地上，演完一台換一台
		if i == ROLL_BY.size() - 1:             # 列車要先開一段，快輪到它的時候才派
			bt.events._run("train")
			bt.ai.set_process(true)
		var u: Unit = bt.spawn(ROLL_BY[i][0], FIELD.x, FIELD.y - 6.0, 0.0)
		u.set_meta("actor", true)
		var away: float = u.data.get("size", [4.0])[0] if u.data.get("size") is Array else 4.0
		for f in int((ROLL_BY[i][2] + 1.3) * 30.0):
			var t := f / 30.0
			var v: float = ROLL_BY[i][1] * minf(1.0, t / 0.5)
			var wheeled: bool = ROLL_BY[i][0] == "mob_lb"
			if t > ROLL_BY[i][2]:
				v = v * 0.5 if wheeled else 0.0
				u.yaw += (0.35 if wheeled else 0.7) / 30.0
			var x := u.pos.x + sin(u.yaw) * v / 30.0
			var z := u.pos.z + cos(u.yaw) * v / 30.0
			u.pos = Vector3(x, Gfx.height(x, z), z)
			_alongside(u.pos, 0.0, 3.6 + away * 0.5, f / ((ROLL_BY[i][2] + 1.3) * 30.0))
			me.hull().hp = me.hull().max_hp
			await process_frame
		u.visible = false
		u.pos = Vector3(FIELD.x, 0, FIELD.y - 400.0)
	var tz: ArmoredTrain = bt.events._train
	if tz == null:
		print("［roll］派不出列車")
		return
	for f in 9 * 30:                            # 從車頭的動輪開始，讓整列從鏡頭前面過去
		var car: Unit = (tz.rakes[0] as ArmoredTrain.Rake).cars[0 if f < 150 else 1].unit
		_alongside(car.pos, car.yaw, 6.4, (f % 150) / 150.0)
		me.hull().hp = me.hull().max_hp
		await process_frame
	bt.ai.set_process(false)

## 在車子左側平行跟著，鏡頭離地低，看得到履帶和輪子。k＝這一段演到幾成（慢慢從車頭移到車尾）
func _alongside(at: Vector3, yaw: float, back: float, k: float) -> void:
	var ahead := Vector3(sin(yaw), 0, cos(yaw))
	var left := Vector3(cos(yaw), 0, -sin(yaw))
	var from := at + left * back + ahead * lerpf(2.4, -1.2, k)
	from.y = Gfx.height(from.x, from.z) + 1.25
	_film(from, at + Vector3(0, 0.95, 0) + ahead * lerpf(0.7, -0.3, k), 46.0)

func _film_tank(k: AlliedTank, t: float) -> void:
	var p := k.global_position
	if t < 11.0:                           # 正前方的沙灘上，看它下跳板
		_film(Vector3(p.x + 10.0, 2.6, -845.0), p + Vector3(0, 1.6, 0), 42.0)
	elif t < 21.0:                         # 跟在旁邊，後面是海和退走的登陸艇
		_film(p + Vector3(-11.0, 2.6, 9.0), p + Vector3(0, 1.7, 1.0), 48.0)
	elif t < 33.0:                         # 後上方，看它往工事推進
		_film(p + Vector3(9.0, 7.0, -21.0), p + Vector3(-3.0, 1.5, 14.0), 50.0)
	else:                                  # 停在堤腳
		_film(p + Vector3(7.5, 4.2, -10.0), p + Vector3(-5.0, 2.0, 6.0), 50.0)

## 刺蝟自爆車（battle/ai/swarm.gd）：五台一群衝過來，座機一台一台打，打掉的不會引爆旁邊的。視角就是玩的時候的鏡頭
func do_swarm() -> void:
	await _field(40)
	var squad: Variant = bt.ai.new_squad("刺蝟群", {"r": [[me.pos.x, me.pos.z + 46.0], [me.pos.x + 20.0, me.pos.z + 46.0]]})
	var team: Array[Unit] = []
	for i in 5:
		var u: Unit = bt.spawn("igel", me.pos.x + (i - 2) * 3.0, me.pos.z + 46.0 + (i % 2) * 3.0, PI)
		u.set_meta("actor", true)
		bt.combat.units.append(u)
		bt.ai.join(u, squad)
		team.append(u)
	for u: Unit in bt.combat.units.duplicate():      # 別的敵人不要來搶戲
		if not team.has(u): bt.ai.withdraw(u)
	bt.ai.grace = 0.0
	hushed = true
	Morse._free_at = Sound.i.clock() + 60.0
	await wait(10)
	_roll("swarm")
	bt.ai.set_process(true)
	for i in 20 * 30:
		var live: Array = team.filter(func(u: Variant) -> bool: return is_instance_valid(u) and u.alive)
		if live.is_empty():
			break
		live.sort_custom(func(a: Unit, b: Unit) -> bool: return a.pos.distance_to(me.pos) < b.pos.distance_to(me.pos))
		if i > 45 and live.size() > 2:                # 打掉三台，剩下兩台讓它們衝到身邊
			_aim(live[0])
			_slot("gat").want = 0.21
		bt.rig.orbit = lerp_angle(bt.rig.orbit, atan2(live[0].pos.x - me.pos.x, live[0].pos.z - me.pos.z), 0.04)
		await process_frame
	await seconds(2.0)
	_cut()
	bt.ai.set_process(false)

## 三架友軍支援機（battle/support.gd）：偵察機、轟炸機、運輸機各飛一趟。鏡頭跟著飛機
const SUPPORTS := [["recon", 6.0], ["bomb", 9.5], ["drop", 9.0]]
func do_support() -> void:
	await _field(20)
	for i in SUPPORTS.size():
		var kind: String = SUPPORTS[i][0]
		for k in 4 if kind == "bomb" else 0:
			_foe("mob_pz3", Vector3(-12 + k * 8, 0, -6 + (k % 2) * 12), PI * 0.5)
		var cell := MapGeo.cell_of(me.pos)
		bt.support.send(kind, cell.x, cell.y)
		var f: Support.Flight = bt.support._flights.back()
		f.hp = 1e6
		f.node.position = Vector3(f.target.x, Gfx.height(f.target.x, f.target.z) + Support.ALTITUDE, f.target.z) - f.dir * (150.0 if kind != "drop" else 105.0)
		await wait(4)
		_roll("support_%d" % (i + 1))
		var side := Vector3(f.dir.z, 0, -f.dir.x)
		for n in int(SUPPORTS[i][1] * 30.0):
			var t := n / 30.0
			var p := f.node.global_position if is_instance_valid(f.node) else f.target
			var look := p
			if kind == "drop" and not bt.support._crates.is_empty():      # 箱子離機之後跟著箱子
				look = look.lerp((bt.support._crates[-1][0] as Node3D).position + Vector3(0, 3, 0), smoothstep(0.0, 1.0, t - 3.6))
			var from := p + f.dir * lerpf(26.0, -30.0, smoothstep(0.0, 7.5 if kind == "bomb" else 4.5, t)) + side * lerpf(20.0, 15.0, t / 6.0) + Vector3(0, lerpf(-12.0, 9.0, smoothstep(3.2, 6.5, t)) if kind == "bomb" else lerpf(-4.0, 9.0, smoothstep(0.5, 4.0, t)), 0)      # 轟炸機先從下面看彈艙門打開
			if kind == "drop" and not bt.support._crates.is_empty():
				from = from.lerp(look + side * 24.0 - f.dir * 14.0 + Vector3(0, 5, 0), smoothstep(0.0, 1.6, t - 3.6))
			from.y = maxf(from.y, Gfx.height(from.x, from.z) + 2.0)
			_film(from, look, 46.0)
			await process_frame
		_cut()

## 支援機被防空砲打壞各部位（battle/support_plane.gd）：左發動機起火還撐著飛、機翼斷了翻下去、機尾斷了栽下去
const WOUNDS := [["bomb", "engL", 6.0], ["drop", "wingL", 5.5], ["recon", "tail", 5.5]]
func do_wound() -> void:
	await _field(20)
	for i in WOUNDS.size():
		var cell := MapGeo.cell_of(me.pos)
		bt.support.send(WOUNDS[i][0], cell.x, cell.y)
		var f: Support.Flight = bt.support._flights.back()
		f.node.position = Vector3(f.target.x, Gfx.height(f.target.x, f.target.z) + Support.ALTITUDE, f.target.z) - f.dir * 90.0
		await wait(4)
		_roll("wound_%d" % (i + 1))
		var side := Vector3(f.dir.z, 0, -f.dir.x)
		var last := f.node.global_position
		for n in int(float(WOUNDS[i][2]) * 30.0):
			var t := n / 30.0
			if n == 36:
				f.health[WOUNDS[i][1]] = 1.0
				bt.fx.boom((f.parts[WOUNDS[i][1]] as Node3D).global_transform * (f.parts[WOUNDS[i][1]] as MeshInstance3D).mesh.get_aabb().get_center(), 0.8)
				f.wound(WOUNDS[i][1], 2.0, bt.fx)
			if bt.support._flights.has(f):
				last = f.node.global_position
			var from := last + f.dir * lerpf(16.0, -14.0, smoothstep(0.0, 5.0, t)) + side * 27.0 + Vector3(0, 3.0, 0)
			from.y = maxf(from.y, Gfx.height(from.x, from.z) + 7.0)
			_film(from, last, 48.0)
			await process_frame
		_cut()
