class_name RailRide
extends RefCounted
## 送葬列車沿鐵軌走（路線是地圖的 MapGeo.rail）：平時在整條線上來回巡邏；交戰時開到離座機最近的那一段，太遠就靠過去，進射程就停車開火。
## 起步、煞車都很慢（每秒變 1.3 公尺，照舊版），所以會先滑一段才停。車輪被打掉就停。
## 位置和武裝列車同一套算法（battle/rail_path.gd）：前後兩個轉向架各自踩在軌面上，過彎、上下坡車輪都貼著鐵軌。
## 撞到座機怎麼算在 battle/train_strike.gd。

const SPEED := 5.0
const EASE := 1.3
const BOGIE := 2.75              # 轉向架離車身中心幾公尺：模型的車輪在前後 1.5～4 公尺
const TURN := 24.0               # 巡邏到離線的盡頭這麼近就往回走

var ai: EnemyAI
var _path: RailPath

func path() -> RailPath:
	if _path == null:
		_path = RailPath.new(MapGeo.rail)
	return _path

func step(u: Unit, b: EnemyAI.Brain, dt: float, d: float, bearing: float) -> void:
	var m := b.mem
	var line := path()
	if m.is_empty():
		m.at = line.near(u.pos.x, u.pos.z)
		m.dir = 1.0
		m.v = 0.0
		m.top = u.pos.y
	if not u.riding():
		u.lean_rate = 0.0                # 車輪在鐵軌上，加速時車身不會前傾
		u.floor_at = func(_x: float, _z: float) -> float: return float(b.mem.get("top", u.pos.y))      # 腳下是軌面，不是路基：毀掉之後殘骸也還在軌道上
	m.v = move_toward(float(m.v), _want(u, b, d), EASE * dt)
	m.at = clampf(float(m.at) + float(m.v) * dt, 0.0, line.length)
	var q := line.stand(float(m.at), BOGIE, 1.0)
	var to: Vector3 = q[0]
	m.top = to.y
	u.vel = Vector3((to.x - u.pos.x) / maxf(dt, 0.001), 0, (to.z - u.pos.z) / maxf(dt, 0.001)).limit_length(SPEED * 1.2)
	u.pos = to
	u.aim_yaw += angle_difference(u.yaw, q[1])
	u.yaw = q[1]
	u.tilt_target.x = q[2]
	if absf(float(m.v)) < 0.1:
		ai.gunnery._emplacement(u, b, dt, d, bearing)

## 現在想開多快（正的往線尾）
func _want(u: Unit, b: EnemyAI.Brain, d: float) -> float:
	var wheels: Part = u.parts.get("whl")
	if (wheels and not wheels.alive) or not u.mobile:
		return 0.0
	var m := b.mem
	var line := path()
	if b.squad.fighting:
		var me := ai.combat.player.pos
		var goal := clampf(line.near(me.x, me.z), TURN - 4.0, line.length - TURN + 4.0)
		if d > float(b.spec.get("rng", 110.0)) * 0.8 and absf(goal - float(m.at)) > 1.0:
			return SPEED * signf(goal - float(m.at))
		return 0.0
	if float(m.at) <= TURN:
		m.dir = 1.0
	elif float(m.at) >= line.length - TURN:
		m.dir = -1.0
	return SPEED * float(m.dir)
