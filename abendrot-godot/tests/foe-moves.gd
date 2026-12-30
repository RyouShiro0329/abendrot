extends "res://tests/battle_case.gd"
# 敵軍動作檢查：--case=mast 觀測車的巡邏與雲梯、--case=crash 飛機被打掉怎麼墜落、--case=reinf 裝甲增援沿路開過來、
# --case=landing 登陸過場時灘頭機槍掃射船頭、--case=spotter 觀測機發現座機後回報座標
# 用法見 battle_case.gd；各項要的開場參數寫在 run_all.sh 的 sim_moves。

func cases() -> void:
	match DevArgs.text("case"):
		"mast": await _mast()
		"crash": await _crash()
		"reinf": await _reinf()
		"landing": await _landing()
		"spotter": await _spotter()
		_: say(false, "有指定項目", DevArgs.text("case"))

## 報喪人：沒交戰時照路線開；交戰後停車，升梯 8 秒，升到頂才看得到、才會回報座標
func _mast() -> void:
	var u := nearest("lb")
	if u == null:
		say(false, "這個戰區有報喪人", "找不到")
		return
	var from := u.pos
	await seconds(12.0)
	say(u.pos.distance_to(from) > 3.0, "沒交戰時會照路線巡邏", "12 秒走了 %.1f 公尺" % u.pos.distance_to(from))
	bt.player.place(u.pos.x + 60.0, u.pos.z - 60.0, 0.0)
	var b: Object = bt.ai.brain(u)
	var began := -1.0
	var top := -1.0
	var sees := -1.0             # 升到看得見的高度的時間
	var stopped := Vector3.ZERO
	var slid := 0.0
	var early := false
	var marked := -1.0
	var t := 0.0
	while t < 40.0 and marked < 0.0:
		await process_frame
		t += 1.0 / 30.0
		if began < 0.0 and b.lift > 0.0:
			began = t
			stopped = u.pos
		if began >= 0.0:
			slid = maxf(slid, u.pos.distance_to(stopped))
		if b.lift < Mast.EYE_AT and b.mark > 0.0:
			early = true
		if sees < 0.0 and b.lift >= Mast.EYE_AT:
			sees = t
		if top < 0.0 and b.lift >= 1.0:
			top = t
		if b.mark >= 2.5:
			marked = t
	say(began >= 0.0 and top > 0.0 and absf(top - began - Mast.SECONDS) < 0.5, "交戰後停車升梯，花 8 秒", "第 %.1f 秒開始、第 %.1f 秒到頂" % [began, top])
	say(slid < 0.3, "升梯期間車子不動", "移動了 %.2f 公尺" % slid)
	say(Mast.eye(u).y - u.pos.y > 12.0, "觀測頭升到 12 公尺以上", "%.1f 公尺" % (Mast.eye(u).y - u.pos.y))
	say(not early and marked >= sees + 2.45, "升到看得見的高度、連續看到 2.5 秒才算標定座機", "看得見之後 %.2f 秒" % (marked - sees))

## 俯衝中的禿鷲被打掉：要帶著原本的速度往前栽，落地後停住
func _crash() -> void:
	var g: Unit = null
	for i in 900:
		await process_frame
		for u: Unit in bt.combat.units:
			if u.alive and u.kind == "b" and str(bt.ai.brain(u).mem.get("state", "")) == "dive" and u.air_height() > 15.0:
				g = u
		if g:
			break
	if g == null:
		say(false, "空襲的禿鷲會俯衝", "30 秒內沒有")
		return
	var from := g.pos
	var high := g.air_height()
	bt.combat.kill(g, false)
	await wait(2)
	say(g.air_height() > high - 3.0, "被打掉的當下還在空中", "離地 %.1f 公尺" % g.air_height())
	var t := 0.0
	while not g.grounded() and t < 15.0:
		await process_frame
		t += 1.0 / 30.0
	var gone := Vector2(g.pos.x - from.x, g.pos.z - from.z).length()
	say(g.grounded() and t > 0.8, "過一會兒才落地", "%.1f 秒" % t)
	say(gone > 10.0, "帶著慣性往前栽，不是原地掉下來", "往前 %.0f 公尺" % gone)
	var rest := g.pos
	await seconds(1.0)
	say(g.pos.distance_to(rest) < 0.5, "落地後停住", "又滑了 %.2f 公尺" % g.pos.distance_to(rest))

## 報死鳥：飛進發現距離（160 公尺）就要發現座機、連續看到 5 次（每 0.5 秒看一次，所以是 2～2.5 秒）就報座標，砲兵拿到的是座機的位置；還在遠處巡邏時不會憑空報
## 以前放在 sim_zone，等 40 秒看它的巡邏路線有沒有剛好經過（跑好幾組種子，大約一半不會經過），是在碰運氣。
func _spotter() -> void:
	var u := nearest("tv")
	if u == null:
		say(false, "這個戰區有報死鳥", "找不到")
		return
	var told := []
	bt.combat.announced.connect(func(text: String): if text.begins_with("彈著觀測機在頭上盤旋"): told.append(text))
	var me: Unit = bt.player
	u.pos = Vector3(me.pos.x + 230.0, u.pos.y, me.pos.z)
	await seconds(1.0)
	say(told.is_empty() and float(bt.ai.brain(u).mem.get("mark", 0.0)) == 0.0, "離 230 公尺還沒看到，不會報", "標定 %.1f" % float(bt.ai.brain(u).mem.get("mark", 0.0)))
	u.pos = Vector3(me.pos.x + 140.0, u.pos.y, me.pos.z)
	var t := 0.0
	while told.is_empty() and t < 20.0:
		await process_frame
		t += 1.0 / 30.0
	say(not told.is_empty() and t >= 1.99, "觀測機看到座機會觀測彈著", "%.1f 秒後" % t if not told.is_empty() else "20 秒內沒有報")
	say(bt.ai.contact.at.distance_to(me.pos) < 5.0, "報的是座機所在的位置", "差 %.1f 公尺" % bt.ai.contact.at.distance_to(me.pos))

## 登陸過場：靠岸前機槍坑把槍升起來，跳板放下後朝船頭掃射；過場結束交出操作
func _landing() -> void:
	var guns: Array = []               # 開場從 400 公尺外開始，船開到剩幾十公尺（第一個岸上的鏡頭）才數得到灘頭的機槍
	var first := -1.0
	var queued := 0
	var t := 0.0
	var had := 0
	while bt.landing.active and t < 110.0:
		await process_frame
		t += 1.0 / 30.0
		if guns.is_empty() and bt.landing.scene == "shore":
			guns = bt.beach._sources(BeachFire.MACHINE_GUNS, 300.0)
		var now: int = bt.beach._queue.size()
		if now > had:
			queued += now - had
			if first < 0.0:
				first = t
		had = now
	var lifts := guns.filter(func(g: Unit) -> bool: return bt.ai.brain(g).spec.has("lift"))
	say(not lifts.is_empty() and lifts.any(func(g: Unit) -> bool: return bt.ai.brain(g).lift >= 1.0), "機槍坑把槍升起來了", "%d 座機槍，其中 %d 座是升降的" % [guns.size(), lifts.size()])
	say(first > 0.0 and queued >= 10, "跳板放下後機槍朝船頭掃射", "第 %.1f 秒開始，共 %d 發" % [first, queued])
	say(t < 110.0 and bt.player.alive, "過場會結束、座機還活著", "%.0f 秒" % t)

## 裝甲增援：從地圖資料給的路口出現，沿路行軍（不能卡在房子或樹籬裡、不能開到一半掉頭回去），路上碰到座機就打
func _reinf() -> void:
	var near: Array = bt.events._reinforce_from(Vector3(float(MapGeo.reinforce[0][1]), 0, float(MapGeo.reinforce[0][2])))
	say(str(near[0]) != str(MapGeo.reinforce[0][0]), "座機就在第一個出發點時，換別的地方來", str(near[0]))
	var before: Array = bt.combat.units.duplicate()
	var fresh: Array[Unit] = []
	for i in 300:
		await process_frame
		for u: Unit in bt.combat.units:
			if not before.has(u):
				fresh.append(u)
		if not fresh.is_empty():
			break
	say(fresh.size() == 2, "增援有兩台", "%d 台" % fresh.size())
	if fresh.size() != 2:
		return
	var from := fresh.map(func(u: Unit) -> Vector3: return u.pos)
	say(from.all(func(p: Vector3) -> bool: return _off_road(p) < 2.0) and from[0].distance_to(from[1]) > 10.0, "出現在路上，前後拉開", "相隔 %.0f 公尺" % from[0].distance_to(from[1]))
	var off := 0.0
	for i in 40 * 30:
		await process_frame
		for u in fresh:
			off = maxf(off, _off_road(u.pos))
	for i in 2:
		say(fresh[i].pos.distance_to(from[i]) > 90.0, "第 %d 台沿路開得動" % (i + 1), "%s 40 秒離出發點 %.0f 公尺" % [fresh[i].data.get("name"), fresh[i].pos.distance_to(from[i])])
	say(off < 8.0, "沒有開離道路", "離路中心最遠 %.1f 公尺" % off)
	var squad: Squad = bt.ai.brain(fresh[0]).squad
	var path: PackedVector2Array = squad.info.march
	var ahead := path[mini(int(bt.ai.brain(fresh[0]).mem.road) + 7, path.size() - 1)]
	bt.player.place(ahead.x, ahead.y, 0.0)
	await seconds(12.0)
	say(squad.fighting and not RoadMarch.on(squad), "路上碰到座機就停止行軍、開始交戰", "交戰 %s" % squad.fighting)

func _off_road(p: Vector3) -> float:
	var at := Vector2(p.x, p.z)
	var best := INF
	for line: Array in RoadNet.lines:
		for i in line.size() - 1:
			var a := Vector2(line[i][0], line[i][1])
			best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, Vector2(line[i + 1][0], line[i + 1][1]))))
	return best
