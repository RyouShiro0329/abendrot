extends "res://tests/battle_case.gd"
# 樹與桿子倒下（fx/tree_fall.gd）：從根部折斷、順著受力的方向倒、不會往上飛，最後躺在地上不懸空；靠著的牆被打掉會再往下倒。
# 主人 2026-12-28：「現在那些樹倒下的非常詭異」（當時是當成裝甲碎片拋起來翻滾）。

const KINDS := ["oak", "poplar", "apple", "lamp", "signal", "stake", "ramp", "mine"]

var _used := []

func cases() -> void:
	bt._ended = true
	for u: Unit in bt.combat.units.duplicate():
		bt.combat.units.erase(u)
	for kind: String in KINDS:
		await _one(kind)
	await _bush()
	await _walk()
	await _leaning()
	await _heard()
	_forgotten()
	_crowd()

func _pick(kind: String, clear: float, skip := []) -> int:
	for i in bt.map.props.size():
		if i in skip or bt.map.props[i] == null or bt.map.prop_info[i].kind != "tree" or TreeFall.species(bt.map.props[i]) != kind:
			continue
		var p: Dictionary = bt.map.prop_info[i]
		var free := true
		for j in bt.map.props_near(p.x, p.z):
			var z: Dictionary = bt.map.prop_info[j]
			if j != i and bt.map.props[j] != null and Vector2(z.x - p.x, z.z - p.z).length() < clear:
				free = false
		if free:
			return i
	return -1

## 模型頂點現在的位置：[最低處離地多高, 最高處的高度, 中心]
func _span(n: MeshInstance3D) -> Array:
	var low := 99.0
	var high := -99.0
	var sum := Vector3.ZERO
	var v := n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	for p in v:
		var q := n.global_transform * p
		low = minf(low, q.y - Gfx.height(q.x, q.z))
		high = maxf(high, q.y)
		sum += q
	return [low, high, sum / v.size()]

func _one(kind: String) -> void:
	var i := _pick(kind, 7.0 if kind in ["oak", "poplar", "apple"] else 1.5)
	if i < 0:
		i = _pick(kind, 0.1)
	if i < 0:
		say(false, "地圖上找得到 %s" % kind, "")
		return
	var p: Dictionary = bt.map.prop_info[i]
	_used.append(i)
	bt.player.place(p.x + 14.0, p.z + 14.0, 0.0)
	await wait(12)
	var n: MeshInstance3D = bt.map.props[i]
	var was := _span(n)
	var push := Vector3(-1, 0, 0)
	var t0 := Time.get_ticks_usec()
	bt.combat.hit_prop(i, Vector3(p.x, was[1] - 1.0, p.z), 200.0, true, false, push)
	var cost := (Time.get_ticks_usec() - t0) / 1000.0
	if bt.fx.trees._falls.is_empty():
		say(false, "%s 會倒" % kind, "沒有開始倒")
		return
	var f: Object = bt.fx.trees._falls.back()
	var hinge: Vector3 = f.hinge
	var local: Vector3 = n.global_transform.affine_inverse() * hinge
	var top: float = was[1]
	var rise := 0.0
	var slip := 0.0
	var time := 0.0
	while f in bt.fx.trees._falls and time < 9.0:
		await process_frame
		time += 1.0 / 30.0
		var now: float = _span(n)[1]
		rise = maxf(rise, now - top)
		top = minf(top, now)
		slip = maxf(slip, (n.global_transform * local).distance_to(hinge))
	var end := _span(n)
	var gone: Vector3 = end[2] - was[2]
	var off := absf(rad_to_deg(Vector2(gone.x, gone.z).angle_to(Vector2(f.dir.x, f.dir.z))))
	time -= 1.6                                       # 躺好後又等了 1.6 秒才收工
	var lean_ok := rise < 0.35 or kind in ["stake", "ramp"]      # 本來就斜的會先轉過直立的位置
	say(lean_ok and slip < 0.05 and off < 25.0 and time > 0.3 and time < 5.0 and f.angle > deg_to_rad(45),
		"%s 從根部倒下，不會往上飛" % kind, "%.1f 秒、倒了 %d 度、最多往上 %.2f 公尺、根部移動 %.2f 公尺、方向差 %d 度、計算 %.1f 毫秒" % [time, rad_to_deg(f.angle), rise, slip, off, cost])
	say(end[0] < 0.15 and end[1] - Gfx.height(end[2].x, end[2].z) < (was[1] - Gfx.height(p.x, p.z)) * 0.8, "%s 躺在地上，沒有懸空" % kind, "最低處離地 %.2f 公尺，最高處離地 %.1f 公尺（原本 %.1f）" % [end[0], end[1] - Gfx.height(end[2].x, end[2].z), was[1] - Gfx.height(p.x, p.z)])

func _bush() -> void:
	var i := _pick("bush", 4.0)
	var n: MeshInstance3D = bt.map.props[i]
	var p: Dictionary = bt.map.prop_info[i]
	var was := _span(n)
	bt.combat.hit_prop(i, Vector3(p.x, was[1], p.z), 200.0, true, true, Vector3(0, 0, 4))
	await wait(20)
	var end := _span(n)
	say(end[1] < was[1] - 0.6 and Vector2(end[2].x - was[2].x, end[2].z - was[2].z).length() < 0.4, "灌木是壓平，不是倒下", "高度少了 %.1f 公尺" % (was[1] - end[1]))

## 座機走過去撞倒：往前倒、一直被頂在前面（不會從樹冠裡穿過去），踩過去以後樹冠是扁的
func _walk() -> void:
	var i := _pick("oak", 7.0, _used)
	var p: Dictionary = bt.map.prop_info[i]
	var me: Unit = bt.player
	me.place(p.x, p.z - 6.0, 0.0)
	await wait(6)
	var f: Object = null
	var worst := 0.0
	for k in 110:
		me.vel = Vector3(0, 0, 5.0)
		me.pos.z += 5.0 / 30.0
		for j in Mover.block(me, 1.5, bt.map, [], 1.0 / 30.0):
			var z: Dictionary = bt.map.prop_info[j]
			bt.combat.hit_prop(j, Vector3(z.x, Gfx.height(z.x, z.z) + 1.2, z.z), 99.0, false, true, me.vel, me)
		await process_frame
		if f == null and not bt.fx.trees._falls.is_empty():
			f = bt.fx.trees._falls.back()
		if f and not f.landed:                        # 座機腰部的高度，樹幹應該還在它前面
			var s: float = (me.pos - f.hinge).dot(f.dir)
			worst = maxf(worst, s - 2.0 * tan(minf(f.angle, 1.5)))
	say(f != null and f.dir.z > 0.9 and worst < 1.0, "座機撞倒的樹往前倒，座機不會穿過樹幹", "%s、最多超前樹幹 %.1f 公尺" % [f.dir if f else "沒有倒", worst])
	say(f != null and f.flat < 0.45, "座機踩過去，樹冠被踏扁", "剩 %d 成厚" % roundi((f.flat if f else 1.0) * 10.0))

## 旁邊立一道牆：樹靠在牆上，不會穿過去；牆打掉以後再往下倒
func _leaning() -> void:
	var i := _pick("oak", 7.0)
	var p: Dictionary = bt.map.prop_info[i]
	bt.player.place(p.x + 12.0, p.z + 12.0, 0.0)
	var wall := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 4.0, 12.0)
	wall.mesh = box
	bt.map.add_child(wall)
	wall.global_position = Vector3(p.x - 5.0, Gfx.height(p.x - 5.0, p.z) + 2.0, p.z)
	bt.map.add_prop(wall, {"kind": "brick", "r": 1.0, "col": 0x888888, "x": p.x - 5.0, "z": p.z, "hp": 50.0})
	var w: int = bt.map.props.size() - 1
	await wait(20)
	bt.combat.hit_prop(i, Vector3(p.x, 0, p.z), 200.0, true, false, Vector3(-1, 0, 0))
	var f: Object = bt.fx.trees._falls.back()
	await seconds(7.0)
	var on_wall := rad_to_deg(f.angle)
	var half: int = f.heard
	bt.combat.hit_prop(w, wall.global_position, 200.0, true)
	await seconds(6.0)
	say(on_wall < 60.0 and rad_to_deg(f.angle) > on_wall + 10.0, "靠在牆上的樹，牆打掉以後會再往下倒", "靠著牆 %d 度，牆沒了 %d 度" % [on_wall, rad_to_deg(f.angle)])
	say(half > 0 and half < TreeFall.CRACKS.size() and f.heard > half, "靠在牆上折斷聲就停，再往下倒才接著響", "靠牆時響了 %d 聲，倒到底共 %d 聲" % [half, f.heard])

func _snaps() -> int:
	var n := 0
	for k: String in Sound.i.played:
		if k.begins_with("crack"):
			n += int(Sound.i.played[k])
	return n

## 折斷聲要跟著動畫：斷開那一刻就響，著地前一直裂，著地那一格換成落地聲，之後不再裂（主人 2026-12-28：「音效要配合動畫」）
func _heard() -> void:
	for kind: String in ["oak", "poplar", "apple"]:
		var i := _pick(kind, 7.0 if kind != "apple" else 3.0, _used)
		var p: Dictionary = bt.map.prop_info[i]
		_used.append(i)
		bt.player.place(p.x + 10.0, p.z + 10.0, 0.0)
		await wait(40)                                   # 等鏡頭跟過來
		Sound.i.played.clear()
		bt.combat.hit_prop(i, Vector3(p.x, 0, p.z), 200.0, true, false, Vector3(-1, 0, 0))
		var f: Object = bt.fx.trees._falls.back()
		var first := _snaps()
		var last := 0
		var land := -1
		var thud := -1
		for k in 90:
			var before := _snaps()
			await process_frame
			if _snaps() > before:
				last = k
			if land < 0 and f.landed:
				land = k
			if thud < 0 and Sound.i.played.keys().any(func(s: String) -> bool: return s == "timber"):
				thud = k
		var n := _snaps()
		var metal := Sound.i.played.keys().filter(func(s: String) -> bool: return s.begins_with("pd_"))
		say(metal.is_empty() and first == 1 and n >= TreeFall.CRACKS.size() - 1 and last <= land and land - last < 8 and thud == land, "%s 的折斷聲跟著動畫" % kind,
			"斷開當下響 %d 聲，著地前共 %d 聲，最後一聲在著地前 %.2f 秒，落地聲和著地差 %d 格，金屬聲 %d 種" % [first, n, (land - last) / 30.0, thud - land, metal.size()])

## 一口氣打倒一片樹林：最多三棵有折斷聲
func _crowd() -> void:
	var loud := 0
	for f: Object in bt.fx.trees._falls:
		loud += int(f.cracks > 1)
	say(bt.fx.trees._falls.size() > 8 and loud <= TreeFall.LOUD, "一次倒很多棵不會吵成一團", "同時倒 %d 棵，有折斷聲的 %d 棵" % [bt.fx.trees._falls.size(), loud])

## 地圖資料沒寫耐久的樹（莊園裡）也要倒得了
func _forgotten() -> void:
	var left := 0
	var n := 0
	for i in bt.map.props.size():
		var p: Dictionary = bt.map.prop_info[i]
		if bt.map.props[i] != null and p.kind == "tree" and not p.has("hp"):
			n += 1
			bt.combat.hit_prop(i, Vector3(p.x, 0, p.z), 99.0, false, true, Vector3(0, 0, 3))
			left += int(bt.map.props[i] != null)
	say(n > 0 and left == 0, "莊園裡的樹也撞得倒", "%d 棵，還站著 %d 棵" % [n, left])
