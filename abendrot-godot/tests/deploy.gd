extends SceneTree
# 按了出擊要順順進場（主人 2027-01-01：「沒辦法點了就很順暢的進入」）。
# 用法：godot --headless --path abendrot-godot -s tests/deploy.gd -- --norotate
# 選單裡就把進戰場要現算的做完（battle/muster.gd）：按下出擊之後不能再有碉堡要切、命中外形要建；還沒準備完就按、連按兩下也都要能進場。

var bad := 0

func say(ok: bool, what: String, note := "") -> void:
	bad += int(not ok)
	print("出擊檢查 %s　%s%s" % ["通過" if ok else "失敗", what, "：" + note if note else ""])

func _init() -> void:
	seed(7)
	await process_frame
	var app := await _open()
	while not app._muster.done:
		await process_frame
	var had := _count()
	var from := Time.get_ticks_msec()
	app._deploy(0)
	await _enter(app)
	var now := _count()
	say(had[0] > 50 and now[0] == had[0] and now[1] == had[1], "按下出擊之後，沒有碉堡、建築還要現切", "%s → %s" % [had.slice(0, 2), now.slice(0, 2)])
	say(now[2] - had[2] <= 24, "　也幾乎沒有命中外形要現建（座機、友軍自己的不算）", "%d 個，多建 %d 個" % [had[2], now[2] - had[2]])
	print("出擊檢查　　從按下到黑幕拉開 %.2f 秒（只供參考，看這台機器多忙）" % ((Time.get_ticks_msec() - from) / 1000.0))
	app.free()
	# 剛開遊戲、還沒準備完就按，而且連按兩下
	Masonry._cut.clear()
	app = await _open()
	say(not app._muster.done, "剛開遊戲的時候還沒準備完")
	app._deploy(1)
	app._deploy(2)
	await _enter(app)
	say(app._current.name == "Battle" and Game.drop_zone == 1, "沒準備完就按出擊，照樣進場；連按兩下只算第一下", "登陸點 %d" % Game.drop_zone)
	say(app._muster.done and _count()[0] == had[0], "　剩下的在黑幕後面準備完了")
	print("出擊檢查 全部通過" if bad == 0 else "出擊檢查 有 %d 項失敗" % bad)
	quit(mini(bad, 1))

func _open() -> Node:
	var app: Node = load("res://scripts/app.gd").new()
	root.add_child(app)
	for k in 12:
		await process_frame
	return app

func _enter(app: Node) -> void:
	while app._curtain:
		await process_frame

func _count() -> Array:
	return [Masonry._cut.size(), TreeFall._cuts.size(), Unit._shapes.size() + GameMap._shapes.size()]
