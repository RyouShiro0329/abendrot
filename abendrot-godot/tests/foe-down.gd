extends "res://tests/battle_case.gd"
# 主人 2026-12-26：敵人毀掉或失去戰鬥能力，瞄準要馬上換下一個；殘骸被打到不要再跳數字。

var notes: Array[String] = []

## 座機旁邊擺兩台，鎖定第一台
func _pair(a_name: String, b_name: String) -> Array[Unit]:
	var me: Unit = bt.player
	for u: Unit in bt.combat.units.duplicate():        # 清場：只留接下來擺的兩台
		bt.combat.units.erase(u)
		u.queue_free()
	var out: Array[Unit] = [bt.spawn(a_name, me.pos.x, me.pos.z + 35, PI), bt.spawn(b_name, me.pos.x + 12, me.pos.z + 45, PI)]
	bt.combat.units.append_array(out)
	bt.rig.orbit = 0.0
	await wait(3)
	bt.pilot.targeting.auto = true
	bt.pilot.targeting.foe = out[0]
	bt.pilot.targeting.part_key = "hull"
	await wait(2)
	return out

func cases() -> void:
	bt._ended = true
	Supply.frozen = true
	var me: Unit = bt.player
	var tg: Targeting = bt.pilot.targeting
	bt.combat.noted.connect(func(_at: Vector3, text: String, _style: String): notes.append(text))
	for how: Array in [["殉爆", true], ["喪失戰鬥能力", false]]:
		var p := await _pair("mob_tm", "mob_tg")
		var before := tg.foe == p[0]
		bt.combat.kill(p[0], how[1])
		await wait(2)
		say(before and tg.foe == p[1], "目標%s，兩幀內就換到旁邊那一台" % how[0], str(tg.foe.data.name if tg.foe else "沒有目標"))
	# 主武器被打掉＝失去戰力
	var q := await _pair("mob_tm", "mob_tg")
	bt.combat.break_part(q[0].parts.gun, Vector3.FORWARD)
	await wait(2)
	say(not q[0].alive and tg.foe == q[1], "打掉唯一的武器（失去戰力）也馬上換", "")
	# 引擎起火等著殉爆：不用等它爆
	var waited := 0
	var switched := 0
	for i in 14:
		q = await _pair("mob_tm", "mob_tg")
		bt.combat.break_part(q[0].parts.eng, Vector3.FORWARD)
		if q[0].doomed:
			waited += 1
			await wait(2)
			switched += 1 if q[0].alive and tg.foe == q[1] else 0
	say(waited > 2 and switched == waited, "油料起火、等著殉爆的，還沒爆就先換下一台", "14 次裡 %d 次會殉爆，換了 %d 次" % [waited, switched])
	# 旋翼被打掉、正在墜落
	q = await _pair("mob_th", "mob_tg")
	bt.combat.break_part(q[0].parts.r1, Vector3.FORWARD)
	await wait(4)
	say(tg.foe == q[1], "旋翼被打掉、正在墜落的，馬上換下一台", str(tg.foe.data.name if tg.foe else "沒有目標"))
	# 還能打的不可以換掉
	q = await _pair("mob_tm", "mob_tg")
	bt.combat.break_part(q[0].parts.trk, Vector3.FORWARD)
	await seconds(0.5)
	say(q[0].alive and tg.foe == q[0], "履帶斷了但砲還能打的，繼續鎖著", "")
	# 附近沒有別的敵人：鎖定直接放掉，不留在殘骸上
	bt.combat.kill(q[1], true)
	bt.combat.kill(q[0], true)
	await wait(2)
	say(tg.foe == null, "附近沒有別的敵人時，準星不會留在殘骸上", "")
	# 殘骸被打到（先等前面那些「等著殉爆」的都爆完，免得它們的字混進來）
	await seconds(4.0)
	q = await _pair("mob_tm", "mob_tg")
	var hull := q[0].hull()
	notes.clear()
	bt.combat.hurt(hull, 200.0, 20.0, Vector3.BACK, Vector3.FORWARD, hull.center(), true, true, "主砲")
	var live := notes.size()
	bt.combat.kill(q[0], false)
	notes.clear()
	bt.combat.last_hit = {}
	for i in 12:
		bt.combat._small_label = 0.0
		var big := i % 3 == 0
		for part: Part in [hull, q[0].parts.gun]:
			bt.combat.hurt(part, 200.0 if i % 2 == 0 else 0.1, 40.0, Vector3.BACK, Vector3.FORWARD, part.center(), big, true, "主砲" if big else "旋轉機砲")
	await seconds(1.0)
	say(live == 1 and notes.is_empty() and bt.combat.last_hit.is_empty(), "活著時跳傷害數字；變成殘骸後打 24 發都不跳（主砲、機砲，打穿和沒打穿的都有）", "活著 %d 個字，殘骸 %s" % [live, str(notes)])
