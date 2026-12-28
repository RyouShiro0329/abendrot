extends "res://tests/battle_case.gd"
# 砲彈要飛到底（主人 2026-12-28：機場的砲打過來，砲彈有時會突然消失；榴彈砲打在身上不會像落地一樣爆炸）：
# 一、直射：每一種敵方直射砲在自己的射程盡頭打一發，要飛到目標才結束，不能半路不見。
# 二、曲射：每一種曲射砲讓它自己在射程盡頭開火（地圖放得下的最遠處），每一發都要落地。
# 三、重榴彈砲放平直射：打在座機身上要爆炸、波及好幾個部位；打在旁邊的地上也要有爆風。
# 用法見 battle_case.gd；參數：--at=-400,400 --grace=0 --calm --allopt。--part=gun,lob,burst 選幾項（用逗號分開）。

const LOW := 12.0                # 曲射彈消失時離地這麼低就算落地（一幀最多飛 5 公尺，也可能打在樹上）

func cases() -> void:
	bt._ended = true
	var all: Array = bt.combat.units.duplicate()
	var want := DevArgs.text("part").split(",", false)
	if want.is_empty() or want.has("gun"):
		bt.combat.units.clear()
		await _direct()
	if want.is_empty() or want.has("lob"):
		await _lobbed(all)
	if want.is_empty() or want.has("burst"):
		await _burst(all)

func _direct() -> void:
	var guns := []
	for e: Dictionary in UnitCatalog.all():
		var u := UnitCatalog.make(int(e.id))
		var s := Spec.of(u)
		for v: Dictionary in [s, Spec.direct(u), s.get("sec", {}) if s.get("sec") is Dictionary else {}]:
			if v.has("spd") and v.has("rng"):
				guns.append([str(u.data.get("name", e.file)), float(v.rng), float(v.spd), bool(v.get("big", false)), float(v.get("dmg", 5.0))])
		u.free()
	var g: Dictionary = TrainGuns.SPEC.G                  # 武裝列車的砲車：規格開戰時才裝上去
	guns.append([str(g.n), float(g.rng), float(g.spd), true, float(g.dmg)])
	var bad := []
	var least := INF
	for a: Array in guns:
		var to := Vector3(-400.0, Gfx.height(-400.0, 400.0), 400.0)
		var from := to + Vector3(0.0, 25.0, -float(a[1]))       # 從高處往下打，中間不會被樹籬、坡地擋住，量的是飛不飛得到
		bt.player.place(-400.0, 300.0, 0.0)
		bt.shots._shots.clear()
		bt.shots.fire(null, from, to, 0.0, a[2], 1.0, a[4], a[3])
		var s: Object = bt.shots._shots[-1]
		var t := 0.0
		while bt.shots._shots.has(s) and t < 20.0:
			await process_frame
			t += 1.0 / 30.0
		var reach: float = s.life * float(a[2])                  # 沒打到東西的話，飛多遠才收掉
		least = minf(least, reach / float(a[1]))
		if s.t > s.life or reach < float(a[1]) + PixelView.FAR:
			bad.append("%s 射程 %d、飛 %d 公尺就消失" % [a[0], a[1], reach])
	say(guns.size() >= 14 and bad.is_empty(), "直射砲彈飛到落地，沒打中的也會飛出視線才收掉", "%d 種，最少飛得到射程的 %.1f 倍%s" % [guns.size(), least, "" if bad.is_empty() else "：" + "、".join(bad)])

## 曲射：讓它自己開火，盯著每一發到消失為止
func _lobbed(all: Array) -> void:
	var line := []
	var bad := []
	var done := {}
	for u: Unit in all:
		var s := Spec.of(u)
		var id := str(u.data.get("eid", u.data.get("mid", "")))
		if not ["mort", "rock", "coast"].has(str(s.get("mode", ""))) or done.has(id) or bt.ai.rail_gun.owns(u):
			continue                       # 列車砲要開上轉車台、有偵察機才打，由 tests/rail-gun.gd 檢查落點
		done[id] = true
		var far := _far(u, float(s.rng) * 0.95)
		var d := Vector2(far.x - u.pos.x, far.z - u.pos.z).length()
		bt.combat.units.clear()
		bt.combat.units.append(u)
		var b: Object = bt.ai.brain(u)
		b.squad.fighting = true
		b.cooldown = 0.5
		bt.ai.gunnery._volley = -1e9
		u.aim_yaw = atan2(far.x - u.pos.x, far.z - u.pos.z)
		bt.rockets._shells.clear()
		var last := {}
		var n := 0
		var high := 0
		var t := 0.0
		while t < 60.0 and not (n >= 3 and last.is_empty()):
			bt.player.place(far.x, far.z, 0.0)
			bt.player.vel = Vector3.ZERO
			for k in bt.player.parts:
				(bt.player.parts[k] as Part).hp = (bt.player.parts[k] as Part).max_hp
			if t < 25.0:
				bt.ai.force_report()
			await process_frame
			t += 1.0 / 30.0
			for r: Object in bt.rockets._shells:
				if r.by == u and (last.has(r) or t < 26.0):
					last[r] = r.p
			for r: Object in last.keys():
				if not bt.rockets._shells.has(r):
					var up: float = last[r].y - Gfx.height(last[r].x, last[r].z)
					n += 1
					high += int(up > LOW)
					last.erase(r)
		line.append("%s 離 %d 公尺落地 %d／%d" % [s.n, d, n - high, n])
		if n == 0 or high > 0 or not last.is_empty():
			bad.append(str(s.n))
	say(done.size() >= 5 and bad.is_empty(), "曲射砲彈、火箭都飛到落地", "　".join(line) + ("" if bad.is_empty() else "　不合格：" + "、".join(bad)))

## 離砲位最遠、還在地圖裡的試射點
func _far(u: Unit, d: float) -> Vector3:
	while d > 20.0:
		for i in 16:
			var a := u.yaw + (0.0 if str(Spec.of(u).mode) == "coast" else TAU * i / 16.0)
			var p := u.pos + Vector3(sin(a), 0, cos(a)) * d
			if absf(p.x) < 680.0 and p.z < 930.0 and (str(Spec.of(u).mode) == "coast" or p.z > MapGeo.shore(p.x) + 30.0):
				return Vector3(p.x, Gfx.height(p.x, p.z), p.z)
		d -= 20.0
	return u.pos

func _burst(all: Array) -> void:
	var u: Unit = null
	for v: Unit in all:
		if str(v.data.get("eid", "")) == "sfh":
			u = v
	var s := Spec.direct(u)
	var me: Unit = bt.player
	bt.combat.units.clear()
	var stand := u.pos + Vector3(sin(u.yaw + PI / 2), 0, cos(u.yaw + PI / 2)) * 45.0      # 砲位側面 45 公尺的空地（和 gun-turn.gd 同一處）
	me.place(stand.x, stand.z, 0.0)
	await wait(5)
	var way := (u.pos - me.pos).normalized()
	var side := Vector3(way.z, 0, -way.x) * 4.5
	var res := []
	for miss: bool in [false, true]:
		var sum := 0.0
		var most := 0
		for i in 12:
			me.place(stand.x, stand.z, 0.0)
			for k in me.parts:
				(me.parts[k] as Part).hp = 1e5
			var to := me.pos + side if miss else me.hull().center() + Vector3(0, 0.2, 0)
			var from := me.pos + (side if miss else Vector3.ZERO) + way * 35.0 + Vector3(0, 6.0, 0)
			bt.shots.fire(u, from, to, 0.0, s.spd, s.pen, s.dmg, true, float(s.burst[1]), 0.0, float(s.burst[0]))
			for f in 45:
				await process_frame
				me.vel = Vector3.ZERO
			var hurt := 0
			for k in me.parts:
				var lost: float = 1e5 - (me.parts[k] as Part).hp
				sum += lost
				hurt += int(lost > 0.5)
			most = maxi(most, hurt)
		res.append([sum / 12.0, most])
	say(res[0][1] >= 3 and res[0][0] > 100.0 and res[0][0] < 190.0, "重榴彈砲平射打中座機會爆炸，波及旁邊的部位", "平均傷害 %.0f，最多 %d 個部位受傷" % res[0])
	say(res[1][1] >= 1 and res[1][0] > 5.0 and res[1][0] < res[0][0] * 0.8, "打在 4.5 公尺外的地上也有爆風", "平均傷害 %.0f，最多 %d 個部位受傷" % res[1])
