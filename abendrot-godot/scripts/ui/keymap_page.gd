class_name KeymapPage
extends RefCounted
## 電腦的自訂按鍵（系統設定 →「打開按鍵地圖」，戰場裡的設定也有）：左邊畫出鍵盤與滑鼠，每顆鍵上寫著它做什麼；右邊列出每個動作，各有三格可以綁。
## 點右邊一格，再按想用的鍵（或點左邊圖上的鍵）就換過去；Esc 取消、Delete 清掉。鍵已經有別的動作在用時直接拿過來，上面寫出是跟誰拿的。
## 綁定的資料與規則在 input/keymap.gd，這裡只管畫面。

var page: SettingsPage
var open := false
var wait_for := ""                # 正在等新鍵的動作；空字串＝沒有在等
var wait_slot := 0
var _say := ""
var _settings_scroll := []        # 回設定頁時捲回原本的位置

func _init(host: SettingsPage) -> void:
	page = host

func show() -> void:
	_settings_scroll = page.m._scroll_state()
	open = true
	_say = ""
	wait_for = ""
	page.m.reload()
	page.m._restore_scroll.call_deferred(page.m._ui, [0])

func hide() -> void:
	open = false
	wait_for = ""
	page.m.reload()
	page.m._restore_scroll.call_deferred(page.m._ui, _settings_scroll)

func build() -> void:
	var m := page.m
	var ear := KeyEar.new()
	ear.page = self
	m._ui.add_child(ear)
	var gap := m.P(9)
	var w := m._s.x - gap * 2
	var h := m._s.y - gap * 2
	var frame := m._panel(gap, gap, w, h, "deep")
	# 上：標題與提示
	m._put(m._txt("按鍵地圖", 15.84, m.k.accent, 1.5), m.P(12), m.P(11), m.P(90), m.P(24), frame)
	var hint := _say if _say != "" else "點右邊的格子，再按想用的鍵。改好會自動存起來"
	if wait_for != "":
		hint = "「%s」要用哪一顆？按下那顆鍵。Esc 取消，Delete 清掉" % Keymap.ACTIONS[wait_for].name
	m._put(m._roll(hint, 13.2, m.k.hot if wait_for != "" or _say != "" else m.k.soft, 0.0, false), m.P(104), m.P(12), w - m.P(116), m.P(22), frame)
	# 左：鍵盤與滑鼠
	var top := m.P(44)
	var foot := m.P(54)
	var left := (w - m.P(36)) * 0.6
	var board := KeyBoard.new(m.k.id, m.P(1))
	board.picked.connect(take)
	m._put(board, m.P(12), top, left, h - top - foot, frame)
	# 右：動作清單
	var x := m.P(24) + left
	var col := m._scroll(x, top, w - x - m.P(12), h - top - foot, 3.0, frame)
	var now := Keymap.current()
	var group := ""
	for a: String in Keymap.ACTIONS:
		var it: Dictionary = Keymap.ACTIONS[a]
		if it.group != group:
			group = it.group
			m._section(col, "", group)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", roundi(m.P(5)))
		var name := m._txt(it.name, 13.2, m.k.main)
		name.custom_minimum_size = Vector2(m.P(50) if it.name.length() < 5 else 0.0, 0)
		row.add_child(name)
		for slot in Keymap.SLOTS:
			var mine: Array = now[a]
			var asking := wait_for == a and wait_slot == slot
			var text := "按一顆鍵…" if asking else (Keymap.key_name(mine[slot]) if slot < mine.size() else "未設定")
			var b := m._box_button(text, ask.bind(a, slot), asking, not (slot == 0 and it.get("fixed", false)), 12.0)
			if slot >= mine.size() and not asking:
				b.add_theme_color_override("font_color", m.k.soft)
			b.custom_minimum_size = Vector2(0, m.P(27))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.set_meta("slot", [a, slot])
			row.add_child(b)
		col.add_child(row)
	# 下：還原、回設定
	var fy := h - foot + m.P(6)
	m._put(m._box_button("按鍵全部還原", _reset, false, true, 13.2), m.P(12), fy, m.P(150), m.P(40), frame)
	m._put(m._box_button("完成", hide, true, true, 13.2), w - m.P(162), fy, m.P(150), m.P(40), frame)

## 開始等玩家按鍵；再點同一格就取消
func ask(a: String, slot: int) -> void:
	_say = ""
	wait_for = "" if wait_for == a and wait_slot == slot else a
	wait_slot = slot
	page.m.reload()

## 收到一顆鍵（鍵盤、滑鼠，或在左邊的圖上點的）
func take(code: int) -> void:
	if wait_for == "":
		return
	var a := wait_for
	_say = Keymap.refusal(code)
	if _say == "":
		var from := Keymap.assign(a, wait_slot, code)
		_say = "「%s」改用 %s" % [Keymap.ACTIONS[a].name, Keymap.key_name(code)]
		if from != "":
			_say += "，原本是「%s」在用" % Keymap.ACTIONS[from].name
			if (Keymap.current()[from] as Array).is_empty():
				_say += "，它現在沒有鍵了"
	wait_for = ""
	page.m.reload()

func cancel() -> void:
	wait_for = ""
	page.m.reload()

func erase() -> void:
	Keymap.clear(wait_for, wait_slot)
	_say = "「%s」這一格清掉了" % Keymap.ACTIONS[wait_for].name
	cancel()

func _reset() -> void:
	Keymap.reset()
	_say = "按鍵都還原成預設了"
	cancel()

## 收鍵盤與滑鼠：等鍵的時候每一顆都先經過這裡，不會傳到別的地方；沒在等的時候只管 Esc 回設定頁
class KeyEar extends Node:
	var page: KeymapPage
	func _input(ev: InputEvent) -> void:
		if is_queued_for_deletion() or not ((ev is InputEventKey and not ev.echo) or ev is InputEventMouseButton) or not ev.pressed:
			return
		var code := Keymap.code_of(ev)
		if code in [-MOUSE_BUTTON_LEFT, -MOUSE_BUTTON_WHEEL_UP, -MOUSE_BUTTON_WHEEL_DOWN, -MOUSE_BUTTON_WHEEL_LEFT, -MOUSE_BUTTON_WHEEL_RIGHT]:
			return
		if page.wait_for == "":
			if code == KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				page.hide()
			return
		get_viewport().set_input_as_handled()
		match code:
			KEY_ESCAPE: page.cancel()
			KEY_DELETE: page.erase()
			_: page.take(code)
