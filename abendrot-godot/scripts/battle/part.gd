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
var down := false                # 座機的手臂、腿、背部掛載：耐久歸零是「停擺」，還掛在身上、過幾秒會自動應急（battle/repair.gd）；鎖死的裝甲板是「凹陷」
var fix := 0.0                   # 停擺之後過了幾秒
var torn := false                # 座機的裝甲板被打飛了（模型藏起來，維修箱可以換上新的）
var bolted := false              # 座機加掛裝甲那一面的裝甲板：用支架鎖死，耐久歸零是「凹陷」，不會被打飛（battle/loadout.gd）
var front := 0.0                 # 座機車體：正面、側面的加掛裝甲各替它多加多少裝甲值（battle/combat.gd 的 cover）
var side := 0.0
var info := {}                   # 其他旗標：ammo 彈藥、core 反應爐、cap 電容、rad 雷達、pod 火箭莢艙、crash、ax、z、side…
var meshes: Array[MeshInstance3D] = []
var materials: Array[ShaderMaterial] = []
var leg: Leg
var _aim := Vector3(NAN, 0, 0)   # 記在 aim.json 的瞄準點（相對第一塊模型）；INF＝沒有記，NAN＝還沒查

## 能用：還在，而且沒有停擺
func works() -> bool:
	return alive and not down

## 耐久剩幾成
func ratio() -> float:
	return clampf(hp / maxf(max_hp, 0.001), 0.0, 1.0)

## 修到至少 share 成（只會變好），停擺的恢復作用
func mend(share: float) -> void:
	hp = maxf(hp, max_hp * minf(1.0, share))
	down = false
	fix = 0.0
	set_burn((1.0 - ratio()) * 0.5)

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
	if not alive or (unit and not unit.alive):
		light(false)

## 發光的零件（感測鏡片、車燈、探照燈）亮著或熄掉：部位毀了、整台被擊毀就沒有電
func light(on: bool) -> void:
	for m in materials:
		m.set_shader_parameter("dark", 0.0 if on else 1.0)

func raise_burn(v: float) -> void:
	for m in materials:
		m.set_shader_parameter("burn", maxf(v, float(m.get_shader_parameter("burn"))))
