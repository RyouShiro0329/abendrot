extends "res://tests/battle_case.gd"
# 鎖定敵機時鏡頭自動抬高、打完回到原本角度（主人 2026-12-29：「可以 然後要平滑的過渡」）。橫拿、直拿各跑一次，--part=land／port 只跑一種。
#   看得到    鎖住鬼臉天蛾、大黃蜂、渡鴉，預設視角下敵機大半時間在畫面裡，座機一直在畫面裡
#   平滑      抬高與回去都沒有跳動：角速度慢慢變、不會衝過頭來回晃；打完先停一下再回去，回到一模一樣的角度
#   不亂動    鎖地面目標不動；敵機在背後不動；玩家自己上下拖過就不再自動調，打完照樣歸還
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/sky-view.gd -- --norotate --battle --seed=3 --nocine --at=-400,-100 --grace=0 --calm

const DT := 1.0 / 30.0
var rig: CameraRig
var cam: Camera3D
var me: Unit

func cases() -> void:
	bt._ended = true
	bt.events._deck._left = INF
	bt.events._raid = INF
	rig = bt.rig
	cam = bt.view.camera
	me = bt.player
	bt.pilot.targeting.auto = false            # 鎖誰由這裡指定
	Game.settings["shk"] = false               # 震動另外算，這裡只量鏡頭自己的動作
	for p: Array in [["land", Vector2i(1280, 720)], ["port", Vector2i(720, 1280)]]:
		if DevArgs.has("part") and DevArgs.text("part") != p[0]:
			continue
		root.size = p[1]
		await wait(5)
		var how := "橫拿" if bt.view.is_landscape() else "直拿"
		await _see(how)
		await _smooth(how)
		await _still(how)

## 鏡頭往上看幾度（負的＝往下看）
func _up() -> float:
	return rad_to_deg(asin(clampf(-cam.global_basis.z.y, -1.0, 1.0)))

func _frame() -> void:
	for k in me.parts:
		var p: Part = me.parts[k]
		p.hp = p.max_hp
	await process_frame

func _send(file: String) -> Unit:
	bt.events.raid.send([file], me.pos + Vector3(0, 0, 60), 60.0)
	return bt.events.raid.squad.members[0]

## 像玩家用手指轉過去：每秒最多轉 2.5 弧度
func _face(u: Unit) -> void:
	rig.orbit = rotate_toward(rig.orbit, atan2(u.pos.x - me.pos.x, u.pos.z - me.pos.z), 2.5 * DT)

func _gone(u: Unit) -> void:
	bt.ai.withdraw(u)
	bt.pilot.targeting.foe = null
	for i in 150:
		await _frame()

func _see(how: String) -> void:
	var text := []
	var ok := true
	for q: Array in [["mob_th", 0.95], ["hornisse", 0.95], ["mob_rb", 0.6]]:
		var u := _send(q[0])
		var seen := 0
		var mine := 0
		var n := 0
		for i in roundi(35.0 / DT):
			if i > 60:
				bt.pilot.targeting.foe = u
			_face(u)
			await _frame()
			if i > 120:
				n += 1
				if cam.is_position_in_frustum(u.pos + Vector3(0, u.body_height(), 0)): seen += 1
				var y := cam.unproject_position(me.pos + Vector3(0, 2, 0)).y / cam.get_viewport().get_visible_rect().size.y
				if y > 0.0 and y < 1.0: mine += 1      # 只看上下：左右是玩家自己轉的
		text.append("%s %.0f%%（座機 %.0f%%）" % [BattleStats.name_of(u), 100.0 * seen / n, 100.0 * mine / n])
		ok = ok and seen >= n * float(q[1]) and mine == n
		await _gone(u)
	say(ok, "%s：鎖定的敵機看得到，座機也一直在畫面裡" % how, "、".join(text))

func _smooth(how: String) -> void:
	await seconds(3.0)
	var rest := _up()
	var u := _send("mob_th")
	u.pos = me.pos + Vector3(sin(rig.orbit), 0, cos(rig.orbit)) * 36.0
	u.pos.y = Gfx.height(u.pos.x, u.pos.z)
	u.fly_height = 14.0
	bt.ai.leave(u)                             # 停在原地，只看鏡頭
	var last := rest
	var speed := 0.0
	var top := 0.0                             # 最快每秒幾度
	var jerk := 0.0                            # 一幀之間，每秒幾度最多變多少
	var high := rest
	var back := 0                              # 抬高途中往回走的幀數
	var line := []
	var gone := -1.0
	var began := -1.0
	for i in roundi(9.0 / DT):
		bt.pilot.targeting.foe = u if i < roundi(4.0 / DT) else null
		await _frame()
		var v := (_up() - last) / DT
		last = _up()
		top = maxf(top, absf(v))
		jerk = maxf(jerk, absf(v - speed))
		if i < roundi(4.0 / DT) and v < -0.3:
			back += 1
		speed = v
		high = maxf(high, last)
		if i % 15 == 0:
			line.append("%.0f" % last)
		if i >= roundi(4.0 / DT) and began < 0.0 and v < -0.5:
			began = i * DT - 4.0
		if began >= 0.0 and gone < 0.0 and absf(last - rest) < 0.5:
			gone = i * DT - 4.0
	say(high > rest + 4.0 and top < 40.0 and jerk < 5.0 and back == 0, "%s：抬高與回去都平滑，不跳、不來回晃" % how, "每半秒的角度 %s；最快每秒 %.0f 度，每幀最多變 %.1f" % [" ".join(line), top, jerk])
	say(began > 0.8 and gone > 0.0 and gone < 4.0 and absf(last - rest) < 0.05, "%s：打完先停一下再回去，回到原本的角度" % how, "%.1f 秒後開始回去、%.1f 秒回到原位，差 %.2f 度" % [began, gone, last - rest])
	bt.combat.units.erase(u)
	bt.events.raid.squad.members.clear()
	u.queue_free()
	await wait(2)

func _still(how: String) -> void:
	var rest := _up()
	var tank: Unit = bt.combat.units.filter(func(x: Unit) -> bool: return x.alive and x != me and not x.data.get("air", false))[0]
	var most := 0.0
	for i in 60:
		bt.pilot.targeting.foe = tank
		await _frame()
		most = maxf(most, absf(_up() - rest))
	var u := _send("mob_th")
	var behind := 0.0
	for i in 60:
		bt.pilot.targeting.foe = u
		rig.orbit = atan2(me.pos.x - u.pos.x, me.pos.z - u.pos.z)      # 敵機在鏡頭背後
		await _frame()
		behind = maxf(behind, absf(rig.sky.want))
	say(most < 0.05 and behind < 0.001, "%s：鎖地面目標、敵機在背後時鏡頭不動" % how, "地面 %.2f 度、背後 %.3f" % [most, behind])
	for i in 120:                              # 抬高之後，手指往下拖 60：停在玩家拖到的地方，不再自動抬
		bt.pilot.targeting.foe = u
		_face(u)
		await _frame()
	var before := rig.pitch_off
	var held := rig.sky.want
	for i in 10:
		rig.look(Vector2(0, 6))
		await _frame()
	for i in 90:
		bt.pilot.targeting.foe = u
		_face(u)
		await _frame()
	var moved := rig.pitch_off + rig.sky.want - (before + held)
	await _gone(u)
	say(held < -0.05 and absf(moved - 0.24) < 0.05 and rig.sky.idle() and is_equal_approx(rig.pitch_off, before + 0.24), "%s：玩家自己上下拖過，就聽玩家的；打完照樣歸還" % how, "自動抬了 %.2f，拖動 0.24 後實際變 %.2f，最後%s" % [held, moved, "歸還了" if rig.sky.idle() else "沒有歸還"])
	rig.pitch_off = before
