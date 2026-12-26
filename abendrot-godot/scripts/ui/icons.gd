class_name Icons
extends RefCounted
## 介面圖示：assets/ui/icons.png 是一張白色圖集（tools/bake_icons.py 畫的，要改或新增圖示就改那個檔再重跑），顏色由這裡上。
## 自己畫的介面（戰場）用 draw()，用節點排的頁面（選單）用 node()。名稱找不到就畫「⋯」，並在開發版印警告。

const CELL := 96.0
const COLS := 12

static var _sheet: Texture2D
static var _cells := {}

static func _load() -> void:
	if _sheet == null:
		_sheet = load("res://assets/ui/icons.png")
		_cells = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/icons.json"))

static func has(name: String) -> bool:
	_load()
	return _cells.has(name)

static func region(name: String) -> Rect2:
	_load()
	if not _cells.has(name):
		push_warning("沒有這個圖示：" + name)
	var i := int(_cells.get(name, _cells["more"]))
	return Rect2((i % COLS) * CELL, (i / COLS) * CELL, CELL, CELL)

## 以 at 為中心畫一個 size×size 的圖示
static func draw(on: CanvasItem, name: String, at: Vector2, size: float, color: Color) -> void:
	on.draw_texture_rect_region(_sheet_of(), Rect2(at - Vector2(size, size) / 2.0, Vector2(size, size)), region(name), color)

static func _sheet_of() -> Texture2D:
	_load()
	return _sheet

## 選單頁用的圖示節點
static func node(name: String, size: float, color: Color) -> TextureRect:
	var a := AtlasTexture.new()
	a.atlas = _sheet_of()
	a.region = region(name)
	var t := TextureRect.new()
	t.texture = a
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.modulate = color
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

## 作戰目標用哪個圖示（照名稱裡的字）
const GOALS := [["砲廓", "bunker"], ["海岸砲", "coast"], ["砲兵", "battery"], ["機場", "hangar"], ["指揮", "hq"], ["雷達", "hq"], ["油", "facility"], ["彈藥", "shells"], ["列車", "train"]]

static func goal(title: String) -> String:
	for g: Array in GOALS:
		if title.contains(g[0]):
			return g[1]
	return "star"
