extends "res://tests/battle_case.gd"
# 自訂按鍵配置：拖曳、調大小／觸控範圍／不透明度、隱藏、復原與重做、載入現成配置、觸控重疊警告；存好之後戰場上真的照著作用。
# 用法見 battle_case.gd；開場參數 --norotate --battle --editlayout。

var ed: LayoutEditor

func cases() -> void:
	root.size = Vector2i(1600, 720)            # 不開畫面時視窗只有 64×64
	await wait(3)
	ed = bt.hud.editor
	ed.work = {}                               # 開發用的 --editlayout 會先擺幾項，這裡從空的開始
	bt.hud._layout()
	say(ed != null, "編輯模式開得起來", "")
	if ed == null:
		return
	await wait(3)
	var l: HudLayout = bt.hud.layout

	# 面板不擋到任何一項（預設的配置，各種長寬比）
	var covered := []
	for s: Vector2 in [Vector2(1600, 720), Vector2(1280, 720), Vector2(2400, 1080), Vector2(1024, 768), Vector2(2560, 1200)]:
		var t := HudLayout.new()
		t.battle(s, ["repair"], 0, {})
		ed.layout = t
		ed.size = s
		for n: String in HudLayout.EDITABLE:
			if ed._panel().intersects(t.rect_of(n)):
				covered.append("%s %s" % [s, HudLayout.EDITABLE[n]])
	ed.layout = l
	bt.hud._layout()
	await wait(2)
	say(covered.is_empty(), "中央的面板不壓到按鍵與受損圖", "五種畫面大小" if covered.is_empty() else "、".join(covered))
	var keys: Array = ed._bar.values()
	var clash := 0
	for i in keys.size():
		for j in i:
			clash += int((keys[i] as Rect2).intersects(keys[j]))
		clash += int(not ed._panel().encloses(keys[i]))
	say(clash == 0 and ed._bar.has("save") and ed._bar.has("preset"), "面板上的鍵互不重疊、都在面板裡", "%d 顆" % keys.size())

	# 拖曳、復原、重做
	var a := l.rect_of("armR")
	_drag(a.get_center() + Vector2(10, 5), a.get_center() + Vector2(-150, -60))
	var b := l.rect_of("armR")
	say(absf(b.get_center().x - a.get_center().x + 160) < 15.0 and absf(b.get_center().y - a.get_center().y + 65) < 15.0, "拖曳搬動按鍵", str((b.get_center() - a.get_center()).round()))
	await _press("undo")
	var back := l.rect_of("armR")
	await _press("redo")
	say(back.is_equal_approx(a) and l.rect_of("armR").is_equal_approx(b), "復原回到原位，重做又搬過去", "")
	await _press("undo")
	_drag(l.rect_of("map").get_center(), Vector2(-500, -500))
	say(Rect2(Vector2.ZERO, ed.size).grow(1.0).encloses(l.rect_of("map")), "拖不出畫面", "")
	await _press("undo")

	# 觸控範圍、不透明度、大小：互不影響
	var c := l.rect_of("armL")
	_tap(c.get_center())
	await wait(2)
	for i in 3:
		await _press("h+")
		await _press("a-")
	say(l.rect_of("armL").is_equal_approx(c) and is_equal_approx(l.touch_of("armL").size.x, c.size.x * 1.3) and is_equal_approx(l.fade("armL"), 0.7), "觸控範圍和外觀分開調，不透明度也能調", "外觀不變、觸控 %.2f 倍、不透明度 %.2f" % [l.touch_of("armL").size.x / c.size.x, l.fade("armL")])
	await _press("k-")
	say(is_equal_approx(l.rect_of("armL").size.x, c.size.x * 0.9) and is_equal_approx(l.touch_of("armL").size.x, c.size.x * 0.9 * 1.3), "縮小時觸控範圍跟著縮", "")
	for i in 12:
		await _press("a-")
	say(is_equal_approx(l.fade("armL"), 0.2), "不透明度最低 20%，不會調到看不見", "%.2f" % l.fade("armL"))
	_tap(l.foe_rect.get_center())
	await wait(2)
	say(not ed._bar.has("h+") and ed._bar.has("k+"), "受損圖沒有觸控範圍可以調", "")

	# 觸控重疊（先把剛才放大的左臂觸控範圍調回來：放大之後真的會碰到旁邊的彈種鍵，那時警告才是對的）
	say(ed.overlaps().has("armL") and ed.overlaps().has("shell"), "左臂的觸控範圍放大到碰到彈種鍵，有警告", "、".join(ed.overlaps()))
	_tap(l.rect_of("armL").get_center())
	await wait(2)
	for i in 3:
		await _press("h-")
	say(ed.overlaps().is_empty(), "沒有重疊時不警告", "、".join(ed.overlaps()))
	for i in 3:
		await _press("undo")                   # 回到放大的狀態，後面兩項要用
	_drag(l.rect_of("armL").get_center(), l.rect_of("armR").get_center() - Vector2(l.rect_of("armR").size.x * 1.05, 0))
	var apart := not l.rect_of("armL").intersects(l.rect_of("armR"))
	say(apart and ed.overlaps().has("armL") and ed.overlaps().has("armR"), "看起來沒碰到、但觸控範圍疊在一起也會警告", "、".join(ed.overlaps()))
	await _press("undo")

	# 載入現成配置
	var before := ed.work.duplicate(true)
	for i in 3:
		await _press("preset")
	var left := HudLayout.new()
	left.battle(ed.size, HudLayout.SOMETIMES, 3, {})
	var off := HudLayout.EDITABLE.keys().filter(func(n: String) -> bool: return not l.rect_of(n).is_equal_approx(left.rect_of(n)))
	say(off.is_empty() and l.stick_right, "載入左撇子：每一項和現成的一樣，搖桿也在右邊", "、".join(off))
	for i in 3:
		await _press("undo")
	say(ed.work == before, "載入之後復原，回到原來的內容", "")

	# 隱藏
	_tap(l.rect_of("part").get_center())
	await wait(2)
	await _press("hide")
	say(l.rect_of("part").size.x > 0.0 and ed.work.part.hide, "隱藏的項目編輯時還看得到（才改得回來）", "")

	# 存檔，戰場上照著作用
	for link: Dictionary in bt.hud.edit_done.get_connections():      # 平常存好就回設定頁，這裡要留在戰場上接著看
		bt.hud.edit_done.disconnect(link.callable)
	await _press("save")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Game.SETTINGS_PATH))
	say(int(saved.layout) == 4 + Game.edit_slot and (saved.customs[Game.edit_slot] as Dictionary).has("armL"), "存進設定檔", "")
	Game.settings = saved                      # 用存檔讀回來的內容（數字會變成小數）
	bt.hud.editing = false
	bt.hud._layout()
	await wait(2)
	say(not bt.controls.buttons.has("part"), "隱藏的鍵戰場上不出現、也按不到", "")
	var r: Rect2 = bt.controls.buttons["armL"]
	var edge := r.get_center() + Vector2(0, -r.size.y * 0.6)       # 看到的外面、觸控範圍裡面
	var far := r.get_center() + Vector2(0, -r.size.y * 0.75)       # 兩個都在外面
	say(_hits(edge) == "armL" and _hits(far) != "armL", "戰場上按到鍵的外緣也算，再外面就不算", "「%s」「%s」" % [_hits(edge), _hits(far)])

func _hits(p: Vector2) -> String:
	return bt.controls._button_at(p)

func _touch(p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p
	e.pressed = down
	ed._gui_input(e)

func _tap(p: Vector2) -> void:
	_touch(p, true)
	_touch(p, false)

func _drag(from: Vector2, to: Vector2) -> void:
	_touch(from, true)
	for k in 6:
		var e := InputEventScreenDrag.new()
		e.position = from.lerp(to, (k + 1) / 6.0)
		ed._gui_input(e)
	_touch(to, false)

## 按面板上的一顆鍵（鍵的位置是畫的時候排的，按之前等它畫好）
func _press(name: String) -> void:
	await wait(2)
	if ed._bar.has(name):
		_tap((ed._bar[name] as Rect2).get_center())
	await wait(1)
