extends "res://tests/battle_case.gd"
# 準星的「被擋住」提示對不對（主人 2026-12-25 同意加）：把座機擺在很多位置、鎖定附近的敵人，
# 記下提示說打得到還是被擋住，再從同一個砲口打一發完全沒有散布的砲彈，看它實際停在哪裡，兩邊要一致。
# 另外：被擋住與打得到的情況都要出現夠多次（不然等於沒測到），擋住的位置要在砲口和目標之間。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。

func cases() -> void:
	bt._ended = true
	var me: Unit = bt.player
	var pilot: PlayerControl = bt.pilot
	var foes: Array = bt.combat.units.duplicate().filter(func(u: Unit): return not str(u.data.get("eid", "m_")).begins_with("m_"))         # 接管火砲與工事：停著不動，前置量是零
	var same := 0
	var wrong := []
	var blocked := 0
	var bad_spot := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(DevArgs.number("seed", 11))
	for i in 120:
		var u: Unit = foes[rng.randi_range(0, foes.size() - 1)]
		var a := rng.randf() * TAU
		var d := rng.randf_range(20.0, 60.0)
		me.place(u.pos.x + sin(a) * d, u.pos.z + cos(a) * d, a + PI)
		me.aim_yaw = a + PI
		me.vel = Vector3.ZERO
		for k in 24:                       # 砲塔轉過去、提示穩定下來
			for q in me.parts:
				(me.parts[q] as Part).hp = 1e6
			pilot.targeting.foe = u
			pilot.targeting.part_key = "hull"
			pilot.targeting._manual = true      # 不讓它自動改瞄射口：這裡要的是固定瞄車體
			await process_frame
		if not u.alive or pilot.aim_now.distance_to(u.hull().aim_point()) > 0.05:
			continue                       # 目標在動：前置量會變，這裡只比停著的
		var hint := pilot.blocked_at
		var use := pilot.slot_in_use()
		var from := use.muzzle.global_position
		bt.shots.fire(me, from, pilot.aim_now, 0.0, pilot.muzzle_speed(), 0.0, 0.0, false, 0.0, Arsenal.SHELL_LIFE)
		var s: Object = bt.shots._shots.back()
		var space := me.get_world_3d().direct_space_state
		var guard := 0
		while bt.shots._shots.has(s) and guard < 120:
			await process_frame
			guard += 1
		var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(s.p, s.p + s.d * s.speed / 30.0, Gfx.HIT_UNIT | Gfx.HIT_PROP, me.hit_rids))
		var stop: Vector3 = s.p if r.is_empty() else r.position
		var reached: bool = not r.is_empty() and (r.collider as Object).has_meta("part") and ((r.collider as Object).get_meta("part") as Part).unit.alive
		if from.distance_to(stop) > from.distance_to(pilot.aim_now) - LineOfFire.NEAR:
			reached = true                 # 飛到瞄準點了（從目標的空隙穿過去才撞到後面的東西）：不是被擋住
		blocked += int(hint.is_finite())
		if hint.is_finite() and from.distance_to(hint) > from.distance_to(pilot.aim_now) + 0.5:
			bad_spot += 1
		if hint.is_finite() != reached:
			same += 1
		else:
			wrong.append("%s 距 %.0f 提示%s、砲彈停在目標前 %.1f 公尺" % [u.data.get("name", ""), d, "被擋住" if hint.is_finite() else "打得到", from.distance_to(pilot.aim_now) - from.distance_to(stop)])
	var n := same + wrong.size()
	say(n >= 70 and blocked >= 15 and n - blocked >= 15, "兩種情況都測到", "%d 組，其中 %d 組被擋住" % [n, blocked])
	say(wrong.size() <= n * 0.05, "「被擋住」提示和實際彈著一致", "%d 組裡 %d 組一致%s" % [n, same, "" if wrong.is_empty() else "，不一致：" + "、".join(wrong.slice(0, 8))])
	say(bad_spot == 0, "叉畫在砲口和目標之間", "%d 組在目標後面" % bad_spot)
