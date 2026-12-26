extends "res://tests/battle_case.gd"
# 鎖定砲廓時準星要停得住（主人 2026-12-26：站在海岸砲正前方，自動瞄準一直瘋狂切換）：
# 站在每種砲廓的正面，近到遠、正中與偏到射口邊緣都站一次，邊打邊量 8 秒內自動換了幾次部位、瞄準點跳了幾次。
# 第 158 版海岸砲 16 公尺偏 0.6 弧度：每 0.25 秒就在砲身與砲架之間換一次。
# 砲本身會轉、會後座，瞄準點跟著砲走是對的；所以跳動是量「瞄準點相對那個部位」換了位置。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。--part=m272 只測這幾種（分組同時跑）。

const IDS := ["m272", "c677", "h669", "r667"]
const SPOTS := [[9.0, -0.9], [9.0, -0.6], [12.0, 0.0], [16.0, -0.9], [16.0, 0.6], [20.0, -0.9], [26.0, 0.3], [35.0, 0.0]]      # 站多遠、偏幾弧度
const WATCH := 8.0

func cases() -> void:
	bt._ended = true
	var me: Unit = bt.player
	var tg: Targeting = bt.pilot.targeting
	for id: String in IDS:
		if DevArgs.text("part") != "" and not DevArgs.text("part").split(",").has(id):
			continue
		var u := nearest(id)
		bt.ai.brain(u).squad.fighting = true
		var line := []
		var worst := 0
		for s: Array in SPOTS:
			var root_t := (u.get_node(u.data.root) as Node3D).global_transform
			var f := root_t.basis.z
			var a := atan2(f.x, f.z) + float(s[1])
			me.place(u.pos.x + sin(a) * float(s[0]), u.pos.z + cos(a) * float(s[0]), a + PI)
			tg._lock(u)
			await seconds(1.0)
			var keys := {}
			var swaps := 0
			var hops := 0
			var was := tg.part_key
			var spot := tg._spot
			var t := 0.0
			while t < WATCH:
				for v: Unit in [me, u]:              # 兩邊都打不壞，才量得滿
					for k in v.parts:
						(v.parts[k] as Part).hp = (v.parts[k] as Part).max_hp
				for q in bt.pilot.slots:
					q.want = 1.0
				await process_frame
				t += 1.0 / 30.0
				bt.ai.report_time = bt.ai.now()          # 海岸砲要有人回報座標才會打
				bt.ai.report_pos = me.pos
				if not u.alive:
					break
				keys[tg.part_key] = int(keys.get(tg.part_key, 0)) + 1
				if tg.foe != u:
					swaps += 1
					tg._lock(u)
				elif tg.part_key != was:
					swaps += 1
				elif tg._spot.is_finite() and spot.is_finite() and tg._spot.distance_to(spot) > 0.15:
					hops += 1
				was = tg.part_key
				spot = tg._spot
			worst = maxi(worst, swaps + hops)
			line.append("%d公尺%+.1f：換 %d 跳 %d" % [s[0], s[1], swaps, hops])
		say(worst <= 5, "%s 準星停得住（最多 %d 次）" % [u.data.name, worst], "　".join(line))
