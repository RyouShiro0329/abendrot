class_name KeyBoard
extends Control
## 按鍵地圖左邊那張圖：標準鍵盤的主要區域加滑鼠，有動作的鍵亮起來、寫上動作的名稱。點一顆鍵送出 picked。
## 照這一頁的介面風格畫（ui/skin/）。圖上沒有的鍵（九宮格、PgUp…）一樣可以綁，只是看右邊的清單。

signal picked(code: int)

## 一排一排的鍵：[鍵, 寬度]，每排總寬 15；0＝空位
const ROWS := [
	[[KEY_ESCAPE, 1.0], [0, 1.0], [KEY_F1, 1.0], [KEY_F2, 1.0], [KEY_F3, 1.0], [KEY_F4, 1.0], [0, 0.5], [KEY_F5, 1.0], [KEY_F6, 1.0], [KEY_F7, 1.0], [KEY_F8, 1.0], [0, 0.5], [KEY_F9, 1.0], [KEY_F10, 1.0], [KEY_F11, 1.0], [KEY_F12, 1.0]],
	[[KEY_QUOTELEFT, 1.0], [KEY_1, 1.0], [KEY_2, 1.0], [KEY_3, 1.0], [KEY_4, 1.0], [KEY_5, 1.0], [KEY_6, 1.0], [KEY_7, 1.0], [KEY_8, 1.0], [KEY_9, 1.0], [KEY_0, 1.0], [KEY_MINUS, 1.0], [KEY_EQUAL, 1.0], [KEY_BACKSPACE, 2.0]],
	[[KEY_TAB, 1.5], [KEY_Q, 1.0], [KEY_W, 1.0], [KEY_E, 1.0], [KEY_R, 1.0], [KEY_T, 1.0], [KEY_Y, 1.0], [KEY_U, 1.0], [KEY_I, 1.0], [KEY_O, 1.0], [KEY_P, 1.0], [KEY_BRACKETLEFT, 1.0], [KEY_BRACKETRIGHT, 1.0], [KEY_BACKSLASH, 1.5]],
	[[KEY_CAPSLOCK, 1.75], [KEY_A, 1.0], [KEY_S, 1.0], [KEY_D, 1.0], [KEY_F, 1.0], [KEY_G, 1.0], [KEY_H, 1.0], [KEY_J, 1.0], [KEY_K, 1.0], [KEY_L, 1.0], [KEY_SEMICOLON, 1.0], [KEY_APOSTROPHE, 1.0], [KEY_ENTER, 2.25]],
	[[KEY_SHIFT, 2.25], [KEY_Z, 1.0], [KEY_X, 1.0], [KEY_C, 1.0], [KEY_V, 1.0], [KEY_B, 1.0], [KEY_N, 1.0], [KEY_M, 1.0], [KEY_COMMA, 1.0], [KEY_PERIOD, 1.0], [KEY_SLASH, 1.0], [KEY_SHIFT, 2.75]],
	[[KEY_CTRL, 1.5], [KEY_ALT, 1.5], [KEY_SPACE, 5.0], [KEY_ALT, 1.5], [KEY_CTRL, 1.5], [KEY_LEFT, 1.0], [KEY_UP, 1.0], [KEY_DOWN, 1.0], [KEY_RIGHT, 1.0]],
	[[-MOUSE_BUTTON_LEFT, 3.0], [-MOUSE_BUTTON_MIDDLE, 3.0], [-MOUSE_BUTTON_RIGHT, 3.0], [-MOUSE_BUTTON_XBUTTON1, 3.0], [-MOUSE_BUTTON_XBUTTON2, 3.0]],
]

var _k: UiSkin

func _init(skin: String, unit: float) -> void:
	_k = Skins.make(skin, self)
	_k.unit = unit
	_k.shade = Color(0, 0, 0, 0)
	_k.font = UiTheme.serif()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

## 每一顆鍵在哪裡：[[鍵, 範圍], …]。滑鼠那一排和鍵盤隔開一點
func caps() -> Array:
	var out := []
	var gap := _k.P(2)
	var split := _k.P(7)
	var cell := Vector2(size.x / 15.0, (size.y - split) / ROWS.size())
	for y in ROWS.size():
		var x := 0.0
		for c: Array in ROWS[y]:
			if c[0] != 0:
				out.append([c[0], Rect2(x * cell.x, y * cell.y + (split if y == ROWS.size() - 1 else 0.0), float(c[1]) * cell.x - gap, cell.y - gap)])
			x += float(c[1])
	return out

func _draw() -> void:
	var now := Keymap.current()
	var does := {}
	for a: String in now:
		for code: int in now[a]:
			does[code] = Keymap.ACTIONS[a].get("short", Keymap.ACTIONS[a].name)
	if not Game.settings.mlook:
		does[-MOUSE_BUTTON_LEFT] = "拖曳轉鏡頭"
	for c: Array in caps():
		var code: int = c[0]
		var r: Rect2 = c[1]
		var on := does.has(code)
		_k.plate("ink" if on else "open", r)
		var name := Keymap.key_name(code)
		var mid := r.get_center()
		var room := r.size.x - _k.P(3)
		if on:
			_k.text(Vector2(mid.x, r.position.y + r.size.y * 0.28), name, 8.5, _k.tone("ink"), HORIZONTAL_ALIGNMENT_CENTER, room)
			_k.text(Vector2(mid.x, r.position.y + r.size.y * 0.70), does[code], 9.5, _k.tone("ink"), HORIZONTAL_ALIGNMENT_CENTER, room)
		else:
			_k.text(mid, name, 9.0, _k.soft, HORIZONTAL_ALIGNMENT_CENTER, room)

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		for c: Array in caps():
			if (c[1] as Rect2).has_point(ev.position):
				picked.emit(c[0])
				return
