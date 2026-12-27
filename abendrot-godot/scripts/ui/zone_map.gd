class_name ZoneMap
extends Control
## 出擊頁的地點小地圖：整張戰區的底圖，上面一個圈一個登陸點；選中的是黃色加十字與進場方向的虛線。點圈圈就選那個地點。

signal picked(index: int)

var zones: Array = []            # 地圖資料的 dz：[{n, p: [x, z]}…]
var selected := 0
var _key := ""
var _tex: ImageTexture
var _origin := Vector2.ZERO
var _size := Vector2.ONE

func _init(map_key: String, list: Array, now: int) -> void:
	zones = list
	selected = now
	_key = map_key
	var t: TerrainData = load("res://assets/maps/%s/terrain.res" % map_key)
	_origin = t.ground_origin
	_size = t.ground_size
	_tex = MapArt.texture(map_key, t)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _rect() -> Rect2:
	var h := size.y
	var w := h * _size.x / _size.y
	return Rect2((size.x - w) / 2.0, 0, w, h)

func _at(x: float, z: float) -> Vector2:
	var r := _rect()
	return r.position + Vector2((_origin.x + _size.x - x) / _size.x, (_origin.y + _size.y - z) / _size.y) * r.size      # 東邊（-x）在右；選單裡沒有載入地圖，不能用 MapGeo.on_map

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var best := -1
		var best_d := size.y * 0.12
		for i in zones.size():
			var d: float = ev.position.distance_to(_at(float(zones[i].p[0]), float(zones[i].p[1])))
			if d < best_d:
				best_d = d
				best = i
		if best >= 0:
			picked.emit(best)

func _draw() -> void:
	var r := _rect()
	draw_texture_rect(_tex, r, false)
	MapArt.railway(self, _key, _at, maxf(2.0, r.size.y / 130.0))
	draw_rect(r, UiTheme.DIM, false, 1.0)
	var k := r.size.y / 30.0
	for i in zones.size():
		var c := _at(float(zones[i].p[0]), float(zones[i].p[1]))
		var on := i == selected
		draw_arc(c, k, 0, TAU, 24, UiTheme.YELLOW if on else UiTheme.TEXT, 3.0 if on else 1.5)
		if on:
			draw_line(c - Vector2(k * 1.6, 0), c + Vector2(k * 1.6, 0), UiTheme.YELLOW, 1.5)
			draw_line(c - Vector2(0, k * 1.6), c + Vector2(0, k * 1.6), UiTheme.YELLOW, 1.5)
			draw_dashed_line(c + Vector2(0, k * 1.6), Vector2(c.x, r.end.y), UiTheme.YELLOW, 1.5, k * 0.6)
