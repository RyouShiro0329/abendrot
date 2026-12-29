extends "res://tests/battle_case.gd"
# 大型建築被打垮（fx/collapse.gd、fx/masonry.gd）：不會瞬間消失，從被打中的那一面垮到另一面，留下擋得住人、擋得住砲彈的瓦礫。
# 主人 2026-12-28：「煙幕跟建築倒塌都修」（以前教堂、風車整棟瞬間不見）。
# 碉堡、指揮所也一樣（主人 2026-12-29：「碉堡被破壞的時候也能像教堂那些的一樣整個壞掉　指揮所那些也是」）；只打掉砲、觀測鏡的不會垮，站著繼續擋路，再轟才垮。
# 裝著油料、彈藥的（油庫、導彈井、野戰彈藥掩體）不是垮，是一處接一處炸開（主人 2026-12-29：「存放會爆炸的例如油庫就是整個炸掉」）：每一處都要有爆炸聲、碎塊真的飛出去。
# --part=church｜windmill｜ammo_bunker，或單位檔名（可以好幾個，用逗號隔開）：emp_c677,emp_mgb…

func cases() -> void:
	bt._ended = true
	bt.ai.set_process(false)
	for u: Unit in bt.combat.units.duplicate():
		bt.combat.units.erase(u)
		u.queue_free()
	var kind := DevArgs.text("part")
	if Bunkers.PLANS.has(kind.get_slice(",", 0)):
		for k in kind.split(","):
			await _bunker(k)
		return
	var list := []
	for i in bt.map.props.size():
		var n: Node3D = bt.map.props[i]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh.resource_path.get_file().begins_with(kind) and float(bt.map.prop_info[i].get("hp", 0)) > 0.0:
			list.append(i)
	say(not list.is_empty(), "地圖上有打得垮的 %s" % kind, "%d 座" % list.size())
	if list.is_empty():
		return
	var twice: Array = bt.map.props.filter(func(q: Node3D) -> bool: return q is MeshInstance3D and (q.find_children("Ident", "MeshInstance3D", true, false).size() != 1 or q.get_node("Ident").layers != Gfx.LAYER_IDENT))
	say(twice.is_empty(), "場景物件的顏色、編號兩個畫面各只畫一次", "%d 個物件，%d 個多畫" % [bt.map.props.size(), twice.size()])
	var i: int = list[0]
	var p: Dictionary = bt.map.prop_info[i]
	var n: MeshInstance3D = bt.map.props[i]
	var hit := func(at: Vector3, dir: Vector3) -> void: bt.combat.hit_prop(i, at, 9000.0, true, false, dir)
	var r := await _fall(kind, n.mesh.get_aabb(), n.global_transform, hit)
	if r:
		await _tidy(kind, r)
		say(bt.map.props[i] == null and p.hp <= 0.0, "%s 從地圖物件裡拿掉了" % kind, "")

## 碉堡、指揮所：先打掉武器與器材（失去戰力），要還站著；再轟主體，整座垮掉
func _bunker(kind: String) -> void:
	var u: Unit = bt.spawn(kind, -400.0, 400.0, 2.0)
	bt._dig([u])
	bt.combat.units.append(u)
	await wait(4)
	var how := Bunkers.plan(u)
	var to := Transform3D(Basis(Vector3.UP, u.yaw), u.pos)
	var box := AABB()
	for mi in Bunkers.meshes(u):
		if Bunkers.role(mi, how) == "cut":
			var b := to.affine_inverse() * mi.global_transform * mi.mesh.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
	if u.parts.has("comp"):                    # 固定在室內的計算機：燒黑留在原地，不能穿過屋頂飛出去
		var comp: Part = u.parts.comp
		var was := comp.center()
		bt.combat.break_part(comp, Vector3.UP)
		await wait(40)
		say(not comp.alive and comp.meshes.all(func(m: MeshInstance3D) -> bool: return m.is_visible_in_tree() and u.is_ancestor_of(m)) and comp.center().distance_to(was) < 0.1, "%s 的計算機打掉後留在室內" % kind, "")
	bt.combat.kill(u, false)
	await wait(40)
	say(not u.alive and bt.fx.ruins.busy() == 0 and Bunkers.stands(u) and u.hull().meshes.all(func(m: MeshInstance3D) -> bool: return m.is_visible_in_tree()), "%s 只是失去戰力時還站著" % kind, "")
	var hull := u.hull()
	hull.hp = 200.0
	var hit := func(at: Vector3, dir: Vector3) -> void: bt.combat.hurt(hull, 999.0, 900.0, -dir, dir, at, true, true, "測試", true)
	var r := await _fall(kind, box, to, hit)
	if r == null:
		return
	_no_holes(kind, u, r)
	await _smoke(kind, u, r)
	await _tidy(kind, r)
	var left := []
	for mi in Bunkers.meshes(u):
		if Bunkers.role(mi, how) != "out":
			left.append(mi.name)
	say(left.is_empty() and not Bunkers.stands(u), "%s 原本的模型都收掉了，只留外面的東西" % kind, "、".join(left))
	bt.combat.wrecks.erase(u)
	u.queue_free()
	bt.map.take_prop(r.prop).queue_free()
	await wait(2)

## 地面被剪開的地方（坑、室內地板），垮了以後底下還是有東西：不會看到洞
func _no_holes(kind: String, u: Unit, r: Object) -> void:
	var solid: TriangleMesh = r.rubble.full.generate_triangle_mesh()
	var back: Transform3D = r.mound.global_transform.affine_inverse()
	var many := 0
	var bad := []
	for x in range(-30, 31):
		for z in range(-40, 31):
			var at: Vector3 = r.xf * Vector3(x * 0.37, 0, z * 0.37)
			if not Pits.open(at.x, at.z):
				continue
			many += 1
			if solid.intersect_ray(back * (at + Vector3.UP * 9.0), Vector3.DOWN).is_empty():
				bad.append(Vector2(x, z) * 0.37)
	say(bad.size() <= many / 50, "%s 垮了以後看不到地上的洞" % kind, "量 %d 點，%d 點底下是空的 %s" % [many, bad.size(), str(bad.slice(0, 6)) if not bad.is_empty() else ""])

var _old := []                   # 前幾棟留下來的瓦礫

## 殘骸悶燒的煙和火要從瓦礫裡冒出來：以前停在原本屋子的高度，垮成一堆以後就懸在半空。瓦礫多高看真正的頂點，不看外框（斜躺的長木料，外框的角比木料高 2 公尺）
func _smoke(kind: String, u: Unit, r: Object) -> void:
	var at: Vector3 = bt.combat.ember(u)
	var ground := Gfx.height(at.x, at.z)
	var top := ground
	for p: Object in r.pieces:
		if p.gone or Vector2(p.pos.x - at.x, p.pos.z - at.z).length() > 8.0:
			continue
		var xf: Transform3D = p.mi.global_transform
		for v: Vector3 in p.mi.mesh.get_faces():
			var q := xf * v
			if Vector2(q.x - at.x, q.z - at.z).length() < 2.2:
				top = maxf(top, q.y)
	say(at.y - top < 0.2 and at.y >= ground, "%s 悶燒的煙從瓦礫裡冒出來，不會懸在半空" % kind, "煙離地 %.1f 公尺，那裡的瓦礫高 %.1f 公尺" % [at.y - ground, top - ground])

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

## box＝這棟的外框（自己的座標、公尺），xf＝擺在哪；hit＝怎麼打垮它。回傳瓦礫的資料，沒垮回傳 null
func _fall(kind: String, box: AABB, xf: Transform3D, hit: Callable) -> Object:
	var p := {"x": xf.origin.x, "z": xf.origin.z}
	var me: Unit = bt.player
	var ground := Gfx.height(p.x, p.z)
	var tall := box.end.y
	var side: Vector3 = xf.basis.x.normalized()      # 站在側面，貼著牆（最容易被砸到、被困住的地方）
	var near: float = maxf(absf(box.position.x), absf(box.end.x)) + 3.2
	if _crowd(p, side * (near + 5.0)) > _crowd(p, -side * (near + 5.0)):      # 兩側挑比較空的，等一下要退得開
		side = -side
	me.place(p.x + side.x * near, p.z + side.z * near, atan2(-side.x, -side.z))
	await wait(20)
	var stood := me.pos
	Sound.i.played.clear()
	var t0 := Time.get_ticks_usec()
	hit.call(Vector3(p.x, ground + 1.0, p.z) + side * near, -side)
	var cost := (Time.get_ticks_usec() - t0) / 1000.0
	var r: Object = bt.fx.ruins._ruins[0] if bt.fx.ruins.busy() > 0 else null
	var blown: bool = r != null and r.blast > 0.0
	say(bt.fx.ruins.busy() == 1 and (blown or Sound.i.played.has("pd_6")), "%s 開始%s" % [kind, "炸" if blown else "垮，聲音是石頭滾落"], "聲音 %s、當下計算 %.1f 毫秒" % [Sound.i.played.keys(), cost])
	if r == null:
		return null
	var places: int = r.charges.size()
	var bang := 0                              # 連環爆炸響了幾聲
	var fly := 0.0                             # 碎塊最遠飛出原本的範圍多少
	if r.cap > 0.0:
		tall = r.tall                              # 碉堡：不含屋頂上的天線塔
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
		if DevArgs.has("tops") and time > 5.0 and fmod(time, 0.5) < 1.0 / 30.0:
			for q: Object in r.pieces:
				if not q.still:
					print("　%.1f 秒還在動 " % time, q.b.at.snappedf(0.1), " 半徑 ", q.size.snappedf(0.1), " 速度 %.2f 高 %.2f 目標 %.2f 落地 %s 差角 %.2f 整件 %s 掛 %s" % [q.vel.length(), q.pos.y - ground, bt.fx.ruins._rest(r, q) - ground, q.down, (q.turn as Basis).get_rotation_quaternion().angle_to((q.lie as Basis).get_rotation_quaternion()), q.b.whole, q.b.limb])
		if blown and time < 1.2:
			bang = 0
			for x: String in Sound.i.played:
				bang += int(Sound.i.played[x]) if x.begins_with("xboom") else 0
		if blown:
			for q: Object in r.pieces:
				if not q.gone:
					var at: Vector3 = r.xf.affine_inverse() * q.pos
					fly = maxf(fly, maxf(maxf(r.box.position.x - at.x, at.x - r.box.end.x), maxf(r.box.position.z - at.z, at.z - r.box.end.z)))
		if early == 0.0 and time >= 0.5:
			early = _high(r) - ground
		for q: Object in r.pieces:
			if not first.has(q) and not q.b.whole and q.home.y - q.pos.y > 0.25:
				first[q] = time
			if q.mi.visible and q.down == false and q.loose and Vector2(q.pos.x - me.pos.x, q.pos.z - me.pos.z).length() < 1.6 and q.pos.y < me.pos.y + 4.0:
				inside += 1
		if r.rubble.done:
			still = time
	var sum := [0.0, 0.0]
	var many := [0, 0]
	for q: Object in first:
		if q.stem:
			continue
		var k := 0 if (q.home - Vector3(p.x, 0, p.z)).dot(side) > 0.0 else 1
		sum[k] += first[q]
		many[k] += 1
	say(early > tall * 0.7, "%s 不是瞬間消失" % kind, "0.5 秒後還有 %.1f 公尺高（原本 %.1f），共 %d 塊" % [early, tall, pieces])
	if blown:
		say(bang == places and fly > 4.0, "%s 一處接一處炸開，碎塊飛出去" % kind, "%d 處、響 %d 聲，碎塊最遠飛到牆外 %.1f 公尺" % [places, bang, fly])
	elif many[0] > 3 and many[1] > 3:
		say(sum[1] / many[1] - sum[0] / many[0] > 0.2, "%s 從被打中的那一面先垮" % kind, "這一面平均 %.2f 秒、另一面 %.2f 秒" % [sum[0] / many[0], sum[1] / many[1]])
	say(still > 1.5 and still < 7.0, "%s 垮完會停下來" % kind, "%.1f 秒" % still)
	var high := -99.0
	for q: Object in r.pieces:
		if q.mi.visible and not q.b.whole:      # 歪出來的潛望鏡、砲管不算瓦礫多高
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
	say(high < tall * 0.62 and high > (0.3 if blown else 0.8) and left > pieces / 3, "%s 留下一堆瓦礫" % kind, "%d 塊留著、最高 %.2f 公尺（原本 %.2f）" % [left, high, tall])
	say(hover < 0.3 and out < 1.5, "%s 的瓦礫沒有懸空、沒有散到外面" % kind, "最多離底下 %.2f 公尺、最多出去 %.1f 公尺" % [hover, out])
	say(inside == 0 and me.pos.distance_to(stood) < 1.0, "%s 垮的時候貼著牆的座機沒被砸進去、沒被推開" % kind, "穿過座機 %d 次、移動 %.2f 公尺" % [inside, me.pos.distance_to(stood)])
	await _blocks(kind, r, side, near, minf(0.5, high * 0.4))
	return r

## 瓦礫擋人、擋砲彈；貼著它的座機走得開
func _blocks(kind: String, r: Object, side: Vector3, near: float, low: float) -> void:
	var me: Unit = bt.player
	var c: Vector3 = r.xf * r.box.get_center()
	bt.map.ensure_bodies(c.x, c.z, 999)
	await wait(4)
	var y := Gfx.height(c.x, c.z) + low      # 殘骸越矮打得越低；左右五發都落在瓦礫的範圍裡
	var apart: float = minf(1.2, r.box.size.z * 0.17)
	var hits := 0                                     # 哨塔是木頭搭的，倒下來的木條之間本來就有縫，擋得住一半以上就好
	for k in 5:
		var start: Vector3 = Vector3(c.x, y, c.z) + side * (near + 4.0) + r.xf.basis.z.normalized() * (k - 2) * apart
		var q := PhysicsRayQueryParameters3D.create(start, start - side * (near + 4.0) * 2.0, Gfx.HIT_PROP)
		var h: Dictionary = bt.fx.get_world_3d().direct_space_state.intersect_ray(q)
		if h and int(h.collider.get_meta("prop", -1)) == r.prop:
			hits += 1
	say(hits >= (3 if kind.begins_with("emp_wach") else 4), "%s 的瓦礫擋得住砲彈" % kind, "5 發平射擋住 %d 發" % hits)
	var stones := _stones(r, Vector2(c.x, c.z), Vector2(side.x, side.z))
	var closest := 99.0
	for k in 60:                                      # 往瓦礫堆走兩秒：炸平的地方走得進去，但離真正的磚石不能太近
		me.vel = -side * 5.0
		me.pos += me.vel / 30.0
		Mover.block(me, 2.6, bt.map, [], 1.0 / 30.0)
		if k < 15:                                    # 磚石垮下來時就落在腳邊：前半秒是被擠開
			continue
		for v in stones:
			closest = minf(closest, v.distance_to(Vector2(me.pos.x, me.pos.z)))
	var from := me.pos
	for k in 45:                                      # 再退開
		me.vel = side * 5.0
		me.pos += me.vel / 30.0
		Mover.block(me, 2.6, bt.map, [], 1.0 / 30.0)
	me.vel = Vector3.ZERO
	say(closest > 2.6 * 0.85 - 0.2 and me.pos.distance_to(from) > 6.0, "%s 的瓦礫擋得住座機，也走得開" % kind, "身體中心離磚石最近 %.1f 公尺（身體半寬 2.2）、退開 %.1f 公尺" % [closest, me.pos.distance_to(from)])

## 離地 0.3 公尺以上的磚石在地面上的位置（世界座標）；只要座機走的那一條路兩旁 6 公尺內的
func _stones(r: Object, c: Vector2, way: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var vs: PackedVector3Array = r.xf * r.rubble.full.get_faces()
	var y := Gfx.height(c.x, c.y) + 0.3
	for t in range(0, vs.size(), 3):
		if absf((Vector2(vs[t].x, vs[t].z) - c).cross(way.normalized())) > 6.0:
			continue
		for k in 3:                                   # 每條邊每 0.2 公尺看一點
			var a := vs[t + k]
			var b := vs[t + (k + 1) % 3]
			var n := maxi(1, ceili(a.distance_to(b) / 0.2))
			for m in n:
				var q := a.lerp(b, float(m) / n)
				if q.y > y:
					out.append(Vector2(q.x, q.z))
	return out

## 鏡頭轉開以後，整堆併成一件，散件都收掉
func _tidy(kind: String, r: Object) -> void:
	var me: Unit = bt.player
	me.place(me.pos.x + 200.0 if me.pos.x < 0.0 else me.pos.x - 200.0, me.pos.z, 0.0)
	await wait(70)
	var kept := 0
	for c in bt.fx.ruins.get_children():
		if c is MeshInstance3D and not c.is_queued_for_deletion() and c not in _old:
			kept += 1
	var twin := (r.mound as Node).get_node("Ident") as MeshInstance3D
	say(bt.fx.ruins.busy() == 0 and kept == 1 and twin.mesh == r.mound.mesh and bt.map.props[r.prop] == r.mound, "%s 的瓦礫最後只剩一件" % kind, "剩 %d 件、%d 面" % [kept, r.mound.mesh.surface_get_array_len(0) / 3])
	_old.append(r.mound)
