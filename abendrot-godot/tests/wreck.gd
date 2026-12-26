extends "res://tests/battle_case.gd"
# 飛機與漂浮型單位毀掉之後要合理：機身躺在地上（不是靠翼尖或起落架撐著）、零件解體散在附近、每一塊都貼著地（主人 2026-12-26：殘骸常常漂浮在路上）
# 高度直接量模型頂點和正下方地面的距離，不用 battle/wreckage.gd 自己算的範圍。
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/wreck.gd -- --norotate --battle --nocine --at=-400,-600 --grace=999 --calm --seed=3

const FLOAT := 0.15             # 最低點離地最多這麼高
const BELLY := 0.45             # 機身有兩成的頂點要低於這個高度：機腹真的靠在地上
const PLANES := {mob_tv = 4, mob_rb = 5, mob_th = 3, hornisse = 6, geier = 3, muecke = 5}      # 至少散成幾塊

## 每個頂點離正下方地面多高，由低到高排好
func _gaps(n: Node3D) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var list: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		list.append(n)
	for m: MeshInstance3D in list:
		if m.mesh == null or m.name == "Ident" or not m.is_visible_in_tree():
			continue
		for s in m.mesh.get_surface_count():
			var v: PackedVector3Array = m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for i in range(0, v.size(), maxi(1, v.size() / 400)):
				var p := m.global_transform * v[i]
				out.append(p.y - Gfx.height(p.x, p.z))
	out.sort()
	return out

func _clear() -> void:
	for u: Unit in bt.combat.units.duplicate():
		bt.combat.units.erase(u)
		u.queue_free()
	for p in bt.fx.debris._pieces:
		if is_instance_valid(p.node):
			p.node.queue_free()
	bt.fx.debris._pieces.clear()

## 陸地上附近最陡的一塊（前後左右 2.5 公尺）
func _steep() -> Vector2:
	var best := Vector2.ZERO
	var most := 0.0
	for x in range(-600, 601, 20):
		for z in range(-600, 801, 20):
			if Gfx.height(x, z) < 2.0:
				continue
			var a := Vector2(Gfx.height(x + 2.5, z) - Gfx.height(x - 2.5, z), Gfx.height(x, z + 2.5) - Gfx.height(x, z - 2.5)).length() / 5.0
			if a > most and a < 0.5:
				most = a
				best = Vector2(x, z)
	return best

func cases() -> void:
	bt._ended = true
	Supply.frozen = true
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/rest.json"))
	var miss := Array(DirAccess.get_files_at("res://assets/models")).filter(func(f: String): return f.ends_with(".res") and not table.has(f.get_basename()))
	say(miss.is_empty(), "每個模型都算過貼地範圍（tools/bake_wreck.gd）", "%d 個，缺 %s" % [table.size(), str(miss)])
	# 樹林、灘頭後面的路邊、最陡的坡各擺一次
	var spots := [Vector2(-420, 400), Vector2(-60, -560), _steep()]
	for id: String in PLANES:
		var bad := []
		var note := []
		for i in spots.size():
			_clear()
			var u: Unit = bt.spawn(id, spots[i].x, spots[i].y, i * 2.1)
			bt.combat.units.append(u)
			u.fly_height = 14.0
			u.vel = Vector3(sin(u.yaw), 0, cos(u.yaw)) * 12.0
			await wait(2)
			bt.combat.kill(u, i == 1)              # 第二次是在空中殉爆
			if i == 1:
				await wait(6)
				if bt.fx.debris._pieces.size() < PLANES[id] - 1: bad.append("在空中殉爆，零件卻沒有當場掉下來")
			await seconds(9.0)
			var g := _gaps(u)
			var belly := g[int(g.size() * 0.2)]
			if g[0] > FLOAT: bad.append("機身離地 %.2f" % g[0])
			if belly > BELLY: bad.append("機腹離地 %.2f" % belly)
			var hull := u.hull()
			var left := u.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.name != "Ident" and m.is_visible_in_tree() and not hull.meshes.has(m))
			if not left.is_empty(): bad.append("還有 %d 個零件掛在機身上" % left.size())
			var pieces: Array = bt.fx.debris._pieces
			if pieces.size() < PLANES[id]: bad.append("只散成 %d 塊" % pieces.size())
			var top := -9.0
			for p in pieces:
				var low := _gaps(p.node)[0]
				top = maxf(top, low)
				if low > FLOAT: bad.append("碎片離地 %.2f" % low)
				if not p.rest: bad.append("碎片 9 秒了還沒停")
				var far := Vector2(p.node.global_position.x - u.pos.x, p.node.global_position.z - u.pos.z).length()
				if far > 40.0: bad.append("碎片飛到 %.0f 公尺外" % far)
			note.append("坡 %.2f 機腹 %.2f、%d 塊、碎片最高 %.2f" % [Vector2(Gfx.height(u.pos.x + 2.5, u.pos.z) - Gfx.height(u.pos.x - 2.5, u.pos.z), Gfx.height(u.pos.x, u.pos.z + 2.5) - Gfx.height(u.pos.x, u.pos.z - 2.5)).length() / 5.0, belly, pieces.size(), top])
			bt.combat.wrecks.erase(u)
			u.queue_free()
		say(bad.is_empty(), "%s 墜毀後解體、躺在地上" % id, "；".join(bad if not bad.is_empty() else note))
	await _hover()
	await _support()

## 送葬者是漂浮的：毀掉後要掉到地上
func _hover() -> void:
	_clear()
	var u: Unit = bt.spawn("bestatter", -420, 400, 0.4)
	bt.combat.units.append(u)
	await seconds(1.0)
	var before := _gaps(u)[0]
	bt.combat.kill(u, false)
	await seconds(5.0)
	var after := _gaps(u)[0]
	say(before > 0.5 and after <= FLOAT, "漂浮型毀掉後掉到地上", "最低點 %.2f → %.2f 公尺" % [before, after])
	bt.combat.wrecks.erase(u)
	u.queue_free()

## 友軍支援機被擊落：不能在空中憑空消失
func _support() -> void:
	_clear()
	var flights: Array = bt.support._flights
	var cell := MapGeo.cell_of(Vector3(-300, 0, 0))
	if not bt.support.send("recon", cell.x, cell.y):
		say(false, "友軍飛機被擊落會解體掉到地上", "派不出支援機")
		return
	flights[0].node.position = Vector3(-300, Gfx.height(-300, 0) + 32.0, 0)
	flights[0].hp = 0.0
	await wait(3)
	var pieces: Array = bt.fx.debris._pieces.duplicate()
	var high := pieces.filter(func(p): return p.node.global_position.y > Gfx.height(p.node.global_position.x, p.node.global_position.z) + 20.0).size()
	await seconds(9.0)
	var low := pieces.map(func(p): return _gaps(p.node)[0] if is_instance_valid(p.node) else 9.0)
	say(flights.is_empty() and high >= 3 and low.all(func(v): return v <= FLOAT), "友軍飛機被擊落會解體掉到地上", "%d 塊，落地後最低點 %s" % [high, str(low.map(func(v): return snappedf(v, 0.01)))])
