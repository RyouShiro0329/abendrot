class_name Part
extends RefCounted
## 單位的一個部位（車體、砲塔、主砲、腿、裝甲板…）：耐久、裝甲、種類，以及它對應的模型與材質。

var unit: Unit
var key := ""
var label := ""
var hp := 1.0
var max_hp := 1.0
var armor := 0.0
var kind := ""                   # leg 腿、fan 風扇／旋翼、track 履帶、plate 裝甲板；空字串＝一般
var main := false                # 車體本體：打穿就擊毀
var alive := true
var lame := false                # 座機的腿打壞後不會斷，只會跛
var info := {}                   # 其他旗標：ammo 彈藥、core 反應爐、cap 電容、rad 雷達、pod 火箭莢艙、crash、ax、z、side…
var meshes: Array[MeshInstance3D] = []
var materials: Array[ShaderMaterial] = []
var leg: Leg

func flag(name: String) -> bool:
	return bool(info.get(name, false))

## 部位中心的世界座標
func center() -> Vector3:
	for m in meshes:
		if is_instance_valid(m) and m.is_inside_tree():
			return m.global_transform * m.get_aabb().get_center()
	return unit.pos + Vector3(0, 1.5, 0)

func set_hit(v: float) -> void:
	for m in materials:
		m.set_shader_parameter("hit", v)

func set_burn(v: float) -> void:
	for m in materials:
		m.set_shader_parameter("burn", v)

func raise_burn(v: float) -> void:
	for m in materials:
		m.set_shader_parameter("burn", maxf(v, float(m.get_shader_parameter("burn"))))
