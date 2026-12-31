extends "res://tests/battle_case.gd"
# 登陸艇載上岸的友軍戰車（battle/allied_tank.gd、battle/allied_armour.gd）與預留給玩家的航道（battle/landing_fleet.gd）。
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/allied-tanks.gd -- --norotate --battle --dz=0 [--case=drive|fight|boats|lanes]
# --case=drive 上岸一路到堤腳：不撞障礙物、不碰地雷、彼此不相撞、履帶貼著沙地、涉水筒拋掉、停下來對工事開火；打得到但打不垮，不算座機的戰果
# --case=fight 挨打：敵人把它和座機一樣看待（battle/ai/prey.gd）：誰近打誰、被它打的工事會還擊、迫擊砲與飛機也會打；
#              穿深比裝甲、爆風會傷到；殘骸擋路擋砲彈；同時在岸上的有上限
# --case=boats 後續波次的登陸艇中彈，是瓦勒岬的海岸砲真的打過去的；砲台沒了就不會中彈
# --case=lanes 四位玩家的航道：別的玩家那三艘不載戰車、不會被岸砲挑中，沒人坐的由友軍補上

const TIME := 85.0               # 最慢的邱吉爾從下船到堤腳要多久
const BIG := ["r667", "c677", "h669", "tbr35", "pak40"]
const STURDY := 1e6              # 看它們怎麼開的時候，不讓敵人把它們打掉

func cases() -> void:
	bt._ended = true
	match DevArgs.text("case", "drive"):
		"drive": await _drive()
		"fight": await _fight()
		"boats": await _boats()
		"lanes": _lanes()

func _drive() -> void:
	var a: AlliedArmour = bt.armour
	var mine := a.tanks.duplicate()
	bt.landing.skip()
	var kills: int = bt.hud.kills
	var earned: int = bt.ledger.xp
	var me: Unit = bt.player
	var health := _health(me)
	var t := 0.0
	var inside := 0.0                  # 車身陷進障礙物多深
	var what := ""
	var mine_gap := INF
	var apart := INF
	var lift := 0.0                    # 履帶離沙地多遠
	var top := {}                      # 每輛最快幾公尺／秒
	var aim := 0.0                     # 開火時砲管和目標差幾度
	var fired := {}
	var trunk_bad := 0
	while t < TIME and not (t > 40.0 and a.tanks.all(func(k: AlliedTank) -> bool: return k.state == "hold") and a.tanks.reduce(func(sum: int, k: AlliedTank) -> int: return sum + k.shots, 0) >= 24):
		await process_frame
		t += 1.0 / 30.0
		bt.ai.grace = 1e9              # 這一段只看它們怎麼開、怎麼打
		bt.ambience._next_wave = 99.0
		for tank: AlliedTank in a.tanks:
			if not tank.ashore():
				continue
			bt.map.prop_info[tank._prop].hp = STURDY
			var here := Vector2(tank.position.x, tank.position.z)
			for i: int in bt.map.props_near(here.x, here.y, 2):
				var p: Dictionary = bt.map.prop_info[i]
				if bt.map.props[i] == null or p.kind == "flat" or a.soft(p) or p.has("tank") or p.has("late"):
					continue
				var deep := float(p.get("reach", p.r)) + 1.3 - Vector2(p.x, p.z).distance_to(here)
				if deep > inside:
					inside = deep
					what = "%s 撞到 %s（半徑 %.1f）" % [tank.kit, p.kind, p.r]
			for m: Array in MapGeo.mines:
				mine_gap = minf(mine_gap, Vector2(m[0], m[1]).distance_to(here))
			for o: AlliedTank in a.tanks:
				if o != tank and o.ashore():
					apart = minf(apart, o.position.distance_to(tank.position))
			if tank.travelled > 14.0:
				var front := tank.global_transform * Vector3(0, 0, 2.0)
				var back := tank.global_transform * Vector3(0, 0, -2.0)
				lift = maxf(lift, maxf(absf(front.y - Gfx.height(front.x, front.z)), absf(back.y - Gfx.height(back.x, back.z))))
			top[tank] = maxf(top.get(tank, 0.0), tank.speed)
			if tank.shots > fired.get(tank, 0):
				fired[tank] = tank.shots
				var gun: Node3D = tank._nodes.gun
				aim = maxf(aim, rad_to_deg(gun.global_basis.z.angle_to(Arsenal.launch(gun.global_position, tank.mark, AlliedTank.SHELL))))
				trunk_bad += int(tank._nodes.has("trunk") and absf(tank._tur) > 1.25)
	for f in 60:                       # 不再開火，等還在飛的砲彈落地才算中幾發
		await process_frame
		for tank: AlliedTank in a.tanks:
			tank._reload = 99.0
	var lost := mine.filter(func(k: Variant) -> bool: return not is_instance_valid(k) or not k.alive())
	var ok := mine.filter(func(k: Variant) -> bool: return is_instance_valid(k) and k.alive())
	say(lost.size() == 1 and ok.size() >= 3, "開場跟著來的戰車：除了隨船沉掉的那一輛，全部上岸", "上岸 %d 輛、隨船沉掉 %d 輛" % [ok.size(), lost.size()])
	var off: Array = ok.map(func(k: AlliedTank) -> float: return Vector2(k.goal.x - k.position.x, k.goal.z - k.position.z).length())
	say(ok.all(func(k: AlliedTank) -> bool: return k.state == "hold" or k.travelled > 60.0) and ok.filter(func(k: AlliedTank) -> bool: return k.state == "hold").size() >= ok.size() - 1, "　開到停車位置停下來", "離預定位置 %s 公尺" % str(off.map(func(d: float) -> float: return snappedf(d, 0.1))))
	var back: Array = ok.map(func(k: AlliedTank) -> float: return MapGeo.shore(k.position.x) + MapGeo.tide(k.position.x) - k.position.z)
	say(back.min() > 5.0 and back.max() < 40.0, "　停在海堤前面的堤腳，沒有往內陸開", "離卵石堤 %s 公尺" % str(back.map(func(d: float) -> int: return roundi(d))))
	say(inside < 0.4, "　一路繞過打不穿的障礙物", "最深陷進 %.2f 公尺%s" % [inside, "" if what == "" else "（%s）" % what])
	say(mine_gap > 1.6, "　不輾地雷", "最近 %.1f 公尺" % mine_gap)
	say(apart > 4.0, "　戰車彼此不相撞", "最近 %.1f 公尺" % apart)
	say(lift < 0.45, "　履帶貼著沙地，沒有懸空或陷進去", "最多差 %.2f 公尺" % lift)
	say(top.keys().all(func(k: AlliedTank) -> bool: return top[k] <= AlliedTank.DATA[k.kit].speed + 0.01), "　速度不超過該有的", "、".join(top.keys().map(func(k: AlliedTank) -> String: return "%s %.1f" % [k.kit, top[k]])))
	# 履帶（units/rolling.gd）：左右兩條平均走了多遠要和車子開過的距離一樣；停著的不再動
	var ran: Array = ok.map(func(k: AlliedTank) -> float: return (k._wheels.gears[0].far.x + k._wheels.gears[0].far.y) * 0.5 / k.travelled)
	say(ran.all(func(k: float) -> bool: return absf(k - 1.0) < 0.05), "　履帶照著開過的距離繞", "是車子走的 %s 倍" % "、".join(ran.map(func(k: float) -> String: return "%.3f" % k)))
	var parked := ok.filter(func(k: AlliedTank) -> bool: return k.state == "hold" and absf(angle_difference(k.yaw, 0.0)) < 0.001)
	var belts := parked.map(func(k: AlliedTank) -> Vector3: return k._wheels.gears[0].far)
	await wait(2)
	say(not parked.is_empty() and range(parked.size()).all(func(i: int) -> bool: return parked[i].state != "hold" or parked[i]._wheels.gears[0].far == belts[i]), "　停好的戰車履帶不動", "%d 輛" % parked.size())
	say(ok.all(func(k: AlliedTank) -> bool: return not k._nodes.has("trunk")) and trunk_bad == 0, "　上岸後把涉水筒拋掉", "")
	var shots: int = ok.reduce(func(sum: int, k: AlliedTank) -> int: return sum + k.shots, 0)
	var hits: int = ok.reduce(func(sum: int, k: AlliedTank) -> int: return sum + k.hits, 0)
	say(shots >= 6 and hits >= shots * 0.4, "對灘頭的工事開火，多數打得中", "打了 %d 發、中 %d 發" % [shots, hits])
	say(aim < 3.0, "　砲彈照著砲管指的方向出去", "最多差 %.1f 度" % aim)
	var broken := 0
	var worst := 1.0
	for u: Unit in bt.combat.units + bt.combat.wrecks:
		if u == me or u in bt.landing.navy.targets or not str(u.data.get("eid", "")) in AlliedArmour.TARGETS:
			continue
		for k: String in u.parts:
			var p: Part = u.parts[k]
			broken += int(not p.alive)
			worst = minf(worst, p.hp / p.max_hp if p.alive else 0.0)
	say(broken == 0 and worst >= AlliedArmour.FLOOR - 0.001 and worst < 1.0, "　傷害很低：打得到，但一個部位都打不壞", "壞了 %d 個，最慘的剩 %.0f%%" % [broken, worst * 100.0])
	say(bt.hud.kills == kills and bt.ledger.xp == earned and is_equal_approx(_health(me), health), "　不算座機的戰果，也沒有誤傷座機", "")

func _fight() -> void:
	bt.landing.skip()
	var a: AlliedArmour = bt.armour
	bt.ambience._next_wave = 9999.0
	var t := 0.0
	while a.tanks.filter(func(k: AlliedTank) -> bool: return k.ashore()).is_empty() and t < 30.0:
		await process_frame
		t += 1.0 / 30.0
		bt.ai.grace = 1e9
	var ready: Array = a.tanks.filter(func(k: AlliedTank) -> bool: return k.ashore())
	say(not ready.is_empty(), "戰車開上沙灘", "第 %.0f 秒" % t)
	if ready.is_empty():
		return
	var tank: AlliedTank = ready[0]
	tank.state = "hold"
	tank._path.clear()
	tank._idle = -1e9
	var hp := func() -> float: return bt.map.prop_info[tank._prop].get("hp", 0.0)
	var gun := _facing(tank)            # 擺到一門灘頭砲的正前方
	say(gun != null, "　有一門灘頭砲看得到它", str(gun.data.eid) if gun else "一門都沒有")
	if gun == null:
		return
	var b: EnemyAI.Brain = bt.ai.brain(gun)
	bt.map.prop_info[tank._prop].hp = STURDY
	var turned := false
	for f in 30 * 25:                    # 保護時間裡敵人發現不了座機：改打戰車
		await process_frame
		bt.ai.grace = 1e9
		turned = turned or b.foe == tank
		if hp.call() < STURDY:
			break
	say(turned and hp.call() < STURDY, "座機還在保護時間：灘頭的砲打戰車", "扣了 %.0f" % (STURDY - hp.call()))
	say(not b.squad.fighting, "　發現戰車不算發現座機", "")
	# 座機也在場：誰近打誰
	var was: Vector3 = bt.player.pos
	var near := [0, 0]                   # [座機比較近的位置有幾個, 其中打座機的]
	var far := [0, 0]                    # [座機比較遠的位置有幾個, 其中打戰車的]
	for k in 12:
		var ahead := k < 8
		var to := (gun.pos - tank.position).rotated(Vector3.UP, (k - 4) * 0.12) if ahead else (tank.position - gun.pos).rotated(Vector3.UP, (k - 10) * 0.2)
		bt.player.pos = tank.position + Vector3(to.x, 0, to.z).normalized() * (9.0 if ahead else 6.0)
		bt.player.pos.y = Gfx.height(bt.player.pos.x, bt.player.pos.z)
		await wait(2)
		bt.ai.grace = 0.0
		b.squad.fighting = true
		b.foe = null
		b.look = 0.0
		bt.ai.prey.choose(gun, b, 0.0)
		if not ahead:
			far[0] += 1
			far[1] += int(b.foe == tank)
		elif bt.ai.line_of_sight(b.muzzle.global_position, bt.player.hull().center()) and bt.ai.gunnery._in_arc(gun, b, atan2(bt.player.pos.x - gun.pos.x, bt.player.pos.z - gun.pos.z)):
			near[0] += 1
			near[1] += int(b.foe == null)
		bt.ai.grace = 1e9
	say(near[0] > 0 and near[1] == near[0], "　座機比較近、看得到：打座機", "%d 個位置都是" % near[0])
	say(far[1] == far[0], "　戰車比較近：打戰車，座機在旁邊也一樣", "%d 個位置都是" % far[0])
	var real: Dictionary = b.spec          # 同一門砲換成打不穿的機槍，座機在看得到的地方、離得比較遠
	b.spec = real.duplicate()
	b.spec.merge({"big": false, "pen": 7.0}, true)
	bt.player.pos = was
	for k in 10:
		var to := (tank.position - gun.pos).rotated(Vector3.UP, (k - 5) * 0.12)
		bt.player.pos = gun.pos + Vector3(to.x, 0, to.z).normalized() * (Vector2(to.x, to.z).length() + 6.0)
		bt.player.pos.y = Gfx.height(bt.player.pos.x, bt.player.pos.z)
		await wait(2)
		if absf((k - 5) * 0.12) > 0.2 and bt.ai.line_of_sight(b.muzzle.global_position, bt.player.hull().center()) and bt.ai.gunnery._in_arc(gun, b, atan2(bt.player.pos.x - gun.pos.x, bt.player.pos.z - gun.pos.z)):
			break
	bt.ai.grace = 0.0
	b.squad.fighting = true
	b.look = 0.0
	bt.ai.prey.choose(gun, b, 0.0)
	var wise := b.foe == null
	bt.ai.grace = 1e9                      # 座機打不得了：掃戰車
	b.look = 0.0
	bt.ai.prey.choose(gun, b, 0.0)
	say(wise and b.foe == tank, "　打不穿戰車的機槍：看得到座機就打座機，看不到才掃戰車", "座機離 %.0f、戰車離 %.0f 公尺" % [Vector2(bt.player.pos.x - gun.pos.x, bt.player.pos.z - gun.pos.z).length(), Vector2(tank.position.x - gun.pos.x, tank.position.z - gun.pos.z).length()])
	b.spec = real
	bt.player.pos = was
	bt.combat.units.map(func(u: Unit) -> void: if bt.ai.brain(u): bt.ai.brain(u).foe = null)
	bt.ai.set_process(false)           # 別的砲先不要來攪和
	bt.beach.set_process(false)
	bt.ambience.set_process(false)
	# 挨打不還手說不過去：射程外的，被戰車打過就打得回去
	var short: float = b.spec.rng
	var gap_now := Vector2(tank.position.x - gun.pos.x, tank.position.z - gun.pos.z).length()
	b.spec = b.spec.duplicate()
	b.spec.rng = gap_now - 5.0
	tank.quarrel = null
	b.look = 0.0
	bt.ai.prey.choose(gun, b, 0.0)
	var ignored := b.foe == null
	tank.quarrel = gun
	tank.quarrel_at = bt.ai.now()
	b.look = 0.0
	bt.ai.prey.choose(gun, b, 0.0)
	say(ignored and b.foe == tank and bt.ai.prey.reach(gun, b, b.spec.rng) > gap_now, "　射程外的不打，但會還擊正在打它的戰車", "離 %.0f 公尺" % gap_now)
	b.spec.rng = short
	# 迫擊砲靠別人報座標；飛機挑近的
	var tube: Unit = null
	for u: Unit in bt.combat.units:
		var tb: EnemyAI.Brain = bt.ai.brain(u)
		if u.alive and tb and tb.muzzle and str(tb.spec.get("mode", "")) == "mort" and Spec.in_reach(tb.spec, Vector2(u.pos.x - tank.position.x, u.pos.z - tank.position.z).length()):
			tube = u
	if tube:
		var tb: EnemyAI.Brain = bt.ai.brain(tube)
		for o: AlliedTank in a.tanks:      # 別輛的座標先作廢，才知道抽到的是不是這一輛
			o.seen_at = -1e9
		var blind: bool = bt.ai.prey._called(tube, tb) == null
		tank.seen_at = bt.ai.now()
		say(blind and bt.ai.prey._called(tube, tb) == tank, "　迫擊砲打有人報過座標的戰車，沒人看到就不打", str(tube.data.eid))
	var bird: Unit = null
	for u: Unit in bt.combat.units:
		if u.data.get("air", false):
			bird = u
	if bird:
		var home := bird.pos
		bird.pos = tank.position + Vector3(8, 0, 0)
		var low: bool = bt.ai.prey.from_air(bird) == tank
		bird.pos = bt.player.pos + Vector3(2, 0, 0)
		say(low and bt.ai.prey.from_air(bird) == null, "　飛機也是誰近打誰", "")
		bird.pos = home
	# 穿深比裝甲，和座機同一套規則
	var full := func() -> void: bt.map.prop_info[tank._prop].hp = 420.0
	var side := tank.global_basis.x
	var front := tank.global_basis.z
	var took := func(pen: float, dmg: float, n: Vector3, big: bool) -> float:
		full.call()
		a.hurt(tank, pen, dmg, n, -n, tank.center(), big)
		return 420.0 - hp.call()
	var kit := tank.kit
	tank.kit = "sherman"
	say(is_zero_approx(took.call(7.0, 1.2, side, false)), "機槍打不穿裝甲", "")
	var hole: float = took.call(96.0, 104.0, side, true)
	var dent: float = took.call(50.0, 100.0, front, true)
	say(hole > 80.0 and dent > 10.0 and dent < 35.0, "　戰防砲打穿側面；小砲打正面打不穿，只震掉一點", "%.0f、%.0f" % [hole, dent])
	# 爆風
	full.call()
	bt.combat.blast_allies(tank.position + side * 4.0, 7.1, 48.0)
	var close: float = 420.0 - hp.call()
	full.call()
	bt.combat.blast_allies(tank.position + side * 14.0, 7.1, 48.0)
	say(close > 20.0 and is_equal_approx(hp.call(), 420.0), "　迫擊砲彈在旁邊炸開會受傷，隔得遠就沒事", "扣了 %.0f" % close)
	tank.kit = kit
	full.call()
	bt.armour.set_process(false)
	tank._duck = 0.01
	tank._look_out(0.02)
	var out: Mesh = tank._nodes.tur.mesh
	var before: bool = tank._duck <= 0.0
	bt.combat.hit_prop(tank._prop, tank.center(), 9.0, false)
	say(is_equal_approx(hp.call(), 420.0), "座機的機槍誤射打不穿裝甲", "")
	say(before and not tank._crew.visible and tank._nodes.tur.mesh != out and tank._nodes.tur.get_node("Ident").mesh == tank._nodes.tur.mesh, "　一被打到，車長縮進去、艙門關上", "")
	tank._look_out(AlliedTank.DUCK.y)
	say(tank._nodes.tur.mesh == out, "　沒再挨打，過一陣子又探頭出來", "")
	bt.armour.set_process(true)
	bt.combat.hit_prop(tank._prop, tank.center(), 150.0, true)
	say(is_equal_approx(hp.call(), 270.0), "　座機的主砲打得穿，扣耐久", "剩 %.0f" % hp.call())
	var lost: int = a.lost
	var kills: int = bt.hud.kills
	var at := tank.position
	bt.combat.hit_prop(tank._prop, tank.center(), 500.0, true, false, Vector3(0, 0, -1))
	await wait(2)
	var info: Dictionary = bt.map.prop_info[tank._prop]
	say(not tank.alive() and a.lost == lost + 1 and tank in a.hulks and bt.map.props[tank._prop] == tank and not info.has("hp") and bt.hud.kills == kills, "耐久打光：炸開，殘骸留在原地", "%s" % tank.state)
	var ray: Dictionary = bt.view.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(12, 1.2, 0), at + Vector3(-12, 1.2, 0), Gfx.HIT_PROP))
	say(not ray.is_empty() and tank.rids.has(ray.rid), "　殘骸擋得住砲彈，座機可以躲在後面", "")
	say(bt.ai.prey.from_air(gun) != tank and (func() -> bool: b.foe = tank; bt.ai.prey.tidy(b); return b.foe == null).call(), "　打掉之後敵人就放手，不會一直打殘骸", "")
	bt.player.pos = at + Vector3(1.0, 0, 0)
	await wait(20)
	var gap := Vector2(bt.player.pos.x - at.x, bt.player.pos.z - at.z).length()
	say(gap > 2.4, "　也擋路，走不進去", "被推開到 %.1f 公尺" % gap)
	var most := 0
	for n in 12:                         # 後續波次一直來，岸上最多還是這麼多
		if a.room():
			var boat := LandingCraft.new()
			bt.view.world.add_child(boat)
			a.board("sherman", boat)
		most = maxi(most, a.tanks.size())
	say(most == AlliedArmour.MOST and not a.room(), "同時在岸上的戰車有上限", "%d 輛" % most)

## 兩艘船：一艘開過來的時候砲台還在，另一艘的時候已經全部打掉
func _boats() -> void:
	bt.landing.skip()
	bt.ambience.set_process(false)
	bt.ai.grace = 1e9
	var battery: Array = bt.combat.units.filter(func(u: Unit) -> bool: return str(u.data.get("eid", "")) == "m272" and u.alive)
	say(battery.size() >= 2, "瓦勒岬砲台還在", "%d 門" % battery.size())
	for gone in [false, true]:
		if gone:
			for u: Unit in battery:
				u.alive = false
		var boat := LandingCraft.new()
		var run := CraftRun.new(bt, boat, bt.player.pos.x + 60.0, 80.0)
		boat.stow()
		run.hit_at = 20.0
		var by: Unit = null
		var seen := 0.0                    # 砲彈離船最遠的時候多遠
		for f in 30 * 26:
			await process_frame
			bt.ai.grace = 1e9
			run.step(1.0 / 30.0)
			if run.incoming:
				by = run.incoming.by
				seen = maxf(seen, run.incoming.p.distance_to(boat.position))
			if run.burning or run.state == "unload":
				break
		if gone:
			say(not run.burning and by == null, "砲台全部打掉：船平安靠岸", run.state)
		else:
			say(run.burning and by in battery and seen > 100.0, "砲台還在：海岸砲真的打過來，船中彈起火", "砲彈從 %.0f 公尺外飛來，離岸 %.0f 公尺中彈" % [seen, run.gap])
		boat.queue_free()

## 把戰車擺到一門灘頭砲打得到、看得到的地方，回傳那一門
func _facing(tank: AlliedTank) -> Unit:
	for u: Unit in bt.combat.units:
		var b: EnemyAI.Brain = bt.ai.brain(u)
		if not u.alive or b == null or b.muzzle == null or not BIG.has(str(u.data.get("eid", ""))) or not Spec.armed(u, b.reserve):
			continue
		for away in range(28, 80, 6):
			for side: float in [0.0, 0.2, -0.2]:
				var way: float = b.home_yaw + side if "home_yaw" in b else u.yaw + side
				var x := u.pos.x + sin(way) * away
				var z := u.pos.z + cos(way) * away
				if z < MapGeo.shore(x) + 4.0:
					continue
				tank.position = Vector3(x, Gfx.height(x, z), z)
				bt.map.move_prop(tank._prop, x, z)
				tank.force_update_transform()
				b.look = 0.0
				bt.ai.prey.choose(u, b, 0.0)
				if b.foe == tank:
					return u
	return null

func _lanes() -> void:
	var x: float = bt.landing._x
	say(LandingFleet.PLAYERS == 4 and LandingFleet.LANES.size() >= 6, "正中間四條航道留給玩家，兩邊還有友軍的船", "%d 條航道" % LandingFleet.LANES.size())
	for players in [1, 2, 4]:
		var fleet := LandingFleet.new()
		var had: int = bt.armour.tanks.size()
		fleet.start(bt, x, 120.0, players)
		var seats: Array = fleet.runs.filter(func(r: CraftRun) -> bool: return r.has_meta("player"))
		var open := range(1, players).filter(func(i: int) -> bool: return LandingFleet._open(x + LandingFleet.LANES[i][0]))
		say(seats.size() == open.size() and seats.all(func(r: CraftRun) -> bool: return r.tank == null and r.craft.cargo == null), "%d 位玩家：別的玩家的船空著等人坐，不載戰車" % players, "%d 艘" % seats.size())
		say(fleet.runs.filter(func(r: CraftRun) -> bool: return not r.has_meta("player")).all(func(r: CraftRun) -> bool: return r.tank != null or r.craft.cargo != null), "　其餘的由友軍補上", "%d 艘友軍、%d 輛戰車" % [fleet.runs.size() - seats.size(), bt.armour.tanks.size() - had])
		var own: LandingFleet = bt.landing.fleet
		bt.landing.fleet = fleet
		var unlucky := 0
		for n in 40:
			var r: CraftRun = bt.landing.fire._neighbour()
			unlucky += int(r != null and r.has_meta("player"))
		say(unlucky == 0 and bt.landing.fire._neighbour() != null, "　岸砲只會打中友軍的船", "")
		fleet.lose_one()
		say(fleet.runs.all(func(r: CraftRun) -> bool: return not (r.burning and r.has_meta("player"))) and fleet.runs.any(func(r: CraftRun) -> bool: return r.burning), "　跳過過場也一樣", "")
		bt.landing.fleet = own
		for r in fleet.runs:
			if r.tank:
				bt.armour.tanks.erase(r.tank)
				r.tank.queue_free()
			r.craft.queue_free()
		fleet.dismiss_ships()
	var xs: Array = LandingFleet.LANES.map(func(l: Array) -> float: return l[0])
	xs.sort()
	var tight := INF
	for i in range(1, xs.size()):
		tight = minf(tight, xs[i] - xs[i - 1])
	say(tight >= 20.0, "船和船隔得夠開", "最近 %.0f 公尺" % tight)

func _health(u: Unit) -> float:
	var sum := 0.0
	for k: String in u.parts:
		sum += u.parts[k].hp if u.parts[k].alive else 0.0
	return sum
