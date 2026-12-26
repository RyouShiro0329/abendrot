extends "res://tests/battle_case.gd"
# 開場搶灘過場與登陸艇（battle/landing*.gd、battle/craft_run.gd、world/landing_craft.gd）。
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/landing-scene.gd -- --norotate --battle --dz=0 [--case=scene|leave|skip|odds]
# --case=scene 從頭演到尾：鏡頭順序、船速、船浮在水面、座機站在甲板上、不擦到船舷
# --case=leave 演完之後：旁邊的船推下補給、退灘離開，座機那艘也開走，船和船、障礙物不相撞
# --case=skip 每個鏡頭按跳過都要能正常開始
# --case=odds 海岸砲打中登陸艇的機會和舊版一樣

const KNOTS := 1.944

func cases() -> void:
	bt._ended = true
	match DevArgs.text("case", "scene"):
		"scene": await _scene()
		"leave": await _leave()
		"skip": await _skip()
		"odds": _odds()

func _scene() -> void:
	var land: Landing = bt.landing
	var me: Unit = bt.player
	var order: Array[String] = []
	var t := 0.0
	var top := 0.0                     # 最快船速
	var last := Vector3.INF
	var foot_off := 0.0                # 腳離甲板多遠
	var reach := 0.0                   # 腳離該踩的地方多遠
	var wide := 0.0                    # 腿離船中線最遠多少
	var lift := 0.0                    # 船離水面多遠
	var blocked := 0
	var frames := 0
	var walls := LandingCraft.HINGE.y + 1.6
	var guards := 0
	while land.active and t < 40.0:
		await process_frame
		t += 1.0 / 30.0
		var c: LandingCraft = land.craft
		if order.is_empty() or order[-1] != land.scene:
			order.append(land.scene)
			last = Vector3.INF
		if last != Vector3.INF:
			top = maxf(top, last.distance_to(c.position) * 30.0)
		last = c.position
		lift = maxf(lift, absf(c.position.y))
		guards += 1 if bt.ai.is_safe() else 0
		frames += 1
		if land._ramp_down < 0.2:
			for l in me._legs:
				foot_off = maxf(foot_off, absf(l.foot.y - c.floor_y(l.foot.x, l.foot.z)))
				reach = maxf(reach, Vector2(l.foot.x - me.pos.x, l.foot.z - me.pos.z).length())
			for mi: MeshInstance3D in me.find_children("*", "MeshInstance3D", true, false):
				var box := c.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
				if mi.name != "Ident" and box.get_center().y < walls:
					wide = maxf(wide, maxf(absf(box.position.x), absf(box.end.x)))
		# 鏡頭不可以在地面下、船殼裡
		var eye: Vector3 = bt.view.camera.global_position
		if eye.y < Gfx.height(eye.x, eye.z) + 0.3:
			blocked += 1
	say(order == (["sea", "well", "shore", "bow", "walk", "follow", "hand"] as Array[String]), "鏡頭照順序演完", " → ".join(order))
	say(t > 18.0 and t < 24.0, "全長約 21 秒", "%.1f 秒" % t)
	say(top <= CraftRun.CRUISE + 0.3, "船速不超過真實登陸艇的 11 節", "最快 %.1f 節" % (top * KNOTS))
	say(lift < 0.2, "船浮在水面上", "上下最多 %.2f 公尺" % lift)
	var drawn: Terrain = Gfx.terrain
	var bad := 0
	for i in range(0, drawn.data.nx, 7):
		var x := int(drawn.data.origin.x + i * drawn.data.cell.x - drawn.data.ground_origin.x)
		for j in range(0, drawn.data.nz, 3):
			var z := drawn.data.origin.y + j * drawn.data.cell.y
			if z < drawn.data.shore[clampi(x, 0, drawn.data.shore.size() - 1)] - 1.0 and drawn._drawn(i, j) < -0.001:
				bad += 1
	say(bad == 0, "畫出來的海面在海平面上，沒有凹下去", "%d 個點低於海平面" % bad)
	say(foot_off < 0.25 and reach < 2.6, "座機的腳踩在甲板上", "離甲板最多 %.2f 公尺、離車體 %.1f 公尺" % [foot_off, reach])
	say(wide > 0.5 and wide < 2.72, "座機的腿不會擦到船舷", "離船中線最遠 %.2f 公尺（船舷內側 2.72）" % wide)
	say(blocked == 0, "鏡頭沒有鑽到地下", "%d 幀" % blocked)
	say(guards == frames, "過場期間敵人不會發現座機", "%d／%d 幀" % [guards, frames])
	say(land.fleet.runs.filter(func(r: CraftRun) -> bool: return r.burning).size() == 1, "船隊有一艘中彈", "%d 艘裡" % land.fleet.runs.size())
	var cam: Camera3D = bt.view.camera
	say(not me.riding() and me.pos.y > 0.0 and is_equal_approx(cam.near, 2.0) and is_equal_approx(cam.far, PixelView.FAR) and bt.hud.cine == "", "結束後座機踩在沙灘上、鏡頭與介面恢復", "高 %.2f 公尺" % me.pos.y)

func _leave() -> void:
	var land: Landing = bt.landing
	land.skip()
	var boat: LandingCraft = land.craft
	var x: float = land._x
	var others: Array[CraftRun] = land.fleet.runs.duplicate()
	var states := {}
	var nearest_boats := INF
	var nearest_gate := INF
	var gone := -1.0
	var sleds := 0
	var t := 0.0
	var before: int = bt.map.props.size()
	while t < 95.0:
		await process_frame
		t += 1.0 / 30.0
		bt.ai.grace = 1e9
		bt.ambience._shell = 9.0
		var all: Array[CraftRun] = others.filter(func(r: CraftRun) -> bool: return not r.done)
		for r in all:
			if not states.has(r):
				states[r] = []
			if states[r].is_empty() or states[r][-1] != r.state:
				states[r].append(r.state)
			for q: CraftRun in all + bt.ambience._waves:
				if q != r and not q.done:
					nearest_boats = minf(nearest_boats, _gap(r.craft, q.craft))
			if is_instance_valid(boat) and not boat.is_queued_for_deletion():
				nearest_boats = minf(nearest_boats, _gap(r.craft, boat))
			if r.state == "unload" and r.craft.cargo:
				for i: int in bt.map.props_near(r.x, r.craft.cargo.global_position.z):
					var p: Dictionary = bt.map.prop_info[i]
					if bt.map.props[i] and not p.get("metal", false):
						nearest_gate = minf(nearest_gate, Vector2(p.x - r.x, p.z - r.craft.cargo.global_position.z).length())
		if gone < 0.0 and (not is_instance_valid(boat) or boat.is_queued_for_deletion()):
			gone = t
	for i in range(before, bt.map.props.size()):
		sleds += 1 if bt.map.prop_info[i].kind == "crate" else 0
	var fine := others.filter(func(r: CraftRun) -> bool: return not r.burning)
	say(gone > 20.0, "座機那艘船收跳板、退灘開走", "第 %.0f 秒開到看不見" % gone)
	say(fine.all(func(r: CraftRun) -> bool: return states[r] == ["in", "drop", "unload", "wait", "back", "turn", "away"]), "其他的船：靠岸、放跳板、推補給、倒退、掉頭、離開", "%d 艘" % fine.size())
	say(sleds >= fine.size(), "補給留在沙灘上", "%d 組" % sleds)
	say(nearest_boats > 8.0, "船和船不會撞在一起", "最近 %.1f 公尺" % nearest_boats)
	say(nearest_gate > 3.0, "補給不會推進障礙物裡", "最近 %.1f 公尺" % nearest_gate)
	var left := 0
	for i: int in bt.map.props_near(x, CraftRun.berth(x)):
		var p: Dictionary = bt.map.prop_info[i]
		left += 1 if bt.map.props[i] and p.get("metal", false) and absf(p.x - x) < 4.0 else 0
	say(left == 0, "船開走後，原地不會留下看不見的障礙", "%d 個" % left)

## 兩艘船中心線的距離：船長 18 公尺，用前後兩個點量
func _gap(a: LandingCraft, b: LandingCraft) -> float:
	var out := INF
	for i: float in [-5.0, 5.0]:
		for j: float in [-5.0, 5.0]:
			out = minf(out, (a.position + a.basis.z * i).distance_to(b.position + b.basis.z * j))
	return out

func _skip() -> void:
	var want := DevArgs.text("at_scene", "sea")
	var land: Landing = bt.landing
	var t := 0.0
	while land.scene != want and t < 30.0:
		await process_frame
		t += 1.0 / 30.0
	await seconds(0.3)
	land.skip()
	var me: Unit = bt.player
	var goal := MapGeo.shore(me.pos.x) - 1.0 + Landing.END
	var foot := 0.0
	for l in me._legs:
		foot = maxf(foot, Vector2(l.foot.x - me.pos.x, l.foot.z - me.pos.z).length())
	say(not land.active and absf(me.pos.z - goal) < 0.1 and foot < 2.6 and not me.riding(), "「%s」時跳過：直接站在沙灘上" % want, "腳離車體 %.1f 公尺" % foot)
	say(land.craft.angle >= land.craft.ramp_floor() - 0.01 and bt.hud.cine == "" and is_equal_approx(bt.view.camera.near, 2.0), "　跳板已放下、介面恢復", "")
	var gone: int = range(bt.map.props.size()).filter(func(i: int) -> bool: return bt.map.props[i] != null and not bt.map.props[i].visible).size()
	say(gone == 0 and bt.combat.units.all(func(u: Unit) -> bool: return u.visible), "　過場時先不畫的東西都放回來", "還藏著 %d 件" % gone)
	await seconds(12.0)
	say(land._own != null and land._own.state in ["back", "turn"], "　船自己退灘", land._own.state if land._own else "不見了")
	say(land.fleet.runs.filter(func(r: CraftRun) -> bool: return r.burning).size() == 1, "　船隊有一艘中彈擱淺", "")

## 舊版（開進來 7.5 秒、船速快）和現在（約 14 秒、照真實船速）各抽 4 萬趟，比每趟幾發、至少中一發的機會
func _odds() -> void:
	for directed: bool in [true, false]:
		var a := _sample(directed, true)
		var b := _sample(directed, false)
		say(absf(a[0] - b[0]) < 0.25 and absf(a[1] - b[1]) < 0.035, "海岸砲的威脅和舊版一樣（指揮所%s）" % ("還在" if directed else "被打掉"),
			"每趟 %.1f 發對 %.1f 發，至少中一發 %.0f%% 對 %.0f%%" % [a[0], b[0], a[1] * 100.0, b[1] * 100.0])

func _sample(directed: bool, old: bool) -> Array[float]:
	const N := 40000
	var shots := 0
	var struck := 0
	var length := 0.0                  # 開進來總共幾秒：照鏡頭表與船速算
	for s: Array in Landing.SCENES:
		length += s[1]
	var gap: float = Landing.SCENES[-1][2]
	while gap > 0.0:
		gap -= CraftRun.speed(gap) / 30.0
		length += 1.0 / 30.0
	for n in N:
		var t := 2.0 if old else LandingFire.new()._shell
		var hit := false
		while t < (7.5 if old else length):
			shots += 1
			var o: Vector2
			if old:
				var r := randf_range(2.0, 24.0) if directed else randf_range(7.0, 40.0)
				var a := randf() * TAU
				o = Vector2(cos(a) * r * 0.7, 6.0 + sin(a) * r + _old_z(t) - _old_z(t + 1.6))
				t += randf_range(1.8, 3.2)
			else:
				o = LandingFire.scatter(directed)
				t += randf_range(LandingFire.EVERY.x, LandingFire.EVERY.y)
			hit = hit or o.length() < LandingFire.HIT
		struck += 1 if hit else 0
	return [float(shots) / N, float(struck) / N]

func _old_z(t: float) -> float:
	return -100.0 * pow(1.0 - minf(1.0, t / 7.5), 1.7)
