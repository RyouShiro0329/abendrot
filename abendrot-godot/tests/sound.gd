extends "res://tests/battle_case.gd"
# 聲音（主人 2026-12-28）：不破音的限制有裝上、口徑越大越響、敵機與列車的引擎聲有響而且會停、每一種聲音都有檔案、不臨時用程式算、主砲開火沒有彈殼聲、
# 提示音又短又不會疊在一起、長的呼嘯聲由真正在俯衝的飛機與落下的火箭發出、敵方電報的內容和戰場實況一致、發現座機只報一次、空投的聲音由運輸機與箱子發出、安裝炸藥中斷就沒聲音。
# 背景音樂照原本的大小播、交火時不變小（主人 2026-12-29：「音樂太小聲戰場聲音太多 我覺得改回原本那樣好了」）；座機的機砲聽得到（主人 2026-12-28：「我的機砲沒有音效」）。
# 這裡檢查「叫了哪些聲音、開多大聲」；實際錄下來有多響、有沒有破音用 tools/sound/listen.py 量，網頁版的限制在 web-sound.mjs。

func cases() -> void:
	bt._ended = true
	bt.events.set_process(false)
	bt.gun_recon.set_process(false)
	_guard()
	_files()
	_takes()
	_order()
	await _balance()
	await _no_case()
	await _alerts()
	await _charge()
	await _pool()
	await _planes()
	await _dive()
	await _airdrop()
	await _rockets()
	await _rail()
	await _reports()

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

## 連著炸好幾下，不會聽到同一段錄音從頭再播一次（主人 2026-12-29：「爆炸聲音好像重播了」：0.5 秒內抽到同一段）
func _takes() -> void:
	var twice := {}
	for k: String in ["xboom", "rf", "hit"]:
		for n in 80:
			Sound.i._clock += 10.0
			var heard := []
			for j in int(Sound.SAMPLES[k]):
				var take := Sound.i.play(k)
				heard.append(Sound.i._pool[take.x].stream)
				Sound.i._clock += 0.27
			for s: AudioStream in heard:
				if heard.count(s) > 1:
					twice[k] = int(twice.get(k, 0)) + 1
					break
	say(twice.is_empty(), "連著響的同一種聲音，每一下都是不同段錄音", "各試 80 輪，聽到重播的輪數 %s" % twice)

## 程式裡叫的每一種聲音都有檔案；沒有人臨時用程式算聲音（主人 2026-12-28：合成音換成適合的，指定用的 8 個也先存成檔案）
func _files() -> void:
	var lost := []
	for k: String in Sound.SAMPLES:
		if (Sound.i._streams[k] as Array).size() != int(Sound.SAMPLES[k]) or (Sound.i._streams[k] as Array).any(func(x: Variant) -> bool: return x == null):
			lost.append(k)
	var ask := RegEx.create_from_string("Sound\\.i\\.(?:play|alert|hold)\\(\"(\\w+)\"")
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
	Sound.i._auto._guns.clear()
	shoot.call()
	var top := 0.0
	for p in Sound.i._pool:
		if p.playing:
			top = maxf(top, db_to_linear(p.volume_db))
	return top

## 座機比真正聽起來多響（機砲和主砲是不同的錄音，不能只看音量開多大）；敵方火砲用同一批錄音，比音量就好
func _order() -> void:
	var own := {}
	for k: Array in [["標準機砲", _gat.bind(0.07)], ["高速機砲", _gat.bind(0.045)], ["重型機砲", _gat.bind(0.125)], ["短砲", Sound.i.cannon.bind(Sound.i.listener, 1.0)], ["長砲", Sound.i.cannon.bind(Sound.i.listener, 1.15)]]:
		own[k[0]] = _heard(k[1])
	var gat: float = [own["標準機砲"], own["高速機砲"], own["重型機砲"]].max()
	say(gat < own["短砲"] - 1.0 and own["短砲"] < own["長砲"], "口徑越大越響（座機）", "、".join(own.keys().map(func(k: String) -> String: return "%s %.1f" % [k, own[k]])) + " 分貝")
	var at := Sound.i.listener + Vector3(60, 0, 0)
	var got := [Gunfire.MG, Gunfire.AUTO, Gunfire.LIGHT, Gunfire.MEDIUM, Gunfire.HEAVY].map(func(t: int) -> float: return _loud(Gunfire.sound.bind(at, t, false)))
	var ok := true
	for i in 4:
		ok = ok and got[i + 1] > got[i] * 1.1
	say(ok, "口徑越大越響（敵方 60 公尺）", "機槍、機砲、輕砲、中口徑、重砲：" + "、".join(got.map(func(x: float) -> String: return "%.2f" % x)))

func _gat(gap: float) -> void:
	Sound.i.gatling(Sound.i.listener, true, gap)

## 開一次火，聽起來最響的 0.4 秒有幾分貝（同一種錄音有好幾份，取平均）
func _heard(shoot: Callable) -> float:
	var sum := 0.0
	for i in 6:
		_hush()
		Sound.i._auto._guns.clear()
		shoot.call()
		var top := -99.0
		for p in Sound.i._pool:
			if p.playing:
				top = maxf(top, _level(p.stream, p.volume_db)[1])
		sum += top
	return sum / 6.0

## 手機喇叭放得出來的部分（濾掉 350 Hz 以下）有多響（分貝）。整段隔一陣子取一小段來量；回傳 [平均, 最響的 0.4 秒]
func _level(st: AudioStream, db: float) -> Array:
	const RATE := 11025.0
	var pb := st.instantiate_playback()
	var skip := AudioServer.get_mix_rate() / RATE
	var win := int(RATE * 0.4)
	var total := 0.0
	var top := 0.0
	var n := 0
	var at := 0.0
	var step := maxf(0.4, st.get_length() / 40.0)
	while at < st.get_length():
		pb.start(at)
		var x := pb.mix_audio(skip, win)
		var low := 0.0
		var low2 := 0.0
		var sum := 0.0
		for v in x:
			low += (v.x - low) * 0.18            # 兩級，350 Hz
			low2 += (v.x - low - low2) * 0.18
			sum += (v.x - low - low2) * (v.x - low - low2)
		sum /= win
		total += sum
		top = maxf(top, sum)
		n += 1
		at += step
	return [linear_to_db(sqrt(total / n)) + db, linear_to_db(sqrt(top)) + db]

func _balance() -> void:
	var s := Sound.i
	var tune := {}
	for k: String in ["combat", "base"]:
		s.music(k)
		for i in 240:                    # 等淡入完
			s._process(1.0 / 30.0)
		tune[k] = _level(s._music[k].stream, s._music[k].volume_db)
	s.victory()
	tune["win"] = _level(s._music["win"].stream, s._music["win"].volume_db)
	(s._music["win"] as AudioStreamPlayer).stop()
	s.music("combat")
	for i in 240:
		s._process(1.0 / 30.0)
	var before: float = s._music["combat"].volume_db
	var least := before
	var gun := {"主砲": _heard(s.cannon.bind(s.listener, 1.0)), "標準": _heard(_gat.bind(0.07)), "高速": _heard(_gat.bind(0.045)), "重型": _heard(_gat.bind(0.125))}
	for i in 60:                         # 連續開火兩秒
		if i % 10 == 0:
			s.cannon(s.listener, 1.0)
		s._process(1.0 / 30.0)
		least = minf(least, s._music["combat"].volume_db)
	_hush()
	say(is_zero_approx(before) and is_zero_approx(least) and is_zero_approx(s._music["win"].volume_db), "音樂照原本的大小播，交火時不會變小", "開火前 %.1f、開火中最小 %.1f 分貝（0＝原本大小）" % [before, least])
	say(gun["標準"] > -45.0 and gun["高速"] > -45.0 and gun["重型"] > -45.0 and gun["主砲"] > gun["標準"], "座機的機砲聽得到，主砲比機砲大聲",
		"戰場音樂平均 %.1f（最響 %.1f）；%s 分貝" % [tune.combat[0], tune.combat[1], "、".join(gun.keys().map(func(k: String) -> String: return "%s %.1f" % [k, gun[k]]))])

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

## 提示音（主人 2026-12-28：「乾脆利落」「盡量簡單就好」）：短短一聲，同一種不連續響，不同的不疊在一起。
## 很久才一次的完整播放：起霧、武裝列車的汽笛、全部達成與晉升的小號
func _alerts() -> void:
	var long := []
	var sec := {}
	for k: String in ["siren", "howl", "radio", "bell", "supply", "bell2", "wind", "horn"]:
		for x: AudioStream in Sound.i._streams[k]:
			sec[k] = maxf(float(sec.get(k, 0.0)), x.get_length())
		if sec[k] > 1.0 and k not in ["bell2", "wind", "horn"]:
			long.append(k)
	say(long.is_empty() and sec.wind > 5.0 and sec.horn > 2.7 and sec.bell2 > 4.1, "提示音都在 1 秒內；很久才一次的起霧、武裝列車、全部達成完整播放", "、".join(sec.keys().map(func(k: String) -> String: return "%s %.2f" % [k, sec[k]])))
	paused = true
	_hush()
	var s := Sound.i
	s._alerts.clear()
	s._alert_free = 0.0
	s.played.clear()
	for i in 6:                      # 六門火箭砲同時齊射，同時機場也派了飛機來
		s.alert("howl")
	s.alert("siren")
	await wait(1)
	var first := s.played.duplicate()
	await seconds(1.2)
	paused = false
	say(first == {"howl": 1} and s.played == {"howl": 1, "siren": 1}, "六門火箭砲同時齊射只響一聲，空襲提示排在後面", "一開始 %s，之後 %s" % [first, s.played])

## 安裝炸藥的聲音跟著動作走，中斷就停
func _charge() -> void:
	var s := Sound.i
	s.hold("tap", 0.3)
	await wait(3)
	var on := s._work.playing
	paused = true
	await wait(2)
	var at := s._work.get_playback_position()
	await seconds(0.3)
	on = on and s._work.get_playback_position() == at      # 按暫停時跟著停
	paused = false
	s.release()
	say(on and not s._work.playing and absf(s._work.stream.get_length() - Demolition.TIME) < 0.1, "安裝炸藥的聲音和安裝時間一樣長，暫停、中斷就停", "%.2f 秒，安裝 %.1f 秒" % [s._work.stream.get_length(), Demolition.TIME])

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

## 俯衝的尖嘯是那架飛機發出來的：開始俯衝才有，拉起後就收掉
func _dive() -> void:
	var me := bt.player as Unit
	bt.events.raid.send(["geier"], me.pos + Vector3(0, 0, 90), 90.0)
	var u: Unit = bt.events.raid.squad.alive_members()[-1]
	var m: Dictionary = bt.ai.brain(u).mem
	var before := false
	var top := 0.0
	var high := 0.0
	var after := 0.0
	for i in 900:
		await process_frame
		me.hull().hp = me.hull().max_hp
		u.hull().hp = u.hull().max_hp
		var v: EngineSound.Voice = Sound.i._engines.voices.get(-u.get_instance_id())
		if i == 30:
			before = v != null
			u.place(me.pos.x, me.pos.z + 90.0, PI)
			m.state = "dive"
		elif i > 30 and v and str(m.state) == "dive":
			top = maxf(top, v.now)
			high = maxf(high, v.rate)
		elif i > 30 and str(m.state) != "dive":
			after += 1.0 / 60.0
			if v == null:
				break
	say(not before and top > 0.1 and high > 1.1 and after < 4.0, "俯衝的尖嘯由飛機發出，越衝越尖，拉起就收掉", "最大聲 %.2f，音高 %.2f 倍，拉起後 %.1f 秒收掉" % [top, high, after])
	bt.ai.air.remove(u)

## 呼叫空投：運輸機自己有引擎聲，箱子真的著地才「砰」一聲
func _airdrop() -> void:
	var me := bt.player as Unit
	me.place(60.0, 760.0, 0.0)                                # 內陸平地：海邊那幾格找不到能空投的地方
	var cell := MapGeo.cell_of(me.pos)
	var sent: bool = bt.support.send("drop", cell.x, cell.y)
	var f: Support.Flight = bt.support._flights.back()
	f.hp = 1e6                       # 這裡只聽聲音，不看會不會被打下來
	f.node.position = Vector3(f.target.x, Gfx.height(f.target.x, f.target.z) + Support.ALTITUDE, f.target.z) - f.dir * 100.0
	me.place(f.target.x + 14.0, f.target.z, 0.0)
	Sound.i.played.clear()
	var top := 0.0
	var early := 0
	var landed := false
	var id := f.node.get_instance_id()
	for i in 600:
		await process_frame
		me.hull().hp = me.hull().max_hp
		var v: EngineSound.Voice = Sound.i._engines.voices.get(id)
		top = maxf(top, v.now if v else 0.0)
		landed = not bt.support._crates.is_empty() and not bool(bt.support.supplies()[-1].falling)
		if landed:
			break
		early += int(Sound.i.played.get("crate", 0))
	say(sent and landed and top > 0.1 and early == 0 and int(Sound.i.played.get("crate", 0)) == 1, "呼叫空投：運輸機飛過有引擎聲，箱子著地才響一聲", "引擎最大聲 %.2f，著地 %d 聲" % [top, int(Sound.i.played.get("crate", 0))])

func _whistles() -> int:
	var n := 0
	for k: String in Sound.i.played:
		n += int(Sound.i.played[k]) if k.begins_with("whistle") else 0
	return n

## 敵方火箭落到旁邊有呼嘯聲（主人 2026-12-28），一枚一枚響、不糊成一團；座機自己打的不會
func _rockets() -> void:
	var me := bt.player as Unit
	bt.ai.set_process(false)
	var r: Rockets = bt.ai.rockets
	r._shells.clear()                # 前面幾項打到一半的齊射，不算進來
	var foe: Unit = bt.combat.units.filter(func(x: Unit) -> bool: return x != me and x.alive)[0]
	var from := Vector3(me.pos.x + 150.0, Gfx.height(me.pos.x + 150.0, me.pos.z) + 3.0, me.pos.z)
	Sound.i.played.clear()
	for k in 6:
		r.launch(foe, from, me.pos + Vector3(0, 0, 20.0 + k), 0.7)
		await seconds(0.45)
	await seconds(6.0)
	var single := _whistles()
	Sound.i.played.clear()
	for k in 18:                     # 三門同時：18 枚幾乎一起落下
		r.launch(foe, from, me.pos + Vector3(0, 0, 20.0 + k % 6), 0.7)
	await seconds(8.0)
	var crowd := _whistles()
	Sound.i.played.clear()
	r.launch(me, me.pos + Vector3(0, 2, 0), me.pos + Vector3(0, 0, 40), 0.9)
	await seconds(4.0)
	bt.ai.set_process(true)
	say(single == 6 and crowd >= 1 and crowd <= 3 and _whistles() == 0, "敵方火箭落到旁邊一枚一聲，18 枚一起落下不會糊成一團，座機自己打的不會", "六枚接連落下響 %d 聲，18 枚同時響 %d 聲" % [single, crowd])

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

## 敵方電報的內容要和戰場實況一致（主人 2026-12-28：「所有的摩斯密碼我希望內文是真的有回報」）
func _reports() -> void:
	var me := bt.player as Unit
	var ai: EnemyAI = bt.ai
	ai.set_process(false)
	var here := func() -> String:
		var c := MapGeo.cell_of(me.pos)
		return MapGeo.cell_name(c.x, c.y)
	# 一、每一種單位都查得到代號；沒列到的固定設施才用 STP
	var none := []
	var kinds := {}
	for u: Unit in bt.combat.units:
		if u != me and u.kind == "e":
			var w := Morse.who(u)
			kinds[w] = true
			if w == "STP" and str(u.data.eid) != "battgen":
				none.append(u.data.eid)
	say(none.is_empty() and kinds.size() >= 8, "每一種砲位與工事都有自己的代號", "%s%s" % ["、".join(kinds.keys()), "" if none.is_empty() else "；沒有的 " + str(none)])
	# 二、換三個地方、三支隊伍發現座機：車種與格子都要對
	var bad := []
	var got := []
	for spot: Array in [[60.0, 760.0, "pak40"], [-300.0, 300.0, "m_pz3"], [250.0, -420.0, "tbmg"]]:
		me.place(spot[0], spot[1], 0.0)
		var u: Unit = bt.combat.units.filter(func(x: Unit) -> bool: return x.alive and x != me and str(x.data.get("eid", "")) == spot[2] and ai.brain(x))[0]
		ai.brain(u).squad.fighting = false
		ai.contact.known = false
		Morse._free_at = 0.0
		ai.alert(u)
		var want := "KR %s %s" % [{"pak40": "PAK", "m_pz3": "PZ", "tbmg": "MG"}[spot[2]], here.call()]
		got.append(Morse.sent.back())
		if Morse.sent.back() != want:
			bad.append(want)
	say(bad.is_empty() and got[0].right(3) != got[1].right(3), "發現座機：電報寫的是誰發現、座機在哪一格", "%s%s" % ["、".join(got), "" if bad.is_empty() else "；應該是 " + str(bad)])
	# 三、整個敵方只報一次：被發現之後，別隊看到、趕來支援、被打中、報座標都不再發（主人 2026-12-29：「如果已經被發現了就不用重複通報」）
	var mates: Array = ai.squads.filter(func(x: Squad) -> bool: return not x.info.get("fixed", false) and not x.info.get("amb", false) and not x.alive_members().is_empty() and str(x.alive_members()[0].data.get("eid", "")) in ["m_pz3", "m_gw4c", "m_gs"])
	var first: Unit = mates[0].alive_members()[0]
	mates[1].alive_members()[0].place(first.pos.x + 15.0, first.pos.z, 0.0)
	me.place(60.0, 760.0, 0.0)
	var usual := ai.grace
	ai.grace = INF                                # 這一段只看我叫誰發現，其他敵人先不自己發現
	ai.set_process(true)
	var fresh := func() -> void:
		for q: Squad in ai.squads:
			q.fighting = false
		ai.contact.known = false
		Morse._free_at = 0.0
		Morse.sent.clear()
		Sound.i.played.erase("電報")
	await seconds(6.0)                            # 前面排隊的電報都發完
	fresh.call()
	ai.alert(first)
	var helped := false
	for i in 120:                                 # 鄰隊聽到後趕來支援
		await wait(1)
		helped = helped or mates[1].fighting
	for q: Squad in mates.slice(2, 5):
		ai.alert(q.alive_members()[0])
	ai.alert(first)
	await seconds(6.0)
	say(helped and Morse.sent.size() == 1 and int(Sound.i.played.get("電報", 0)) == 1, "被發現之後，別隊看到、趕來支援、再被打中都不重複通報", "鄰隊%s；五支隊伍，電報 %s" % ["趕來支援" if helped else "沒有來", str(Morse.sent)])
	# 四、沒人看得到、也沒有隊伍在追，過 10 秒才算跟丟；跟丟之後再被發現才再報一次
	fresh.call()
	ai.alert(first)
	for i in 360:
		mates[0].fighting = true                  # 還有一隊在追：12 秒都不算跟丟
		mates[0].calm = 0.0
		await wait(1)
	var chased: bool = ai.contact.known
	mates[0].fighting = false
	ai.alert(first)
	mates[0].fighting = false
	mates[1].fighting = false
	await seconds(8.0)
	mates[1].fighting = false
	var soon: bool = ai.contact.known
	await seconds(3.0)
	var lost: bool = not ai.contact.known
	ai.alert(first)
	await seconds(2.0)
	say(chased and soon and lost and Morse.sent.size() == 2, "跟丟（沒人在追、10 秒沒人看到）之後再被發現，才再通報一次", "有人在追 %s、8 秒 %s、11 秒 %s；電報 %s" % ["沒跟丟" if chased else "跟丟了", "沒跟丟" if soon else "跟丟了", "跟丟了" if lost else "沒跟丟", str(Morse.sent)])
	# 五、發現座機後隔一秒才發報，不和命中聲疊在一起；這一秒內整隊被打光就不發，下一隊發現時再報（主人 2026-12-29：「改成隔一秒」）
	var late := []
	for dead: bool in [false, true]:
		await seconds(3.0)
		fresh.call()
		Sound.i._radio.stop()
		ai.alert(first)
		if dead:
			for m: Unit in mates[0].members:
				m.alive = false
		var gap := -1.0
		for i in 90:
			if int(Sound.i.played.get("電報", 0)) > 0:
				gap = i / 30.0
				break
			await wait(1)
		late.append(gap)
	for m: Unit in mates[0].members:
		m.alive = true
	Morse._free_at = 0.0
	Morse.sent.clear()
	ai.alert(mates[2].alive_members()[0])
	say(late[0] >= 0.95 and late[0] <= 1.1 and late[1] < 0.0 and Morse.sent.size() == 1, "發現座機後隔一秒才發報；一秒內就被打光的隊伍不發，下一隊發現時再報", "%.2f 秒；被打光的那次%s；下一隊 %s" % [late[0], "沒有電報" if late[1] < 0.0 else " %.2f 秒響了" % late[1], str(Morse.sent)])
	ai.grace = usual
	ai.set_process(false)
	# 六、事件：出動幾輛、去哪裡都是真的
	me.place(60.0, 760.0, 0.0)
	Morse._free_at = 0.0
	bt.events._run("reinf")
	var squad: Squad = bt.events._parties["reinf"]
	var a: String = Morse.sent.back()
	Morse._free_at = 0.0
	bt.events._run("spotter")
	var b: String = Morse.sent.back()
	Morse._free_at = 0.0
	Sound.i.played.clear()
	Sound.i._alert_free = 0.0
	bt.events._run("train")
	var c: String = Morse.sent.back()
	var head: Unit = bt.events._train.squad.members[0] if bt.events._train else null
	var at := MapGeo.cell_of(head.pos) if head else Vector2i.ZERO
	await wait(2)
	var cars := []
	if head:
		for u: Unit in bt.events._train.squad.members:
			cars.append(Morse.who(u))
	for u: Unit in bt.combat.units:
		if str(u.data.get("eid", "")) in ["m_tz", "m_ms"]:
			cars.append(Morse.who(u))
	say(cars.size() >= 5 and cars.all(func(x: String) -> bool: return x == "ZUG"), "武裝列車每節車廂、送葬列車、列車砲都用列車的代號", str(cars))
	say(a == "QRV %dPZ %s" % [squad.members.size(), here.call()] and b == "QRV FL " + here.call() and head != null and c == "QRV ZUG " + MapGeo.cell_name(at.x, at.y) and int(Sound.i.played.get("horn", 0)) == 1, "增援、觀測機、武裝列車出動：輛數與格子都是真的", "%s、%s、%s" % [a, b, c])
	# 五、組一段電報要很快，不然手機會頓
	Morse.wave("QTH VB F9 46", 560.0)
	var t := Time.get_ticks_usec()
	for i in 20:
		Morse.wave("QTH VB F9 46", 560.0)
	var ms := (Time.get_ticks_usec() - t) / 20000.0
	say(ms < 5.0, "組一段電報不會讓畫面頓一下", "%.2f 毫秒" % ms)
	ai.set_process(true)
