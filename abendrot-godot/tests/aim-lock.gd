extends "res://tests/battle_case.gd"
# 鎖定射擊準不準（2026-12-25 主人發現：鎖定、圈很小，摩托車卻一直打不到）：
# 一、每種敵方單位，從四周 24 個方向瞄車體的瞄準點，射線都要打得到那台（不會瞄在天線旁邊的空隙）；
# 二、實際開火：目標照常行動，數每一發的下場。被樹籬、房屋擋住的不算，剩下的命中率要夠高。
# 　　固定工事也打：托布魯克機槍坑有大半在地面以下，原本瞄在坑底，一發都打不中。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves（位置要空曠）。--part=moto 只打摩托車、--part=rest 打其他的（兩場同時跑，比較快）。

## 車體本身就是鏤空的，正中央那條線有些方向一定會從空隙穿過（實際開火有散布，打得中，見下面的開火檢查）
const LATTICE := {"emp_fmg": 17}

func cases() -> void:
	bt._ended = true                       # 只留一台目標，不要被當成作戰目標全部完成
	if DevArgs.text("part") != "moto":
		await _points()
	var pick := {}
	for id in ["kw", "ir", "th", "tbmg", "fmg"]:
		pick[id] = nearest(id)
	for u: Unit in bt.combat.units.duplicate():
		bt.combat.units.erase(u)
	# 最後一個數字是打幾回合，每回合重新擺好、打 15 秒，全部合起來算。回合數照起伏大小訂（2026-12-26 線上版與新版各 10 組種子實測，兩版相同）：
	# 目標會走位，單獨一回合差很多：摩托車機砲平均 87%（±5%）、主砲平均 95% 但一回合只有 10 發、直升機平均 69%（±4.5%）。
	# 不能改成一回合打很久：直升機剛出現時還在起步，飛起來之後命中率本來就低約一成，量到的不是同一件事。標準不要為了過關調低。
	if DevArgs.text("part") != "rest":
		await _shoot(pick.kw, "摩托車", "gat", 30.0, 0.85, 20)
		await _shoot(pick.kw, "摩托車", "can", 30.0, 0.85, 12)
	if DevArgs.text("part") == "moto":
		return
	await _shoot(pick.ir, "水陸車", "gat", 30.0, 0.88)
	await _shoot(pick.th, "直升機", "gat", 45.0, 0.6, 6)
	await _shoot(pick.tbmg, "托布魯克機槍坑", "gat", 35.0, 0.5)
	await _shoot(pick.fmg, "野戰機槍", "gat", 35.0, 0.7)

func _points() -> void:
	var bad := []
	var n := 0
	var space: PhysicsDirectSpaceState3D = bt.player.get_world_3d().direct_space_state
	for e: Dictionary in UnitCatalog.all():
		var u := UnitCatalog.make(int(e.id))
		bt.view.world.add_child(u)
		await wait(1)
		if not u.is_player and u.hull() and not u.hull().meshes.is_empty():
			n += 1
			var at := u.hull().aim_point()
			var hit := 0
			for k in 24:
				var a := k * TAU / 24.0
				var from := at + Vector3(sin(a) * 60.0, -35.0 if u.data.get("air", false) else 1.0, cos(a) * 60.0)
				var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, at + (at - from).normalized() * 8.0, Gfx.HIT_UNIT, bt.player.hit_rids))
				hit += int(not r.is_empty())
			if hit < int(LATTICE.get(str(e.file), 22)):
				bad.append("%s %d/24" % [e.file, hit])
		u.free()
	say(n > 50 and bad.is_empty(), "瞄準點從四周都打得到", "%d 種單位%s" % [n, "" if bad.is_empty() else "，打不到的：" + "、".join(bad)])

## 鎖定 u 用 gun（can 主砲、gat 機砲）打 rounds 回合、每回合 15 秒，命中率（扣掉被擋住的）要到 want
func _shoot(u: Unit, label: String, gun: String, far: float, want: float, rounds := 1) -> void:
	var what := "鎖定%s用%s打得中" % [label, "主砲" if gun == "can" else "機砲"]
	if u == null:
		say(false, what, "這個戰區找不到")
		return
	var me: Unit = bt.player
	var b: Object = bt.ai.brain(u)
	bt.combat.units.append(u)
	var live := []
	var hits := 0
	var miss := 0
	var blocked := 0
	for i in rounds * 18 * 30:
		var t := i % (18 * 30)
		if t == 0:                         # 每回合開始：擺回原來的距離，從停著開始動
			u.place(me.pos.x + sin(bt.rig.orbit) * far, me.pos.z + cos(bt.rig.orbit) * far, 1.0)
			u.vel = Vector3.ZERO
			if u.data.get("air", false):
				b.mem.clear()
		for k in me.parts:
			(me.parts[k] as Part).hp = 1e6
		for k in u.parts:
			(u.parts[k] as Part).hp = 1e6
		b.squad.fighting = true
		b.squad.calm = 0.0
		bt.pilot.targeting.foe = u
		bt.pilot.targeting.part_key = "hull"
		bt.pilot.targeting._manual = true      # 不讓它自動改瞄射口：這裡要的是固定瞄車體
		for s in bt.pilot.slots:
			s.want = 1.0 if s.kind == gun and t < 15 * 30 else 0.0
			if s.kind == "gat":
				s.ammo = 1500
			elif s.kind == "can":             # 打很多回合，彈藥不能見底
				s.shells[bt.pilot.shell] = 60
				s.ammo = 60
		await process_frame
		for s in bt.shots._shots:
			if s.by == me and not live.has(s):
				live.append(s)
		for s in live.duplicate():
			if bt.shots._shots.has(s):
				continue
			live.erase(s)                  # 這一發結束了：照它最後一步再打一次射線，看停在什麼東西上
			var r := me.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(s.p, s.p + s.d * s.speed / 30.0, Gfx.HIT_UNIT | Gfx.HIT_PROP, me.hit_rids))
			if r.is_empty():
				miss += 1
			elif (r.collider as Object).has_meta("part"):
				hits += 1
			else:
				blocked += 1
	bt.combat.units.erase(u)
	var rate := float(hits) / maxf(1.0, hits + miss)
	say(hits + miss >= (6 if gun == "can" else 60) * rounds and rate >= want, what, "%d 發中 %d 發（%d%%，要 %d%%），另有 %d 發被擋住" % [hits + miss, hits, roundi(rate * 100.0), roundi(want * 100.0), blocked])
	u.place(me.pos.x + 400.0, me.pos.z, 0.0)
