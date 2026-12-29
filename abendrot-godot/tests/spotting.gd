extends "res://tests/battle_case.gd"
# 通報分兩種（主人 2026-12-29：「分普通通報跟彈著觀測通報」、「列車砲也吃普通通報」，scripts/battle/ai/spotting.gd）：
# tell：任何敵人發現座機就是普通通報；前沿觀測所、觀測機看得到才算彈著觀測，另外發一段電報、只報一次；打掉之後變回普通通報，砲擊不會停。
# gap：普通通報時每一種砲都隔比較久才打。half：普通通報時站著不動，每一發的平均傷害大約剩一半。
# 打得準不準的實彈落點在 tests/shell-spread.gd，列車砲在 tests/rail-gun.gd。
# 用法：…-s tests/spotting.gd -- --norotate --battle --seed=3 --nocine --at=-330,60 --grace=0 --calm --part=tell｜gap｜gap2｜half

const GUNS := {"emp_gw34": 150.0, "emp_tbmo": 45.0, "mob_fm": 130.0, "emp_nw41": 200.0, "mob_tk": 150.0, "emp_m272": 200.0}

var said: Array[String] = []

func cases() -> void:
	bt._ended = true
	bt.events._raid = INF
	bt.events._deck._left = INF
	Supply.frozen = true
	bt.combat.announced.connect(func(t: String) -> void: said.append(t))
	var all: Array = bt.combat.units.duplicate()
	bt.combat.units.clear()
	await seconds(0.5)
	match DevArgs.text("part"):
		"tell": await _tell(all)
		"gap", "gap2": await _gap(all)
		"half": _half()

func _heal() -> void:
	for k in bt.player.parts:
		(bt.player.parts[k] as Part).hp = (bt.player.parts[k] as Part).max_hp

func _hold(t: float) -> void:
	var at: Vector3 = bt.player.pos
	for i in roundi(t * 30.0):
		_heal()
		bt.player.pos = Vector3(at.x, bt.player.pos.y, at.z)
		await process_frame

# ───────────── 誰發的 ─────────────

func _wires(what: String) -> Array:
	return Morse.sent.filter(func(s: String) -> bool: return s.begins_with(what + " "))

func _fresh() -> void:
	bt.ai.contact.forget()
	bt.ai.contact.known = false
	bt.ai.spotting.stop()
	Morse.sent.clear()
	Morse._free_at = 0.0
	said.clear()

func _tell(all: Array) -> void:
	var ai: EnemyAI = bt.ai
	var me: Unit = bt.player
	# 一、隨便一個敵人（沒有觀測器材的反戰車砲）看到座機
	var gun: Unit = bt.spawn("emp_pak40", me.pos.x, me.pos.z + 45.0, PI)
	bt.combat.units.append(gun)
	ai.join(gun, ai.new_squad("比對", {"r": [[gun.pos.x, gun.pos.z]]}))
	_fresh()
	await _hold(3.0)
	say(ai.reported() and ai.contact.at.distance_to(me.pos) < 2.0 and not ai.spotting.on(), "一門反戰車砲看到座機：砲兵就拿到座標，但不算彈著觀測", "座標差 %.1f 公尺" % ai.contact.at.distance_to(me.pos))
	say(_wires("KR").size() == 1 and _wires("BEOB").is_empty(), "只有普通的發現電報", str(Morse.sent))
	bt.combat.units.erase(gun)
	# 二、前沿觀測所
	var posts: Array = all.filter(func(u: Unit) -> bool: return str(u.data.get("eid", "")) == "ost")
	var ost: Unit = posts[0]
	var spot := Vector3.INF
	for d: float in [60.0, 80.0, 100.0, 120.0]:
		for i in 24:
			var p := ost.pos + Vector3(sin(TAU * i / 24.0), 0, cos(TAU * i / 24.0)) * d
			p.y = Gfx.height(p.x, p.z)
			if spot == Vector3.INF and p.y > 1.0 and ai.line_of_sight((ost.parts.sch as Part).center(), p + Vector3(0, 3, 0)):
				spot = p
	me.place(spot.x, spot.z, 0.0)
	bt.combat.units.append(ost)
	_fresh()
	await _hold(8.0)
	say(ai.spotting.on() and ai.reported(), "前沿觀測所看得到座機：彈著觀測", "離 %.0f 公尺" % ost.pos.distance_to(me.pos))
	say(_wires("BEOB").size() == 1 and str(_wires("BEOB")[0]).begins_with("BEOB VB ") and said.filter(func(t: String) -> bool: return "觀測彈著" in t).size() == 1, "另外發一段觀測電報，8 秒內只報一次、只提示一次", "%s；%s" % [Morse.sent, said])
	var told: Array = said.filter(func(t: String) -> bool: return "觀測彈著" in t)
	say(told.all(func(t: String) -> bool: return MessageFilter.shows(t) and MessageFilter.warns(t)) and MessageFilter.shows("彈著觀測中"), "提示不會被訊息過濾擋掉", str(told))
	# 三、打掉觀測所：變回普通通報，座標還在
	bt.combat.break_part(ost.parts.sch, Vector3.UP)
	gun.place(me.pos.x + 30.0, me.pos.z, -PI / 2.0)
	bt.combat.units.append(gun)
	await _hold(2.0)
	say(not ai.spotting.on() and ai.reported(), "觀測鏡打掉：不再是彈著觀測，普通通報還在", "")
	bt.combat.units.clear()
	# 四、觀測機：連續看到 2.5 秒才開始
	me.place(-330.0, 60.0, 0.0)
	var plane: Unit = bt.spawn("mob_tv", me.pos.x + 60.0, me.pos.z, 0.0)
	bt.combat.units.append(plane)
	var squad := ai.new_squad("比對機", {"r": [[me.pos.x, me.pos.z]]})
	ai.join(plane, squad)
	squad.fighting = true
	_fresh()
	var t := 0.0
	while not ai.spotting.on() and t < 20.0:
		await _hold(0.1)
		t += 0.1
	await _hold(3.0)
	say(ai.spotting.on() and t >= 1.9 and _wires("BEOB").size() == 1 and str(_wires("BEOB")[0]).begins_with("BEOB FL ") and said.any(func(s: String) -> bool: return s.begins_with("彈著觀測機在頭上")), "觀測機連續看著座機才開始觀測彈著，也發一段電報", "%.1f 秒；%s；%s" % [t, Morse.sent, said])
	bt.combat.units.clear()
	await _hold(1.5)
	say(not ai.spotting.on(), "觀測機不在了就停", "")

# ───────────── 隔多久打一發 ─────────────

func _gap(all: Array) -> void:
	var ai: EnemyAI = bt.ai
	var half := DevArgs.text("part") == "gap2"
	for id: String in GUNS.keys().slice(3 if half else 0, 6 if half else 3):      # 分兩次跑
		var u: Unit = null
		for v: Unit in all:
			if v.scene_file_path.get_file().get_basename() == id:
				u = v
		var far: float = GUNS[id]
		var at := Vector3(-330, 0, 60)
		if u and str(Spec.of(u).mode) == "coast":
			at = u.pos + Vector3(sin(u.yaw), 0, cos(u.yaw)) * far
		else:
			u = bt.spawn(id, at.x, at.z + far, PI)
			ai.join(u, ai.new_squad("試射 " + id, {"r": [[at.x, at.z + far]]}))
		bt.combat.units.clear()
		bt.combat.units.append(u)
		if str(Spec.of(u).mode) == "coast":      # 海岸砲要有射擊指揮所才用得上彈著觀測（coast_battery.gd）
			bt.combat.units.append_array(all.filter(func(v: Unit) -> bool: return str(v.data.get("eid", "")) == "fcp"))
		bt.player.place(at.x, at.z, 0.0)
		var b: Object = ai.brain(u)
		var mean := {}
		for seen: bool in [true, false]:
			var got := []
			for i in 5:
				b.cooldown = 0.2
				b.reserve = 99
				b.warned = false
				ai.gunnery._volley = -1e9
				for f in 30 * 30:
					b.squad.fighting = true
					ai.contact.mark()
					b.sees = false
					b.sight_tick = 1.0               # 這門砲自己看不到
					if seen:
						ai.spotting._last = ai.now()
					else:
						ai.spotting.stop()
						if str(Spec.of(u).mode) == "coast":      # 海岸砲有指揮所時，只要有人正看著座機就算準的：這裡要的是「剛才看過、現在沒人看」
							ai.contact.time = ai.now() - 2.0
					_heal()
					await process_frame
					if b.cooldown > 4.01:             # 剛收到座標會先等 1.5～4 秒算諸元，那不是裝填
						break
				got.append(b.cooldown)
				bt.rockets._shells.clear()
			mean[seen] = got.reduce(func(a: float, x: float) -> float: return a + x, 0.0) / got.size()
		var k: float = mean[false] / maxf(mean[true], 0.01)
		say(mean[true] > 1.5 and k > 1.3 and k < 1.7, "%s 普通通報時隔比較久" % Spec.of(u).n, "彈著觀測 %.1f 秒、普通通報 %.1f 秒（%.2f 倍）" % [mean[true], mean[false], k])

# ───────────── 準不準 ─────────────

## 用每一種砲自己的散布，加上普通通報的座標誤差，算站著不動平均一發受多少傷
func _half() -> void:
	seed(5)
	var me: Unit = bt.player
	for g: Array in [["emp_sfh", "重榴彈砲"], ["emp_m272", ""], ["mob_ms", ""], ["emp_gw34", ""], ["emp_tbmo", ""], ["mob_fm", ""], ["emp_nw41", ""], ["mob_tk", ""]]:
		var u: Unit = bt.spawn(g[0], me.pos.x, me.pos.z + 300.0, 0.0)
		var s := Spec.of(u)
		u.queue_free()
		var mode := "rail" if g[0] == "mob_ms" else str(s.mode)
		var he: Array = [Theater.BLAST, 98.0] if mode == "how" else s.he
		var sum := [0.0, 0.0]
		for i in 1500:
			var own := Vector2.from_angle(randf() * TAU) * randf() * float(s.sc) if mode == "rock" else Scatter.spread(mode, Scatter.roll(), float(s.get("sc", 1)))
			for k in 2:
				var off := own + (Spotting.error(Spotting.roll(), float(he[0])) if k == 1 else Vector2.ZERO)
				bt.combat.splash(me, me.pos + Vector3(off.x, 0, off.y), float(he[0]), float(he[1]))
				for n in me.parts:
					var p: Part = me.parts[n]
					sum[k] += maxf(0.0, p.max_hp - p.hp)
					p.hp = p.max_hp
					p.alive = true
		var part: float = sum[1] / sum[0]
		say(part > 0.38 and part < 0.62, "%s 普通通報時，每一發的平均傷害大約剩一半" % s.n, "%.0f → %.0f（%d%%），座標最多差 %.0f 公尺" % [sum[0] / 1500.0, sum[1] / 1500.0, roundi(part * 100.0), Spotting.error(Vector2.RIGHT, float(he[0])).x])
