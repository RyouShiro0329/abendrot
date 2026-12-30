class_name Battleship
extends Node3D
## 一艘外海的戰艦：艦體、會轉的主砲塔、一根一根會後座的砲管、副砲塔。模型與尺寸的根據在 tools/blender/ships.py；船頭朝 +Z，原點在水線正中央。
## 同一種零件（四座砲塔、八根砲管、六座副砲塔）各用一個 MultiMesh，零件再多也只多畫一次，不會因為會動就多出一堆繪製次數。

## 每一級的砲：seats＝主砲座圈的位置（由船頭往船尾）、trunnion＝耳軸在砲塔裡的位置、bores＝每根砲管偏左右多少、reach＝耳軸到砲口、lay＝對岸射擊的仰角；
## side＝左舷的副砲塔（右舷對稱，前兩座平常朝船頭、最後一座朝船尾）；tops＝裝在哪幾座主砲塔上的零件；hood＝第幾座副砲塔有測距儀（借主砲塔的那個模型縮小）。
## 史實最大仰角：俾斯麥 30 度、羅德尼 40 度。數字是縮小後的（tools/blender/ships_kit.py 的 K），改模型要一起改；tests/landing-scene.gd 會核對。
const CLASSES := {
	"ship_bismarck": {"seats": [Vector3(0, 1.35, 14.44), Vector3(0, 2.09, 10.69), Vector3(0, 2.09, -11.92), Vector3(0, 1.40, -15.61)],
		"trunnion": Vector3(0, 0.34, 0.53), "bores": [-0.40, 0.40], "reach": 3.10, "lay": 0.38,
		"side": [Vector3(2.03, 1.20, 5.55), Vector3(2.94, 1.20, 1.67), Vector3(2.87, 1.20, -4.83)], "tops": {"_ears": [1, 2, 3]}, "hood": 1},
	"ship_rodney": {"seats": [Vector3(0, 1.80, 8.78), Vector3(0, 2.37, 4.75), Vector3(0, 1.77, 0.13)],
		"trunnion": Vector3(0, 0.32, 0.53), "bores": [-0.51, 0.0, 0.51], "reach": 2.89, "lay": 0.44,
		"side": [Vector3(2.46, 1.77, -11.63), Vector3(2.28, 2.26, -13.27), Vector3(1.93, 1.77, -14.98)], "tops": {"_roof_b": [1], "_roof_c": [2]}, "hood": -1},
}
const HOOD := Vector3(0.7, 0.92, 0.45)   # 副砲塔的測距儀比主砲塔的小多少
const REST := 0.05               # 沒有在打的時候，砲管放到幾乎水平
const TRAIN := 0.09              # 砲塔迴旋（弧度／秒），史實每秒 4～5.4 度
const AIMED := 0.02              # 離目標方位這麼近就算轉到了
const ELEVATE := 0.21            # 砲管俯仰（弧度／秒）；史實每秒 6～10 度，過場短，放快一點。開完砲不放低（主人 2026-12-29：「開砲後應該不用把砲管往下吧」）
const RECOIL := 0.34             # 砲管後座多長：比實砲的一公尺左右再放大一點，遠看才看得出來
const RUNOUT := 0.9              # 後座之後幾秒推回原位

var kind := ""
var spec: Dictionary
var bearing := PackedFloat32Array()      # 每座砲塔現在朝哪裡（相對船頭）
var pitch := PackedFloat32Array()        # 每座砲塔的砲管仰角
var _want := PackedFloat32Array()        # 要轉到哪裡
var _since := PackedFloat32Array()       # 這座砲塔開砲後幾秒
var _kick := PackedFloat32Array()        # 每根砲管開砲後幾秒
var _side := PackedFloat32Array()        # 副砲塔朝哪裡：左舷三座、右舷三座
var _layers := {}                        # 零件檔名結尾 → MultiMesh

static var _surface: ShaderMaterial

func _init(ship: String) -> void:
	kind = ship
	spec = CLASSES[ship]
	if _surface == null:
		_surface = ShaderMaterial.new()
		_surface.shader = Gfx.UNIT_SHADER
	var ident := Gfx.ident_material(Gfx.next_obj(), 0.0)
	var hull := MeshInstance3D.new()
	hull.name = "Hull"
	hull.mesh = _part("")
	hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Gfx.dress(hull, _surface, ident)
	add_child(hull)
	var n: int = spec.seats.size()
	bearing.resize(n)
	pitch.resize(n)
	_want.resize(n)
	_since.resize(n)
	_kick.resize(n * spec.bores.size())
	_kick.fill(99.0)
	for i in n:                          # 預設的樣子：前面的砲塔朝船頭、後面的朝船尾，砲管放平
		bearing[i] = 0.0 if (spec.seats[i] as Vector3).z > 0.0 else PI
		pitch[i] = REST
		_since[i] = 99.0
	_side = PackedFloat32Array([0.0, 0.0, PI, 0.0, 0.0, PI])
	var set_out := _placed()
	for suffix: String in set_out:
		_battery(suffix, set_out[suffix].size(), ident)
	_pose()
	set_process(false)

func _part(suffix: String) -> Mesh:
	return load("res://assets/ships/%s%s.res" % [kind, suffix])

## 一種零件全部一次畫完（顏色、編號兩個畫面各一次）
func _battery(suffix: String, count: int, ident: Material) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _part(suffix)
	mm.instance_count = count
	_layers[suffix] = mm
	for layer: Array in [[Gfx.LAYER_COLOR, _surface], [Gfx.LAYER_IDENT, ident]]:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.layers = layer[0]
		mi.material_override = layer[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

## 主砲塔在船上的位置
func seat(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, bearing[i]), spec.seats[i])

func cradle(i: int) -> Transform3D:
	return seat(i) * Transform3D(Basis(Vector3.RIGHT, -pitch[i]), spec.trunnion)

## 第 i 座砲塔的第 j 根砲管：一開砲就往後縮，再慢慢推回去
func barrel(i: int, j: int) -> Transform3D:
	var t := _kick[i * spec.bores.size() + j]
	var back := minf(t / 0.05, 1.0) * (1.0 - smoothstep(0.12, RUNOUT, t)) * RECOIL
	return cradle(i) * Transform3D(Basis.IDENTITY, Vector3(spec.bores[j], 0, -back))

## 副砲塔：0～2 左舷、3～5 右舷
func wing(i: int) -> Transform3D:
	var at: Vector3 = spec.side[i % 3]
	return Transform3D(Basis(Vector3.UP, _side[i]), at if i < 3 else at * Vector3(-1, 1, 1))

## 現在每種零件各擺在哪裡：檔名結尾 → [位置…]
func _placed() -> Dictionary:
	var out := {"_turret": [], "_gun": [], "_side": []}
	for i in bearing.size():
		out._turret.append(seat(i))
		for j in spec.bores.size():
			out._gun.append(barrel(i, j))
	for i in _side.size():
		out._side.append(wing(i))
	for suffix: String in spec.tops:
		out[suffix] = spec.tops[suffix].map(seat)
	if spec.hood >= 0:
		for i: int in [spec.hood, spec.hood + 3]:
			out._ears.append(wing(i) * Transform3D(Basis.from_scale(HOOD), Vector3.ZERO))
	return out

## 組成一艘船的每個零件：[名稱, 網格, 位置]，工作台匯出用
func parts() -> Array[Array]:
	const TITLES := {"_turret": "主砲塔", "_gun": "主砲砲管", "_side": "副砲塔", "_ears": "測距儀", "_roof_b": "砲塔頂的機砲", "_roof_c": "彈射器"}
	var out: Array[Array] = [["艦體", _part(""), Transform3D.IDENTITY]]
	var set_out := _placed()
	for suffix: String in set_out:
		for t: Transform3D in set_out[suffix]:
			out.append([TITLES[suffix], _part(suffix), t])
	return out

## 全部主砲、還有朝那一舷的副砲，對準世界座標的一個方向。at_once＝已經在打了，不用從艦艏慢慢轉過來
func lay_on(dir: Vector3, at_once := false) -> void:
	var local := global_basis.inverse() * dir
	var to := atan2(local.x, local.z)
	for i in _want.size():
		_want[i] = to
		if at_once:
			bearing[i] = to
			pitch[i] = spec.lay
	for i in _side.size():
		_side[i] = to if (i < 3) == (local.x > 0.0) else (PI if i % 3 == 2 else 0.0)
	set_process(true)
	_pose()

## 砲管先放平，再慢慢抬到射擊的仰角
func lower() -> void:
	pitch.fill(REST)
	_pose()

## 主砲塔先轉開 off 弧度（往船頭船尾的方向），再自己慢慢轉回來對準
func swing(off: float) -> void:
	for i in bearing.size():
		var rest := 0.0 if (spec.seats[i] as Vector3).z > 0.0 else PI      # 沒在打的時候朝哪裡
		bearing[i] = rotate_toward(_want[i], rest, off)
	lower()

## 第 i 座砲塔的砲口（世界座標）與砲管方向
func muzzles(i: int) -> PackedVector3Array:
	var t := global_transform * cradle(i)
	var out := PackedVector3Array()
	for x: float in spec.bores:
		out.append(t * Vector3(x, 0, spec.reach))
	return out

func aim(i: int) -> Vector3:
	return (global_basis * cradle(i).basis.z).normalized()

## 第 i 座砲塔的第 j 根砲管開砲：砲管往後縮再推回原位，仰角不動
func fire(i: int, j: int) -> void:
	_since[i] = 0.0
	_kick[i * spec.bores.size() + j] = 0.0

func _process(dt: float) -> void:
	for i in _kick.size():
		_kick[i] += dt
	for i in bearing.size():
		_since[i] += dt
		bearing[i] = rotate_toward(bearing[i], _want[i], TRAIN * dt)
		if absf(angle_difference(bearing[i], _want[i])) < AIMED:      # 轉到定位才抬砲管
			pitch[i] = move_toward(pitch[i], spec.lay, ELEVATE * dt)
	_pose()

func _pose() -> void:
	var set_out := _placed()
	for suffix: String in _layers:
		for i in set_out[suffix].size():
			(_layers[suffix] as MultiMesh).set_instance_transform(i, set_out[suffix][i])
