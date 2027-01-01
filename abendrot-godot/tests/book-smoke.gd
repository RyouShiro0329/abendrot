# 戰地百科逐台檢查（主人 2026-12-23）：把百科裡每一台單位都載進來，每個動作播一小段、每個部位對焦一次、三種檢視各切一次。
# 文字正本裡部位的鑰匙可以是一整組的開頭（leg 代表每一條腿）。
# 檢查：開火展示時主砲與機槍各照自己的節奏；每台都載得進來；每台至少有「整台」加一個部位；會動的有移動鍵、有武器的有開火鍵；動作播完單位的位置與姿勢是有效的數字；
#       文字正本（assets/data/book.json）寫到的部位代號都真的存在；點清單裡的項目後清單不會捲回最上面。
# 用法（要有畫面）：xvfb-run -a godot --rendering-driver opengl3 --resolution 800x360 --path abendrot-godot -s tests/book-smoke.gd -- --norotate --menu=book
# 印出「百科 通過／失敗 …」，最後一行「百科檢查 全部通過」或「百科檢查 有 N 項失敗」。腳本錯誤會另外出現在輸出裡（run_all.sh 一併檢查）。
extends SceneTree

var fails := 0

func _initialize() -> void:
	var app: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	_run()

func _say(ok: bool, what: String, detail := "") -> void:
	if not ok:
		fails += 1
		print("百科 失敗　%s%s" % [what, ("：" + detail) if detail != "" else ""])

func _wait(n: int) -> void:
	for i in n:
		await process_frame

func _find(n: Node, file: String) -> Node:
	var sc: Script = n.get_script()
	if sc and sc.resource_path.ends_with(file):
		return n
	for c in n.get_children():
		var r := _find(c, file)
		if r:
			return r
	return null

func _run() -> void:
	await _wait(60)
	var menu := _find(root, "/ui/menu.gd")
	var page: BookPage = menu._book_page
	var seen := 0
	var with_move := 0
	var with_fire := 0
	var cats := {}
	for e: Dictionary in page.entries:
		cats[e.cat] = int(cats.get(e.cat, 0)) + 1
		_say(str(e.cat) != "", "有分類", str(e.file))
		page._pick_cat(str(e.cat))
		page._pick_unit(str(e.file))
		await _wait(2)
		var u := page.unit
		if u == null:
			_say(false, "載得進來", str(e.file))
			continue
		seen += 1
		_say(page._buttons.part.size() >= 2, "至少有整台加一個部位", "%s 只有 %d" % [e.file, page._buttons.part.size()])
		var acts := page.demo.actions().map(func(a: Array) -> String: return str(a[0]))
		if BookDemo.move_kind(u) != "":
			with_move += 1
			_say(acts.has("move"), "會動的有移動鍵", str(e.file))
		if acts.has("fire"):
			with_fire += 1
		_say(acts.has("lamp") == BookLamp.has(u), "有探照燈的才有照明鍵", str(e.file))
		for a: String in acts:
			page._pick_act(a)
			await _wait(8)
			if a == "lamp":
				_say(page.demo.lamp._look.beam.visible, "按照明就看得到光柱", str(e.file))
			_say(is_finite(u.pos.x) and is_finite(u.pos.z) and is_finite(u.aim_yaw) and is_finite(u.pitch), "動作播完位置與姿勢是有效的數字", "%s／%s" % [e.file, a])
		page._pick_act("stop")
		if BookLamp.has(u):
			await _wait(2)
			_say(not page.demo.lamp._look.beam.visible, "靜止時燈是熄的", str(e.file))
		for k: String in page._buttons.part:
			page._pick_part(k)
			await _wait(2)
		for md: String in ["xray", "armor", "normal"]:
			page._pick_mode(md)
			await _wait(1)
		_say(page._info.get_child_count() >= 2, "說明欄有內容", str(e.file))
		for k: String in (BookData.note(str(e.file)).get("parts", {}) as Dictionary):
			_say(u.parts.has(k) or u.parts.keys().any(func(pk: String) -> bool: return BookData.covers(k, pk)), "文字正本寫到的部位（或那一組部位）真的存在", "%s 的 %s" % [e.file, k])
	var want: int = (JSON.parse_string(FileAccess.get_file_as_string("res://assets/units/catalog.json")) as Array).size() + 1 + AllyRoster.LIST.size()      # 單位目錄加座機加友軍
	_say(seen == want and want >= 71, "百科列出全部單位", "列了 %d 種，目錄加座機、友軍是 %d 種" % [seen, want])      # 72 → 71：主人 2026-12-28 刪掉舊 Pak 88
	_say(not page.entries.any(func(e: Dictionary) -> bool: return e.file == "pak_88"), "刪掉的舊 Pak 88 不在百科裡", "")
	for f: String in (BookData.text().units as Dictionary):
		_say(page.entries.any(func(e: Dictionary) -> bool: return e.file == f), "文字正本寫到的單位真的存在", f)
	# 車體裝甲用各單位自己的值（主人 2026-12-23）：正面＝資料值，側面六成、背面三成五、頂面四成。重戰車要比機車硬很多
	var faces := {}
	for f: String in ["mob_tg", "mob_kw", "emp_h669"]:
		page._pick_cat("fort" if f == "emp_h669" else "veh")
		page._pick_unit(f)
		await _wait(2)
		faces[f] = page.stage._armor_of(page.unit.hull())
	var tg: Vector4 = faces.mob_tg
	_say(is_equal_approx(tg.x, 135.0) and is_equal_approx(tg.y, 81.0) and absf(tg.z - 47.25) < 0.1 and is_equal_approx(tg.w, 54.0), "重戰車車體裝甲：正面 135、側面 81、背面 47、頂面 54", str(tg))
	_say(is_equal_approx((faces.mob_kw as Vector4).x, 5.0), "半履帶機車車體正面 5（不再和重戰車一樣是 75）", str(faces.mob_kw))
	_say(is_equal_approx((faces.emp_h669 as Vector4).x, 300.0), "混凝土砲廓外殼正面 300", str(faces.emp_h669))
	# 有腿的單位走起來腿不能被拉長（主人 2026-12-23：一行動整個變得很畸形——其中一組腳一直輪不到跨步，被拖在後面）；用戰場上的速度走；仰角照戰場的規則，直射砲是平的
	for f: String in ["totengraeber_ausf_a", "dreizack", "dirigent", "spinne", "goetterdaemmerung", "player"]:
		for e: Dictionary in page.entries:
			if e.file == f:
				page._pick_cat(str(e.cat))
		page._pick_unit(f)
		await _wait(2)
		page._pick_act("move")
		var stretch := 0.0
		for i in 200:
			await process_frame
			if i < 40:
				continue
			for l: Leg in page.unit._legs:
				var hip: Vector3 = (page.unit._body if page.unit._body else page.unit._root).global_transform * l.hip
				stretch = maxf(stretch, hip.distance_to(l.foot + Vector3(0, l.ank, 0)) / (l.l1 + l.l2))
		_say(stretch < 1.0, "行走時腿沒有被拉長", "%s 拉到腿長的 %.2f 倍" % [f, stretch])
	# 裝填機收在裝甲裡的車（主人 2027-01-01）：看尾艙、砲塔、引擎時外殼自己切開，裡面的機構要留著
	page._pick_cat("veh")
	page._pick_unit("mob_pz3")
	await _wait(2)
	for k: String in ["feed", "tur", "eng"]:
		page._pick_part(k)
		await _wait(3)
		var cut := func(tag: String) -> float:
			for mk: String in page.unit.materials:
				if mk.get_slice("/", 0) == tag:
					return float(page.unit.materials[mk].get_shader_parameter("cut_r"))
			return -1.0
		_say(cut.call(k) > 0.0 and cut.call("tur:works") == 0.0 and cut.call("hull:works") == 0.0, "對焦時外殼切開、機構留著", "%s：外殼 %.2f、砲塔內 %.2f、車內 %.2f" % [k, cut.call(k), cut.call("tur:works"), cut.call("hull:works")])
	page._pick_cat("fort")
	page._pick_unit("emp_h669")
	await _wait(2)
	page._pick_act("fire")
	await _wait(120)
	_say(absf(page.unit.pitch) < 0.05, "砲廓裡的直射砲開火時砲口是平的", "%.2f" % page.unit.pitch)
	# 開火展示：每件武器照自己的節奏。四足機甲 A 型有主砲和機槍兩件；播 6 秒，主砲（4 秒一發）最多 2 發，機槍要打出好幾發而且比主砲多
	page._pick_cat("leg")
	page._pick_unit("totengraeber_ausf_a")
	await _wait(2)
	var ws: Array = page.demo.guns.weapons
	_say(ws.size() == 2 and ws[0].kind == "gun" and ws[1].kind == "burst", "主砲和機槍是兩件各自的武器", str(ws.map(func(w: BookFire.Weapon) -> String: return w.kind)))
	page._pick_act("fire")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 6000:
		await process_frame
	if ws.size() == 2:
		_say(ws[0].shots >= 1 and ws[0].shots <= 2, "主砲 6 秒內只打一兩發", str(ws[0].shots))
		_say(ws[1].shots >= 5 and ws[1].shots > ws[0].shots * 3, "機槍一串一串掃，發數比主砲多", str(ws[1].shots))
		print("百科 開火節奏：6 秒內主砲 %d 發、機槍 %d 發" % [ws[0].shots, ws[1].shots])
	page._pick_act("stop")
	# 點清單裡下面的項目，清單不能捲回最上面
	page._pick_cat("veh")
	await _wait(4)
	var sc := page._list.get_parent() as ScrollContainer
	sc.scroll_vertical = 300
	await _wait(3)
	var before := sc.scroll_vertical
	var b: Button = null             # 找一顆現在看得到、不是目前選中的鍵
	var pick := ""
	for f: String in page._buttons.unit:
		var c: Vector2 = (page._buttons.unit[f] as Button).get_global_rect().get_center()
		if f != BookPage.file and sc.get_global_rect().grow(-10.0).has_point(c):
			b = page._buttons.unit[f]
			pick = f
	var at := b.get_global_rect().get_center()
	for down: bool in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.position = at
		ev.pressed = down
		Input.parse_input_event(ev)
		await _wait(3)
	await _wait(6)
	_say(BookPage.file == pick, "點清單的項目會換成那一台", "%s（點的是 %s）" % [BookPage.file, pick])
	_say(before > 100 and absi(sc.scroll_vertical - before) <= 2, "點了項目之後清單留在原位，不會捲回最上面", "%d → %d" % [before, sc.scroll_vertical])
	print("百科 共 %d 台（%s），會移動的 %d 台，有武器可以開火的 %d 台" % [seen, str(cats), with_move, with_fire])
	print("百科檢查 全部通過" if fails == 0 else "百科檢查 有 %d 項失敗" % fails)
	quit(1 if fails else 0)
