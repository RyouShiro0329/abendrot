extends "res://tests/battle_case.gd"
# 建築與工事毀掉以後（主人 2026-12-27：機庫壞掉的時候整個沉下去，檢查其他建築物是不是也會這樣）：
# 一、每一種不會動的東西（建築、工事、火砲陣地）打掉後留在原地：不下沉、不歪斜，而且燒黑到看得出毀了。
#     碉堡、指揮所、機庫、雷達站、哨站、油庫、導彈井（fx/bunkers.gd 的 PLANS）殉爆時整座垮成瓦礫或炸開，怎麼垮由 ruins.gd 檢查；只是失去戰力的照樣站著、燒黑。
#     第 168 版機庫沉 2.34 公尺、歪 7 度，指揮所沉 0.86，雷達站 0.48，油庫 0.30。
# 二、機庫的牆就是牆：座機從四面走過去，停在牆面前面，不會隔著一大段空氣就被擋住，也不會穿進去。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。

const STEP := 1.0 / 30.0

func cases() -> void:
	bt._ended = true
	await _walls()                   # 先量牆：後面每一種建築都在同一個地點垮掉，留下的瓦礫會堆在大門口
	await _fall()

## 三種毀法同時來：彈藥殉爆、失去戰力（沒有殉爆）、先把每個部位都打掉再擊毀。量的是車體模型本身有沒有動，不是外層節點。
## 鐵道車輛順便一起量：車輪還在鐵軌上，只能歪一點點，不能車頭插進地裡（以前最多歪 10 度，10 公尺長的車廂等於插進去 0.9 公尺）
const WAYS := ["殉爆", "失去戰力", "拆光部位"]

func _fall() -> void:
	for u: Unit in bt.combat.units.duplicate():
		bt.combat.units.erase(u)
	bt.player.place(-400.0, 330.0, 0.0)
	var line := []
	var bad := []
	var rail := []
	var off := []
	var lit := []                    # 毀了還亮著的鏡片與燈
	var fell := []                   # 整座垮掉的
	var odd := []                    # 該垮沒垮、不該垮卻垮了
	for e: Dictionary in UnitCatalog.all():
		var set_: Array[Unit] = []
		for k in WAYS.size():
			set_.append(bt.spawn(str(e.file), -400.0 + 45.0 * k, 400.0, 0.3))
		var u := set_[0]
		if not u.is_static and not u.on_rails():
			for x in set_:
				x.queue_free()
			continue
		await wait(4)
		var was := []
		for x in set_:
			var m := x.hull().meshes[0] as Node3D
			was.append([m.global_position.y, m.global_basis.y.normalized()])
			bt.combat.units.append(x)
		for k in WAYS.size():
			if k == 2:
				for key: String in set_[k].parts:
					var part: Part = set_[k].parts[key]
					if part.alive and part != set_[k].hull():
						bt.combat.break_part(part, Vector3.UP, true)
			bt.combat.kill(set_[k], k == 0)
		await seconds(4.0)
		for k in WAYS.size():
			var x := set_[k]
			var m := x.hull().meshes[0] as Node3D
			var sink: float = was[k][0] - m.global_position.y
			var lean := rad_to_deg((was[k][1] as Vector3).angle_to(m.global_basis.y.normalized()))
			var burn := 0.0
			for mat in x.hull().materials:
				burn = maxf(burn, float(mat.get_shader_parameter("burn")))
			for key: String in x.parts:
				for mat in (x.parts[key] as Part).materials:
					if float(mat.get_shader_parameter("dark")) < 0.5 and not lit.has(x.data.name):
						lit.append(x.data.name)
			var what := "%s（%s）沉 %.2f 公尺、歪 %.1f 度、燒黑 %.2f" % [x.data.name, WAYS[k], sink, lean, burn]
			var down := x.has_meta("ruin")
			if down != (Bunkers.PLANS.has(str(e.file)) and (k == 0 or (k == 2 and Bunkers.blows(x)))):      # 油槽、飛彈被打掉就是殉爆，也會整個炸開
				odd.append("%s（%s）%s" % [x.data.name, WAYS[k], "垮了" if down else "沒垮"])
			elif down and k == 0:
				fell.append(x.data.name)
			if u.is_static and (absf(sink) > 0.05 or lean > 0.5 or burn < 0.3):
				bad.append(what)
			elif not u.is_static and (absf(sink) > 0.1 or lean > 3.0):
				off.append(what)
		(line if u.is_static else rail).append(u.data.name)
		bt.combat.wrecks.clear()
		for x in set_:
			x.queue_free()
		await wait(1)
	say(line.size() >= 27 and bad.is_empty(), "建築、工事、砲位毀掉後留在原地、看得出燒毀", "%d 種、三種毀法%s" % [line.size(), "都沒有下沉、歪斜" if bad.is_empty() else "，有問題：" + "　".join(bad)])
	say(fell.size() == Bunkers.PLANS.size() and odd.is_empty(), "碉堡、機庫、哨站、油庫這些殉爆才整座垮掉或炸開，只是失去戰力的還站著", "%d 種%s" % [fell.size(), "" if odd.is_empty() else "，有問題：" + "　".join(odd)])
	say(lit.is_empty(), "毀掉後感測鏡片與燈都熄了", "、".join(lit))
	say(rail.size() >= 5 and off.is_empty(), "鐵道車輛毀掉後還在鐵軌上", "%d 種%s" % [rail.size(), "都沒有插進地裡" if off.is_empty() else "，有問題：" + "　".join(off)])

## 機庫外牆（公尺，建築自己的座標）：左右 17.0（右側有彈藥庫、左側有發電機屋再往外）、前 13.1、後 11.7
func _walls() -> void:
	var u: Unit = bt.spawn("flugzeughalle", -400.0, 400.0, 0.0)
	var me: Unit = bt.player
	var line := []
	var ok := true
	for w: Array in [["大門", 6.0, -45.0, 0.0, 1.0, 13.1], ["背面", 6.0, 45.0, 0.0, -1.0, 11.7], ["發電機側", 45.0, 9.0, -1.0, 0.0, 17.0], ["彈藥庫側", -45.0, -9.0, 1.0, 0.0, 17.0]]:
		me.pos = Vector3(-400.0 + float(w[1]), 0, 400.0 + float(w[2]))
		me.pos.y = Gfx.height(me.pos.x, me.pos.z)
		me.vel = Vector3(float(w[3]), 0, float(w[4])) * 5.4
		for i in 300:
			me.pos += me.vel * STEP
			Mover.block(me, 1.5, bt.map, [u], STEP)
		var gap := (absf(me.pos.z - 400.0) if w[4] != 0.0 else absf(me.pos.x + 400.0)) - float(w[5])
		line.append("%s 停在牆外 %.1f 公尺" % [w[0], gap])
		ok = ok and gap > 0.3 and gap < 4.0
	say(ok, "機庫的牆擋得住，也沒有空氣牆", "　".join(line))
	u.queue_free()
	await wait(2)
