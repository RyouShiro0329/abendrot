extends "res://tests/battle_case.gd"
# 列車與座機（主人 2026-12-28：碰到行駛中的列車就會被撞毀）。被撞毀就不能接著測下一項，所以一次只跑一種：
#   --case=front　武裝列車從正面開過來：不煞車、先鳴笛出橫幅，碰到才算撞毀，殘骸不卡在車廂裡
#   --case=tz、ms　送葬列車、開往轉車台的列車砲，同上
#   --case=side　從側面走進行駛中的車廂也會撞毀
#   --case=safe　站在軌道旁邊讓它過去沒事；停著的車廂只擋路、走不進去
# 用法見 battle_case.gd；參數：--nocine --at=40,420 --grace=999 --allopt。

var told := []

func cases() -> void:
	bt._ended = true                       # 撞毀之後不結算
	bt.combat.announced.connect(func(t: String) -> void: told.append(t))
	var which := DevArgs.text("case")
	var tz := _find("tz")
	var ms := _find("ms")
	if which == "tz":
		await _front(tz, "送葬列車", 32.0)
	elif which == "ms":
		tz.pos.y = -500.0
		await _front(ms, "列車砲", 24.0)
	else:
		for u: Unit in bt.combat.units.duplicate():      # 只留武裝列車：送葬列車還在就不會來
			if RailTraffic.on_rails(u) and not Spec.of(u).get("stat", false):
				bt.combat.units.erase(u)
				bt.ai.leave(u)
				u.queue_free()
		await wait(2)
		if bt.events.can("train"):
			bt.events._run("train")
		await wait(1)
		var t: ArmoredTrain = bt.find_child("ArmoredTrain", true, false)
		say(t != null, "武裝列車開進來了", "")
		if t == null:
			return
		var r: ArmoredTrain.Rake = t.rakes[0]
		await seconds(6.0)
		if which == "front":
			await _front(r.cars[0].unit, "武裝列車", 45.0)
		elif which == "side":
			await _side(r.cars[1].unit)
		else:
			await _safe(t, r)

func _find(mid: String) -> Unit:
	for u: Unit in bt.combat.units:
		if str(u.data.get("mid", "")) == mid:
			return u
	return null

func _reach(u: Unit) -> Vector2:
	return Vector2(bt.player.pos.x - u.pos.x, bt.player.pos.z - u.pos.z).rotated(u.yaw)

## 站在列車前面 ahead 公尺的軌道上不動，直到被撞或過了很久
func _front(u: Unit, title: String, ahead: float) -> void:
	var me: Unit = bt.player
	var t := 0.0
	while TrainStrike.speed(u) < 2.0 and t < 40.0:      # 等它起步
		me.place(u.pos.x + 90.0, u.pos.z, 0.0)
		await process_frame
		t += 1.0 / 30.0
	var way := u.vel.normalized()
	var half := RailTraffic.half(u)
	var p: Vector3 = u.pos + way * (half + ahead)
	var line: TrainStrike = bt.trains
	line._on_track(p)                      # 建好路線表
	var best := INF
	var spot := p
	for l: PackedVector2Array in line._lines:
		for i in range(1, l.size()):
			var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), l[i - 1], l[i])
			if q.distance_to(Vector2(p.x, p.z)) < best:
				best = q.distance_to(Vector2(p.x, p.z))
				spot = Vector3(q.x, 0, q.y)
	me.place(spot.x, spot.z, 0.0)
	told.clear()
	var warned := -1.0
	var v := 0.0
	var before := Vector2.ZERO
	t = 0.0
	while me.alive and t < 30.0:
		before = _reach(u)
		v = u.vel.length()
		await process_frame
		t += 1.0 / 30.0
		if warned < 0.0 and told.has("列車接近　離開鐵軌"):
			warned = t
	say(warned >= 0.0 and t - warned > 3.0, title + "撞上之前鳴笛、出橫幅", "撞上前 %.1f 秒" % (t - warned))
	say(not me.alive and told.has("被行駛中的列車撞毀"), title + "行駛中撞到座機，座機撞毀", "每秒 %.1f 公尺" % v)
	say(v > 2.0 and absf(before.y) - half < 2.1 and absf(before.x) < 3.5, title + "真的碰到才算，也沒有為座機煞車", "撞上時離車頭 %.1f 公尺" % (absf(before.y) - half))
	say("撞擊" in str(bt.combat.stats.report(bt).killer), "數據報告寫得出被什麼打掉", str(bt.combat.stats.report(bt).killer))
	await seconds(6.0)
	var after := _reach(u)
	say(u.vel.length() > 1.5 and (absf(after.x) > 2.9 or absf(after.y) > half + 1.0), title + "繼續往前開，殘骸不卡在車廂裡", "殘骸離車身中心橫 %.1f、前後 %.1f 公尺" % [absf(after.x), absf(after.y)])
	say(absf(me.pos.y - Gfx.height(me.pos.x, me.pos.z)) < 0.5, "殘骸在地面上", "")

func _side(u: Unit) -> void:
	var me: Unit = bt.player
	var off := 7.0
	var t := 0.0
	while me.alive and t < 6.0:            # 跟著車廂走，每秒往它靠 2 公尺
		off = maxf(0.5, off - 2.0 / 30.0)
		var p := u.pos + Vector3(cos(u.yaw), 0, -sin(u.yaw)) * off
		me.pos = Vector3(p.x, Gfx.height(p.x, p.z), p.z)
		await process_frame
		t += 1.0 / 30.0
	say(not me.alive and off > 2.8 and off < 3.6, "從側面碰到行駛中的車廂也會撞毀", "離車身中心 %.1f 公尺時撞毀（車身半寬 1.6、座機半寬 1.5）" % off)

func _safe(t: ArmoredTrain, r: ArmoredTrain.Rake) -> void:
	var me: Unit = bt.player
	var u: Unit = r.cars[0].unit
	var p := t.path.stand(r.at + signf(r.v) * 40.0, 2.9, 1.0)
	var at: Vector3 = p[0] + Vector3(cos(p[1]), 0, -sin(p[1])) * 4.6
	me.place(at.x, at.z, 0.0)
	var near := INF
	for i in 480:
		await process_frame
		me.vel = Vector3.ZERO
		for c in r.cars:
			var q := _reach(c.unit)
			if absf(q.y) < c.half:
				near = minf(near, absf(q.x))
	say(me.alive and near < 5.5, "站在軌道旁邊，列車從旁邊開過去沒事", "最近時離車身中心 %.1f 公尺" % near)
	r.powered = false
	r.slow = 5.0
	await seconds(4.0)
	say(r.v == 0.0, "列車停下來了", "")
	var c := r.cars[1]
	var inside := 0.0
	var moved := 0
	for i in 150:                          # 一直往停著的車廂走
		var side := Vector3(cos(c.unit.yaw), 0, -sin(c.unit.yaw))
		if i == 0:
			var s := c.unit.pos + side * 6.0
			me.place(s.x, s.z, 0.0)
		me.pos -= side * 5.0 / 30.0
		Mover.block(me, 1.5, bt.map, bt.combat.units + bt.combat.wrecks, 1.0 / 30.0)
		moved += 1
		await process_frame
		inside = maxf(inside, 1.6 - absf(_reach(c.unit).x))
	say(me.alive and inside < 0.2, "停著的車廂只擋路：走不進去，也不會撞毀", "走了 %d 步" % moved)
