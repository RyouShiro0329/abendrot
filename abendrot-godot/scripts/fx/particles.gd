class_name Particles
extends Node3D
## 一池會飛的粒子（煙塵、閃光、火花、火焰）。
## 每一顆只在產生的那一刻把起點、初速、阻力、重力、壽命寫進緩衝區，之後的位置、大小、淡出都由顯示卡依「現在時間」推算
## （公式在 shaders/particle_common.gdshaderinc），所以腳本的成本只和「這一幀新增幾顆」有關，和場上有幾顆無關。
## 以前每顆每幀都在這裡算，場上 1600 顆就要好幾毫秒，手機撐不住。

## 一顆粒子的設定。用 Particles.Dot.new() 建立，改需要的欄位後交給 add()；同一幀內還可以繼續改（到下一次 _process 才寫進去）。
class Dot:
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var size := 1.0
	var color := Color.WHITE      # a＝不透明度（配合網點挖洞）；種類 4 的 a＝前幾成的時間在燒，0 就只是煙或土
	var kind := 0                 # 0 煙塵、1 閃光、2 火花曳線、3 火焰、4 翻滾的火球（燒完冷成煙）
	var life := 1.0
	var grow := 0.0               # 壽命結束時放大多少倍（負的是縮小）
	var gravity := 0.0            # 往下是負的；會掉下來的碰到地面會彈一下
	var drag := 0.0
	var stretch := 1.0            # 曳線的長度倍率（只有種類 2 用得到）
	var rot := NAN                # 旋轉；不指定就隨機（種類 2 順著速度方向，用不到）
	var delay := 0.0              # 延後幾秒才出現
	var fade := true              # 是否隨壽命淡出
	var clear := false            # 不太吃霧：很遠的爆炸也看得出來
	var _seed := 0.0

const STRIDE := 16               # 每個實例：變換矩陣 12＋顏色 4
const REBASE := 600.0            # 時鐘走到這裡就整批往回撥，免得浮點數越來越粗，只活一幀的曳光會閃
const BRIEF := 0.05              # 活不到這麼久的（曳光彈頭每幀重畫一顆）走自己的區段，才不會一直擠掉別人
const BRIEF_SLOTS := 320         # 池子最前面這幾格留給它們

var vivid := false                 # 這段時間新增的都不太吃霧（搶灘過場打開，battle/landing.gd）
var capacity: int
var _mm := MultiMesh.new()
var _buf := PackedFloat32Array()
var _ends := PackedFloat32Array()  # 每一格的粒子什麼時候消失（沒用過的是 0）
var _fresh: Array[Dot] = []        # 這一幀新增、還沒寫進緩衝區的
var _mats: Array[ShaderMaterial] = []
var _clock := 1.0
var _last_end := 0.0               # 最晚消失的那一顆的時間，過了就整池不畫
var _next := BRIEF_SLOTS           # 從哪一格開始找空位
var _next_brief := 0
var _full := false                 # 這一幀已經整池找過、沒有空位了
var _warming := false
var _about := Vector3.ZERO         # 遠景的特效以這裡為中心
var _swell := 1.0                  # 放大幾倍（見 enlarge）

func _init(max_count: int) -> void:
	capacity = max_count
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = quad
	_mm.instance_count = capacity
	_mm.visible_instance_count = 0
	_mm.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)      # 位置由著色器決定；不設的話引擎每次都會拿假的位置重算範圍
	_buf.resize(capacity * STRIDE)
	_ends.resize(capacity)
	_add_layer(preload("res://shaders/particle.gdshader"), Gfx.LAYER_COLOR)
	_add_layer(preload("res://shaders/particle_ident.gdshader"), Gfx.LAYER_IDENT)

func _add_layer(shader: Shader, layer: int) -> void:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mi.material_override = mat
	mi.layers = layer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = _mm.custom_aabb
	_mats.append(mat)
	add_child(mi)

## 預熱（見 render/preheat.gd）：池子是空的也至少畫一顆，讓顯示卡先把這種粒子的著色器編好
func warm(on: bool) -> void:
	_warming = on
	_show()

func _show() -> void:
	_mm.visible_instance_count = capacity if _clock < _last_end else (1 if _warming else 0)

## 擋在鏡頭和座機中間的煙塵看得穿：distance＝鏡頭到座機多遠（0＝不用）、at＝座機的位置。戰場每幀設定
func see_through(distance: float, at := Vector3.ZERO) -> void:
	for m in _mats:
		m.set_shader_parameter("veil", distance)
		m.set_shader_parameter("veil_at", at)

## 遠景：play 裡加的粒子一顆不改，整組以 at 為中心放大 k 倍。幾百公尺外照實際大小畫不到一個像素
func enlarge(at: Vector3, k: float, play: Callable) -> void:
	_about = at
	_swell = k
	play.call()
	_swell = 1.0

## 加一顆粒子
func add(d: Dot) -> void:
	if _swell != 1.0:
		d.pos = _about + (d.pos - _about) * _swell
		d.vel *= _swell
		d.size *= _swell
		d.gravity *= _swell
	d._seed = randf() * 50.0
	if is_nan(d.rot):
		d.rot = randf() * 6.0
	d.clear = d.clear or vivid
	_fresh.append(d)

## 飛在空中的全部移一段距離：過場換鏡頭時戰艦重新擺過，剛才的硝煙要跟著它走（world/warships.gd）
func shift(by: Vector3) -> void:
	for d in _fresh:
		d.pos += by
	for i in capacity:
		if _ends[i] > _clock:
			_buf[i * STRIDE + 3] += by.x
			_buf[i * STRIDE + 7] += by.y
			_buf[i * STRIDE + 11] += by.z
	RenderingServer.multimesh_set_buffer(_mm.get_rid(), _buf)

## 整池清掉（百科換一台單位：上一台的煙火不要留在這一台身上）
func clear() -> void:
	_fresh.clear()
	_ends.fill(0.0)
	_last_end = 0.0
	for i in capacity:
		_buf[i * STRIDE + 8] = -REBASE       # 出現的時間改成很久以前
	RenderingServer.multimesh_set_buffer(_mm.get_rid(), _buf)
	_show()

## 現在還活著幾顆（測試與量測用）
func alive() -> int:
	var n := _fresh.size()
	for e in _ends:
		if e > _clock:
			n += 1
	return n

func _process(dt: float) -> void:
	_clock += dt
	if _clock > REBASE:
		_rebase()
	for m in _mats:
		m.set_shader_parameter("clock", _clock)
	if not _fresh.is_empty():
		var born := _clock - dt        # 新的粒子從上一幀的時間開始算，畫出來的第一幀就已經走了 dt（只活一幀的曳光靠這個只出現一次）
		for d in _fresh:
			_write(d, born)
			if d.gravity < 0.0 and d.kind != 4:
				_bounce(d, born)
		_fresh.clear()
		_full = false
		RenderingServer.multimesh_set_buffer(_mm.get_rid(), _buf)
	_show()

## 找一格已經消失的來用；整池都滿了才蓋掉輪到的那一格（一幀最多只整池找一次）
func _slot(brief: bool) -> int:
	if brief:
		_next_brief = (_next_brief + 1) % BRIEF_SLOTS
		return _next_brief
	var span := capacity - BRIEF_SLOTS
	if not _full:
		for i in span:
			var k := BRIEF_SLOTS + (_next - BRIEF_SLOTS + i) % span
			if _ends[k] <= _clock:
				_next = k + 1
				return k
		_full = true
	_next = BRIEF_SLOTS + (_next - BRIEF_SLOTS + 1) % span
	return _next

func _write(d: Dot, born: float) -> void:
	var i := _slot(d.life < BRIEF and d.delay <= 0.0)
	var o := i * STRIDE
	var start := born + d.delay
	var end := start + d.life
	_ends[i] = end
	_last_end = maxf(_last_end, end)
	# 變換矩陣的四欄（一列一列放）：（大小、旋轉或拉長、出現的時間）、初速、（壽命、顏色、種類與種子）、起點
	_buf[o] = d.size; _buf[o + 1] = d.vel.x; _buf[o + 2] = d.life; _buf[o + 3] = d.pos.x
	_buf[o + 4] = d.stretch if d.kind == 2 else d.rot; _buf[o + 5] = d.vel.y; _buf[o + 6] = _pack(d.color); _buf[o + 7] = d.pos.y
	_buf[o + 8] = start; _buf[o + 9] = d.vel.z; _buf[o + 10] = d.kind * 64.0 + d._seed + (512.0 if d.clear else 0.0); _buf[o + 11] = d.pos.z
	# 實例顏色：（不透明度，不淡出的加 2）、放大、阻力、重力
	_buf[o + 12] = d.color.a if d.fade else d.color.a + 2.0; _buf[o + 13] = d.grow; _buf[o + 14] = d.drag; _buf[o + 15] = d.gravity

## 三個顏色各 8 位元塞進一個浮點數
static func _pack(c: Color) -> float:
	return float(c.r8 + c.g8 * 256 + c.b8 * 65536)

## 會掉下來的碎屑：先算好什麼時候落地，在落點接一顆彈起來的（原本那顆會鑽進地底，被地面擋住看不到）
func _bounce(d: Dot, born: float) -> void:
	var g := -d.gravity
	var fall := d.pos.y - Gfx.height(d.pos.x, d.pos.z)
	if fall <= 0.0:
		return
	var t := (d.vel.y + sqrt(d.vel.y * d.vel.y + 2.0 * g * fall)) / g
	if t > d.life * 0.85:
		return
	var slow := exp(-d.drag * t)
	var run := (1.0 - slow) / d.drag if d.drag > 0.001 else t
	var b := Dot.new()
	b.pos = d.pos + d.vel * run
	b.pos.y = Gfx.height(b.pos.x, b.pos.z) + 0.02
	b.vel = Vector3(d.vel.x * slow * 0.6, (g * t - d.vel.y) * slow * 0.35, d.vel.z * slow * 0.6)
	b.size = d.size; b.kind = d.kind; b.stretch = d.stretch; b.rot = d.rot; b._seed = d._seed
	b.gravity = d.gravity; b.drag = d.drag; b.clear = d.clear
	b.color = Color(d.color, d.color.a * (1.0 - pow(t / d.life, 2.0)))
	b.life = d.life - t
	b.delay = d.delay + t
	_write(b, born)

func _rebase() -> void:
	_clock -= REBASE
	_last_end -= REBASE
	for i in capacity:
		_ends[i] -= REBASE
		_buf[i * STRIDE + 8] -= REBASE
	RenderingServer.multimesh_set_buffer(_mm.get_rid(), _buf)
