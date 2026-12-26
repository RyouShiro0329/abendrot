# 百科插圖排版檢查：每一台單位的模型都完整落在插圖框裡、不會太小；部位標註互不重疊、不出框、不壓到框裡的按鍵。
# 點每一個部位都要看得到它（飛彈井的導彈平常藏在井底）。
# 長寬差很多的（列車、碉堡、長砲管）與部位很多的最容易出事。
# 用法：godot --headless --fixed-fps 20 --path abendrot-godot -s tests/book-figure.gd -- --norotate --menu=book
#       加 --acts 改成檢查動作展示：每一台的每個動作播 4 秒，模型都不能跑出框（雲梯升起、飛機飛行、跑得快的小型機）
# 印出「插圖 通過／失敗 …」，最後一行「插圖檢查 全部通過」或「插圖檢查 有 N 項失敗」。
extends SceneTree

const SIZES := [Vector2i(712, 320), Vector2i(1280, 720)]
var fails := 0

func _initialize() -> void:
	root.size = SIZES[0]
	root.add_child((load("res://scenes/main.tscn") as PackedScene).instantiate())
	_run()

func say(bad: Array, seen: int, what: String) -> void:
	var ok := bad.is_empty() and seen > 0
	if not ok:
		fails += 1
	print("插圖 %s　%s：%s" % ["通過" if ok else "失敗", what, "%d 個" % seen if ok else "%d 處（共看了 %d 個），例如 %s" % [bad.size(), seen, bad.slice(0, 8)]])

func _menu(n: Node) -> Menu:
	if n is Menu:
		return n
	for c in n.get_children():
		var r := _menu(c)
		if r:
			return r
	return null

## 模型在畫面上佔的範圍：每塊網格外框的八個角投影到畫面
func _extent(page: BookPage) -> Rect2:
	var out := Rect2()
	var first := true
	for mi: MeshInstance3D in page.unit.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var box := mi.mesh.get_aabb()
		for i in 8:
			var p := page.stage.view.to_screen(mi.global_transform * box.get_endpoint(i))
			out = Rect2(p, Vector2.ZERO) if first else out.expand(p)
			first = false
	return out

## 點每一台的每一個部位：那個部位要看得到、在框裡，所有引線指到的地方也要在框裡
func _parts(page: BookPage) -> void:
	var bad := []
	var seen := 0
	for e: Dictionary in page.entries:
		page._pick_unit(str(e.file))
		await process_frame
		var hidden := page.unit.parts.keys().filter(func(k: String) -> bool: return not _seen(page, k))
		for k: String in page.unit.parts:
			page._pick_part(k)
			page.stage._snap = true
			page.stage._yaw_goal = NAN
			await process_frame
			await process_frame
			seen += 1
			var frame := Rect2(Vector2.ZERO, page.stage.size)
			if not _seen(page, k) or not frame.has_point(page.stage.view.to_screen((page.unit.parts[k] as Part).center())):
				bad.append("%s 點「%s」看不到它" % [e.name, k])
			for t: Array in page.tags._tags:
				if (t[1] as Control).visible and not frame.has_point(t[5]):
					bad.append("%s 點「%s」時「%s」的引線畫到框外" % [e.name, k, t[0]])
		page._pick_part("all")
		await process_frame
		if page.unit.parts.keys().filter(func(k: String) -> bool: return not _seen(page, k)) != hidden:
			bad.append("%s 看完部位後，平常藏起來的沒有藏回去" % e.name)
	say(bad, seen, "點每一個部位都看得到、引線不出框")

## 播每一個動作。外框角點在側傾時會比真的模型大一些，所以留一成
func _acts(menu: Menu) -> void:
	menu.show_page("book")
	for i in 3:
		await process_frame
	var page: BookPage = menu._book_page
	var bad := []
	var seen := 0
	for e: Dictionary in page.entries:
		page._pick_unit(str(e.file))
		await process_frame
		for act: String in page._buttons.act.keys():
			page._pick_act(act)
			seen += 1
			var out := 0.0
			for i in 60:
				await process_frame
				if i % 4 == 0:
					var got := _extent(page)
					var f := page.stage.size
					out = maxf(out, maxf(maxf(-got.position.x, got.end.x - f.x) / f.x, maxf(-got.position.y, got.end.y - f.y) / f.y))
			if out > 0.1:
				bad.append("%s「%s」超出 %.0f%%" % [e.name, act, out * 100.0])
	say(bad, seen, "播每一個動作時模型都在插圖框裡")

func _seen(page: BookPage, key: String) -> bool:
	return (page.unit.parts[key] as Part).meshes.any(func(mi: MeshInstance3D) -> bool: return mi.is_visible_in_tree())

func _run() -> void:
	for i in 40:
		await process_frame
	var menu := _menu(root)
	if DevArgs.has("acts"):
		await _acts(menu)
		print("插圖檢查 全部通過" if fails == 0 else "插圖檢查 有 %d 項失敗" % fails)
		quit(1 if fails else 0)
		return
	for size: Vector2i in SIZES:
		root.size = size
		menu.show_page("book")
		for i in 3:
			await process_frame
		var page: BookPage = menu._book_page
		var bad := []
		var small := []
		var units := 0
		var seen := 0
		for e: Dictionary in page.entries:
			page._pick_unit(str(e.file))
			for i in 12:
				await process_frame
			units += 1
			var frame := Rect2(Vector2.ZERO, page.stage.size)
			var rects := []
			for t: Array in page.tags._tags:
				var b := t[1] as Control
				if not b.visible:
					continue
				seen += 1
				var r := Rect2(b.position, b.size)
				if not frame.encloses(r):
					bad.append("%s「%s」出框" % [e.name, t[0]])
				for o: Array in rects:
					if (o[1] as Rect2).grow(-0.5).intersects(r):
						bad.append("%s「%s」壓到「%s」" % [e.name, t[0], o[0]])
				rects.append([t[0], r])
			var got := _extent(page)
			for turn in 4:                       # 轉一圈都要在框裡（鏡頭不會跟著轉動拉遠）
				var now := got if turn == 0 else Rect2()
				if turn > 0:
					page.stage.yaw += PI / 2.0
					await process_frame
					await process_frame
					now = _extent(page)
				if not frame.grow(1.0).encloses(now):
					small.append("%s 轉 %d 度超出框 %s／%s" % [e.name, turn * 90, now, frame.size])
			page.stage.yaw += PI / 2.0
			if maxf(got.size.x / frame.size.x, got.size.y / frame.size.y) < 0.4:
				small.append("%s 太小 %.0f%%" % [e.name, 100.0 * maxf(got.size.x / frame.size.x, got.size.y / frame.size.y)])
		if size == SIZES[0]:
			await _parts(page)
		say(small, units, "%d×%d 每一台都完整落在插圖框裡、不會太小" % [size.x, size.y])
		say(bad, seen, "%d×%d 部位標註互不重疊、不出框" % [size.x, size.y])
	print("插圖檢查 全部通過" if fails == 0 else "插圖檢查 有 %d 項失敗" % fails)
	quit(1 if fails else 0)
