extends "res://tests/battle_case.gd"
# 裝填快的直射砲挑部位（ai/gunnery.gd 的 _next_spot）：座機半身在樹籬後面，只挑露出來的；整台都被擋住才隨便挑，把樹籬轟開。
# 用離開場點最近的那門 PaK 43：從它的 270 度看，樹籬擋住座機一部分；225 度幾乎整台都被擋住。

func cases() -> void:
	bt._ended = true
	var me: Unit = bt.player
	var u := nearest("pak43")
	var b: Object = bt.ai.brain(u)
	var g: Object = bt.ai.gunnery
	var some := 0
	for deg: int in [0, 225, 270]:
		var a := deg_to_rad(deg)
		me.place(u.pos.x + sin(u.yaw + a) * 40.0, u.pos.z + cos(u.yaw + a) * 40.0, u.yaw + a + PI)
		u.aim_yaw = u.yaw + a
		await wait(20)
		var m: Vector3 = b.muzzle.global_position
		var open := []
		for k: String in g.SPOTS:
			if bt.ai.line_of_sight(m, me.parts[k].center()) and bt.ai.line_of_sight(m, me.parts[k].center() - Vector3(0, 0.3, 0)):
				open.append(k)
		var got := {}
		for i in 200:
			got[g._next_spot(m)] = true
		var ok: bool = got.keys().all(func(k: String) -> bool: return k in open) and got.size() == open.size() if not open.is_empty() else got.size() == g.SPOTS.size()
		some += int(open.size() > 0 and open.size() < g.SPOTS.size())
		say(ok, "%d 度：只挑露出來的部位" % deg, "露出來 %s，挑了 %s" % [open, got.keys()])
	say(some > 0, "真的有擋住一部分的情況，不是全部都看得到", "%d 個方向" % some)
	# 部位壞了就不挑
	me.place(u.pos.x + sin(u.yaw) * 40.0, u.pos.z + cos(u.yaw) * 40.0, u.yaw + PI)
	await wait(20)
	var gat: Part = me.parts.gat
	gat.alive = false
	var bad := 0
	for i in 200:
		bad += int(g._next_spot(b.muzzle.global_position) == "gat")
	gat.alive = true
	say(bad == 0, "已經打壞的部位不再挑", "200 次挑到 %d 次" % bad)
