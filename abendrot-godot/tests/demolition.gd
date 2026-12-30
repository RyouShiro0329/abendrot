extends "res://tests/battle_case.gd"
# 貼牆爆破（主人 2026-12-26 同意；battle/demolition.gd）：
# 走得到：每一個作戰目標、每一座碉堡，都至少有一個方向走得到牆邊裝炸藥；
# 流程：站在正面不給裝、移動就中斷不扣炸藥、裝的時候不能開火、裝好 8 秒後炸毀、作戰目標跟著減少；
# 站太近自己會受傷、退開 15 公尺就沒事；炸藥用完按了不會動，空投彈藥箱補滿；數據報告記得下來。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。--part=walk 只測走得到，--part=use 只測流程（兩場同時跑，比較快）。

const DT := 1.0 / 30.0
var me: Unit
var pilot: PlayerControl
var demo: Demolition

func cases() -> void:
	bt._ended = true
	me = bt.player
	pilot = bt.pilot
	demo = pilot.demolition
	bt.ai.set_process(false)
	if DevArgs.text("part") != "use":
		_reachable()
	if DevArgs.text("part") != "walk":
		await _use()

## 滴答響過幾次
func _ticks() -> int:
	var n := 0
	for k: String in Sound.i.played:
		n += int(Sound.i.played[k]) if k.begins_with("tick") else 0
	return n

func _stand(p: Vector2, yaw := 0.0) -> void:
	me.place(p.x, p.y, yaw)
	me.vel = Vector3.ZERO

## 十二個方向，從 30 公尺外直直走向目標，走得到牆邊而且不是射口正面就算
func _reachable() -> void:
	bt.set_process(false)
	pilot.set_process(false)
	var goals := {}
	var none := []
	var few := []
	var n := 0
	for u: Unit in bt.combat.units.duplicate():
		var wanted: bool = bt.mission.objectives.any(func(o: Object) -> bool: return bt.mission._counts(u, o, bt.ai))
		if not Demolition.accepts(u):
			if wanted:
				none.append(str(u.data.name) + "（不能裝）")
			continue
		if not wanted and not WeakSpot.needed(u):
			continue
		n += 1
		var ways := 0
		for k in 12:
			var d := Vector2.RIGHT.rotated(k * TAU / 12.0)
			_stand(Vector2(u.pos.x, u.pos.z) + d * 30.0)
			for i in 330:
				me.vel = Vector3(-d.x, 0, -d.y) * PlayerControl.SPEED
				me.pos.x += me.vel.x * DT
				me.pos.z += me.vel.z * DT
				Mover.block(me, 1.5, bt.map, bt.combat.units + bt.combat.wrecks, DT)
				if i % 5 == 0 and demo.gap(u) < Demolition.REACH - 0.3:
					ways += int(not demo.in_front(u))
					break
		goals[str(u.data.name)] = goals.get(str(u.data.name), []) + [ways]
		if ways == 0:
			none.append("%s %s" % [u.data.name, u.pos.round()])
		elif ways < 3:
			few.append("%s %s %d 個方向" % [u.data.name, u.pos.round(), ways])
	print("量 ", goals)
	print("量 方向少的 ", few)
	say(n > 30 and none.is_empty(), "作戰目標與碉堡都走得到牆邊裝炸藥", "%d 座%s" % [n, "" if none.is_empty() else "，走不到的：" + "、".join(none)])
	pilot.set_process(true)
	bt.set_process(true)

## 站在目標旁邊：a＝和砲口方向差幾弧度，off＝離外殼幾公尺
func _beside(u: Unit, a: float, off: float) -> void:
	var f := (u.get_node(u.data.root) as Node3D).global_transform.basis.z
	var d := Vector2(f.x, f.z).normalized().rotated(a)
	for r in range(2, 60):
		_stand(Vector2(u.pos.x, u.pos.z) + d * r)
		if demo.gap(u) >= off:
			break
	await wait(12)

func _full() -> void:
	for k in me.parts:
		var p: Part = me.parts[k]
		p.hp = p.max_hp
		p.down = false

func _use() -> void:
	var u := nearest("c677")
	var ob: Object = bt.mission.objectives.filter(func(o: Object) -> bool: return bt.mission._counts(u, o, bt.ai))[0]
	bt.mission.refresh(bt.combat.units, bt.ai)
	var had: int = ob.left
	# 正面：有的砲廓前面有鐵絲網或翼牆，站不進 5 公尺，那種本來就裝不到；站得進去的每一座都不准裝
	var front := 0
	var let := []
	for w: Unit in bt.combat.units.duplicate():
		if w.alive and Spec.casemate(w) and Spec.armed(w, 0):
			await _beside(w, 0.0, 2.0)
			if demo.target() != w:
				continue
			front += 1
			pilot.controls.button_down.emit("charge")
			if demo.working or not demo.in_front(w) or not demo.shown():
				let.append(str(w.data.name))
				demo.working = false
	say(front >= 3 and let.is_empty(), "站在射口正面：看得到鍵但不給裝", "站得到牆邊的 %d 座，裝得下去的 %s" % [front, str(let)])
	await _beside(u, PI, 3.0)
	say(demo.target() == u and bt.hud._extras().has("charge") and not demo.in_front(u), "繞到背後就能裝，介面出現爆破鍵", "離牆 %.1f 公尺" % demo.gap(u))
	pilot.controls.button_down.emit("charge")
	await seconds(1.5)
	say(demo.working and not pilot.slots.any(pilot.usable), "裝的時候武器不能開火", "還要 %.1f 秒" % demo.left_time())
	pilot.controls.stick = Vector2(0, 1)
	await wait(3)
	pilot.controls.stick = Vector2.ZERO
	say(not demo.working and demo.left == Demolition.ROOM, "移動就中斷，炸藥沒有扣", "剩 %d 份" % demo.left)
	await _beside(u, PI, 3.0)
	pilot.controls.button_down.emit("charge")
	await seconds(Demolition.TIME + 0.2)
	say(demo._live.size() == 1 and demo.left == Demolition.ROOM - 1 and u.alive, "裝好扣一份、開始倒數", "剩 %d 份、%.1f 秒後引爆" % [demo.left, demo._live[0].fuse if demo._live.size() else 0.0])
	_full()
	var c := Vector2(demo._live[0].at.x, demo._live[0].at.z)
	_stand(c + (c - Vector2(u.pos.x, u.pos.z)).normalized() * (Demolition.DANGER + 2.0))
	await seconds(Demolition.FUSE)
	bt.mission.refresh(bt.combat.units, bt.ai)
	say(not u.alive and ob.left == had - 1, "引爆後目標炸毀，作戰目標跟著減少", "%s 剩 %d → %d" % [ob.name, had, ob.left])
	var hurt := 0
	for k in me.parts:
		hurt += int((me.parts[k] as Part).ratio() < 0.999)
	say(hurt == 0, "退開 15 公尺以外不會受傷", "受傷 %d 個部位" % hurt)
	var v := nearest("r667")
	await _beside(v, PI, 3.0)
	_full()
	pilot.controls.button_down.emit("charge")
	await seconds(Demolition.TIME + 0.2)
	var gaps := []
	var last := -1.0
	var heard := _ticks()
	for i in int(Demolition.FUSE * 30.0):
		await wait(1)
		if _ticks() != heard:
			heard = _ticks()
			if last >= 0.0:
				gaps.append((i - last) / 30.0)
			last = i
	say(gaps.size() >= 13 and gaps.min() > 0.44 and gaps.max() < 0.56, "倒數的滴答從頭到尾同一個拍子，不加速", "%d 拍，間隔 %.2f～%.2f 秒" % [gaps.size() + 1, gaps.min(), gaps.max()])
	await seconds(0.3)
	var worst := 1.0
	for k in me.parts:
		worst = minf(worst, (me.parts[k] as Part).ratio())
	say(not v.alive and me.alive and me.hull().ratio() < 0.9 and me.hull().ratio() > 0.3, "站在旁邊不走會重傷，但不會直接被炸死", "車體剩 %d%%、最慘的部位剩 %d%%" % [roundi(me.hull().ratio() * 100.0), roundi(worst * 100.0)])
	var g: Array = bt.combat.stats.guns.get(Demolition.NAME, [0, 0, 0, 0.0, 0])
	say(g[0] == 2 and g[1] == 2 and g[3] > 1000.0, "數據報告記到兩份炸藥、炸毀兩座", str(g))
	say(not pilot.stocked(), "用掉炸藥就算「有缺」，空投彈藥箱領得到", "")
	# 炸藥貼好以後，關鍵機構先被打掉（失去戰力但還站著）：引爆時照樣整座垮
	var f := nearest("fcp")
	await _beside(f, PI, 3.0)
	pilot.controls.button_down.emit("charge")
	await seconds(Demolition.TIME + 0.2)
	bt.combat.break_part(f.parts.comp, Vector3.UP)
	var stood := not f.alive and Bunkers.stands(f)
	_stand(Vector2(f.pos.x, f.pos.z) + Vector2(sin(f.yaw), cos(f.yaw)) * -40.0)
	await seconds(Demolition.FUSE)
	say(stood and not Bunkers.stands(f), "貼好炸藥後才失去戰力的建築，引爆時照樣整座垮掉", "引爆前%s、引爆後%s" % ["站著" if stood else "已經垮了", "還站著" if Bunkers.stands(f) else "垮了"])
	demo.left = 0
	var w := nearest("h669")
	await _beside(w, PI, 3.0)
	pilot.controls.button_down.emit("charge")
	await wait(3)
	say(demo.target() == w and not demo.working, "炸藥用完：按了不會動", "")
	pilot.resupply(1.0)
	say(demo.left == Demolition.ROOM, "補給補滿炸藥", "%d 份" % demo.left)
