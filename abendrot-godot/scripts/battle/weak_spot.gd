class_name WeakSpot
extends RefCounted
## 碉堡、砲廓的弱點：外殼打不穿，要從射口打裡面的砲。鎖定這種目標時由這裡找「從砲口看得到、打掉有用」的部位與確切的瞄準點
## （主人 2026-12-26：沒有明顯弱點的目標只能一直打到沒子彈），battle/targeting.gd 每 0.25 秒問一次。
## 看得到的意思是：砲彈飛到目標前最後那一段不會先撞上它自己的混凝土。被前面的房屋、土坡擋住的（battle/line_of_fire.gd）排到後面：
## 有別的弱點打得到就換別的；只剩被擋住的砲就還是瞄它，準星會寫「被擋住」，玩家知道要往哪邊挪。

const THICK := 100.0             # 本體裝甲這麼厚以上的工事才需要找弱點
const RUN_IN := 16.0             # 只檢查飛到目標前最後這幾公尺
const AROUND := 0.35             # 瞄準點周圍多遠也看得到才算好打（主砲在 40 公尺外的散布約半公尺）
## 零件的作用（battle/ai/spec.gd）照打掉後的效果分三批，前一批看得到就不考慮後一批：
## 關鍵機構 → 砲、控制櫃（打掉就喪失戰力） → 砲架、供彈、發電機、擋在關鍵機構前面的裝甲（砲轉不動、停擺，擋在前面的也清掉了）
const TIERS := [["key"], ["gun", "brain"], ["tur", "feed", "pow", "door"]]

## 從哪裡看出去：砲口「轉過去對準那一點之後」的位置，不是現在的位置。
## 為什麼：砲口裝在會轉的上半身旁邊，瞄哪裡、砲口就跟著移到哪裡。用現在的位置找的話，瞄砲身時砲口移到看不見砲身的地方，改瞄砲架又移回看得見的地方，
## 準星就每 0.25 秒來回換一次（主人 2026-12-26：站在海岸砲面前，自動瞄準一直瘋狂切換）。
class Eye:
	var pivot := Vector3.ZERO
	var off := Vector3.ZERO      # 砲口相對座機的位置（座機朝正北時）

	func _init(u: Unit, muzzle: Vector3) -> void:
		pivot = u.pos
		off = (muzzle - u.pos).rotated(Vector3.UP, -u.aim_yaw)

	func to(at: Vector3) -> Vector3:
		return pivot + off.rotated(Vector3.UP, atan2(at.x - pivot.x, at.z - pivot.z))

## 這種目標要不要找弱點
static func needed(u: Unit) -> bool:
	var hull := u.hull()
	return hull != null and hull.armor >= THICK and Pierce.masonry(hull)

## 還活著的弱點，依打掉的效果分批
static func tiers(u: Unit) -> Array:
	if u.kind == "g":
		return [_alive(u, ["mg"])]
	var out := []
	for roles: Array in TIERS:
		var keys := []
		for x: Array in Spec.of(u).get("P", []):
			if roles.has(str(x[4])):
				keys.append(str(x[0]))
		out.append(_alive(u, keys))
	return out

static func _alive(u: Unit, keys: Array) -> Array:
	return keys.filter(func(k: String) -> bool: return u.parts.has(k) and (u.parts[k] as Part).alive)

## 從 eye 以 speed 打過去，最值得瞄的弱點。now、now_at＝現在瞄的部位與世界座標：還打得到就不換點，準星才不會一直跳。
## skip＝先不考慮的部位。回傳 {key, at}（at 世界座標），一個都看不到就回傳空的
static func find(u: Unit, space: PhysicsDirectSpaceState3D, eye: Eye, speed: float, pen: float, own: Array[RID], now := "", now_at := Vector3.INF, skip := {}) -> Dictionary:
	var hidden := {}
	var all := tiers(u)
	for i in all.size():
		var keys: Array = all[i]
		if keys.has(now) and visible(u, now, space, eye, now_at, speed, own):
			return {"key": now, "at": now_at}
		var best := {}
		var top := 0.0
		for k: String in keys:
			if skip.has(k):
				continue
			for q in _samples(u.parts[k]):
				var at := _hit(u.parts[k], space, eye.to(q), q, speed, own)
				if not at.is_finite():
					continue
				var s := _score(u, space, eye.to(at), at, speed, pen, own)
				if s > top:
					top = s
					best = {"key": k, "at": at}
		if best.is_empty():
			continue
		if not _covered(u, space, eye.to(best.at), best.at, speed, own):
			return best
		if i < all.size() - 1 and hidden.is_empty():      # 最後一批（發電機那些）被擋住就算了，瞄它沒有意義
			hidden = best
	return hidden

## 打掉一個部位之後該換打哪裡，依打掉的效果排：武器（打光就喪失戰力）→ 會殉爆、會停擺的 → 本體 → 其他（腿、輪子）
const ARMS := ["tur", "gun", "gunL", "gunM", "gunR", "crd", "mg", "podL", "podR", "ant", "opt"]
const VITAL := ["ammo", "fuel_tank", "mag", "core", "cap", "power", "fab", "repair", "pump", "pipe"]

static func worth(u: Unit) -> Array:
	var arms := []
	var vital := []
	var rest := []
	var roles := {}
	for x: Array in Spec.of(u).get("P", []):
		roles[str(x[0])] = str(x[4])
	for k: String in u.parts:
		var p: Part = u.parts[k]
		if not p.alive or p.main:
			continue
		if ["key", "gun", "brain", "tur", "feed"].has(roles.get(k, "")) or ARMS.has(k) or p.flag("weapon"):
			arms.append(k)
		elif k == "eng" or k == "amm" or roles.get(k, "") == "pow" or VITAL.any(func(f: String) -> bool: return p.flag(f)):
			vital.append(k)
		else:
			rest.append(k)
	var hull := ["hull"] if u.parts.has("hull") and u.hull().alive else []
	return arms + vital + hull + rest

## 普通目標（不是打不穿的工事）：照 worth 的順序，挑第一個看得到、打得穿、而且夠大塊的部位，回傳 {key, at}。
## 都不理想就退而求其次：看得到、打得穿但很細的 → 看得到的 → 什麼都沒有回傳空的。被燒焦的殘件擋住的點不會選到
static func next(u: Unit, space: PhysicsDirectSpaceState3D, eye: Eye, speed: float, pen: float, own: Array[RID]) -> Dictionary:
	var thin := {}
	var any := {}
	for k: String in worth(u):
		var p: Part = u.parts[k]
		for q in _samples(p):
			var from := eye.to(q)
			var h := _ray(space, from, q, speed, own)
			if h.is_empty() or (h.collider as Object).get_meta("part", null) != p or _covered(u, space, from, h.position, speed, own):
				continue
			var got := {"key": k, "at": h.position}
			if any.is_empty():
				any = got
			var d := _heading(from, h.position, speed)
			if Pierce.judge(pen, p.armor, clampf(-(h.normal as Vector3).dot(d), 0.12, 1.0)) != Pierce.THROUGH:
				continue
			if _broad(p, space, from, h.position, speed, own) >= 2:
				return got
			if thin.is_empty():
				thin = got
	return thin if not thin.is_empty() else any

## 瞄準點周圍四點有幾點也打在同一個部位上（砲管這種細長的只有一兩點）
static func _broad(p: Part, space: PhysicsDirectSpaceState3D, from: Vector3, at: Vector3, speed: float, own: Array[RID]) -> int:
	var d := _heading(from, at, speed)
	var side := d.cross(Vector3.UP).normalized() * AROUND
	var up := side.cross(d).normalized() * AROUND
	var n := 0
	for o: Vector3 in [side, -side, up, -up]:
		var h := _ray(space, from, at + o, speed, own)
		if not h.is_empty() and (h.collider as Object).get_meta("part", null) == p:
			n += 1
	return n

## 這個部位的這一點，從 eye 打不打得到
static func visible(u: Unit, key: String, space: PhysicsDirectSpaceState3D, eye: Eye, at: Vector3, speed: float, own: Array[RID]) -> bool:
	return at.is_finite() and _hit(u.parts[key], space, eye.to(at), at, speed, own).is_finite() and not _covered(u, space, eye.to(at), at, speed, own)

static func _covered(u: Unit, space: PhysicsDirectSpaceState3D, from: Vector3, at: Vector3, speed: float, own: Array[RID]) -> bool:
	return LineOfFire.blocked_at(space, from, at, speed, u, own).is_finite()

## 部位外框裡要試的點：瞄準點、正中間，再沿三個方向各取前後兩點
static func _samples(p: Part) -> Array[Vector3]:
	var out: Array[Vector3] = [p.aim_point()]
	for m in p.meshes:
		if not is_instance_valid(m) or not m.is_inside_tree():
			continue
		var b := m.get_aabb()
		var c := b.get_center()
		out.append(m.global_transform * c)
		for axis in 3:
			for side: float in [-0.35, 0.35]:
				var o := Vector3.ZERO
				o[axis] = b.size[axis] * side
				out.append(m.global_transform * (c + o))
	return out

## 砲彈飛到 to 附近時的方向
static func _heading(from: Vector3, to: Vector3, speed: float) -> Vector3:
	return (Arsenal.launch(from, to, speed) * speed + Vector3.DOWN * Arsenal.GRAVITY * from.distance_to(to) / speed).normalized()

static func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, speed: float, own: Array[RID]) -> Dictionary:
	var d := _heading(from, to, speed)
	var back := minf(RUN_IN, from.distance_to(to))
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(to - d * back, to + d * 2.5, Gfx.HIT_UNIT, own))

## 往 to 打，最先碰到的是不是這個部位。回傳碰到的點，不是就回傳 INF
static func _hit(p: Part, space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, speed: float, own: Array[RID]) -> Vector3:
	var h := _ray(space, from, to, speed, own)
	if h.is_empty() or not (h.collider as Object).has_meta("part") or (h.collider as Object).get_meta("part") != p:
		return Vector3.INF
	return h.position

## 好不好打：周圍四點有幾點也不是打在牆上，打得穿的再加分
static func _score(u: Unit, space: PhysicsDirectSpaceState3D, from: Vector3, at: Vector3, speed: float, pen: float, own: Array[RID]) -> float:
	var d := _heading(from, at, speed)
	var side := d.cross(Vector3.UP).normalized() * AROUND
	var up := side.cross(d).normalized() * AROUND
	var s := 1.0
	for o: Vector3 in [Vector3.ZERO, side, -side, up, -up]:
		var h := _ray(space, from, at + o, speed, own)
		if h.is_empty() or not (h.collider as Object).has_meta("part"):
			continue
		var p: Part = (h.collider as Object).get_meta("part")
		if p.unit != u or Pierce.masonry(p):
			continue
		var ca := clampf(-(h.normal as Vector3).dot(d), 0.12, 1.0)
		s += 1.0 + (1.0 if Pierce.judge(pen, p.armor, ca) == Pierce.THROUGH else 0.0)
	return s
