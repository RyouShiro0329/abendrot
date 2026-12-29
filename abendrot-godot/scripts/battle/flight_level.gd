class_name FlightLevel
extends RefCounted
## 飛機照什麼高度飛：看前後一大片的地勢，不看機身正下方那一點。我軍支援機（support.gd）與敵機（ai/air.gd）共用。
## 以前直接用正下方的地面高度，經過海崖、河谷、土坎就跟著猛然爬升、下沉（主人 2026-12-29：「飛行途中經過地形常常會突然爬升之類的看起來很怪」）。
## 現在分兩步：
##   一、地勢先抹平：每 32 公尺一格取附近的最高點，再和周圍一百多公尺平均。山丘還沒到就開始慢慢爬，小起伏直接飛過去。
##   二、爬升、下沉有慣性：垂直速度一點一點改變，快到高度時先收，不會一幀就跳到另一個爬升率。
## 把關：tests/flight-level.gd

const CELL := 32.0
const BLUR := 3                   # 每次往旁邊看幾格；抹三次

static var _of: Object            # 這份是哪一張地形算出來的
static var _nx := 0
static var _nz := 0
static var _flat := PackedFloat32Array()

## (x, z) 一帶抹平後的地勢高度。海面以下當作海面
static func ground(x: float, z: float) -> float:
	if _of != Gfx.terrain or _flat.is_empty():
		_build()
	var fx := clampf((x + MapGeo.half_x) / CELL, 0.0, _nx - 1.001)
	var fz := clampf((z + MapGeo.half_z) / CELL, 0.0, _nz - 1.001)
	var i := int(fx)
	var j := int(fz)
	var k := j * _nx + i
	return lerpf(lerpf(_flat[k], _flat[k + 1], fx - i), lerpf(_flat[k + _nx], _flat[k + _nx + 1], fx - i), fz - j)

## 往 want（海拔）靠過去的下一刻垂直速度。now＝現在的垂直速度，up／down＝最快爬升、下降，pull＝每秒最多改變多少
static func climb(at: float, want: float, now: float, up: float, down: float, pull: float, dt: float) -> float:
	var gap := want - at
	var v := minf(absf(gap) * 0.9, sqrt(1.4 * pull * absf(gap)))      # 離得越近越慢：留得及收住的距離，不會衝過頭又折回來
	return move_toward(now, clampf(v if gap > 0.0 else -v, -down, up), pull * dt)

static func _build() -> void:
	_of = Gfx.terrain
	_nx = ceili(MapGeo.half_x * 2.0 / CELL) + 1
	_nz = ceili(MapGeo.half_z * 2.0 / CELL) + 1
	var high := PackedFloat32Array()
	high.resize(_nx * _nz)
	for j in _nz:
		for i in _nx:
			var top := 0.0
			for q in 4:
				top = maxf(top, Gfx.height(i * CELL - MapGeo.half_x + (q % 2 - 0.5) * CELL * 0.5, j * CELL - MapGeo.half_z + (q / 2 - 0.5) * CELL * 0.5))
			high[j * _nx + i] = top
	for n in 3:
		high = _blur(_blur(high, 1, 0), 0, 1)
	_flat = high

## 沿一個方向平均（邊緣用最外面那一格補）
static func _blur(a: PackedFloat32Array, dx: int, dz: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(a.size())
	for j in _nz:
		for i in _nx:
			var sum := 0.0
			for k in range(-BLUR, BLUR + 1):
				sum += a[clampi(j + k * dz, 0, _nz - 1) * _nx + clampi(i + k * dx, 0, _nx - 1)]
			out[j * _nx + i] = sum / (BLUR * 2 + 1)
	return out
