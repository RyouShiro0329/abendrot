class_name TouchControls
extends Node
## 觸控與鍵鼠輸入：螢幕左側拖曳是搖桿，其餘地方拖曳是轉鏡頭；電腦用方向鍵移動、按住滑鼠左鍵拖曳轉鏡頭。

signal looked(delta: Vector2)
## 輕點一下（沒有拖曳）
signal tapped(at: Vector2)

var _stick := Vector2.ZERO
var _stick_id := -1
var _stick_from := Vector2.ZERO
var _look_id := -1
var _look_moved := 0.0

## 目前的移動輸入（長度 0～1；y 負的是往前）
func move() -> Vector2:
	if _stick.length() > 0.05:
		return _stick
	return Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

func _unhandled_input(ev: InputEvent) -> void:
	var w := float(get_tree().root.size.x)
	if ev is InputEventScreenTouch:
		if ev.pressed:
			if ev.position.x < w * 0.4 and _stick_id < 0:
				_stick_id = ev.index
				_stick_from = ev.position
			elif _look_id < 0:
				_look_id = ev.index
				_look_moved = 0.0
		else:
			if ev.index == _stick_id:
				_stick_id = -1
				_stick = Vector2.ZERO
			if ev.index == _look_id:
				_look_id = -1
				if _look_moved < 12.0:
					tapped.emit(ev.position)
	elif ev is InputEventScreenDrag:
		if ev.index == _stick_id:
			_stick = ((ev.position - _stick_from) / (w * 0.07)).limit_length(1.0)
		elif ev.index == _look_id:
			_look_moved += ev.relative.length()
			looked.emit(ev.relative)
	elif ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
		looked.emit(ev.relative)
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_SPACE:
		tapped.emit(Vector2.ZERO)
