class_name RadarSet
extends RefCounted
## 雷達站的兩座天線。大的（antG）一直轉，盯住目標；小的（freyG）左右慢慢掃，負責先發現目標。
## 打掉什麼就少什麼：發電機毀了，大天線靠備用電池轉得很慢、小天線沒電停住；小天線毀了，沒有它先報方位，交戰時大天線轉不快；大天線毀了就不轉。

const IDLE := 0.6                # 每秒轉幾弧度
const FIGHT := 1.1
const BATTERY := 0.12
const PICKUP := 0.45             # 每秒加快或慢下來多少：十幾公噸的東西，不會一下子就停
const SCAN := 0.314              # 小天線左右各掃 18 度；再大就會掃到排氣管（tools/blender/check_radar.py）

static func has(u: Unit) -> bool:
	return u.data.get("antG") is NodePath

static func _works(u: Unit, key: String) -> bool:
	return not u.parts.has(key) or (u.parts[key] as Part).alive

static func step(u: Unit, dt: float, time: float, fighting: bool) -> void:
	var power := _works(u, "gen")
	var watch := _works(u, "frey")
	var dish := u.get_node_or_null(u.data.antG) as Node3D
	if dish and _works(u, "ant"):
		var want := BATTERY if not power else FIGHT if fighting and watch else IDLE
		var now := move_toward(float(dish.get_meta("spin", want)), want, PICKUP * dt)
		dish.set_meta("spin", now)
		dish.rotation.y += now * dt
	var small := u.get_node_or_null(u.data.freyG) as Node3D if u.data.get("freyG") is NodePath else null
	if small and watch and power:
		if not small.has_meta("rest"):
			small.set_meta("rest", small.rotation.y)
		small.rotation.y = move_toward(small.rotation.y, float(small.get_meta("rest")) + sin(time * 0.5 + u.obj) * SCAN, IDLE * dt)
