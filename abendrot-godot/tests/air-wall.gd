extends "res://tests/battle_case.gd"
# 看不見的牆（主人 2026-12-27：「建築的擋路範圍照真正的牆，不能有看不見的牆，也不能穿牆」；K-013：風車、廢墟的牆外 2.5～4.1 公尺走不進去）。
# 每一種建築（場景物件與單位都算）單獨擺在平地上，整塊用格點掃過去，再從 36 個方向實際走：
#   一、照看得到的牆走得到、卻被擋住的地方，離牆不能超過 AIR 公尺
#   二、反過來，站得進去的地方離牆不能近過 TIGHT（穿進牆裡）
#   三、走過去、貼著牆滑、再走開：不會卡住、不會被彈開
#   四、房子垮掉時站在它旁邊凹處的座機，被瓦礫慢慢擠開，不是一格就被推走
# 「看得到的牆」＝離地 LOW～HIGH 公尺之間的模型：再高的（葉片、屋頂）碰不到，再低的（地坪、鐵軌）踩得過去。座機高 4.8 公尺，所以車站 2.9 公尺高的月台雨棚算牆。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。--only=檔名,… 只量幾種。

const DT := 1.0 / 30.0
const HOME := Vector2(-400, 400)
const G := 0.125                 # 格子
const LOW := 0.3
const HIGH := 4.8
const PAD := 1.5 * 0.85          # 座機中心離擋路外形多遠就停
const AIR := 1.3
const TIGHT := 1.1

## 量過、知道原因的：[最多幾公尺, 原因]。不能再變大
const KEEP := {
	"emp_c677": [4.3, "射口正面，砲管在那裡左右轉"],
	"emp_h669": [3.6, "射口正面，砲管在那裡左右轉"],
	"shell_magazine": [1.5, "正面兩道翼牆中間，上面有吊彈的天車"],
	"flugzeughalle": [4.3, "大門口，裡面停著飛機、架著天車，整座當實心的"],
}
## 本來就沒有擋的小東西，不算穿牆（只略過整個落在範圍裡的面）。機庫的外框存在模型檔裡（tools/import_buildings.gd 的 walls），下次重新匯入時可以一起補
const POSTS := {
	"flugzeughalle": [
		Rect2(-19.8, 13.0, 39.6, 0.6),       # 大門兩側六根 1.1 公尺高的防撞柱
		Rect2(19.0, -8.95, 1.2, 0.85),       # 發電機屋後面的梯子，突出 0.4 公尺
	],
}

var me: Unit
var base := 0.0
var n := 0                       # 一排幾格
var ext := 0.0                   # 掃描範圍的一半

func cases() -> void:
	bt._ended = true
	bt.set_process(false)
	bt.pilot.set_process(false)
	me = bt.player
	base = Gfx.height(HOME.x, HOME.y)
	var only := DevArgs.text("only").split(",", false)
	var pick := func(name_: String) -> bool: return only.is_empty() or name_ in only
	var bad := {air = [], tight = [], walk = []}
	var kept := []
	var count := 0
	var grid: Dictionary = bt.map._grid
	var some := {}                   # 模型 → 這種物件的資料與縮放
	for i in bt.map.props.size():
		var p: Dictionary = bt.map.prop_info[i]
		if bt.map.props[i] is MeshInstance3D and p.kind == "solid" and float(p.r) >= 3.5:
			some[(bt.map.props[i] as MeshInstance3D).mesh.resource_path] = p
			if p.has("ruin"):        # 炸掉以後換成的殘骸
				some["res://assets/%s.res" % p.ruin] = {"kind": "solid", "r": p.r, "col": p.col}
	if DevArgs.text("part") == "ruins":
		await _ruined(pick, bad, kept)
		bt.map._grid = grid
		return
	for path: String in some:
		var name_ := path.get_file().get_basename()
		if not pick.call(name_):
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = load(path)
		bt.map.add_child(mi)
		var info: Dictionary = (some[path] as Dictionary).duplicate()
		mi.global_position = Vector3(HOME.x, base - float(info.get("sunk", 0.0)), HOME.y)      # 海岸砲台的配套建築坐在壕底，地面在它底部上面 1.6 公尺
		info.x = HOME.x
		info.z = HOME.y
		bt.map._grid = {}
		bt.map.add_prop(mi, info)
		info.erase("late")           # 地圖上原本就有的建築不會慢慢擠開（那是給剛垮的瓦礫用的）：被彈開要看得出來
		count += 1
		_check(name_, [mi], [mi], [], bad, kept)
		mi.queue_free()
	bt.map._grid = {}
	for e: Dictionary in UnitCatalog.all():
		if not pick.call(str(e.file)):
			continue
		var u: Unit = bt.spawn(str(e.file), HOME.x, HOME.y, 0.0)
		if Mover._is_building_unit(u):
			await wait(2)
			var all := u.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.name != "Ident" and m.mesh != null and m.is_visible_in_tree())
			count += 1
			_check(str(e.file), all, all.filter(func(m: MeshInstance3D) -> bool: return Mover.SOLID_PARTS.has(str(m.get_meta("part", "")))), [u], bad, kept)
		u.queue_free()
		await wait(1)
	bt.map._grid = grid
	say((count >= 35 or not only.is_empty()) and bad.air.is_empty(), "建築旁邊沒有看不見的牆", "%d 種，離牆超過 %.1f 公尺就被擋住的 %d 種　%s　（知道原因的：%s）" % [count, AIR, bad.air.size(), "　".join(bad.air), "　".join(kept)])
	say(bad.tight.is_empty(), "也不會走進牆裡", "穿進去的 %d 種　%s" % [bad.tight.size(), "　".join(bad.tight)])
	say(bad.walk.is_empty(), "36 個方向走過去、貼著牆滑、再走開都順", "有問題 %d 種　%s" % [bad.walk.size(), "　".join(bad.walk)])
	if only.is_empty() or "church" in only:
		await _falling()

## 垮掉、炸開以後的瓦礫（fx/bunkers.gd 的每一種）：和站著的時候同一套標準（--part=ruins）
func _ruined(pick: Callable, bad: Dictionary, kept: Array) -> void:
	var count := 0
	for file: String in Bunkers.PLANS:
		if not pick.call(file):
			continue
		var u: Unit = bt.spawn(file, HOME.x, HOME.y, 0.0)
		await wait(2)
		bt.map._grid = {}
		var last: int = bt.map.props.size()
		me.place(HOME.x + 60.0, HOME.y, 0.0)
		bt.fx.ruins.walker = null
		bt.fx.ruins.fell(u, bt.map, Vector3.LEFT)
		var r: Object = bt.fx.ruins._ruins[-1]
		for k in 300:
			if not r.rubble.done:
				bt.fx.ruins._process(DT)
		r.mound.mesh = r.rubble.full
		var seen := [r.mound] + u.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.name != "Ident" and m.mesh != null and m.is_visible_in_tree())
		bt.map.prop_info[last].erase("late")      # 不要慢慢擠開：被彈開要看得出來
		count += 1
		var walls := [r.mound] + seen.filter(func(m: MeshInstance3D) -> bool: return Mover.SOLID_PARTS.has(str(m.get_meta("part", ""))))      # 和站著的時候一樣，電線桿不算牆
		_check("瓦礫 " + file, seen, walls, [u], bad, kept)      # 名字不同：站著的時候那幾個例外（KEEP、POSTS）不能用在瓦礫上
		bt.fx.ruins._ruins.clear()
		for p: Object in r.pieces:
			p.mi.queue_free()
		bt.map.take_prop(last).queue_free()
		u.queue_free()
		await wait(1)
	say(bad.air.is_empty(), "瓦礫旁邊沒有看不見的牆", "%d 種，離瓦礫超過 %.1f 公尺就被擋住的 %d 種　%s" % [count, AIR, bad.air.size(), "　".join(bad.air)])
	say(bad.tight.is_empty(), "也不會走進瓦礫裡", "穿進去的 %d 種　%s" % [bad.tight.size(), "　".join(bad.tight)])
	say(bad.walk.is_empty(), "在瓦礫旁邊走過去、貼著滑、再走開都順", "有問題 %d 種　%s" % [bad.walk.size(), "　".join(bad.walk)])

## 量一種。seen＝看得到的全部模型，walls＝擋路的那幾個部位
func _check(name_: String, seen: Array, walls: Array, units: Array, bad: Dictionary, kept: Array) -> void:
	ext = 4.0
	for poly: PackedVector2Array in _outline(seen, -9.0, 99.0):
		for v in poly:
			ext = maxf(ext, maxf(absf(v.x), absf(v.y)))
	ext += 3.5
	n = ceili(ext * 2.0 / G)
	var lines := _outline(seen, LOW, HIGH)
	Pits.dig(units)                      # 坑口也看得到，也要擋
	for pit in Pits.all.slice(0, Pits.indoor):
		var hole := PackedVector2Array()
		for v in pit:
			hole.append(v - HOME)
		lines.append(hole)
	var far := _field(lines)
	var solid: Array[PackedVector2Array] = []
	for poly in _outline(walls, LOW, HIGH):
		if not (POSTS.get(name_, []) as Array).any(func(r: Rect2) -> bool: return Array(poly).all(r.has_point)):
			solid.append(poly)
	var near := _field(solid)
	var shut := PackedByteArray()        # 被擋住的格子（隔一格量一次）
	shut.resize(n * n)
	for j in range(0, n, 2):
		for i in range(0, n, 2):
			var b := int(_shut(Vector2(i, j) * G - Vector2(ext, ext), units))
			for k: int in [j * n + i, j * n + mini(i + 1, n - 1), mini(j + 1, n - 1) * n + i, mini(j + 1, n - 1) * n + mini(i + 1, n - 1)]:
				shut[k] = b
	var open := _reach(far, PAD)
	var air := [0.0, 0]
	var close := [99.0, 0]
	for k in n * n:
		if shut[k]:
			if open[k] and far[k] - PAD > air[0]:
				air = [far[k] - PAD, k]
		elif near[k] < close[0]:
			close = [near[k], k]
	if KEEP.has(name_):
		kept.append("%s %.1f 公尺，%s" % [name_, air[0], KEEP[name_][1]])
	if air[0] > (KEEP[name_][0] if KEEP.has(name_) else AIR):
		bad.air.append("%s %.1f 公尺，在 %s" % [name_, air[0], _at(air[1])])
	if close[0] < TIGHT:
		bad.tight.append("%s 離牆 %.2f 公尺，在 %s" % [name_, close[0], _at(close[1])])
	for radius: float in [1.5, 2.6]:         # 座機、戰車
		var gap := radius * 0.85
		var fault := _walk(units, radius, near, gap - (PAD - TIGHT), _clear(_reach(far, gap - (PAD - TIGHT))))
		if fault != "":
			bad.walk.append("%s（%s）%s" % [name_, "座機" if radius < 2.0 else "戰車", fault])

## 現在站的地方離牆多遠：格子之間內插，不要四捨五入到格子上
func _between(near: PackedFloat32Array) -> float:
	var at := (_here() + Vector2(ext, ext)) / G
	var i := floori(at.x)
	var j := floori(at.y)
	if i < 0 or j < 0 or i >= n - 1 or j >= n - 1:
		return INF
	return lerpf(lerpf(near[j * n + i], near[j * n + i + 1], at.x - i), lerpf(near[(j + 1) * n + i], near[(j + 1) * n + i + 1], at.x - i), at.y - j)

## 走進炸平的空地中間以後，36 個方向裡有沒有哪一個走得出去（直直走 4 秒）
func _exits(units: Array, radius: float) -> bool:
	var from := _here()
	for a in 36:
		var dir := Vector2.RIGHT.rotated(a * TAU / 36.0)
		_stand(from)
		for k in 120:
			me.last_pos = me.pos
			me.vel = Vector3(dir.x, 0, dir.y) * 5.4
			me.pos += me.vel * DT
			Mover.block(me, radius, bt.map, units, DT)
		if _here().distance_to(from) >= 8.0:
			return true
	return false

## 中心 1 公尺內有沒有哪一格是走得到的
func _clear(open: PackedByteArray) -> bool:
	for j in range(-8, 9):
		for i in range(-8, 9):
			if Vector2(i, j).length() * G < 1.0 and open[(n / 2 + j) * n + n / 2 + i]:
				return true
	return false

## 從 36 個方向走向中心 4 秒（擋住了就會貼著牆滑），再往外走 4 秒。一路上離牆都不能近過 tight；
## clear＝照看得到的東西量，中心本來就走得到（導彈井炸光以後只剩平的地坪）
func _walk(units: Array, radius: float, near: PackedFloat32Array, tight: float, clear: bool) -> String:
	for a in 36:
		var dir := Vector2.RIGHT.rotated(a * TAU / 36.0)
		_stand(dir * (ext + 1.0))
		for leg: float in [-1.0, 1.0]:
			var from := Vector2(me.pos.x, me.pos.z) - HOME
			for k in 120:
				var was := me.pos
				var step := (-(Vector2(me.pos.x, me.pos.z) - HOME)).normalized() if leg < 0.0 else dir
				me.vel = Vector3(step.x, 0, step.y) * 5.4
				me.pos += me.vel * DT
				me.last_pos = was
				Mover.block(me, radius, bt.map, units, DT)
				if was.distance_to(me.pos) > 0.5:
					return "%d 度方向在 %s 被彈開 %.1f 公尺" % [a * 10, _here(), was.distance_to(me.pos)]
				var gap := _between(near)
				if gap < tight:
					return "%d 度方向走進牆裡，在 %s 離牆只剩 %.2f 公尺" % [a * 10, _here().snapped(Vector2.ONE * 0.1), gap]
				if leg < 0.0 and _here().length() < 1.0 and not clear:
					return "%d 度方向走得進中心" % (a * 10)
			if leg > 0.0 and _here().distance_to(from) < 8.0 and not (clear and _exits(units, radius)):
				return "%d 度方向走不開，停在 %s" % [a * 10, _here().snapped(Vector2.ONE * 0.1)]
	return ""

## 教堂鐘樓旁邊的凹處：站在那裡把教堂打垮
func _falling() -> void:
	for i in bt.map.props.size():
		var node: Node3D = bt.map.props[i]
		if not (node is MeshInstance3D and (node as MeshInstance3D).mesh.resource_path.ends_with("/church.res")):
			continue
		var p: Dictionary = bt.map.prop_info[i]
		var at := node.global_transform * Vector3(4.2, 0, -8.3)
		me.pos = Vector3(at.x, Gfx.height(at.x, at.z), at.z)
		me.last_pos = me.pos
		me.vel = Vector3.ZERO
		Mover.block(me, 1.5, bt.map, [], DT)
		var kept := me.pos.distance_to(at) < 0.6
		bt.combat.hit_prop(i, Vector3(p.x, base + 1.0, p.z), 9999.0, true, false, Vector3.RIGHT)
		var ruin: Dictionary = bt.map.prop_info[-1]
		var jump := 0.0
		var start := me.pos
		for k in 90:                     # 一邊往房子走一邊被擠出來，也不能走進瓦礫裡
			var was := me.pos
			me.vel = (Vector3(p.x, 0, p.z) - Vector3(me.pos.x, 0, me.pos.z)).normalized() * (5.4 if k > 45 else 0.0)
			me.pos += me.vel * DT
			me.last_pos = was                # 和遊戲裡一樣：上一格停下來的位置
			Mover.block(me, 1.5, bt.map, [], DT)
			jump = maxf(jump, Vector2(me.pos.x - was.x, me.pos.z - was.z).length())
		var mound := (bt.map.props[-1] as Node3D).global_transform.affine_inverse() * me.pos
		var box: AABB = ruin.box
		var out := maxf(maxf(box.position.x - mound.x, mound.x - box.end.x), maxf(box.position.z - mound.z, mound.z - box.end.z))
		say(kept and jump < 0.5 and out > 1.0, "房子垮的時候，站在鐘樓旁邊凹處的座機被慢慢擠開", "原本站得進去：%s、一格最多移動 %.2f 公尺、總共 %.1f 公尺、最後離瓦礫 %.1f 公尺" % ["是" if kept else "否", jump, start.distance_to(me.pos), out])
		return

func _here() -> Vector2:
	return Vector2(me.pos.x, me.pos.z) - HOME

func _at(k: int) -> Vector2:
	return (Vector2(k % n, k / n) * G - Vector2(ext, ext)).snapped(Vector2.ONE * 0.1)

func _stand(p: Vector2) -> void:
	me.pos = Vector3(HOME.x + p.x, base, HOME.y + p.y)
	me.last_pos = me.pos
	me.vel = Vector3.ZERO

func _shut(p: Vector2, units: Array) -> bool:
	_stand(p)
	Mover.block(me, 1.5, bt.map, units, DT)
	return _here().distance_to(p) > 0.002

# ───────────── 看得到的牆 ─────────────

## 離地 lo～hi 公尺之間的面，投影到地上
func _outline(meshes: Array, lo: float, hi: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for mi: MeshInstance3D in meshes:
		var fs := mi.global_transform * mi.mesh.get_faces()
		for t in range(0, fs.size(), 3):
			var poly := _cut(_cut(PackedVector3Array([fs[t], fs[t + 1], fs[t + 2]]), base + lo, 1.0), base + hi, -1.0)
			if poly.size() > 1:
				var flat := PackedVector2Array()
				for v in poly:
					flat.append(Vector2(v.x, v.z) - HOME)
				out.append(flat)
	return out

func _cut(p: PackedVector3Array, y: float, side: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		var da := (a.y - y) * side
		var db := (b.y - y) * side
		if da >= 0.0:
			out.append(a)
		if (da >= 0.0) != (db >= 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out

## 每一格離最近的牆幾公尺（先把面塗滿格子，再做距離變換）
func _field(polys: Array[PackedVector2Array]) -> PackedFloat32Array:
	var f := PackedFloat32Array()
	f.resize(n * n)
	f.fill(1e6)
	for poly in polys:
		var rows := {}
		for i in poly.size():
			var a := (poly[i] + Vector2(ext, ext)) / G
			var b := (poly[(i + 1) % poly.size()] + Vector2(ext, ext)) / G
			var steps := maxi(1, ceili(a.distance_to(b) * 2.0))
			for k in steps + 1:
				var q := a.lerp(b, float(k) / steps)
				var r: Vector2 = rows.get(roundi(q.y), Vector2(INF, -INF))
				rows[roundi(q.y)] = Vector2(minf(r.x, q.x), maxf(r.y, q.x))
		for y: int in rows:
			if y >= 0 and y < n:
				for x in range(maxi(0, roundi(rows[y].x)), mini(n - 1, roundi(rows[y].y)) + 1):
					f[y * n + x] = 0.0
	for j in n:
		_line(f, j * n, 1)
	for i in n:
		_line(f, i, n)
	for k in n * n:
		f[k] = sqrt(f[k]) * G
	return f

## 一排格子的平方距離變換（Felzenszwalb 與 Huttenlocher 的下包絡線做法）
func _line(f: PackedFloat32Array, from: int, step: int) -> void:
	var g := PackedFloat32Array()
	g.resize(n)
	for q in n:
		g[q] = f[from + q * step]
	var v := PackedInt32Array()
	v.resize(n)
	var z := PackedFloat32Array()
	z.resize(n + 1)
	z[0] = -INF
	z[1] = INF
	var k := 0
	for q in range(1, n):
		var x := 0.0
		while true:
			x = ((g[q] + q * q) - (g[v[k]] + v[k] * v[k])) / (2.0 * q - 2.0 * v[k])
			if x > z[k]:
				break
			k -= 1
		k += 1
		v[k] = q
		z[k] = x
		z[k + 1] = INF
	k = 0
	for q in n:
		while z[k + 1] < q:
			k += 1
		f[from + q * step] = (q - v[k]) * (q - v[k]) + g[v[k]]

## 從外面走得到的格子（離牆都要有 gap 公尺）：被圍住的室內、進不去的窄縫不算
func _reach(f: PackedFloat32Array, gap: float) -> PackedByteArray:
	var open := PackedByteArray()
	open.resize(n * n)
	open[0] = 1
	var todo := PackedInt32Array([0])
	while not todo.is_empty():
		var k := todo[-1]
		todo.resize(todo.size() - 1)
		var x := k % n
		for m: int in [k - 1 if x > 0 else -1, k + 1 if x < n - 1 else -1, k - n, k + n]:
			if m >= 0 and m < n * n and not open[m] and f[m] >= gap:
				open[m] = 1
				todo.append(m)
	return open
