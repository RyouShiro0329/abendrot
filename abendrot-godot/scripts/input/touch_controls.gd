class_name TouchControls
extends Node
## 觸控與鍵鼠輸入。多指同時操作：每根手指按下時決定它是「某個按鍵」、「搖桿」還是「轉鏡頭」，之後一路歸它。
## 按鍵的位置由介面（ui/hud.gd）告訴這裡：buttons＝名稱 → 螢幕上的範圍。
## 開火鍵（aim_buttons）可以按住拖曳：拖曳量交給鏡頭（aimed），拖出去再拖回起點附近放開＝取消這次射擊（照舊版）。
## 電腦（照舊版）：方向鍵或 WASD 移動，按住滑鼠拖曳轉鏡頭（滑鼠會被當成一根手指），空白鍵或 J 兩臂開火、K 或左 Shift 左臂、L 背部、
## R 換彈種、Tab 換目標、Q 換部位、E 鎖定開關、F 自由瞄準、C 換肩、M 戰術地圖。

signal looked(delta: Vector2)
## 按鍵被按下、放開（放開時 inside＝手指還在按鍵上，沒有滑出去）
signal button_down(name: String)
signal button_up(name: String, inside: bool)
## 按住開火鍵拖曳
signal aimed(delta: Vector2)

var buttons := {}                # 名稱 → Rect2
var stick_origin := Vector2.ZERO # 搖桿中心（介面畫搖桿用）
var stick := Vector2.ZERO        # 搖桿輸入（長度 0～1；y 負的是往前）
var stick_radius := 60.0
var stick_right := false          # 左撇子：搖桿在右半邊
var last_pos := Vector2.ZERO     # 最近一次放開手指的位置（戰術地圖點格子用）

var aim_buttons: Array[String] = ["armR", "armL"]
var cancel_radius := 24.0        # 拖回起點這麼近＝取消（介面依螢幕大小設定）

var _start := {}                 # 手指編號 → 按下的位置（開火鍵用）
var _out := {}                   # 手指編號 → 是否曾經拖出去過
var _cancel := {}                # 按鍵名稱 → 現在放開會取消
var _owner := {}                 # 手指編號 → "stick"、"look" 或按鍵名稱
var _held := {}                  # 按鍵名稱 → 是否按著（觸控或鍵盤）

const KEYS := {KEY_J: ["armR", "armL"], KEY_SPACE: ["armR", "armL"], KEY_K: ["armL"], KEY_SHIFT: ["armL"], KEY_L: ["back"], KEY_R: ["shell"], KEY_TAB: ["target"],
	KEY_Q: ["part"], KEY_E: ["lock"], KEY_F: ["free"], KEY_C: ["shoulder"], KEY_M: ["map"], KEY_G: ["smoke"]}

func move() -> Vector2:
	if stick.length() > 0.05:
		return stick
	var k := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if Input.is_key_pressed(KEY_A): k.x -= 1.0
	if Input.is_key_pressed(KEY_D): k.x += 1.0
	if Input.is_key_pressed(KEY_W): k.y -= 1.0
	if Input.is_key_pressed(KEY_S): k.y += 1.0
	return k.limit_length(1.0)

func is_held(name: String) -> bool:
	return _held.get(name, false)

## 這顆開火鍵現在放開會不會取消射擊
func is_cancelling(name: String) -> bool:
	return _cancel.get(name, false)

## 開發測試用
func set_held(name: String, on: bool) -> void:
	_held[name] = on

func _button_at(p: Vector2) -> String:
	for name: String in buttons:
		if (buttons[name] as Rect2).has_point(p):
			return name
	return ""

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			var b := _button_at(ev.position)
			if b != "":
				_owner[ev.index] = b
				_held[b] = true
				_start[ev.index] = ev.position
				_out[ev.index] = false
				_cancel[b] = false
				button_down.emit(b)
			elif (ev.position.x > get_viewport().get_visible_rect().size.x * 0.6 if stick_right else ev.position.x < get_viewport().get_visible_rect().size.x * 0.4) and not _owner.values().has("stick"):
				_owner[ev.index] = "stick"
				stick_origin = ev.position
			else:
				_owner[ev.index] = "look"
		elif _owner.has(ev.index):
			last_pos = ev.position
			var who: String = _owner[ev.index]
			_owner.erase(ev.index)
			if who == "stick":
				stick = Vector2.ZERO
			elif who != "look":
				_held[who] = false
				if aim_buttons.has(who):
					button_up.emit(who, not _cancel.get(who, false))
					_cancel[who] = false
				else:
					button_up.emit(who, buttons.has(who) and (buttons[who] as Rect2).grow(12.0).has_point(ev.position))
	elif ev is InputEventScreenDrag and _owner.has(ev.index):
		var who: String = _owner[ev.index]
		if who == "stick":
			stick = ((ev.position - stick_origin) / stick_radius).limit_length(1.0)
		elif who == "look":
			looked.emit(ev.relative)
		elif aim_buttons.has(who):
			var far: float = (ev.position - (_start[ev.index] as Vector2)).length()
			if far > cancel_radius * 1.4:
				_out[ev.index] = true
			_cancel[who] = _out[ev.index] and far < cancel_radius
			aimed.emit(ev.relative)
	elif ev is InputEventKey and not ev.echo and KEYS.has(ev.keycode):
		for b: String in KEYS[ev.keycode]:
			_held[b] = ev.pressed
			if ev.pressed:
				button_down.emit(b)
			else:
				button_up.emit(b, true)
