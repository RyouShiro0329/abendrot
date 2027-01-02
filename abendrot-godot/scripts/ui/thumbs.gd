class_name Thumbs
extends RefCounted
## 縮圖：整備頁的裝備（assets/ui/gear.png）與戰地百科的單位線描圖（book.png），都由 tools/bake_thumbs.py 用遊戲的模型拍成。
## 裝備沒有自己外型的（主砲配彈、細部改裝、野戰套件、任務物資）改用圖示。

static var _sheets := {}

static func _load(sheet: String) -> Array:
	if not _sheets.has(sheet):
		_sheets[sheet] = [load("res://assets/ui/%s.png" % sheet), JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/%s.json" % sheet))]
	return _sheets[sheet]

static func has(sheet: String, name: String) -> bool:
	return (_load(sheet)[1] as Dictionary).has(name)

static func node(sheet: String, name: String, tint := Color.WHITE) -> TextureRect:
	var s := _load(sheet)
	var a: Array = s[1][name]
	var t := AtlasTexture.new()
	t.atlas = s[0]
	t.region = Rect2(a[0], a[1], a[2], a[3])
	var r := TextureRect.new()
	r.texture = t
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.modulate = tint
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

## 整備頁某一類某個選項的縮圖名稱；沒有專屬外型就回傳空字串
static func gear(cat: String, id: String) -> String:
	var name := ""
	match cat:
		"armR", "armL": name = "w_" + id
		"amR", "amL": name = "am_" + id
		"gat": name = "w_gat"
		"arm", "leg": name = cat            # 厚薄與腿型只差數值，外型相同
		"back", "ad", "eng": name = cat + "_" + id
	return name if name != "" and has("gear", name) else ""

## 沒有縮圖的選項用哪個圖示
static func gear_icon(cat: String, id: String) -> String:
	match cat:
		"ammo": return "shells"
		"kit": return "none" if id == "none" else "kit_" + id
		"store": return {"repair": "tools", "L": "reserve", "R": "reserve"}.get(id, "none")
		"eng": return "engine"
	if id == "none":
		return "none"
	if Arsenal.T025.has(id):
		return "shells"
	return "rig" if id == "tools" else id
