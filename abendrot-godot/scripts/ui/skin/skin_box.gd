class_name SkinBox
extends Control
## 選單頁的一塊底：照這一頁的風格畫一種格子（look＝skin.gd 開頭列的名稱）。版面、清單的一列、按鍵都用它墊在下面。
## 墊在按鍵下面時跟著按鍵的狀態換：不能按＝off、按著＝ink。

var look := "open"
var key: Button                   # 墊在哪顆按鍵下面；沒有就是單純的底
var _k: UiSkin

func _init(skin: UiSkin, unit: float, what: String) -> void:
	_k = Skins.make(skin.id, self)
	_k.unit = unit
	look = what
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

## 墊到按鍵下面，大小跟著按鍵
func under(b: Button) -> void:
	key = b
	show_behind_parent = true
	b.add_child(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	b.draw.connect(queue_redraw)           # 按下、放開、停用時按鍵會重畫，底跟著換

func now() -> String:
	if key == null:
		return look
	if key.disabled:
		return "off"
	return "ink" if key.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED] else look

func _draw() -> void:
	_k.plate(now(), Rect2(Vector2.ZERO, size))
