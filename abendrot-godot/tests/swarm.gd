extends "res://tests/battle_case.gd"
# 刺蝟自爆車（主人 2027-01-01：「不要讓他們打掉一台就全爆要一台一台被打掉才有威脅性」）。
# 用法：--part=map 地圖上的位置合不合理；--part=rush 衝過來的樣子；--part=chain 打掉一台其他的沒事；--part=ally 也會衝友軍戰車

func cases() -> void:
	match DevArgs.text("part", "chain"):
		"map": await _map()
		"rush": await _rush()
		"chain": await _chain()
		"ally": await _ally()

func _all() -> Array[Unit]:
	var out: Array[Unit] = []
	for u: Unit in bt.combat.units:
		if u.kind == "z" and u.alive:
			out.append(u)
	return out

## 一隊（離座機最近的那隊），搬到座機前方 away 公尺的地方，其他的敵人全部拿掉
func _squad(away: float) -> Array[Unit]:
	var first: Unit = null
	for u in _all():
		if first == null or u.pos.distance_to(bt.player.pos) < first.pos.distance_to(bt.player.pos):
			first = u
	var sq: Squad = bt.ai.brain(first).squad
	for u: Unit in bt.combat.units.duplicate():
		if not sq.members.has(u):
			bt.ai.withdraw(u)
	var ahead := Vector3(sin(bt.player.yaw), 0, cos(bt.player.yaw))
	for i in sq.members.size():
		var at: Vector3 = bt.player.pos + ahead * away + Vector3(ahead.z, 0, -ahead.x) * (i - 2) * 2.6
		sq.members[i].pos = Vector3(at.x, Gfx.height(at.x, at.z), at.z)
	return sq.members.duplicate()

func _map() -> void:
	var t: TerrainData = bt.map.terrain_data
	var groups := {}
	var bad := []
	for u in _all():
		var sq: Squad = bt.ai.brain(u).squad
		groups[sq.name] = int(groups.get(sq.name, 0)) + 1
	say(groups.size() == 6 and groups.values().all(func(n: int) -> bool: return n == 5), "六隊刺蝟、一隊五台", str(groups))
	var homes := {}
	for u in _all():
		homes[u] = u.pos
		var route: Array = bt.ai.brain(u).squad.info.r
		for k in 41:
			var q := Vector2(route[0][0], route[0][1]).lerp(Vector2(route[1][0], route[1][1]), k / 40.0)
			if t.deep(q.x, q.y) or t.steep(q.x, q.y) or bt.ai.driving._solid_at(Vector3(q.x, 0, q.y)):
				bad.append([bt.ai.brain(u).squad.name, q])
	say(bad.is_empty(), "巡邏路線上沒有深水、陡坡、房子", str(bad.slice(0, 5)))
	await seconds(25)
	var still := {}
	for u in _all():
		if u.pos.distance_to(homes[u]) < 4.0:
			var n: String = bt.ai.brain(u).squad.name
			still[n] = int(still.get(n, 0)) + 1
	say(still.is_empty(), "每一台都有在走動，沒有卡住", str(still))

func _rush() -> void:
	var team := _squad(44.0)
	var t := 0.0
	var blown := []
	var tight := INF
	var wide := 0.0
	var hp0: float = bt.player.hull().hp
	while t < 30.0 and blown.size() < team.size():
		await wait(1)
		t += 1.0 / 30.0
		var up := []
		for i in team.size():
			var u: Variant = team[i]
			if not is_instance_valid(u) or not (u as Unit).alive:
				if not blown.any(func(b: Array) -> bool: return b[0] == i):
					blown.append([i, t, (u as Unit).pos.distance_to(bt.player.pos)])
			else:
				up.append(u)
		if t > 4.0:
			for a in up:
				for b in up:
					if a != b:
						tight = minf(tight, a.pos.distance_to(b.pos))
		if t > 2.0 and up.size() == team.size():
			var side := []
			for u in up:
				side.append(angle_difference(bt.player.yaw, atan2(u.pos.x - bt.player.pos.x, u.pos.z - bt.player.pos.z)))
			wide = maxf(wide, rad_to_deg(side.max() - side.min()))
	say(blown.size() == team.size(), "站著不動，五台都衝到身邊自爆", str(blown.map(func(b: Array) -> String: return "%.1f 秒在 %.1f 公尺" % [b[1], b[2]])))
	say(blown.all(func(b: Array) -> bool: return b[2] < 6.5), "都是在身邊才爆", "")
	say(blown.size() > 1 and float(blown[-1][1]) - float(blown[0][1]) > 2.0, "一台一台來，不是同一秒全部爆", "第一台到最後一台隔 %.1f 秒" % (float(blown[-1][1]) - float(blown[0][1]) if blown.size() > 1 else 0.0))
	say(tight > 1.2 and wide > 20.0, "彼此散開，從不同方向過來", "最近 %.1f 公尺，最寬 %.0f 度" % [tight, wide])
	say(bt.player.hull().hp < hp0, "座機會痛", "車體 %.0f → %.0f" % [hp0, bt.player.hull().hp])
	say(bt.hud.kills == 0, "自爆的不算座機的戰果", "%d" % bt.hud.kills)
	say(_all().is_empty(), "炸完不留空殼", "")

func _chain() -> void:
	var team := _squad(70.0)
	bt.ai.grace = 9999.0
	await wait(3)
	for i in team.size():                # 擠在一起，只隔一公尺半
		team[i].pos = team[0].pos + Vector3(i * 1.5, 0, 0)
	await wait(2)
	var hp := team.map(func(u: Unit) -> float: return u.hull().hp)
	for n in team.size():
		var u := team[n]
		u.claimed = true
		bt.combat.break_part(u.hull(), Vector3.UP)
		await seconds(1.0)
		var left := team.filter(func(x: Variant) -> bool: return is_instance_valid(x) and (x as Unit).alive)
		say(left.size() == team.size() - n - 1, "打爆第 %d 台，只少一台" % (n + 1), "剩 %d 台" % left.size())
		say(left.all(func(x: Unit) -> bool: return x.hull().hp >= float(hp[team.find(x)])), "　旁邊的沒受傷", "")
	say(bt.hud.kills == team.size(), "每一台都算戰果", "%d" % bt.hud.kills)
	# 斷一條履帶就趴窩
	var ids: int = team.size()
	var lame: Unit = bt.spawn("igel", bt.player.pos.x + 60.0, bt.player.pos.z, 0.0)
	bt.combat.units.append(lame)
	bt.ai.join(lame, bt.ai.new_squad("測試"))
	await wait(3)
	bt.combat.break_part(lame.parts.whlL, Vector3.LEFT)
	await seconds(1.0)
	say(not lame.alive and not lame.mobile and bt.hud.kills == ids + 1, "斷一條履帶就趴窩、失去戰力", "")
	say(lame.visible and bt.combat.wrecks.has(lame), "　裝藥沒爆，殘骸留在原地", "")

func _ally() -> void:
	var armour: Node = bt.ai.armour
	bt._ended = true
	bt.landing.skip()
	var t: AlliedTank = null
	var wade := 0.0
	while wade < 60.0 and not armour.tanks.any(func(k: AlliedTank) -> bool: return k.ashore()):
		await seconds(1)
		wade += 1.0
	for k: AlliedTank in armour.tanks:
		if k.ashore():
			t = k
	say(t != null, "有上岸的友軍戰車", "")
	if t == null:
		return
	bt.ai.grace = 9999.0
	bt.player.pos.x += 90.0
	var team := _squad(44.0)
	for i in team.size():
		team[i].pos = t.position + Vector3((i - 2) * 3.0, 0, 30.0)
	var hp: float = bt.map.prop_info[t._prop].get("hp", 0.0)
	var t0 := 0.0
	while t0 < 25.0 and not _all().is_empty():
		await wait(1)
		t0 += 1.0 / 30.0
	var now: float = bt.map.prop_info[t._prop].get("hp", 0.0)
	var got := team.size() - _all().size()
	say(got == team.size(), "看到友軍戰車也會衝過去", "%.0f 秒內少了 %d 台" % [t0, got])
	print("戰場檢查　　戰車耐久 %.0f → %.0f" % [hp, now])
