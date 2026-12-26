class_name SkinRule
extends Control
## 選單頁標題底下的線：照這一頁的風格畫（手冊是雙線，其他是一條）。

var _k: UiSkin

func _init(skin: UiSkin, unit: float) -> void:
	_k = Skins.make(skin.id, self)
	_k.unit = unit
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	_k.rule(Vector2.ZERO, size.x)
