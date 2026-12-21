class_name ParticleField
extends Node3D
## 一池粒子：位置、速度、壽命在這裡算，每幀把結果整批送給顯示卡畫。
## flat＝true 是地面印記（不會動，寫滿了從最舊的開始蓋掉）；false 是會飛的粒子。

## 一顆粒子的設定。用 ParticleField.Dot.new() 建立，改需要的欄位後交給 add() 或 stamp()。
class Dot:
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var size := 1.0
	var color := Color.WHITE      # a＝不透明度（配合網點挖洞）
	var kind := 0                 # 0 煙塵、1 閃光、2 火花曳線、3 火焰；印記：0 方形、1 不規則
	var life := 1.0
	var grow := 0.0               # 壽命結束時放大多少倍（負的是縮小）
	var gravity := 0.0
	var drag := 0.0
	var stretch := 1.0            # 曳線長度倍率；印記的長寬比
	var rot := NAN                # 旋轉；不指定就隨機
	var delay := 0.0              # 延後幾秒才出現
	var fade := true              # 是否隨壽命淡出
	var _t := 0.0
	var _seed := 0.0
	var _size0 := 1.0
	var _alpha0 := 1.0

const STRIDE := 16               # 每個實例：變換矩陣 12＋顏色 4

var capacity: int
var flat: bool
var _dots: Array[Dot] = []
var _mm := MultiMesh.new()
var _buf := PackedFloat32Array()
var _written := 0
var _warming := false

func _init(max_count: int, is_flat: bool) -> void:
	capacity = max_count
	flat = is_flat
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = quad
	_mm.instance_count = capacity
	_mm.visible_instance_count = 0
	_buf.resize(capacity * STRIDE)
	_add_layer(preload("res://shaders/decal.gdshader") if flat else preload("res://shaders/particle.gdshader"), Gfx.LAYER_COLOR)
	if not flat:
		_add_layer(preload("res://shaders/particle_ident.gdshader"), Gfx.LAYER_IDENT)

func _add_layer(shader: Shader, layer: int) -> void:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mi.material_override = mat
	mi.layers = layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)   # 位置由著色器決定，不讓引擎用假的範圍把它剔掉
	add_child(mi)

## 暖機（見 render/warm_up.gd）：池子是空的也至少畫一顆，讓顯示卡先把這種粒子的著色器編好
func warm(on: bool) -> void:
	_warming = on
	_mm.visible_instance_count = maxi(_mm.visible_instance_count, 1) if on else _shown()

func _shown() -> int:
	return mini(_written, capacity) if flat else _dots.size()

## 加一顆會動的粒子；滿了就擠掉最舊的
func add(d: Dot) -> void:
	if _dots.size() >= capacity:
		_dots.pop_front()
	d._t = 0.0
	d._seed = randf() * 50.0
	if is_nan(d.rot):
		d.rot = randf() * 6.0
	d._size0 = d.size
	d._alpha0 = d.color.a
	_dots.append(d)

## 蓋一個地面印記
func stamp(d: Dot) -> void:
	if is_nan(d.rot):
		d.rot = randf() * TAU
	d._seed = randf() * 50.0
	_put(_written % capacity, d)
	_written += 1
	_mm.visible_instance_count = mini(_written, capacity)
	RenderingServer.multimesh_set_buffer(_mm.get_rid(), _buf)

func _put(i: int, d: Dot) -> void:
	var o := i * STRIDE
	_buf[o] = d.size; _buf[o + 1] = d.vel.x; _buf[o + 2] = d._seed; _buf[o + 3] = d.pos.x
	_buf[o + 4] = d.rot; _buf[o + 5] = d.vel.y; _buf[o + 6] = float(d.kind); _buf[o + 7] = d.pos.y
	_buf[o + 8] = d.stretch; _buf[o + 9] = d.vel.z; _buf[o + 10] = 1.0; _buf[o + 11] = d.pos.z
	_buf[o + 12] = d.color.r; _buf[o + 13] = d.color.g; _buf[o + 14] = d.color.b; _buf[o + 15] = d.color.a

func _process(dt: float) -> void:
	if flat:
		return
	var keep: Array[Dot] = []
	for d in _dots:
		d._t += dt
		if d.delay > 0.0:
			if d._t < d.delay:
				d.color.a = 0.0
				keep.append(d)
				continue
			d._t -= d.delay
			d.delay = 0.0
		if d._t >= d.life:
			continue
		var u := d._t / d.life
		d.vel.y += d.gravity * dt
		d.vel *= exp(-d.drag * dt)
		d.pos += d.vel * dt
		if d.gravity < 0.0:        # 會掉下來的碎屑碰到地面彈一下
			var h := Gfx.height(d.pos.x, d.pos.z)
			if d.pos.y < h:
				d.pos.y = h + 0.02
				d.vel = Vector3(d.vel.x * 0.6, d.vel.y * -0.35, d.vel.z * 0.6)
		d.size = d._size0 * (1.0 + d.grow * u)
		d.color.a = d._alpha0 * (1.0 - u * u if d.fade else 1.0)
		keep.append(d)
	_dots = keep
	for i in _dots.size():
		_put(i, _dots[i])
	_mm.visible_instance_count = maxi(_dots.size(), 1 if _warming else 0)
	if not _dots.is_empty():
		RenderingServer.multimesh_set_buffer(_mm.get_rid(), _buf)
