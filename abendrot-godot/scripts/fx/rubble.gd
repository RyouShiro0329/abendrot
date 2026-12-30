class_name Rubble
extends RefCounted
## 一棟建築垮下來以後的瓦礫堆（怎麼垮在 fx/collapse.gd）：量它佔了哪裡（擋路）、做砲彈打得到的外形、併成一個網格。
## 大的建築有一百多塊、六萬個三角形，擠在同一格做會頓一下，所以磚石一塊一塊交過來（lay），每一格只做一小份（work），全部做完 done 才是真的。

const STEP := 0.3                # 比這矮的石塊踩得過去，不擋路（公尺）
const EDGES := 700               # 一格最多量幾條邊
const FACES := 9000              # 命中外形一塊最多幾個頂點
const GRAIN := 0.2               # 邊上隔多遠取一點（公尺）

var done := false
var full: ArrayMesh              # 併好的整堆
var shapes := []                 # 擋路外形（world/footprint.gd 的 slabs）
var hulls: Array[Shape3D] = []   # 命中外形，拆成幾塊
var _back: Transform3D           # 世界 → 建築自己的座標
var _ground := 0.0
var _row := 0                    # 碎石堆一排有幾個頂點
var _done := 0                   # 碎石堆量到第幾個頂點了
var _arrays: Array               # 碎石堆本身的網格
var _todo: Array[Collapse.Piece] = []
var _kept: Array[Collapse.Piece] = []
var _strips := []
var _faces := PackedVector3Array()
var _next := 0

func _init(at: Transform3D, ground: float) -> void:
	_back = at.affine_inverse()
	_ground = ground

## 碎石堆：arrays＝網格，cells＝一排有幾格（一格兩個三角形）
func heap(arrays: Array, cells: int) -> void:
	_arrays = arrays
	_faces = arrays[0].duplicate()
	_row = cells * 6

## 量碎石堆的一排
func _heap_row() -> void:
	var out := PackedVector2Array()
	for t in range(_done, _done + _row, 3):
		for k in 3:
			_line(_faces[t + k], _faces[t + (k + 1) % 3], _ground + STEP, out)
		_slice(_faces[t], _faces[t + 1], _faces[t + 2], _ground + STEP, out)
	_strips.append(Footprint.strips(out))
	_done += _row

## 這一塊停下來了
func lay(p: Collapse.Piece) -> void:
	_todo.append(p)

## 做一小份。last＝全部都停下來了，可以收尾
func work(last: bool) -> void:
	if _done < _faces.size() and shapes.is_empty():
		_heap_row()
	var left := EDGES
	while left > 0 and not _todo.is_empty():
		var p: Collapse.Piece = _todo.pop_back()
		if p.gone:
			continue
		_kept.append(p)
		left -= p.b.edges().size() / 2
		_strips.append(Footprint.strips(_above(p)))
	if not last or not _todo.is_empty():
		return
	if shapes.is_empty():
		while _done < _faces.size():
			_heap_row()
		shapes = Footprint.slabs(_strips)
	elif _next < _kept.size() or not _faces.is_empty():
		_hull()
	elif full == null:
		_merge()
		done = true

func _at(p: Collapse.Piece) -> Transform3D:
	return _back * p.mi.global_transform

## 一塊離地 STEP 以上的部分，從上往下看的邊線
func _above(p: Collapse.Piece) -> PackedVector2Array:
	var out := PackedVector2Array()
	var y := Gfx.height(p.pos.x, p.pos.z) + _back.origin.y + STEP
	var at := _at(p)
	var vs := at * p.b.edges()
	for t in range(0, vs.size(), 2):
		_line(vs[t], vs[t + 1], y, out)
	vs = at * (p.b.arrays[0] as PackedVector3Array)
	for t in range(0, vs.size(), 3):
		_slice(vs[t], vs[t + 1], vs[t + 2], y, out)
	return out

## 斜斜的一大片剛好在 y 那個高度被切開：切口整條都要取點，不是只有兩端
static func _slice(a: Vector3, b: Vector3, c: Vector3, y: float, out: PackedVector2Array) -> void:
	if (a.y > y) == (b.y > y):
		if (a.y > y) == (c.y > y):
			return
		var t := a
		a = c
		c = b
		b = t
	elif (a.y > y) == (c.y > y):
		var t := a
		a = b
		b = t
	# 現在 a 自己在一邊，b、c 在另一邊
	var p := a.lerp(b, (y - a.y) / (b.y - a.y))
	var q := a.lerp(c, (y - a.y) / (c.y - a.y))
	_dot(Vector2(p.x, p.z), Vector2(q.x, q.z), out)

## 一條邊高過 y 的那一段，每 GRAIN 公尺取一點
static func _line(a: Vector3, b: Vector3, y: float, out: PackedVector2Array) -> void:
	if a.y <= y and b.y <= y:
		return
	if a.y <= y:
		a = a.lerp(b, (y - a.y) / (b.y - a.y))
	elif b.y <= y:
		b = a.lerp(b, (y - a.y) / (b.y - a.y))
	_dot(Vector2(a.x, a.z), Vector2(b.x, b.z), out)

static func _dot(p: Vector2, q: Vector2, out: PackedVector2Array) -> void:
	var steps := maxi(1, ceili(p.distance_to(q) / GRAIN))
	for k in steps + 1:
		out.append(p.lerp(q, float(k) / steps))

## 命中外形一次做一塊：砲彈打得到的就是看得到的那堆
func _hull() -> void:
	while _next < _kept.size() and _faces.size() < FACES:
		_faces.append_array(_at(_kept[_next]) * (_kept[_next].b.arrays[0] as PackedVector3Array))
		_next += 1
	var s := ConcavePolygonShape3D.new()
	s.set_faces(_faces)
	hulls.append(s)
	_faces = PackedVector3Array()

## 碎石堆和躺在上面的磚石併成一個網格
func _merge() -> void:
	for p in _kept:
		var to := _at(p)
		_arrays[0].append_array(to * (p.b.arrays[0] as PackedVector3Array))
		_arrays[1].append_array(Transform3D(to.basis, Vector3.ZERO) * (p.b.arrays[1] as PackedVector3Array))
		_arrays[2].append_array(p.b.arrays[2])
		_arrays[3].append_array(p.b.arrays[3])
	full = Masonry.build(_arrays)
