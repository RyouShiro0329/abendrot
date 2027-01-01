class_name Gfx
extends RefCounted
## 畫面共用工具（全部是靜態函式，直接寫 Gfx.xxx 呼叫）：圖層、物件編號、材質，以及把一個模型同時放進「顏色畫面」和「編號畫面」。

const LAYER_COLOR := 1   # 顏色畫面（主鏡頭）
const LAYER_IDENT := 2   # 編號畫面（後製找邊線用）
const LAYER_POST := 4    # 後製用的全畫面片
const SUN := Vector3(0.55, 0.95, 0.42)
## 命中外形的碰撞層：單位、場景物件
const HIT_UNIT := 1
const HIT_PROP := 2

const UNIT_SHADER := preload("res://shaders/unit.gdshader")
const IDENT_SHADER := preload("res://shaders/ident.gdshader")

## 目前的地形；height() 查它
static var terrain: Terrain
static var _obj := 1

## 每個物件一個編號（1～250 循環），外輪廓靠它分辨不同物件
static func next_obj() -> int:
	_obj = _obj % 250 + 1
	return _obj

static func height(x: float, z: float) -> float:
	return terrain.height(x, z) if terrain else 0.0

## 砲彈打得到的最低處：地面；在工事的坑口裡（world/pits.gd）就再低一截，砲彈才飛得進坑裡
static func bottom(x: float, z: float) -> float:
	return height(x, z) - (Pits.DEEP if Pits.has(x, z) else 0.0)

static func hex(c: int) -> Vector3:
	return Vector3((c >> 16 & 255) / 255.0, (c >> 8 & 255) / 255.0, (c & 255) / 255.0)

## 色票第 9 到 15 個的預設值（黃銅、紅燈、玻璃、發光、青、銅管、帆布）。色票給滿 15 個的單位用自己的，並且改用黑色漆面（座機）
const FIX := [Vector3(.690, .541, .243), Vector3(.906, .376, .290), Vector3(.953, .851, .541), Vector3(.945, .776, .353), Vector3(.620, .831, .816), Vector3(.604, .420, .235), Vector3(.702, .635, .494)]

static func colors(pal: Array) -> PackedVector3Array:
	var p := PackedVector3Array()
	for c in pal:
		p.append(hex(int(c)))
	for i in range(pal.size(), 15):
		p.append(FIX[i - 8] if i > 7 else Vector3.ZERO)
	return p

static func surface_material(pal: Array) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = UNIT_SHADER
	m.set_shader_parameter("pal", colors(pal))
	m.set_shader_parameter("coat", float(pal[15]) if pal.size() > 15 else (1.0 if pal.size() > 8 else 0.0))      # 第 16 個＝哪一種漆面（unit.gdshader），沒寫就是黑漆
	m.set_shader_parameter("hit", 0.0)
	m.set_shader_parameter("burn", 0.0)
	return m

static func ident_material(obj: int, flag: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = IDENT_SHADER
	m.set_shader_parameter("obj", float(obj))
	m.set_shader_parameter("flag", flag)
	return m

## 讓模型出現在兩個畫面：本體用表面材質畫顏色，另加一個同模型的分身畫編號
static func dress(mi: MeshInstance3D, surface: Material, ident: Material) -> void:
	mi.layers = LAYER_COLOR
	mi.material_override = surface
	var twin := MeshInstance3D.new()
	twin.name = "Ident"
	twin.mesh = mi.mesh
	twin.layers = LAYER_IDENT
	twin.material_override = ident
	twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_child(twin)
