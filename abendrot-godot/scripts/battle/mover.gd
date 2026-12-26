class_name Mover
extends RefCounted
## 擋路判定（照舊版）：地圖邊界、場景物件、其他單位、深水、爬不上去的陡坡。
## 矮坎（反戰車壕、河岸）：履帶與輪子上不去，有腿的慢慢爬得上去。以前一律擋住，座機走下反戰車壕就出不來（主人 2026-12-26 回報）。
## 用法：單位這一幀移動完之後呼叫 Mover.block()，它會把單位推回可以站的位置。

const BANK := 4.6                # 4 公尺內高低差在這以下算矮坎（反戰車壕連土堆最多 4.5 公尺，海崖 6～30 公尺）
const CLIMB := 0.5               # 爬矮坎的速度剩幾成

## 上一次呼叫 block 時正頂著、還沒磨壞的線狀障礙物（樹籬、鐵絲網…）的序號；沒有是 -1
static var pushed := -1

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
	for i in map.props_near(u.pos.x, u.pos.z):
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
		if absf(dx) > 8.0 or absf(dz) > 8.0:
			continue
		var d := maxf(Vector2(dx, dz).length(), 0.001)
		var m: float = radius * 0.75 + p.r
		if d >= m:
			continue
		if p.kind != "solid" and p.kind != "drum" and p.kind != "truck" and moving > 1.0:
			broken.append(i)                         # 小樹、木樁之類：直接撞倒
			continue
		u.pos.x += dx / d * (m - d)
		u.pos.z += dz / d * (m - d)
	for o: Unit in units:                            # 其他單位與殘骸
		if o == u or not is_instance_valid(o) or (o.data.get("air", false) and o.alive) or (flying and u.alive):
			continue
		var dx := u.pos.x - o.pos.x
		var dz := u.pos.z - o.pos.z
		var d := maxf(Vector2(dx, dz).length(), 1.0)
		var m := radius + (0.6 if o.kind == "z" else 3.4)
		if d < m:
			u.pos.x += dx / d * (m - d)
			u.pos.z += dz / d * (m - d)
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

## 深水進不去；陡坡只擋往上走；太陡的坡（每公尺升高超過 1.1 公尺）沿著邊滑開；矮坎有腿的慢慢爬
static func _cliff(u: Unit, t: TerrainData) -> void:
	var last := u.last_pos if u.last_pos != Vector3.INF else u.pos
	var d := Vector2(u.pos.x - last.x, u.pos.z - last.z).length()
	var flying: bool = u.data.get("air", false)
	if not flying and not u.data.get("amph", false) and t.deep(u.pos.x, u.pos.z) and not t.deep(last.x, last.z):
		u.pos.x = last.x
		u.pos.z = last.z
		u.vel *= 0.3
	if d > 0.0001 and d < 3.0:
		var h0 := t.height(last.x, last.z)
		var rise := t.height(u.pos.x, u.pos.z) - h0
		var wall := rise > 0.005 and t.steep(u.pos.x, u.pos.z) or rise / d > 1.1
		if wall and u.has_legs() and not MapGeo.on_seawall(u.pos.x, u.pos.z) and t.relief(u.pos.x, u.pos.z) <= BANK:
			u.pos.x = lerpf(last.x, u.pos.x, CLIMB)
			u.pos.z = lerpf(last.z, u.pos.z, CLIMB)
		elif t.steep(u.pos.x, u.pos.z) and rise > 0.005:
			u.pos.x = last.x
			u.pos.z = last.z
			u.vel *= 0.3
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
