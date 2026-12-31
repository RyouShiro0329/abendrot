class_name Rotor
extends RefCounted
## 螺旋槳與旋翼怎麼轉。戰場（battle/ai/air.gd）與戰地百科（ui/book/book_demo.gd）共用這一份。
## power：1＝全速，0＝停了（墜落時引擎沒力，慢慢轉慢）。旋翼被打掉的那一組不轉。

const PROP := 45.0               # 螺旋槳，每秒幾弧度
const FAN := 30.0                # 大黃蜂的推進風扇
const ROTOR := [20.0, -20.0]     # 鬼臉天蛾：上下兩組旋翼反向轉，扭力才會互相抵消
const BLADE := [24.0, -24.0]     # 大黃蜂：左右兩組，一樣反向
const QUAD := [60.0, -60.0, -60.0, 60.0]      # Mücke：四旋翼，對角同向、相鄰反向，扭力互相抵消

static func spin(u: Unit, dt: float, power := 1.0) -> void:
	if power < 0.01:
		return
	for key: String in ["propM", "prop"]:
		var n := _node(u, u.data.get(key))
		if n:
			n.rotation.z += PROP * power * dt
	for path: NodePath in u.data.get("airscrews", []):       # 友軍的飛機：一具到四具（world/ally_roster.gd）
		var n := _node(u, path)
		if n:                            # 打掉的那一具已經不在了
			n.rotation.z += PROP * power * dt
	var quad: Array = u.data.get("props", [])            # Mücke：四具朝天的旋翼
	for i in quad.size():
		var n := _node(u, quad[i])
		if n:
			n.rotation.y += float(QUAD[i]) * power * dt
	var fan := _node(u, u.data.get("fanP"))
	if fan:
		fan.rotation.z += FAN * power * dt
	if u.data.get("rotG") is Array:
		var list: Array = u.data.rotG
		for i in list.size():
			var part: Part = u.parts.get("r%d" % (i + 1))
			var n := _node(u, list[i])
			if n and (part == null or part.alive):
				n.rotation.y += float(ROTOR[i % 2]) * power * dt
	var blades: Part = u.parts.get("rot")
	if blades == null or blades.alive:
		for i in 2:
			var n := _node(u, u.data.get(["bladeA", "bladeB"][i]))
			if n:
				n.rotation.y += float(BLADE[i]) * power * dt

static func _node(u: Unit, path: Variant) -> Node3D:
	return u.get_node_or_null(path) as Node3D if path is NodePath else null
