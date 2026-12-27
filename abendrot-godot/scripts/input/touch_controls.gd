class_name TouchControls
extends Node
## 觸控與鍵鼠輸入。多指同時操作：每根手指按下時決定它是「某個按鍵」、「搖桿」還是「轉鏡頭」，之後一路歸它。
## 按鍵的位置由介面（ui/hud.gd）告訴這裡：buttons＝名稱 → 螢幕上的範圍。
## 開火鍵（aim_buttons）可以按住拖曳：拖曳量交給鏡頭（aimed），拖出去再拖回起點附近放開＝取消這次射擊（照舊版）。
## 電腦（按鍵照舊版，登記在引擎的按鍵對應裡，見 ACTIONS）：方向鍵或 WASD 移動，按住滑鼠拖曳轉鏡頭（滑鼠會被當成一根手指），空白鍵或 J 兩臂開火、K 或左 Shift 左臂、L 背部、
## R 換彈種、Tab 換目標、Q 換部位、E 鎖定開關、F 自由瞄準、C 換肩、M 戰術地圖、X 維修、B 爆破、V 按住看支援機、Esc 設定。
## 點一下畫面上的敵人＝鎖定它（點到哪個部位就瞄哪個部位）；兩指捏合或滑鼠滾輪縮放鏡頭；按住轉鏡頭的手指要移動超過 8 像素才開始轉（照舊版）。

signal looked(delta: Vector2)
## 點一下畫面（手指幾乎沒移動就放開）：拿來點敵人換目標（照舊版 tap）
signal tapped(at: Vector2)
## 兩指捏合：比例（>1＝手指張開）；滑鼠滾輪也算
## 是不是觸控裝置（手機、平板）：手機版在自由瞄準多一顆「瞄準鏡」鍵，電腦版用滾輪進出（主人 2026-12-22）
static func touch_device() -> bool:
	# 不能用 DisplayServer.is_touchscreen_available()：專案開了「用滑鼠模擬觸控」，電腦上也會回報有。直接看平台。
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios") or DevArgs.has("touch")

signal pinched(ratio: float)
signal wheeled(ratio: float)      # 電腦的滾輪：一格一格的，和兩指捏合分開（進出瞄準鏡的門檻不同）
## 按鍵被按下、放開（放開時 inside＝手指還在按鍵上，沒有滑出去）
signal button_down(name: String)
signal button_up(name: String, inside: bool)
## 按住開火鍵拖曳
signal aimed(delta: Vector2)

var buttons := {}                # 名稱 → Rect2
var touch := {}                  # 名稱 → 按得到的範圍（只列和看到的不一樣大的，見 ui/hud_layout.gd）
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
var _keyed := {}                 # 鍵盤按住的鍵
var from_key := false            # 正在送出的 button_down／button_up 是不是鍵盤按的
var _held := {}                  # 按鍵名稱 → 是否按著（觸控或鍵盤）
var _moved := {}                 # 手指編號 → 轉鏡頭的手指累計移動了多少（舊版的 CSS 像素；不到 8 就放開＝點一下，照舊版）
var _pos := {}                   # 手指編號 → 現在位置（兩指捏合用）
var _pinch := 0.0                # 上一次兩指距離
const TAP_SLOP := 8.0
## 還有幾秒不收按鍵（搖桿與轉鏡頭照收）。整組按鍵換掉的那一刻用：在戰術地圖連點「確認派機」，地圖一關，
## 第二下會落在底下的飛彈鍵上，白白打掉一輪（主人 2026-12-26 回報連點會吃掉道具）
var _deaf := 0.0
const DEAF := 0.45

## 鍵盤：用引擎的按鍵對應（InputMap）。每個動作對應一組按鍵，按下去等於按了哪幾顆戰場按鍵。
## 之後要讓玩家改鍵，改 InputMap 裡這些動作的按鍵就好，這裡不用動。
const ACTIONS := {
	"ab_fire": {"keys": [KEY_J, KEY_SPACE], "buttons": ["armR", "armL"]},
	"ab_fire_left": {"keys": [KEY_K, KEY_SHIFT], "buttons": ["armL"]},
	"ab_back": {"keys": [KEY_L], "buttons": ["back"]},
	"ab_shell": {"keys": [KEY_R], "buttons": ["shell"]},
	"ab_target": {"keys": [KEY_TAB], "buttons": ["target"]},
	"ab_part": {"keys": [KEY_Q], "buttons": ["part"]},
	"ab_lock": {"keys": [KEY_E], "buttons": ["lock"]},
	"ab_free": {"keys": [KEY_F], "buttons": ["free"]},
	"ab_shoulder": {"keys": [KEY_C], "buttons": ["shoulder"]},
	"ab_scope": {"keys": [KEY_Z], "buttons": ["scope"]},
	"ab_map": {"keys": [KEY_M], "buttons": ["map"]},
	"ab_smoke": {"keys": [KEY_G], "buttons": ["smoke"]},
	"ab_repair": {"keys": [KEY_X], "buttons": ["repair"]},
	"ab_charge": {"keys": [KEY_B], "buttons": ["charge"]},
	"ab_watch": {"keys": [KEY_V], "buttons": ["fly"]},
	"ab_settings": {"keys": [KEY_ESCAPE], "buttons": ["set"]},
}
const MOVES := {"ab_left": [KEY_A, KEY_LEFT], "ab_right": [KEY_D, KEY_RIGHT], "ab_up": [KEY_W, KEY_UP], "ab_down": [KEY_S, KEY_DOWN]}

func _ready() -> void:
	var all := {}
	for a: String in ACTIONS:
		all[a] = ACTIONS[a].keys
	all.merge(MOVES)
	for a: String in all:
		if InputMap.has_action(a):
			continue
		InputMap.add_action(a)
		for key: int in all[a]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(a, ev)

func _process(dt: float) -> void:
	_deaf -= dt

## 按鍵整組換掉了
func swapped() -> void:
	_deaf = DEAF

func move() -> Vector2:
	if stick.length() > 0.05:
		return stick
	var k := Input.get_vector("ab_left", "ab_right", "ab_up", "ab_down")
	return k.limit_length(1.0)

## 這顆鍵是用鍵盤按住的（開火鍵用觸控是放開才開火，用鍵盤是按住就一直打）
func is_keyed(name: String) -> bool:
	return _keyed.get(name, false)

func is_held(name: String) -> bool:
	return _held.get(name, false)

## 有沒有一根手指按在 r 裡面沒有移動（長按座機受損圖看損壞清單用）。只看轉鏡頭的手指，拖曳照樣是轉鏡頭
func resting(r: Rect2) -> bool:
	for i: int in _owner:
		if _owner[i] == "look" and float(_moved.get(i, 0.0)) < TAP_SLOP and r.has_point(_start.get(i, Vector2.INF)):
			return true
	return false

## 這顆開火鍵現在放開會不會取消射擊
func is_cancelling(name: String) -> bool:
	return _cancel.get(name, false)

## 開發測試用
func set_held(name: String, on: bool) -> void:
	_held[name] = on

## 手指按在哪一顆鍵上。看得到的那一塊優先；只落在放大的觸控範圍裡、又同時碰到好幾顆的話，算離中心最近的
func _button_at(p: Vector2) -> String:
	var best := ""
	var near := INF
	for name: String in buttons:
		var r: Rect2 = buttons[name]
		if not (touch.get(name, r) as Rect2).has_point(p):
			continue
		if r.has_point(p):
			return name
		var d := r.get_center().distance_to(p)
		if d < near:
			near = d
			best = name
	return best

## 放開一根手指（正常放開、或系統取消觸控時都走這裡）
func _release(index: int, at: Vector2, canceled := false) -> void:
	if not _owner.has(index):
		return
	last_pos = at
	var who: String = _owner[index]
	_owner.erase(index)
	_pos.erase(index)
	_pinch = 0.0
	if who == "none":
		return
	if who == "stick":
		stick = Vector2.ZERO
	elif who == "look":
		if not canceled and float(_moved.get(index, 0.0)) < TAP_SLOP and _looks() == 0:
			tapped.emit(at)
	else:
		_held[who] = false
		if aim_buttons.has(who):
			button_up.emit(who, not canceled and not _cancel.get(who, false))
			_cancel[who] = false
		else:
			button_up.emit(who, not canceled and buttons.has(who) and (touch.get(who, buttons[who]) as Rect2).grow(12.0).has_point(at))
	_moved.erase(index)

## 裝置像素 → 舊版的 CSS 像素（手機螢幕一個 CSS 像素是 2～3 個裝置像素），轉鏡頭手感才和舊版一樣、不因手機不同而不同
func _css(v: Vector2) -> Vector2:
	return v / maxf(1.0, DisplayServer.screen_get_scale())

func _looks() -> int:
	return _owner.values().count("look")

## 全部手指當成放開（切到背景、失去焦點時，系統可能不會送放開事件，不處理的話搖桿或按鍵會一直卡著）
func release_all() -> void:
	for i in _owner.keys():
		_release(i, _pos.get(i, Vector2.ZERO), true)
	for name: String in _held.keys():        # 鍵盤按著的也要放掉：遊戲暫停或切走視窗時收不到放開，回來會一直開火
		if _held[name]:
			_held[name] = false
			button_up.emit(name, false)
	_keyed.clear()
	stick = Vector2.ZERO

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		release_all()

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			if _owner.has(ev.index):            # 同一根手指沒收到放開就又按下：先把舊的放掉，免得卡住
				_release(ev.index, ev.position, true)
			_pos[ev.index] = ev.position
			var b := _button_at(ev.position)
			if b != "" and _deaf > 0.0:
				_owner[ev.index] = "none"
			elif b != "":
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
				_start[ev.index] = ev.position
				_moved[ev.index] = 0.0
				_pinch = 0.0
		else:
			_release(ev.index, ev.position, ev.canceled)
	elif ev is InputEventScreenDrag and _owner.has(ev.index):
		var who: String = _owner[ev.index]
		_pos[ev.index] = ev.position
		if who == "stick":
			stick = ((ev.position - stick_origin) / stick_radius).limit_length(1.0)
		elif who == "look":
			var rel := _css(ev.relative)
			_moved[ev.index] = float(_moved.get(ev.index, 0.0)) + absf(rel.x) + absf(rel.y)
			if _looks() >= 2:                    # 兩指在畫面上：捏合縮放（照舊版），不轉鏡頭
				var pts: Array[Vector2] = []
				for i in _owner:
					if _owner[i] == "look" and _pos.has(i):
						pts.append(_pos[i])
				if pts.size() >= 2:
					var d := pts[0].distance_to(pts[1])
					if _pinch > 0.0 and d > 0.0:
						pinched.emit(d / _pinch)
					_pinch = d
				_moved[ev.index] = TAP_SLOP      # 捏合過就不算點一下
			elif float(_moved[ev.index]) > TAP_SLOP:
				looked.emit(rel)
		elif aim_buttons.has(who):
			var far: float = (ev.position - (_start[ev.index] as Vector2)).length()
			if far > cancel_radius * 1.4:
				_out[ev.index] = true
			_cancel[who] = _out[ev.index] and far < cancel_radius
			aimed.emit(_css(ev.relative))
		elif who != "none" and bool(Game.settings.get("btn_look", false)):
			looked.emit(_css(ev.relative))
	elif ev is InputEventMouseButton and ev.pressed and (ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		wheeled.emit(1.1 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.1)   # 電腦：滾輪縮放
	elif ev is InputEventKey and not ev.echo:
		for a: String in ACTIONS:
			if ev.is_action_pressed(a) or ev.is_action_released(a):
				for b: String in ACTIONS[a].buttons:
					_held[b] = ev.pressed
					_keyed[b] = ev.pressed
					from_key = true
					if ev.pressed:
						button_down.emit(b)
					else:
						button_up.emit(b, true)
					from_key = false
