class_name Paints
extends RefCounted
## 座機的塗裝（assets/data/paints.json，一筆一種）：只換色票，不影響重量、數值與命中外形；不用錢、不用解鎖。
## pal 是 16 個顏色，照順序：車身 a b c d、機件 m dk、活塞桿和爪子 x、木頭 w、黃銅、紅燈、玻璃、發光、青、銅管、帆布、標線。
## coat 是漆面：1＝黑漆（沒有褐鏽）、2＝野戰漆（有鏽斑）；dash＝1 的四肢多一圈虛線識別帶；camo＝迷彩斑塊多濃（0～100，斑塊用 pal 的 d 色）。載入時接在 pal 後面當第 17、18、19 個（render/gfx.gd 的 surface_material、shaders/unit.gdshader 的 worn_paint）。
## 第一筆是預設。配件跟著整台換色，不用另外處理。

static var _all := []

static func all() -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/paints.json"))
		for p: Dictionary in _all:
			p.pal = (p.pal as Array).map(func(c: String) -> int: return c.hex_to_int()) + [int(p.coat), int(p.get("dash", 0)), int(p.get("camo", 0))]
	return _all

static func has(id: String) -> bool:
	return all().any(func(p: Dictionary) -> bool: return p.id == id)

static func pal(id: String) -> Array:
	for p: Dictionary in all():
		if p.id == id:
			return p.pal
	return all()[0].pal
