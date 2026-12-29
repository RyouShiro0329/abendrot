class_name Grass
extends Node3D
## 草叢：一塊 110 公尺見方、跟著鏡頭目標走的草地，走出去的草會從另一邊補回來，所以到哪裡腳邊都有草。
## 只長在會長草的地表（種類 0、1、11）；在泥沼裡變成又高又暗的蘆葦。
## 草的模型與排法（assets/flora/grass.res）和地圖無關，每張圖共用。以前放在舊圖的資料夾裡，新圖因此一直沒有草（2026-12-25 發現）。

const TILE := 110.0
const COLORS := [Color(0.60, 0.66, 0.36), Color(0.50, 0.58, 0.33), Color(0.72, 0.68, 0.42), Color(0.76, 0.66, 0.42)]
const REED := Color(0.42, 0.44, 0.28)

var data: GrassData = preload("res://assets/flora/grass.res")
var terrain: TerrainData
var _mm := MultiMesh.new()
var _at := Vector2.INF
var _now := PackedVector2Array()         # 每一叢目前種在哪裡
var _keepouts: Array = []                # 建築物地坪排除區：[cx, cz, cos_y, sin_y, hx, hz]

## 排除一個旋轉矩形範圍內的草叢（機庫、油槽、指揮所等混凝土底座）
func clear_rect(center: Vector3, yaw: float, half_x: float, half_z: float) -> void:
	_keepouts.append([center.x, center.z, cos(-yaw), sin(-yaw), half_x, half_z])
	_at = Vector2.INF

func _in_keepout(x: float, z: float) -> bool:
	for k: Array in _keepouts:
		var dx := x - float(k[0])
		var dz := z - float(k[1])
		var c := float(k[2])
		var s := float(k[3])
		var lx := dx * c - dz * s
		var lz := dx * s + dz * c
		if absf(lx) <= float(k[4]) and absf(lz) <= float(k[5]):
			return true
	return false

func build(terrain_data: TerrainData) -> void:
	terrain = terrain_data
	_now.resize(data.spots.size())
	_now.fill(Vector2.INF)
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = data.mesh
	_mm.instance_count = data.spots.size()
	for layer in [[preload("res://shaders/grass.gdshader"), Gfx.LAYER_COLOR], [preload("res://shaders/grass_ident.gdshader"), Gfx.LAYER_IDENT]]:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = _mm
		var mat := ShaderMaterial.new()
		mat.shader = layer[0]
		mi.material_override = mat
		mi.layers = layer[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
		add_child(mi)

## 目標移動超過 6 公尺才重排一次，而且只動走出範圍、要從另一邊補回來的那幾叢（每次約 5%；全部重算在手機上會頓一下）
func follow(p: Vector3) -> void:
	var c := Vector2(p.x, p.z)
	if _at != Vector2.INF and c.distance_to(_at) <= 6.0:
		return
	_at = c
	for i in data.spots.size():
		var x := c.x + fposmod(data.spots[i].x - c.x + TILE * 0.5, TILE) - TILE * 0.5
		var z := c.y + fposmod(data.spots[i].y - c.y + TILE * 0.5, TILE) - TILE * 0.5
		if absf(_now[i].x - x) + absf(_now[i].y - z) < 1.0:
			continue
		_now[i] = Vector2(x, z)
		var w := terrain.slow(x, z)
		var kind := terrain.surface(x, z)
		var ok := (kind == 0 or kind == 1 or kind == 11) and not _in_keepout(x, z) and not Pits.open(x, z)
		var s := (0.7 + (i % 7) * 0.12) * (1.0 + w * 0.9) if ok else 0.0
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s, s * (1.0 + w * 0.8), s)), Vector3(x, terrain.height(x, z) - 0.02, z)))
		_mm.set_instance_color(i, REED if w > 0.5 else COLORS[data.tints[i]])
