extends "res://tests/battle_case.gd"
# 遠處的樹籬、房屋、石牆擋不擋得住砲彈與視線。場景物件的命中外形是走到附近才建的，脫殼穿甲彈打得到 234 公尺，
# 所以離座機很遠的那一段也要擋得住：在樹籬前面 18 公尺對準它打一發沒有散布的砲彈，要停在它上面；隔著它的兩點要看不到彼此。
# 近處（座機身邊 60 公尺內）的當對照組，遠處的比例要和近處一樣。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。

const GAP := 10.0

func cases() -> void:
	bt._ended = true
	var me: Unit = bt.player
	var near := {"n": 0, "stop": 0, "hide": 0}
	for at: Vector2 in [Vector2(-400, 400), Vector2(-250, 250), Vector2(-350, 120), Vector2(-500, 300), Vector2(-150, 350), Vector2(150, 300), Vector2(300, 150), Vector2(400, 350), Vector2(200, 450)]:      # 近處的東西少，換幾個地方湊夠數量
		me.place(at.x, at.y, 0.0)
		await seconds(4.0)                 # 等周圍的命中外形建好
		var r := await _try(me, 10.0, 60.0)
		for k: String in near:
			near[k] += r[k]
	var far := await _try(me, 135.0, 215.0)
	say(near.n >= 25 and far.n >= 25, "近處和遠處都測到", "%d 個對 %d 個" % [near.n, far.n])
	say(near.stop >= near.n * 0.95, "近處擋得住砲彈（對照組）", "%d／%d" % [near.stop, near.n])
	say(far.stop >= far.n * 0.95, "遠處擋得住砲彈", "%d／%d" % [far.stop, far.n])
	say(near.hide >= near.n * 0.95, "近處擋得住視線（對照組）", "%d／%d" % [near.hide, near.n])
	say(far.hide >= far.n * 0.95, "遠處擋得住視線", "%d／%d" % [far.hide, far.n])

func _try(me: Unit, lo: float, hi: float) -> Dictionary:
	var out := {"n": 0, "stop": 0, "hide": 0}
	var order := range(bt.map.props.size())
	order.shuffle()
	for i: int in order:
		if out.n >= 40:
			break
		var p: Dictionary = bt.map.prop_info[i]
		if bt.map.props[i] == null or not p.has("seg") or not (p.kind in ["hedge", "brick"]):
			continue
		var at := Vector3(p.x, 0, p.z)
		var d := Vector2(p.x - me.pos.x, p.z - me.pos.z).length()
		if d < lo or d > hi:
			continue
		var along := Vector3(p.seg[2] - p.seg[0], 0, p.seg[3] - p.seg[1]).normalized()
		var side := Vector3(-along.z, 0, along.x)
		var g := Gfx.height(p.x, p.z)
		var a := at + side * GAP
		var b := at - side * GAP
		if absf(Gfx.height(a.x, a.z) - g) > 1.0 or absf(Gfx.height(b.x, b.z) - g) > 1.0 or _crowded(i, a, b):
			continue                       # 兩邊要平、中間沒有別的東西，才知道是這一個擋住的
		a.y = g + 1.0
		b.y = g + 1.0
		at.y = g + 1.0
		out.n += 1
		bt.ai.line_of_sight(a, b)          # 第一次問時命中外形可能還在建，敵人是每隔一下就再看一次
		await wait(3)
		out.hide += 0 if bt.ai.line_of_sight(a, b) else 1
		bt.shots.fire(me, a, b, 0.0, 90.0, 0.0, 0.0, false, 0.0, 1.0, 3.0, false, false)
		var s: Object = bt.shots._shots.back()
		var guard := 0
		while bt.shots._shots.has(s) and guard < 60:
			await process_frame
			guard += 1
		out.stop += 1 if s.p.distance_to(a) < GAP + 2.0 else 0
	return out

func _crowded(me: int, a: Vector3, b: Vector3) -> bool:
	for j: int in bt.map.props_near((a.x + b.x) / 2.0, (a.z + b.z) / 2.0, 2):
		if j == me or bt.map.props[j] == null:
			continue
		var q: Dictionary = bt.map.prop_info[j]
		var c := Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
		if c.distance_to(Vector2(q.x, q.z)) < 3.0 and c.distance_to(Vector2(a.x + b.x, a.z + b.z) / 2.0) > 4.0:
			return true
	return false
