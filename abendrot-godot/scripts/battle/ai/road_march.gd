class_name RoadMarch
extends RefCounted
## 車隊沿道路行軍（裝甲增援用，battle/events.gd）：照道路網一點一點開，後車和前車保持距離；路上發現座機就停止行軍、照一般規則交戰，
## 之後在交戰的地方附近巡邏。被路障擋住、試幾次都過不去，就停在那裡待命。
## 為什麼要有：增援原本一出現就算「交戰中」，離座機太遠 8 秒後解除交戰，掉頭開回出發點，永遠到不了（2026-12-25 測試抓到）。

const NEAR := 7.0                # 離路上的點多近算走到了
const GAP := 16.0                # 前後車的間距
const GIVE_UP := 4               # 卡住幾次就不再往前

## 行軍命令（給 Squad.info）
static func order(from: Vector2, to: Vector2) -> Dictionary:
	return {"march": RoadNet.path(from, to), "r": []}

## 把一台車放到隊伍裡第 k 個位置：[位置, 方向]。第 0 台是前導車，後面的依序排在路上
static func slot(squad: Squad, b: EnemyAI.Brain, k: int, count: int) -> Array:
	var path: PackedVector2Array = squad.info.march
	var i := clampi((count - 1 - k) * 2, 0, maxi(0, path.size() - 2))
	b.mem["road"] = i + 1
	var to := path[mini(i + 1, path.size() - 1)] - path[i]
	return [path[i], atan2(to.x, to.y)]

static func on(squad: Squad) -> bool:
	return squad.info.has("march")

## 行軍結束，之後在這兩點之間巡邏
static func halt(squad: Squad, a: Vector3, b: Vector3) -> void:
	squad.info = {"r": [[a.x, a.z], [b.x, b.z]]}
	squad.waypoint = 0

## 這一幀想往哪裡開（速度向量）。speed＝這台車的行駛速度
static func step(u: Unit, b: EnemyAI.Brain, dt: float, speed: float) -> Vector3:
	var path: PackedVector2Array = b.squad.info.march
	var here := Vector2(u.pos.x, u.pos.z)
	var i := int(b.mem.get("road", 0))
	while i < path.size() and here.distance_to(path[i]) < NEAR:
		i += 1
	b.mem["road"] = i
	var column := b.squad.alive_members()
	if i >= path.size() or b.stuck_n >= GIVE_UP:
		if not column.is_empty() and column[0] == u:
			halt(b.squad, u.pos, u.pos)
		return Vector3.ZERO
	var goal := path[i] if b.detour == Vector3.INF else Vector2(b.detour.x, b.detour.z)
	var heading := atan2(goal.x - here.x, goal.y - here.y)
	u.yaw = rotate_toward(u.yaw, heading, 0.7 * dt)
	u.aim_yaw = rotate_toward(u.aim_yaw, u.yaw, 0.8 * dt)
	u.pitch *= exp(-dt)
	var k := column.find(u)
	if k > 0 and column[k - 1].pos.distance_to(u.pos) < GAP:
		return Vector3.ZERO          # 等前車拉開
	return Vector3(sin(u.yaw), 0, cos(u.yaw)) * speed * maxf(0.0, cos(angle_difference(u.yaw, heading)))
