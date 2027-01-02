class_name Keymap
extends RefCounted
## 電腦的按鍵對應：每個動作叫什麼、預設用哪幾顆鍵、等於按了戰場上哪幾顆按鍵。玩家改過的存在系統設定的 keys（動作 → 鍵的清單），
## 改鍵的畫面在 ui/keymap_page.gd；apply() 把結果寫進引擎的按鍵對應（InputMap），戰場（input/touch_controls.gd）照著作用。
## 一顆鍵用一個整數表示：正的是鍵盤位置（physical_keycode，換輸入法或鍵盤配置都不受影響），負的是滑鼠按鍵（-1 左鍵、-2 右鍵、-3 中鍵、-8 與 -9 側鍵）。
## 滾輪（縮放）固定，不能改。滑鼠左鍵綁的動作只在滑鼠直接轉視角時有作用（input/mouse_look.gd），游標出現時左鍵就是點畫面。
## 滑鼠左鍵左手、右鍵右手（主人 2027-01-01：「左右手武器放在左右鍵」，和《機戰傭兵 6》一樣），中鍵換目標。

const SLOTS := 3                     # 每個動作最多幾顆鍵
## on＝這顆戰場按鍵正在畫面上才有作用（撤離、裝定距離、補彈只在某些時刻出現）；fixed＝預設的那顆鍵拿不掉（Esc 一定打得開設定）
const ACTIONS := {
	"ab_up": {"name": "前進", "group": "移動", "keys": [KEY_W, KEY_UP]},
	"ab_down": {"name": "後退", "group": "移動", "keys": [KEY_S, KEY_DOWN]},
	"ab_left": {"name": "左移", "group": "移動", "keys": [KEY_A, KEY_LEFT]},
	"ab_right": {"name": "右移", "group": "移動", "keys": [KEY_D, KEY_RIGHT]},
	"ab_fire": {"name": "兩臂齊射", "short": "齊射", "group": "武器", "keys": [KEY_SPACE, KEY_J], "buttons": ["armR", "armL"]},
	"ab_fire_left": {"name": "左臂", "group": "武器", "keys": [-MOUSE_BUTTON_LEFT, KEY_SHIFT, KEY_K], "buttons": ["armL"]},
	"ab_fire_right": {"name": "右臂", "group": "武器", "keys": [-MOUSE_BUTTON_RIGHT], "buttons": ["armR"]},
	"ab_back": {"name": "背部", "group": "武器", "keys": [KEY_1, KEY_L], "buttons": ["back"]},
	"ab_shell": {"name": "彈種", "group": "武器", "keys": [KEY_2], "buttons": ["shell"]},
	"ab_reload": {"name": "裝彈", "group": "武器", "keys": [KEY_R], "buttons": ["reload"], "on": true},
	"ab_target": {"name": "換目標", "group": "瞄準", "keys": [KEY_TAB, -MOUSE_BUTTON_MIDDLE], "buttons": ["target"]},
	"ab_part": {"name": "部位", "group": "瞄準", "keys": [KEY_Q], "buttons": ["part"]},
	"ab_lock": {"name": "鎖定", "group": "瞄準", "keys": [KEY_E], "buttons": ["lock"]},
	"ab_free": {"name": "自由瞄準", "short": "自由", "group": "瞄準", "keys": [KEY_F], "buttons": ["free"]},
	"ab_scope": {"name": "瞄準鏡", "group": "瞄準", "keys": [KEY_Z], "buttons": ["scope"]},
	"ab_shoulder": {"name": "換肩", "group": "瞄準", "keys": [KEY_C], "buttons": ["shoulder"]},
	"ab_range_up": {"name": "距離＋", "group": "瞄準", "keys": [KEY_EQUAL], "buttons": ["rng_up"], "on": true},
	"ab_range_down": {"name": "距離－", "group": "瞄準", "keys": [KEY_MINUS], "buttons": ["rng_dn"], "on": true},
	"ab_repair": {"name": "維修", "group": "支援", "keys": [KEY_X], "buttons": ["repair"]},
	"ab_store": {"name": "補彈", "group": "支援", "keys": [KEY_T], "buttons": ["store"], "on": true},
	"ab_smoke": {"name": "煙幕", "group": "支援", "keys": [KEY_G], "buttons": ["smoke"]},
	"ab_charge": {"name": "爆破", "group": "支援", "keys": [KEY_B], "buttons": ["charge"]},
	"ab_map": {"name": "地圖", "group": "其他", "keys": [KEY_M], "buttons": ["map"]},
	"ab_watch": {"name": "看飛機", "group": "其他", "keys": [KEY_V], "buttons": ["fly"]},
	"ab_brief": {"name": "任務目標", "short": "任務", "group": "其他", "keys": [KEY_O], "buttons": ["brief"], "on": true},
	"ab_cursor": {"name": "按住叫出游標", "short": "游標", "group": "其他", "keys": [KEY_QUOTELEFT]},
	"ab_evac": {"name": "撤離", "group": "其他", "keys": [KEY_P], "buttons": ["evac"], "on": true},
	"ab_settings": {"name": "設定", "group": "其他", "keys": [KEY_ESCAPE], "buttons": ["set"], "fixed": true},
}

const NAMES := {KEY_SPACE: "空白鍵", KEY_ESCAPE: "Esc", KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_MINUS: "-", KEY_EQUAL: "=", KEY_QUOTELEFT: "`",
	KEY_BRACKETLEFT: "[", KEY_BRACKETRIGHT: "]", KEY_BACKSLASH: "\\", KEY_SEMICOLON: ";", KEY_APOSTROPHE: "'", KEY_COMMA: ",", KEY_PERIOD: ".", KEY_SLASH: "/", KEY_CAPSLOCK: "Caps",
	KEY_BACKSPACE: "Back", KEY_PAGEUP: "PgUp", KEY_PAGEDOWN: "PgDn", KEY_INSERT: "Ins",
	-MOUSE_BUTTON_LEFT: "滑鼠左鍵", -MOUSE_BUTTON_RIGHT: "滑鼠右鍵", -MOUSE_BUTTON_MIDDLE: "滑鼠中鍵", -MOUSE_BUTTON_XBUTTON1: "滑鼠側鍵1", -MOUSE_BUTTON_XBUTTON2: "滑鼠側鍵2"}
## 網頁版不能用的鍵：瀏覽器自己要用（按著 Ctrl 再按 W 前進，分頁會被關掉）
const BROWSER := [KEY_CTRL, KEY_ALT, KEY_F5, KEY_F11, KEY_F12]

static func key_name(code: int) -> String:
	if NAMES.has(code):
		return NAMES[code]
	return OS.get_keycode_string(code as Key).replace("Kp ", "Num ")

## 玩家改過的內容。存檔壞掉（不認得的動作、不是數字、不能用的鍵）就當作沒改過
static func _custom() -> Dictionary:
	var out := {}
	var saved: Variant = Game.settings.get("keys", {})
	if saved is Dictionary:
		for a: Variant in saved:
			if ACTIONS.has(a) and saved[a] is Array:
				var list: Array[int] = []
				for k: Variant in saved[a]:
					if (k is float or k is int) and refusal(int(k)) == "" and not list.has(int(k)) and list.size() < SLOTS:
						list.append(int(k))
				if ACTIONS[a].get("fixed", false):
					list = _pinned(a, list)
				out[a] = list
	return out

## 固定的那一顆永遠排第一
static func _pinned(a: String, list: Array[int]) -> Array[int]:
	var first: int = ACTIONS[a].keys[0]
	list.erase(first)
	list.push_front(first)
	return list.slice(0, SLOTS)

## 每個動作現在用哪幾顆鍵。沒改過的用預設，但預設的鍵被玩家拿去給別的動作用時就讓出來
static func current() -> Dictionary:
	var mine := _custom()
	var out := {}
	var used := {}
	for a: String in ACTIONS:
		if mine.has(a):
			out[a] = (mine[a] as Array[int]).filter(func(k: int) -> bool: return not used.has(k))
			for k: int in out[a]:
				used[k] = true
	for a: String in ACTIONS:
		if not mine.has(a):
			out[a] = (ACTIONS[a].keys as Array).filter(func(k: int) -> bool: return not used.has(k))
	return out

## 這顆鍵現在是哪個動作；沒有就是空字串
static func owner(code: int) -> String:
	var now := current()
	for a: String in now:
		if (now[a] as Array).has(code):
			return a
	return ""

## 不能拿來用的鍵回傳原因，可以用就是空字串
static func refusal(code: int) -> String:
	if code == KEY_ESCAPE:
		return "Esc 固定用來開設定"
	if code == 0 or code == KEY_META or (code < 0 and not NAMES.has(code)):
		return "這顆鍵不能用"
	if OS.has_feature("web") and BROWSER.has(code):
		return "瀏覽器要用「%s」，請換一顆" % key_name(code)
	return ""

## 把 code 放進動作 a 的第 slot 格。別的動作正在用這顆鍵就拿過來，回傳原本是哪個動作（沒有就是空字串）
static func assign(a: String, slot: int, code: int) -> String:
	var now := current()
	var from := owner(code)
	if from == a:                        # 本來就是這個動作的鍵：搬到這一格（另一格原本的換過去）
		var mine: Array = now[a]
		var at := mine.find(code)
		if slot < mine.size():
			mine[at] = mine[slot]
			mine[slot] = code
		_save(now, [a])
		return ""
	if from != "":
		(now[from] as Array).erase(code)
	if slot < (now[a] as Array).size():
		now[a][slot] = code
	else:
		(now[a] as Array).append(code)
	_save(now, [a] if from == "" else [a, from])
	return from

static func clear(a: String, slot: int) -> void:
	var now := current()
	if slot < (now[a] as Array).size():
		(now[a] as Array).remove_at(slot)
		_save(now, [a])

static func reset() -> void:
	Game.settings.keys = {}
	Game.save_settings()
	apply()

## 只記改過的動作，以後加新動作或改預設時，沒動過的會跟著更新
static func _save(now: Dictionary, touched: Array) -> void:
	var keep := {}
	var mine := _custom()
	for a: String in ACTIONS:
		if mine.has(a) or touched.has(a):
			keep[a] = now[a]
	Game.settings.keys = keep
	Game.save_settings()
	apply()

## 寫進引擎的按鍵對應
static func apply() -> void:
	var now := current()
	for a: String in now:
		if InputMap.has_action(a):
			InputMap.action_erase_events(a)
		else:
			InputMap.add_action(a)
		for code: int in now[a]:
			var ev: InputEvent
			if code < 0:
				ev = InputEventMouseButton.new()
				ev.button_index = -code
			else:
				ev = InputEventKey.new()
				ev.physical_keycode = code
			ev.device = -1                 # 任何一組鍵盤、滑鼠
			InputMap.action_add_event(a, ev)

## 一個輸入事件是哪一顆鍵；不是按鍵就是 0
static func code_of(ev: InputEvent) -> int:
	if ev is InputEventKey:
		return int(ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode)
	if ev is InputEventMouseButton:
		return -int(ev.button_index)
	return 0
