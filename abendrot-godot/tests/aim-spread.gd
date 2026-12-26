extends "res://tests/battle_case.gd"
# 鎖定模式的散布（主人 2026-12-25：鎖定模式的散布調整得合理一點）：
# 一、準圈說的是真的：對停著和移動的目標各打很多發，每一發的方向偏差都在準圈裡，而且會用到圈的大部分（不是圈畫很大、其實很準）；
# 二、目標橫著跑比停著難打，停著的目標完全沒有前置量誤差；「火控計算機」（天賦 f5）會讓移動目標變好打；
# 三、換鎖定目標時準圈撐大，約兩秒縮回來。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。

const FAR := 40.0

func cases() -> void:
	bt._ended = true
	var a := nearest("kw")
	var b := nearest("ir")
	for u: Unit in bt.combat.units.duplicate():
		bt.combat.units.erase(u)
	for u: Unit in [a, b]:
		u.set_process(false)
	var pilot: PlayerControl = bt.pilot
	var old: Array = Progress.talents.duplicate()
	Progress.talents = []
	for gun: String in ["can", "gat"]:
		var name_ := "主砲" if gun == "can" else "機砲"
		var still: Array = await _sample(a, gun, 0.0)
		var run: Array = await _sample(a, gun, 8.0)
		Progress.talents = ["f5"]
		var aided: Array = await _sample(a, gun, 8.0)
		Progress.talents = []
		for r: Array in [["停著", still], ["橫著跑", run], ["橫著跑、有火控計算機", aided]]:
			var s: Array = r[1]
			say(s[1] <= 1.02 and s[1] >= 0.6, "準圈和實際散布一致：%s打%s的目標" % [name_, r[0]], "圈 %.2f 公尺，%d 發裡偏最多的到圈的 %d%%" % [s[0], s[2], roundi(s[1] * 100.0)])
		say(run[0] > still[0] * 1.25 and aided[0] < run[0] * 0.9 and aided[0] > still[0], "%s打移動目標比較不準，火控計算機有幫助" % name_, "停著 %.2f、橫著跑 %.2f、有火控計算機 %.2f 公尺" % [still[0], run[0], aided[0]])
	Progress.talents = old
	# 換目標
	_put(a, 0.0, 0.0)
	_put(b, 0.0, 0.0)
	pilot.targeting.foe = a
	await seconds(4.0)
	var before := pilot.bloom
	pilot.targeting.foe = b
	await wait(2)
	var just := pilot.bloom
	await seconds(2.0)
	say(before < 1.1 and just > 2.0 and pilot.bloom < 1.15, "換鎖定目標要重新標定", "換之前 %.2f 倍、剛換 %.2f 倍、兩秒後 %.2f 倍" % [before, just, pilot.bloom])

## 放在正前方 FAR 公尺，橫向偏 side 公尺，橫著走 speed
func _put(u: Unit, side: float, speed: float) -> void:
	var me: Unit = bt.player
	var o: float = bt.rig.orbit
	u.place(me.pos.x + sin(o) * FAR + cos(o) * side, me.pos.z + cos(o) * FAR - sin(o) * side, o)
	u.vel = Vector3(cos(o), 0, -sin(o)) * speed
	u.climb = 0.0

## 站穩、鎖定 u，不真的打，只看每一發的方向和瞄準點差多少（換算成瞄準點上的公尺）。回傳［準圈半徑, 偏最多的是圈的幾成, 發數］
func _sample(u: Unit, gun: String, speed: float) -> Array:
	var pilot: PlayerControl = bt.pilot
	var me: Unit = bt.player
	var use: PlayerControl.Slot = null
	for s in pilot.slots:
		if s.kind == gun:
			use = s
	for i in 90:                           # 縮圈縮到底；目標固定在同一個位置，只有速度算進前置量
		_put(u, 0.0, speed)
		pilot.targeting.foe = u
		pilot.targeting.part_key = "hull"
		pilot.targeting._manual = true      # 不讓它自動改瞄射口：這裡要的是固定瞄車體
		await process_frame
	var part := u.hull()
	var aim: Vector3 = pilot._lead(part, use)
	var from := use.muzzle.global_position
	var dist := from.distance_to(aim)
	pilot.bloom = 1.0
	var ring := sqrt(3.0) * pilot._spread(use, aim) * dist
	var centre := Arsenal.launch(from, aim, 62.0)
	var worst := 0.0
	var n := 400
	for i in n:
		bt.shots.fire(me, from, aim, pilot._spread(use, aim), 62.0, 0.0, 0.0, false, 0.0, 0.01, 3.0, false, false)
		var d: Vector3 = bt.shots._shots.back().d
		worst = maxf(worst, (d - centre * d.dot(centre)).length() * dist)
	bt.shots._shots.clear()
	return [ring, worst / ring, n]
