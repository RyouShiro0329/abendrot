extends "res://tests/battle_case.gd"
# 結算與數據報告檢查：命中率與傷害來源有沒有記對、幀數怎麼算、一場要一口氣打完（中途關掉遊戲照樣結算）、切到背景自動暫停。
# 用法見 battle_case.gd。真的把遊戲砍掉再開的流程在 cut-short.gd。

func cases() -> void:
	bt._ended = false
	await seconds(1.0)
	await _hits()
	_sources()
	_frames()
	await _background()
	_settle()
	await _killed()

## 主砲打 10 發：開火數、命中數、傷害要和敵人實際少掉的耐久一致
func _hits() -> void:
	var st: BattleStats = bt.combat.stats
	var foe := nearest("m_tm")
	if foe == null:
		foe = bt.combat.units[0]
	var hull := foe.hull()
	for k: String in foe.parts:            # 每個部位都很耐打：靶車中途殉爆的話，後面幾發打的就是殘骸了
		(foe.parts[k] as Part).max_hp = 1e6
		(foe.parts[k] as Part).hp = 1e6
	for i in 10:
		var at := hull.aim_point()
		var from := at + Vector3(0, 14, -3) if i < 6 else at + Vector3(0, 90, 60)      # 前六發貼著打，後四發往天上打
		bt.shots.fire(bt.player, from, at if i < 6 else from + Vector3(0, 50, 5), 0.0, 170.0, 9999.0, 50.0, true)
		await wait(12)
	await seconds(2.0)
	var g: Array = st.guns.get("主砲", [0, 0, 0, 0.0])
	say(g[0] == 10 and g[1] == 6 and g[2] == 0, "主砲開 10 發、6 發對著敵人：記成 10 發中 6", str(g))
	var lost := 0.0
	for k: String in foe.parts:
		var p: Part = foe.parts[k]
		lost += p.max_hp - p.hp
	say(g[3] > 200.0 and absf(lost - g[3]) < 1.0, "記下的傷害和敵人實際少掉的耐久對得上", "記 %.0f、少掉 %.0f" % [g[3], lost])
	bt.shots.fire(bt.player, hull.aim_point() + Vector3(0, 14, -3), hull.aim_point(), 0.0, 170.0, 0.1, 50.0, true)
	await seconds(0.5)
	say(st.guns["主砲"][2] + st.guns["主砲"][4] == 1, "打不穿的記成跳彈或沒打穿", str(st.guns["主砲"]))
	bt.combat.kill(foe, false)
	await wait(2)
	var before: Array = st.guns["主砲"].duplicate()
	bt.shots.fire(bt.player, foe.hull().center() + Vector3(0, 14, -3), foe.hull().center(), 0.0, 170.0, 9999.0, 50.0, true)
	await seconds(0.5)
	say(st.guns["主砲"][0] == before[0] + 1 and st.guns["主砲"][1] == before[1], "打在殘骸上不算命中", str(st.guns["主砲"]))

## 座機受傷：來源名稱、合計要等於實際扣掉的耐久
func _sources() -> void:
	var c: Combat = bt.combat
	var me: Unit = bt.player
	var hull := me.hull()
	c.player_rack = 0.0
	var foe: Unit = c.units[0]
	var was := hull.hp
	c.hurt(hull, 9999.0, 10.0, Vector3.BACK, Vector3.FORWARD, hull.center(), false, false, BattleStats.name_of(foe))
	c.hurt(hull, 9999.0, 10.0, Vector3.BACK, Vector3.FORWARD, hull.center(), false, false, BattleStats.name_of(foe))
	var t: Dictionary = c.stats.taken
	var mine: Array = t.get(str(foe.data.name), [0, 0.0])
	say(mine[0] == 2 and absf(mine[1] - (was - hull.hp)) < 0.01, "敵人打中座機：記在那種單位名下，數字等於扣掉的耐久", "%s %s、扣 %.1f" % [foe.data.name, mine, was - hull.hp])
	var ring := func() -> float:
		var n := 0.0
		for k: String in me.parts:
			n += (me.parts[k] as Part).hp
		return n
	var total: float = ring.call()
	c.splash(me, hull.center() + Vector3(0, 0, 2), 6.0, 20.0, null, "地雷")
	say(t.has("地雷") and t["地雷"][1] > 5.0 and absf(t["地雷"][1] - (total - float(ring.call()))) < 0.5, "爆風記在來源名下", "%s，座機少掉 %.1f" % [t.get("地雷"), total - float(ring.call())])
	say(c.stats.last == "地雷", "記得最近一次是誰打的", c.stats.last)
	me.parts.legL.fix = 0.0
	c.break_part(me.parts.legL, Vector3.UP)
	c.break_part(me.parts.legL, Vector3.UP)
	say(c.stats.stalls == 1, "停擺只在真的停擺那一下記一次", str(c.stats.stalls))
	(me.parts.legL as Part).mend(1.0)

## 幀數的算法：990 幀各 20 毫秒、10 幀各 100 毫秒 → 平均 48.1、最差 1% 正好是那 10 幀（每秒 10 幀）
func _frames() -> void:
	var f := FrameLog.new()
	f.battle = bt
	for i in 990:
		f.add(20000)
	for i in 10:
		f.add(100000)
	say(absf(f.average() - 48.08) < 0.05 and absf(f.low() - 10.0) < 0.05 and f.hitches == 0, "平均與最差 1% 算得對", "平均 %.2f、最差 1%% %.2f" % [f.average(), f.low()])
	f.add(400000)
	say(f.hitches == 1 and f.worst == 400000, "超過 0.1 秒的一幀算卡頓", "%d 次、最久 %d 毫秒" % [f.hitches, f.worst / 1000])
	for i in 200:
		f.add(50000)                    # 每秒 20 幀，跑 10 秒
	var r := f.report()
	say(r.slow.size() == 4 and float(r.slow[0]) < 25.0 and str(r.slow[2]) != "", "記得最慢的 10 秒發生在哪裡", str(r))
	f.free()
	say(bt.frames_log.average() > 0.0, "戰場上真的有在量", "平均 %.0f" % bt.frames_log.average())

## 切到背景：暫停、記下戰果；過場中與已經結束就不暫停
func _background() -> void:
	Settlement.drop()
	bt.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	bt.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)      # 手機兩個通知都會來，面板只能開一個
	await wait(3)
	var pages := bt.get_children().filter(func(n: Node) -> bool: return n is BattleSettings)
	say(paused and pages.size() == 1, "切到背景自動暫停，面板只開一個", "%d 個" % pages.size())
	say(FileAccess.file_exists(Settlement.PATH), "切到背景時先記下戰果", "")
	var clock: float = bt.combat.clock
	await seconds(2.0)
	say(is_equal_approx(bt.combat.clock, clock), "回來前戰場不會走", "")
	if not pages.is_empty():
		pages[0].close_settings()
	await seconds(0.5)
	say(not paused and bt.combat.clock > clock, "按「繼續作戰」接著打", "")
	bt.landing.active = true
	bt.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	say(not paused, "過場中切走不跳暫停面板", "")
	bt.landing.active = false

## 補結算：和當場撤離同一套算法，只扣一次；壞掉的檔不罰
func _settle() -> void:
	Supply.load_all()
	var foe: Unit = bt.combat.units[0]
	for i in 3:
		bt.ledger.objective()
	(bt.player.parts.gat as Part).hp = 1.0
	bt.pilot.carried = "L"
	var stock := int(Supply.stock.ammo)
	var kit: String = Game.loadout.mod.kit
	Game.loadout.mod.kit = "de"      # 帶著野戰套件，才看得出熟練場次有沒有多算
	Settlement.keep(bt)
	var size := FileAccess.get_file_as_string(Settlement.PATH).length()
	var t := Time.get_ticks_usec()
	Settlement.keep(bt)
	t = Time.get_ticks_usec() - t
	say(size > 200 and size < 6000 and t < 8000, "中途記下的戰果很小、寫得快（不會讓手機頓一下）", "%d 位元組、%.2f 毫秒" % [size, t / 1000.0])
	var want := Settlement.draft(bt, false, "")
	var spent := Supply.spent
	var earned := Supply.earned
	var sorties := Supply.sorties.duplicate()
	var back := Settlement.settle()
	var r := Game.result
	say(back and Settlement.unread and int(want.bill.paid) > 0 and Supply.spent - spent == int(want.bill.paid), "中途關掉：維修費照扣", "扣 %d，應扣 %d" % [Supply.spent - spent, int(want.bill.paid)])
	say(Supply.earned == earned, "已經拿到的補給券不會再發一次", "%d → %d" % [earned, Supply.earned])
	say(not r.won and str(r.reason) == "作戰中途離開" and int(r.kills) == bt.hud.kills and r.stats.guns.size() > 0, "算作戰失敗，數據報告也還在", "%s、擊毀 %d" % [r.reason, r.kills])
	say(int(Supply.stock.ammo) == stock + 1, "沒用掉的任務物資還回庫存", "%d → %d" % [stock, int(Supply.stock.ammo)])
	say(Supply.sorties == sorties, "中途關掉不算帶著套件撤離一場", str(Supply.sorties))
	Settlement.apply(Settlement.draft(bt, false, ""))
	say(int(Supply.sorties.get("de", 0)) == int(sorties.get("de", 0)) + 1 and not Game.result.cut, "真的撤離才算一場", str(Supply.sorties))
	Game.loadout.mod.kit = kit
	spent = Supply.spent
	say(not Settlement.settle() and Supply.spent == spent, "再開一次遊戲不會重複扣", "")
	for bad: String in ["", "{\"v\":1", "[]", "{\"v\":99}", "{\"v\":1,\"bill\":{\"paid\":5}}"]:
		var f := FileAccess.open(Settlement.PATH, FileAccess.WRITE)
		f.store_string(bad)
		f.close()
		if Settlement.settle() or Supply.spent != spent or FileAccess.file_exists(Settlement.PATH):
			say(false, "檔案寫到一半就沒電：不罰、不當機", bad)
			return
	say(true, "檔案寫到一半就沒電：不罰、不當機", "五種壞檔都略過並刪掉")
	bt.pilot.carried = ""
	# 目標全部完成才關掉：和「按撤離」一樣算勝利、拿得到任務獎勵
	for ob: Mission.Objective in bt.mission.objectives:
		ob.left = 0
	var prize := int((bt.map.info.ms[0] as Dictionary).get("tp", 0))
	Settlement.keep(bt)
	earned = Supply.earned
	Settlement.settle()
	say(Game.result.won and Supply.earned - earned == prize and prize > 0, "目標全部完成後才關掉：算勝利，任務獎勵照發", "+%d" % (Supply.earned - earned))
	bt.mission.refresh(bt.combat.units, bt.ai)
	say(foe != null, "檢查完戰場還在", "")

## 座機被擊毀的當下就記下來；正常回基地後檔案要刪掉
func _killed() -> void:
	Settlement.drop()
	bt._keep_tick = 9.0
	var c: Combat = bt.combat
	c.stats.hull_low = 1.0
	c.splash(bt.player, bt.player.hull().center(), 8.0, 1e6, null, "遠砲兵陣地")
	await wait(3)
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(Settlement.PATH)) if FileAccess.file_exists(Settlement.PATH) else null
	say(not bt.player.alive and d is Dictionary and not d.alive and d.reason == "座機被擊毀" and d.stats.killer == "遠砲兵陣地", "座機被擊毀馬上記下來，致命一擊是誰也有", str(d.stats.killer) if d is Dictionary else "沒有檔案")
	bt.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	say(not paused, "座機已經被擊毀就不跳暫停面板", "")
	var spent := Supply.spent
	var done := [0]
	bt.finished.disconnect(bt.finished.get_connections()[0].callable)
	bt.finished.connect(func(): done[0] += 1)
	bt.end(false, "座機被擊毀")
	bt.end(false, "座機被擊毀")
	say(done[0] == 1 and Supply.spent - spent == int(Game.result.bill.paid) and not FileAccess.file_exists(Settlement.PATH), "正常回基地：只結算一次，中途紀錄刪掉", "扣 %d" % (Supply.spent - spent))
	await seconds(12.0)
	say(not FileAccess.file_exists(Settlement.PATH), "結束後不會又寫出中途紀錄", "")
