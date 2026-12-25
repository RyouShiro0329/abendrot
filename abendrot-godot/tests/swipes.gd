# 所有會用到手指滑動的畫面逐一檢查（主人 2026-12-22：檢查所有螢幕滑動是否正常）。
# 用法（要有畫面才收得到觸控）：
#   戰場：xvfb-run -a godot --rendering-driver opengl3 --resolution 800x360 --path abendrot-godot -s tests/swipes.gd -- --norotate --battle --at=-246,-722 --orbit=0.1 --grace=99 --calm --nofoes --nocine
#   選單：同上，把戰場的參數換成 --menu=頁名（sortie、loadout、talents、book、settings…）
# 每一項印一行「滑動 通過／失敗　項目：數值」，最後印「滑動檢查 全部通過」或「滑動檢查 有 N 項失敗」。
# 戰場檢查的項目：一般視角左右拖與上下拖、自由瞄準拖、瞄準鏡拖（要比自由瞄準慢）、兩指捏合縮放、搖桿、按住開火鍵拖、
#               戰術地圖拖曳平移與兩指縮放、戰場設定面板（打開、捲清單、關掉後照常操作）、每種拖完放開後不會有鍵卡住。
# 選單檢查的項目：這一頁每一個可以捲的清單，手指往上拖要捲得動；模型預覽拖曳要會轉。
extends SceneTree

var app: Node
var fails := 0

func _initialize() -> void:
	app = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	_run()

func _say(ok: bool, what: String, detail: String) -> void:
	print("滑動 %s　%s：%s" % ["通過" if ok else "失敗", what, detail])
	if not ok:
		fails += 1

func _wait(n: int) -> void:
	for i in n:
		await process_frame

func _touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = down
	Input.parse_input_event(e)

func _move(i: int, from: Vector2, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = to
	e.relative = to - from
	Input.parse_input_event(e)

## 一根手指從 a 拖到 b（12 步），放開
func _drag(a: Vector2, b: Vector2, release := true) -> void:
	_touch(0, a, true)
	await _wait(2)
	for k in 12:
		_move(0, a.lerp(b, k / 12.0), a.lerp(b, (k + 1) / 12.0))
		await process_frame
	if release:
		_touch(0, b, false)
	await _wait(3)

## 兩根手指以 c 為中心，距離從 d0 變到 d1
func _pinch(c: Vector2, d0: float, d1: float) -> void:
	_touch(0, c - Vector2(d0 / 2.0, 0), true)
	_touch(1, c + Vector2(d0 / 2.0, 0), true)
	await _wait(2)
	for k in 12:
		var da := lerpf(d0, d1, k / 12.0)
		var db := lerpf(d0, d1, (k + 1) / 12.0)
		_move(0, c - Vector2(da / 2.0, 0), c - Vector2(db / 2.0, 0))
		_move(1, c + Vector2(da / 2.0, 0), c + Vector2(db / 2.0, 0))
		await process_frame
	_touch(0, c - Vector2(d1 / 2.0, 0), false)
	_touch(1, c + Vector2(d1 / 2.0, 0), false)
	await _wait(3)

func _find_script(n: Node, file: String) -> Node:
	var sc: Script = n.get_script()
	if sc and sc.resource_path.ends_with(file):
		return n
	for c in n.get_children():
		var r := _find_script(c, file)
		if r:
			return r
	return null

func _run() -> void:
	await _wait(70)
	var battle := _find_script(root, "/battle/battle.gd")
	if battle:
		await _battle(battle)
	else:
		await _menu()
	print("滑動檢查 全部通過" if fails == 0 else "滑動檢查 有 %d 項失敗" % fails)
	quit(1 if fails else 0)

## 畫面右半邊一個沒有按鍵的位置（轉鏡頭用）
func _free_spot(controls: Object, s: Vector2) -> Vector2:
	var xs := [0.44, 0.38, 0.5, 0.32, 0.54] if controls.stick_right else [0.56, 0.62, 0.5, 0.68, 0.46]      # 左撇子配置搖桿在右邊，轉鏡頭的區域在左邊
	for y: float in [0.34, 0.26, 0.42, 0.5, 0.18]:
		for x: float in xs:
			var p := Vector2(s.x * x, s.y * y)
			var hit := false
			for name: String in controls.buttons:
				if (controls.buttons[name] as Rect2).grow(70.0).has_point(p):
					hit = true
			if not hit:
				return p
	return s * Vector2(0.44 if controls.stick_right else 0.56, 0.34)

func _stuck(controls: Object) -> String:
	var held := []
	for k: String in controls._held:
		if controls._held[k]:
			held.append(k)
	return "沒有" if held.is_empty() and controls._owner.is_empty() and controls.stick == Vector2.ZERO else "卡住 %s %s 搖桿 %s" % [str(held), str(controls._owner), str(controls.stick)]

func _battle(battle: Node) -> void:
	var rig: Object = battle.rig
	var controls: Object = battle.controls
	var hud: Object = battle.hud
	var player: Object = battle.player
	var s: Vector2 = root.get_visible_rect().size
	var p := _free_spot(controls, s)
	# 一、一般視角
	var o0: float = rig.orbit
	await _drag(p, p + Vector2(90, 0))
	_say(absf(rig.orbit - o0) > 0.3 and rig.orbit < o0, "一般視角 往右拖（鏡頭左右轉）", "轉了 %.2f 弧度" % (rig.orbit - o0))
	var t0: float = rig.pitch_off
	await _drag(p, p + Vector2(0, -60))
	_say(rig.pitch_off < t0 - 0.1, "一般視角 往上拖（俯角壓低）", "俯角修正 %.2f → %.2f" % [t0, rig.pitch_off])
	t0 = rig.pitch_off
	await _drag(p, p + Vector2(0, 60))
	_say(rig.pitch_off > t0 + 0.1, "一般視角 往下拖（俯角抬高）", "俯角修正 %.2f → %.2f" % [t0, rig.pitch_off])
	var z0: float = rig.zoom
	var pc := Vector2(s.x * (0.3 if controls.stick_right else 0.7), p.y)      # 兩指都要在轉鏡頭的那一側（另一側 40% 是搖桿區）
	await _pinch(pc, 60.0, 180.0)
	_say(rig.zoom < z0 - 0.1, "一般視角 兩指張開（拉近）", "距離倍率 %.2f → %.2f" % [z0, rig.zoom])
	z0 = rig.zoom
	await _pinch(pc, 180.0, 60.0)
	_say(rig.zoom > z0 + 0.1, "一般視角 兩指捏合（拉遠）", "距離倍率 %.2f → %.2f" % [z0, rig.zoom])
	_say(_stuck(controls) == "沒有", "一般視角 放開後沒有鍵卡住", _stuck(controls))
	# 二、搖桿
	var at0: Vector3 = player.pos
	var stick_at := Vector2(s.x * (0.88 if controls.stick_right else 0.12), s.y * 0.72)
	_touch(0, stick_at, true)
	await _wait(2)
	_move(0, stick_at, stick_at + Vector2(0, -50))
	await _wait(40)
	var pushed: Vector2 = controls.stick
	_touch(0, stick_at + Vector2(0, -50), false)
	await _wait(3)
	_say(pushed.y < -0.5 and player.pos.distance_to(at0) > 1.0, "搖桿 往上推（往前走）", "搖桿 %s　走了 %.1f 公尺" % [str(pushed.snapped(Vector2(0.01, 0.01))), player.pos.distance_to(at0)])
	_say(_stuck(controls) == "沒有", "搖桿 放開後歸零", _stuck(controls))
	# 三、自由瞄準
	rig.set_free(true)
	await _wait(6)
	p = _free_spot(controls, s)
	o0 = rig.orbit
	var f0: float = rig.free_pitch
	await _drag(p, p + Vector2(90, -50))
	var free_turn: float = absf(rig.orbit - o0)
	_say(free_turn > 0.3 and rig.free_pitch > f0 + 0.05, "自由瞄準 往右上拖（轉向並抬頭）", "轉了 %.2f　俯仰 %.2f → %.2f" % [rig.orbit - o0, f0, rig.free_pitch])
	if controls.buttons.has("armR"):
		var fire: Vector2 = (controls.buttons["armR"] as Rect2).get_center()
		o0 = rig.orbit
		await _drag(fire, fire + Vector2(-80, 0))
		_say(absf(rig.orbit - o0) > 0.2, "自由瞄準 按住開火鍵拖（邊打邊轉）", "轉了 %.2f" % (rig.orbit - o0))
		_say(_stuck(controls) == "沒有", "自由瞄準 放開開火鍵後沒有卡住", _stuck(controls))
	# 四、瞄準鏡
	rig.set_scope(true)
	await _wait(14)
	p = _free_spot(controls, s)
	o0 = rig.orbit
	await _drag(p, p + Vector2(90, 0))
	var scope_turn: float = absf(rig.orbit - o0)
	_say(scope_turn > 0.05 and scope_turn < free_turn * 0.6, "瞄準鏡 往右拖（比自由瞄準慢，方便微調）", "轉了 %.2f（自由瞄準同樣的拖法 %.2f）" % [scope_turn, free_turn])
	var m0: float = rig.scope_mag
	await _pinch(pc, 60.0, 150.0)
	_say(rig.scope_mag > m0 + 0.3, "瞄準鏡 兩指張開（放大倍率）", "%.1f 倍 → %.1f 倍" % [m0, rig.scope_mag])
	rig.set_free(false)
	await _wait(25)
	_say(_stuck(controls) == "沒有", "瞄準鏡 退出後沒有鍵卡住", _stuck(controls))
	# 五、戰術地圖
	hud.map_open = true
	await _wait(10)
	var tac: Control = hud._tac
	var c: Vector2 = tac.get_global_rect().get_center()
	var tz0: float = tac.zoom
	await _pinch(c, 50.0, 130.0)
	_say(tac.zoom > tz0 + 0.3, "戰術地圖 兩指張開（放大）", "%.2f 倍 → %.2f 倍" % [tz0, tac.zoom])
	var fc0: Vector2 = tac.focus
	await _drag(c, c + Vector2(-70, -40))
	_say(tac.focus.distance_to(fc0) > 0.02, "戰術地圖 拖曳（平移）", "中心 %s → %s" % [str(fc0.snapped(Vector2(0.01, 0.01))), str(tac.focus.snapped(Vector2(0.01, 0.01)))])
	var o_map: float = rig.orbit
	await _drag(c, c + Vector2(60, 0))
	_say(is_equal_approx(rig.orbit, o_map), "戰術地圖 開著時拖地圖不會轉到戰場鏡頭", "鏡頭轉了 %.3f" % (rig.orbit - o_map))
	hud.map_open = false
	await _wait(10)
	# 六、戰場設定面板：手指按「設定」打開，清單捲得動、不轉到戰場鏡頭，按「繼續作戰」關掉後戰場照常收得到手指
	var gear: Vector2 = (controls.buttons["set"] as Rect2).get_center()
	_touch(0, gear, true)
	await _wait(2)
	_touch(0, gear, false)
	await _wait(12)
	var page := _find_script(root, "/ui/battle_settings.gd")
	_say(page != null and paused, "戰場設定 手指點「設定」打得開", "")
	if page:
		o_map = rig.orbit
		await _menu()
		_say(is_equal_approx(rig.orbit, o_map), "戰場設定 拖清單不會轉到戰場鏡頭", "鏡頭轉了 %.3f" % (rig.orbit - o_map))
		for b: Button in page.find_children("*", "Button", true, false):
			if b.text == "繼續作戰" or b.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "繼續作戰"):
				var at := b.get_global_rect().get_center()
				_touch(0, at, true)
				await _wait(2)
				_touch(0, at, false)
				break
		await _wait(10)
		_say(not paused and _find_script(root, "/ui/battle_settings.gd") == null, "戰場設定 點「繼續作戰」回到戰場", "")
		p = _free_spot(controls, s)
		o0 = rig.orbit
		await _drag(p, p + Vector2(90, 0))
		_say(absf(rig.orbit - o0) > 0.3, "戰場設定 關掉後鏡頭照常轉得動", "轉了 %.2f 弧度" % (rig.orbit - o0))

func _menu() -> void:
	await _wait(20)
	var lists := root.find_children("*", "ScrollContainer", true, false)
	var n := 0
	for sc: ScrollContainer in lists:
		if not sc.is_visible_in_tree():
			continue
		var bar := sc.get_v_scroll_bar()
		var room := bar.max_value - bar.page
		n += 1
		if room < 20.0:
			print("滑動 略過　清單 %d：內容沒有超出，不用捲（可捲 %d 像素）" % [n, int(room)])
			continue
		sc.scroll_vertical = 0
		await _wait(2)
		var r := sc.get_global_rect()
		var a := r.get_center()
		for b: BaseButton in sc.find_children("*", "BaseButton", true, false):      # 故意從按鍵上開始拖：整片都是按鍵的清單也要捲得動
			var br := b.get_global_rect()
			if b.is_visible_in_tree() and r.grow(-8.0).has_point(br.get_center()) and br.get_center().y > r.position.y + r.size.y * 0.45:
				a = br.get_center()
				break
		await _drag(a, a + Vector2(0, -minf(110.0, r.size.y * 0.4)))
		_say(sc.scroll_vertical > mini(30, int(room * 0.6)), "選單清單 %d 從按鍵上往上拖（往下捲）" % n, "捲了 %d 像素（最多可捲 %d）" % [sc.scroll_vertical, int(room)])
		var top := sc.scroll_vertical
		await _drag(a, a + Vector2(0, minf(110.0, r.size.y * 0.4)))
		_say(sc.scroll_vertical < top - mini(20, int(room * 0.4)), "選單清單 %d 往下拖（往回捲）" % n, "%d → %d" % [top, sc.scroll_vertical])
	if n == 0:
		print("滑動 略過　這一頁沒有可以捲的清單")
	var pv := _find_script(root, "/ui/model_preview.gd")
	if pv and (pv as Control).is_visible_in_tree():
		var before: Variant = pv.get("yaw") if pv.get("yaw") != null else pv.get("_yaw")
		var r2: Rect2 = (pv as Control).get_global_rect()
		for k in 14:                       # 模型預覽用滑鼠事件（觸控由引擎轉成滑鼠）
			var mb := InputEventMouseButton.new()
			if k == 0:
				mb.button_index = MOUSE_BUTTON_LEFT; mb.pressed = true; mb.position = r2.get_center(); mb.global_position = mb.position
				Input.parse_input_event(mb)
			var mm := InputEventMouseMotion.new()
			mm.position = r2.get_center() + Vector2(6.0 * k, 0); mm.global_position = mm.position; mm.relative = Vector2(6, 0); mm.button_mask = MOUSE_BUTTON_MASK_LEFT
			Input.parse_input_event(mm)
			await process_frame
		var up := InputEventMouseButton.new()
		up.button_index = MOUSE_BUTTON_LEFT; up.pressed = false; up.position = r2.get_center() + Vector2(84, 0); up.global_position = up.position
		Input.parse_input_event(up)
		await _wait(3)
		var after: Variant = pv.get("yaw") if pv.get("yaw") != null else pv.get("_yaw")
		_say(before != null and after != before, "模型預覽 左右拖（轉模型）", "%s → %s" % [str(before), str(after)])
