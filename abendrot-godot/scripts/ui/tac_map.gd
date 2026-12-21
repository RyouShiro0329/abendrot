class_name TacMap
extends Control
## 戰術地圖本體（戰場介面開地圖時顯示）：整張戰區的底圖、每 100 公尺一格的格線、五個分區框、敵方防空射程圈、
## 地名、敵方單位（偵察到的是橘色）、作戰目標（金色菱形）、座機（黃色箭頭）、偵察過的範圍、選中的格子。
## 可以縮放（1～3.5 倍：兩指捏合、滑鼠滾輪，或介面上的放大縮小鍵）與拖曳；輕點一格＝選那一格（友軍支援用）。
## 超出範圍的部分由節點自己裁掉，所以畫的時候不必一項一項檢查有沒有出界。

signal cell_picked(cell: Vector2i)

## 五個分區（舊版 L1.REG）：［西, 南, 東, 北, 顏色］
const ZONES := [[-250, -750, 250, -250, Color(0.85, 0.76, 0.29)], [-500, -250, 0, 250, Color(0.62, 0.75, 0.42)], [0, -250, 500, 250, Color(0.5, 0.69, 0.75)],
	[-500, 250, 0, 750, Color(0.78, 0.72, 0.63)], [0, 250, 500, 750, Color(0.88, 0.54, 0.42)]]

var map: GameMap
var combat: Combat
var support: Support
var mission: Mission
var rig: CameraRig
var font: FontFile
var texture: Texture2D
var zoom := 1.0
var focus := Vector2(0.5, 0.5)   # 畫面中心對到地圖的哪裡（0～1）
var order_cell := Vector2i(-1, -1)
var _touches := {}               # 手指編號 → 位置
var _moved := 0.0
var _pinch := 0.0

func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

## 打開時把座機放在畫面中間
func open() -> void:
	zoom = 1.0
	focus = Vector2(0.5, 0.5)
	_touches.clear()

func zoom_by(k: float) -> void:
	if zoom <= 1.0 and k > 1.0:
		focus = _ratio(combat.player.pos.x, combat.player.pos.z)      # 第一次放大：以座機為中心
	zoom = clampf(zoom * k, 1.0, 3.5)
	_clamp()

func _clamp() -> void:
	var half := 0.5 / zoom
	focus = focus.clamp(Vector2(half, half), Vector2(1.0 - half, 1.0 - half))

func _ratio(x: float, z: float) -> Vector2:
	var t := map.terrain_data
	return Vector2((x - t.ground_origin.x) / t.ground_size.x, 1.0 - (z - t.ground_origin.y) / t.ground_size.y)

func _at(x: float, z: float) -> Vector2:
	return (_ratio(x, z) - focus) * zoom * size + size / 2.0

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_touches[ev.index] = ev.position
			_moved = 0.0
			_pinch = 0.0
		else:
			if _touches.size() == 1 and _moved < 12.0:
				var q: Vector2 = (ev.position - size / 2.0) / (zoom * size) + focus
				cell_picked.emit(Vector2i(clampi(int(q.x * 10.0), 0, 9), clampi(int(q.y * 15.0), 0, 14)))
			_touches.erase(ev.index)
		accept_event()
	elif ev is InputEventScreenDrag and _touches.has(ev.index):
		_touches[ev.index] = ev.position
		_moved += ev.relative.length()
		if _touches.size() >= 2:
			var pts := _touches.values()
			var apart: float = (pts[0] as Vector2).distance_to(pts[1])
			if _pinch > 0.0:
				zoom = clampf(zoom * apart / _pinch, 1.0, 3.5)
			_pinch = apart
		else:
			focus -= ev.relative / (zoom * size)
		_clamp()
		accept_event()
	elif ev is InputEventMouseButton and ev.pressed and (ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		zoom_by(1.25 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8)
		accept_event()

func _process(_dt: float) -> void:
	if visible:
		queue_redraw()

func _label(p: Vector2, text: String, color: Color, fs: int, width: float) -> void:
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_CENTER, width, fs, maxi(2, fs / 6), Color(0.05, 0.04, 0.03, 0.75))
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_CENTER, width, fs, color)

func _draw() -> void:
	var t := map.terrain_data
	var full := Rect2(_at(t.ground_origin.x, t.ground_origin.y + t.ground_size.y), size * zoom)
	if texture:
		draw_texture_rect(texture, full, false, Color(0.8, 0.8, 0.8))
	var u := size.y / 26.0
	var fs := maxi(13, roundi(u * 0.62))          # 明體：照畫面大小，不必對齊 12 的倍數
	var grid := Color(0.94, 0.9, 0.8, 0.18)
	var cell := full.size / Vector2(10, 15)
	for i in 11:
		var x := full.position.x + i * cell.x
		draw_line(Vector2(x, full.position.y), Vector2(x, full.end.y), grid, 1.0)
		if i < 10:
			_label(Vector2(x, maxf(full.position.y, 0.0) + fs), Support.COLUMNS[i], Color(0.62, 0.57, 0.48), fs, cell.x)
	for i in 16:
		var y := full.position.y + i * cell.y
		draw_line(Vector2(full.position.x, y), Vector2(full.end.x, y), grid, 1.0)
		if i < 15:
			draw_string(font, Vector2(maxf(full.position.x, 0.0) + 2.0, y + cell.y * 0.5 + fs * 0.4), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.62, 0.57, 0.48))
	var here := combat.player.pos
	for z: Array in ZONES:                 # 分區框：座機所在的那一區加粗、淡淡填色
		var a := _at(float(z[0]), float(z[3]))
		var zr := Rect2(a, _at(float(z[2]), float(z[1])) - a)
		var inside := here.x >= float(z[0]) and here.x < float(z[2]) and here.z >= float(z[1]) and here.z < float(z[3])
		if inside:
			draw_rect(zr, Color(z[4], 0.12))
		draw_rect(zr, Color(z[4], 0.9 if inside else 0.55), false, 3.0 if inside else 1.0)
	for e in combat.units:                 # 敵方防空的射程圈：支援機飛進去會被打
		var eid := str(e.data.get("eid", ""))
		if e.alive and Support.FLAK.has(eid):
			draw_circle(_at(e.pos.x, e.pos.z), float(Support.FLAK[eid][0]) / t.ground_size.x * full.size.x, Color(0.88, 0.2, 0.15, 0.07 if eid == "flak88" else 0.045))
	for l: Array in map.info.get("labels", []):
		_label(_at(float(l[1]), float(l[2])) - Vector2(u * 4.0, 0), str(l[0]), Color(0.94, 0.9, 0.8, 0.8), fs, u * 8.0)
	var dot := maxf(3.0, u * 0.22) * (1.2 if zoom > 1.6 else 1.0)
	for e in combat.units:
		if e.alive:
			draw_rect(Rect2(_at(e.pos.x, e.pos.z) - Vector2.ONE * dot / 2.0, Vector2.ONE * dot), Color(1, 0.62, 0.2) if support.marked.has(e) else Color(1, 0.35, 0.27))
	for c: Vector3 in support.recon_cells:     # 偵察過的範圍：3×3 格
		draw_rect(Rect2(_at(c.x - 150.0, c.z + 150.0), cell * 3.0), Color(1, 0.62, 0.2, 0.8), false, 2.0)
	if mission:
		for ob in mission.objectives:
			var w := mission.where(ob, combat.units, combat.ai)
			if w != Vector3.INF:
				var q := _at(w.x, w.z)
				var k := u * (0.5 if zoom > 1.6 else 0.42)
				draw_colored_polygon([q + Vector2(0, -k), q + Vector2(k, 0), q + Vector2(0, k), q + Vector2(-k, 0)], Color(0.94, 0.75, 0.3))
				draw_circle(q, k * 0.3, Color(1, 0.96, 0.76))
	if order_cell.x >= 0:
		draw_rect(Rect2(full.position + Vector2(order_cell) * cell, cell), Color(0.95, 0.78, 0.35), false, 3.0)
	var p := _at(here.x, here.z)
	var f := Vector2(sin(rig.orbit), -cos(rig.orbit))
	var side := Vector2(-f.y, f.x)
	var k2 := u * 0.6
	draw_colored_polygon([p + f * k2, p - f * k2 * 0.7 + side * k2 * 0.6, p - f * k2 * 0.7 - side * k2 * 0.6], Color(1, 0.88, 0.41))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.73, 0.63, 0.44), false, 2.0)
