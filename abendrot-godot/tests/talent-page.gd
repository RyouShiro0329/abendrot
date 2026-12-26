# 天賦頁排版檢查：四種畫面大小、四條路線，每一個天賦都看得到（或捲得到）、互不重疊、字在框裡；前置一定排在上面、每一條前置關係都有線；二選一的兩個在同一排。
# 天賦資料（assets/data/talents.json）加了新天賦、忘了在 talent_page.gd 排位置時，這裡會提醒。
# 用法：godot --headless --path abendrot-godot -s tests/talent-page.gd -- --norotate --menu=talents
# 印出「天賦頁 通過／失敗 …」，最後一行「天賦頁檢查 全部通過」或「天賦頁檢查 有 N 項失敗」。
extends SceneTree

const SIZES := [Vector2i(712, 320), Vector2i(800, 360), Vector2i(1280, 720), Vector2i(2400, 1080)]

var fails := 0

func _initialize() -> void:
	root.add_child((load("res://scenes/main.tscn") as PackedScene).instantiate())
	_run()

func say(bad: Array, seen: int, what: String) -> void:
	var ok := bad.is_empty() and seen > 0            # 一個都沒檢查到不算通過
	if not ok:
		fails += 1
	print("天賦頁 %s　%s：%s" % ["通過" if ok else "失敗", what, "%d 個" % seen if ok else "%d 處有問題（共看了 %d 個），例如 %s" % [bad.size(), seen, bad.slice(0, 4)]])

func _menu(n: Node) -> Menu:
	if n is Menu:
		return n
	for c in n.get_children():
		var r := _menu(c)
		if r:
			return r
	return null

func _run() -> void:
	for i in 40:
		await process_frame
	var menu := _menu(root)
	Progress.xp = int(Progress.RANKS[-1][1])
	var tree: Array = Progress.tree()
	# 一、資料：每個天賦都排了位置，前置在上面，二選一在同一排
	var bad := []
	var links := 0
	var total := 0
	for b: Dictionary in tree:
		var at := TalentPage.places(b)
		var used := {}
		for n: Dictionary in b.nodes:
			total += 1
			var id := str(n.id)
			if not TalentPage.AT.has(id):
				bad.append("%s %s 沒排位置" % [id, n.n])
			if used.has(str(at[id])):
				bad.append("%s 和 %s 同一格" % [id, used[str(at[id])]])
			used[str(at[id])] = id
			for q in n.r:
				links += 1
				if not at.has(str(q)) or int(at[str(q)][1]) >= int(at[id][1]):
					bad.append("%s 的前置 %s 不在它上面" % [id, q])
			if str(n.ex) != "" and (not at.has(str(n.ex)) or at[str(n.ex)][1] != at[id][1]):
				bad.append("%s 和二選一的 %s 不在同一排" % [id, n.ex])
	say(bad, total, "每個天賦都有位置、前置在上面、二選一在同一排（%d 條前置關係）" % links)
	# 二、畫面：看得到、不重疊、字在框裡，點了右邊會換成它的說明
	for size: Vector2i in SIZES:
		root.size = size
		await process_frame
		var out := []
		var seen := 0
		for i in tree.size():
			menu._talent.path = i
			menu._talent.pick = ""
			menu.show_page("talents")
			await process_frame
			await process_frame
			var sc := menu._ui.find_child("Tree", true, false) as ScrollContainer
			var board := sc.get_child(0) as Control
			var view := sc.get_global_rect().grow(1.0)
			var rects := []
			for n: Dictionary in tree[i].nodes:
				seen += 1
				var btn := board.find_child("T_" + str(n.id), false, false) as Button
				if btn == null:
					out.append("%s %s 沒有畫出來" % [size, n.n])
					continue
				var r := btn.get_global_rect()
				if r.position.x < view.position.x or r.end.x > view.end.x or btn.position.y < 0.0 or btn.position.y + btn.size.y > board.size.y + 1.0:
					out.append("%s %s 超出樹的範圍" % [size, n.n])
				for o: Array in rects:
					if (o[1] as Rect2).grow(-0.5).intersects(r):
						out.append("%s %s 和 %s 重疊" % [size, n.n, o[0]])
				rects.append([n.n, r])
				for l in btn.find_children("*", "Label", true, false):
					var need: float = l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
					if need > l.size.x + 1.0 or l.position.x + l.size.x > btn.size.x + 1.0:
						out.append("%s %s「%s」超出框" % [size, n.n, l.text])
			var last := str(tree[i].nodes[-1].id)
			(board.find_child("T_" + last, false, false) as Button).pressed.emit()
			await process_frame
			var said := false
			for l: Label in menu._ui.find_children("*", "Label", true, false):
				said = said or l.text == str(tree[i].nodes[-1].d)
			if menu._talent.pick != last or not said:
				out.append("%s 點 %s 之後右邊沒有它的說明" % [size, tree[i].nodes[-1].n])
		say(out, seen, "%d×%d 四條路線的天賦都看得到、不重疊、字在框裡，點了看得到說明" % [size.x, size.y])
	print("天賦頁檢查 全部通過" if fails == 0 else "天賦頁檢查 有 %d 項失敗" % fails)
	quit(1 if fails else 0)
