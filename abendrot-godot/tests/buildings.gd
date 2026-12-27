extends "res://tests/battle_case.gd"
# 建築與工事毀掉以後（主人 2026-12-27：機庫壞掉的時候整個沉下去，檢查其他建築物是不是也會這樣）：
# 一、每一種固定的建築、工事打掉後留在原地：不下沉、不歪斜，而且燒黑到看得出毀了。
#     第 168 版機庫沉 2.34 公尺、歪 7 度，指揮所沉 0.86，雷達站 0.48，油庫 0.30。
# 二、機庫的牆就是牆：座機從四面走過去，停在牆面前面，不會隔著一大段空氣就被擋住，也不會穿進去。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。

const STEP := 1.0 / 30.0

func cases() -> void:
	bt._ended = true
	await _fall()
	_walls()

func _fall() -> void:
	for u: Unit in bt.combat.units.duplicate():
		bt.combat.units.erase(u)
	bt.player.place(-400.0, 330.0, 0.0)
	var line := []
	var bad := []
	for e: Dictionary in UnitCatalog.all():
		if str(e.file).begins_with("pm_") or str(e.file).begins_with("player"):
			continue
		var u: Unit = bt.spawn(str(e.file), -400.0, 400.0, 0.3)
		if not u.is_building() and u.kind != "e":
			u.queue_free()
			continue
		await wait(4)
		var root_node := u.get_node(u.data.root) as Node3D
		var y := root_node.global_position.y
		var up := root_node.global_basis.y.normalized()
		bt.combat.units.append(u)
		bt.combat.kill(u, true)
		await seconds(3.0)
		var sink := y - root_node.global_position.y
		var lean := rad_to_deg(up.angle_to(root_node.global_basis.y.normalized()))
		var burn := 0.0
		for m in u.hull().materials:
			burn = maxf(burn, float(m.get_shader_parameter("burn")))
		line.append(u.data.name)
		if absf(sink) > 0.05 or lean > 0.5 or burn < 0.6:
			bad.append("%s 沉 %.2f 公尺、歪 %.1f 度、燒黑 %.2f" % [u.data.name, sink, lean, burn])
		bt.combat.wrecks.clear()
		u.queue_free()
		await wait(1)
	say(line.size() >= 20 and bad.is_empty(), "建築與工事毀掉後留在原地、看得出燒毀", "%d 種%s" % [line.size(), "都沒有下沉、歪斜" if bad.is_empty() else "，有問題：" + "　".join(bad)])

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
