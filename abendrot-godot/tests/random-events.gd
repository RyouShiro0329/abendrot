extends "res://tests/battle_case.gd"
# 隨機事件（battle/event_deck.gd 抽籤、battle/events.gd 發生）。--case=名稱 只跑一段：
#   deck   只看抽籤：15 分鐘抽幾次、隔多久、一輪六種不重複、不成立的會跳過、只剩兩三種成立時不會同一種一直來
#   can    每一種事件什麼時候不成立：油料或預備隊沒了、機場沒了或沒電、同一種還沒結束、場上還有事件叫來的敵人
#   live   在戰場上連抽很多次：敵人不會越疊越多、補給箱不會被蓋掉、訊息只講發生什麼事
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/random-events.gd -- --norotate --battle --seed=3 --nocine --at=-400,400 --grace=0 --calm

var told := []                   # 戰場訊息

func cases() -> void:
	bt.combat.announced.connect(func(t: String): told.append(t))
	bt.events._deck._left = INF              # 時間由這裡控制
	bt.events._raid = INF                    # 機場固定的空襲不在這裡測
	for c: String in ["deck", "can", "live"]:
		if not DevArgs.has("case") or c in DevArgs.text("case").split(","):
			await call("case_" + c)

# ---- 抽籤 ----

## 照時間抽 minutes 分鐘，回傳 [[第幾秒, 代號], …]
func _play(deck: EventDeck, minutes: float, can: Callable) -> Array:
	var out := []
	var t := 0.0
	while t < minutes * 60.0:
		t += 0.4
		if deck.tick(0.4):
			out.append([t, deck.draw(can)])
	return out

func case_deck() -> void:
	var first := []
	var gaps := []
	var counts := []
	var rounds := true
	var twice := false
	for i in 40:
		var got := _play(EventDeck.new(), 15.0, func(_k: String) -> bool: return true)
		first.append(got[0][0])
		counts.append(got.size())
		for k in got.size():
			if k > 0:
				gaps.append(got[k][0] - got[k - 1][0])
				twice = twice or got[k][1] == got[k - 1][1]
		for a in range(0, got.size() - 5, 6):
			var six := {}
			for x: Array in got.slice(a, a + 6):
				six[x[1]] = true
			rounds = rounds and six.size() == 6
	say(first.min() >= 50.0 and first.max() <= 95.5, "第一件在離開海灘後 50～95 秒", "%.0f～%.0f 秒" % [first.min(), first.max()])
	say(gaps.min() >= 89.5 and gaps.max() <= 140.5, "之後每隔 90～140 秒一件", "%.0f～%.0f 秒" % [gaps.min(), gaps.max()])
	say(counts.min() >= 6 and counts.max() <= 10, "15 分鐘抽 6～10 次，整場持續", "%d～%d 次" % [counts.min(), counts.max()])
	say(rounds, "六種都抽過一輪才會重來", "試了 40 場")
	say(not twice, "不會連續兩次同一種", "")
	# 有一種永遠不成立：跳過它、別種照樣一直來，沒有一次浪費掉
	var got := _play(EventDeck.new(), 60.0, func(k: String) -> bool: return k != "reinf")
	var kinds := got.map(func(x: Array) -> String: return x[1])
	say(not kinds.has("reinf") and not kinds.has("") and EventDeck.KINDS.all(func(k: String) -> bool: return k == "reinf" or kinds.count(k) >= 3), "不成立的跳過，直接改抽別種", "一小時：%s" % str(kinds))
	# 只剩濃霧與補給成立（場上還有敵人沒解決）：不會每次都是它們，至少隔兩次
	got = _play(EventDeck.new(), 60.0, func(k: String) -> bool: return k in ["weather", "supply"])
	kinds = got.map(func(x: Array) -> String: return x[1])
	var apart := 99
	for i in kinds.size():
		var n: int = kinds.find(kinds[i], i + 1)
		if kinds[i] != "" and n > 0:
			apart = mini(apart, n - i)
	say(apart >= 3 and kinds.has("") and kinds.has("weather") and kinds.has("supply"), "只剩兩種成立時，同一種至少隔兩次", str(kinds))
	var none := EventDeck.new()
	say(none.draw(func(_k: String) -> bool: return false) == "" and none.draw(func(_k: String) -> bool: return true) != "", "全都不成立就等下一次，之後照樣抽得到", "")
	var dev := EventDeck.new()
	dev.only("supply", 3.0)
	var only := _play(dev, 15.0, func(_k: String) -> bool: return true)
	say(only.size() == 1 and only[0][1] == "supply" and only[0][0] <= 3.5, "開發參數 --event：3 秒後發生那一種，只有一次", str(only))

# ---- 成不成立 ----

## 把事件叫來的敵人都打掉
func _beat() -> void:
	for k: String in bt.events._parties:
		for u: Unit in (bt.events._parties[k] as Squad).alive_members():
			bt.combat.kill(u, true)
	for u: Unit in bt.combat.units:
		if u.alive and RailTraffic.moving(u):
			bt.combat.kill(u, true)
	await wait(3)

func case_can() -> void:
	var ev: BattleEvents = bt.events
	await seconds(1.0)                       # 戰區設施要先數過一次
	say(["reinf", "strafe", "weather", "supply", "spotter"].all(ev.can), "一開始這幾種都成立", "")
	ev.theater.lost["油料"] = true
	say(not ev.can("reinf"), "油料堆棧沒了：增援不成立", "")
	ev.theater.lost.erase("油料")
	ev.theater.lost["預備隊"] = true
	say(not ev.can("reinf"), "預備隊沒了：增援不成立", "")
	ev.theater.lost.erase("預備隊")
	ev._run("weather")
	say(ev.fog and not ev.can("weather") and ev.can("reinf"), "霧還沒散：濃霧不成立，別種照樣可以", "")
	ev._fog_left = 0.3
	await seconds(1.0)
	say(not ev.fog and ev.can("weather"), "霧散了又可以", "")
	ev._run("supply")
	say(not ev.can("supply"), "補給還沒領：補給不成立", "")
	bt.player.place(ev._crate.position.x, ev._crate.position.z, 0.0)
	await seconds(0.5)
	say(ev._crate == null and ev.can("supply"), "領走之後又可以", "")
	for k: String in ["reinf", "spotter", "strafe"]:
		ev._run(k)
		await wait(2)
		say(ev.busy(k) and not ev.can(k) and BattleEvents.FOES.all(func(x: String) -> bool: return not ev.can(x)) and ev.can("weather") and ev.can("supply"), "%s的敵人還活著：不會再來一批，也不叫別的敵人來" % k, "")
		await _beat()
		say(not ev.busy(k) and ev.can("reinf"), "%s的敵人打光了，又可以" % k, "")
	# 上一批是機場固定的空襲，不是事件叫來的
	ev.raid.send(["geier"], ev.theater.where("機場設施"), 210.0)
	say(not ev.can("strafe") and ev.can("reinf"), "機場派來的飛機還在：低空空襲不成立，別種照樣可以", "")
	for u: Unit in ev.raid.squad.alive_members():
		bt.combat.kill(u, true)
	say(ev.can("strafe"), "飛機打掉之後又可以", "")
	# 機庫全部斷電（發電機被打掉），但跑道旁的設施還在
	var gens: Array = bt.combat.units.filter(func(u: Unit) -> bool: return bt.ai.brain(u) != null and bt.ai.brain(u).squad.name == "機場設施" and u.parts.has("gen"))
	for u: Unit in gens:
		(u.parts["gen"] as Part).alive = false
	say(int(ev.theater.hangar_stats().powered) == 0 and int(ev.theater.alive.get("air", 0)) > 0 and not ev.can("strafe"), "機庫沒有電：低空空襲不成立", "設施還有 %d 個" % int(ev.theater.alive.get("air", 0)))
	for u: Unit in gens:
		(u.parts["gen"] as Part).alive = true

# ---- 戰場上連抽 ----

func case_live() -> void:
	var ev: BattleEvents = bt.events
	var base := {}
	for u: Unit in bt.combat.units:
		base[u] = true
	var most := 0
	var crates := {}
	var lost := false
	var seen := {}
	var foes := []
	var before := told.size()
	for i in 26:
		var box: Variant = ev._crate
		ev._deck._left = 0.0
		await wait(16)
		if box != null and is_instance_valid(box) and ev._crate != box:
			lost = true                    # 還沒領的箱子被換掉了
		if ev._crate:
			crates[ev._crate] = true
		var parties: Array = BattleEvents.FOES.filter(ev.busy)
		most = maxi(most, parties.size())
		for k: String in parties:
			seen[k] = true
			if foes.is_empty() or foes[-1] != k:
				foes.append(k)
		if i % 4 == 3:                     # 過一陣子把叫來的敵人打掉、霧散掉；補給一直不領
			await _beat()
			ev._fog_left = 0.0
			await wait(14)
	say(most == 1, "事件叫來的敵人最多同時一批", "抽了 26 次，輪流來的：%s" % str(foes))
	say(seen.size() == 4, "四種敵人都來過", str(seen.keys()))
	say(crates.size() == 1 and not lost, "補給箱沒領就不會被蓋掉", "場上 %d 箱" % crates.size())
	var texts := told.slice(before)
	say(not texts.is_empty() and texts.all(func(t: String) -> bool: return not ("隨機" in t or "【" in t or "事件" in t)), "訊息只講發生什麼事，不提隨機事件", str(texts.filter(func(t: String) -> bool: return "增援從" in t or "空襲" in t or "濃霧籠罩" in t or "補給箱" in t or "觀測機" in t or "列車" in t).slice(0, 8)))
	var want := ["裝甲增援從", "低空空襲警報", "濃霧籠罩", "補給箱已降落", "觀測機升空", "武裝列車"]
	say(want.all(func(w: String) -> bool: return texts.any(func(t: String) -> bool: return w in t and MessageFilter.shows(t))), "六種都會說現在發生什麼事，而且畫面上看得到", "")
