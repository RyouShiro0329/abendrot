extends "res://tests/battle_case.gd"
# 作戰目標的地圖標記要落在真的目標上（主人 2026-12-26：「任務目標點確定是正確位置嗎 為什麼我一直找不到海灘那個」。以前標平均位置，指揮中樞差了 530 公尺）；
# 點畫面上的敵人 150 公尺內都鎖得到；在戰術地圖連點「確認派機」，第二下不會落到底下的飛彈鍵。

func cases() -> void:
	bt._ended = true
	Supply.frozen = true
	root.size = Vector2i(1600, 720)
	await wait(20)
	_marks()
	await _tap()
	await _double()

func _targets(ob: Mission.Objective) -> Array[Unit]:
	return bt.combat.units.filter(func(u: Unit) -> bool: return u.alive and bt.mission._counts(u, ob, bt.ai))

func _marks() -> void:
	for round_ in 2:
		var off := []
		var lone := []
		var n := 0
		for ob: Mission.Objective in bt.mission.objectives:
			var list := _targets(ob)
			n += ob.spots.size()
			for s in ob.spots:
				if not list.any(func(u: Unit) -> bool: return u.pos.distance_to(s) < 0.5):
					off.append("%s %s" % [ob.name, s.round()])
			if ob.spots.size() != ob.left or ob.left != list.size():
				lone.append("%s 標 %d 個、剩 %d 座" % [ob.name, ob.spots.size(), list.size()])
		say(n >= 7 and off.is_empty() and lone.is_empty(), "每個標記都落在真的目標上，標記數等於剩下的座數" + ("" if round_ == 0 else "（打掉一座之後）"), "%d 個標記，落空的 %s，數目不對的 %s" % [n, str(off), str(lone)])
		if round_ == 0:
			var beach: Mission.Objective = bt.mission.objectives[0]
			var hit := _targets(beach)[0]
			var was := beach.spots.size()
			var at := hit.pos
			bt.combat.kill(hit, false)
			bt.mission.refresh(bt.combat.units, bt.ai)
			say(was == 8 and beach.spots.size() == 7 and not beach.spots.any(func(s: Vector3) -> bool: return s.distance_to(at) < 1.0), "灘頭砲廓 8 座各標一個，打掉的那座標記消失", "%d → %d" % [was, beach.spots.size()])

func _tap() -> void:
	var me: Unit = bt.player
	var pilot: PlayerControl = bt.pilot
	var foe: Unit = nearest("m_tm")
	pilot.targeting.auto = false
	var got := {}
	for d: float in [60.0, 135.0, 148.0, 156.0]:
		pilot.targeting.foe = null
		for u: Unit in bt.combat.units:
			if u != foe and u.pos.distance_to(me.pos) < 60.0:
				u.pos.x += 400.0
		var dir := Vector3(sin(bt.rig.orbit), 0, cos(bt.rig.orbit))
		foe.place(me.pos.x + dir.x * d, me.pos.z + dir.z * d, 0.0)
		await wait(6)
		foe.pos = Vector3(me.pos.x + dir.x * d, Gfx.height(me.pos.x + dir.x * d, me.pos.z + dir.z * d), me.pos.z + dir.z * d)
		await wait(2)
		pilot.tap(bt.view.to_screen(foe.hull().center()))
		await wait(3)
		got[d] = pilot.targeting.foe == foe
	say(got[60.0] and got[135.0] and got[148.0] and not got[156.0], "點敵人：150 公尺內鎖得到，超過鎖不到", str(got))
	# 鎖住之後：自己點的到 170 公尺才放掉，不會走兩步就掉
	pilot.targeting.pick(foe, "hull")
	var held := []
	for d: float in [148.0, 165.0, 174.0]:
		foe.pos = me.pos + Vector3(0, 0, d)
		pilot.targeting.update(me, 0.0)
		held.append(pilot.targeting.foe == foe)
	say(held == [true, true, false], "自己點的目標跑到 170 公尺才放掉", str(held))

func _double() -> void:
	var hud: Hud = bt.hud
	var c: TouchControls = bt.pilot.controls
	Game.settings.layout = 0
	root.size = Vector2i(2340, 1080)
	await wait(5)
	hud.map_open = true
	await wait(30)
	hud.order = "fix"
	hud.order_cell = MapGeo.cell_of(bt.player.pos)
	# 挑一個關圖之後底下正好是戰場按鍵的位置（主人的手機就是這樣：派機鍵底下是飛彈、彈種、維修）
	var go: Rect2 = c.buttons.sup_go
	var fight := HudLayout.new()
	fight.battle(root.get_visible_rect().size, ["set", "repair", "fly"], 0, {})
	var at := go.get_center()
	for n: String in ["back", "shell", "repair", "armR", "armL"]:
		if (fight.buttons[n] as Rect2).intersects(go):
			at = (fight.buttons[n] as Rect2).intersection(go).get_center()
			break
	var pressed := []
	c.button_down.connect(func(n: String) -> void: pressed.append(n))
	for i in 3:
		for on in [true, false]:
			var ev := InputEventScreenTouch.new()
			ev.index = 0
			ev.pressed = on
			ev.position = at
			c._unhandled_input(ev)
			await wait(1)
		await wait(2)
	var under := c.buttons.keys().filter(func(n: String) -> bool: return (c.buttons[n] as Rect2).has_point(at))
	say(int(bt.support.left.fix) == 0 and pressed == ["sup_go"] and not hud.map_open and not under.is_empty(), "連點三下「確認派機」：只派一架，後兩下不會按到戰場的鍵", "按到 %s，那個位置關圖後是 %s" % [str(pressed), str(under)])
	await wait(20)
	var fire: Vector2 = (c.buttons.shell as Rect2).get_center()
	var ev2 := InputEventScreenTouch.new()
	ev2.index = 0
	ev2.pressed = true
	ev2.position = fire
	c._unhandled_input(ev2)
	say(pressed.back() == "shell", "半秒之後按鍵照常能用", str(pressed))
	c.release_all()
