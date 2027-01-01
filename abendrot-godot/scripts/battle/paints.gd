class_name Paints
extends RefCounted
## 座機的塗裝（assets/data/paints.json，一筆一種）：只換色票，不影響重量、數值與命中外形；不用錢、不用解鎖。
## pal 照順序是車身 a b c d、機件 m dk、白條與亮邊 x、木頭 w。只寫這 8 個＝一般漆面，有鏽斑和掉漆；
## 再加 7 個（黃銅、紅燈、玻璃、發光、青、銅管、帆布）＝黑色漆面，沒有鏽斑（render/gfx.gd 的 surface_material、shaders/unit.gdshader 的 coat）。
## 第一筆是預設。配件跟著整台換色，不用另外處理。

static var _all := []

static func all() -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/paints.json"))
		for p: Dictionary in _all:
			p.pal = (p.pal as Array).map(func(c: String) -> int: return c.hex_to_int())
	return _all

static func has(id: String) -> bool:
	return all().any(func(p: Dictionary) -> bool: return p.id == id)

static func pal(id: String) -> Array:
	for p: Dictionary in all():
		if p.id == id:
			return p.pal
	return all()[0].pal
