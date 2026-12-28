extends "res://tests/battle_case.gd"
# 大型建築被打垮（fx/collapse.gd、fx/masonry.gd）：不會瞬間消失，從被打中的那一面垮到另一面，留下擋得住人、擋得住砲彈的瓦礫。
# 主人 2026-12-28：「煙幕跟建築倒塌都修」（以前教堂、風車整棟瞬間不見）。
# --part=church｜windmill｜ammo_bunker

func cases() -> void:
	bt._ended = true
	bt.ai.set_process(false)
	for u: Unit in bt.combat.units.duplicate():
		bt.combat.units.erase(u)
		u.queue_free()
	var kind := DevArgs.text("part")
	var list := []
	for i in bt.map.props.size():
		var n: Node3D = bt.map.props[i]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh.resource_path.get_file().begins_with(kind) and float(bt.map.prop_info[i].get("hp", 0)) > 0.0:
			list.append(i)
	say(not list.is_empty(), "地圖上有打得垮的 %s" % kind, "%d 座" % list.size())
	if not list.is_empty():
		await _fall(kind, list[0])

## 建築旁邊這一點 7 公尺內有幾個別的東西
func _crowd(p: Dictionary, off: Vector3) -> int:
	var n := 0
	for k in bt.map.props_near(p.x + off.x, p.z + off.z):
		var q: Dictionary = bt.map.prop_info[k]
		if bt.map.props[k] != null and q != p and Vector2(q.x - p.x - off.x, q.z - p.z - off.z).length() < 7.0:
			n += 1
	return n

func _high(r: Object) -> float:
	var top := -99.0
	for p: Object in r.pieces:
		if p.mi.visible:
			top = maxf(top, p.pos.y + bt.fx.ruins._reach(r, p))
	return top

func _fall(kind: String, i: int) -> void:
	var p: Dictionary = bt.map.prop_info[i]
	var n: MeshInstance3D = bt.map.props[i]
	var me: Unit = bt.player
	var box: AABB = n.mesh.get_aabb()
	var ground := Gfx.height(p.x, p.z)
	var tall := box.end.y
	var side: Vector3 = n.global_transform.basis.x.normalized()      # 站在側面，貼著牆（最容易被砸到、被困住的地方）
	var near: float = maxf(absf(box.position.x), absf(box.end.x)) + 3.2
	if _crowd(p, side * (near + 5.0)) > _crowd(p, -side * (near + 5.0)):      # 兩側挑比較空的，等一下要退得開
		side = -side
	me.place(p.x + side.x * near, p.z + side.z * near, atan2(-side.x, -side.z))
	await wait(20)
	var stood := me.pos
	Sound.i.played.clear()
	Game.settings["brk"] = "pd_9"                      # 部位破壞換成別的聲音，建築照樣是石頭滾落
	var t0 := Time.get_ticks_usec()
	bt.combat.hit_prop(i, Vector3(p.x, ground + 1.0, p.z) + side * near, 9000.0, true, false, -side)
	var cost := (Time.get_ticks_usec() - t0) / 1000.0
	Game.settings.erase("brk")
	say(bt.fx.ruins.busy() == 1 and Sound.i.played.has("pd_6") and not Sound.i.played.has("pd_9"), "%s 開始垮，聲音是石頭滾落" % kind, "聲音 %s、當下計算 %.1f 毫秒" % [Sound.i.played.keys(), cost])
	if bt.fx.ruins.busy() == 0:
		return
	var r: Object = bt.fx.ruins._ruins[0]
	var pieces: int = r.pieces.size()
	var here: PackedFloat32Array = []                  # 開始往下掉的時間：靠近彈著的一半、另一半
	var first := {}
	var early := 0.0
	var inside := 0
	var worst := 0.0
	var time := 0.0
	var still := -1.0
	while time < 9.5 and still < 0.0:
		var t := Time.get_ticks_usec()
		await process_frame
		worst = maxf(worst, (Time.get_ticks_usec() - t) / 1000.0)
		time += 1.0 / 30.0
		if early == 0.0 and time >= 0.5:
			early = _high(r) - ground
		for q: Object in r.pieces:
			if not first.has(q) and q.home.y - q.pos.y > 0.25:
				first[q] = time
			if q.mi.visible and q.down == false and q.loose and Vector2(q.pos.x - me.pos.x, q.pos.z - me.pos.z).length() < 1.6 and q.pos.y < me.pos.y + 4.0:
				inside += 1
		if r.full != null:
			still = time
	var sum := [0.0, 0.0]
	var many := [0, 0]
	for q: Object in first:
		if q.b.stem:
			continue
		var k := 0 if (q.home - Vector3(p.x, 0, p.z)).dot(side) > 0.0 else 1
		sum[k] += first[q]
		many[k] += 1
	say(early > tall * 0.7, "%s 不是瞬間消失" % kind, "0.5 秒後還有 %.1f 公尺高（原本 %.1f），共 %d 塊" % [early, tall, pieces])
	if many[0] > 3 and many[1] > 3:
		say(sum[1] / many[1] - sum[0] / many[0] > 0.2, "%s 從被打中的那一面先垮" % kind, "這一面平均 %.2f 秒、另一面 %.2f 秒" % [sum[0] / many[0], sum[1] / many[1]])
	say(still > 1.5 and still < 7.0, "%s 垮完會停下來" % kind, "%.1f 秒" % still)
	var high := -99.0
	for q: Object in r.pieces:
		if q.mi.visible:
			for v: Vector3 in q.b.arrays[0]:
				var at: Vector3 = q.mi.global_transform * v
				high = maxf(high, at.y - Gfx.height(at.x, at.z))
	var hover := 0.0
	var out := 0.0
	var left := 0
	var back: Transform3D = r.xf.affine_inverse()
	for q: Object in r.pieces:
		if q.gone:
			continue
		left += 1
		hover = maxf(hover, q.pos.y - bt.fx.ruins._reach(r, q) - bt.fx.ruins._floor(r, q.pos))
		var at: Vector3 = back * q.pos
		out = maxf(out, maxf(maxf(r.box.position.x - at.x, at.x - r.box.end.x), maxf(r.box.position.z - at.z, at.z - r.box.end.z)))
	if DevArgs.has("tops"):                            # 開發用：列出最高的幾塊
		var list := []
		for q: Object in r.pieces:
			var top := -99.0
			for v: Vector3 in q.b.arrays[0]:
				var at: Vector3 = q.mi.global_transform * v
				top = maxf(top, at.y - Gfx.height(at.x, at.z))
			if q.mi.visible:
				list.append([snappedf(top, 0.01), q.b.at, q.b.half, q.b.tone.to_html(false), "落地" if q.down else "沒動", snappedf(q.pos.y - q.home.y, 0.01), q.turn.y])
		list.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		for x: Array in list.slice(0, 6):
			print("　", x)
	say(high < tall * 0.62 and high > 0.8 and left > pieces / 3, "%s 留下一堆瓦礫" % kind, "%d 塊留著、最高 %.2f 公尺（原本 %.2f）" % [left, high, tall])
	say(hover < 0.3 and out < 1.5, "%s 的瓦礫沒有懸空、沒有散到外面" % kind, "最多離底下 %.2f 公尺、最多出去 %.1f 公尺" % [hover, out])
	say(inside == 0 and me.pos.distance_to(stood) < 1.0, "%s 垮的時候貼著牆的座機沒被砸進去、沒被推開" % kind, "穿過座機 %d 次、移動 %.2f 公尺" % [inside, me.pos.distance_to(stood)])
	await _blocks(kind, r, side, near)
	await _tidy(kind, r, i)

## 瓦礫擋人、擋砲彈；貼著它的座機走得開
func _blocks(kind: String, r: Object, side: Vector3, near: float) -> void:
	var me: Unit = bt.player
	var c: Vector3 = r.xf * r.box.get_center()
	bt.map.ensure_bodies(c.x, c.z, 999)
	await wait(4)
	var y := Gfx.height(c.x, c.z) + 0.5
	var hits := 0
	for k in 5:
		var start: Vector3 = Vector3(c.x, y, c.z) + side * (near + 4.0) + r.xf.basis.z.normalized() * (k - 2) * 1.2
		var q := PhysicsRayQueryParameters3D.create(start, start - side * (near + 4.0) * 2.0, Gfx.HIT_PROP)
		var h: Dictionary = bt.fx.get_world_3d().direct_space_state.intersect_ray(q)
		if h and int(h.collider.get_meta("prop", -1)) == r.prop:
			hits += 1
	say(hits >= 4, "%s 的瓦礫擋得住砲彈" % kind, "5 發平射擋住 %d 發" % hits)
	var closest := 99.0
	for k in 60:                                      # 往瓦礫堆走兩秒
		me.vel = -side * 5.0
		me.pos += me.vel / 30.0
		Mover.block(me, 2.6, bt.map, [], 1.0 / 30.0)
		var at: Vector3 = r.xf.affine_inverse() * me.pos
		closest = minf(closest, maxf(maxf(r.box.position.x - at.x, at.x - r.box.end.x), maxf(r.box.position.z - at.z, at.z - r.box.end.z)))
	var from := me.pos
	for k in 45:                                      # 再退開
		me.vel = side * 5.0
		me.pos += me.vel / 30.0
		Mover.block(me, 2.6, bt.map, [], 1.0 / 30.0)
	me.vel = Vector3.ZERO
	say(closest > 1.5 and me.pos.distance_to(from) > 6.0, "%s 的瓦礫擋得住座機，也走得開" % kind, "最近到牆外 %.1f 公尺、退開 %.1f 公尺" % [closest, me.pos.distance_to(from)])

## 鏡頭轉開以後，整堆併成一件，散件都收掉
func _tidy(kind: String, r: Object, i: int) -> void:
	var me: Unit = bt.player
	me.place(me.pos.x + 200.0 if me.pos.x < 0.0 else me.pos.x - 200.0, me.pos.z, 0.0)
	await wait(70)
	var kept := 0
	for c in bt.fx.ruins.get_children():
		if c is MeshInstance3D:
			kept += 1
	var twin := (r.mound as Node).get_node("Ident") as MeshInstance3D
	say(bt.fx.ruins.busy() == 0 and kept == 1 and twin.mesh == r.mound.mesh and bt.map.props[r.prop] == r.mound and bt.map.props[i] == null, "%s 的瓦礫最後只剩一件" % kind, "剩 %d 件、%d 面" % [kept, r.mound.mesh.surface_get_array_len(0) / 3])
