class_name Decals
extends MultiMeshInstance3D
## 地面印記（腳印、彈坑焦痕）：平貼地面、不會動的小片，寫滿了從最舊的開始蓋掉。

const STRIDE := 16               # 每個實例：變換矩陣 12＋顏色 4

var capacity: int
var _mm := MultiMesh.new()
var _buf := PackedFloat32Array()
var _written := 0

func _init(max_count: int) -> void:
	capacity = max_count
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = quad
	_mm.instance_count = capacity
	_mm.visible_instance_count = 0
	_buf.resize(capacity * STRIDE)
	multimesh = _mm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/decal.gdshader")
	material_override = mat
	layers = Gfx.LAYER_COLOR
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)   # 位置由著色器決定，不讓引擎用假的範圍把它剔掉

## 預熱（見 render/preheat.gd）：還沒有印記也至少畫一個，讓顯示卡先把著色器編好
func warm(on: bool) -> void:
	_mm.visible_instance_count = maxi(_shown(), 1) if on else _shown()

func clear() -> void:
	_written = 0
	_mm.visible_instance_count = 0

func _shown() -> int:
	return mini(_written, capacity)

## 蓋一個印記。blot＝不規則的一攤（焦痕、敵機腳印），否則是方形（座機腳印）；stretch＝長寬比；rot 不指定就隨機
func stamp(at: Vector3, size: float, color: Color, blot: bool, stretch := 1.0, rot := NAN) -> void:
	if is_nan(rot):
		rot = randf() * TAU
	var o := (_written % capacity) * STRIDE
	# 順著坡度貼：平放的話，斜坡上會有一半埋進土裡、一半浮起來
	var h := size * 0.5
	var sx := (Gfx.height(at.x + h, at.z) - Gfx.height(at.x - h, at.z)) / size
	var sz := (Gfx.height(at.x, at.z + h) - Gfx.height(at.x, at.z - h)) / size
	# 排法見 shaders/decal.gdshader：第 0 欄＝（大小、旋轉、長寬比）、第 1 欄＝（往東、往北每公尺升高多少）、第 2 欄＝（種子、種類）、第 3 欄＝位置
	_buf[o] = size; _buf[o + 1] = sx; _buf[o + 2] = randf() * 50.0; _buf[o + 3] = at.x
	_buf[o + 4] = rot; _buf[o + 5] = sz; _buf[o + 6] = 1.0 if blot else 0.0; _buf[o + 7] = at.y
	_buf[o + 8] = stretch; _buf[o + 9] = 0.0; _buf[o + 10] = 1.0; _buf[o + 11] = at.z
	_buf[o + 12] = color.r; _buf[o + 13] = color.g; _buf[o + 14] = color.b; _buf[o + 15] = color.a
	_written += 1
	_mm.visible_instance_count = _shown()
	RenderingServer.multimesh_set_buffer(_mm.get_rid(), _buf)
