extends "res://tests/gun-site.gd"
# 海岸砲台（瓦勒岬）與兩座觀測所的配套建築（主人 2026-12-31：「把岸防砲 觀測所的配套建築都完善 面數不要太低 就跟列車炮配套建築一樣」「岸防砲那邊目前很空」）。
# place：每一處該有的都在；建築埋在壕裡（底在地面下 1.6 公尺，頂露出來）、沒有懸空；彼此至少隔 4 公尺；彈藥庫離砲夠遠；沒有擋住主砲往海上打的射線；四門砲數量不變。
# walk：陣地裡每 6 公尺站一次都走得出去；從外圍四個方向走得到每一棟建築旁邊、走得進交通壕。
# hit：彈藥庫打掉，靠它供彈的兩門裝填變慢、另外兩門照舊；殉爆炸得到旁邊、垮成瓦礫；掩蔽部、彈藥堆會殉爆；主砲已經沒了就不提它。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。--part=place|walk|hit，--site=0|1|2（岬角、崖頂觀測所、觀測岬）只跑一處，不給就全跑。

const SITES := [
	{"at": Vector2(-470, -715), "r": 200.0, "need": {"ammo_607": 2, "shelter_622": 1, "shelter_twin": 3, "radio_room": 1, "power_183": 1, "kitchen_645": 1, "water_646": 1, "light_277": 2, "light_stand": 2, "light_base": 2, "light_drum": 2,
		"range_post": 1, "range_tube": 1, "water_tower": 1, "shell_stack": 5, "cable_well": 4, "door_net": 3}},
	{"at": Vector2(-90, -560), "r": 60.0, "need": {"radio_room": 1, "engine_283": 1, "range_post": 1, "range_tube": 1, "cable_well": 1}},
	{"at": Vector2(556, -686), "r": 70.0, "need": {"radio_room": 1, "engine_283": 1, "shelter_twin": 1, "range_post": 1, "range_tube": 1, "shell_stack": 1, "cable_well": 1}}]
const BIG := ["ammo_607", "shelter_622", "shelter_twin", "radio_room", "power_183", "kitchen_645", "water_646", "light_277", "engine_283", "range_post", "light_stand", "water_tower"]
const ROOM := 4.0                # 建築之間至少留幾公尺，座機才走得過去
var site := {}

func cases() -> void:
	bt._ended = true
	me = bt.player
	bt.ai.set_process(false)
	bt.events.set_process(false)
	bt.gun_recon.set_process(false)
	bt.theater.set_process(false)
	bt.combat.announced.connect(func(text: String) -> void: told.append(text))
	var part := DevArgs.text("part")
	var one := DevArgs.text("site")
	for k in SITES.size():
		if one != "" and int(one) != k:
			continue
		site = SITES[k]
		c = site.at
		if part == "" or part == "place":
			_place()
		if part == "" or part == "walk":
			bt.set_process(false)
			_walk()
			bt.set_process(true)
	if part == "" or part == "hit":
		await _hit()

## 這一處陣地的模型：[物件序號, 名稱]
func _items() -> Array:
	var out := []
	for i in bt.map.props.size():
		var n: Node3D = bt.map.props[i]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh and (n as MeshInstance3D).mesh.resource_path.contains("/battery/") and Vector2(n.position.x, n.position.z).distance_to(c) < float(site.r):
			out.append([i, (n as MeshInstance3D).mesh.resource_path.get_file().get_basename()])
	return out

func _guns() -> Array:
	return bt.combat.units.filter(func(u: Unit) -> bool: return str(u.data.get("eid", "")) == "m272")

## 模型在地上圍起來的範圍：擋路外形的四個角或圓周（世界座標）
func _ring(i: int, name_: String) -> PackedVector2Array:
	var t: Transform3D = bt.map.props[i].global_transform
	var out := PackedVector2Array()
	for s: Array in Footprint.PROPS.get(name_, [[0.0, 0.0, float(bt.map.prop_info[i].r)]]):
		var pts := []
		if s.size() == 3:
			for k in 12:
				pts.append(Vector2(s[0], s[1]) + Vector2.from_angle(k * TAU / 12.0) * float(s[2]))
		else:
			pts = [Vector2(s[0], s[1]), Vector2(s[2], s[1]), Vector2(s[2], s[3]), Vector2(s[0], s[3])]
		for q: Vector2 in pts:
			var w := t * Vector3(q.x, 0, q.y)
			out.append(Vector2(w.x, w.z))
	return Geometry2D.convex_hull(out)

func _gap(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var best := INF
	for i in range(1, a.size()):
		for j in range(1, b.size()):
			var q := Geometry2D.get_closest_points_between_segments(a[i - 1], a[i], b[j - 1], b[j])
			best = minf(best, q[0].distance_to(q[1]))
	return best

# ───────────── 擺放 ─────────────

func _place() -> void:
	var count := {}
	var off := []
	var tris := 0
	var big := []
	for e: Array in _items():
		var name_: String = e[1]
		var n: MeshInstance3D = bt.map.props[e[0]]
		tris += _tris(n.mesh)
		if not name_.begins_with("trench_"):
			count[name_] = int(count.get(name_, 0)) + 1
		if name_ in BIG:
			big.append([name_, _ring(e[0], name_), n.position])
		# 沒有懸空：模型最低的地方要在它底下的地面以下（掛在別的東西上的三樣除外）；埋在壕裡的，地面要在它底部上面 1.6 公尺左右（從牆外兩公尺量）
		var info: Dictionary = bt.map.prop_info[e[0]]
		if info.has("sunk"):
			var ring := _ring(e[0], name_)
			var worst := 0.0
			var t := n.global_transform
			for q: Vector2 in ring:
				var own := t.affine_inverse() * Vector3(q.x, n.position.y, q.y)
				if own.z > 0.0:                                     # 背後兩個角：地面沒有挖過
					worst = maxf(worst, absf(Gfx.height(q.x, q.y) - n.position.y - float(info.sunk)))
			if worst > 0.7:
				off.append("%s %s 背後的地面差 %.2f 公尺" % [name_, Vector2(n.position.x, n.position.z), worst])
		elif not name_ in ["range_tube", "light_drum", "door_net", "light_base"]:
			var low := INF
			for s in n.mesh.get_surface_count():
				for v: Vector3 in n.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					var w := n.global_transform * v
					low = minf(low, w.y - Gfx.height(w.x, w.z))
			if low > 0.02:
				off.append("%s %s 離地 %.2f 公尺" % [name_, Vector2(n.position.x, n.position.z), low])
	var where := "（%d, %d）" % [c.x, c.y]
	say(count == site.need, "配套設施都在" + where, str(count))
	say(off.is_empty(), "都坐在地上、壕裡，沒有懸空" + where, "　".join(off) if not off.is_empty() else "%d 件，%d 面" % [_items().size(), tris])
	var tight := []
	for i in big.size():
		for j in range(i + 1, big.size()):
			var both := [big[i][0], big[j][0]]
			if _gap(big[i][1], big[j][1]) < ROOM and not ("light_stand" in both and "light_277" in both):
				tight.append("%s／%s %.1f" % [both[0], both[1], _gap(big[i][1], big[j][1])])
	for u: Unit in bt.combat.units:
		if u.data.get("root") is NodePath and Vector2(u.pos.x, u.pos.z).distance_to(c) < float(site.r):
			for b: Array in big:
				var d := INF
				for i in range(1, b[1].size()):
					d = minf(d, Geometry2D.get_closest_point_to_segment(Vector2(u.pos.x, u.pos.z), b[1][i - 1], b[1][i]).distance_to(Vector2(u.pos.x, u.pos.z)))
				if d < 7.0:
					tight.append("%s／%s %.1f" % [b[0], u.data.get("file", u.data.get("eid", "")), d])
	say(tight.is_empty(), "建築之間都留了路" + where, "　".join(tight) if not tight.is_empty() else "%d 棟，兩兩至少 %.0f 公尺" % [big.size(), ROOM])
	if c != SITES[0].at:
		return
	var guns := _guns()
	var far := []
	var block := []
	for e: Array in _items():
		var n: Node3D = bt.map.props[e[0]]
		for u: Unit in guns:
			var d := Vector2(u.pos.x - n.position.x, u.pos.z - n.position.z)
			if e[1] == "ammo_607" and d.length() < 40.0:
				far.append(snappedf(d.length(), 0.1))
			# 射界左右各 60 度、100 公尺內，高過砲口（離地約 3 公尺）的東西
			if d.length() < 100.0 and absf(angle_difference(atan2(-d.x, -d.y), u.yaw)) < deg_to_rad(60.0) and n is MeshInstance3D:
				var top: float = n.position.y + (n as MeshInstance3D).mesh.get_aabb().end.y
				if top > Gfx.height(u.pos.x, u.pos.z) + 2.6:
					block.append("%s 高 %.1f" % [e[1], top - Gfx.height(u.pos.x, u.pos.z)])
	say(guns.size() == 4 and far.is_empty() and block.is_empty(), "主砲四門，彈藥庫離砲 40 公尺以上，射界裡沒有東西高過砲口", "%d 門　太近 %s　擋到 %s" % [guns.size(), str(far), str(block)])

# ───────────── 走動 ─────────────

func _go(dir: Vector2) -> void:
	var speed: float = PlayerControl.SPEED * (1.0 - 0.42 * bt.map.terrain_data.slow(me.pos.x, me.pos.z))
	me.vel = me.vel.lerp(Vector3(dir.x, 0, dir.y) * speed, minf(1.0, DT * 5.0))
	me.pos.x += me.vel.x * DT
	me.pos.z += me.vel.z * DT
	Mover.block(me, 1.5, bt.map, bt.combat.units, DT)

func _walk() -> void:
	var trapped := []
	var n := 0
	var step := 6 if float(site.r) > 100.0 else 4
	var wide := mini(int(float(site.r)), 168)
	for ix in range(-wide, wide + 1, step):
		for iz in range(-wide, wide + 1, step):
			var p := c + Vector2(ix, iz)
			if p.distance_to(c) > wide or not _near(p):
				continue
			n += 1
			_stand(p)
			for i in 30:
				_go(Vector2.ZERO)
			var here := Vector2(me.pos.x, me.pos.z)
			if not _free(here, here, Vector2.RIGHT, 3):
				trapped.append(p.round())
	say(trapped.is_empty() and n > 40, "建築與壕溝旁邊每 %d 公尺站一次，都走得出去（%d, %d）" % [step, c.x, c.y], "%d 個位置，卡住 %d 處 %s" % [n, trapped.size(), str(trapped.slice(0, 8))])
	# 沿著每條交通壕從地面走下去：門前走得到（壕寬 3 公尺，兩邊是壕壁）
	var shut := []
	for e: Array in _items():
		var node := bt.map.props[e[0]] as MeshInstance3D
		if not bt.map.prop_info[e[0]].has("sunk"):
			continue
		var door := node.global_transform * Vector3(0, 0, -7.6 if e[1] != "shelter_twin" and e[1] != "radio_room" and e[1] != "engine_283" else -5.2)
		_stand(Vector2(door.x, door.z))
		for i in 30:
			_go(Vector2.ZERO)
		var got := Vector2(me.pos.x, me.pos.z).distance_to(Vector2(door.x, door.z))
		if got > 2.6:
			shut.append("%s %s 被推開 %.1f 公尺" % [e[1], Vector2(door.x, door.z).round(), got])
	say(shut.is_empty(), "每棟建築的門前都站得進去（%d, %d）" % [c.x, c.y], "　".join(shut) if not shut.is_empty() else "都站得進去")

## 只量建築與壕溝旁邊 14 公尺內的地方：外面是本來就走得過去的草地
func _near(p: Vector2) -> bool:
	for e: Array in _items_near():
		if p.distance_to(e[0]) < 14.0:
			return true
	return false

var _spots := {}
func _items_near() -> Array:
	if not _spots.has(c):
		_spots[c] = _items().map(func(e: Array) -> Array: return [Vector2(bt.map.props[e[0]].position.x, bt.map.props[e[0]].position.z)])
	return _spots[c]

# ───────────── 打掉的效果 ─────────────

func _hit() -> void:
	site = SITES[0]
	c = site.at
	bt.ai.set_process(true)
	bt.ai.grace = 0.0
	bt.theater._facilities()
	var coast: CoastBattery = bt.ai.coast
	var guns := _guns()
	var links := {}
	for u: Unit in guns:
		links[coast.store(u)] = int(links.get(coast.store(u), 0)) + 1
	say(links.size() == 2 and links.values() == [2, 2] and guns.all(func(u: Unit) -> bool: return coast.feed(u) == 1.0), "兩座彈藥庫各供兩門砲，都在的時候照平常裝", str(links))
	var i := -1
	for e: Array in _items():
		if e[1] == "ammo_607" and str(bt.map.prop_info[e[0]].hit).contains("外海"):
			i = e[0]
	var node: Node3D = bt.map.props[i]
	var at := node.global_transform
	var door := -at.basis.z.normalized()
	me.place(at.origin.x + door.x * 13.0, at.origin.z + door.z * 13.0, 0.0)
	bt.ai.set_process(false)
	await wait(3)
	var hp := _sum(me)
	var whole := guns.map(func(u: Unit) -> float: return _sum(u))
	bt.combat.hit_prop(i, at.origin, 500.0, true)
	say(bt.map.props[i] != null and _sum(me) == hp, "彈藥庫挨一發大口徑還立著", "剩 %.0f" % float(bt.map.prop_info[i].hp))
	bt.combat.hit_prop(i, at.origin, 500.0, true)
	bt.theater._facilities()
	await wait(3)
	var lost := hp - _sum(me)
	say(bt.map.props[i] == null and lost > 20.0 and me.alive and guns.map(func(u: Unit) -> float: return _sum(u)) == whole, "彈藥庫殉爆：炸傷旁邊的座機（不會一次炸死），砲廓沒事", "座機少 %.0f" % lost)
	var slow := guns.filter(func(u: Unit) -> bool: return absf(coast.feed(u) - 1.6) < 0.01)
	say(slow.size() == 2 and slow.all(func(u: Unit) -> bool: return u.pos.x < -480.0), "靠它供彈的兩門裝填變慢，另外兩門照舊", "變慢 %d 門" % slow.size())
	_said("瓦勒岬外海側彈藥庫已經摧毀")
	await seconds(9.0)
	var heap: Node3D = null
	for k in bt.map.props.size():
		if bt.map.props[k] != null and bt.map.prop_info[k].has("late") and Vector2(bt.map.prop_info[k].x, bt.map.prop_info[k].z).distance_to(Vector2(at.origin.x, at.origin.z)) < 1.0:
			heap = bt.map.props[k]
	say(heap != null, "炸完留下一堆瓦礫", "")
	_stand(Vector2(at.origin.x, at.origin.z))                      # 彈坑裡走得出來
	for k in 30:
		_go(Vector2.ZERO)
	var here := Vector2(me.pos.x, me.pos.z)
	say(_free(here, here, Vector2.RIGHT, 3), "炸出來的坑走得出去", "坑底比旁邊低 %.1f 公尺" % (Gfx.height(at.origin.x - door.x * 11.0, at.origin.z - door.z * 11.0) - Gfx.height(at.origin.x, at.origin.z)))
	for u: Unit in guns:
		bt.combat.kill(u, false)
	told.clear()
	for e: Array in _items():
		if e[1] == "ammo_607":
			bt.combat.hit_prop(e[0], bt.map.props[e[0]].position, 9999.0, true)
	bt.theater._facilities()
	var said := told.filter(func(t: String) -> bool: return t.contains("海灣側彈藥庫"))
	say(said.size() == 1 and not said[0].contains("等更久"), "主砲已經被打掉：只說彈藥庫沒了，不提它會怎樣", str(said))
