extends "res://tests/battle_case.gd"
# 岸砲與指揮所（主人 2026-12-29：「感覺指揮所有點沒有存在感 岸砲也是」→「好 岸砲跟指揮所都照你說的改」）：
# post：射擊指揮所搬到崖邊之後看得到大半個灘頭，也不擋在任何一門海岸砲的射線上。
# salvo：指揮所還在，射得到座機的幾門一起齊射、畫面有提示；指揮所看得到座機時打得準。
# alone：指揮所打掉：有訊息，各打各的、間隔變長、落點散開，觀測單位也幫不上忙。
# relay：指揮中樞還在，後方砲兵馬上拿到座標；全部打掉就晚 6 秒，砲彈落在座機剛才的位置；前線的迫擊砲不受影響。
# 用法：…-s tests/coast-battery.gd -- --norotate --battle --seed=3 --nocine --at=0,-430 --grace=0 --calm --allopt --part=post｜salvo｜alone｜relay

const SPOT := Vector2(-200, -840)          # 四門都射得到的灘頭

var ai: EnemyAI
var me: Unit
var said: Array[String] = []

func cases() -> void:
	bt._ended = true
	bt.events._raid = INF
	bt.events._deck._left = INF
	Supply.frozen = true
	ai = bt.ai
	me = bt.player
	var idle := RailGun.new()              # 列車砲不要插手
	idle.ai = ai
	ai.rail_gun = idle
	bt.combat.announced.connect(func(t: String) -> void: said.append(t))
	await seconds(0.5)
	match DevArgs.text("part"):
		"post": _post()
		"salvo": await _salvo()
		"alone": await _alone()
		"relay": await _relay()

func _eid(id: String) -> Array:
	return bt.combat.units.filter(func(u: Unit) -> bool: return str(u.data.get("eid", "")) == id)

func _heal() -> void:
	for k in me.parts:
		(me.parts[k] as Part).hp = (me.parts[k] as Part).max_hp

# ───────────── 指揮所的位置 ─────────────

func _post() -> void:
	var fcp: Unit = _eid("fcp")[0]
	var eye: Vector3 = (fcp.parts.rf as Part).center()
	var guns := _eid("m272")
	var seen := 0
	var all := 0
	var shut := []
	for x in range(-320, 601, 40):
		for t: float in [0.1, 0.3, 0.5, 0.7]:
			var p := Vector3(x, 0, lerpf(MapGeo.shore(x) + 8.0, MapGeo.cliff(x), t))
			p.y = Gfx.height(p.x, p.z) + 3.0
			all += 1
			seen += int(p.distance_to(fcp.pos) < float(Spotting.POSTS.fcp[0]) and ai.line_of_sight(eye, p))
			for g: Unit in guns:
				var a := Vector2(g.pos.x, g.pos.z)
				var b := Vector2(p.x, p.z)
				var f := Vector2(fcp.pos.x, fcp.pos.z)
				if ai.gunnery._in_arc(g, ai.brain(g), atan2(b.x - a.x, b.y - a.y)) and Geometry2D.get_closest_point_to_segment(f, a, b).distance_to(f) < 7.0:
					shut.append("(%.0f, %.0f)→(%.0f, %.0f)" % [a.x, a.y, b.x, b.y])
	say(seen > all * 0.6, "射擊指揮所看得到大半個灘頭", "%d 點裡看得到 %d 點（%d%%）" % [all, seen, 100 * seen / all])
	say(shut.is_empty(), "射擊指揮所沒有擋在海岸砲的射線上", "、".join(shut))

# ───────────── 齊射 ─────────────

## 打 n 發，回傳每一發 {at 幾秒打的, off 離座機多遠}
func _shots(n: int, seen: bool, most := 260.0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var known := {}
	bt.rockets._shells.clear()
	var t := 0.0
	while out.size() < n and t < most:
		_heal()
		me.pos = Vector3(SPOT.x, me.pos.y, SPOT.y)
		ai.contact.mark()
		if seen:
			ai.spotting._last = ai.now()
		await process_frame
		t += 1.0 / 30.0
		for r: Object in bt.rockets._shells:
			if known.has(r):
				continue
			known[r] = true
			var time: float = (r.v.y + sqrt(r.v.y * r.v.y + 2.0 * r.fall * maxf(0.0, r.p.y - me.pos.y))) / float(r.fall)
			out.append({"at": t, "off": Vector2(r.p.x + r.v.x * time - me.pos.x, r.p.z + r.v.z * time - me.pos.z).length()})
	bt.rockets._shells.clear()
	return out

func _groups(shots: Array[Dictionary]) -> Array:
	var out := []
	for s in shots:
		if out.is_empty() or s.at - out[-1][-1] > 2.0:
			out.append([])
		out[-1].append(s.at)
	return out

func _off(shots: Array[Dictionary]) -> float:
	return shots.reduce(func(a: float, s: Dictionary) -> float: return a + s.off, 0.0) / maxi(shots.size(), 1)

func _field(units: Array) -> void:
	bt.combat.units.clear()
	bt.combat.units.append_array(units)
	me.place(SPOT.x, SPOT.y, 0.0)

func _salvo() -> void:
	_field(_eid("m272") + _eid("fcp"))
	said.clear()
	var got := await _shots(16, false)
	var sets := _groups(got)
	var gaps := range(1, sets.size()).map(func(i: int) -> float: return sets[i][0] - sets[i - 1][0])
	say(got.size() == 16 and sets.size() == 4 and sets.all(func(g: Array) -> bool: return g.size() == 4 and g[-1] - g[0] < 2.0), "指揮所還在：四門一起齊射", "%d 發分成 %d 輪，每輪 %s 發" % [got.size(), sets.size(), sets.map(func(g: Array) -> int: return g.size())])
	say(gaps.all(func(g: float) -> bool: return g > 27.0 and g < 46.0), "兩輪之間照原本的裝填時間", "間隔 %s 秒" % [gaps.map(func(g: float) -> int: return roundi(g))])
	say(ai.spotting.directed(), "指揮所看得到座機", "離 %.0f 公尺" % (_eid("fcp")[0] as Unit).pos.distance_to(me.pos))
	var banners := said.filter(func(t: String) -> bool: return t.begins_with("瓦勒岬砲台齊射　4 門"))
	say(banners.size() == 4 and MessageFilter.shows(banners[0]) and "打得準" in banners[0], "每一輪都有橫幅，不會被訊息過濾擋掉", str(said))
	print("（平均偏離 %.1f 公尺）" % _off(got))

func _alone() -> void:
	var fcp: Array = _eid("fcp")
	_field(_eid("m272") + fcp)
	var led := await _shots(12, false)
	said.clear()
	bt.combat.break_part((fcp[0] as Unit).parts.rf, Vector3.UP)
	await seconds(1.0)
	var told := said.filter(func(t: String) -> bool: return t.begins_with("瓦勒岬砲台失去射擊指揮"))
	say(told.size() == 1 and MessageFilter.shows(told[0]), "指揮所打掉：畫面有訊息", str(told))
	said.clear()
	var got := await _shots(24, true, 400.0)                 # 就算有觀測機在看也一樣
	var sets := _groups(got)
	var span: float = got[-1].at - got[0].at
	var every := span / maxf(1.0, got.size() / 4.0 - 1.0)
	say(sets.size() > 24 / 4 * 1.6, "指揮所沒了：各打各的，不再一起", "%d 發分成 %d 次" % [got.size(), sets.size()])
	say(every > 42.0, "每一門隔比較久才打", "平均 %.0f 秒一發（有指揮所約 34 秒）" % every)
	say(_off(got) > _off(led) * 1.6, "落點散開", "平均偏離：有指揮所 %.1f、沒有 %.1f 公尺" % [_off(led), _off(got)])
	say(not said.any(func(t: String) -> bool: return "齊射" in t), "不再說齊射", str(said.slice(0, 3)))

# ───────────── 指揮中樞 ─────────────

var _path: Array[Vector3] = []             # 每一幀走到哪裡

## 一直往前走，一直被看到
func _walk(s: float) -> void:
	for i in roundi(s * 30.0):
		_heal()
		me.pos.x += 5.4 / 30.0
		me.pos.y = Gfx.height(me.pos.x, me.pos.z)
		ai.contact.mark()
		_path.append(me.pos)
		await process_frame

func _relay() -> void:
	var hq: Array = bt.combat.units.filter(func(u: Unit) -> bool: return ai.brain(u).squad.name == "指揮中樞")
	var arty: Array = bt.combat.units.filter(func(u: Unit) -> bool: return ai.brain(u).squad.name == "乙砲兵陣地")
	_field(hq + arty)
	var from := Vector3(-330, 0, 60)
	me.place(from.x, from.z, 0.0)
	await _walk(8.0)
	say(ai.reported(true) and ai.contact.where(true).distance_to(me.pos) < 1.0, "指揮中樞還在：後方砲兵馬上拿到座標", "差 %.1f 公尺" % ai.contact.where(true).distance_to(me.pos))
	said.clear()
	bt.combat.kill(hq[0], true)
	await _walk(1.0)
	say(ai.contact.relay and not said.any(func(t: String) -> bool: return "指揮中樞已經摧毀" in t), "只打掉一座：另一座還在轉報", str(said))
	for u: Unit in hq.slice(1):
		bt.combat.kill(u, true)
	await _walk(8.0)
	var told := said.filter(func(t: String) -> bool: return "指揮中樞已經摧毀" in t)
	say(told.size() == 1 and MessageFilter.shows(told[0]) and "座標晚" in told[0], "全部打掉：畫面說清楚有什麼差別", str(told))
	var old := _path[-1 - roundi(Contact.RELAY * 30.0)]
	say(ai.reported(true) and ai.contact.where(true).distance_to(old) < 2.5 and old.distance_to(me.pos) > 20.0, "後方砲兵拿到的是 6 秒前的位置", "和 6 秒前差 %.1f 公尺，離現在 %.1f 公尺" % [ai.contact.where(true).distance_to(old), ai.contact.where(true).distance_to(me.pos)])
	say(ai.contact.where().distance_to(me.pos) < 1.0, "前線的迫擊砲、火箭車不受影響", "差 %.1f 公尺" % ai.contact.where().distance_to(me.pos))
	# 剛被發現的那幾秒，後方還沒有座標；跟丟之後也會晚一點才停
	ai.contact.forget()
	ai.contact.mark()
	say(ai.reported() and not ai.reported(true), "剛被發現時，後方還不知道", "")
	await _walk(Contact.RELAY + 0.5)
	say(ai.reported(true), "過 6 秒才收到", "")
