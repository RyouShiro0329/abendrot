class_name GrassFires
extends Node3D
## 崖坡草火：砲擊點著的草。燒過的地方是一片焦黑，下風處的邊緣還有一排火苗，煙從整片焦地升起、往下風飄。
## 為什麼要有一整片：2026-12-26 以前只從同一個點冒白煙，沒有火也沒有焦地，看起來像土裡埋了東西在排氣（主人發現）。舊版是散在十幾公尺寬的煙加火苗。

const WIND := Vector3(0.857, 0, 0.514)        # 煙飄的方向（和 Fx.smoke 的固定漂移一致）
const LONG := 6.5                             # 焦地順風方向的半長、橫向的半寬（公尺）
const WIDE := 4.5
const BLOTS := 46                             # 一處用幾塊小焦痕拼（小塊才貼得住斜坡）
const TICK := 0.12
const NEAR := 120.0                           # 這個距離內煙比較密，看得到火苗；更遠只要有一道煙
const FAR := 320.0

var fx: Fx
var player: Unit
var spots: Array[Vector3] = []
var _burnt: Decals
var _t := 0.0

## 找 count 個地方點火：海灣上方的草坡，避開谷口、單位（工事、火砲旁邊的地是翻過的土）、彼此
func scatter(count: int, units: Array) -> void:
	_burnt = Decals.new(count * BLOTS)
	add_child(_burnt)
	for attempt in count * 40:
		if spots.size() >= count:
			break
		var x := randf_range(MapGeo.bay.x + 5.0, MapGeo.bay.y - 5.0)
		var at := Vector3(x, 0, MapGeo.cliff(x) + randf_range(12.0, 70.0))
		if _can_burn(at, units):
			at.y = Gfx.height(at.x, at.z)
			spots.append(at)
			_char(at)

func _can_burn(at: Vector3, units: Array) -> bool:
	if MapGeo.in_draw(at.x):
		return false
	for u: Unit in units:
		if Vector2(u.pos.x - at.x, u.pos.z - at.z).length() < 18.0:
			return false
	for s in spots:
		if Vector2(s.x - at.x, s.z - at.z).length() < 40.0:
			return false
	for i in 9:                               # 整片都要是長草的地，而且不能太陡
		var p := at + _inside(TAU * i / 8.0, 0.0 if i == 8 else 1.0)
		if Gfx.terrain and not Gfx.terrain.data.surface(p.x, p.z) in [0, 1, 11]:
			return false
		if absf(Gfx.height(p.x, p.z) - Gfx.height(at.x, at.z)) > 4.0:
			return false
	return true

## 焦地裡的一點：角度 0 是正下風，r＝1 在邊緣
static func _inside(angle: float, r: float) -> Vector3:
	return WIND * cos(angle) * LONG * r + Vector3(-WIND.z, 0, WIND.x) * sin(angle) * WIDE * r

## 先鋪外圈烤焦的枯褐色，再往裡鋪燒透的黑（晚鋪的稍微高一點，蓋在上面）
func _char(at: Vector3) -> void:
	for i in BLOTS:
		var inner := i >= BLOTS / 2
		var p := at + _inside(randf() * TAU, sqrt(randf()) * (0.78 if inner else 1.0))      # 開根號：灑得平均，不會擠在中間
		var c := Color(0.12, 0.1, 0.085, 0.95).lerp(Color(0.23, 0.195, 0.15, 0.95), randf()) if inner else Color(0.27, 0.22, 0.14, 0.95).lerp(Color(0.36, 0.29, 0.18, 0.95), randf())
		_burnt.stamp(Vector3(p.x, Gfx.height(p.x, p.z) + (0.08 if inner else 0.05), p.z), randf_range(3.6, 5.2), c, true)

func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or player == null:
		return
	_t = TICK
	for at in spots:
		var d := at.distance_to(player.pos)
		if d > FAR:
			continue
		if d < NEAR:
			for i in 3:                       # 火苗沿著下風那一側的邊緣
				var f := at + _inside(randf_range(-1.9, 1.9), randf_range(0.85, 1.05))
				fx.fire(Vector3(f.x, Gfx.height(f.x, f.z) + 0.2, f.z), randf_range(0.6, 1.15))
		if randf() < 0.5:                     # 煙從火線上升，不要蓋住焦地
			var s := at + _inside(randf_range(-1.4, 1.4), randf_range(0.6, 1.0))
			fx.smoke(Vector3(s.x, Gfx.height(s.x, s.z) + 0.8, s.z), 1, 1.2, Color(0.5, 0.48, 0.45), 4.0, 1.7, 1.8, 0.6)
