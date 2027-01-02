extends "res://tests/battle_case.gd"
# 開火鍵與裝彈鍵（主人 2027-01-02：點一下就打、按住裝好自動接著打，也可以設成放開才打；按鍵全部拆開；自由瞄準時開火鍵轉不轉視角可以設定）。
# 用真的觸控事件按畫面上的鍵。--mod=armR:c17p,armL:can（彈夾砲＋一般主砲）、--mod=armR:sct,armL:gat（轉輪＋機砲）。

var pilot: PlayerControl
var c: TouchControls
var r: PlayerControl.Slot
var l: PlayerControl.Slot

func cases() -> void:
	bt._ended = true
	Progress.talents = []
	pilot = bt.pilot
	c = bt.controls
	for u: Unit in bt.combat.units.duplicate():
		bt.combat.units.erase(u)
	r = pilot.slots[0]
	l = pilot.slots[1]
	await seconds(1.5)
	say(c.buttons.has("reload") and c.buttons.has("shell"), "裝彈鍵和彈種鍵是分開的兩顆", "")
	if r.loader:
		await _tap_and_hold()
		await _reload()
		await _look()
		await _release()
	else:
		await _drum()
	if pilot.back == "amm":
		await _pack()
	await _keyboard()

func _finger(name: String, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 3
	ev.position = (c.buttons[name] as Rect2).get_center()
	ev.pressed = down
	c._unhandled_input(ev)

func _tap(name: String) -> void:
	_finger(name, true)
	await wait(2)
	_finger(name, false)

func _tap_and_hold() -> void:
	var was := r.ammo
	_finger("armR", true)
	await wait(6)
	say(r.ammo == was - 1, "按下就開火，不用放開", "打了 %d 發" % (was - r.ammo))
	_finger("armR", false)
	await seconds(4.0)
	say(r.ammo == was - 1, "點一下只打一發，放開不會再打", "打了 %d 發" % (was - r.ammo))
	# 按住：彈夾打完、自動補滿、接著再打，全程不用放開
	was = r.ammo
	_finger("armR", true)
	await seconds(3.0 * 1.8 + 5.8 + 2.5)
	say(was - r.ammo >= 4, "按住會自動接著打，彈夾打空補滿後也接著打", "打了 %d 發" % (was - r.ammo))
	_finger("armR", false)
	await wait(3)
	was = r.ammo
	await seconds(3.0)
	say(r.ammo == was, "放開就停", "")
	# 左手的一般主砲也一樣
	was = l.ammo
	_finger("armL", true)
	await seconds(float(pilot.cannon_stat(l).cd) + 0.6)
	_finger("armL", false)
	say(was - l.ammo == 2, "一般主砲按住也是裝好就接著打", "打了 %d 發" % (was - l.ammo))
	await seconds(1.5)
	was = l.ammo
	await seconds(8.0)
	say(l.ammo == was, "放開之後不會多打一發", "")

func _reload() -> void:
	var w: Dictionary = Arsenal.T025[r.t025]
	r.ammo = 20
	r.shells.ap = 20
	r.loader.clip = r.loader.clip_max
	r.loader.refill_t = -1.0
	await wait(2)
	say(not pilot.can_reload(), "彈夾是滿的，裝彈鍵暗著", "")
	await _tap("reload")
	say(not r.loader.is_refilling(), "滿的時候按了沒有作用", "")
	var took := {}
	for missing: int in [1, r.loader.clip_max - 1]:
		r.loader.clip = r.loader.clip_max - missing
		await _tap("reload")
		say(r.loader.is_refilling(), "缺 %d 發，沒打空也能先裝彈" % missing, "")
		var t := 0.0
		var out := 0.0
		while r.loader.is_refilling() and t < 20.0:
			await wait(1)
			t += 1.0 / 30.0
			out = maxf(out, r.loader.reach())
		took[missing] = t
		say(r.loader.clip == r.loader.clip_max and r.ammo == 20, "補滿，原本剩的留著、總數不變", "彈夾 %d、共 %d" % [r.loader.clip, r.ammo])
		say(out > 0.99, "送彈橋照樣伸到位", "%.2f" % out)
	say(took[1] < took[r.loader.clip_max - 1] - 0.4 and took[r.loader.clip_max - 1] < float(w.clip_cd), "缺越少補越快", str(took))
	# 備彈不夠一夾
	r.ammo = 2
	r.shells.ap = 2
	r.loader.clip = 2
	await wait(2)
	say(not pilot.can_reload(), "只剩彈夾裡那幾發，沒有備彈可補", "")
	# 補彈中不能開火
	r.ammo = 20
	r.shells.ap = 20
	r.loader.clip = 2
	await _tap("reload")
	await _tap("armR")
	await seconds(1.5)
	say(r.ammo == 20, "補彈中不能開火", "")
	await seconds(6.0)

## 自由瞄準時按住開火鍵拖曳：設定開＝轉視角，關＝不轉；砲照樣打
func _look() -> void:
	var rig: CameraRig = bt.rig
	rig.set_free(true)
	await wait(5)
	for on: bool in [true, false]:
		Game.settings.fire_look = on
		r.loader.clip = r.loader.clip_max
		r.cooldown = 0.0
		var was := [rig.orbit, rig.free_pitch, r.ammo]
		_finger("armR", true)
		var ev := InputEventScreenDrag.new()
		ev.index = 3
		ev.position = (c.buttons["armR"] as Rect2).get_center() + Vector2(-60, -30)
		ev.relative = Vector2(-60, -30)
		c._unhandled_input(ev)
		await seconds(1.2)
		_finger("armR", false)
		var turned := absf(rig.orbit - float(was[0])) + absf(rig.free_pitch - float(was[1]))
		say((turned > 0.1) == on and r.ammo == int(was[2]) - 1, "開火鍵轉視角設成「%s」" % ("開" if on else "關"), "轉了 %.2f，打了 %d 發" % [turned, int(was[2]) - r.ammo])
		await seconds(2.5)
	Game.settings.fire_look = true
	rig.set_free(false)

func _slide(to: Vector2, rel: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = 3
	ev.position = (c.buttons["armR"] as Rect2).get_center() + to
	ev.relative = rel
	c._unhandled_input(ev)

## 設成「放開才打」：只用兩根拇指的人，左手走路、右手按住拖曳瞄準，放開才打出去
func _release() -> void:
	Game.settings.fire_up = true
	var rig: CameraRig = bt.rig
	rig.set_free(true)
	r.loader.clip = r.loader.clip_max
	r.cooldown = 0.0
	await wait(5)
	var was := [r.ammo, rig.orbit, bt.player.pos]
	var stick := InputEventScreenTouch.new()
	stick.index = 1
	stick.position = Vector2(bt.hud.get_viewport_rect().size.x * 0.1, bt.hud.get_viewport_rect().size.y * 0.75)
	stick.pressed = true
	c._unhandled_input(stick)
	c.stick = Vector2(0, -1)
	_finger("armR", true)
	_slide(Vector2(-90, 0), Vector2(-90, 0))
	await seconds(3.0)
	say(r.ammo == int(was[0]) and absf(rig.orbit - float(was[1])) > 0.2 and bt.player.pos.distance_to(was[2]) > 2.0, "放開才打：按住時一邊走一邊轉視角瞄準，不會先打出去", "走了 %.1f 公尺" % bt.player.pos.distance_to(was[2]))
	_finger("armR", false)
	await seconds(1.0)
	say(r.ammo == int(was[0]) - 1, "放開才打：放開那一下打一發", "打了 %d 發" % (int(was[0]) - r.ammo))
	stick.pressed = false
	c._unhandled_input(stick)
	await seconds(2.5)
	was[0] = r.ammo
	_finger("armR", true)
	_slide(Vector2(-200, 0), Vector2(-200, 0))
	_slide(Vector2(-0.3 * c.cancel_radius, 0), Vector2(195, 0))
	say(c.is_cancelling("armR"), "放開才打：拖回原位，鍵上寫「取消」", "")
	_finger("armR", false)
	await seconds(1.5)
	say(r.ammo == int(was[0]), "放開才打：拖回原位放開＝取消，不浪費砲彈", "")
	c._keyed["armR"] = true                # 鍵盤、滑鼠不受這個設定影響
	c.set_held("armR", true)
	await seconds(1.0)
	c._keyed["armR"] = false
	c.set_held("armR", false)
	say(r.ammo == int(was[0]) - 1, "放開才打：鍵盤與滑鼠還是按下就打", "")
	Game.settings.fire_up = false
	rig.set_free(false)
	await seconds(2.5)

## 霰彈砲的轉輪：不用等停火，按了馬上開始一格一格補
func _drum() -> void:
	var full := int(Arsenal.CLOSE.sct.drum)
	r.drum = full - 2
	r.idle = 0.0
	r.cooldown = 0.0
	await _tap("reload")
	var t := 0.0
	while r.drum < full - 1 and t < 5.0:
		await wait(1)
		t += 1.0 / 30.0
	say(t < 0.5, "霰彈砲按裝彈，馬上開始補轉輪", "%.1f 秒補第一發" % t)
	await seconds(5.0)
	say(r.drum == full and not pilot.can_reload(), "補滿，裝彈鍵變暗", "%d" % r.drum)
	var was := r.ammo
	_finger("armR", true)
	await seconds(float(Arsenal.CLOSE.sct.cd) * 2.0 + 0.5)
	_finger("armR", false)
	say(was - r.ammo >= 2, "霰彈砲按住也會接著打", "打了 %d 發" % (was - r.ammo))
	was = l.ammo
	await _tap("armL")
	await seconds(0.6)
	say(l.ammo < was, "機砲點一下打一小段", "%d 發" % (was - l.ammo))

## 彈藥背包邊走邊補（主人 2027-01-02：「裝其他的不用停下來吧」）
func _pack() -> void:
	r.ammo = 5
	l.ammo = 50
	var packs := pilot.back_ammo
	var from := unit_pos()
	c.stick = Vector2(0, -1)
	await seconds(1.0)
	await _tap("back")
	await seconds(1.5)
	say(pilot.back_charge > 0.0 and pilot.unit.vel.length() > 1.2, "邊走邊按補彈，不會中斷", "速度 %.1f，還剩 %.1f 秒" % [pilot.unit.vel.length(), pilot.back_charge])
	await seconds(2.5)
	c.stick = Vector2.ZERO
	say(r.ammo > 5 and l.ammo > 50 and pilot.back_ammo == packs - 1, "走著補完，兩手都滿，用掉一份", "右 %d、左 %d、剩 %d 份，走了 %.0f 公尺" % [r.ammo, l.ammo, pilot.back_ammo, from.distance_to(unit_pos())])

func unit_pos() -> Vector3:
	return pilot.unit.pos

func _keyboard() -> void:
	say(Keymap.current().ab_reload == [KEY_R] and Keymap.current().ab_shell == [KEY_2], "電腦：R 裝彈、2 換彈種", "")
	if r.loader == null:
		return
	r.ammo = 20
	r.shells.ap = 20
	r.loader.clip = 2
	r.loader.refill_t = -1.0
	await wait(2)
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_R
		ev.physical_keycode = KEY_R
		ev.pressed = down
		c._unhandled_input(ev)
		await wait(2)
	say(r.loader.is_refilling(), "按 R 真的開始裝彈", "")
