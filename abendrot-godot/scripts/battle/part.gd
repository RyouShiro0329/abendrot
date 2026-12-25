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
var _aim := Vector3(NAN, 0, 0)   # 記在 aim.json 的瞄準點（相對第一塊模型）；INF＝沒有記，NAN＝還沒查

func flag(name: String) -> bool:
	return bool(info.get(name, false))

## 部位中心的世界座標
func center() -> Vector3:
	for m in meshes:
		if is_instance_valid(m) and m.is_inside_tree():
			return m.global_transform * m.get_aabb().get_center()
	return unit.pos + Vector3(0, 1.5, 0)

## 鎖定射擊要瞄的點（世界座標）：外框正中間是空的部位改瞄實體的地方，見 units/aim_points.gd
func aim_point() -> Vector3:
	if is_nan(_aim.x):
		_aim = AimPoints.of(unit.scene_file_path.get_file().get_basename(), key)
	if _aim != Vector3.INF and not meshes.is_empty() and is_instance_valid(meshes[0]) and meshes[0].is_inside_tree():
		return meshes[0].global_transform * _aim
	return center()

func set_hit(v: float) -> void:
	for m in materials:
		m.set_shader_parameter("hit", v)

func set_burn(v: float) -> void:
	for m in materials:
		m.set_shader_parameter("burn", v)

func raise_burn(v: float) -> void:
	for m in materials:
		m.set_shader_parameter("burn", maxf(v, float(m.get_shader_parameter("burn"))))
