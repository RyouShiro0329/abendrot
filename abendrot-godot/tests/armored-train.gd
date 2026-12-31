extends "res://tests/battle_case.gd"
# 武裝列車巡邏（battle/armored_train.gd，隨機事件 train）。--case=名稱（可以用逗號分開好幾段）只跑那幾段，整份跑完要兩分多鐘，回歸測試分四場同時跑：
#   run    什麼時候會來：送葬列車還在跑就不來，被毀了才來；從遠處進場；沿正線巡邏時每一節都在軌道上、間距固定；不會穿過送葬列車的殘骸；第一列還在就沒有第二列
#   fight  交戰會停在射程內開火；打掉中間一節，後面的脫鉤停下、前面繼續跑；打掉車頭，整列慢慢滑停
#   leave  時間到就開回路線端點離場，單位清乾淨；車輛停在軌道上會停在前面（座機不算，見 train-strike.gd）
#   bend   自己做的急彎路線（半徑 45 公尺）；放不下的短路線不會觸發
#   ring   繞回同一段軌道的環線：不會穿過自己脫鉤留下的車廂
#   map    地圖上真正的每一條路線都走得過；座機在各處都有地方進場
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/armored-train.gd -- --norotate --battle --seed=3 --nocine --at=40,420 --grace=999 --allopt --case=run

const OFF := 0.3                 # 離軌道中心最多幾公尺

var told := []                   # 戰場訊息

func cases() -> void:
	bt.combat.announced.connect(func(t: String): told.append(t))
	bt.events._deck._left = INF              # 不要讓別的隨機事件插進來
	var real := MapGeo.routes
	for c: String in ["run", "fight", "leave", "bend", "ring", "map"]:
		if not DevArgs.has("case") or c in DevArgs.text("case").split(","):
			if c != "map":
				MapGeo.routes = [{"n": "正線", "q": MapGeo.rail}]      # 送葬列車跑的那一段：地圖加了別的路線，下面量的距離也不會變
			await call("case_" + c)
			MapGeo.routes = real

# ---- 量車廂 ----

func _train() -> ArmoredTrain:
	return bt.events._train if is_instance_valid(bt.events._train) else null

func _cars() -> Array:
	var out := []
	for r: ArmoredTrain.Rake in _train().rakes:
		out.append_array(r.cars)
	return out

## 每一節的車輪各往前滾了多遠
func _rolled() -> Array:
	return _cars().map(func(c: ArmoredTrain.Car) -> float: return c.unit._wheels.gears[0].far.x)

## 這一節離軌道中心多遠（直接拿路線的折線量，不經過 RailPath）
func _off(u: Unit, line: Array) -> float:
	var p := Vector2(u.pos.x, u.pos.z)
	var best := INF
	for i in line.size() - 1:
		var a := Vector2(line[i][0], line[i][1])
		var b := Vector2(line[i + 1][0], line[i + 1][1])
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return best

## 車身的俯視輪廓（凸多邊形，車廂自己的座標），照模型真正的頂點量。
## 兩端伸出來的緩衝器與連結器不算：過彎時內側的緩衝器本來就會互相壓縮，要看的是車體有沒有撞在一起。
const BUFFERS := 0.5             # 緩衝器與連結器伸出車體端面多少（建模時的尺寸，見 abendrot-game/pzug.py）
var _shapes := {}
func _shape(u: Unit) -> PackedVector2Array:
	var id := str(u.data.get("sub", u.data.get("eid", "")))
	if not _shapes.has(id):
		var pts := PackedVector2Array()
		var into: Transform3D = (u.get_node(u.data.root) as Node3D).global_transform.affine_inverse()
		var end := RailTraffic.half(u) - BUFFERS
		for m in u.hull().meshes:
			var x: Transform3D = into * m.global_transform
			for v in m.mesh.get_faces():
				var q := x * v
				if absf(q.z) <= end:
					pts.append(Vector2(q.x, q.z))
		_shapes[id] = Geometry2D.convex_hull(pts)
	return _shapes[id]

func _box(u: Unit, inset := 0.0) -> PackedVector2Array:
	var f := Vector2(sin(u.yaw), cos(u.yaw))
	var s := Vector2(f.y, -f.x)
	var out := PackedVector2Array()
	for q in _shape(u):
		var k := 1.0 - inset / maxf(q.length(), 0.1)
		out.append(Vector2(u.pos.x, u.pos.z) + (s * q.x + f * q.y) * k)
	return out

## 兩節車廂的輪廓（各往內縮 inset 公尺）有沒有重疊
func _touch(a: Unit, b: Unit, inset := 0.0) -> bool:
	return a.pos.distance_to(b.pos) < 14.0 and not Geometry2D.intersect_polygons(_box(a, inset), _box(b, inset)).is_empty()

## 跟著看 t 秒，回傳 {off 最遠離軌道多少, gap 相鄰兩節間距最多變多少, jump 一幀最多移動幾公尺, rate 最大加減速, fast 最快, hit 有沒有兩節重疊, level 車廂中心離軌面高度最多差多少}
func _watch(t: float, line: Array, stop := Callable()) -> Dictionary:
	var out := {"off": 0.0, "gap": 0.0, "jump": 0.0, "rate": 0.0, "fast": 0.0, "hit": false, "level": 0.0, "t": 0.0, "far": INF}
	var base := {}
	var last := {}
	var speed := {}
	for i in roundi(t * 30.0):
		await process_frame
		out.t += 1.0 / 30.0
		if not is_instance_valid(_train()) or (stop.is_valid() and stop.call()):
			break
		for r: ArmoredTrain.Rake in _train().rakes:
			for k in r.cars.size():
				var u: Unit = r.cars[k].unit
				out.off = maxf(out.off, _off(u, line))
				out.level = maxf(out.level, absf(u.pos.y - Gfx.height(u.pos.x, u.pos.z) - 0.3))
				out.far = minf(out.far, u.pos.distance_to(bt.player.pos))
				if last.has(u):
					out.jump = maxf(out.jump, u.pos.distance_to(last[u]))
				last[u] = u.pos
				if k > 0:
					var o: Unit = r.cars[k - 1].unit
					var gap := absf(r.cars[k].behind - r.cars[k - 1].behind)
					var chord := u.pos.distance_to(o.pos)
					out.gap = maxf(out.gap, absf(chord - gap))
					out.hit = out.hit or _touch(u, o, 0.1)
			if speed.has(r):
				out.rate = maxf(out.rate, absf(r.v - speed[r]) * 30.0)
			speed[r] = r.v
			out.fast = maxf(out.fast, absf(r.v))
	return out

func _steady(m: Dictionary, what: String) -> void:
	say(m.off <= OFF, what + "：每一節都在軌道上", "離軌道中心最遠 %.2f 公尺" % m.off)
	say(m.level <= 0.3, what + "：車輪貼著軌面", "高低最多差 %.2f 公尺" % m.level)
	say(m.gap <= 0.25 and not m.hit, what + "：間距固定、車身不重疊", "間距最多差 %.2f 公尺" % m.gap)
	say(m.jump <= 0.35 and m.rate <= 2.6 and m.fast <= 7.01, what + "：速度像火車", "最快每秒 %.1f 公尺，加減速最多每秒 %.1f" % [m.fast, m.rate])

## 把場上的列車收乾淨，送葬列車與它的殘骸也拿走，每一段各自從空的鐵路開始
func _clear() -> void:
	if is_instance_valid(_train()):
		for r: ArmoredTrain.Rake in _train().rakes.duplicate():
			for c: ArmoredTrain.Car in r.cars.duplicate():
				_train()._retire(r, c)
		_train().queue_free()
	for u: Unit in (bt.combat.units + bt.combat.wrecks).filter(func(x: Unit) -> bool: return RailTraffic.on_rails(x) and not Spec.of(x).get("stat", false)):
		bt.combat.units.erase(u)
		bt.combat.wrecks.erase(u)
		bt.ai.leave(u)
		u.queue_free()
	await wait(2)

func _move(x: float, z: float) -> void:
	bt.player.place(x, z, bt.player.yaw)

func _send() -> bool:
	var ok: bool = bt.events.can("train")
	if ok:
		bt.events._run("train")
		await wait(1)
	return ok and is_instance_valid(_train())

# ---- 各段 ----

func case_run() -> void:
	var tz := nearest("tz")
	say(tz != null and not bt.events.can("train"), "送葬列車還在跑，就不會再來一列", "")
	if tz == null:
		return
	bt.combat.kill(tz, false)
	_move(90.0, 470.0)               # 出發的地方剛好在鐵軌上，讓開
	await wait(5)
	told.clear()
	var ok: bool = await _send()
	say(ok, "送葬列車被毀之後才會來", "")
	if not ok:
		return
	var t := _train()
	var me: Vector3 = bt.player.pos
	var near := INF
	for c: ArmoredTrain.Car in _cars():
		near = minf(near, c.unit.pos.distance_to(me))
	var end := t.path.length if t.face < 0.0 else 0.0
	say(near >= 200.0, "從遠處進場", "最近的一節離座機 %.0f 公尺" % near)
	say(absf(absf(end - t._lead(t.rakes[0], -t.face)) - 1.0) < 1.0, "車尾從路線的端點進來", "")
	say(_cars().size() >= 3 and _cars().size() <= 5, "車頭拖著 2～4 節", "%d 節" % (_cars().size() - 1))
	say(told.size() == 1 and "武裝列車" in str(told[0]), "開進來時說一句", str(told))
	say(not bt.events.can("train"), "第一列還在，就沒有第二列", "")
	var line: Array = MapGeo.routes[0].q
	var r: ArmoredTrain.Rake = t.rakes[0]
	var from := r.at
	var was := _rolled()
	var m := await _watch(25.0, line)
	_steady(m, "沿正線巡邏")
	say(m.fast > 6.0, "跑得起來", "最快每秒 %.1f 公尺" % m.fast)
	var went := absf(r.at - from)
	var rolls := range(was.size()).map(func(i: int) -> float: return _rolled()[i] - was[i])
	say(went > 50.0 and rolls.all(func(k: float) -> bool: return absf(k - went) < went * 0.02), "每一節的車輪都照走過的距離往前滾", "列車走了 %.1f 公尺，車輪滾了 %s 公尺" % [went, ", ".join(rolls.map(func(k: float) -> String: return "%.1f" % k))])
	# 省時間：直接挪到離送葬列車的殘骸 100 公尺的地方
	r.at = t.path.near(tz.pos.x, tz.pos.z) - t.face * 100.0
	r.v = 7.0 * t.face
	await wait(8)
	var gap := [INF]
	m = await _watch(24.0, line, func() -> bool:
		for c: ArmoredTrain.Car in _cars():
			if _touch(c.unit, tz):
				gap[0] = -1.0
			gap[0] = minf(gap[0], c.unit.pos.distance_to(tz.pos) - c.half - RailTraffic.half(tz))
		return false)
	say(m.off <= OFF and not m.hit, "停車時每一節還在軌道上、不重疊", "離軌道中心最遠 %.2f 公尺" % m.off)
	say(m.rate <= 1.05, "看得到的障礙會提早煞車，不必急煞", "加減速最多每秒 %.2f" % m.rate)
	say(gap[0] > 0.0 and gap[0] < 8.0, "開到送葬列車的殘骸前面停住", "最近時車頭離殘骸 %.1f 公尺" % gap[0])
	var turned := false
	for i in 600:
		if turned:
			break
		await process_frame
		turned = t.rakes[0].v * t.face < 0.0
	say(turned, "停一下再倒車往回走", "")
	was = _rolled()
	from = r.at
	await seconds(3.0)
	say(range(was.size()).all(func(i: int) -> bool: return absf(was[i] - _rolled()[i] - absf(r.at - from)) < 0.1) and absf(r.at - from) > 0.5, "倒車時車輪倒著滾", "倒退 %.1f 公尺" % absf(r.at - from))

func case_fight() -> void:
	await _clear()
	var line: Array = MapGeo.routes[0].q
	say(await _send(), "空的鐵路上來得了一列", "")
	var t := _train()
	var r: ArmoredTrain.Rake = t.rakes[0]
	# 省時間：直接把整列挪到離座機 180 公尺的地方，座機站在鐵軌旁邊 25 公尺
	var here := t.path.near(bt.player.pos.x, bt.player.pos.z)
	r.at = here - t.face * 180.0
	var p := t.path.at(here)
	_move(p.x - 25.0, p.y)
	bt.ai.grace = 0.0
	bt.ai.alert(r.cars[0].unit)
	var shots := {}
	var hp := func() -> float:
		var out := 0.0
		for k in bt.player.parts:
			out += (bt.player.parts[k] as Part).hp
		return out
	var before: float = hp.call()
	var m := await _watch(40.0, line, func() -> bool:
		for c: ArmoredTrain.Car in r.cars:
			var b: EnemyAI.Brain = bt.ai.brain(c.unit)
			if b and (b.shots > 0 or b.cooldown > 5.0):
				shots[c.sub] = true
		_mend()
		return false)
	_steady(m, "交戰中")
	say(shots.has("G") and (shots.has("F") or shots.has("L")), "交戰會開火", "開過火的：%s" % str(shots.keys()))
	var d := t.path.at(t._middle(r)).distance_to(Vector2(bt.player.pos.x, bt.player.pos.z))
	say(absf(r.v) < 0.1 and d < 120.0 and d > 30.0, "停在射程內打", "整列中間離座機 %.0f 公尺，每秒 %.1f 公尺" % [d, r.v])
	# 打掉中間一節：讓它先跑起來再打
	bt.ai.grace = 999.0
	t.squad.fighting = false
	_move(p.x - 160.0, p.y)
	await _watch(12.0, line)
	var cut: int = 2 if r.cars.size() > 3 else 1
	var hurt: Unit = r.cars[cut].unit
	var before_v := absf(r.v)
	var n := r.cars.size()
	bt.combat.break_part(hurt.hull(), Vector3.FORWARD)
	await wait(2)
	say(not hurt.alive and t.rakes.size() == 2 and r.cars.size() == cut and t.rakes[1].cars.size() == n - cut, "打掉第 %d 節，它和後面的脫鉤" % cut, "前面 %d 節、後面 %d 節" % [r.cars.size(), t.rakes[1].cars.size() if t.rakes.size() > 1 else 0])
	if t.rakes.size() < 2:
		return
	var rest: ArmoredTrain.Rake = t.rakes[1]
	m = await _watch(14.0, line)
	_steady(m, "脫鉤之後")
	say(before_v > 2.0 and rest.v == 0.0, "脫鉤的後半列停下", "脫鉤時每秒 %.1f 公尺" % before_v)
	say(absf(r.v) > 2.0, "前面的繼續跑", "每秒 %.1f 公尺" % r.v)
	# 打掉車頭
	var v0 := absf(r.v)
	bt.combat.break_part(r.cars[0].unit.hull(), Vector3.FORWARD)
	await wait(2)
	say(absf(r.v) > v0 * 0.8, "車頭毀掉不是瞬間停住", "每秒 %.1f 公尺" % r.v)
	m = await _watch(24.0, line, func() -> bool: return r.v == 0.0)
	say(r.v == 0.0 and m.t > 3.0, "車頭毀掉後整列慢慢滑停", "滑了 %.0f 秒" % m.t)
	say(m.off <= OFF and not m.hit, "殘骸還在軌道上", "離軌道中心最遠 %.2f 公尺" % m.off)
	say(not bt.events.busy("train"), "失去動力的列車不算還在巡邏", "")

## 座機一直補好：這裡看的是列車的動作，不是打不打得贏
func _mend() -> void:
	for k in bt.player.parts:
		var p: Part = bt.player.parts[k]
		if p.alive:
			p.hp = p.max_hp

func case_leave() -> void:
	await _clear()
	bt.ai.grace = 999.0
	var units: int = bt.combat.units.size()
	say(await _send(), "空的鐵路上來得了一列", "")
	var t := _train()
	var line: Array = MapGeo.routes[0].q
	var r: ArmoredTrain.Rake = t.rakes[0]
	var mine: Array = r.cars.map(func(c: ArmoredTrain.Car) -> Unit: return c.unit)
	# 一台自己人的車停在軌道正中間、車頭前面 90 公尺（座機不算：列車不為它煞車，見 tests/train-strike.gd）
	var p := t.path.at(r.at + t.face * 90.0)
	_move(p.x + 60.0, p.y)
	var truck: Unit = bt.spawn("mob_pz3", p.x, p.y, 0.0)
	bt.combat.units.append(truck)
	var m := await _watch(22.0, line)
	var gap: float = r.cars[0].unit.pos.distance_to(truck.pos) - r.cars[0].half
	say(gap > 1.0 and gap < 12.0, "車輛停在軌道上，停在前面", "車頭離它 %.1f 公尺" % gap)
	truck.place(p.x + 60.0, p.y, 0.0)
	await _watch(6.0, line)
	# 巡邏時間到。那台車停在它要走的那一頭前面：停下來等，等不到就改走另一頭
	t._quiet = ArmoredTrain.QUIET + 1.0
	await seconds(0.5)
	var out := t._out
	p = t.path.at(t._lead(r, out) + out * 25.0)
	truck.place(p.x, p.y, 0.0)
	await _watch(24.0, line, func() -> bool: return t._out == -out)
	say(t.leaving and t._out == -out, "離場時有車輛擋在軌道上，等一下就改走另一頭", "")
	bt.combat.units.erase(truck)
	truck.queue_free()
	# 開進終點站：停在止衝擋前面，座機離得夠遠看不到了才收掉
	_move(p.x + 90.0, p.y)
	told.clear()
	r.at = t.path.length * (1.0 if out < 0.0 else 0.0) + out * 90.0      # 省時間：直接挪到快到的地方
	m = await _watch(30.0, line)
	say(m.off <= OFF, "開進終點站一路都在軌道上", "離軌道中心最遠 %.2f 公尺" % m.off)
	say(_gone(t, mine, units), "進了終點站就收掉，單位清乾淨", "花了 %.0f 秒，原本 %d 台，現在 %d 台" % [m.t, units, bt.combat.units.size()])
	say(told.any(func(x: String) -> bool: return "駛離" in x), "離場說一句", str(told))
	# 再來一列，這次從地圖邊緣出去：開到邊緣的一節先消失，不是整列一起不見
	say(await _send(), "走了之後還可以再來", "")
	t = _train()
	r = t.rakes[0]
	var again: Array = r.cars.map(func(c: ArmoredTrain.Car) -> Unit: return c.unit)
	var edge := t.path.length if RailTraffic.leaves_map(t.path, true) else 0.0
	r.at += (edge + (60.0 if edge == 0.0 else -60.0)) - t._middle(r)      # 不管是從哪一頭來的，都擺到地圖邊緣前面
	t._met = true
	t._quiet = ArmoredTrain.QUIET + 1.0
	var steps := {}
	m = await _watch(50.0, line, func() -> bool:
		steps[r.cars.size()] = true
		return false)
	say(_gone(t, again, units) and steps.size() >= again.size(), "從地圖邊緣出去，一節一節收掉", "花了 %.0f 秒，場上節數依序：%s" % [m.t, str(steps.keys())])
	await seconds(13.0)
	say(mine.all(func(x: Variant) -> bool: return not is_instance_valid(x)), "車廂真的刪掉了", "")

## 整列都離開戰場了
func _gone(t: Variant, mine: Array, units: int) -> bool:
	return (not is_instance_valid(t) or (t as ArmoredTrain).rakes.is_empty()) and bt.combat.units.size() == units and mine.all(func(x: Variant) -> bool: return not is_instance_valid(x) or (not bt.combat.units.has(x) and bt.ai.brain(x) == null))

## 圓弧：圓心、半徑、從幾度到幾度（弧度），每 step 公尺一點
static func _arc(c: Vector2, r: float, a: float, b: float, step := 3.0) -> Array:
	var out := []
	var n := maxi(2, ceili(absf(b - a) * r / step))
	for i in n + 1:
		var q := lerpf(a, b, float(i) / n)
		out.append([c.x + cos(q) * r, c.y + sin(q) * r])
	return out

func case_bend() -> void:
	await _clear()
	# 太短：比最短的一列加上可以跑的距離還短
	MapGeo.routes = [{"n": "短", "q": [[500, 700], [500, 820]]}]
	say(not bt.events.can("train"), "放不下整列的短路線不觸發", "120 公尺")
	MapGeo.routes = []
	say(not bt.events.can("train"), "沒有路線也不會出錯", "")
	# 急彎：北面進來，兩個方向相反、半徑 45 公尺的半圓，再往西出去。座機放在很遠的地方
	_move(-500.0, -300.0)
	var bend: Array = [[300.0, 945.0], [300.0, 800.0]]
	bend.append_array(_arc(Vector2(345.0, 800.0), 45.0, PI, TAU))
	bend.append_array(_arc(Vector2(435.0, 800.0), 45.0, PI, 0.0))
	bend.append([480.0, 600.0])
	MapGeo.routes = [{"n": "急彎", "q": bend}]
	var ok: bool = await _send()
	say(ok, "急彎路線來得了", "")
	if ok:
		var m := await _watch(56.0, bend)
		say(m.off <= OFF, "急彎：每一節都在軌道上", "離軌道中心最遠 %.2f 公尺（半徑 45 公尺）" % m.off)
		say(m.gap <= 0.4 and not m.hit, "急彎：間距固定、車身不重疊", "直線間距最多差 %.2f 公尺" % m.gap)
		say(m.jump <= 0.35, "急彎：沒有跳動", "一幀最多移動 %.2f 公尺" % m.jump)
	await _clear()

func case_ring() -> void:
	await _clear()
	# 從北面進來，繞一圈（半徑 60 公尺）回到同一段軌道，再從北面出去
	var ring: Array = [[-500.0, 945.0], [-500.0, 800.0]]
	ring.append_array(_arc(Vector2(-440.0, 800.0), 60.0, PI, TAU + PI))
	ring.append([-500.0, 945.0])
	MapGeo.routes = [{"n": "環線", "q": ring}]
	_move(300.0, -300.0)
	var ok: bool = await _send()
	say(ok, "環線來得了", "")
	if ok:
		var t := _train()
		var r: ArmoredTrain.Rake = t.rakes[0]
		var m := await _watch(8.0, ring)
		var lost: Unit = r.cars[-1].unit
		bt.combat.break_part(lost.hull(), Vector3.FORWARD)      # 最後一節留在環線的入口，車頭繞一圈回來會碰到它
		r.at += t.face * 260.0           # 省時間：車頭直接到對面
		await wait(8)
		var crash := [false]
		var stop := func() -> bool:
			for a: ArmoredTrain.Car in r.cars:
				for o: ArmoredTrain.Rake in t.rakes:
					if o != r and o.cars.any(func(c: ArmoredTrain.Car) -> bool: return _touch(a.unit, c.unit, 0.1)):
						crash[0] = true
			return r.v == 0.0
		m = await _watch(45.0, ring, stop)
		var left: Unit = t.rakes[1].cars[0].unit
		var near := left.pos.distance_to(r.cars[0].unit.pos)
		for c: ArmoredTrain.Car in t.rakes[1].cars:
			near = minf(near, c.unit.pos.distance_to(r.cars[0].unit.pos))
		say(m.off <= OFF and not crash[0] and near < 16.0 and absf(r.v) < 0.1, "環線：繞回來停在自己脫鉤留下的車廂前面，不會穿過去", "中心相距 %.1f 公尺" % near)
	await _clear()

## 地圖上真正的每一條路線：不等它開，直接把整列一段一段擺過去量
func case_map() -> void:
	await _clear()
	var real := MapGeo.routes
	_move(-300.0, -650.0)
	for route: Dictionary in real:
		MapGeo.routes = [route]
		if not await _send():
			say(false, "路線「%s」來得了" % route.n, "")
			continue
		var t := _train()
		t.set_process(false)
		var r: ArmoredTrain.Rake = t.rakes[0]
		var off := 0.0
		var hits := 0
		var steep := 0.0
		var back: float = r.cars[-1].behind + r.cars[-1].half
		var s := back
		while s < t.path.length - r.cars[0].half:
			r.at = s if t.face > 0.0 else t.path.length - s
			t._seat(r, 0.0)
			for k in r.cars.size():
				var u: Unit = r.cars[k].unit
				off = maxf(off, _off(u, route.q))
				steep = maxf(steep, absf(u.tilt_target.x))
				if k > 0 and _touch(u, r.cars[k - 1].unit, 0.05):
					hits += 1
			s += 3.0
		var open := RailTraffic.room(t.path, 0.0, 1.0, t.path.length, RailTraffic.bodies(bt.combat, t._mine(), true))
		say(off <= OFF and hits == 0 and steep < 0.06, "路線「%s」整條都走得過" % route.n, "%.0f 公尺，離軌道中心最遠 %.2f 公尺，最陡 %.1f%%" % [t.path.length, off, tan(steep) * 100.0])
		say(open >= t.path.length, "路線「%s」沒有被停著的列車砲擋住" % route.n, "")
		await _clear()
	MapGeo.routes = real
	for at: Array in [["灘頭", -100.0, -560.0], ["科勒維", 60.0, -420.0], ["前進卸貨場", 100.0, 200.0], ["機場", -420.0, 380.0], ["河西村", 440.0, -60.0], ["北面", 60.0, 780.0]]:
		_move(at[1], at[2])
		var how := ArmoredTrain.plan(bt.combat)
		say(not how.is_empty(), "座機在%s時有地方進場" % at[0], "" if how.is_empty() else "從%s，%s" % [RailTraffic.side(how.path, how.tail), "地圖外面" if RailTraffic.leaves_map(how.path, how.tail) else "終點站"])
