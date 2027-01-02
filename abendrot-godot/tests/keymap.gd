extends "res://tests/battle_case.gd"
# 電腦的自訂按鍵與第一次開遊戲的音量（主人 2027-01-01）：送真的鍵盤與滑鼠事件進遊戲，看戰場有沒有照著作用。
# 用法見 battle_case.gd；開場參數 --norotate --battle --nocine --at=-30,-600 --grace=99 --calm

func cases() -> void:
	await seconds(1.0)
	say(is_equal_approx(float(Game.defaults().vol), Game.PC_VOLUME), "電腦第一次開，音量是 50%", str(Game.defaults().vol))
	var bus := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))
	say(absf(bus - linear_to_db(float(Game.settings.vol))) < 0.1, "實際輸出也照這個音量", "%.1f 分貝" % bus)
	var twice := []
	var seen := {}
	for a: String in Keymap.ACTIONS:
		for k: int in Keymap.ACTIONS[a].keys:
			if seen.has(k):
				twice.append(Keymap.key_name(k))
			seen[k] = true
	say(twice.is_empty(), "預設沒有一顆鍵給兩個動作", "%d 顆" % seen.size())

	# 從戰場的設定打開，綁鍵
	await _key(KEY_ESCAPE)
	var page := find(root, "/ui/battle_settings.gd") as BattleSettings
	say(page != null and paused, "Esc 打開設定", "")
	if page == null:
		return
	var open: Button = null
	for b: Button in page.find_children("*", "Button", true, false):
		if b.text == "打開按鍵地圖":
			open = b
	say(open != null, "設定裡有「打開按鍵地圖」", "")
	if open == null:
		return
	open.pressed.emit()
	await wait(3)
	var keys: KeymapPage = page._page.keys
	await _layout_check(page)
	_slot(page, "ab_map", 0).pressed.emit()
	await wait(2)
	await _key(KEY_N)
	say(Keymap.current().ab_map == [KEY_N] and keys.wait_for == "", "點一格、按 N，地圖就改用 N", str(Keymap.current().ab_map))
	_slot(page, "ab_smoke", 1).pressed.emit()
	await wait(2)
	await _mouse(MOUSE_BUTTON_XBUTTON1)
	say(Keymap.current().ab_smoke == [KEY_G, -MOUSE_BUTTON_XBUTTON1], "滑鼠側鍵也綁得上，第二格不蓋掉第一格", "")
	_slot(page, "ab_evac", 0).pressed.emit()
	await wait(2)
	await _key(KEY_R)
	say(Keymap.current().ab_evac == [KEY_R] and Keymap.current().ab_reload == [] and keys._say.contains("裝彈"), "別的動作在用的鍵直接拿過來，並寫出是誰的", keys._say)
	_slot(page, "ab_back", 0).pressed.emit()
	await wait(2)
	await _key(KEY_ESCAPE)
	say(keys.open and keys.wait_for == "" and Keymap.current().ab_back == [KEY_1, KEY_L], "等鍵時按 Esc 只是取消", "")
	_slot(page, "ab_fire", 1).pressed.emit()
	await wait(2)
	await _key(KEY_DELETE)
	say(Keymap.current().ab_fire == [KEY_SPACE], "Delete 清掉那一格", "")
	_slot(page, "ab_back", 2).pressed.emit()
	await wait(2)
	var board := page.find_children("*", "KeyBoard", true, false)[0] as KeyBoard
	for c: Array in board.caps():
		if c[0] == KEY_H:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = true
			e.position = (c[1] as Rect2).get_center()
			board._gui_input(e)
	await wait(2)
	say(Keymap.current().ab_back == [KEY_1, KEY_L, KEY_H], "在圖上點 H 也可以綁", "")
	_slot(page, "ab_up", 0).pressed.emit()
	await wait(2)
	await _key(KEY_I)
	say(_slot(page, "ab_settings", 0).disabled, "Esc 固定是設定，拿不掉", "")
	await _key(KEY_ESCAPE)
	say(not keys.open and is_instance_valid(page) and paused, "沒在等鍵時按 Esc 回到設定頁", "")
	await _key(KEY_ESCAPE)
	await wait(3)
	say(not paused, "再按一次 Esc 回戰場", "")

	# 戰場上照新的作用
	await seconds(0.6)
	await _key(KEY_M)
	say(not bt.hud.map_open, "舊的 M 不再開地圖", "")
	await _key(KEY_N)
	say(bt.hud.map_open, "N 打開地圖", "")
	await _key(KEY_R)
	say(not bt.hud.asking_evac, "地圖開著時沒有撤離鍵，按了沒有作用", "")
	await _key(KEY_N)
	await wait(3)
	say(not bt.hud.map_open, "再按 N 關掉", "")
	var smoke: int = bt.pilot.smoke_left
	bt.pilot.smoke_left = 1
	await _mouse(MOUSE_BUTTON_XBUTTON1)
	say(bt.pilot.smoke_left == 0, "滑鼠側鍵放煙幕", "原本 %d" % smoke)
	Input.parse_input_event(_event(KEY_I, true))      # 移動是讀引擎記的按鍵狀態，要從最外面送
	await wait(3)
	say(bt.controls.move().y < -0.9, "I 前進", str(bt.controls.move()))
	Input.parse_input_event(_event(KEY_I, false))      # 移動是讀引擎記的按鍵狀態，要從最外面送
	Input.parse_input_event(_event(KEY_W, true))      # 移動是讀引擎記的按鍵狀態，要從最外面送
	await wait(3)
	say(bt.controls.move() == Vector2.ZERO, "W 已經換掉，不再前進", "")
	Input.parse_input_event(_event(KEY_W, false))      # 移動是讀引擎記的按鍵狀態，要從最外面送
	await _key(KEY_R)
	await wait(3)
	say(bt.hud.asking_evac, "R 呼叫撤離（先跳確認）", "")
	say(not bt.mouse.grabbed, "撤離確認時游標出現", "")
	bt.hud.asking_evac = false
	await wait(8)
	await _mouse_look()

	# 關掉重開還在；存檔壞掉不會出錯；還原
	var was := JSON.stringify(Keymap.current())
	Game._loaded = false
	Game.load_settings()
	Keymap.apply()
	say(JSON.stringify(Keymap.current()) == was, "關掉重開，改過的鍵還在", "")
	for broken: Variant in [{"ab_map": "壞掉", "沒有這個": [1], "ab_up": [null, {}, 0, 73.0]}, [], null, 3.0]:
		Game.settings.keys = broken
		Keymap.apply()
	say(Keymap.current().ab_map == [KEY_M], "存檔壞掉就用預設", "")
	Keymap.reset()
	var back := true
	for a: String in Keymap.ACTIONS:
		back = back and Keymap.current()[a] == Keymap.ACTIONS[a].keys
	say(back and Game.settings.keys == {}, "全部還原", "%d 個動作" % Keymap.ACTIONS.size())

## 三種畫面大小 × 每種介面風格：格子和按鍵的字都放得下，鍵盤圖上的鍵不重疊也不超出去
func _layout_check(page: BattleSettings) -> void:
	var keep := root.size
	var bad := []
	var n := 0
	for size: Vector2i in [Vector2i(1280, 576), Vector2i(1920, 1080), Vector2i(1024, 768)]:
		root.size = size
		for s: Array in Skins.LIST:
			Skins.choose("settings", s[0])
			page.reload()
			await wait(3)
			for b: Button in page._ui.find_children("*", "Button", true, false):
				n += 1
				if b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x > b.size.x + 1.0:
					bad.append("%s %s「%s」字太長" % [size, s[1], b.text])
			var board := page._ui.find_children("*", "KeyBoard", true, false)[0] as KeyBoard
			var caps := board.caps()
			for i in caps.size():
				n += 1
				if not Rect2(Vector2.ZERO, board.size).grow(1.0).encloses(caps[i][1]):
					bad.append("%s %s 超出去" % [size, Keymap.key_name(caps[i][0])])
				for j in i:
					if (caps[i][1] as Rect2).intersects(caps[j][1]):
						bad.append("%s %s 壓到別的鍵" % [size, Keymap.key_name(caps[i][0])])
	Skins.choose("settings", "gold")
	root.size = keep
	page.reload()
	await wait(3)
	say(bad.is_empty() and n > 500, "三種大小 × 每種風格都排得下", "看了 %d 個%s" % [n, "" if bad.is_empty() else "，" + "、".join(bad.slice(0, 5))])

func _slot(page: BattleSettings, a: String, slot: int) -> Button:
	for b: Button in page._ui.find_children("*", "Button", true, false):
		if b.has_meta("slot") and b.get_meta("slot") == [a, slot]:
			return b
	return null

func _event(code: int, down: bool) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = down
	return e

func _send(e: InputEvent) -> void:
	bt.get_viewport().push_input(e)

func _key(code: int) -> void:
	_send(_event(code, true))
	await wait(2)
	_send(_event(code, false))
	await wait(3)

func _mouse(button: int) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.position = Vector2(500, 200)
		e.pressed = down
		_send(e)
		await wait(2)

## 滑鼠視角（主人 2027-01-01）：一動就轉、左鍵左手右鍵右手、開地圖或按住叫出游標時不轉也不開火、放開不會卡著一直打
func _mouse_look() -> void:
	var c: TouchControls = bt.controls
	say(bt.mouse.grabbed, "戰場上滑鼠直接轉視角", "")
	var a: float = bt.rig.orbit
	var p: float = bt.rig.pitch_off
	await _move_mouse(Vector2(100, 40))
	say(absf(a - bt.rig.orbit - 0.22) < 0.01 and bt.rig.pitch_off > p + 0.05, "往右移就往右轉、往下移就往下看，不用按著", "轉了 %.0f 度" % rad_to_deg(a - bt.rig.orbit))
	a = bt.rig.orbit
	await _move_mouse(Vector2(900, 0))
	say(is_equal_approx(a, bt.rig.orbit), "瀏覽器亂跳的移動量不理它", "")
	Game.settings.msens = 2.0
	await _move_mouse(Vector2(100, 0))
	say(absf(a - bt.rig.orbit - 0.44) < 0.01, "靈敏度「很快」轉兩倍", "")
	Game.settings.msens = 1.0
	_send(_button(MOUSE_BUTTON_LEFT, true))
	var left := [c.is_held("armL"), c.is_held("armR")]
	_send(_button(MOUSE_BUTTON_LEFT, false))
	_send(_button(MOUSE_BUTTON_RIGHT, true))
	var right := [c.is_held("armL"), c.is_held("armR")]
	_send(_button(MOUSE_BUTTON_RIGHT, false))
	say(left == [true, false] and right == [false, true] and not c.is_held("armR"), "左鍵只開左手、右鍵只開右手，放開就停", "%s %s" % [left, right])
	var fake := InputEventScreenTouch.new()      # 引擎把左鍵模擬成的手指
	fake.device = InputEvent.DEVICE_ID_EMULATION
	fake.position = Vector2(700, 300)
	fake.pressed = true
	_send(fake)
	say(c._owner.is_empty(), "左鍵不會同時被當成手指", "")
	_send(_button(MOUSE_BUTTON_LEFT, true))
	bt.hud.map_open = true
	await wait(3)
	a = bt.rig.orbit
	await _move_mouse(Vector2(100, 0))
	say(not bt.mouse.grabbed and not c.is_held("armL") and is_equal_approx(a, bt.rig.orbit), "開火中打開地圖：停火、游標出現、視角不動", "")
	_send(_button(MOUSE_BUTTON_LEFT, false))
	_send(_button(MOUSE_BUTTON_LEFT, true))
	say(not c.is_held("armL"), "游標出現時左鍵是點畫面，不開火", "")
	_send(_button(MOUSE_BUTTON_LEFT, false))
	bt.hud.map_open = false
	await wait(3)
	Input.parse_input_event(_event(KEY_QUOTELEFT, true))
	await wait(3)
	say(not bt.mouse.grabbed, "按住叫出游標", "")
	Input.parse_input_event(_event(KEY_QUOTELEFT, false))
	await wait(3)
	say(bt.mouse.grabbed, "放開又回到滑鼠視角", "")
	Game.settings.mlook = false
	await wait(3)
	say(not bt.mouse.grabbed, "設定改成按住拖曳就不抓滑鼠", "")
	Game.settings.mlook = true
	await wait(3)

func _button(which: int, down: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = which
	e.position = Vector2(700, 300)
	e.pressed = down
	return e

func _move_mouse(by: Vector2) -> void:
	await wait(8)
	var e := InputEventMouseMotion.new()
	e.position = Vector2(700, 300)
	e.relative = by
	_send(e)
	await wait(1)
