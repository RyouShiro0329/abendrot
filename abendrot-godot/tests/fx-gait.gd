extends SceneTree
# 特效與步態的快速檢查（不開畫面，約一秒）。用法：godot --headless --fixed-fps 60 --path abendrot-godot -s tests/fx-gait.gd
# run_all.sh 用 60 幀和 12 幀各跑一次：手機掉幀時步伐也不能跟不上（2026-12-25 只測 60 幀時漏掉過）
#   步態：有腿的單位用戰場上的速度走、轉彎、側移、倒退，髖到腳踝的距離都不能超過腿長（超過就是腳被拖在後面、整條腿拉長；主人 2026-12-23）
#   粒子池：還有空位時不能蓋掉活著的；曳光這種只活一幀的不能擠掉別人；塞爆時不會出錯
#   分級：口徑越大，開火、擊穿、跳彈、沒打穿的粒子越多；曲射彈的爆炸跟著爆風半徑變大

var fails := 0

func _initialize() -> void:
	_run()

func _say(ok: bool, what: String, detail := "") -> void:
	if not ok:
		fails += 1
	print("特效步態 %s　%s%s" % ["通過" if ok else "失敗", what, ("（" + detail + "）") if detail != "" else ""])

func _run() -> void:
	await process_frame
	await _gait()
	var fx := Fx.new()
	root.add_child(fx)
	await process_frame
	_pool(fx)
	_tiers(fx)
	print("特效步態檢查 全部通過" if fails == 0 else "特效步態檢查 有 %d 項失敗" % fails)
	quit()

## 每種有腿的單位：[速度、行進方向和車頭差幾弧度、每秒轉幾弧度]。敵方照預設的每秒 3 公尺，座機照全速
func _gait() -> void:
	const FOE := [[0.0, 0.0, 0.7], [1.5, 0.0, 0.6], [3.0, 0.0, 0.0], [3.0, 1.57, 0.0], [3.0, 3.14, 0.3]]
	const OWN := [[0.0, 0.0, 0.9], [3.0, 1.57, 0.0], [5.4, 0.0, 0.0], [5.4, 0.0, 1.6], [6.8, 3.14, 0.4]]
	for f: String in ["totengraeber_ausf_a", "totengraeber_ausf_b", "totengraeber_ausf_c", "totengraeber_ausf_d", "dreizack", "dirigent", "spinne", "goetterdaemmerung", "player"]:
		var worst := 0.0
		var steps := {}
		for c: Array in (OWN if f == "player" else FOE):
			var u: Unit = UnitCatalog.make(f)
			root.add_child(u)
			u.place(0, 0, 0)
			steps = {}
			for l: Leg in u._legs:
				steps[l] = 0
			for i in 200:
				var dt := root.get_process_delta_time()
				u.yaw += float(c[2]) * dt
				u.vel = Vector3(0, 0, float(c[0])).rotated(Vector3.UP, u.yaw + float(c[1]))
				u.pos += u.vel * dt
				await process_frame
				for l: Leg in u._legs:
					if l.t < 1.0:
						steps[l] += 1
					if i > 40:
						var hip: Vector3 = (u._body if u._body else u._root).global_transform * l.hip
						worst = maxf(worst, hip.distance_to(l.foot + Vector3(0, l.ank, 0)) / (l.l1 + l.l2))
			if float(c[0]) > 1.0 and steps.values().min() == 0:
				_say(false, "%s 每條腿都有跨步" % f, str(c))
			u.queue_free()
		_say(worst < 1.0, "%s 走路時腿沒有被拉長" % f, "最長 %.2f 倍腿長" % worst)

func _pool(fx: Fx) -> void:
	var p := fx.particles
	for i in 1500:
		fx.dot(Vector3.ZERO, Vector3.ZERO, 1.0, Color.WHITE, 60.0)
	for i in 120:                          # 兩秒的彈幕：每幀 40 顆只活一幀的曳光，加 5 顆活半秒的
		for j in 40:
			fx.dot(Vector3.ZERO, Vector3.ONE, 0.1, Color.WHITE, 0.0168, 2)
		for j in 5:
			fx.dot(Vector3.ZERO, Vector3.ONE, 0.1, Color.WHITE, 0.5)
		p._process(1.0 / 60.0)
	var long := 0
	for e in p._ends:
		if e > p._clock + 10.0:
			long += 1
	_say(long == 1500, "還有空位時不會蓋掉活著的粒子", "1500 顆剩 %d" % long)
	for i in 4000:
		fx.dot(Vector3.ZERO, Vector3.ONE, 0.1, Color.WHITE, 2.0)
	p._process(1.0 / 60.0)
	_say(p.alive() <= p.capacity, "塞爆時照樣能用", "%d 格活著 %d" % [p.capacity, p.alive()])
	p._clock = Particles.REBASE + 1.0
	_clear(p)
	fx.dot(Vector3.ZERO, Vector3.ZERO, 1.0, Color.WHITE, 5.0)
	p._process(1.0 / 60.0)
	_say(p._clock < 10.0 and p.alive() == 1, "時鐘往回撥之後粒子還在", "%.1f 秒、%d 顆" % [p._clock, p.alive()])

func _clear(p: Particles) -> void:
	p._ends.fill(0.0)
	p._fresh.clear()

func _tiers(fx: Fx) -> void:
	var p := fx.particles
	var at := Vector3(0, 1.5, 0)
	var acts := {
		"開火": func(t: int) -> void: Gunfire.fire(fx, at, Vector3.FORWARD, t),
		"擊穿": func(t: int) -> void: Impact.pierce(fx, at, Vector3.FORWARD, t, Color.GRAY),
		"跳彈": func(t: int) -> void: Impact.ricochet(fx, at, Vector3.FORWARD, t),
		"沒打穿（鋼板）": func(t: int) -> void: Impact.stopped(fx, at, Vector3.FORWARD, t, Color.GRAY, false),
		"沒打穿（混凝土）": func(t: int) -> void: Impact.stopped(fx, at, Vector3.FORWARD, t, Color.GRAY, true),
		"打中場景": func(t: int) -> void: Impact.scenery(fx, at, t, Color.GRAY),
		"爆風半徑": func(t: int) -> void: Impact.blast(fx, Vector3(0, 0.1, 0), [4.4, 6.0, 7.5, 11.0, 14.8][t], false)}
	for k: String in acts:
		var n := []
		for t in 5:
			var sum := 0
			for i in 20:                   # 有些粒子是看機率出現的，取平均
				_clear(p)
				(acts[k] as Callable).call(t)
				sum += p._fresh.size()
			n.append(sum / 20.0)
		_clear(p)
		var up := true
		for t in 4:
			up = up and n[t + 1] > n[t]
		_say(up, "%s：等級越高粒子越多" % k, "、".join(n.map(func(x: float) -> String: return str(roundi(x)))))
