extends "res://tests/battle_case.gd"
# 打不穿的工事要能打掉（主人 2026-12-26：沒有明顯弱點的目標打到沒子彈也破壞不了）：
# 一、每座混凝土砲廓的射口都是通的：從正面看得到裡面的砲（H669 的射口曾經被一片沒挖穿的牆封住，從哪裡都打不到砲）；
# 二、鎖定砲廓：站在射口前會自動改瞄裡面、實際開砲打得掉；背後看不到射口，維持瞄外殼並提示（有的背後看得到露在外面的發電機，就瞄發電機）；
# 三、玩家自己挑的部位不會被自動改掉。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。--part=c677,h669 只測這幾種（分三組同時跑）。

const BUNKERS := {"c677": 2, "h669": 3, "r667": 3, "m272": 4}

func cases() -> void:
	bt._ended = true
	bt.ai.set_process(false)
	var list := {}
	for u: Unit in bt.combat.units.duplicate():
		var id := str(u.data.get("eid", ""))
		if BUNKERS.has(id):
			if not list.has(id):
				list[id] = []
			list[id].append(u)
	for id: String in BUNKERS:
		say(list.get(id, []).size() == BUNKERS[id], "地圖上的 %s 砲廓數量" % id, "%d 座" % list.get(id, []).size())
	_open(list)
	for id: String in list:
		if DevArgs.text("part") != "" and not DevArgs.text("part").split(",").has(id):
			continue
		for i in list[id].size():
			await _front(list[id][i], "%s 第 %d 座" % [id, i + 1])

func _facing(u: Unit) -> Vector3:
	var f := (u.get_node(u.data.root) as Node3D).global_transform.basis.z
	return Vector3(f.x, 0, f.z).normalized()

## 射口是通的：正前方平射，最先碰到的不是外殼
func _open(list: Dictionary) -> void:
	var shut := []
	var space: PhysicsDirectSpaceState3D = bt.player.get_world_3d().direct_space_state
	for id: String in list:
		var u: Unit = list[id][0]
		var gun: Part = u.parts.gun
		var clear := 0
		for x: float in [-0.6, -0.3, 0.0, 0.3, 0.6]:
			for y: float in [-0.2, 0.0, 0.2]:
				var f := _facing(u)
				var at := gun.aim_point() + f.cross(Vector3.UP) * x + Vector3(0, y, 0)
				var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + f * 14.0, at - f * 2.0, Gfx.HIT_UNIT))
				clear += int(not h.is_empty() and (h.collider as Object).get_meta("part") != u.hull())
		if clear < 10:
			shut.append("%s 15 條射線只有 %d 條進得去" % [id, clear])
	say(shut.is_empty(), "砲廓的射口是通的", "四種都進得去" if shut.is_empty() else "、".join(shut))

func _stand(u: Unit, a: float, far: float) -> void:
	var me: Unit = bt.player
	var d := _facing(u).rotated(Vector3.UP, a)
	me.place(u.pos.x + d.x * far, u.pos.z + d.z * far, atan2(-d.x, -d.z))
	me.aim_yaw = atan2(-d.x, -d.z)
	me.vel = Vector3.ZERO

func _front(u: Unit, name: String) -> void:
	var me: Unit = bt.player
	var pilot: PlayerControl = bt.pilot
	var row := []
	var seen := 0
	for far: float in [25.0, 40.0, 60.0]:
		for deg: float in [-40.0, -20.0, 0.0, 20.0, 40.0]:
			_stand(u, deg_to_rad(deg), far)
			pilot.targeting.pick(u, "hull")
			await wait(12)
			seen += int(pilot.targeting.part_key != "hull")
			row.append("%d/%d:%s%s" % [far, deg, pilot.targeting.part_key, "x" if pilot.blocked_at.is_finite() else ""])
	print("量 ", name, " ", "　".join(row))
	say(seen > 0, name + "：射口前面鎖得到裡面的砲", "15 個位置裡 %d 個" % seen)
	_stand(u, PI, 30.0)                      # 背後：看不到射口
	pilot.targeting.pick(u, "hull")
	await wait(20)
	var saw := "鎖到 %s 的 %s" % [pilot.targeting.foe.data.name if pilot.targeting.foe else "無", pilot.targeting.part_key]
	var back := pilot.targeting.foe == u and (pilot.targeting.part_key == "gen" or pilot.targeting.part_key == "hull" and pilot.targeting.no_spot)
	pilot.targeting.pick(u, "gun")           # 玩家自己挑的部位：看不到也不會被改掉
	await wait(40)
	say(back and pilot.targeting.foe == u and pilot.targeting.part_key == "gun", name + "：背後維持瞄外殼並提示（或瞄露在外面的發電機），自己挑的部位不會被改掉", saw)
	_stand(u, 0.0, 40.0)
	pilot.targeting.pick(u, "hull")
	await wait(20)
	var open := pilot.targeting.part_key != "hull"
	bt.combat.stats.guns.clear()
	var whole := u.in_fight() and pilot.targeting.foe == u      # 開打之前是完好的，不然等於沒測
	var t := 0
	while open and u.alive and u.in_fight() and t < 60 * 30:
		for s in pilot.slots:
			if s.kind == "can":
				s.want = 1.0
				s.shells["ap"] = 60
		await process_frame
		t += 1
	for s in pilot.slots:                    # 停火、清掉還在飛的砲彈，才不會打到下一座
		s.want = 0.0
	await wait(5)
	bt.shots._shots.clear()
	var used: int = bt.combat.stats.guns.get("主砲", [0])[0]
	var what := "%d 秒，開 %d 發，外殼剩 %d%%" % [t / 30, used, roundi(100.0 * u.hull().ratio())]
	if open:
		say(whole and used >= 1 and used <= 25 and not u.in_fight(), name + "：正面 40 公尺鎖定射擊打得掉", what)
	else:                                    # 在崖坡上的那一座，40 公尺看不到射口（上面那一項確認別的距離看得到）
		print("量 ", name, "：正面 40 公尺看不到射口　", what)
