extends SceneTree
# 百科「友軍」的動作（主人 2026-12-31：「百科也要多一個友軍的分類」），模型怎麼組在 world/ally_roster.gd，動作在 ui/book/book_ally.gd：
#   軍艦　　主砲照自己的打法分批齊射，每一批真的打得出去（被上層建築擋住、轉不到位就會一直不開火）；運輸艦、登陸艦的防空砲會朝天上打
#   登陸艦　先開艏門、再放跳板；收的時候跳板先上來
#   登陸艇　跳板倒得到沙灘的角度，也收得回來；鋼索兩端一直接在船上與跳板上
#   飛機　　轟炸機一次五枚，每一枚都掉到地上；空投箱掛著傘下來，落地才收傘
#   戰車　　主砲與每一挺機槍都打得出去，槍口的位置和戰場上那一輛一樣
#   換單位　上一台的彈頭、煙火都收掉
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/book-ally.gd -- --norotate --menu=book

const DT := 1.0 / 30.0
var fails := 0
var page: BookPage

func _initialize() -> void:
	root.add_child((load("res://scenes/main.tscn") as PackedScene).instantiate())
	_run()

func say(good: bool, what: String, more := "") -> void:
	fails += int(not good)
	print("友軍 %s　%s　%s" % ["通過" if good else "失敗", what, more])

func _run() -> void:
	for i in 10:
		await process_frame
	page = _find(root)._book_page
	say(page.stage.mode == page.m.k.figure, "第一次翻開百科，檢視方式照介面風格的預設", page.stage.mode)      # 第 176 版不管哪種風格都變成線描
	page._pick_cat("ally")
	for f in AllyRoster.SHIPS:
		await _guns(f)
	await _gate()
	await _ramp()
	await _drop()
	await _bay()
	await _tanks()
	await _tidy()
	print("友軍檢查 %s" % ("全部通過" if fails == 0 else "有 %d 項失敗" % fails))
	quit(int(fails > 0))

func _find(n: Node) -> Menu:
	for c in n.get_children(true):
		var r := c as Menu if c is Menu else _find(c)
		if r:
			return r
	return null

func _guns(file: String) -> void:
	page._pick_unit(file)
	page._pick_act("fire")
	var ally := page.demo.ally
	var ship := ally.ship
	var times := []
	var kicked := {}
	var was := 0
	for i in int(24.0 / DT):
		await process_frame
		if ally.volleys > was:
			if times.size() < 40:
				times.append(snappedf(i * DT, 0.1))
			was = ally.volleys
		for m in ship.mounts:
			if m.kind == "main" and Array(m.kick).min() < Warship.RUNOUT:
				kicked[m.key] = true
	if ally._big():
		var turrets := ship.mounts.filter(func(m: Warship.Mount) -> bool: return m.kind == "main").size()
		say(not times.is_empty() and times[0] < 8.0, "%s 八秒內打出第一批" % file, str(times))
		say(kicked.size() == turrets, "%s 每一座主砲塔都打過" % file, "%d 座裡的 %s" % [turrets, kicked.keys()])
	else:
		say(was >= 40 and times[0] < 6.0, "%s 的防空砲朝天上打" % file, "二十四秒 %d 發，第一發在 %.1f 秒" % [was, times[0] if times else -1.0])

func _gate() -> void:
	page._pick_unit("lst")
	page._pick_act("door")
	var ship := page.demo.ally.ship
	var gate: Warship.Mount = ship.batteries.gate[0]
	var ramp: Warship.Mount = ship.batteries.ramp[0]
	var bad := 0
	var opened := 0.0
	var lowest := INF
	for i in int(38.0 / DT):
		await process_frame
		opened = maxf(opened, rad_to_deg(gate.pitch))
		lowest = minf(lowest, rad_to_deg(ramp.pitch))
		bad += int(rad_to_deg(ramp.pitch) < 50.0 and rad_to_deg(gate.pitch) < 60.0)
	say(opened > 74.0 and lowest < -13.0, "登陸艦的艏門開到底、跳板放到底", "門 %.0f 度、跳板 %.0f 度" % [opened, lowest])
	say(bad == 0, "跳板下來的時候艏門都是開的", "不對的有 %d 幀" % bad)

## 轟炸機：平常彈艙門關著、五枚都掛在艙裡，投彈前才開，投完關起來再掛上
func _bay() -> void:
	page._pick_unit("ally_bomber")
	for i in 10:
		await process_frame
	var u := page.unit
	var leaf := u.find_child("bayL", true, false) as Node3D
	var left := func() -> int: return (u.data.rack as Array).filter(func(at: NodePath) -> bool: return (u.get_node(at) as Node3D).visible).size()
	say(leaf.rotation.z == 0.0 and left.call() == 5, "轟炸機平常彈艙門關著，五枚炸彈都在", "%d 枚" % left.call())
	page._pick_act("fire")
	var wide := 0.0
	var least := 5
	var early := 0
	var shut := 9.0      # 投完之後門關到多小
	for i in int(6.5 / DT):
		await process_frame
		wide = maxf(wide, leaf.rotation.z)
		least = mini(least, left.call())
		early += int(left.call() < 5 and wide < SupportPlane.DOOR_OUTER * 0.95)
		if least == 0:
			shut = minf(shut, leaf.rotation.z)
	say(wide > SupportPlane.DOOR_OUTER * 0.99 and early == 0, "門開了才投彈", "開 %.0f 度，門還沒開好就少炸彈 %d 幀" % [rad_to_deg(wide), early])
	say(shut == 0.0 and left.call() == 5, "投一枚少一枚，投完關門再掛上", "最少 %d 枚，門關到 %.0f 度，之後又有 %d 枚" % [least, rad_to_deg(shut), left.call()])

func _ramp() -> void:
	page._pick_unit("lcm")
	page._pick_act("door")
	var u := page.unit
	var node: Node3D = u.get_node(u.data.ramp)
	var down := -INF
	var gap := 0.0
	for i in int(10.8 / DT):
		await process_frame
		down = maxf(down, node.rotation.x)
		var rope: Node3D = u.get_node(u.data.rope)
		var lug := node.transform * Vector3(0, 0.16, 2.35)
		gap = maxf(gap, (rope.transform * Vector3(0, 0, 1)).distance_to(lug))
	say(is_equal_approx(down, 0.24), "登陸艇的跳板倒到沙灘上", "%.2f 弧度" % down)
	say(is_equal_approx(node.rotation.x, LandingCraft.RAMP_UP), "跳板又絞回來了", "%.2f 弧度" % node.rotation.x)
	say(gap < 0.02, "鋼索一直接在跳板的掛耳上", "最多差 %.3f 公尺" % gap)

func _drop() -> void:
	page._pick_unit("ally_bomber")
	page._pick_act("fire")
	var bombs := {}
	for i in int(5.0 / DT):
		await process_frame
		for r: Dictionary in page.demo.guns._rounds:
			if r.look == "bomb":
				bombs[r.node.get_instance_id()] = true
	say(bombs.size() == Support.BOMB.count, "轟炸機一次投下五枚", "%d 枚" % bombs.size())
	say(page.demo.guns._rounds.is_empty(), "五枚都落地了", "還有 %d 枚" % page.demo.guns._rounds.size())
	page._pick_unit("ally_transport")
	page._pick_act("fire")
	var hung := 0
	var landed := false
	for i in int(5.0 / DT):
		await process_frame
		for r: Dictionary in page.demo.guns._rounds:
			var up: bool = r.node.position.y > Gfx.height(r.node.position.x, r.node.position.z) + 0.01
			hung += int(up and r.node.has_node("chute"))
			landed = landed or not up and not r.node.has_node("chute")
	say(hung > 45 and landed, "空投箱掛著傘下來，落地才收傘", "在傘下 %.1f 秒" % (hung * DT))

func _tanks() -> void:
	for file: String in AlliedMg.MOUNTS:
		page._pick_unit(file)
		await process_frame
		var u := page.unit
		var mounts: Array = AlliedMg.MOUNTS[file]
		var real := AlliedTank.new(file)          # 戰場上那一輛，砲塔朝正前方
		root.add_child(real)
		var off := 0.0
		var guns := page.demo.guns.weapons
		for i in mini(mounts.size(), guns.size() - 1):
			var at := u.global_transform.affine_inverse() * guns[i + 1].muzzles[0].global_position
			off = maxf(off, at.distance_to(real.global_transform.affine_inverse() * real.guns[i].muzzle()))
		real.free()
		say(guns.size() == mounts.size() + 1 and off < 0.05, "%s 的主砲與 %d 挺機槍，槍口和戰場上一樣" % [file, mounts.size()], "最多差 %.3f 公尺" % off)
		page._pick_act("fire")
		for i in int(14.0 / DT):
			await process_frame
		var shots := guns.map(func(w: BookFire.Weapon) -> int: return w.shots)
		say(shots[0] >= 1 and shots.slice(1).min() > 15, "%s 每一件武器都打得出去" % file, "十四秒主砲、機槍各 %s 發" % str(shots))

func _tidy() -> void:
	page._pick_unit("ally_bomber")
	page._pick_act("fire")
	for i in 70:
		await process_frame
	var guns := page.demo.guns
	var before := guns._rounds.size() + page.stage.fx.particles.alive()
	var node: Node = guns._rounds[0].node if not guns._rounds.is_empty() else null
	page._pick_unit("sherman")
	await process_frame
	await process_frame
	say(before > 0 and guns._rounds.is_empty() and page.stage.fx.particles.alive() == 0 and not is_instance_valid(node), "換一台單位，上一台的炸彈和煙火都收掉", "換之前有 %d 件" % before)
	say(page.stage.mode != "armor" and not page._buttons.mode.armor[0].visible, "友軍沒有裝甲檢視（那是座機打不打得穿）", "")
