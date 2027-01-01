extends "res://tests/battle_case.gd"
# 飛機經過地形起伏時的高度（主人 2026-12-29：「我軍的飛機也是雖然飛的不低但是飛行途中經過地形常常會突然爬升之類的看起來很怪」）。
#   一、我軍支援機：從海面進場、飛到內陸投彈，一路上垂直速度平順（以前經過海崖瞬間變化一百多公尺／秒平方）、離地不低於 18 公尺；機頭角度跟著平順；五顆炸彈以目標為中心
#   二、敵機橫越全圖：同樣平順，低飛的直升機也不會擦到坡頂
# --part=own 只跑我軍、--part=foe 只跑敵機
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/flight-level.gd -- --norotate --battle --seed=3 --nocine --at=-30,-600 --grace=99 --calm

const DT := 1.0 / 30.0

func cases() -> void:
	bt._ended = true
	bt.events._deck._left = INF
	bt.events._raid = INF
	for c: String in ["own", "foe"]:
		if not DevArgs.has("part") or DevArgs.text("part") == c:
			await call("part_" + c)

## 過一幀。這裡只看飛行，座機不會被打死
func _tick() -> void:
	for k in bt.player.parts:
		var p: Part = bt.player.parts[k]
		p.hp = p.max_hp
	await process_frame

func part_own() -> void:
	var s: Support = bt.support
	for q: Array in [["bomb", 7, 9], ["recon", 5, 5], ["drop", 9, 12]]:
		s.left[q[0]] = 1
		if not s.send(q[0], q[1], q[2]):
			say(false, "派得出" + str(q[0]), "")
			continue
		var f: Support.Flight = s._flights[-1]
		var y := f.node.position.y
		var nose := f.node.rotation.x
		var v := 0.0
		var pull := 0.0
		var jerk := 0.0
		var low := INF
		var land := {}
		for i in roundi(75.0 / DT):
			f.hp = f.max_hp * 2.0           # 這裡只看飛行，不讓它被防空砲打壞（support_plane.gd 的 wound：耐久比滿血多的，部位也打不壞）
			await _tick()
			for b: Array in s._bombs:
				land[b[0].get_instance_id()] = (b[0].position - f.target).dot(f.dir)
			if not is_instance_valid(f.node) or f.node.is_queued_for_deletion():
				break
			var p := f.node.position
			var now := (p.y - y) / DT
			if i > 0:
				pull = maxf(pull, absf(now - v) / DT)
				jerk = maxf(jerk, absf(f.node.rotation.x - nose) / DT)
			v = now
			y = p.y
			nose = f.node.rotation.x
			low = minf(low, y - maxf(0.0, Gfx.height(p.x, p.z)))
		say(pull < 3.0 and jerk < 0.15 and low > 18.0, "我軍%s經過地形時平順" % str(Support.KINDS[q[0]].plane), "垂直加速度最大 %.1f 公尺／秒平方、機頭每秒最多轉 %.1f 度、離地最低 %.1f 公尺" % [pull, rad_to_deg(jerk), low])
		if q[0] == "bomb":
			var mid := 0.0
			for k in land: mid += land[k] / land.size()
			say(land.size() == 5 and absf(mid) < 4.0, "五顆炸彈以目標為中心", "平均落點差 %.1f 公尺，前後 %s" % [mid, land.values().map(func(x: float) -> int: return roundi(x))])

func part_foe() -> void:
	# 敵機：固定往返機場與海邊
	for file: String in ["mob_tv", "mob_rb", "mob_th", "hornisse"]:
		bt.events.raid.send([file], Vector3(-500, 0, 850), 900.0)
		var u: Unit = bt.events.raid.squad.members[0]
		var b: EnemyAI.Brain = bt.ai.brain(u)
		u.fly_height = AirAI.cruise(u)
		b.squad.info.r = [[-500.0, 850.0], [450.0, -820.0]]
		bt.ai.leave(u)                      # 不讓平常的行為控制它，由這裡直接下飛行指令
		b.mem.merge({"speed": 25.0}, true)
		u.pos = Vector3(-500, 0, 850)
		u.pos.y = Gfx.height(u.pos.x, u.pos.z)
		u.yaw = atan2(950.0, -1670.0)
		var low := INF
		var pull := 0.0
		var v := 0.0
		var y := u.pos.y + u.fly_height
		var alt := float(AirAI.HELI.th.run_alt) if file == "mob_th" else AirAI.cruise(u)
		for i in roundi(70.0 / DT):
			if AirAI.is_heli(u):
				bt.ai.air._hover(u, 450.0, -820.0, alt, 25.0, u.yaw, DT)
			else:
				bt.ai.air._fly(u, b, 450.0, -820.0, alt, 25.0, 0.7, DT)
			await _tick()
			var at := u.pos.y + u.fly_height
			var now := (at - y) / DT
			if i > 90:
				pull = maxf(pull, absf(now - v) / DT)
				low = minf(low, u.fly_height)
			v = now
			y = at
		say(pull < 9.0 and low > 10.8, "敵機 %s 橫越全圖平順、不擦到坡頂和樹" % file, "垂直加速度最大 %.1f 公尺／秒平方、離地最低 %.1f 公尺" % [pull, low])
		bt.combat.units.erase(u)
		bt.events.raid.squad.members.clear()
		u.queue_free()
		await wait(2)
