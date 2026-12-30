extends "res://tests/battle_case.gd"
# 聲音和畫面上的動作對得上（主人 2026-12-28：「確保動畫跟音效是同步的　倒塌建築那些也是」）：
# 音檔開頭沒有空白、打幾發響幾發而且停火就收、煙幕三發和「砰砰砰」同時、砲彈呼嘯在落地那一刻收尾、腳踩到地才響、鏈條響到跳板落地、
# 建築倒塌最響的時候就是磚石砸到地上的時候，停下來聲音也停。
# 耳朵（_hear）用遊戲時間算每個聲音放到哪裡、那一刻音檔有多響、開多大聲，不受測試跑得比真實時間快的影響。
# --part=act｜church｜windmill｜ammo_bunker，或會垮的碉堡、指揮所的單位檔名（可以好幾個，用逗號隔開）

const STEP := 1.0 / 30.0

var _t := 0.0
var _seen := {}                  # 播放器 → 第幾次
var _voices := {}                # 播放器 → [音檔, 開始時間, 快慢]
var _began := []                 # [時間, 音檔名稱]
var _env := {}                   # 音檔 → 每 50 毫秒多響

func cases() -> void:
	bt._ended = true
	bt.ai.set_process(false)
	bt.events.set_process(false)
	bt.gun_recon.set_process(false)
	for u: Unit in bt.combat.units.duplicate():
		if str(u.data.get("eid", "")) != "tbmg":
			bt.combat.units.erase(u)
			u.queue_free()
	Sound.i.set_process(false)       # 由 _hear 照遊戲時間一幀一幀推，測試裡才知道每一刻多大聲
	await wait(2)
	var part := DevArgs.text("part")
	if part != "act":
		for k in part.split(","):
			await _ruin(k)
		return
	_files()
	await _own_gun()
	await _foe_gun()
	await _smoke()
	await _whistle()
	await _walk()
	await _ramp()

func _name(s: AudioStream) -> String:
	return s.resource_path.get_file().get_basename()

## 音檔每 win 秒多響
func _curve(s: AudioStream, win := 0.05) -> PackedFloat32Array:
	var key := [s, win]
	if not _env.has(key):
		var rate := AudioServer.get_mix_rate()
		var n := int(rate * win)
		var pb := s.instantiate_playback()
		pb.start(0.0)
		var out := PackedFloat32Array()
		for i in ceili(s.get_length() / win):
			var sum := 0.0
			for v in pb.mix_audio(1.0, n):
				sum += v.x * v.x
			out.append(sqrt(sum / n))
		_env[key] = out
	return _env[key]

## 過一幀，回傳現在聽到多響；only＝只聽這幾種
func _hear(only := []) -> float:
	await process_frame
	Sound.i._process(STEP)
	_t += STEP
	var sum := 0.0
	for i in Sound.i._pool.size():
		var p: AudioStreamPlayer = Sound.i._pool[i]
		if p.stream == null:
			continue
		if _seen.get(i, 0) != Sound.i._serial[i]:
			_seen[i] = Sound.i._serial[i]
			_voices[i] = [p.stream, _t, p.pitch_scale]
			_began.append([_t, _name(p.stream)])
		var v: Array = _voices.get(i, [])
		if v.is_empty() or not (only.is_empty() or only.any(func(k: String) -> bool: return _name(v[0]).begins_with(k))):
			continue
		var c := _curve(v[0])
		var at := int((_t - float(v[1])) * float(v[2]) / 0.05)
		if at < c.size():
			sum += pow(c[at] * db_to_linear(p.volume_db), 2.0)
	for v: EngineSound.Voice in Sound.i._engines.voices.values():
		if only.is_empty() or _name(v.player.stream) in only:
			sum += pow(v.now * 0.1, 2.0)
	return sqrt(sum)

func _quiet() -> void:
	Sound.i._fades.clear()
	Sound.i._auto._guns.clear()
	for p: AudioStreamPlayer in Sound.i._pool:
		p.stop()
		p.stream = null
	_began.clear()

## 跟著動作響的聲音，主要的那一聲要在開頭 30 毫秒內（空白會變成「動作做完了聲音才來」）
func _files() -> void:
	var late := []
	var worst := 0.0
	var many := 0
	for k: String in ["rf", "naval", "impact", "hit", "ping", "xboom", "thump", "step", "pd_6", "thud", "slam", "crate", "weld", "wrench", "latch", "clank", "parts", "click", "spray", "smoke", "mgP", "mgPf", "mgPh", "mgE", "msl", "chain", "timber", "crack"]:
		for s: AudioStream in Sound.i._streams[k]:
			var c := _curve(s, 0.005).slice(0, 80)
			var top := 0.0
			for v in c:
				top = maxf(top, v)
			var at := 0
			while c[at] < top * 0.4:
				at += 1
			many += 1
			worst = maxf(worst, at * 5.0)
			if at * 5.0 > 30.0 and k != "crack":      # 樹的裂響是從一整段錄音照順序切開的，中間的空檔本來就在
				late.append("%s %d 毫秒" % [_name(s), at * 5])
	say(late.is_empty(), "跟著動作的聲音，音檔開頭沒有空白", "%d 個%s" % [many, "" if late.is_empty() else "；太晚的 " + "、".join(late)])

## 座機的機砲：打幾發響幾發，放開就收。三型都試，也試打壞變慢的
func _own_gun() -> void:
	var pilot: PlayerControl = bt.pilot
	var s: PlayerControl.Slot = pilot.slots.filter(func(x: Variant) -> bool: return x.kind == "gat")[0]
	var base: Dictionary = pilot.stats.gatling
	for cd: float in [0.07, 0.045, 0.125]:
		pilot.stats.gatling = base.merged({"cd": cd}, true)
		var line := []
		var ok := true
		for hold: float in [0.05, 0.6, 1.5]:
			_quiet()
			s.ammo = 4000
			s.spin = 1.0
			var had := s.ammo
			var rounds := 0
			var last := 0.0
			var end := 0.0
			var top := 0.0
			var lead := -1.0
			var from := _t
			pilot.rig.free = true
			pilot.controls._held["armL"] = true
			while _t < from + hold + 1.6:
				if _t > from + hold and rounds > 0:
					pilot.controls._held["armL"] = false
				var loud: float = await _hear(["mgP"])
				if s.ammo < had:
					rounds += (had - s.ammo) / 2
					had = s.ammo
					last = _t
					if lead < 0.0:
						lead = _t
				top = maxf(top, loud)
				if loud > top * 0.1:
					end = _t
			var plays := _began.filter(func(x: Array) -> bool: return str(x[1]).begins_with("mgP"))
			var per: int = AutoFire.OWN["mgPf" if cd < 0.06 else ("mgPh" if cd > 0.1 else "mgP")][0]
			ok = ok and rounds > 0 and plays.size() == ceili(rounds / float(per)) and absf(float(plays[0][0]) - lead) < 0.04 and end - last < 0.32
			line.append("%d 發響 %d 段（一段 %d 發）、停火後 %.2f 秒收掉" % [rounds, plays.size(), per, end - last])
		say(ok, "座機機砲（%.3f 秒一發）打幾發響幾發，停火就收" % cd, "；".join(line))
	pilot.controls._held.erase("armL")
	pilot.stats.gatling = base

func _foe_gun() -> void:
	_quiet()
	var at: Vector3 = Sound.i.listener + Vector3(30, 0, 0)
	var next := 0.0
	var from := _t
	var last := 0.0
	var end := 0.0
	var top := 0.0
	var hole := 0
	while _t < from + 3.0:
		if _t < from + 1.5 and _t >= from + next:
			Gunfire.sound(at, Gunfire.MG, false)
			next += 0.1
			last = _t + STEP
		var loud: float = await _hear(["mgE"])
		top = maxf(top, loud)
		if loud > top * 0.1:
			end = _t
		elif _t > from + 0.1 and _t < last:
			hole += 1
	say(hole == 0 and end - last < 0.4, "敵方機槍開火時一直有聲音，停火就收", "停火後 %.2f 秒收掉，中間斷掉 %d 幀" % [end - last, hole])

func _smoke() -> void:
	_quiet()
	var shots := []
	bt.pilot.smoke_left = 2
	bt.combat.player_smoke_until = 0.0
	bt.pilot.controls.button_down.emit("smoke")
	var had: int = bt.fx.screen._shots.size()
	for i in 20:
		await _hear()
		var now: int = bt.fx.screen._shots.size()
		if now < had or (i == 0 and now > 0):
			shots.append(_t)
		had = now
	var heard: Array = _began.filter(func(x: Array) -> bool: return str(x[1]).begins_with("smoke"))
	var worst := 0.0
	if heard.size() == 1 and shots.size() >= 3:
		for s: AudioStream in Sound.i._streams["smoke"]:      # 三聲「砰」各在第幾秒
			var c := _curve(s, 0.01)
			var pops := []
			for i in 40:
				if c[i] > 0.12 and (i == 0 or c[i] > c[i - 1] * 1.8) and (pops.is_empty() or i * 0.01 - pops[-1] > 0.08):
					pops.append(i * 0.01)
			for k in 3:
				worst = maxf(worst, absf(float(shots[k]) - float(heard[0][0]) - (float(pops[k]) if k < pops.size() else 9.0)))
	else:
		worst = 9.0
	say(worst < 0.045, "煙幕三發和「砰、砰、砰」同時打出去", "最多差 %.0f 毫秒" % (worst * 1000.0))

## 大口徑砲彈、敵方火箭：呼嘯在落地那一刻收尾
func _whistle() -> void:
	var me: Unit = bt.player
	var foe: Unit = bt.combat.units.filter(func(x: Unit) -> bool: return x != me)[0]
	var r: Rockets = bt.ai.rockets
	var off := []
	for big: bool in [true, false]:
		for far: float in [70.0, 150.0, 260.0]:
			_quiet()
			var from := Vector3(me.pos.x + far, Gfx.height(me.pos.x + far, me.pos.z) + 3.0, me.pos.z)
			var s := r.launch(foe, from, me.pos + Vector3(0, 0, 26.0), 0.8, big, 2.0, 1.0)
			var gone := 0.0
			for i in 600:
				await _hear()
				if not r.flying(s):
					gone = _t
					break
			var w: Array = _began.filter(func(x: Array) -> bool: return str(x[1]).begins_with("whistle"))
			off.append(9.0 if w.is_empty() else gone - float(w[0][0]) - Sound.FALLING)
	say(off.all(func(x: float) -> bool: return absf(x) < 0.12), "砲彈、火箭的呼嘯在落地那一刻收尾", "大口徑與火箭各三種距離，落地和收尾差 " + "、".join(off.map(func(x: float) -> String: return "%.2f" % x)) + " 秒")

func _walk() -> void:
	_quiet()
	var me: Unit = bt.player
	var high := [0.0]
	var steps := []
	me.stepped.connect(func(at: Vector3, _yaw: float) -> void:
		high[0] = maxf(high[0], absf(at.y - Gfx.height(at.x, at.z)))
		steps.append(_t + STEP))
	bt.pilot.controls.stick = Vector2(0, -0.8)
	for i in 120:
		await _hear()
	bt.pilot.controls.stick = Vector2.ZERO
	var heard := _began.filter(func(x: Array) -> bool: return str(x[1]).begins_with("step")).map(func(x: Array) -> float: return x[0])
	var same := heard.size() == steps.size()
	for i in mini(heard.size(), steps.size()):
		same = same and absf(heard[i] - steps[i]) < 0.05
	say(steps.size() >= 5 and high[0] < 0.1 and same, "腳踩到地的那一刻才有腳步聲", "4 秒 %d 步、%d 聲，出聲時腳離地最多 %.0f 公分" % [steps.size(), heard.size(), high[0] * 100.0])

func _ramp() -> void:
	var boat := LandingCraft.new(false, 27)
	bt.view.world.add_child(boat)
	boat.position = Vector3(bt.player.pos.x + 40.0, Gfx.height(bt.player.pos.x + 40.0, bt.player.pos.z) + 0.3, bt.player.pos.z)
	await wait(1)
	var t := 0.0
	while not boat.drop_ramp(STEP) and t < 5.0:
		t += STEP
	boat.queue_free()
	var c := _curve(Sound.i._streams["chain"][0])
	var end := c.size()
	while end > 0 and c[end - 1] < 0.01:
		end -= 1
	say(absf(end * 0.05 - t) < 0.2, "跳板的鏈條一路響到落地", "跳板倒下 %.2f 秒，鏈條響 %.2f 秒" % [t, end * 0.05])

## 建築倒塌：聲音大小跟著磚石走
func _ruin(kind: String) -> void:
	if Bunkers.PLANS.has(kind):
		var u: Unit = bt.spawn(kind, -400.0, 400.0, 2.0)
		bt._dig([u])
		bt.combat.units.append(u)
		bt.player.place(-376.0, 400.0, 0.0)
		for k in 20:
			await _hear()
		_quiet()
		u.struck = Vector3.LEFT
		bt.combat.kill(u, true)
	for i in 0 if Bunkers.PLANS.has(kind) else bt.map.props.size():
		var n: Node3D = bt.map.props[i]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh.resource_path.get_file().begins_with(kind) and float(bt.map.prop_info[i].get("hp", 0)) > 0.0:
			var p: Dictionary = bt.map.prop_info[i]
			bt.player.place(p.x + 24.0, p.z, 0.0)
			for k in 20:
				await _hear()
			_quiet()
			bt.combat.hit_prop(i, Vector3(p.x, 1.0, p.z), 9000.0, true, false, Vector3.LEFT)
			break
	var r: Object = bt.fx.ruins._ruins[-1]
	var from := _t
	var booms: Array = r.charges.map(func(c: Array) -> float: return c[2])      # 炸開的：每一處在第幾秒
	var real := [0]                  # 座機自己真的踏了幾步（轉身去看目標），那幾聲不算倒塌的
	var walk := func(_at: Vector3, _yaw: float) -> void: real[0] += 1
	bt.player.stepped.connect(walk)
	var loud := []                   # 每幀多響
	var land := []                   # 每幀落地多少
	var stir := []                   # 每幀動多少
	var rest := -1.0
	while _t < from + 9.0 and (rest < 0.0 or _t < from + rest + 1.5):
		var was := {}
		for q: Object in r.pieces:
			was[q] = [q.pos, q.down, q.gone, absf(q.vel.y)]
		loud.append(await _hear(["pd_6", "grind"]))
		var a := 0.0
		var b := 0.0
		if r.pieces.any(func(q: Object) -> bool: return not q.still) and not r.rubble.done:      # 磚石都停了就算停下來（之後那一小段是在算擋路外形，看不出來）
			for q: Object in r.pieces:
				if q.gone and was[q][2]:
					continue
				var speed := (q.pos as Vector3).distance_to(was[q][0]) / STEP
				a += q.mass * maxf(was[q][3], 1.5) * float(q.down and not was[q][1])      # 往下砸的力道：碰地之前的速度（用移動多少算會被地面截短，掉得越快越不準）
				b += q.mass * speed
		elif rest < 0.0:
			rest = _t - from
		land.append(a)
		stir.append(b)
	var top: float = loud.max()
	var end := 0.0
	for i in loud.size():
		if loud[i] > top * 0.1:
			end = i * STEP
	var hit := _half(land)           # 落地的力道、聽到的聲音各在什麼時候過一半
	var ear := _half(loud.map(func(x: float) -> float: return x * x))
	var first := 0
	while loud[first] < top * 0.1:
		first += 1
	var hush := 0                    # 磚石動得正厲害卻幾乎沒聲音的幀數
	for i in stir.size():
		if booms.any(func(b: float) -> bool: return i * STEP > b - 0.05 and i * STEP < b + 0.5):
			continue                 # 這時候聽到的是爆炸聲，上面另外量
		if stir[i] > r.mass * 0.5 and loud[i] < top * 0.05:
			hush += 1
	if DevArgs.has("line"):
		for i in range(0, loud.size(), 3):
			print("［倒塌］%.1f 秒　動 %.2f　落地 %.3f　響 %.3f" % [i * STEP, stir[i] / r.mass, land[i] / r.mass, loud[i]])
	if booms.is_empty():
		say(first * STEP < 0.1, "%s 被打中的那一刻就有聲音" % kind, "%.2f 秒" % (first * STEP))
	else:                            # 裝著油料、彈藥的：每一團火球都有自己的爆炸聲，同一刻響
		var bang := _began.filter(func(x: Array) -> bool: return str(x[1]).begins_with("xboom")).map(func(x: Array) -> float: return x[0] - from)
		var off := 0.0 if bang.size() == booms.size() else 9.0
		for i in mini(bang.size(), booms.size()):
			off = maxf(off, absf(bang[i] - booms[i]))
		say(off < 0.1, "%s 每一處炸開的那一刻就有爆炸聲" % kind, "火球在 %s 秒，爆炸聲在 %s 秒" % ["、".join(booms.map(func(x: float) -> String: return "%.2f" % x)), "、".join(bang.map(func(x: float) -> String: return "%.2f" % x))])
		var rocks := _began.filter(func(x: Array) -> bool: return x[1] in ["pd_6", "grind"]).map(func(x: Array) -> String: return "%s %.2f 秒" % [x[1], x[0] - from])
		say(rocks.size() == 1, "%s 落石聲只播一次" % kind, "、".join(rocks))      # 以前每一批落地都從頭播同一段，聽起來一直重複（主人 2026-12-29：「主要是落石的聲音重複了 應該播放一個落石聲音就好了」）
	var feet := _began.filter(func(x: Array) -> bool: return str(x[1]).begins_with("step")).size()
	bt.player.stepped.disconnect(walk)
	say(feet == real[0], "%s 倒塌裡沒有腳步聲" % kind, "%d 聲，座機自己踏了 %d 步" % [feet, real[0]])      # 以前拿腳步聲墊低音，聽起來像有人在走路（主人 2026-12-28）
	say(absf(hit - ear) * STEP < 0.25, "%s 聲音跟著磚石落地走" % kind, "一半的力道落地在 %.2f 秒，聲音響到一半在 %.2f 秒" % [hit * STEP, ear * STEP])
	var peak := loud.find(top)
	var last := 0                    # 看得出在動的最後一幀（剩一小塊在挪不算）
	for i in stir.size():
		if stir[i] > r.mass * 0.05:
			last = i
	say(stir.slice(maxi(0, peak - 3), peak + 4).max() > r.mass * 0.3 and absf(end - last * STEP) < 0.6, "%s 最響的時候正在垮，看起來不動了聲音就收" % kind, "最響在 %.2f 秒，看得出在動到 %.2f 秒，聲音到 %.2f 秒" % [peak * STEP, last * STEP, end])
	say(hush == 0 and end > rest - 1.2 and end < rest + 0.6, "%s 垮的時候一直有聲音，停下來就收" % kind, "%.1f 秒停下來，聲音到 %.1f 秒，中間沒聲音 %d 幀" % [rest, end, hush])

## 加到總和一半的時候是第幾幀
func _half(x: Array) -> int:
	var all := 0.0
	for v: float in x:
		all += v
	var sum := 0.0
	for i in x.size():
		sum += x[i]
		if sum >= all / 2.0:
			return i
	return x.size()
