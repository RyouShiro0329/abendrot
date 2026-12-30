extends "res://tests/battle_case.gd"
# 岸砲與指揮所（主人 2026-12-29：「感覺指揮所有點沒有存在感 岸砲也是」→「好 岸砲跟指揮所都照你說的改」）：
# post：射擊指揮所藏在四門砲正中央：灘頭打不到、登陸點看不到、不擋射線；弱點（計算機）只有繞到背後才打得到
#   （主人：「放這麼外面不會一開始就被玩家直接打掉最上面的那顆」「讓他不用真的看到就好了 改為只要他存在就有效果」）。
# salvo：指揮所還在，射得到座機的幾門一起齊射、畫面有提示；有任何敵人看著座機就打得準，沒有人看著就打在最後回報的位置。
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
		"post": await _post()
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
	var comp: Part = fcp.parts.comp
	var guns := _eid("m272")
	var shut := []
	var near := INF
	for x in range(-290, 601, 20):
		for t: float in [0.05, 0.3, 0.5, 0.7]:
			var p := Vector3(x, 0, lerpf(MapGeo.shore(x) + 8.0, MapGeo.cliff(x), t))
			p.y = Gfx.height(p.x, p.z) + 3.5
			if p.y > 12.0 + 3.5:                          # 已經爬上瓦勒岬的崖頂（高 16 公尺），不算灘頭
				continue
			for up: float in [2.0, 6.2]:               # 本體、二樓的頂板
				if ai.line_of_sight(p, fcp.pos + Vector3(0, up, 0)):
					near = minf(near, p.distance_to(fcp.pos))
			for g: Unit in guns:
				var a := Vector2(g.pos.x, g.pos.z)
				var b := Vector2(p.x, p.z)
				var f := Vector2(fcp.pos.x, fcp.pos.z)
				if ai.gunnery._in_arc(g, ai.brain(g), atan2(b.x - a.x, b.y - a.y)) and Geometry2D.get_closest_point_to_segment(f, a, b).distance_to(f) < 9.0:
					shut.append("(%.0f, %.0f)→(%.0f, %.0f)" % [a.x, a.y, b.x, b.y])
	var far := 0.0                                 # 座機最遠的直射彈飛多遠
	for k: String in Arsenal.SHELLS:
		far = maxf(far, float(Arsenal.SHELLS[k].v) * Arsenal.SHELL_LIFE)
	say(near > far, "灘頭打不到射擊指揮所", "灘頭看得到它的地方最近 %s，座機的砲彈最遠飛 %.0f 公尺" % ["%.0f 公尺" % near if near < INF else "一個都沒有", far])
	var dz: Array = bt.map.info.dz
	say(dz.all(func(d: Dictionary) -> bool: return not ai.line_of_sight(Vector3(d.p[0], Gfx.height(d.p[0], d.p[1]) + 3.5, d.p[1]), fcp.pos + Vector3(0, 6.2, 0))), "三個登陸點都看不到它", "離 %s 公尺" % [dz.map(func(d: Dictionary) -> int: return roundi(Vector2(d.p[0] - fcp.pos.x, d.p[1] - fcp.pos.z).length()))])
	say(shut.is_empty(), "射擊指揮所沒有擋在海岸砲的射線上", "、".join(shut))
	fcp.wake()
	await wait(3)
	var before := _reach(fcp)
	var after := await _crack(fcp)
	say(before[true] + before[false] == 0 and after[true] >= 24 and after[false] == 0, "計算機先有裝甲百葉擋著，轟開之後也只有從背後打得到", "百葉還在 %d 個位置打得到；轟開後背後那半圈 72 個位置 %d 個，朝海那半圈 %d 個" % [before[true] + before[false], after[true], after[false]])

## 繞著指揮所站一圈，有幾個位置打得到射擊計算機：{true＝背後（陸地那一側）, false＝朝海}
func _reach(fcp: Unit) -> Dictionary:
	var comp: Part = fcp.parts.comp
	var space := fcp.get_world_3d().direct_space_state
	var open := {true: 0, false: 0}
	for r: float in [15.0, 30.0, 60.0, 100.0]:
		for k in 36:
			var a := TAU * k / 36.0
			var p := fcp.pos + Vector3(sin(a), 0, cos(a)) * r
			p.y = Gfx.height(p.x, p.z) + 3.5
			for o: Vector2 in [Vector2(-1.4, 0), Vector2(0, 0), Vector2(1.4, 0), Vector2(0, 0.5)]:
				var q := comp.center() + Basis(Vector3.UP, fcp.yaw) * Vector3(o.x, o.y, 0)
				var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, q + (q - p).normalized() * 1.5))
				if h and (h.collider as Object).get_meta("part", null) == comp:
					open[absf(angle_difference(a, fcp.yaw + PI)) < PI * 0.5] += 1
					break
	return open

## 耐打程度照砲廓（主人 2026-12-29：「可以讓他跟砲墎一樣用打的費力要用炸的」）：機砲打不穿，主砲從背後打要先轟開百葉、再打計算機，
## 發數不能比海岸砲廓少（weak-spot.gd 量到 M272 要 5～11 發）；自動瞄準會照這個順序，瞄百葉時提醒可以貼牆爆破
func _crack(fcp: Unit) -> Dictionary:
	var guns := Arsenal.GATLINGS.values().map(func(g: Dictionary) -> float: return float(g.pen)).max() as float
	say(minf((fcp.parts.shut as Part).armor, (fcp.parts.comp as Part).armor) > guns, "機砲打不穿百葉和計算機", "機砲最多穿 %.0f，百葉 %.0f、計算機 %.0f" % [guns, (fcp.parts.shut as Part).armor, (fcp.parts.comp as Part).armor])
	ai.set_process(false)
	var back := Vector3(-sin(fcp.yaw), 0, -cos(fcp.yaw))
	me.place(fcp.pos.x + back.x * 30.0, fcp.pos.z + back.z * 30.0, atan2(-back.x, -back.z))
	me.aim_yaw = me.yaw
	var pilot: PlayerControl = bt.pilot
	pilot.targeting.pick(fcp, "hull")
	bt.combat.stats.guns.clear()
	var order: Array[String] = []
	var tips := {}
	var open := {}                                 # 百葉剛轟開、計算機還在的時候量
	var t := 0
	while fcp.in_fight() and t < 60 * 30:
		if pilot.targeting.foe == fcp and (order.is_empty() or order[-1] != pilot.targeting.part_key):
			order.append(pilot.targeting.part_key)
			tips[pilot.targeting.part_key] = bt.hud._bunker_tip()
		if open.is_empty() and not (fcp.parts.shut as Part).alive:
			await wait(3)
			open = _reach(fcp)
		for s in pilot.slots:
			if s.kind == "can" and t > 20:
				s.want = 1.0
				s.shells["ap"] = 60
		await process_frame
		t += 1
	for s in pilot.slots:
		s.want = 0.0
	await wait(5)
	bt.shots._shots.clear()
	var used: int = bt.combat.stats.guns.get("主砲", [0])[0]
	say(not fcp.in_fight() and used >= 8 and used <= 25, "主砲從背後打得掉，但不比砲廓省", "%d 秒，開 %d 發；炸藥 %.0f 秒裝好" % [t / 30, used, Demolition.TIME])
	say(order.find("shut") >= 0 and order.find("shut") < order.find("comp") and str(tips.get("shut", "")).contains("貼牆爆破"), "先瞄百葉、轟開後改瞄計算機，瞄百葉時提醒可以貼牆爆破", "%s　「%s」" % [" → ".join(order), tips.get("shut", "")])
	return open if not open.is_empty() else {true: 0, false: 0}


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
	var fcp: Unit = _eid("fcp")[0]
	say(ai.coast.exact() and not ai.line_of_sight(fcp.pos + Vector3(0, 5.5, 0), me.hull().center()), "指揮所自己看不到座機，有別的敵人看著就算得準", "離 %.0f 公尺" % fcp.pos.distance_to(me.pos))
	var banners := said.filter(func(t: String) -> bool: return t.begins_with("瓦勒岬砲台齊射　4 門"))
	say(banners.size() == 4 and MessageFilter.shows(banners[0]) and "打得準" in banners[0], "每一輪都有橫幅，不會被訊息過濾擋掉", str(said))
	print("（平均偏離 %.1f 公尺）" % _off(got))
	ai.contact.time = ai.now() - 2.0
	say(ai.reported() and not ai.coast.exact(), "跟丟之後：手上還有座標，但是打不準", "")

func _alone() -> void:
	var fcp: Array = _eid("fcp")
	_field(_eid("m272") + fcp)
	var led := await _shots(12, false)
	said.clear()
	bt.combat.break_part((fcp[0] as Unit).parts.comp, Vector3.UP)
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
