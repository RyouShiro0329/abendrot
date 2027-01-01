# 整備頁：點選項只能看，不可以直接買或換上（主人 2026-12-26：「很多東西我點了之後都直接給我買下去，我有的時候只是要看一下內容而已」）
# 做法：開真正的整備頁，把每一類的每一個選項都按一遍，補給券與配備一點都不能變；要按「購買」才扣、按「裝上」才換。
# 用法：godot --headless --path abendrot-godot -s tests/shop.gd -- --norotate --menu=loadout
# 印出「整備 通過／失敗 …」，最後一行「整備檢查 全部通過」或「整備檢查 有 N 項失敗」。
extends SceneTree

var fails := 0
var menu: Menu
var page: LoadoutPage

func _initialize() -> void:
	root.add_child((load("res://scenes/main.tscn") as PackedScene).instantiate())
	_run()

func say(ok: bool, what: String, detail := "") -> void:
	if not ok:
		fails += 1
	print("整備 %s　%s%s" % ["通過" if ok else "失敗", what, ("：" + detail) if detail != "" else ""])

func _find(n: Node, file: String) -> Node:
	if n.get_script() and (n.get_script() as Script).resource_path.ends_with(file):
		return n
	for c in n.get_children():
		var r := _find(c, file)
		if r:
			return r
	return null

func _node(what: String) -> Control:
	return menu._ui.find_child(what, true, false) as Control

func _press(b: Button) -> bool:
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true

func _open(cat: String) -> void:
	page.pick(cat)
	menu.show_page("loadout")

func _rows() -> Array:
	return _node("Options").get_children()

## 按某一類的某個選項那一列
func _tap(cat: String, id: String) -> void:
	_open(cat)
	var list := LoadoutShop.items(cat)
	for i in list.size():
		if list[i].id == id:
			_press(_rows()[i])

## 右欄現在寫的字
func _words() -> String:
	var out := ""
	for l: Label in menu._ui.find_children("*", "Label", true, false):
		out += l.text + "\n"
	return out

func _state() -> String:
	return JSON.stringify([Supply.snapshot(), Game.loadout.mod, Progress.talents])

func _reset(money: int, xp: int) -> void:
	Supply.restore({"earned": money})
	Progress.xp = xp
	Progress.talents = []
	Game.loadout.mod = Loadout.DEFAULT.duplicate()

func _run() -> void:
	for i in 30:
		await process_frame
	menu = _find(root, "/ui/menu.gd")
	page = menu._loadout
	Progress.load_all()
	# 一、每一類的每個選項都點一遍：有錢有軍階、沒錢沒軍階各一次
	for who: Array in [["補給券 999 張的上尉", 999, 3000], ["沒有補給券的二等兵", 0, 0]]:
		_reset(who[1], who[2])
		var taps := 0
		var changed := []
		var blank := []
		var deaf := []
		for c: Array in LoadoutPage.categories():
			if c[0] == "ammo":
				continue
			_open(c[0])
			var before := _state()
			for i in _rows().size():
				var it: LoadoutShop.Item = LoadoutShop.items(c[0])[i]
				if not _press(_rows()[i]):
					deaf.append(it.name)
				taps += 1
				if _state() != before:
					changed.append(it.name)
					before = _state()
				if it.text == "" or not _words().contains(it.text):
					blank.append(it.name)
		say(changed.is_empty(), "%s：點 %d 個選項，補給券與配備都沒有變" % [who[0], taps], str(changed) if not changed.is_empty() else "")
		say(deaf.is_empty() and blank.is_empty(), "%s：每個選項都點得開、看得到說明" % who[0], "" if deaf.is_empty() and blank.is_empty() else "點不動 %s、沒說明 %s" % [deaf, blank])
	# 二、買：按購買才扣，買了不會自動裝上，再按才裝上
	_reset(100, 3000)
	_tap("muz", "brake")
	var a := Supply.available()
	_press(_node("Action"))
	var b := Supply.available()
	say(a == 100 and b == 88 and Supply.owned("muz", "brake") and Game.loadout.mod.muz == "none", "按購買才扣補給券，買了不會自動裝上", "%d → %d 張" % [a, b])
	_press(_node("Action"))
	say(Game.loadout.mod.muz == "brake" and Supply.available() == 88, "再按「裝上」才換，不再扣補給券", "")
	say((_node("Action") as Button).disabled, "裝備中的不能再按", (_node("Action") as Button).text)
	# 三、錢不夠：按鍵不能按，寫還差幾張
	_reset(5, 3000)
	_tap("kit", "de")
	say((_node("Action") as Button).disabled and (_node("Action") as Button).text.contains("還差 31 張"), "錢不夠時按不下去，寫出還差幾張", (_node("Action") as Button).text)
	# 四、軍階、天賦、大型引擎：寫出原因
	_reset(999, 0)
	_tap("muz", "brake")
	say((_node("Action") as Button).disabled and _words().contains("一等兵才能買"), "軍階不夠時寫出要什麼軍階", "")
	_tap("leg", "hyd")
	say((_node("Action") as Button).disabled and _words().contains("要先投入天賦「"), "沒解鎖時寫出要哪個天賦", "")
	Game.loadout.mod.eng = "heavy"
	Game.loadout.mod.back = "none"
	_tap("back", "how")
	say((_node("Action") as Button).disabled and _words().contains("大型引擎佔掉背部"), "大型引擎時背部不能掛，寫出原因", "")
	# 五、套件升級、改二型、任務物資
	_reset(200, 3000)
	_tap("kit", "de")
	_press(_node("Action"))
	var one := [Supply.kit_mark("de"), Supply.available(), Game.loadout.mod.kit]
	_press(_node("More"))
	say(one == [1, 164, "none"] and Supply.kit_mark("de") == 2 and Supply.available() < 164, "套件先買、再升級，各是一顆鍵", "%s → %d 型、剩 %d 張" % [one, Supply.kit_mark("de"), Supply.available()])
	_reset(200, 3000)
	_tap("fc", "field_de")
	_press(_node("Action"))
	_press(_node("More"))
	say(int(Supply.grades.get("field_de", 1)) == 2 and Supply.available() == 200 - int(Fittings.option("fc", "field_de").cost) - Supply.GRADE_COST, "國籍件買了之後可以改造為二型", "剩 %d 張" % Supply.available())
	_reset(200, 3000)
	_tap("store", "L")
	_press(_node("Action"))
	var got := [int(Supply.stock.ammo), str(Supply.stock.selected), Supply.available()]
	_press(_node("Action"))
	say(got == [1, "", 188] and str(Supply.stock.selected) == "L" and Supply.available() == 188, "任務物資先兌換、再按「這次帶上」", str(got))
	_press(_node("More"))
	say(int(Supply.stock.ammo) == 2 and Supply.available() == 176, "再兌換一件是另一顆鍵", "庫存 %d、剩 %d 張" % [int(Supply.stock.ammo), Supply.available()])
	# 六、看的時候模型先換上去看樣子，離開就換回真正的配備
	_reset(0, 0)
	_tap("back", "how")
	var seen := str(menu._hangar._shown.back)
	menu.show_page("home")
	say(seen == "how" and str(menu._hangar._shown.back) == "msl" and Game.loadout.mod.back == "msl", "模型先裝上看樣子，離開整備頁就換回來", "%s → %s" % [seen, menu._hangar._shown.back])
	# 七、天賦：點了只看，全部重置要按兩次
	_reset(0, 3000)
	Progress.talents = ["f1", "f2"]
	menu.show_page("talents")
	var t := _state()
	var list := menu._ui.find_children("*", "ScrollContainer", true, false)[0].get_child(0).get_children().filter(func(n): return n is Button)
	var n := list.size()
	for i in n:
		_press((menu._ui.find_children("*", "ScrollContainer", true, false)[0].get_child(0).get_children().filter(func(x): return x is Button))[i])
	say(n >= 8 and _state() == t, "天賦點了只看內容，不會直接投入", "%d 個" % n)
	var wipe := func(word: String) -> bool:
		for x: Button in menu._ui.find_children("*", "Button", true, false):
			if x.text.contains(word):
				return _press(x)
		return false
	var asked: bool = wipe.call("全部重置")
	var kept := Progress.talents.size()
	wipe.call("再按一次")
	say(asked and kept == 2 and Progress.talents.is_empty(), "全部重置要按兩次", "按一次剩 %d 個、按兩次剩 %d 個" % [kept, Progress.talents.size()])
	# 塗裝：不用錢、不用軍階，塗上去整台（含配件）真的換色；存檔裡有不認得的塗裝就用預設
	_reset(0, 0)
	var colors := {}
	for p: Dictionary in Paints.all():
		_tap("paint", p.id)
		_press(_node("Action"))
		var u := PlayerBuilder.build(Game.loadout.mod)
		if Game.loadout.mod.paint == p.id and u.data.pal == p.pal and (p.pal as Array).size() in [8, 15, 16] and u.find_children("*", "MeshInstance3D", true, false).all(func(n: Node) -> bool: return not n.has_meta("pal")):
			colors[str(u.data.pal)] = true
		u.free()
	var saved: bool = Loadout.saved().mod.paint == Paints.all()[-1].id
	Game.loadout.mod.paint = "沒有這種"
	Game.loadout.fix()
	say(colors.size() == Paints.all().size() and saved and Game.loadout.mod.paint == Loadout.DEFAULT.paint, "沒有補給券的二等兵也能換塗裝，整台換色、會存檔", "%d 種" % colors.size())
	# 八、每一列的字都在框裡（小畫面曾經把右邊的「裝備中」擠出去）
	_reset(5, 0)
	var out := []
	var seen_rows := 0
	var rolls := 0
	for size: Vector2i in [Vector2i(712, 320), Vector2i(800, 360), Vector2i(1280, 720), Vector2i(2400, 1080)]:
		root.size = size
		await process_frame
		for c: Array in LoadoutPage.categories():
			if c[0] == "ammo":
				continue
			_open(c[0])
			await process_frame
			for row: Button in _rows():
				seen_rows += 1
				for l: Control in row.get_children():
					var need := 0.0
					if l is Label:
						need = l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
					if l is RollLabel and l.rolling():       # 放不下的要跑馬燈：真的會動
						var at: float = l.shift()
						l._process(3.0)
						rolls += 1
						if l.shift() <= at:
							out.append("%s「%s」沒有跑" % [size, l.text])
					if l.position.x < 0.0 or l.position.x + maxf(l.size.x, need) > row.size.x + 1.0 or need > l.size.x + 1.0:
						out.append("%s %s「%s」" % [size, c[1], l.get("text")])
	say(out.is_empty() and seen_rows > 300 and rolls > 0, "四種畫面大小，每一列的字都在框裡，名稱太長的會跑馬燈", "%d 列、跑馬燈 %d 個" % [seen_rows, rolls] if out.is_empty() else "%d 處，例如 %s" % [out.size(), out.slice(0, 4)])
	print("整備檢查 全部通過" if fails == 0 else "整備檢查 有 %d 項失敗" % fails)
	quit(1 if fails else 0)
