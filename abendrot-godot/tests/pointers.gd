extends "res://tests/battle_case.gd"
# 方位提示與地圖標記（ui/battle/pointers.gd）：空投物資在地圖與畫面上看得到、領走就消失；敵機聽得到引擎聲時有紅色箭頭，方向要對，而且不壓到按鍵。

func cases() -> void:
	bt._ended = true
	Supply.frozen = true
	root.size = Vector2i(1600, 720)
	await wait(10)
	var hud: Hud = bt.hud
	var me: Unit = bt.player
	# 一、方向：正前方往上、右邊往右、背後往下、左邊往左（和鏡頭實際看出去的左右一致）
	var off := []
	for a: float in [0.0, 0.8, 2.4, -1.3]:
		bt.rig.orbit = a
		await wait(20)
		var right: Vector3 = bt.view.camera.global_basis.x
		var ahead := -Vector3(bt.view.camera.global_basis.z.x, 0, bt.view.camera.global_basis.z.z).normalized()
		for q: Array in [[ahead, Vector2(0, -1)], [right, Vector2(1, 0)], [-ahead, Vector2(0, 1)], [-right, Vector2(-1, 0)]]:
			var got := Pointers.toward(a, me.pos, me.pos + q[0] * 100.0)
			if got.distance_to(q[1]) > 0.12:
				off.append("%.1f：%s 應該是 %s" % [a, got, q[1]])
	say(off.is_empty(), "箭頭的方向和鏡頭看出去的方位一致（四個朝向 × 前後左右）", str(off))
	# 二、箭頭不壓到按鍵、儀表、兩張受損圖、小地圖、搖桿：七種按鍵配置 × 三種畫面 × 每 5 度
	var bad := {}
	var n := 0
	var near := INF
	for size: Vector2i in [Vector2i(1600, 720), Vector2i(1280, 720), Vector2i(2400, 1080)]:
		root.size = size
		for which in 4:
			Game.settings.layout = which
			hud._layout()
			await wait(3)
			var s := Vector2(size)
			var blocks := Pointers.blocks(hud)
			var half := hud.P(Pointers.HALF)
			for deg in range(0, 360, 5):
				n += 1
				var p := Pointers.spot(s, Vector2.RIGHT.rotated(deg_to_rad(deg)), half, s.y * 0.27, blocks)
				near = minf(near, p.distance_to(s / 2.0) / s.y)
				var box := Rect2(p - Vector2(half, half), Vector2(half, half) * 2.0).grow(-1.0)
				for b in blocks:
					if b.intersects(box):
						bad["%s 配置 %d %d 度" % [size, which, deg]] = str(b)
	say(bad.is_empty() and near > 0.2, "方位提示不壓到任何按鍵與儀表，也不蓋住準星", "%d 種情況，離畫面中央最近 %.2f 個畫面高；壓到的 %s" % [n, near, str(bad).left(300)])
	Game.settings.layout = 0
	root.size = Vector2i(1600, 720)
	hud._layout()
	# 遠處的敵人被擊毀時，「擊毀」大字會出現在畫面最上面：不能疊在羅盤與橫幅上
	hud.banner("防空砲 Flakvierling 151 四聯機槍　摧毀　彈藥殉爆")
	await wait(3)
	var over := []
	var tried := 0
	for y in range(0, 300, 4):
		for x in range(300, 1300, 50):
			tried += 1
			var note := BattleNotes.clear_of(Rect2(x - 50.0, y, 100.0, 34.0), [hud.compass_box, hud.banner_box], 6.0)
			if note.intersects(hud.compass_box) or note.intersects(hud.banner_box) or note.position.y < y:
				over.append(Vector2(x, y))
	say(over.is_empty() and hud.compass_box.size.x > 100.0 and hud.banner_box.size.x > 50.0, "「擊毀」大字不疊在羅盤與橫幅上", "%d 個位置，疊到的 %s" % [tried, str(over).left(200)])
	# 三、空投箱：派機之後地圖資料裡有它，還在傘下時標「落下中」，走到旁邊領走就沒有了
	var sup: Support = bt.support
	say(Pointers.supplies(sup, bt.events).is_empty(), "還沒空投時沒有標記", "")
	var cell := MapGeo.cell_of(me.pos)
	say(sup.send("drop", cell.x, cell.y), "派出運輸機", "")
	var f: Support.Flight = sup.nearest_flight()
	f.node.position = f.target - f.dir * 20.0 + Vector3(0, 32, 0)      # 直接放到投放點前面，不必等它飛過來
	var fell := false
	for i in 900:
		await process_frame
		var list := Pointers.supplies(sup, bt.events)
		if not list.is_empty():
			fell = fell or bool(list[0].falling)
			if not list[0].falling:
				break
	var list := Pointers.supplies(sup, bt.events)
	say(list.size() == 1 and fell and str(list[0].kind) == "drop", "箱子落下中與落地後都有標記", str(list))
	if not list.is_empty():
		var at: Vector3 = list[0].at
		say(Vector2(at.x - f.target.x, at.z - f.target.z).length() < 1.0, "標記就在箱子真正的位置", str(at))
		await wait(3)
		me.place(at.x + 40.0, at.z, 0.0)
		await wait(5)
		say(not hud._pointers._at.is_empty() or hud._pointers._visible(hud, Vector2(root.size), at + Vector3(0, 3, 0)), "40 公尺外：畫面上指得到箱子", "")
		me.place(at.x, at.z, 0.0)
		await seconds(1.0)
		say(Pointers.supplies(sup, bt.events).size() == 1, "彈藥全滿時走過去：箱子留著，標記也還在", "")
		(bt.pilot.slots.filter(func(s: PlayerControl.Slot) -> bool: return s.kind == "gat")[0] as PlayerControl.Slot).ammo -= 500
		await seconds(1.0)
		say(Pointers.supplies(sup, bt.events).is_empty() and hud._pointers._at.is_empty(), "領走之後標記消失", "")
	bt.events._run("supply")
	list = Pointers.supplies(sup, bt.events)
	say(list.size() == 1 and str(list[0].kind) == "gift", "隨機事件的補給箱也有標記", str(list))
	bt.events._take_crate()
	# 四、敵機：聽得到引擎聲才提示，超過就沒有；打下來就消失
	for q: Array in [["mob_tv", "報死鳥（觀測機）", false], [15, "大黃蜂（直升機）", true], [18, "禿鷲（轟炸機）", false]]:
		var u: Unit = bt.spawn(q[0], me.pos.x + 500.0, me.pos.z, 0.0)
		u.set_process(false)
		bt.combat.units.append(u)
		var far := AirAI.hear_range(u)
		var mine := func() -> Array: return Pointers.aircraft(bt.combat).filter(func(a: Dictionary) -> bool: return a.unit == u)
		u.pos = me.pos + Vector3(far + 5.0, 0, 0)
		var out_of: bool = mine.call().is_empty()
		u.pos = me.pos + Vector3(far - 5.0, 0, 0)
		var got: Array = mine.call()
		say(out_of and got.size() == 1 and bool(got[0].heli) == q[2], "%s：%d 公尺內才提示" % [q[1], far], str(got))
		u.alive = false
		say(mine.call().is_empty(), "%s：打下來就不再提示" % q[1], "")
		bt.combat.units.erase(u)
		u.queue_free()
