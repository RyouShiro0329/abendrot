extends "res://tests/battle_case.gd"
# 真的把遊戲砍掉再開（兩次執行用同一份存檔）：
#   第一次 --battle --case=play：打一會兒、完成一項目標、座機受傷，然後直接把自己的程式砍掉（等於手機把遊戲收走）。
#   第二次 --case=back（不帶 --battle，走正常的開始畫面）：按開始要先看到補算的結算頁，維修費扣一次；看完回主選單。
# 用法：先後跑兩次，見 run_all.sh 的「中途關掉」。

func _run() -> void:
	if DevArgs.text("case") == "play":
		await super()
		return
	await wait(5)
	var menu := find(root, "/ui/menu.gd") as Menu
	say(menu != null and Settlement.unread, "再開遊戲：發現上一場沒打完", "")
	var r := Game.result
	say(str(r.get("reason", "")) == "作戰中途離開" and int(r.get("vouchers", {}).get("goal", 0)) == Supply.OBJECTIVE, "戰果還在（完成一項目標）", str(r.get("vouchers")))
	say(Supply.spent == int(r.bill.paid) and Supply.spent > 0 and Supply.earned == Supply.OBJECTIVE, "補給券：賺到的保留、維修費扣一次", "賺 %d、扣 %d" % [Supply.earned, Supply.spent])
	for t: Node in menu.get_children():
		if t is TitleScreen:
			t.start.emit()
	await wait(5)
	say(menu.page == "debrief", "按開始先看到結算頁", menu.page)
	say(_texts(menu).any(func(s: String) -> bool: return s.contains("一口氣打完")), "結算頁有說明為什麼直接結算", "")
	menu._debrief._turn(true)
	await wait(3)
	say(_texts(menu).any(func(s: String) -> bool: return s.contains("受到的傷害")), "結算頁打得開數據報告", "")
	menu._debrief._leave()
	await wait(3)
	menu.show_page("home")
	say(menu.page == "home" and not Settlement.unread and not Settlement.settle(), "看完就沒有了", "")
	print("戰場檢查 全部通過" if fails == 0 else "戰場檢查 有 %d 項失敗" % fails)
	quit(1 if fails else 0)

func _texts(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)

func cases() -> void:
	await seconds(1.0)
	bt.ledger.objective()
	bt.combat.stats.took("地雷", 12.0)
	(bt.player.parts.gat as Part).hp = 1.0
	bt.player.hull().hp *= 0.5
	bt._keep_tick = 0.0
	await wait(3)
	print("戰場檢查 準備砍掉")
	OS.kill(OS.get_process_id())
	await seconds(5.0)
