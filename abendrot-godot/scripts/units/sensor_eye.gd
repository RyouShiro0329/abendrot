class_name SensorEye
extends RefCounted
## 敵方統一的眼睛：圓頂感測罩（照舊版 game.js 的 eyeTrack）。還沒發現座機時慢慢左右掃視，一進入交戰就轉過來盯著座機。
## 哪些節點會轉由單位資料的 look 指定，罩子被打掉（eyeP 那個部位）就不動了。戰場與戰地百科共用。

const SWEEP := 1.1               # 掃視左右各幾弧度
const TURN_IDLE := 0.6           # 每秒最多轉幾弧度
const TURN_FIGHT := 2.4

## 這台有沒有會轉的感測罩
static func has(u: Unit) -> bool:
	return u.data.get("look") is Array and not (u.data.look as Array).is_empty()

## at＝盯著哪裡（世界座標），不給就是掃視；time 用來算掃到哪裡，每台錯開
static func track(u: Unit, dt: float, time: float, at := Vector3.INF) -> void:
	if not has(u):
		return
	var part: Part = u.parts.get(str(u.data.get("eyeP", "")))
	if part and not part.alive:
		return
	for path: Variant in u.data.look:
		var eye := u.get_node_or_null(path) as Node3D if path is NodePath else null
		if eye == null:
			continue
		if not eye.has_meta("rest"):
			eye.set_meta("rest", eye.rotation.y)
		var want := float(eye.get_meta("rest")) + sin(time * 0.35 + u.obj) * SWEEP
		if at != Vector3.INF:
			var to := (eye.get_parent() as Node3D).to_local(at) - eye.position
			want = atan2(to.x, to.z)
		eye.rotation.y = rotate_toward(eye.rotation.y, want, (TURN_IDLE if at == Vector3.INF else TURN_FIGHT) * dt)
