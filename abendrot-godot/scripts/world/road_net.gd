class_name RoadNet
extends RefCounted
## 道路網：把地圖的道路折線（map.json 的 geo.roads，tools/map/build_map.py 產生）接成可以找路的圖。
## 給需要沿路走的單位用（battle/ai/road_march.gd、友軍戰車 battle/allied_armour.gd）。第一次問路時才建。

const LINK := 9.0                # 兩條路的點相距多近算路口（公尺）

static var lines: Array = []
static var _net: AStar2D

static func setup(roads: Array) -> void:
	lines = roads
	_net = null

static func _build() -> void:
	_net = AStar2D.new()
	var cells := {}              # 10 公尺一格，找路口只比附近的點
	var id := 0
	for r in lines.size():
		for i in (lines[r] as Array).size():
			var p := Vector2(lines[r][i][0], lines[r][i][1])
			_net.add_point(id, p)
			if i > 0:
				_net.connect_points(id - 1, id)
			var c := Vector2i((p / 10.0).floor())
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					for other: Array in cells.get(c + Vector2i(dx, dy), []):
						if other[1] != r and _net.get_point_position(other[0]).distance_to(p) < LINK:
							_net.connect_points(other[0], id)
			if not cells.has(c):
				cells[c] = []
			cells[c].append([id, r])
			id += 1

## 離 at 最近的道路上的點
static func nearest(at: Vector2) -> Vector2:
	if _net == null:
		_build()
	return _net.get_point_position(_net.get_closest_point(at)) if _net.get_point_count() > 0 else at

## 從 from 到 to 沿路怎麼走（最近的路上點之間）；路不通就是空的。shut＝這幾個地方附近走不通，繞別條
static func path(from: Vector2, to: Vector2, shut: Array = []) -> PackedVector2Array:
	if _net == null:
		_build()
	if _net.get_point_count() == 0:
		return PackedVector2Array()
	var closed: Array[int] = []
	if not shut.is_empty():
		for id in _net.get_point_ids():
			if shut.any(func(s: Vector2) -> bool: return s.distance_to(_net.get_point_position(id)) < LINK):
				closed.append(id)
				_net.set_point_disabled(id)
	var out := _net.get_point_path(_net.get_closest_point(from), _net.get_closest_point(to))
	for id in closed:
		_net.set_point_disabled(id, false)
	return out
