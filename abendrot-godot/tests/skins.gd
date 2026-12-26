# 介面風格檢查：每一頁 × 每一種風格 × 三種畫面大小都排得好（字不超出框、按鍵互不重疊、不跑出畫面），按鍵的位置與數量每種風格都一樣；
# 在設定頁點了會換、會記住、只換那一頁；沒選過或存檔壞掉就用預設的半透明金黑；戰場的風格換了，按鍵範圍一個都不變。
# 用法：godot --headless --path abendrot-godot -s tests/skins.gd -- --norotate --menu=home
# 印出「風格 通過／失敗 …」，最後一行「風格檢查 全部通過」或「風格檢查 有 N 項失敗」。加了新風格不用改這裡，會自己照 Skins.LIST 檢查。
extends SceneTree

const SIZES := [Vector2i(712, 320), Vector2i(1280, 720), Vector2i(2400, 1080)]
const SHOW := ["home", "sortie", "loadout", "talents", "book", "settings", "debrief"]

var fails := 0
var menu: Menu

func _initialize() -> void:
	root.add_child((load("res://scenes/main.tscn") as PackedScene).instantiate())
	_run()

func say(bad: Array, seen: int, what: String) -> void:
	var ok := bad.is_empty() and seen > 0            # 一個都沒檢查到不算通過
	if not ok:
		fails += 1
	print("風格 %s　%s：%s" % ["通過" if ok else "失敗", what, "%d 個" % seen if ok else "%d 處有問題（共看了 %d 個），例如 %s" % [bad.size(), seen, bad.slice(0, 5)]])

func _menu(n: Node) -> Menu:
	if n is Menu:
		return n
	for c in n.get_children():
		var r := _menu(c)
		if r:
			return r
	return null

func _all(id: String) -> void:
	for q: Array in Skins.PAGES:
		Skins.choose(q[0], id)

func _open(page: String) -> void:
	menu.show_page(page)
	for i in 4:
		await process_frame

## 在捲動欄裡（超出畫面是正常的，捲得到）
func _scrolled(n: Node) -> bool:
	while n and n != menu:
		if n is ScrollContainer:
			return true
		n = n.get_parent()
	return false

func _run() -> void:
	for i in 40:
		await process_frame
	menu = _menu(root)
	var keep: Dictionary = Game.settings.duplicate(true)
	# 一、資料：沒選過、選了不存在的，都用預設
	var bad := []
	Game.settings.skins = {}
	for q: Array in Skins.PAGES:
		if Skins.chosen(q[0]) != "gold":
			bad.append("%s 沒選過時不是半透明金黑" % q[1])
	for broken: Variant in [{"book": "沒有這種", "home": 3, "loadout": null}, 3.0, null, []]:
		Game.settings.skins = broken
		for q: Array in Skins.PAGES:
			if Skins.chosen(q[0]) != "gold":
				bad.append("%s 存檔壞掉時沒有回到預設" % q[1])
	for s: Array in Skins.LIST:
		if Skins.make(s[0]).id != s[0] or (s[0] != "gold" and Skins.make(s[0]) is GoldSkin):
			bad.append("%s 登記了但沒有對應的檔" % s[1])
	say(bad, Skins.PAGES.size() * 5 + Skins.LIST.size(), "沒選過或存檔壞掉都用半透明金黑，登記的每一種都做得出來")
	# 二、每一頁 × 每一種風格的排版
	for size: Vector2i in SIZES:
		root.size = size
		await process_frame
		var out := []
		var moved := []
		var seen := 0
		for page: String in SHOW:
			var first := []
			for s: Array in Skins.LIST:
				_all(s[0])
				await _open(page)
				var where := "%s・%s" % [page, s[1]]
				var keys := []
				for b: Button in menu.find_children("*", "Button", true, false):
					if not b.is_visible_in_tree() or b.is_queued_for_deletion():
						continue
					seen += 1
					var r := b.get_global_rect()
					keys.append(r)
					if b.text != "":
						var need: float = b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
						if need > b.size.x + 1.0:
							out.append("%s 按鍵「%s」字超出 %d>%d" % [where, b.text, need, b.size.x])
					if not _scrolled(b) and not Rect2(Vector2.ZERO, size).grow(1.0).encloses(r):
						out.append("%s 按鍵「%s」跑出畫面 %s" % [where, b.text, r])
					for o in b.get_parent().get_children():
						if o is Button and o != b and o.get_index() > b.get_index() and o.visible and (o as Button).get_global_rect().grow(-1.0).intersects(r):
							out.append("%s 按鍵「%s」和「%s」重疊" % [where, b.text, o.text])
				for l: Label in menu.find_children("*", "Label", true, false):
					if not l.is_visible_in_tree() or l.text == "" or l.autowrap_mode != TextServer.AUTOWRAP_OFF or l.get_parent() is RollLabel or l.size.x < 2.0:
						continue
					seen += 1
					var w: float = l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
					if l.clip_text and w > l.size.x + 1.0:
						out.append("%s 字「%s」被切掉 %d>%d" % [where, l.text, w, l.size.x])
					elif not _scrolled(l) and l.get_global_rect().end.x > size.x + 1.0:
						out.append("%s 字「%s」跑出畫面" % [where, l.text])
				if first.is_empty():
					first = keys
				elif first.size() != keys.size():
					moved.append("%s 按鍵數 %d≠%d" % [where, keys.size(), first.size()])
				elif page != "book":                    # 百科的標註位置跟著模型算，每次不一定一樣
					for i in keys.size():
						if absf((keys[i] as Rect2).get_center().x - (first[i] as Rect2).get_center().x) > size.y * 0.12 or absf((keys[i] as Rect2).get_center().y - (first[i] as Rect2).get_center().y) > size.y * 0.12:
							moved.append("%s 第 %d 顆鍵 %s≠%s" % [where, i, keys[i], first[i]])
		say(out, seen, "%d×%d 七個畫面 × %d 種風格：字不超出、按鍵不重疊、不跑出畫面" % [size.x, size.y, Skins.LIST.size()])
		say(moved, seen, "%d×%d 換風格時按鍵的數量與位置都一樣" % [size.x, size.y])
	# 三、在設定頁實際點：只換那一頁、停在原處、存得住
	root.size = SIZES[1]
	_all("gold")
	await _open("settings")
	bad = []
	var rows := 0
	for n in Skins.PAGES.size():
		var btn := _choice(Skins.PAGES[n][1], Skins.LIST[2][1])
		if btn == null:
			bad.append("設定頁找不到「%s」這一列" % Skins.PAGES[n][1])
			continue
		rows += 1
		var sc := _scroll_of(btn)
		sc.scroll_vertical = int(btn.get_global_rect().position.y - sc.get_global_rect().position.y)
		await process_frame
		var at := sc.scroll_vertical
		btn.pressed.emit()
		for i in 6:
			await process_frame
		for m in Skins.PAGES.size():
			if Skins.chosen(Skins.PAGES[m][0]) != ("paper" if m <= n else "gold"):
				bad.append("點「%s」之後「%s」變成 %s" % [Skins.PAGES[n][1], Skins.PAGES[m][1], Skins.chosen(Skins.PAGES[m][0])])
		sc = _scroll_of(_choice(Skins.PAGES[n][1], Skins.LIST[2][1]))
		if absi(sc.scroll_vertical - at) > 2:
			bad.append("點「%s」之後清單從 %d 跳到 %d" % [Skins.PAGES[n][1], at, sc.scroll_vertical])
	_choice("全部頁面", Skins.LIST[1][1]).pressed.emit()
	for i in 6:
		await process_frame
	Game.settings.skins = {}
	Game._loaded = false                    # 當作重新開遊戲，從檔案讀回來
	Game.load_settings()
	for q: Array in Skins.PAGES:
		if Skins.chosen(q[0]) != "cockpit":
			bad.append("「全部頁面」選儀表板、重新讀檔後「%s」是 %s" % [q[1], Skins.chosen(q[0])])
	say(bad, rows, "設定頁：點哪一頁只換哪一頁、清單停在原處、全部頁面一次換、關掉重開還在")
	Game.settings = keep
	Game.save_settings()
	print("風格檢查 全部通過" if fails == 0 else "風格檢查 有 %d 項失敗" % fails)
	quit(1 if fails else 0)

## 設定頁某一列的某個選項：從那一列的標題往上找到裝著整列的節點，再找裡面的鍵
func _choice(row: String, opt: String) -> Button:
	for l: Label in menu.find_children("*", "Label", true, false):
		if l.text != row or l.is_queued_for_deletion() or not l.is_visible_in_tree():
			continue
		var n: Node = l
		while n and n != menu:
			for b: Button in n.find_children("*", "Button", true, false):
				if b.text == opt:
					return b
			n = n.get_parent()
	return null

func _scroll_of(n: Node) -> ScrollContainer:
	while not (n is ScrollContainer):
		n = n.get_parent()
	return n
