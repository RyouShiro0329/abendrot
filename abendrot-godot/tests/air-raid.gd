extends "res://tests/battle_case.gd"
# 機場空襲派什麼飛機、從哪裡開火（主人 2026-12-27：除了俯衝轟炸和直升機都沒看過別的；渡鴉的機砲在兩邊機翼，火光卻從機身正下方出來）。--part=名稱 只跑一段：
#   deck    洗牌：一輪每種編隊各一次、不連續兩次同一種、四種飛機都輪得到；機庫受損時派誰
#   muzzle  全部單位的砲口都在砲管前端，多管的每一根都有自己的砲口（量模型的頂點）
#   range   大黃蜂保持距離、用機砲和火箭打，不衝過頭上；鬼臉天蛾照樣低空衝過來投彈（主人 2026-12-29）
#   fight   編隊真的打（前兩種）：每一架都有攻擊，渡鴉從兩邊莢艙輪流開火、打掉一具就只剩另一具
#   fight2  同上，打剩下的編隊；再打掉引擎、感測吊艙會墜落。四種一起跑要四分鐘，機器忙的時候會超過時限，所以分成兩場
#   home    待太久會飛回機場、離座機兩百公尺外才消失、備機補回去；地圖上固定巡邏的渡鴉與鬼臉天蛾靠近就會打
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/air-raid.gd -- --norotate --battle --seed=3 --nocine --at=-400,-100 --grace=0 --calm

const DT := 1.0 / 30.0

var told := []
var ev: BattleEvents

func cases() -> void:
	bt._ended = true
	ev = bt.events
	ev._deck._left = INF
	ev._raid = INF
	bt.combat.announced.connect(func(t: String): told.append(t))
	await seconds(1.0)
	for c: String in ["deck", "muzzle", "range", "fight", "fight2", "home"]:
		if not DevArgs.has("part") or c in DevArgs.text("part").split(","):
			await call("part_" + c)

var hurt := 0.0                  # 座機這段時間總共挨了多少傷害

## 過 sec 秒，座機不會被打死；每幀呼叫 look
func _pass(sec: float, look := Callable()) -> void:
	for i in roundi(sec / DT):
		for k in bt.player.parts:
			var p: Part = bt.player.parts[k]
			hurt += maxf(0.0, p.max_hp - p.hp)
			p.hp = p.max_hp
		await process_frame
		if look.is_valid():
			look.call()

func _clear() -> void:
	if ev.raid.squad:
		for u: Unit in ev.raid.squad.members.duplicate():
			bt.combat.units.erase(u)
			bt.combat.wrecks.erase(u)
			bt.ai.leave(u)
			if is_instance_valid(u):
				u.queue_free()
	bt.shots._shots.clear()
	await wait(2)

# ---- 洗牌 ----

func part_deck() -> void:
	var all := true
	var twice := 0
	var wait_most := 0
	for i in 60:
		var r := AirRaid.new()
		var got := []
		for k in 12:
			got.append(r.pick(AirRaid.PAIRS))
		for a in range(0, 12, 4):
			var seen := {}
			for x: Array in got.slice(a, a + 4):
				seen[x] = true
			all = all and seen.size() == 4
		for k in range(1, 12):
			twice += int(got[k] == got[k - 1])
		for f: String in AirRaid.NAMES:                   # 每一種飛機最多隔幾批才輪到
			var gap := 0
			for x: Array in got:
				gap = 0 if x.has(f) else gap + 1
				wait_most = maxi(wait_most, gap)
	say(all and twice == 0, "四種編隊一輪各一次，不會連續兩次同一種", "試了 60 場、每場 12 批")
	say(wait_most <= 4, "四種飛機都輪得到", "同一種最多連續 %d 批沒出現" % wait_most)
	say(AirRaid.PAIRS.all(func(x: Array) -> bool: return x.size() == 2 and x[0] != x[1]), "每一批都是兩架不同的", "")
	say(AirRaid.SINGLES.all(func(x: Array) -> bool: return x.size() == 1 and x[0] != "hornisse") and AirRaid.LOW.all(func(x: Array) -> bool: return not x.has("geier")), "單機出擊沒有大黃蜂、低空空襲沒有轟炸機", "")
	# 照機庫的狀態：好好的派兩架；彈藥吊掛區沒了、或備機只剩一架，就只派一架而且不是大黃蜂；天車沒了耐久 75%；沒電不派
	bt.ai.grace = 0.0
	var gens: Array = bt.combat.units.filter(func(u: Unit) -> bool: return bt.ai.brain(u) != null and bt.ai.brain(u).squad.name == "機場設施" and u.parts.has("gen"))
	var rows := [["好好的", "", 4, 2, 1.0], ["彈藥吊掛區沒了", "ammo", 4, 1, 1.0], ["備機剩一架", "", 1, 1, 1.0], ["維修天車沒了", "crane", 4, 2, 0.75], ["沒有備機", "", 0, 0, 1.0], ["沒有電", "gen", 4, 0, 1.0]]
	var bad := []
	for r: Array in rows:
		for n in 6:
			for u: Unit in gens:
				if r[1] != "": (u.parts[r[1]] as Part).alive = false
			ev._air_stock = r[2]
			ev._fab_timer = -1e9
			ev._raid = 0.0
			ev.raid.squad = null
			told.clear()
			ev._raid_step()
			var crew: Array = ev.raid.squad.members if ev.raid.squad else []
			if crew.size() != r[3]: bad.append("%s：派了 %d 架" % [r[0], crew.size()])
			if crew.size() == 1 and (crew[0] as Unit).kind == "v": bad.append("%s：派了大黃蜂" % r[0])
			for u: Unit in crew:
				if absf(u.hull().hp / u.hull().max_hp - float(r[4])) > 0.02: bad.append("%s：耐久 %.2f" % [r[0], u.hull().hp / u.hull().max_hp])
				if not (told.size() == 1 and "空襲機隊來襲" in told[0] and AirRaid.NAMES[u.scene_file_path.get_file().get_basename()] in told[0]): bad.append("%s：訊息 %s" % [r[0], str(told)])
			if crew.size() > 0 and ev._air_stock != int(r[2]) - crew.size(): bad.append("%s：備機剩 %d" % [r[0], ev._air_stock])
			await _clear()
			for u: Unit in gens:
				for k: String in ["ammo", "crane", "gen"]:
					if u.parts.has(k): (u.parts[k] as Part).alive = true
	ev._raid = INF
	say(bad.is_empty(), "機庫壞了哪裡，派出來的就跟著變", "%d 種狀況各 6 次%s" % [rows.size(), "" if bad.is_empty() else "；" + "；".join(bad.slice(0, 5))])

# ---- 砲口 ----

## 這個單位開火會用到的砲口：[砲口節點, …]
func _muzzles(u: Unit) -> Array:
	var out := []
	var b: EnemyAI.Brain = bt.ai.brain(u)
	if not b.barrels.is_empty():
		out.append_array(b.barrels)
	elif u.data.get("muzP") is Dictionary and str(b.spec.get("mode", "")) == "dive":
		out.append_array(bt.ai.air._pods(u))
	elif b.muzzle:
		out.append(b.muzzle)
	if b.muzzle_h:
		out.append(b.muzzle_h)
	return out

func part_muzzle() -> void:
	var bad := []
	var n := 0
	var many := {}
	var squad: Squad = bt.ai.new_squad("量砲口", {"raid": true})
	var at: Vector3 = bt.player.pos + Vector3(0, 0, 60)
	for e: Dictionary in UnitCatalog.all():
		var file := str(e.file)
		if not (file.begins_with("mob_") or file.begins_with("emp_") or AirRaid.NAMES.has(file) or file in ["panzerlok", "geschuetzwagen", "flakwagen"]):
			continue                       # 等級一戰區用得到的
		var u: Unit = bt.spawn(file, at.x, at.z, 0.0)
		TrainGuns.fit(u)
		bt.ai.join(u, squad)
		await wait(1)
		var mode := str(bt.ai.brain(u).spec.get("mode", ""))
		if mode in ["obs", "", "flame"] and file != "hornisse":      # 不開火的，與噴火器（火是往前噴的一整片）
			bt.ai.leave(u)
			u.queue_free()
			continue
		var tips := PackedVector3Array()
		for k: String in u.parts:
			for m: MeshInstance3D in (u.parts[k] as Part).meshes:
				for v: Vector3 in m.mesh.get_faces():
					tips.append(m.global_transform * v)
		var used := _muzzles(u)
		n += used.size()
		var apart := INF
		for i in used.size():
			var p: Vector3 = (used[i] as Node3D).global_position
			var best := INF
			for v in tips:
				best = minf(best, p.distance_squared_to(v))
			if sqrt(best) > 0.26: bad.append("%s 的第 %d 個砲口離模型 %.2f 公尺" % [u.data.name, i + 1, sqrt(best)])
			for j in i:
				apart = minf(apart, p.distance_to((used[j] as Node3D).global_position))
		if used.size() > 1:
			many[file] = "%d 管" % used.size()
			if apart < 0.05: bad.append("%s 的兩個砲口疊在一起" % u.data.name)
		bt.ai.leave(u)
		u.queue_free()
	say(bad.is_empty() and n >= 30, "砲口都在砲管上，不是在兩管中間或機身底下", "%d 個砲口%s" % [n, "" if bad.is_empty() else "；" + "；".join(bad)])
	say(many.get("mob_rb") == "2 管" and many.get("emp_fv38") == "4 管" and many.get("emp_tbmg") == "2 管" and many.get("emp_nw41") == "6 管", "多管的每一根都有自己的砲口", str(many))
	await _book()

## 百科的開火示範：和實戰用同一組砲口
func _book() -> void:
	var stage := BookStage.new()
	var demo := BookDemo.new()
	stage.size = Vector2(640, 480)
	root.add_child(stage)
	stage.add_child(demo)
	demo.stage = stage
	await wait(2)
	var bad := []
	for file: String in ["mob_rb", "mob_th", "geier", "hornisse", "emp_fv38", "emp_nw41"]:
		var u := UnitCatalog.make(file)
		stage.show_unit(u)
		demo.attach(u)
		await wait(2)
		var ws: Array = demo.guns.weapons
		var want := {"mob_rb": ["burst", 2], "mob_th": ["burst", 1], "geier": ["bomb", 2], "hornisse": ["burst", 2], "emp_fv38": ["burst", 4], "emp_nw41": ["salvo", 6]}
		if ws.is_empty() or [ws[0].kind, ws[0].muzzles.size()] != want[file]: bad.append("%s：%s" % [file, str(ws.map(func(w) -> Array: return [w.kind, w.muzzles.size()]))])
		if file == "mob_rb":
			for m: Node3D in ws[0].muzzles:
				if absf(u.to_local(m.global_position).x) < 2.0: bad.append("渡鴉在百科從機身底下開火")
	say(bad.is_empty(), "百科示範的砲口和實戰一樣", "；".join(bad))
	stage.queue_free()

# ---- 離座機多遠 ----

## 一架和座機打 SPAN 秒（先給它 12 秒飛到定位），量它離多遠、飛多高、開了什麼火。chase：座機一直朝它走過去
const SPAN := 90.0

func _watch(file: String, chase: bool) -> Dictionary:
	var me: Unit = bt.player
	ev.raid.send([file], ev.theater.where("機場設施"), 120.0)
	var u: Unit = ev.raid.squad.members[0]
	var id := BattleStats.name_of(u)
	await _pass(12.0)
	bt.combat.stats.taken.erase(id)
	var out := {"near": INF, "far": 0.0, "low": INF, "band": 0.0, "over": 0, "shots": [], "rockets": [], "bombs": 0, "stuck": 0, "off": 0.0}      # shots、rockets：第幾幀射的
	var known := {}
	var inside := [false]
	var was := [u.pos, 0]
	bt.dev_walk = 5.4 if chase else 0.0          # 座機平常走路的速度
	await _pass(SPAN, func() -> void:
		var to := me.pos - u.pos
		var d := Vector2(to.x, to.z).length()
		bt.rig.orbit = atan2(-to.x, -to.z)
		out.near = minf(out.near, d)
		out.far = maxf(out.far, d)
		out.low = minf(out.low, u.fly_height)
		out.band += DT / SPAN if d >= 30.0 and d <= 45.0 else 0.0
		out.off = maxf(out.off, absf(angle_difference(u.yaw, atan2(to.x, to.z))))
		if d < 10.0 and not inside[0]: out.over += 1
		inside[0] = d < 10.0 or inside[0] and d < 20.0
		was[1] += 1
		if was[1] % 30 == 0:
			if u.pos.distance_to(was[0]) < 2.0: out.stuck += 1
			was[0] = u.pos
		for r: Object in bt.rockets._shells:
			if r.by == u and not known.has(r):
				known[r] = true
				if r.bomb > 0.0: out.bombs += 1
				else: out.rockets.append(was[1])
		for s: Object in bt.shots._shots:
			if s.by == u and not known.has(s):
				known[s] = true
				out.shots.append(was[1]))
	bt.dev_walk = 0.0
	out.hurt = float(bt.combat.stats.taken.get(id, [0, 0.0])[1])
	await _clear()
	return out

## 火箭鎖定（齊射前 2.5 秒）到這一輪射完之間，機砲打了幾發。shots、rockets：第幾幀射的
func _mixed(shots: Array, rockets: Array) -> int:
	return shots.filter(func(f: int) -> bool: return rockets.any(func(r: int) -> bool: return f < r and f > r - 75)).size()

func part_range() -> void:
	for chase: bool in [false, true]:
		var w := await _watch("hornisse", chase)
		var how := "座機一直朝它走過去" if chase else "座機站著不動"
		say(w.near >= 27.0 and w.far <= 55.0 and w.band >= 0.8 and w.over == 0, "大黃蜂保持距離，不衝過頭上（%s）" % how, "水平距離 %.0f～%.0f 公尺，%.0f%% 的時間在 30～45 公尺；衝過頭上 %d 次" % [w.near, w.far, 100.0 * w.band, w.over])
		say(w.low >= 14.0 and w.stuck == 0 and w.off < 0.5, "大黃蜂不壓低、不停在原地、機頭朝著座機（%s）" % how, "最低離地 %.1f 公尺、停住 %d 秒、機頭最多偏 %.2f" % [w.low, w.stuck, w.off])
		var mixed := _mixed(w.shots, w.rockets)
		say(w.shots.size() >= 45 and w.rockets.size() >= 24 and mixed == 0 and w.hurt > 0.0, "大黃蜂的機砲和火箭輪流打（%s）" % how, "%.0f 秒內機砲 %d 發、火箭 %d 發，火箭鎖定與齊射時機砲打了 %d 發；造成 %.0f 傷害" % [SPAN, w.shots.size(), w.rockets.size(), mixed, w.hurt])
	var t := await _watch("mob_th", false)
	say(t.over >= 2 and t.bombs >= 4 and t.shots.size() >= 60 and t.low < 14.0, "鬼臉天蛾照樣低空衝過頭上投彈", "%.0f 秒內衝過 %d 次、投彈 %d 枚、機槍 %d 發，最低離地 %.1f 公尺" % [SPAN, t.over, t.bombs, t.shots.size(), t.low])

# ---- 真的打 ----

func part_fight() -> void:
	await _fight(AirRaid.PAIRS.slice(0, 2))

func part_fight2() -> void:
	await _fight(AirRaid.PAIRS.slice(2))
	await _shoot_down()

func _fight(crews: Array) -> void:
	Supply.frozen = true
	for crew: Array in crews:
		ev.raid.send(crew, ev.theater.where("機場設施"), 200.0)
		var did := {}
		var from := {}
		var last := {}
		var known := {}
		var look := func() -> void:
			for s: Object in bt.shots._shots:
				if known.has(s) or s.by == null or not is_instance_valid(s.by): continue
				known[s] = true
				did[s.by] = int(did.get(s.by, 0)) + 1
				if str(s.by.data.get("mid", "")) == "rb":       # 這一發從左右哪邊、離機身中線多遠出來
					var o: Vector3 = s.p - s.d * s.speed * s.t - s.by.pos
					var x := o.x * cos(s.by.yaw) - o.z * sin(s.by.yaw)
					from[signf(x)] = absf(x)
			for r: Object in bt.rockets._shells:
				if not known.has(r) and r.by != null and is_instance_valid(r.by):
					known[r] = true
					last[r.by] = int(last.get(r.by, 0)) + 1
		hurt = 0.0
		await _pass(75.0, look)
		var text := []
		var ok := true
		for u: Unit in ev.raid.squad.members:
			var id := u.scene_file_path.get_file().get_basename()
			var shots := int(did.get(u, 0))
			var drops := int(last.get(u, 0))
			text.append("%s 射擊 %d 發、炸彈火箭 %d 枚" % [AirRaid.NAMES[id], shots, drops])
			ok = ok and {"geier": drops >= 2, "hornisse": shots >= 20 and drops >= 6, "mob_rb": shots >= 4, "mob_th": shots >= 20 and drops >= 2}[id]
		say(ok, "%s：每一架都有攻擊" % AirRaid.names(crew), "75 秒內　" + "；".join(text) + "；站著不動挨了 %.0f" % hurt)
		if crew.has("mob_rb"):
			say(from.has(1.0) and from.has(-1.0) and float(from[1.0]) > 2.0 and float(from[-1.0]) > 2.0, "渡鴉從兩邊機翼的莢艙輪流開火", "離機身中線 左 %.1f、右 %.1f 公尺" % [from.get(1.0, 0.0), from.get(-1.0, 0.0)])
			var u: Unit = ev.raid.squad.members.filter(func(x: Unit) -> bool: return str(x.data.get("mid", "")) == "rb")[0]
			bt.combat.break_part(u.parts["gunL"], Vector3.UP)
			from.clear()
			await _pass(50.0, look)
			say(u.alive and u.mobile and from.has(-1.0) and not from.has(1.0), "打掉左邊莢艙，只剩右邊開火，飛機還在", str(from))
			bt.combat.break_part(u.parts["wingR"], Vector3.UP)
			await _pass(10.0)
			say(not u.alive and u.has_meta("crashed") and not (u.parts["gunR"] as Part).alive, "打掉右翼，右邊莢艙跟著掉，飛機墜落", "")
		await _clear()

## 新的弱點
func _shoot_down() -> void:
	for q: Array in [["mob_th", "eng", false], ["mob_tv", "eye", false], ["mob_th", "gun", true]]:
		ev.raid.send([q[0]], ev.theater.where("機場設施"), 90.0)
		var u: Unit = ev.raid.squad.members[0]
		await _pass(2.0)
		bt.combat.break_part(u.parts[q[1]], Vector3.UP)
		await _pass(9.0)
		say(u.alive == q[2], "%s 的「%s」打掉：%s" % [u.data.name, u.parts[q[1]].label, "還能飛，剩下炸彈" if q[2] else "墜落"], "")
		await _clear()

# ---- 返航與巡邏 ----

func part_home() -> void:
	var bad := []
	for file: String in AirRaid.NAMES:
		ev.raid.send([file], ev.theater.where("機場設施"), 150.0)
		var u: Unit = ev.raid.squad.members[0]
		await _pass(6.0)
		bt.ai.brain(u).mem.stay = AirRaid.STAY
		var stock := 1
		ev._air_stock = stock
		ev._fab_timer = -1e9
		var t := 0.0
		var far := 0.0
		while is_instance_valid(u) and bt.combat.units.has(u) and t < 60.0:
			far = u.pos.distance_to(bt.player.pos)
			await _pass(0.5)
			t += 0.5
		if t >= 60.0 or far < 195.0 or ev._air_stock != stock + 1 or ev.raid.alive():
			bad.append("%s：%.0f 秒、離座機 %.0f 公尺、備機 %d" % [file, t, far, ev._air_stock])
		await _clear()
	say(bad.is_empty(), "待太久就飛回機場，離座機兩百公尺外才收進機庫，備機加一", "；".join(bad))
	# 地圖上固定巡邏的（各有七成機率出現，開場用 --allopt 全部叫出來）
	for q: Array in [["機場渡鴉", "mob_rb"], ["核心鬼臉天蛾", "mob_th"]]:
		var squad: Squad = null
		for s: Squad in bt.ai.squads:
			if s.name == q[0]: squad = s
		if squad == null or squad.members.is_empty():
			say(false, "地圖上有" + q[0], "")
			continue
		var u: Unit = squad.members[0]
		var home: Vector3 = bt.player.pos
		bt.player.place(u.pos.x + 60.0, u.pos.z, 0.0)
		var hit := {}
		await _pass(60.0, func() -> void:
			for s: Object in bt.shots._shots:
				if s.by == u: hit[s] = true)
		say(squad.fighting and hit.size() >= 4, "地圖上的%s：靠近就會發現並攻擊" % q[0], "60 秒內 %d 發" % hit.size())
		bt.player.place(home.x, home.z, 0.0)
