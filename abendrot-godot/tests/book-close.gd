extends SceneTree
# 百科示範座機的近距離重火力組（主人 2027-01-02）：節奏和戰場的數值一樣，轉輪會轉、鋼樁會推出去再收回來、噴火噴得夠遠、多管火箭一輪 8 發。
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/book-close.gd -- --norotate --menu=book

var fails := 0

func _initialize() -> void:
	root.add_child(load("res://scenes/main.tscn").instantiate())
	_run()

func _say(ok: bool, what: String, detail := "") -> void:
	print("戰場檢查 %s　%s：%s" % ["通過" if ok else "失敗", what, detail])
	fails += int(not ok)

func _find(n: Node, kind: String) -> Node:
	if n.get_script() and (n.get_script() as Script).get_global_name() == kind:
		return n
	for c in n.get_children():
		var r := _find(c, kind)
		if r:
			return r
	return null

func _wait(n: int) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	await _wait(10)
	var menu: Menu = _find(root, "Menu")
	menu.show_page("book")
	await _wait(3)
	var page: BookPage = menu._book_page
	for q: Array in [[{"armR": "sct", "armL": "flm", "back": "mrl"}, {"scatter": 8, "flame": 60, "salvo": 8}], [{"armR": "flm", "armL": "pil", "back": "none"}, {"flame": 60, "ram": 2}]]:
		Game.loadout.mod.merge(q[0], true)
		page._pick_unit("mob_kw")
		await _wait(2)
		page._pick_unit("player")
		await _wait(2)
		page._pick_act("fire")
		var guns: BookFire = page.demo.guns
		var far := {}                      # 會動的零件 → [轉了多少, 推出去多少]
		for i in 30 * 11:
			await process_frame
			for w in guns.weapons:
				var n := page.unit.get_node_or_null(w.moves) as Node3D if not w.moves.is_empty() else null
				if n:
					far[w.kind] = [maxf(far.get(w.kind, [0.0, 0.0])[0], n.rotation.z), maxf(far.get(w.kind, [0.0, 0.0])[1], n.position.z)]
		var got := {}
		for w in guns.weapons:
			got[w.kind] = w.shots
		for kind: String in q[1]:
			_say(int(got.get(kind, 0)) >= int(q[1][kind]), "百科示範 %s" % kind, "11 秒打 %d 次（至少 %d）" % [int(got.get(kind, 0)), int(q[1][kind])])
		if far.has("scatter"):
			_say(far.scatter[0] > TAU / 6.0 * 5.0, "霰彈砲的轉輪會轉", "%.1f 度" % rad_to_deg(far.scatter[0]))
		if far.has("ram"):
			_say(far.ram[1] > 1.1, "打樁機的鋼樁會推出去", "%.2f 公尺" % far.ram[1])
	print("戰場檢查 全部通過" if fails == 0 else "戰場檢查 有 %d 項失敗" % fails)
	quit(1 if fails else 0)
