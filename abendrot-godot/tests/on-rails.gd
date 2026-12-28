extends "res://tests/battle_case.gd"
# 列車真的壓在畫出來的鐵軌上（主人 2026-12-28 看截圖覺得列車偏離軌道；原因是送葬列車的車輪比軌面低 56 公分）。
# 不看程式算的位置，直接量模型：拿車輪最低的那一圈頂點，和鋼軌頂面的頂點比。車輪中心要落在 20 公分寬的軌頭上（最多超出 OFF）、高低差 LIFT 以內。
# --case=tz 送葬列車整條線、ms 列車砲到轉車台、run 武裝列車每一條路線、wagon 停在側線的貨車。
# 參數：--nocine --calm --at=-400,400 --grace=9999。

const OFF := 0.05                # 車輪中心最多超出軌頭邊緣多少
const LIFT := 0.12               # 車廂只有前後兩個轉向架踩在軌面上，坡度變化的地方中間的輪子會差幾公分
const STEEL := Color(0.70, 0.71, 0.70)      # 鋼軌頂面的顏色（tools/map/build_map.py 的 SHINE_F）

var steel := {}                  # 4 公尺一格 → 鋼軌頂面的點

func cases() -> void:
	bt._ended = true
	bt.player.pos.y = -900.0
	_collect(bt.view.world)
	var which := DevArgs.text("case")
	if which == "tz":
		var u := _find("tz")
		var ride: RailRide = bt.ai.rail_ride
		await wait(3)
		await _sweep("送葬列車", ride.path().length, 25.0, func(s: float) -> void: bt.ai.brain(u).mem.at = clampf(s, 4.0, ride.path().length - 4.0), func() -> Array: return [u])
	elif which == "ms":
		var u := _find("ms")
		var gun: RailGun = bt.ai.rail_gun
		await wait(3)
		await _sweep("列車砲", gun._run[-1], 12.0, func(s: float) -> void:
			gun.at = maxf(s, RailGun.HOME)
			gun.speed = 0.0, func() -> Array: return [u])
	elif which == "wagon":
		_wagons()
	else:
		for u: Unit in bt.combat.units.duplicate():
			if RailTraffic.on_rails(u):
				bt.combat.units.erase(u)
				bt.ai.leave(u)
				u.queue_free()
		await wait(2)
		for route: Dictionary in MapGeo.routes:
			var t := ArmoredTrain.new()
			t.start(bt, {"path": RailPath.new(route.q), "tail": false, "consist": ["F", "G", "F"]})
			await wait(2)
			var r: ArmoredTrain.Rake = t.rakes[0]
			await _sweep("武裝列車「%s」" % route.n, t.path.length, 60.0, func(s: float) -> void:
				r.at = clampf(s, 45.0, t.path.length - 10.0)
				r.v = 0.0, func() -> Array: return r.cars.map(func(c: ArmoredTrain.Car) -> Unit: return c.unit))
			for c: ArmoredTrain.Car in r.cars.duplicate():
				t._retire(r, c)
			t.queue_free()
			await wait(2)

func _find(mid: String) -> Unit:
	for u: Unit in bt.combat.units:
		if str(u.data.get("mid", "")) == mid:
			return u
	return null

func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / 4.0), floori(p.z / 4.0))

func _collect(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		for s in n.mesh.get_surface_count():
			var a: Array = n.mesh.surface_get_arrays(s)
			if a[Mesh.ARRAY_COLOR] == null:
				continue
			var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
			for i in c.size():
				if absf(c[i].r - STEEL.r) < 0.006 and absf(c[i].g - STEEL.g) < 0.006 and absf(c[i].b - STEEL.b) < 0.006:
					var p: Vector3 = n.global_transform * (a[Mesh.ARRAY_VERTEX][i] as Vector3)
					_add(p)
					if n.name == "TurntableBridge":      # 轉車台上的鋼軌是一整根長方塊，中間沒有頂點，補上
						var z: float = a[Mesh.ARRAY_VERTEX][i].z
						while z > 0.5:
							z -= 0.5
							_add(n.global_transform * Vector3(a[Mesh.ARRAY_VERTEX][i].x, a[Mesh.ARRAY_VERTEX][i].y, z))
							_add(n.global_transform * Vector3(a[Mesh.ARRAY_VERTEX][i].x, a[Mesh.ARRAY_VERTEX][i].y, -z))
	for c in n.get_children():
		_collect(c)

func _add(p: Vector3) -> void:
	if not steel.has(_cell(p)):
		steel[_cell(p)] = {}
	steel[_cell(p)][p.snapped(Vector3.ONE * 0.01)] = true

## 車輪在哪個網格上：最低的那一個（車輪和車身做在一起的就是車身）。用它自己的座標量，車身的俯仰才算得進去
func _body(u: Unit) -> Node3D:
	var out: Node3D = u.get_node(u.data.root)
	var low := INF
	for m: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if m.mesh and m.name != "Ident":
			var y: float = m.mesh.get_aabb().position.y + (m.global_position.y - u.pos.y)
			if y < low - 0.01:
				low = y
				out = m
	return out

## 車輪踩在哪裡（車身座標）：最低 12 公分內的頂點，左右、每半公尺各取一點
func _wheels(root: Node3D) -> Array[Vector3]:
	var low := INF
	var all := PackedVector3Array()
	var into := root.global_transform.affine_inverse()
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false) + ([root] if root is MeshInstance3D else []):
		if m.name == "Ident" or m.mesh == null:
			continue
		var t := into * m.global_transform
		if (t * m.mesh.get_aabb()).position.y > 1.0:
			continue
		for s in m.mesh.get_surface_count():
			for v: Vector3 in m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				all.append(t * v)
				low = minf(low, all[-1].y)
	var out := {}
	for p in all:
		if p.y < low + 0.12:
			var k := Vector2(signf(p.x), snappedf(p.z, 0.5))
			var e: Array = out.get_or_add(k, [p, p])
			e[0] = (e[0] as Vector3).min(p)
			e[1] = (e[1] as Vector3).max(p)
	var list: Array[Vector3] = []
	for k: Vector2 in out:
		list.append(Vector3((out[k][0].x + out[k][1].x) / 2.0, low, (out[k][0].z + out[k][1].z) / 2.0))
	return list

## 每個車輪離最近的鋼軌：Vector2（左右差、高低差）的最大值；INF＝那裡根本沒有鐵軌
func _gap(root: Node3D, wheels: Array[Vector3]) -> Vector2:
	var out := Vector2.ZERO
	var into := root.global_transform.affine_inverse()
	for w in wheels:
		var at := root.global_transform * w
		var best := Vector2(INF, INF)
		var left := false                  # 車輪中心的兩邊都有軌頭的邊緣：就在軌頭正上方
		var right := false
		for i in [-1, 0, 1]:
			for j in [-1, 0, 1]:
				for p: Vector3 in steel.get(_cell(at) + Vector2i(i, j), {}):
					var q := into * p
					if absf(q.z - w.z) > 0.6 or absf(q.x - w.x) > 0.5:
						continue
					if absf(q.x - w.x) < 0.2:
						left = left or q.x <= w.x
						right = right or q.x >= w.x
					if absf(q.x - w.x) < best.x:
						best = Vector2(absf(q.x - w.x), absf(p.y - at.y))
		out = Vector2(maxf(out.x, 0.0 if left and right else best.x), maxf(out.y, best.y))
	return out

func _sweep(title: String, length: float, step: float, put: Callable, who: Callable) -> void:
	var worst := Vector2.ZERO
	var where := [Vector3.ZERO, Vector3.ZERO]
	var wheels := {}
	var n := 0
	var none := 0
	var s := 0.0
	while s <= length:
		put.call(s)
		await wait(24)                     # 一次挪好幾十公尺，等車身的俯仰追上坡度
		for u: Unit in who.call():
			if absf(u.pos.x) > MapGeo.half_x - 8.0 or absf(u.pos.z) > MapGeo.half_z - 8.0:
				continue                   # 地圖邊緣外面沒有鐵軌
			var key := str(u.data.get("sub", "x"))
			if not wheels.has(key):
				wheels[key] = _wheels(_body(u))
			var g := _gap(_body(u), wheels[key])
			n += 1
			if g.x == INF:
				none += 1
				continue
			if g.x > worst.x:
				worst.x = g.x
				where[0] = u.pos.round()
			if g.y > worst.y:
				worst.y = g.y
				where[1] = u.pos.round()
		s += step
	say(n > 0 and none == 0 and worst.x <= OFF and worst.y <= LIFT, title + "的車輪壓在鐵軌上", "量 %d 次，左右最多差 %.2f 公尺（%s）、高低 %.2f 公尺（%s）%s" % [n, worst.x, where[0], worst.y, where[1], "" if none == 0 else "，%d 次底下沒有鐵軌" % none])

func _wagons() -> void:
	var n := 0
	var worst := Vector2.ZERO
	for i in bt.map.props.size():
		var node: Node3D = bt.map.props[i]
		var file := ""
		if node is MeshInstance3D and (node as MeshInstance3D).mesh:
			file = (node as MeshInstance3D).mesh.resource_path.get_file()
		if not "wagon" in file:
			continue
		var g := _gap(node, _wheels(node))
		n += 1
		if g.x > OFF or g.y > LIFT:
			print("［貨車］", file, " ", node.global_position.round(), " 左右 %.2f 高低 %.2f" % [g.x, g.y])
		worst = Vector2(maxf(worst.x, g.x), maxf(worst.y, g.y))
	say(n > 0 and worst.x <= OFF and worst.y <= LIFT, "停在側線的貨車壓在鐵軌上", "%d 節，左右最多差 %.2f 公尺、高低 %.2f 公尺" % [n, worst.x, worst.y])
