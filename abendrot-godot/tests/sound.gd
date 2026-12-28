extends "res://tests/battle_case.gd"
# 聲音（主人 2026-12-28）：不破音的限制有裝上、口徑越大越響、敵機與列車的引擎聲有響而且會停、每一種聲音都有檔案、不臨時用程式算、主砲開火沒有彈殼聲。
# 這裡檢查「叫了哪些聲音、開多大聲」；實際錄下來有多響、有沒有破音用 tools/sound/listen.py 量，網頁版的限制在 web-sound.mjs。

func cases() -> void:
	bt._ended = true
	bt.events.set_process(false)
	bt.gun_recon.set_process(false)
	_guard()
	_files()
	_order()
	await _no_case()
	await _pool()
	await _planes()
	await _rail()

func _guard() -> void:
	var sfx := AudioServer.get_bus_index("Sfx")
	var press := 0
	for i in AudioServer.get_bus_effect_count(sfx):
		press += int(AudioServer.get_bus_effect(sfx, i) is AudioEffectCompressor and AudioServer.is_bus_effect_enabled(sfx, i))
	var top := 9.0
	for i in AudioServer.get_bus_effect_count(0):
		var e := AudioServer.get_bus_effect(0, i)
		if e is AudioEffectHardLimiter and AudioServer.is_bus_effect_enabled(0, i):
			top = e.ceiling_db
	say(press == 1 and top <= -0.5, "總音量有限制，不會破音", "壓縮 %d 個，最後輸出上限 %.1f 分貝" % [press, top])

## 程式裡叫的每一種聲音都有檔案；沒有人臨時用程式算聲音（主人 2026-12-28：合成音換成適合的，指定留著的 4 個也先存成檔案）
func _files() -> void:
	var lost := []
	for k: String in Sound.SAMPLES:
		if (Sound.i._streams[k] as Array).size() != int(Sound.SAMPLES[k]) or (Sound.i._streams[k] as Array).any(func(x: Variant) -> bool: return x == null):
			lost.append(k)
	var ask := RegEx.create_from_string("Sound\\.i\\.play\\(\"(\\w+)\"")
	var own := RegEx.create_from_string("\\tplay\\(\"(\\w+)\"")            # sound.gd 自己叫的
	var made := RegEx.create_from_string("Sound\\.i\\.(tone|noise)\\(")
	var calls := 0
	var dirs := ["res://scripts"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for x in DirAccess.get_directories_at(d):
			dirs.append(d + "/" + x)
		for x in DirAccess.get_files_at(d):
			if x.ends_with(".gd"):
				var text := FileAccess.get_file_as_string(d + "/" + x)
				for m in ask.search_all(text) + (own.search_all(text) if x == "sound.gd" else []):
					calls += 1
					if not Sound.SAMPLES.has(m.get_string(1)):
						lost.append(x + "：" + m.get_string(1))
				if made.search(text):
					lost.append(x + " 還在用合成音")
	say(lost.is_empty() and calls > 40, "每一種聲音都有檔案，沒有臨時算出來的", "%d 種、%d 處%s" % [Sound.SAMPLES.size(), calls, "" if lost.is_empty() else "；" + "、".join(lost)])

func _hush() -> void:
	for p in Sound.i._pool:
		p.stop()

## 叫一次之後，最大聲的那個取樣開多大（線性）
func _loud(shoot: Callable) -> float:
	_hush()
	Sound.i._gat_time.clear()
	shoot.call()
	var top := 0.0
	for p in Sound.i._pool:
		if p.playing:
			top = maxf(top, db_to_linear(p.volume_db))
	return top

func _order() -> void:
	for own: bool in [true, false]:
		var at := Sound.i.listener if own else Sound.i.listener + Vector3(60, 0, 0)
		var got := [Gunfire.MG, Gunfire.AUTO, Gunfire.LIGHT, Gunfire.MEDIUM, Gunfire.HEAVY].map(func(t: int) -> float: return _loud(Gunfire.sound.bind(at, t, own)))
		var ok := true
		for i in 4:
			ok = ok and got[i + 1] > got[i] * 1.1
		say(ok, "口徑越大越響（%s）" % ("座機" if own else "敵方 60 公尺"), "機槍、機砲、輕砲、中口徑、重砲：" + "、".join(got.map(func(x: float) -> String: return "%.2f" % x)))

## 主砲開火只有砲聲，之後 1 秒內不會再響別的（主人 2026-12-28：不要有任何落彈殼聲）
func _no_case() -> void:
	paused = true                    # 戰場停住，只剩聲音在跑，才不會混進別人的砲聲
	_hush()
	Sound.i.played.clear()
	Gunfire.sound(Sound.i.listener, Gunfire.MEDIUM, true)
	await seconds(1.0)
	var got: Array = Sound.i.played.keys()
	paused = false
	say(got.any(func(k: String) -> bool: return k.begins_with("rf")) and got.all(func(k: String) -> bool: return k.begins_with("rf") or k == "thump"), "主砲開火沒有彈殼聲", str(got))

func _pool() -> void:
	_hush()
	var s := Sound.i
	s.played.clear()
	bt.fx.boom(s.listener + Vector3(20, 0, 0), 2.0)
	var booms := s.played.keys().filter(func(k: String) -> bool: return k.begins_with("xboom"))
	say(booms.size() == 1 and int(s.played[booms[0]]) == 1, "一次爆炸只播一份爆炸聲", str(s.played))
	var long: Array = s._pool.filter(func(p: AudioStreamPlayer) -> bool: return p.playing)
	var mark := long.map(func(p: AudioStreamPlayer) -> AudioStream: return p.stream)
	for i in s._pool.size() - long.size():
		s.play("mgE", 0.1)
	say(not long.is_empty() and long.map(func(p: AudioStreamPlayer) -> AudioStream: return p.stream) == mark, "還有空的播放器時，不會切斷還在響的爆炸聲", "同時 %d 個聲音" % s._pool.size())
	s.play("mgE", 0.1)
	_hush()
	await wait(1)

func _voices() -> Array:
	return Sound.i._engines.voices.values()

func _planes() -> void:
	var me := bt.player as Unit
	bt.ai.grace = 0.0
	bt.events.raid.send(["geier", "hornisse", "mob_rb", "mob_th"], me.pos + Vector3(0, 0, 400), 90.0)
	var planes: Array = bt.events.raid.squad.alive_members()
	var most := 0
	var top := 0.0
	var gaps := 0
	for i in 240:
		await process_frame
		me.hull().hp = me.hull().max_hp
		most = maxi(most, _voices().size())
		for v in _voices():
			top = maxf(top, v.now)
		if i > 30:
			for u: Unit in planes:      # 近到聽得見的，每一架都要有自己的引擎聲
				if u.alive and u.mobile and Sound.i._att(u.pos) > 0.3 and not Sound.i._engines.voices.has(u.get_instance_id()):
					gaps += 1
	say(most >= 4 and top > 0.1 and gaps == 0, "四種敵機飛近都有引擎聲，中間不斷掉", "最多同時 %d 架，最大聲 %.2f，斷掉 %d 次" % [most, top, gaps])
	bt.ai.set_process(false)                                   # 等於暫停：沒有人再叫引擎聲
	await seconds(3.0)
	say(_voices().is_empty(), "暫停或飛機沒了，引擎聲就停", "還在響 %d 個" % _voices().size())
	bt.ai.set_process(true)
	for u: Unit in planes:
		if is_instance_valid(u) and u.alive:
			bt.ai.air.remove(u)

func _rail() -> void:
	var gun: RailGun = bt.ai.rail_gun
	var u := gun.unit
	bt.player.place(u.pos.x + 25.0, u.pos.z, 0.0)
	await seconds(4.0)
	var on: bool = Sound.i._engines.voices.has(u.get_instance_id())
	say(gun.phase == "roll" and on, "列車砲開往轉車台時有行駛聲", "%s，每秒 %.1f 公尺" % [gun.phase, gun.speed])
	Sound.i.played.clear()
	bt.events._run("train")
	var tz: ArmoredTrain = bt.events._train
	if tz == null:
		say(false, "武裝列車有排氣聲", "派不出列車")
		return
	var n := 0
	for i in 40:
		var head := (tz.rakes[0] as ArmoredTrain.Rake).cars[0].unit.pos
		bt.player.place(head.x + 30.0, head.z, 0.0)
		await seconds(0.25)
	for k: String in Sound.i.played:
		n += int(Sound.i.played[k]) if k.begins_with("chuff") else 0
	say(n >= 5, "武裝列車跑起來有蒸汽排氣聲", "10 秒 %d 聲" % n)
