extends "res://tests/battle_case.gd"
# 地圖左右有沒有反：畫面上在右邊的東西，地圖上也要在右邊；往右轉，羅盤度數要變大、箭頭要順時針轉。
# 起因：主人 2026-12-26 回報「進入後玩家的地圖好像是反的」。世界裡面向北（+z）時 +x 在左手邊，也就是西邊；地圖以前把 +x 當東邊（舊版就是這樣）。

func cases() -> void:
	bt._ended = true
	Supply.frozen = true
	root.size = Vector2i(1600, 720)
	await wait(10)
	var me: Unit = bt.player
	var tac: TacMap = bt.hud._tac                       # 直接測遊戲裡那一張，接線也一起驗到
	bt.hud.map_open = true
	await wait(3)
	var zone := ZoneMap.new(Game.MAP, bt.map.info.dz, 0)
	zone.size = Vector2(700, 950)
	var mini := Rect2(0, 0, 700, 950)
	var maps := {"小地圖": func(p: Vector3) -> Vector2: return mini.position + MapGeo.on_map(p.x, p.z) * mini.size,
		"戰術圖": func(p: Vector3) -> Vector2: return tac._at(p.x, p.z), "出擊頁地圖": func(p: Vector3) -> Vector2: return zone._at(p.x, p.z)}
	for a: float in [0.0, 0.8, 2.4, -1.3]:
		bt.rig.orbit = a
		await wait(20)
		var ahead := me.pos + Vector3(sin(a), 0, cos(a)) * 40.0
		var side := Vector3(cos(a), 0, -sin(a)) * 15.0
		var q := [ahead + side, ahead - side]
		for i in 2:
			q[i].y = Gfx.height(q[i].x, q[i].z)
		if bt.view.to_screen(q[0]).x < bt.view.to_screen(q[1]).x:      # q[0]＝畫面右邊那一個
			q.reverse()
		for n: String in maps:
			var at: Vector2 = maps[n].call(me.pos)
			var f: Vector2 = (maps[n].call(ahead) as Vector2) - at
			var r: Vector2 = (maps[n].call(q[0]) as Vector2) - at
			var arrow := MapGeo.arrow(sin(a), cos(a))
			say(f.cross(r) > 0.0 and f.normalized().dot(arrow) > 0.99, "朝 %03d 度：畫面右邊的東西在%s上也在右邊，箭頭指著正前方" % [roundi(MapGeo.heading(a)), n], "")
	# 羅盤：往右轉（前方偏向畫面右邊）度數要變大
	bt.rig.orbit = 0.0
	await wait(20)
	var right: Vector3 = bt.view.camera.global_basis.x
	var h := MapGeo.heading(atan2(right.x, right.z))
	say(absf(MapGeo.heading(0.0)) < 0.01 and absf(h - 90.0) < 3.0, "羅盤：面向北方時，正右方是東（90 度）", "%.0f 度" % h)
	# 底圖跟著翻：地圖上某一點的顏色要等於那個位置的地表顏色
	var t: TerrainData = bt.map.terrain_data
	var tex := MapArt.ground(t).get_image()
	var bad := 0
	for i in 400:
		var x := lerpf(-MapGeo.half_x + 5, MapGeo.half_x - 5, fmod(i * 0.618, 1.0))
		var z := lerpf(-MapGeo.half_z + 5, MapGeo.half_z - 5, fmod(i * 0.377, 1.0))
		var m := MapGeo.on_map(x, z)
		var want := t.ground.get_pixel(int((x - t.ground_origin.x) / t.ground_size.x * t.ground.get_width()), int((z - t.ground_origin.y) / t.ground_size.y * t.ground.get_height()))
		var got := tex.get_pixel(int(m.x * tex.get_width()), int(m.y * tex.get_height()))
		if absf(want.r - got.r) + absf(want.g - got.g) + absf(want.b - got.b) > 0.3:
			bad += 1
	say(bad < 12, "地圖底圖和實際地表對得起來", "400 點裡 %d 點顏色不同" % bad)
	# 戰術格：A 欄在地圖最左邊；點哪一台敵人，選到的就是它所在的格子
	var u: Unit = bt.combat.units[0]
	var got_cell := [Vector2i(-1, -1)]
	tac.cell_picked.connect(func(c: Vector2i): got_cell[0] = c)
	for down: bool in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.pressed = down
		ev.position = tac._at(u.pos.x, u.pos.z)
		tac._gui_input(ev)
	say(got_cell[0] == MapGeo.cell_of(u.pos), "點戰術圖上的敵人，選到它所在的那一格", "%s 對 %s" % [got_cell[0], MapGeo.cell_of(u.pos)])
	var a1 := MapGeo.cell_center(0, 0)
	var b1 := MapGeo.cell_center(1, 0)
	say(MapGeo.cell_of(a1) == Vector2i(0, 0) and tac._at(a1.x, a1.z).x < tac._at(b1.x, b1.z).x and tac._at(a1.x, a1.z).x < 60.0, "A 欄在最左邊，往右依序排", "")
	# 文字裡的東西
	var side_of := func(n: String) -> float:
		for z: Dictionary in bt.map.info.dz:
			if str(z.n).contains(n):
				return MapGeo.on_map(float(z.p[0]), float(z.p[1])).x
		return -1.0
	say(side_of.call("西段") < side_of.call("中段") and side_of.call("中段") < side_of.call("東段") and side_of.call("西段") >= 0.0, "灘頭西段在地圖左邊、東段在右邊", "%.2f、%.2f、%.2f" % [side_of.call("西段"), side_of.call("中段"), side_of.call("東段")])
	zone.free()
