extends "res://tests/battle_case.gd"
# 戰鬥中編輯按鍵配置（主人 2026-12-26：戰鬥內沒辦法改，敵人命中的框框也沒辦法改）：
# 打到一半按「設定」→「編輯按鍵」：遊戲停著、就在當下的戰場上改；敵人命中螢幕看得到、拖得動、調得了大小；煙幕與爆破鍵也能搬；
# 存好回到設定，按「繼續作戰」接著打，新的位置馬上生效。觸控事件從最外層送進去，確認暫停中真的收得到。
# 用法見 battle_case.gd；要有畫面（xvfb）才收得到觸控。

func cases() -> void:
	await seconds(1.0)
	var hud: Node = bt.hud
	Game.settings.layout = 2                   # 現在用的是四指
	Game.settings.customs = [{}, {}, {}]
	bt.pilot.targeting.auto = false            # 沒有鎖定任何敵人
	bt.pilot.targeting.foe = null
	hud._layout()
	await wait(2)
	var four: Rect2 = hud.layout.foe_rect
	bt.controls.button_up.emit("set", true)
	await wait(3)
	var page := find(root, "/ui/battle_settings.gd")
	var key: Button = null
	for b: Button in page.find_children("*", "Button", true, false):
		if b.text == "編輯按鍵" or b.find_children("*", "Label", true, false).any(func(x: Label) -> bool: return x.text == "編輯按鍵"):
			key = b
	say(key != null, "戰鬥中的設定頁有「編輯按鍵」", "")
	if key == null:
		return
	key.pressed.emit()
	await wait(4)
	var ed: LayoutEditor = hud.editor
	var clock: float = bt.combat.clock
	say(ed != null and paused and find(root, "/ui/battle_settings.gd") == null, "進到編輯模式，遊戲還是暫停的", "")
	if ed == null:
		return
	say(hud.layout.foe_rect.is_equal_approx(four) and ed.work.has("armR"), "還沒編過的那一組，從現在用的四指開始改", str(hud.layout.foe_rect))
	_snap("edit")
	say(hud._foe_disp.visible and hud._foe_view.subject == hud._sample and hud._sample != null, "沒有鎖定敵人，敵人命中螢幕也看得到（放一台範例）", str(hud._foe_view.subject.data.name if hud._foe_view.subject else "空的"))
	await seconds(1.0)
	say(is_equal_approx(bt.combat.clock, clock), "編輯的時候戰場時間沒有走", "")

	# 用真的觸控事件搬敵人命中螢幕
	if ed._panel().intersects(hud.layout.foe_rect):      # 面板擋到就先收合
		_tap((ed._bar["fold"] as Rect2).get_center())
		await wait(3)
	var was: Rect2 = hud.layout.foe_rect
	await _drag(was.get_center(), was.get_center() + Vector2(-120, 200))
	var now: Rect2 = hud.layout.foe_rect
	say((now.get_center() - was.get_center()).distance_to(Vector2(-120, 200)) < 25.0, "敵人命中螢幕拖得動", str((now.get_center() - was.get_center()).round()))
	say(hud._foe_disp.position.is_equal_approx(now.position) and hud._foe_disp.size.is_equal_approx(now.size), "畫面跟著框一起搬", "")
	if ed._folded:
		_tap((ed._bar["fold"] as Rect2).get_center())
		await wait(3)
	_tap((ed._bar["k+"] as Rect2).get_center())
	await wait(3)
	say(is_equal_approx(hud.layout.foe_rect.size.x, now.size.x * 0.9 / 0.8) or hud.layout.foe_rect.size.x > now.size.x * 1.05, "大小調得動", "%.0f → %.0f" % [now.size.x, hud.layout.foe_rect.size.x])

	# 面板可以拖到別處
	var box := ed._panel()
	var blank := box.position + Vector2(box.size.x * 0.75, ed.layout.u * 0.9)
	await _drag(blank, blank + Vector2(0, 60))
	say(ed._panel().position.distance_to(box.position) > 20.0, "面板拖得開", str((ed._panel().position - box.position).round()))

	# 煙幕與爆破鍵也能搬
	for n: String in ["smoke", "charge"]:
		if not ed._folded:
			_tap((ed._bar["fold"] as Rect2).get_center())
			await wait(3)
		var r: Rect2 = hud.layout.rect_of(n)
		await _drag(r.get_center(), r.get_center() + Vector2(-60, -80))
		say(hud.layout.rect_of(n).get_center().distance_to(r.get_center()) > 60.0, "%s鍵拖得動" % HudLayout.EDITABLE[n], str((hud.layout.rect_of(n).get_center() - r.get_center()).round()))
	_snap("moved")
	var want_smoke: Rect2 = hud.layout.rect_of("smoke")
	var want_foe: Rect2 = hud.layout.foe_rect
	_tap((ed._bar["fold"] as Rect2).get_center())
	await wait(3)
	_tap((ed._bar["save"] as Rect2).get_center())
	await wait(5)
	_snap("back")
	page = find(root, "/ui/battle_settings.gd")
	say(page != null and paused and hud.editor == null, "存好回到戰場的設定，還是暫停", "")
	say(int(Game.settings.layout) == 4 and Game.custom(0).has("foe_view"), "存進自訂一", "")
	if page == null:
		return
	page.close_settings()
	await seconds(1.0)
	say(not paused and bt.combat.clock > clock + 0.8, "繼續作戰，時間接著走", "")
	say(hud._sample == null and hud.get_child_count() > 0, "範例收掉了", "")
	bt.pilot.smoke_left = 2
	bt.pilot.targeting.pick(bt.combat.units[0], "hull")
	bt.combat.units[0].place(bt.player.pos.x + 25.0, bt.player.pos.z, 0.0)
	await wait(4)
	say(hud._foe_disp.visible and hud._foe_disp.position.is_equal_approx(want_foe.position) and hud._foe_view.subject == bt.pilot.targeting.foe, "鎖定敵人，命中螢幕出現在新的位置", str(hud._foe_disp.position.round()))
	say((bt.controls.buttons.get("smoke", Rect2()) as Rect2).is_equal_approx(want_smoke), "煙幕鍵在新的位置", "")
	_send(bt.controls.buttons["armR"].get_center(), true)
	await wait(3)
	say(bt.controls.is_held("armR"), "按鍵恢復作用", "")
	_send(bt.controls.buttons["armR"].get_center(), false)

## 開發用：--snap=資料夾 就把幾個時刻存成圖
func _snap(name: String) -> void:
	if DevArgs.has("snap"):
		root.get_texture().get_image().save_png("%s/live_%s.png" % [DevArgs.text("snap"), name])

func _send(p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p
	e.pressed = down
	root.push_input(e)

func _tap(p: Vector2) -> void:
	_send(p, true)
	_send(p, false)

func _drag(from: Vector2, to: Vector2) -> void:
	_send(from, true)
	var last := from
	for k in 6:
		var e := InputEventScreenDrag.new()
		e.position = from.lerp(to, (k + 1) / 6.0)
		e.relative = e.position - last
		last = e.position
		root.push_input(e)
		await process_frame
	_send(to, false)
	await wait(2)
