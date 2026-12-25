extends "res://tests/battle_case.gd"
# 友軍支援機檢查：從哪裡進場、空投落點、防空砲怎麼打、「按住看」的鏡頭。用法見 battle_case.gd。

func cases() -> void:
	var s: Support = bt.support
	var cell := MapGeo.cell_of(bt.player.pos)
	# 一、空投落點：每一格都試，選出來的位置都要平、在水面以上、不壓到東西；選不到的格子不能扣次數
	var good := 0
	var none := Vector2i(-1, -1)
	var bad := []
	for r in MapGeo.rows:
		for c in MapGeo.cols:
			var p := s.drop_spot(s.cell_center(c, r))
			if p == Vector3.INF:
				none = Vector2i(c, r)
				continue
			good += 1
			if p.y < 0.8 or absf(Gfx.height(p.x + 3, p.z) - Gfx.height(p.x - 3, p.z)) > 2.0 or bt.map.terrain_data.deep(p.x, p.z):
				bad.append(Support.cell_name(c, r))
	say(good > MapGeo.rows * MapGeo.cols / 2 and bad.is_empty(), "空投落點都是平的、不在水裡", "%d 格裡有 %d 格能空投，不合格的 %s" % [MapGeo.rows * MapGeo.cols, good, str(bad)])
	if none.x >= 0:
		var had := int(s.left.drop)
		say(not s.send("drop", none.x, none.y) and int(s.left.drop) == had, "整格都是海或陡坡時不派機、不扣次數", "%s 格，剩 %d 次" % [Support.cell_name(none.x, none.y), s.left.drop])
	# 二、進場：從地圖南緣外面飛進來
	var rig: CameraRig = bt.rig
	var cam: Camera3D = bt.view.camera
	say(s.send("bomb", cell.x, cell.y), "派得出轟炸機", Support.cell_name(cell.x, cell.y))
	var f: Support.Flight = s.nearest_flight()
	say(f != null and f.node.position.z < -MapGeo.half_z - 40.0, "從地圖南緣外面進場", "z=%.0f（南緣 %.0f）" % [f.node.position.z, -MapGeo.half_z])
	# 三、按住看：鏡頭轉過去、放開轉回來
	await wait(3)
	var usual := cam.global_position.distance_to(bt.player.pos)
	say(bt.controls.buttons.has("fly"), "有飛機時出現「按住看」鍵", str(bt.controls.buttons.get("fly")))
	bt.controls._held["fly"] = true
	await seconds(0.6)
	var to := (f.node.global_position - cam.global_position).normalized()
	say((-cam.global_basis.z).dot(to) > 0.999, "按住時鏡頭對準飛機", "夾角 %.2f 度" % rad_to_deg((-cam.global_basis.z).angle_to(to)))
	say(cam.far > cam.global_position.distance_to(f.node.global_position), "飛機在看得到的距離內", "距離 %.0f、看得到 %.0f 公尺" % [cam.global_position.distance_to(f.node.global_position), cam.far])
	bt.controls._held["fly"] = false
	await seconds(0.6)
	say(is_equal_approx(cam.far, PixelView.FAR) and absf(cam.global_position.distance_to(bt.player.pos) - usual) < 2.0 and rig.watch == null, "放開後鏡頭回到座機", "離座機 %.1f 公尺（原本 %.1f）" % [cam.global_position.distance_to(bt.player.pos), usual])
	# 四、防空：射程內的砲先轉過去才開火，砲彈飛到了才扣耐久
	var gun: Unit = null
	for u: Unit in bt.combat.units:
		if u.alive and Flak.GUNS.has(str(u.data.get("eid", ""))) and (gun == null or u.pos.distance_to(bt.player.pos) < gun.pos.distance_to(bt.player.pos)):
			gun = u
	var full := f.hp
	var fired := -1.0
	var hurt := -1.0
	var off := 0.0
	var t := 0.0
	while t < 25.0 and hurt < 0.0 and is_instance_valid(f.node):
		await process_frame
		t += 1.0 / 30.0
		if fired < 0.0 and not s.flak._rounds.is_empty():
			fired = t
			var r: Dictionary = s.flak._rounds[0]
			off = INF
			for u: Unit in bt.combat.units:             # 開火的那一門：砲塔方向要對著彈著點
				if u.alive and Flak.GUNS.has(str(u.data.get("eid", ""))) and u.pos.distance_to(r.from) < 6.0:
					off = absf(angle_difference(u.aim_yaw, atan2(r.to.x - u.pos.x, r.to.z - u.pos.z)))
		if f.hp < full:
			hurt = t
	say(gun != null and fired >= 0.0, "防空砲會打支援機", "第 %.1f 秒開火" % fired)
	say(off < 0.4, "開火時砲塔朝著飛機", "差 %.2f 弧度" % off)
	say(hurt > fired + 0.05, "砲彈飛到了才扣耐久", "開火後 %.2f 秒" % (hurt - fired))
