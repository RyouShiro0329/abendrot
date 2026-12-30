extends "res://tests/battle_case.gd"
# 列車砲陣地的配套設施（主人 2026-12-27：「列車炮那個轉的臺，周圍需要的配套設施可以也一起做進去」）：
# place：設施都在；用網格真正的頂點量，轉車台轉動範圍再加 2 公尺內、支線的車身範圍內沒有高過軌面的東西；沒有懸空或整個埋掉；混凝土上不長草；總面數。
# walk：整座陣地每 3 公尺站一次都走得出去；從外面四個方向走得到每一座設施旁邊。
# hit：發電機房打掉轉車台變慢、彈體庫與裝藥庫打掉每一發要等更久、殉爆炸得到旁邊炸不到遠處、留下殘骸、橫幅看得到；列車砲已經沒了就不提它。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。--part=place|walk|hit 只跑一部分，不給就全跑。

const DT := 1.0 / 30.0
const RAIL := 0.32               # 軌面高度
const NEED := {"shell_magazine": 1, "charge_magazine": 1, "jib_crane": 1, "shell_cart": 1, "charge_cart": 1, "drive_house": 1, "fire_control": 1, "spare_barrel": 1, "lamp_post": 4, "sandbags": 2, "camo_net_a": 1, "camo_net_b": 1}
const MOST := 25000              # 全部配套（含發電機房與防空砲位）最多幾個三角面：主人用手機玩
var me: Unit
var c := Vector2.ZERO            # 轉車台中心
var told: Array[String] = []

func cases() -> void:
	bt._ended = true
	me = bt.player
	c = Vector2(MapGeo.turntable[0], MapGeo.turntable[1])
	bt.ai.set_process(false)
	bt.events.set_process(false)
	bt.gun_recon.set_process(false)
	bt.theater.set_process(false)
	bt.combat.announced.connect(func(text: String) -> void: told.append(text))
	var part := DevArgs.text("part")
	if part == "" or part == "place":
		_place()
	if part == "" or part == "walk":
		bt.set_process(false)
		_walk()
		bt.set_process(true)
	if part == "" or part == "hit":
		await _hit()

## 陣地的模型：[物件序號, 名稱]
func _items() -> Array:
	var out := []
	for i in bt.map.props.size():
		var n: Node3D = bt.map.props[i]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh and (n as MeshInstance3D).mesh.resource_path.contains("/gunsite/"):
			out.append([i, (n as MeshInstance3D).mesh.resource_path.get_file().get_basename()])
	return out

func _find_prop(what: String) -> int:
	for e: Array in _items():
		if e[1] == what:
			return e[0]
	return -1

func _squad(what: String) -> Unit:
	for u: Unit in bt.combat.units:
		if bt.ai.brain(u).squad.name == what:
			return u
	return null

func _tris(m: Mesh) -> int:
	var n := 0
	for s in m.get_surface_count():
		n += (m.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n

# ───────────── 擺放 ─────────────

func _place() -> void:
	var count := {}
	for e: Array in _items():
		count[e[1]] = int(count.get(e[1], 0)) + 1
	say(count == NEED and _squad("列車砲陣地發電機") != null and _squad("列車砲陣地防空") != null, "配套設施都在", str(count))
	var deck := Gfx.height(c.x, c.y)
	var line := PackedVector2Array()
	for q: Array in MapGeo.gun_track:
		line.append(Vector2(q[0], q[1]))
	var near := [INF, ""]
	var side := [INF, ""]
	var off := []
	var tris := 0
	var nodes := []
	for i in bt.map.props.size():
		var n: Node3D = bt.map.props[i]
		var p: Dictionary = bt.map.prop_info[i]
		if n is MeshInstance3D and Vector2(p.x, p.z).distance_to(c) < 60.0:
			nodes.append([n, str(p.kind)])
	for who: String in ["列車砲陣地發電機", "列車砲陣地防空"]:
		var u := _squad(who)
		if u:
			for m: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
				if m.mesh and m.name != "Ident":
					nodes.append([m, "unit"])
	for e: Array in nodes:
		var m: MeshInstance3D = e[0]
		var ours: bool = e[1] == "unit" or m.mesh.resource_path.contains("/gunsite/")
		if ours:
			tris += _tris(m.mesh)
		var tag := m.mesh.resource_path.get_file().get_basename() if m.mesh.resource_path != "" else str(e[1])
		var low := INF
		for s in m.mesh.get_surface_count():
			for v: Vector3 in m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var w := m.global_transform * v
				var q := Vector2(w.x, w.z)
				low = minf(low, w.y - Gfx.height(w.x, w.z))
				if w.y < deck + RAIL + 0.02:
					continue
				if q.distance_to(c) < near[0]:
					near = [q.distance_to(c), tag]
				if ours:
					for k in range(1, line.size()):
						var d := Geometry2D.get_closest_point_to_segment(q, line[k - 1], line[k]).distance_to(q)
						if d < side[0]:
							side = [d, tag]
		if tag.ends_with("_cart"):                             # 台車站在窄軌上：輪子要貼著它底下那兩條軌的軌面（輪緣可以低一點），不是貼地
			var top := minf(_rail_top(m.to_global(Vector3(0.3, 0, 0))), _rail_top(m.to_global(Vector3(-0.3, 0, 0))))
			low = low - top if low <= top and low > top - 0.06 else INF
		if ours and e[1] != "unit" and (low > 0.02 or absf(m.global_position.y - Gfx.height(m.global_position.x, m.global_position.z)) > 0.1):
			off.append("%s %.2f" % [tag, low])
	say(near[0] >= MapGeo.turntable[2] + 2.0, "砲車轉一圈碰不到任何東西", "高過軌面的東西離轉車台中心最近 %.1f 公尺（%s），要 %.0f 公尺以上" % [near[0], near[1], MapGeo.turntable[2] + 2.0])
	say(side[0] > 2.6, "設施沒有擋住砲車開進來的支線", "離鐵軌中心最近 %.1f 公尺（%s），車身半寬 1.6 公尺" % [side[0], side[1]])
	say(off.is_empty(), "設施都貼著地面，沒有懸空", "　".join(off) if not off.is_empty() else "%d 件" % _items().size())
	say(tris > 0 and tris <= MOST, "全部配套的面數", "%d 面（上限 %d）" % [tris, MOST])
	# 草：讓草地跟到轉車台來，圓盤上一叢都不能有
	bt.map.grass.follow(Vector3(c.x + 200.0, 0, c.y))
	bt.map.grass.follow(Vector3(c.x, 0, c.y))
	var tufts := 0
	var all := 0
	var mm: MultiMesh = bt.map.grass._mm
	for i in mm.instance_count:
		var t := mm.get_instance_transform(i)
		if t.basis.get_scale().x > 0.01:
			all += 1
			tufts += int(Vector2(t.origin.x, t.origin.z).distance_to(c) < 13.9)
	say(tufts == 0 and all > 100, "轉車台的混凝土上不長草", "圓盤上 %d 叢，附近一共 %d 叢" % [tufts, all])

## 這個位置底下的貼地網格（窄軌）頂面離地多高；沒有就是 -1
func _rail_top(at: Vector3) -> float:
	var best := -1.0
	for i in bt.map.props.size():
		var n: Node3D = bt.map.props[i]
		var p: Dictionary = bt.map.prop_info[i]
		if str(p.kind) != "flat" or not n is MeshInstance3D or Vector2(p.x - at.x, p.z - at.z).length() > 40.0:
			continue
		var f := (n as MeshInstance3D).mesh.get_faces()
		for k in range(0, f.size(), 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(at.x, at.y + 3.0, at.z), Vector3.DOWN, n.global_transform * f[k], n.global_transform * f[k + 1], n.global_transform * f[k + 2])
			if hit != null:
				best = maxf(best, (hit as Vector3).y - Gfx.height(at.x, at.z))
	return best

# ───────────── 走動（照 climb.gd、walk-map.gd 的算法）─────────────

func _walk() -> void:
	var gun: RailGun = bt.ai.rail_gun
	gun.skip_ride()                                          # 砲車停在轉車台上，照樣擋路
	var trapped := []
	var n := 0
	for ix in range(-54, 55, 3):
		for iz in range(-54, 55, 3):
			var p := c + Vector2(ix, iz)
			if p.distance_to(c) > 54.0:
				continue
			n += 1
			_stand(p)
			for i in 30:                                     # 先讓擋路判定把座機推出牆外
				_go(Vector2.ZERO)
			var here := Vector2(me.pos.x, me.pos.z)
			if not _free(here, here, Vector2.RIGHT, 3):
				trapped.append(p.round())
	say(trapped.is_empty(), "陣地裡每 3 公尺站一次，都走得出去", "%d 個位置，卡住 %d 處 %s" % [n, trapped.size(), str(trapped.slice(0, 8))])
	var spots := []                                          # [名稱, 位置與方向, 外框]；門一律朝 -z
	for e: Array in _items():
		if e[1] in ["shell_magazine", "charge_magazine", "drive_house", "fire_control", "spare_barrel", "jib_crane"]:
			var node := bt.map.props[e[0]] as MeshInstance3D
			spots.append([e[1], node.global_transform, node.mesh.get_aabb()])
	var plant := _squad("列車砲陣地發電機")                    # 單位的位置記在 pos、yaw，節點本身不動
	spots.append(["發電機房", Transform3D(Basis(Vector3.UP, plant.yaw), plant.pos), AABB(Vector3(-3.5, 0, -2.8), Vector3(7, 2, 5.6))])
	_reach(spots)

## 從陣地外圍一格一格（1.5 公尺）往裡面走得到的範圍，要包含每一座設施旁邊。站得住＝擋路判定不會把座機推開。
func _reach(spots: Array) -> void:
	const CELL := 1.5
	const FAR := 40                                          # 60 公尺，已經在鐵絲網外面
	var ok := {}
	for ix in range(-FAR, FAR + 1):
		for iz in range(-FAR, FAR + 1):
			var p := c + Vector2(ix, iz) * CELL
			_stand(p)
			_go(Vector2.ZERO)
			if Vector2(me.pos.x, me.pos.z).distance_to(p) < 0.05:
				ok[Vector2i(ix, iz)] = true
	var seen := {}
	for side: Vector2i in [Vector2i(0, -FAR), Vector2i(0, FAR), Vector2i(FAR, 0), Vector2i(-FAR, 0)]:      # 四個方向都要進得來
		var from := side
		for k in 12:                                         # 這一格剛好有樹就換旁邊的
			if ok.has(from):
				break
			from += Vector2i(1, 0) if side.x == 0 else Vector2i(0, 1)
		var got := {from: true}
		var todo: Array[Vector2i] = [from]
		while not todo.is_empty():
			var at: Vector2i = todo.pop_back()
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if ok.has(at + d) and not got.has(at + d):
					got[at + d] = true
					todo.append(at + d)
		seen[side] = got
	var bad := []
	for s: Array in spots:                                   # 旁邊＝離外框 3 公尺以內、在門那一側（發電機房四面都算）
		var at: Transform3D = s[1]
		var box: AABB = (s[2] as AABB).grow(3.0)
		for side: Vector2i in seen:
			var near := false
			for k: Vector2i in seen[side]:
				var p := c + Vector2(k) * CELL
				if p.distance_to(Vector2(at.origin.x, at.origin.z)) > 18.0:
					continue
				var l := at.affine_inverse() * Vector3(p.x, at.origin.y, p.y)
				if l.x > box.position.x and l.x < box.end.x and l.z > box.position.z and l.z < (0.0 if s[0] != "發電機房" else box.end.z):
					near = true
					break
			if not near:
				bad.append("%s（從 %s）" % [s[0], side])
	say(bad.is_empty() and ok.size() > 3000, "從四面八方都走得到每一座設施旁邊", "%d 座，站得住 %d 格%s" % [spots.size(), ok.size(), "" if bad.is_empty() else "　到不了：" + "、".join(bad)])

func _free(home: Vector2, at: Vector2, d: Vector2, tries: int) -> bool:
	var best := at
	for k in 8:
		var dir := (-d).rotated(k * PI / 4.0)
		_stand(at)
		for i in 240:
			_go(dir)
			if Vector2(me.pos.x, me.pos.z).distance_to(home) > 8.0:
				return true
		var got := Vector2(me.pos.x, me.pos.z)
		if got.distance_to(home) > best.distance_to(home) + 0.5:
			best = got
	return tries > 1 and best != at and _free(home, best, d, tries - 1)

func _stand(p: Vector2) -> void:
	me.pos = Vector3(p.x, Gfx.height(p.x, p.y), p.y)
	me.last_pos = me.pos
	me.vel = Vector3.ZERO

## 照 player_control.gd 的 _move；打不壞任何東西（鐵絲網、沙包牆照樣擋），比真的還嚴
func _go(dir: Vector2) -> void:
	var speed: float = PlayerControl.SPEED * (1.0 - 0.42 * bt.map.terrain_data.slow(me.pos.x, me.pos.z))
	me.vel = me.vel.lerp(Vector3(dir.x, 0, dir.y) * speed, minf(1.0, DT * 5.0))
	me.pos.x += me.vel.x * DT
	me.pos.z += me.vel.z * DT
	Mover.block(me, 1.5, bt.map, bt.combat.units, DT)
	if me.pos.distance_to(bt.ai.rail_gun.unit.pos) < 20.0:
		Mover._obb_push(me, 1.5, bt.ai.rail_gun._root().global_transform, RailGun.CAR)

# ───────────── 打掉的效果 ─────────────

## 轉車台現在每秒轉幾度（先讓它轉三秒到全速）
func _rate() -> float:
	var gun: RailGun = bt.ai.rail_gun
	var goal := gun.unit.yaw + 2.5
	for i in 180:
		gun._turn(goal, DT)
	var was := gun.unit.yaw
	for i in 30:
		gun._turn(goal, DT)
	var got := absf(rad_to_deg(angle_difference(was, gun.unit.yaw)))
	for i in 240:
		gun._turn(NAN, DT)
	return got

## 裝填一秒實際走了幾秒
func _pace() -> float:
	var gun: RailGun = bt.ai.rail_gun
	gun.reload = 40.0
	bt.ai.contact.forget()
	for i in 30:
		gun._serve(DT)
	return 40.0 - gun.reload

func _said(part: String) -> void:
	var hit := told.filter(func(t: String) -> bool: return t.contains(part))
	say(hit.size() == 1 and MessageFilter.shows(hit[0]), "玩家看得到橫幅「%s」" % part, str(hit))

func _hit() -> void:
	var gun: RailGun = bt.ai.rail_gun
	gun.skip_ride()
	me.place(c.x, c.y - 60.0, 0.0)
	bt.ai.grace = 0.0
	bt.theater._facilities()
	var before := [_rate(), _pace()]
	say(told.is_empty() and gun.power and gun.short == 0 and absf(before[0] - 4.0) < 0.1 and absf(before[1] - 1.0) < 0.01, "設施都在的時候照平常轉、照平常裝", "每秒 %.1f 度，裝填速度 %.2f" % before)
	bt.combat.kill(_squad("列車砲陣地發電機"), false)
	bt.theater._facilities()
	var slow := _rate()
	say(not gun.power and absf(slow - 1.0) < 0.05 and absf(_pace() - 1.0) < 0.01, "發電機房打掉：轉車台轉得很慢，但沒有停擺", "每秒 %.1f 度（原本 %.1f）" % [slow, before[0]])
	_said("轉車台發電機房已經摧毀")
	# 彈體庫：座機站在卸貨坪外 11 公尺挨炸，裝藥庫與遠處的不受影響
	var i := _find_prop("shell_magazine")
	var node: Node3D = bt.map.props[i]
	var at := node.global_transform
	var door := -at.basis.z.normalized()
	me.place(at.origin.x + door.x * 11.0, at.origin.z + door.z * 11.0, 0.0)
	await wait(3)
	var hp := _sum(me)
	var far := _sum(gun.unit)
	bt.combat.hit_prop(i, at.origin, 500.0, true)
	say(bt.map.props[i] != null and _sum(me) == hp, "彈體庫挨一發大口徑還立著", "剩 %.0f" % float(bt.map.prop_info[i].hp))
	bt.combat.hit_prop(i, at.origin, 500.0, true)
	bt.theater._facilities()
	await wait(3)
	var lost := hp - _sum(me)
	say(bt.map.props[i] == null and lost > 20.0 and me.alive and _sum(gun.unit) == far, "彈體庫殉爆：炸傷旁邊的座機（不會一次炸死），29 公尺外的列車砲沒事", "座機少 %.0f（原本 %.0f）" % [lost, hp])
	var ruin: Node3D = null
	for k in bt.map.props.size():
		var q: Node3D = bt.map.props[k]
		if q is MeshInstance3D and (q as MeshInstance3D).mesh and (q as MeshInstance3D).mesh.resource_path.ends_with("magazine_ruin.res"):
			ruin = q
	say(ruin != null and ruin.global_position.distance_to(at.origin) < 0.1 and _find_prop("camo_net_a") < 0 and _find_prop("charge_magazine") >= 0 and _find_prop("camo_net_b") >= 0, "留下殘骸，門口的偽裝網一起沒了，裝藥庫還在", "")
	var one := _pace()
	_said("列車砲彈體庫已經摧毀")
	bt.combat.hit_prop(_find_prop("charge_magazine"), at.origin, 9999.0, true)
	bt.theater._facilities()
	var two := _pace()
	_said("列車砲裝藥庫已經摧毀")
	say(absf(one - 1.0 / 1.6) < 0.02 and absf(two - 1.0 / 2.56) < 0.02, "每少一座庫房，每一發等得更久", "一座 %.2f 倍、兩座 %.2f 倍" % [1.0 / one, 1.0 / two])
	bt.combat.kill(gun.unit, false)
	bt.theater.lost.erase("轉台供電")
	told.clear()
	bt.theater._facilities()
	say(told.size() == 1 and not told[0].contains("轉得很慢"), "列車砲已經被打掉：只說設施沒了，不提它會怎樣", str(told))

func _sum(u: Unit) -> float:
	var n := 0.0
	for k in u.parts:
		n += maxf(0.0, (u.parts[k] as Part).hp)
	return n
