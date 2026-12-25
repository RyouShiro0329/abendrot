class_name AimPoints
extends RefCounted
## 鎖定射擊要瞄部位的哪裡。預設是模型外框的正中間（Part.center()），但有天線、高桿、開放車架的單位，外框中間常常是空的：
## 摩托車（Klageweib）實體只到 1.2 公尺高，天線讓外框高到 2.3 公尺，正中間剛好在車頂上方，瞄得再準砲彈也從上面飛過去（2026-12-25 主人發現）。
## 這種部位改瞄 assets/units/aim.json 記的點：從四周看過去，附近打得到東西的面積最大的位置。由 tools/bake_aim.gd 產生，模型有更新時重跑。

static var _table: Dictionary = {}

## 單位檔名、部位代號 → 相對於該部位第一塊模型的位置；沒有記就回傳 INF（用外框正中間）
static func of(file: String, key: String) -> Vector3:
	if _table.is_empty():
		_table = JSON.parse_string(FileAccess.get_file_as_string("res://assets/units/aim.json"))
	var p: Variant = (_table.get(file, {}) as Dictionary).get(key)
	return Vector3(p[0], p[1], p[2]) if p is Array else Vector3.INF
