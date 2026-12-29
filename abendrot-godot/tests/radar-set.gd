extends "res://tests/battle_case.gd"
# 雷達站的兩座天線（scripts/units/radar_set.gd）：平常慢慢轉、交戰時轉快；打掉發電機只剩備用電池，打掉警戒天線交戰時轉不快，打掉大天線就停。
# 大天線、警戒天線毀了是原地倒下去（battle/combat.gd 的 _slump），不能整件飛走；飛出去的那一角要落在圍牆外面，不能插在自己的牆或房子裡。
# 轉一圈會不會撞到東西，在 tools/blender/check_radar.py。
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/radar-set.gd -- --norotate --battle --nocine --nofoes --at=-400,330 --grace=999 --calm

const LOOK := 4.0                # 換了狀況以後等幾秒再量（十幾公噸的天線不會馬上變速）

func cases() -> void:
	bt._ended = true
	bt.ai.grace = 0.0
	await _speeds()
	await _slump()

func _site(x: float, yaw := 0.0) -> Unit:
	var u: Unit = bt.spawn("radarstation", x, 400.0, yaw)
	bt.combat.units.append(u)
	bt.ai.join(u, bt.ai.new_squad("雷達站測試", {}))
	return u

## 大天線現在每秒轉幾弧度
func _rate(u: Unit) -> float:
	var dish := u.get_node(u.data.antG as NodePath) as Node3D
	var turned := 0.0
	var was := dish.rotation.y
	for i in 30:
		await process_frame
		turned += angle_difference(was, dish.rotation.y)
		was = dish.rotation.y
	return turned

func _speeds() -> void:
	for c: Array in [["平常", [], false, RadarSet.IDLE], ["交戰", [], true, RadarSet.FIGHT], ["交戰、沒有發電機", ["gen"], true, RadarSet.BATTERY], ["交戰、沒有警戒天線", ["frey"], true, RadarSet.IDLE], ["沒有大天線", ["ant"], true, 0.0]]:
		var u := _site(-400.0)
		var small := u.get_node(u.data.freyG as NodePath) as Node3D
		for k: String in c[1]:
			bt.combat.break_part(u.parts[k], Vector3.UP)
		for i in roundi(LOOK * 30.0):
			bt.ai.brain(u).squad.fighting = c[2]
			await process_frame
		var now := small.rotation.y
		bt.ai.brain(u).squad.fighting = c[2]
		var rate: float = await _rate(u)
		say(absf(rate - float(c[3])) < 0.03, "%s：大天線的轉速" % c[0], "每秒 %.2f 弧度，應該是 %.2f" % [rate, c[3]])
		var sweeps := absf(small.rotation.y - now) > 0.001
		say(sweeps == (not c[1].has("gen") and not c[1].has("frey")), "%s：警戒天線%s" % [c[0], "在掃" if sweeps else "停著"], "")
		bt.combat.units.erase(u)
		u.queue_free()
		await wait(2)

func _slump() -> void:
	var bad := []
	var near := INF
	for k in 12:                             # 天線停在十二個方向，各打掉一次
		var u := _site(-400.0, k * 0.7)
		await wait(3)
		(u.get_node(u.data.antG as NodePath) as Node3D).rotation.y = TAU * k / 12.0
		var chip: MeshInstance3D = (u.parts.ant as Part).meshes.filter(func(m: MeshInstance3D) -> bool: return m.get_meta("bit", "") == "chip")[0]
		for key: String in ["ant", "frey"]:
			bt.combat.break_part(u.parts[key], Vector3.UP)
		await seconds(4.0)
		for key: String in ["ant", "frey"]:
			var p: Part = u.parts[key]
			var how: Array = p.info.slump
			var node := u.get_node(how[0] as NodePath) as Node3D
			if absf(node.rotation_degrees.x - float(how[1])) > 0.1:
				bad.append("%s 沒倒到底：%.0f 度" % [p.label, node.rotation_degrees.x])
			for m in p.meshes:
				if m == chip:
					continue
				if not (is_instance_valid(m) and m.is_visible_in_tree() and u.is_ancestor_of(m)):
					bad.append("%s 不見了" % p.label)
				elif not m.find_children("*", "StaticBody3D", true, false).is_empty():
					bad.append("%s 燒掉了還擋砲彈" % p.label)
		if not is_instance_valid(chip) or u.is_ancestor_of(chip):
			bad.append("第 %d 個方向，那一角沒飛出去" % k)
		else:
			var to_site := Transform3D(Basis(Vector3.UP, u.yaw), u.pos).affine_inverse()
			var box := to_site * chip.global_transform * chip.mesh.get_aabb()
			var mid := box.get_center()
			for w: Array in u.data.walls:
				var gap: float = Vector2(mid.x - w[1], mid.z - w[2]).length() - w[3] if w.size() == 4 else Vector2(mid.x, mid.z).distance_to(Vector2(clampf(mid.x, w[1], w[3]), clampf(mid.z, w[2], w[4])))
				near = minf(near, gap)
				if gap < 1.0:
					bad.append("第 %d 個方向，那一角落在離牆 %.1f 公尺的地方" % [k, gap])
		bt.combat.units.erase(u)
		u.queue_free()
		await wait(2)
	say(bad.is_empty(), "天線毀了倒在原地，飛出去的一角落在牆外", "最近離牆 %.1f 公尺　%s" % [near, "；".join(bad)])
