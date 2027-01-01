extends SceneTree
## 三叉戟的三根砲與無人裝填（units/triple_gun.gd）：一根一根後座、退回、推彈；尾艙打掉後每根只剩膛裡一發；最後一根沒了才失去戰力。
## 用法：godot --headless --path . -s tests/triple-gun.gd
var bad := 0

func say(ok: bool, what: String, more := "") -> void:
	print("三聯砲 %s %s %s" % ["通過" if ok else "失敗", what, more])
	bad += 0 if ok else 1

func run(u: Unit, seconds: float) -> void:
	for i in int(seconds * 60.0):
		u.battery.step(1.0 / 60.0)

func fresh() -> Unit:
	var u := (load("res://assets/units/dreizack.scn") as PackedScene).instantiate() as Unit
	root.add_child(u)
	return u

func _initialize() -> void:
	await process_frame
	var u := fresh()
	await process_frame
	var b := u.battery
	say(b != null and b.guns.size() == 3, "三根砲都接上了")
	u.pitch = 0.0
	for i in 3:
		b.fire(i)
		run(u, 0.06)
		var z := []
		for g: TripleGun.Gun in b.guns:
			z.append(g.barrel.position.z)
		say(z[i] < -0.2 and z.min() == z[i], "第 %d 根擊發，後座最多的是它自己" % (i + 1), str(z))
		run(u, 0.34)
	say(not b.ready(0) and not b.ready(2), "剛打完還沒裝好")
	var far := [0.0, 0.0, 0.0]
	var order := []
	for f in 360:
		run(u, 1.0 / 60.0 + 0.0001)
		for i in 3:
			far[i] = maxf(far[i], b.guns[i].ram.position.z)
			if b.guns[i].loaded and not order.has(i):
				order.append(i)
	say(far.min() > 1.0, "每根砲後面的推彈鏈都推到底", str(far))
	say(order == [0, 1, 2], "照擊發的順序裝好", str(order))
	say(b.ready(0) and b.ready(1) and b.ready(2), "六秒內三根都裝好")
	run(u, 8.0)
	say(b.guns.all(func(g: TripleGun.Gun) -> bool: return g.tray_full and absf(g.barrel.position.z) < 0.001), "托盤補滿、砲身回到原位")
	u.pitch = 1.05
	b.fire(1)
	run(u, 0.05)
	say(b.guns[1].barrel.position.z > -0.12, "抬到六十度，後座縮短", "%.3f" % b.guns[1].barrel.position.z)
	run(u, 5.0)
	say(not b.ready(1), "砲管抬著不會裝填")
	u.pitch = 0.0
	run(u, 3.0)
	say(b.ready(1), "放平之後裝好")
	run(u, 6.0)
	(u.parts.feed as Part).alive = false
	for i in 3:
		b.fire(i)
	run(u, 12.0)
	say(not (b.ready(0) or b.ready(1) or b.ready(2)), "尾艙打掉，膛裡那一發打完就沒了")
	var calm := b.spread()
	(u.parts.opt as Part).alive = false
	say(is_equal_approx(b.spread(), calm * 3.0), "圓頂打掉，散布三倍")
	(u.parts.opt as Part).alive = true
	(u.parts.fcs as Part).alive = false
	say(is_equal_approx(b.spread(), calm * 2.5), "射控機匣打掉，散布兩倍半")
	u.queue_free()
	print("三聯砲檢查 %s" % ("全部通過" if bad == 0 else "有 %d 項失敗" % bad))
	quit(1 if bad else 0)
