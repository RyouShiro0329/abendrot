class_name UnitCatalog
extends RefCounted
## 單位清單（assets/units/catalog.json，由轉檔工具產生）。序號和舊版的單位序號相同，地圖資料用這個序號指定單位。
## 每筆：id 序號、file 場景檔名、name 名稱、kind 種類代號、opt 其他選項。

static var _list: Array = []

static func all() -> Array:
	if _list.is_empty():
		_list = JSON.parse_string(FileAccess.get_file_as_string("res://assets/units/catalog.json"))
	return _list

## 依序號或檔名（例如 "player"、"mob_pz3"，或友軍的名字，見 world/ally_roster.gd）產生一台單位，還沒放進場景
static func make(which: Variant) -> Unit:
	var file: String = which if which is String else all()[int(which)].file
	if AllyRoster.has(file):
		return AllyRoster.make(file)
	return load("res://assets/units/%s.scn" % file).instantiate()
