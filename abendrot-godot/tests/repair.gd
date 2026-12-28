extends "res://tests/battle_case.gd"
# 座機維修（battle/repair.gd、repair_bill.gd，主人 2026-12-26 定案）：損壞分級、停擺、自動應急、停車大修、備件、殘骸拆備件、維修箱、帳單、介面。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。

var me: Unit
var pilot: PlayerControl
var fix: Repair
var foe: Unit

func cases() -> void:
	bt._ended = true
	Supply.frozen = true
	Progress.talents = []
	root.size = Vector2i(1600, 720)
	me = bt.player
	pilot = bt.pilot
	fix = pilot.repair
	foe = nearest("m_tm")
	me.place(-400, 400, 0.0)
	await wait(5)
	await _levels()
	await _stall()
	await _patch()
	await _free()
	await _quick()
	await _hull_only()
	await _crate()
	await _spares()
	await _back()
	_bill()
	await _screen()

## 全部恢復原狀
func _fresh() -> void:
	for k: String in me.parts:
		var p: Part = me.parts[k]
		if p.torn:
			bt.combat.refit(p)
		p.alive = true
		p.mend(1.0)
	if fix.working:
		fix.stop("")
	bt.combat.wrecks.clear()           # 前一段留在腳邊的重型殘骸會自動拆出備件，數量就不準了
	fix.spares = Repair.BASE           # 出擊時帶 2 份；最多放得下 5 份（拆殘骸、領維修箱補上去的）
	fix._open = false
	fix._hull_left = 0.0
	fix.crate = null
	pilot.controls.set_held("repair", false)
	pilot.controls.stick = Vector2.ZERO
	me.vel = Vector3.ZERO
	pilot.bloom = 1.0

func _put(key: String, share: float) -> Part:
	var p: Part = me.parts[key]
	p.hp = p.max_hp * share
	return p

func _smash(key: String) -> Part:
	var p: Part = me.parts[key]
	bt.combat.hurt(p, 999.0, p.max_hp * 3.0, Vector3.BACK, Vector3.FORWARD, p.center(), true)
	return p

func _can() -> PlayerControl.Slot:
	return pilot.slots.filter(func(s: PlayerControl.Slot) -> bool: return s.kind == "can")[0]

func _gat() -> PlayerControl.Slot:
	return pilot.slots.filter(func(s: PlayerControl.Slot) -> bool: return s.kind == "gat")[0]

## 按住「維修」鍵 sec 秒再放開（真的按：先送按下，再按著）
func _hold(sec := 0.8) -> void:
	pilot.controls.button_down.emit("repair")
	pilot.controls.set_held("repair", true)
	await seconds(sec)
	pilot.controls.set_held("repair", false)
	await wait(2)

## 一直等到 done() 成立，回傳過了幾秒
func _until(done: Callable, limit: float) -> float:
	var t: float = bt.combat.clock
	while not done.call() and bt.combat.clock - t < limit:
		await wait(1)
	return bt.combat.clock - t

func _levels() -> void:
	_fresh()
	var got := []
	for share: float in [1.0, 0.72, 0.6, 0.2]:
		_put("cannon", share)
		var st := pilot.cannon_stat(_can())
		got.append([float(st.cd), float(st.sp)])
	say(got[1] == got[0] and is_equal_approx(got[2][0] / got[0][0], 1.15) and is_equal_approx(got[2][1] / got[0][1], 1.2) and is_equal_approx(got[3][0] / got[0][0], 1.35) and is_equal_approx(got[3][1] / got[0][1], 1.5),
		"主砲受損：低於 70% 裝填 +15%、散布 +20%，低於 35% 是 +35%、+50%", "裝填 %.2f／%.2f／%.2f 秒" % [got[0][0], got[2][0], got[3][0]])
	_fresh()
	# 機砲：真的打 3 秒，數打出幾發
	var shots := []
	for share: float in [1.0, 0.6, 0.2]:
		_put("gat", share)
		var g := _gat()
		pilot.targeting.auto = false
		pilot.targeting.foe = null
		g.spin = 1.0
		g.ammo = 1000
		var t: float = bt.combat.clock
		while bt.combat.clock - t < 4.0:
			g.want = 0.4
			await wait(1)
		shots.append((1000 - g.ammo) / 2)
		g.want = 0.0
	say(absf(float(shots[0]) / shots[1] - 1.2) < 0.08 and absf(float(shots[0]) / shots[2] - 1.5) < 0.1, "機砲受損：兩發之間多 20%、50% 時間（每秒 30 幀也一樣）", "4 秒打出 %s 發" % str(shots))
	_fresh()
	var pace := []
	for set: Array in [[1.0, 1.0], [0.6, 1.0], [0.2, 1.0]]:
		_put("legL", set[0])
		_put("legR", set[1])
		pace.append(fix.pace())
	(me.parts.legL as Part).down = true
	pace.append(fix.pace())
	(me.parts.legR as Part).down = true
	pace.append(fix.pace())
	say(is_equal_approx(pace[0], 1.0) and is_equal_approx(pace[1], 0.955) and is_equal_approx(pace[2], 0.88) and is_equal_approx(pace[3], 0.55) and absf(pace[4] - 0.12) < 0.001, "腿受損：走得越來越慢，兩條都停擺幾乎走不動", str(pace.map(func(v: float) -> String: return "%.0f%%" % (v * 100.0))))

func _stall() -> void:
	_fresh()
	var arm := _smash("cannon")
	var g := _smash("gat")
	await wait(3)
	var plate: Part = me.parts.plR
	var seen := arm.meshes.all(func(m: MeshInstance3D) -> bool: return is_instance_valid(m) and m.is_visible_in_tree())
	say(arm.down and g.down and arm.alive and seen and me.alive and plate.alive, "雙臂都打壞：停擺、還掛在身上，座機不會因此被擊毀", "")
	var ammo := _can().ammo
	_can().cooldown = 0.0
	for i in 20:
		_can().want = 1.0
		await wait(1)
	say(_can().ammo == ammo, "停擺的主砲打不出去", "")
	var plate_was := plate.alive
	_smash("plR")
	say(plate_was and not plate.alive and plate.torn and not plate.meshes[0].is_visible_in_tree(), "裝甲板照樣會被打飛", "")
	var body := plate.meshes[0].get_node("Hit") as StaticBody3D
	say(body.collision_layer == 0, "打飛的裝甲板不再擋子彈", "")
	bt.combat.kill(me, false)
	say(not me.alive, "車體被打穿才算擊毀", "")
	await seconds(2.0)
	me.alive = true          # 測試用：接著測其他項目（擊毀的樣子在別的檢查裡看）
	bt.hud.over = false

func _patch() -> void:
	# 擊毀那一下把手臂拆了：重新裝好
	for k: String in ["cannon", "gat", "plL", "plR"]:
		bt.combat.refit(me.parts[k])
	_fresh()
	var took := {}
	for key: String in ["legL", "gat", "cannon"]:
		_smash(key)
		var p: Part = me.parts[key]
		took[key] = await _until(func() -> bool: return not p.down, 20.0)
	say(absf(took.legL - 8.0) < 0.2 and absf(took.gat - 12.0) < 0.2 and absf(took.cannon - 15.0) < 0.2, "自動應急：腿 8 秒、機砲 12 秒、主砲 15 秒", "%.1f、%.1f、%.1f 秒" % [took.legL, took.gat, took.cannon])
	var arm: Part = me.parts.cannon
	say(absf(arm.ratio() - 0.35) < 0.001 and pilot.usable(_can()) and Repair.level(arm) == 1, "應急之後是 35%，能用但變差", "%.0f%%" % (arm.ratio() * 100.0))
	_smash("cannon")
	await seconds(10.0)
	var before := fix.patch_left(arm)
	_smash("cannon")
	say(before < 5.5 and fix.patch_left(arm) > 14.5, "停擺時又被大口徑打穿：應急從頭來", "剩 %.1f → %.1f 秒" % [before, fix.patch_left(arm)])

func _free() -> void:
	_fresh()
	_put("cannon", 0.8)
	say(not fix.active(), "都在 70% 以上：維修鍵是暗的", "")
	_put("cannon", 0.5)
	_put("legL", 0.75)
	_put("hull", 0.9)
	say(fix.active(), "低於 70%：維修鍵亮起來", "")
	me.vel = Vector3(0, 0, 4)
	fix.press()
	say(not fix.working, "走路時不能開始維修", "")
	me.vel = Vector3.ZERO
	pilot.controls.button_down.emit("repair")
	var est := fix.left()
	say(fix.working and fix.busy(me.parts.cannon) and fix.busy(me.parts.legL), "按下維修鍵：受損的手臂與腿一起修", "預計 %.1f 秒" % est)
	for i in 24:
		fix.press()
		await wait(2)
	say(fix.working and not fix.quick and fix.spares == 2, "連點 24 下不會用掉備件", "剩 %d 份" % fix.spares)
	var ammo := _can().ammo
	_can().cooldown = 0.0
	_can().want = 1.0
	await seconds(0.5)
	say(_can().ammo == ammo, "正在修的那隻手臂不能開火", "")
	var leg: Part = me.parts.legL
	var t1 := await _until(func() -> bool: return leg.ratio() >= 1.0, 30.0)
	var arm: Part = me.parts.cannon
	say(leg.ratio() >= 1.0 and arm.ratio() < 0.6 and fix.working, "輕傷的先修好", "腿 %.1f 秒" % (t1 + 0.5))
	pilot.controls.stick = Vector2(0, -1)
	await seconds(0.5)
	pilot.controls.stick = Vector2.ZERO
	say(not fix.working and leg.ratio() >= 1.0 and arm.ratio() < 0.6, "一移動就中斷，修好的保留、沒修好的不算", "")
	await _until(func() -> bool: return me.vel.length() < 0.3, 5.0)
	_smash("cannon")
	_smash("legR")
	_smash("gat")
	_put("hull", 0.6)
	fix.press()
	var total := await _until(func() -> bool: return not fix.working, 40.0)
	say(total > 20.0 and total < 25.5 and arm.ratio() >= 1.0 and fix.spares == 2 and is_equal_approx(me.hull().ratio(), 0.6), "三個部位停擺：免費大修 20～25 秒修到全滿，車體不會變好", "%.1f 秒" % total)

func _quick() -> void:
	_fresh()
	_put("hull", 0.4)
	_smash("cannon")
	_put("hull", 0.4)
	await _hold()
	var total := await _until(func() -> bool: return not fix.working, 40.0)
	say(total > 7.5 and total < 9.0 and fix.spares == 1 and absf(me.hull().ratio() - 0.65) < 0.01 and (me.parts.cannon as Part).ratio() >= 1.0, "按住用一份備件：約 8 秒修好，車體 +25%", "%.1f 秒，車體 40%% → %.0f%%" % [total, me.hull().ratio() * 100.0])
	Progress.talents = ["a5", "aY"]
	pilot.mod.sup = "tools"
	_put("hull", 0.3)
	_smash("cannon")
	_put("hull", 0.3)
	say(absf(fix.patch_left(me.parts.cannon) - 11.25) < 0.05 and absf(fix.time_of(me.parts.cannon) - 25.0 * 0.5625) < 0.05, "損管長：應急與大修快 25%；快拆工具架：大修再快 25%", "%.1f、%.1f 秒" % [fix.patch_left(me.parts.cannon), fix.time_of(me.parts.cannon)])
	await _hold()
	await _until(func() -> bool: return not fix.working, 40.0)
	say(absf(me.hull().ratio() - 0.62) < 0.01, "野戰補給：一份備件修回車體 32%", "%.0f%%" % (me.hull().ratio() * 100.0))
	Progress.talents = []
	pilot.mod.sup = "none"

func _hull_only() -> void:
	_fresh()
	_put("hull", 0.5)
	for i in 10:
		fix.press()
		await wait(3)
	say(not fix.working and fix.spares == 2, "只有車體受傷：點幾下都不會用掉備件，只會提示要按住", "剩 %d 份" % fix.spares)
	await _hold(3.0)
	say(fix.working and fix.quick and fix.spares == 1, "按住才用；一直按著也只用一份", "剩 %d 份" % fix.spares)
	await _until(func() -> bool: return absf(me.hull().ratio() - 0.625) < 0.005, 6.0)
	pilot.controls.stick = Vector2(0, -1)
	await seconds(0.3)
	pilot.controls.stick = Vector2.ZERO
	say(not fix.working and absf(me.hull().ratio() - 0.625) < 0.02, "修到一半離開：修了多少算多少", "%.0f%%" % (me.hull().ratio() * 100.0))
	await _until(func() -> bool: return me.vel.length() < 0.3, 5.0)
	fix.press()
	say(fix.working and fix.quick and fix.spares == 1, "被打斷之後點一下：接著用剛才那份，不再扣", "剩 %d 份" % fix.spares)
	await _until(func() -> bool: return not fix.working, 12.0)
	say(absf(me.hull().ratio() - 0.75) < 0.01 and fix.spares == 1 and not fix.opened(), "兩次加起來剛好一份的量（50% → 75%）", "%.0f%%" % (me.hull().ratio() * 100.0))
	# 修好的那一刻手還在點：以前車體還低於 70% 就會再吃一份
	_put("hull", 0.3)
	_put("legL", 0.6)
	await _hold()
	for i in 90:
		fix.press()
		await wait(4)
	say(fix.spares == 0 and fix.used >= 2 and not fix.working, "修好的當下繼續連點也不會多扣", "剩 %d 份" % fix.spares)
	_put("hull", 0.5)
	fix.spares = 0
	say(not fix.active(), "沒有備件、又只有車體受傷：維修鍵是暗的（免費大修修不了車體）", "")

func _crate() -> void:
	_fresh()
	await _until(func() -> bool: return me.vel.length() < 0.3, 5.0)
	fix.spares = 0
	_smash("plF")
	me.alive = true
	_put("hull", 0.95)
	var plate: Part = me.parts.plF
	say(not plate.alive and not fix.active(), "沒有維修箱：脫落的裝甲板現場修不了", "")
	var node := Node3D.new()
	bt.view.world.add_child(node)
	node.position = me.pos + Vector3(2, 0, 0)
	bt.support._crates.append([node, node.position.y, null, "fix"])
	await wait(3)
	say(fix.spares == fix.room and fix.active() and bt.support._crates.size() == 1, "走到維修箱旁邊：備件補滿，箱子留著等裝甲板裝回", "備件 %d" % fix.spares)
	fix.spares = 0
	await wait(3)
	say(fix.spares == 0, "同一個箱子只補一次備件", "")
	fix.press()
	var total := await _until(func() -> bool: return not fix.working, 40.0)
	await wait(3)
	var body := plate.meshes[0].get_node("Hit") as StaticBody3D
	say(plate.alive and plate.meshes[0].is_visible_in_tree() and body.collision_layer == Gfx.HIT_UNIT and total > 14.0 and total < 16.0, "停在旁邊大修：換上新的裝甲板，又能擋子彈", "%.1f 秒" % total)
	say(bt.support._crates.is_empty(), "裝完箱子就用掉", "")
	# 什麼都不缺：不會白白用掉
	_fresh()
	var spare := Node3D.new()
	bt.view.world.add_child(spare)
	spare.position = me.pos + Vector3(2, 0, 0)
	bt.support._crates.append([spare, spare.position.y, null, "fix"])
	pilot.resupply(1.0)
	fix.spares = fix.room
	var ammo := Node3D.new()
	bt.view.world.add_child(ammo)
	ammo.position = me.pos + Vector3(-2, 0, 0)
	bt.support._crates.append([ammo, ammo.position.y, null, "drop"])
	await wait(5)
	var kept: int = bt.support._crates.size()
	var quiet := int(Sound.i.played.get("parts", 0))
	fix.spares = 0
	_can().shells.ap = 1
	_can().ammo = 1
	await wait(5)
	say(kept == 2 and bt.support._crates.is_empty() and fix.spares == fix.room and pilot.stocked(), "備件和彈藥都滿的時候箱子留著，缺了再走過去才領", "滿的時候剩 %d 箱，缺了之後剩 %d 箱" % [kept, bt.support._crates.size()])
	say(int(Sound.i.played.get("parts", 0)) - quiet == 2, "領取空投、維修箱各響一聲", "%d 聲" % (int(Sound.i.played.get("parts", 0)) - quiet))
	# 真的從戰術地圖叫一次：運輸機飛過來、降落傘落下、走過去領
	_fresh()
	fix.spares = 0
	var cell := Vector2i(-1, -1)
	for c in range(0, 40):
		for r in range(0, 60):
			if cell.x < 0 and bt.support.cell_center(c, r).distance_to(me.pos) < 60.0 and bt.support.drop_spot(bt.support.cell_center(c, r)) != Vector3.INF:
				cell = Vector2i(c, r)
	var sent: bool = bt.support.send("fix", cell.x, cell.y)
	bt.support._flights.back().hp = 1e6            # 這裡只看箱子，不看會不會被防空砲打下來
	var flight := await _until(func() -> bool: return not bt.support._crates.is_empty() and bt.support._crates[0][0].position.y <= bt.support._crates[0][1] + 0.05, 90.0)
	var drop: Array = bt.support._crates[0]
	me.place(drop[0].position.x + 2.0, drop[0].position.z, 0.0)
	await wait(5)
	say(sent and int(bt.support.left.fix) == 0 and fix.spares == fix.room and bt.support._crates.is_empty() and not bt.support.can_send("fix"), "從戰術地圖呼叫維修箱：飛來、落下、走過去領取，一場一次", "%.0f 秒落地" % flight)
	me.place(-400, 400, 0.0)
	await wait(3)

func _spares() -> void:
	_fresh()
	var plain := Repair.new()
	plain.setup(pilot)
	say(plain.spares == 2 and plain.room == 5, "出擊帶 2 份備件，最多放 5 份", "帶 %d 份、最多 %d 份" % [plain.spares, plain.room])
	var heavy := foe
	var light := nearest("m_ir")
	var fort: Unit = bt.combat.units.filter(func(u: Unit) -> bool: return u.is_static)[0]
	say(Repair.strippable(heavy) and not Repair.strippable(fort) and (light == null or not Repair.strippable(light)), "重型車輛的殘骸才拆得出備件，碉堡與輕型車輛不行", "%s 可以、%s 不行" % [heavy.data.name, fort.data.name])
	var cooked := nearest("m_gr")
	if cooked == null or cooked == heavy:
		cooked = bt.combat.units.filter(func(u: Unit) -> bool: return u != heavy and Repair.strippable(u))[0]
	var could := Repair.strippable(cooked)
	bt.combat.kill(cooked, true)
	say(could and not Repair.strippable(cooked), "彈藥殉爆的殘骸拆不出備件", cooked.data.name)
	fix.spares = 0
	bt.combat.kill(heavy, false)
	heavy.pos = me.pos + Vector3(4, 0, 0)
	await wait(3)
	var one := fix.spares
	await wait(10)
	say(one == 1 and fix.spares == 1, "一具殘骸拆 1 份，不能一直拆", "%d 份" % fix.spares)
	fix.spares = fix.room
	fix._stripped.clear()
	await wait(5)
	say(fix.spares == fix.room, "已經放滿 5 份就不再拆", "%d 份" % fix.spares)
	# 維修背包、損管長、搶修備件：換一套配備重算
	var got := []
	for c: Array in [["rep", [], ""], ["rep", ["aY"], ""], ["msl", [], "repair"]]:
		var r := Repair.new()
		pilot.back = c[0]
		Progress.talents = c[1]
		pilot.carried = c[2]
		r.setup(pilot)
		got.append([r.spares, r.room])
		if c[2] == "repair":
			say(r.unused_item() == "repair", "搶修備件沒用到會帶回庫存", "")
			r.spares = 1
			say(r.unused_item() == "", "用到剩不滿一件就不帶回", "")
	say(got == [[5, 5], [6, 6], [4, 5]], "出擊帶的備件：維修背包 +3、損管長 +4、搶修備件 +2；上限 5 份，帶得比較多就照帶的", str(got))
	Progress.talents = []
	pilot.carried = ""
	pilot.back = "msl"

## 背部掛載：打壞是停擺，會自動應急、現場修得回來；只有裝甲板是一次性的（主人 2026-12-26）
func _back() -> void:
	_fresh()
	var names := []
	for k: String in me.parts:
		if not Repair.mends(me.parts[k]):
			names.append(k)
	names.sort()
	say(names == ["hull", "plF", "plL", "plR"], "現場修不了的只有裝甲板（車體靠備件）", str(names))
	var l: Part = me.parts.podL
	var r: Part = me.parts.podR
	pilot.back_cooldown = 0.0
	say(pilot.back_alive(), "飛彈架完好：能用", "")
	_smash("podL")
	_smash("podR")
	say(l.down and l.alive and not l.torn and l.meshes[0].is_visible_in_tree() and not pilot.back_alive(), "飛彈架打壞：停擺、還掛在身上、不能發射", "")
	var had := pilot.back_ammo
	pilot._back_want = true
	await wait(20)
	say(pilot.back_ammo == had, "停擺的飛彈架打不出去", "")
	var took := await _until(func() -> bool: return not l.down, 20.0)
	say(took > 11.0 and took < 12.2 and absf(l.ratio() - 0.35) < 0.001 and pilot.back_alive(), "12 秒自動應急到 35%，又能用", "%.1f 秒" % took)
	pilot.back_cooldown = 0.0
	pilot._back_want = true
	await wait(2)
	var slow := pilot.back_cooldown
	pilot.back_cooldown = 0.0
	await seconds(1.5)
	fix.press()
	say(fix.working and fix.busy(l) and fix.busy(r), "停車點「維修」：背部跟著一起修", "")
	await _until(func() -> bool: return not fix.working, 40.0)
	pilot.back_cooldown = 0.0
	pilot._back_want = true
	await wait(2)
	say(l.ratio() >= 1.0 and r.ratio() >= 1.0 and fix.spares == 2 and slow > pilot.back_cooldown * 1.1, "免費修到全滿；受損時裝填比較慢", "%.1f 秒 → %.1f 秒" % [slow, pilot.back_cooldown])
	await seconds(1.5)
	_smash("plF")
	var rows := " / ".join(fix.report().map(func(q: Array) -> String: return q[0]))
	fix.press()
	say(not fix.working and rows.contains("一次性"), "裝甲板打飛了：現場修不回來，清單寫明是一次性", rows)

func _bill() -> void:
	_fresh()
	var none := RepairBill.make(fix, 40)
	_put("hull", 0.5)
	(me.parts.legL as Part).down = true
	_put("cannon", 0.5)
	bt.combat.break_part(me.parts.plR, Vector3.UP, true)
	var some := RepairBill.make(fix, 40)
	var poor := RepairBill.make(fix, 7)
	var zero := RepairBill.make(fix, 0)
	say(int(none.total) == 0 and int(none.paid) == 0, "沒有損壞就不收維修費", "")
	say(int(some.total) == 4 + 3 + 2 + 1 and int(some.paid) == 10, "帳單：車體一半 4、腿 3、主砲一半 2、裝甲板 1", str(some.lines))
	say(int(poor.paid) == 3 and int(zero.paid) == 0, "最多收這場收入的一半；沒收入不收", "收入 7 付 %d" % int(poor.paid))
	Supply.earned = 100
	Supply.spent = 0
	Supply.stock.spent = 0
	Supply.pay_repair(10)
	say(Supply.available() == 90, "維修費從補給券扣", "")

## 「維修」鍵上現在寫什麼：[上面一行, 下面一行]
func _key_text() -> Array:
	await wait(3)
	return bt.hud.key_text.get("repair", ["", ""])

func _screen() -> void:
	_fresh()
	_smash("cannon")
	_put("legL", 0.5)
	await wait(5)
	var l: HudLayout = bt.hud.layout
	var said := await _key_text()
	say(l.buttons.has("repair") and pilot.controls.buttons.has("repair") and said[1] == "備件 2" and str(said[0]).contains("秒"), "受損時維修鍵寫要修幾秒、備件剩幾份", str(said))
	fix.press()
	said = await _key_text()
	say(fix.working and said[1] == "備件 2" and str(said[0]).begins_with("修理"), "修理中也看得到備件剩幾份", str(said))
	fix.stop("")
	_fresh()
	var none := []
	for n in [2, 0]:
		fix.spares = n
		said = await _key_text()
		none.append(said[1])
	say(l.buttons.has("repair") and none == ["備件 2", "備件 0"], "完全沒受損、備件用完時，維修鍵和數量都還在", str(none))
	fix.spares = 2
	_smash("cannon")
	_put("legL", 0.5)
	await wait(5)
	var rows := fix.report()
	var text := " / ".join(rows.map(func(r: Array) -> String: return r[0]))
	say(rows.size() >= 2 and text.contains("停擺") and text.contains("速度 -"), "損壞清單列出部位與扣掉的性能", text)
	# 長按受損圖
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.pressed = true
	ev.position = l.self_rect.get_center()
	pilot.controls._unhandled_input(ev)
	await seconds(0.6)
	var open: bool = bt.hud._report_t > 0.3
	ev = ev.duplicate()
	ev.pressed = false
	pilot.controls._unhandled_input(ev)
	await wait(2)
	say(open and bt.hud._report_t == 0.0, "按住座機受損圖看清單，放開就收", "")
	# 維修鍵在各種配置、各種畫面都不壓到別的鍵
	var bad := []
	for which in 4:
		for s: Vector2 in [Vector2(1600, 720), Vector2(1280, 720), Vector2(2400, 1080), Vector2(1024, 768), Vector2(2560, 1200)]:
			var t := HudLayout.new()
			t.battle(s, ["set", "repair", "smoke", "store"], which, {})
			var r: Rect2 = t.buttons.repair
			if not Rect2(Vector2.ZERO, s).encloses(r):
				bad.append("%s %d 出界" % [s, which])
			for n: String in t.buttons:
				if n != "repair" and r.intersects(t.buttons[n]):
					bad.append("%s %d 壓到 %s" % [s, which, n])
			if r.intersects(t.self_rect) or r.intersects(t.foe_rect):
				bad.append("%s %d 壓到受損圖" % [s, which])
	say(bad.is_empty(), "維修鍵不壓到別的鍵（4 種配置 × 5 種畫面）", "、".join(bad))
	var old := {"armL": {"x": 0.7, "y": 0.77, "k": 1.0}}       # 以前存的自訂配置沒有維修鍵：自動找空位
	var t2 := HudLayout.new()
	t2.battle(Vector2(1600, 720), ["repair"], 4, old)
	say(t2.buttons.has("repair") and not (t2.buttons.repair as Rect2).intersects(t2.buttons.armL), "以前存的自訂配置：維修鍵會自己讓開", "")
	t2.battle(Vector2(1600, 720), [], 4, {"repair": {"x": 0.5, "y": 0.5, "k": 1.0}})
	say(not t2.buttons.has("repair"), "座機被擊毀後（版面不要維修鍵時），自訂過位置的維修鍵也不出現", "")
