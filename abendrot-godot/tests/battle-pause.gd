extends "res://tests/battle_case.gd"
# 戰場設定與臨時按鍵檢查：開設定時整個戰場停住、關掉後接著打；「設定」「按住看」這些鍵在每種按鍵配置都不壓到別的鍵。
# 用法見 battle_case.gd。面板用手指捲動在 swipes.gd 檢查（要有畫面才收得到觸控）。

func cases() -> void:
	await seconds(1.0)
	var clock: float = bt.combat.clock
	var key := InputEventKey.new()       # 電腦版：按著開火鍵不放時打開設定
	key.physical_keycode = KEY_J
	key.pressed = true
	bt.controls._unhandled_input(key)
	var held := []
	for n: String in bt.controls._held:
		if bt.controls._held[n]:
			held.append(n)
	say(not held.is_empty(), "鍵盤按得到開火鍵", str(held))
	bt.controls.button_up.emit("set", true)
	await wait(3)
	var page := find(root, "/ui/battle_settings.gd")
	say(page != null and paused, "按「設定」打開面板，遊戲暫停", "")
	say(not bt.controls._held.values().has(true), "打開時手上按著的鍵全部放開（不然關掉後會一直開火）", "")
	clock = bt.combat.clock
	var at: Vector3 = bt.player.pos
	await seconds(2.0)
	say(is_equal_approx(bt.combat.clock, clock) and bt.player.pos.is_equal_approx(at), "開著 2 秒，戰場時間沒有走", "走了 %.2f 秒" % (bt.combat.clock - clock))
	# 開著設定時換介面風格：戰場畫面馬上照新的畫，按鍵的範圍一個都不變，敵人命中螢幕的字型不變
	if page:
		var keep: Dictionary = Game.settings.duplicate(true)
		var keys: Dictionary = bt.controls.buttons.duplicate()
		var wrong := []
		for s: Array in Skins.LIST:
			Skins.choose("battle", s[0])
			page.reload()
			await wait(3)
			if bt.hud._k.id != s[0]:
				wrong.append("選%s，畫面還是 %s" % [s[1], bt.hud._k.id])
			if bt.controls.buttons != keys:
				wrong.append("換成%s之後按鍵範圍變了" % s[1])
			if bt.hud.font != UiTheme.serif():
				wrong.append("換成%s之後敵人命中螢幕的字型變了" % s[1])
		say(wrong.is_empty() and keys.size() > 8, "開著設定換風格，戰場馬上換、%d 顆按鍵的範圍都不變" % keys.size(), str(wrong))
		Game.settings = keep
		Game.save_settings()
		page.reload()
		await wait(3)
		page.close_settings()
	await seconds(1.0)
	say(not paused and find(root, "/ui/battle_settings.gd") == null and bt.combat.clock > clock + 0.8, "關掉後接著打", "1 秒走了 %.2f 秒" % (bt.combat.clock - clock))
	say(not Input.emulate_mouse_from_touch, "關掉後觸控還給戰場", "")
	# 按鍵不互相壓到：四種配置 × 手機到平板的長寬比 × 每一種臨時鍵的組合
	var clash := []
	var out := []
	var seen := 0
	for which in 4:
		for size: Vector2 in [Vector2(800, 360), Vector2(2400, 1080), Vector2(1600, 720), Vector2(1280, 720), Vector2(1280, 800), Vector2(2732, 2048)]:
			for extra: Array in [["set"], ["set", "fly"], ["set", "fly", "smoke", "store"], ["set", "fly", "smoke", "store", "shoulder", "scope"], ["set", "fly", "scope", "rng_up"]]:
				var l := HudLayout.new()
				l.measure(size)
				l.battle(size, extra, which, {})
				seen += 1
				for a: String in ["set", "fly"]:
					if not l.buttons.has(a):
						continue
					var r: Rect2 = l.buttons[a]
					if not Rect2(Vector2.ZERO, size).encloses(r):
						out.append("%s@%d %s" % [a, which, size])
					for b: String in l.buttons:
						if b != a and (l.buttons[b] as Rect2).intersects(r):
							clash.append("%s 壓到 %s（配置 %d、%s）" % [a, b, which, size])
					for box: Rect2 in [l.foe_rect, l.self_rect]:
						if box.intersects(r):
							clash.append("%s 壓到受損圖（配置 %d、%s）" % [a, which, size])
	say(clash.is_empty() and out.is_empty(), "「設定」「按住看」不壓到別的鍵、不超出畫面", "%d 種組合，%s" % [seen, "沒有重疊" if clash.is_empty() and out.is_empty() else str((clash + out).slice(0, 6))])
