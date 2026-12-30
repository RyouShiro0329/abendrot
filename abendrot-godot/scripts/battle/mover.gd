class_name Mover
extends RefCounted
## 擋路判定（照舊版）：地圖邊界、場景物件、其他單位、深水、爬不上去的陡坡。
## 矮坎（反戰車壕、河岸）：履帶與輪子上不去，有腿的慢慢爬得上去。以前一律擋住，座機走下反戰車壕就出不來（主人 2026-12-26 回報）。
## 用法：單位這一幀移動完之後呼叫 Mover.block()，它會把單位推回可以站的位置。

const BANK := 4.6                # 4 公尺內高低差在這以下算矮坎（反戰車壕連土堆最多 4.5 公尺，海崖 6～30 公尺）
const CLIMB := 0.5               # 爬矮坎的速度剩幾成

## 上一次呼叫 block 時正頂著、還沒磨壞的線狀障礙物（樹籬、鐵絲網…）的序號；沒有是 -1
static var pushed := -1

const BUILDING_EIDS := ["c677", "h669", "r667", "m272", "fcp", "ost", "battgen", "mgb", "wach", "wachp"]
const SHOVE := 3.0               # 剛摔在旁邊的飛機殘骸、剛垮下來的瓦礫，每秒最多把人擠開幾公尺
const SOLID_PARTS := ["hull", "annex", "gen", "sw", "comp", "wtank"]

## 回傳建築／碉堡每個實體部位各自的擋路外形 [[part_key, 形狀清單], ...]（形狀見 world/footprint.gd）：主體與室外機／發電機房／配電箱各自獨立，不合併成一塊空氣牆
static func _unit_boxes(u: Unit) -> Array:
	if u.has_meta("_obbs"):
		return u.get_meta("_obbs")
	var out: Array = []
	for w: Array in u.data.get("walls", []):         # 外框裡有空地的建築：牆與機具一塊一塊記（tools/import_buildings.gd 的 walls）
		out.append([w[0], [w.slice(1)]])
	if not out.is_empty():
		u.set_meta("_obbs", out)
		return out
	var by_part := {}
	var root := u.get_node_or_null(u.data.root) as Node3D if u.data.get("root") is NodePath else null
	if root:
		var to_root := root.global_transform.affine_inverse()
		for mi: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
			if not is_instance_valid(mi) or not mi.mesh or not mi.is_inside_tree():
				continue
			var pk := str(mi.get_meta("part", ""))
			if not SOLID_PARTS.has(pk):
				continue
			var b := to_root * mi.global_transform * mi.mesh.get_aabb()
			if by_part.has(pk):
				by_part[pk] = (by_part[pk] as AABB).merge(b)
			else:
				by_part[pk] = b
	var file := u.scene_file_path.get_file().get_basename()
	for pk: String in by_part:
		out.append([pk, Footprint.of_part(file, pk, by_part[pk], u.has_meta("ruin"))])
	u.set_meta("_obbs", out)
	return out

## 這個部位的模型是不是已經不在原地了（飛走、整個炸光、垮成瓦礫）
static func _gone(p: Part) -> bool:
	if p.alive and not p.unit.has_meta("ruin"):
		return false
	for m in p.meshes:
		if is_instance_valid(m) and m.visible and p.unit.is_ancestor_of(m):      # 燒黑留在原地的附屋還是牆，走不過去
			return false
	return true

## 把 u 推出矩形外殼（列車砲這類會轉的東西，t 是它現在的位置與方向）。在框內也沿最近那面牆推回外面。
static func _obb_push(u: Unit, radius: float, t: Transform3D, bb: AABB) -> bool:
	if bb.size.x <= 0.01 or bb.size.z <= 0.01:
		return false
	return _push(u, radius, t, Footprint.box(bb))

## 把 u 推出擋路外形，只在水平面上處理。most：這一幀最多推幾公尺。heap：瓦礫切成的細長條
static func _push(u: Unit, radius: float, t: Transform3D, shapes: Array, most := INF, heap := false) -> bool:
	var p := t.affine_inverse() * u.pos
	var here := Vector2(p.x, p.z)
	var free := Footprint.push_heap(here, radius * 0.85, shapes) if heap else Footprint.push(here, radius * 0.85, shapes)
	if free == here:
		return false
	var out := t * Vector3(free.x, p.y, free.y)
	var way := Vector2(out.x - u.pos.x, out.z - u.pos.z).limit_length(most)
	if heap and u.last_pos != Vector3.INF:   # 卡進兩堆瓦礫的夾角：被兩邊推得老遠，不如停在上一格的位置
		var back := Vector2(u.last_pos.x - u.pos.x, u.last_pos.z - u.pos.z)
		var last := t.affine_inverse() * u.last_pos
		if way.length() > back.length() and Footprint.push_heap(Vector2(last.x, last.z), radius * 0.85, shapes) == Vector2(last.x, last.z):
			way = back
	u.pos.x += way.x
	u.pos.z += way.y
	return true

## 要照真正的外框擋、不能只當成一個圓的：建築、碉堡，以及十公尺長的列車車廂（當成圓的話，車廂兩頭站得進去）
## 這個單位是不是蓋在地上的設施（倒下的樹會靠在上面）
static func solid(o: Unit) -> bool:
	return _is_building_unit(o) and not RailTraffic.on_rails(o)

static func _is_building_unit(o: Unit) -> bool:
	return (o.kind != "" and "ygojr".contains(o.kind)) or BUILDING_EIDS.has(str(o.data.get("eid", ""))) or RailTraffic.on_rails(o)

## 回傳被硬擠而耗盡耐久的樹籬／鐵絲網／沙包／石牆的物件序號（沒有就是空的），呼叫的人負責把它打壞
static func block(u: Unit, radius: float, map: GameMap, units: Array, dt: float) -> PackedInt32Array:
	var broken := PackedInt32Array()
	pushed = -1
	var half_x := float(map.info.get("hx", map.info.get("half", 180)))
	var half_z := float(map.info.get("half", 180))
	u.pos.x = clampf(u.pos.x, -half_x, half_x)
	u.pos.z = clampf(u.pos.z, -half_z, half_z)
	var small := u.kind == "z" or u.kind == "n"      # 刺蝟、蜘蛛太小，從灌木底下鑽過去
	var flying: bool = u.data.get("air", false)
	var moving := u.vel.length()
	for i in map.props_near(u.pos.x, u.pos.z, 2):
		var p: Dictionary = map.prop_info[i]
		if p.kind == "flat":
			continue
		var dx: float = u.pos.x - p.x
		var dz: float = u.pos.z - p.z
		if p.has("seg"):                             # 線狀的：樹籬、鐵絲網、沙包牆、石牆
			if absf(dx) < 9.0 and absf(dz) < 9.0 and not small and not flying:
				var hp := float(p.get("hp", 0.0))
				if _wall(u, radius, p, dt, moving):
					broken.append(i)
				elif float(p.get("hp", 0.0)) < hp:
					pushed = i
			continue
		var reach := maxf(8.0, float(p.get("reach", p.r)) + radius + 5.0)
		if absf(dx) > reach or absf(dz) > reach:
			continue
		if p.has("shapes"):                          # 建築：照實際的外形擋
			var most := INF
			if p.has("late") and u.last_pos != Vector3.INF:      # 房子垮成瓦礫時剛好站在旁邊的凹處：慢慢擠開，不會一下子跳出去；自己往裡走的照樣擋住
				most = Vector2(u.pos.x - u.last_pos.x, u.pos.z - u.last_pos.z).length() + SHOVE * dt
			_push(u, radius, map.props[i].global_transform, p.shapes, most, p.has("heap"))
			continue
		var d := maxf(Vector2(dx, dz).length(), 0.001)
		var m: float = radius * 0.75 + float(p.r)
		if d >= m:
			continue
		if p.kind != "solid" and p.kind != "drum" and p.kind != "truck" and moving > 1.0:
			broken.append(i)                         # 小樹、木樁之類：直接撞倒
			continue
		u.pos.x += dx / d * (m - d)
		u.pos.z += dz / d * (m - d)
	for o: Unit in units:                            # 其他單位、建築、工事、室外機與殘骸
		if o == u or not is_instance_valid(o) or (flying and u.alive):
			continue
		var plane: bool = o.data.get("air", false)
		if plane and not o.has_meta("crashed"):      # 還在天上的不擋路，被打下來正往下掉的也一樣（以前打死就算擋路，殘骸從頭上掠過會把座機一路推走幾十公尺）
			continue
		if absf(o.pos.x - u.pos.x) > 42.0 or absf(o.pos.z - u.pos.z) > 42.0:
			continue
		if _is_building_unit(o) and o.data.get("root") is NodePath:
			var rnode := o.get_node_or_null(o.data.root) as Node3D
			if rnode and rnode.is_inside_tree():
				for entry: Array in _unit_boxes(o):
					var pk: String = entry[0]
					if (pk != "hull" or o.has_meta("ruin")) and o.parts.has(pk) and _gone(o.parts[pk]):
						continue                     # 炸光、飛走的部位不再擋路；燒焦但還立在那裡的照樣擋。整座垮掉的由瓦礫擋（fx/collapse.gd）
					_push(u, radius, rnode.global_transform, entry[1])
				continue
		var dx := u.pos.x - o.pos.x
		var dz := u.pos.z - o.pos.z
		var d := maxf(Vector2(dx, dz).length(), 1.0)
		var m := radius + (0.6 if o.kind == "z" else 3.4)
		if d < m:
			var out := m - d
			if plane:                            # 殘骸直接掉在座機旁邊：慢慢擠開，不會一下子跳出去
				out = minf(out, SHOVE * dt)
			u.pos.x += dx / d * out
			u.pos.z += dz / d * out
	if not flying:
		Pits.block(u, radius * 0.7)              # 工事的坑口：走不進去，也就不會掉下去卡住
	_cliff(u, map.terrain_data)
	return broken

## 線狀障礙：推開；可破壞的會被硬擠慢慢磨掉（重型每秒 90、其他 60）。回傳是否磨到壞了
static func _wall(u: Unit, radius: float, p: Dictionary, dt: float, moving: float) -> bool:
	var seg: Array = p.seg
	var a := Vector2(seg[0], seg[1])
	var e := Vector2(seg[2], seg[3]) - a
	var here := Vector2(u.pos.x, u.pos.z)
	var t := clampf((here - a).dot(e) / maxf(e.length_squared(), 0.0001), 0.0, 1.0)
	var q := here - a - e * t
	var d := maxf(q.length(), 0.001)
	var m := radius * 0.75 + 1.0
	if d >= m:
		return false
	u.pos.x += q.x / d * (m - d)
	u.pos.z += q.y / d * (m - d)
	if not p.has("hp") or moving <= 0.5:
		return false
	var heavy: bool = u.is_player or u.kind == "t" or u.kind == "h" or u.data.get("big", false)
	p.hp -= (90.0 if heavy else 60.0) * dt
	return p.hp <= 0.0

## 夾在深水與陡坡中間的河岸（例如海岸線鐵橋西端的路堤腳下）：往上爬不動、往外是深水，會變成走進去就出不來的地方。
## 旁邊幾公尺內有深水時，被陡坡或深水擋下來之後，改找一個大致走平的方向沿著水邊走（斜著上坡最多 GENTLE），不踩進深水。找不到就停在原地。
## 只限水邊：海崖也這樣做的話，貼著崖面橫走會滑到緩坡小徑上，等於翻得過去。
const SHORE := 5.0
const GENTLE := 0.3              # 每公尺升高多少
static func _along(from: Vector3, to: Vector3, t: TerrainData) -> Vector2:
	var at := Vector2(from.x, from.z)
	var wet := range(8).any(func(i: int) -> bool:
		var p := at + Vector2.RIGHT.rotated(i * PI / 4.0) * SHORE
		return t.deep(p.x, p.y))
	if not wet:
		return at
	var h := t.height(at.x, at.y)
	var step := Vector2(to.x, to.z) - at
	for i in range(1, 10):
		for turn: float in [i * 0.2, -i * 0.2]:
			var out := at + step.rotated(turn)
			if t.height(out.x, out.y) - h <= step.length() * GENTLE and not t.deep(out.x, out.y):
				return out
	return at

## 深水進不去；陡坡只擋往上走；太陡的坡（每公尺升高超過 1.1 公尺）沿著邊滑開；矮坎有腿的慢慢爬
static func _cliff(u: Unit, t: TerrainData) -> void:
	var last := u.last_pos if u.last_pos != Vector3.INF else u.pos
	var d := Vector2(u.pos.x - last.x, u.pos.z - last.z).length()
	var flying: bool = u.data.get("air", false)
	if not flying and not u.data.get("amph", false) and t.deep(u.pos.x, u.pos.z) and not t.deep(last.x, last.z):
		var side := _along(last, u.pos, t) if u.has_legs() and t.steep(last.x, last.z) else Vector2(last.x, last.z)
		u.pos.x = side.x
		u.pos.z = side.y
		u.vel *= 0.3
		u.last_pos = u.pos
		return
	if d > 0.0001 and d < 3.0:
		var h0 := t.height(last.x, last.z)
		var rise := t.height(u.pos.x, u.pos.z) - h0
		var wall := rise > 0.005 and t.steep(u.pos.x, u.pos.z) or rise / d > 1.1
		if wall and u.has_legs() and not MapGeo.on_seawall(u.pos.x, u.pos.z) and t.relief(u.pos.x, u.pos.z) <= BANK:
			u.pos.x = lerpf(last.x, u.pos.x, CLIMB)
			u.pos.z = lerpf(last.z, u.pos.z, CLIMB)
		elif t.steep(u.pos.x, u.pos.z) and rise > 0.005:
			var side := _along(last, u.pos, t)
			u.pos.x = side.x
			u.pos.z = side.y
			u.vel *= 0.3 if side == Vector2(last.x, last.z) else 0.8
		else:
			var up := func(x: float, z: float) -> bool: return (t.height(x, z) - h0) / maxf(0.0001, Vector2(x - last.x, z - last.z).length()) > 1.1
			if up.call(u.pos.x, u.pos.z):
				if not up.call(u.pos.x, last.z):
					u.pos.z = last.z
				elif not up.call(last.x, u.pos.z):
					u.pos.x = last.x
				else:
					u.pos.x = last.x
					u.pos.z = last.z
				u.vel *= 0.5
	u.last_pos = u.pos
