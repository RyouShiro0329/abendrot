extends "res://tests/battle_case.gd"
# 登陸艇載上岸的友軍戰車（battle/allied_tank.gd、battle/allied_armour.gd）與預留給玩家的航道（battle/landing_fleet.gd）。
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/allied-tanks.gd -- --norotate --battle --dz=0 [--case=drive|push|small|credit|fight|waves|lanes]
# --case=drive 上岸一路到堤腳：不撞障礙物、不碰地雷、彼此不相撞、履帶貼著沙地、涉水筒拋掉、停下來開火；傷害很低，不誤傷座機
# --case=push 推進：從堤腳開進內陸去打任務目標，途中看到敵人會停下來打、擋路的牆轟開、停在打得到要害的位置；困在陡坎上也出得來、打不到就換目標
# --case=small 雜魚：面前的敵人都會打（主砲、機槍），天上的用機槍打，打不穿的裝甲機槍只有火花
# --case=credit 友軍打掉的不算座機的戰果、任務目標照樣算完成；座機先打傷過的還是算座機的
# --case=fight 挨打：敵人把它和座機一樣看待（battle/ai/prey.gd）：誰近打誰、被它打的工事會還擊、迫擊砲與飛機也會打；
#              穿深比裝甲、爆風會傷到；殘骸擋路擋砲彈；同時在岸上的有上限
# --case=waves 總共三批：開場一批、海岸砲全部拆掉來第二批、又被打光來第三批，之後不再補；同時在場的有上限
# --case=lanes 四位玩家的航道：別的玩家那三艘不載戰車、不會被岸砲挑中，沒人坐的由友軍補上

const TIME := 85.0               # 最慢的邱吉爾從下船到堤腳要多久
const BIG := ["r667", "c677", "h669", "tbr35", "pak40"]
const CLIFF_TOP := -700.0         # 過了這條線就離開沙灘、進到谷口公路
const STURDY := 1e6              # 看它們怎麼開的時候，不讓敵人把它們打掉

func cases() -> void:
	bt._ended = true
	match DevArgs.text("case", "drive"):
		"drive": await _drive()
		"push": await _push()
		"small": await _small()
		"credit": await _credit()
		"fight": await _fight()
		"waves": await _waves()
		"lanes": _lanes()

var inside := 0.0                    # 車身陷進障礙物多深
var what := ""
var mine_gap := INF
var apart := INF
var lift := 0.0                      # 履帶離沙地多遠

## 開車的時候每幀看一次：有沒有撞到東西、輾到地雷、彼此相撞、懸空
func _watch(tank: AlliedTank) -> void:
	var a: AlliedArmour = bt.armour
	bt.map.prop_info[tank._prop].hp = STURDY
	var here := Vector2(tank.position.x, tank.position.z)
	for i: int in bt.map.props_near(here.x, here.y, 2):
		var p: Dictionary = bt.map.prop_info[i]
		if bt.map.props[i] == null or p.kind == "flat" or a.soft(p) or p.has("tank") or p.has("late"):
			continue
		var deep := float(p.get("reach", p.r)) + 1.3 - Vector2(p.x, p.z).distance_to(here)
		if p.has("seg"):
			deep = 1.3 - Geometry2D.get_closest_point_to_segment(here, Vector2(p.seg[0], p.seg[1]), Vector2(p.seg[2], p.seg[3])).distance_to(here)
		if deep > inside:
			inside = deep
			what = "%s 撞到 %s（半徑 %.1f，在 %d,%d）" % [tank.kit, p.kind, p.r, p.x, p.z]
	for m: Array in MapGeo.mines:
		mine_gap = minf(mine_gap, Vector2(m[0], m[1]).distance_to(here))
	for o: AlliedTank in a.tanks:
		if o != tank and o.ashore():
			apart = minf(apart, o.position.distance_to(tank.position))
	if tank.travelled > 14.0:
		var front := tank.global_transform * Vector3(0, 0, 2.0)
		var back := tank.global_transform * Vector3(0, 0, -2.0)
		lift = maxf(lift, maxf(absf(front.y - Gfx.height(front.x, front.z)), absf(back.y - Gfx.height(back.x, back.z))))

func _clean() -> void:
	say(inside < 0.4, "　一路繞過打不穿的障礙物", "最深陷進 %.2f 公尺%s" % [inside, "" if what == "" else "（%s）" % what])
	say(mine_gap > 1.6, "　不輾地雷", "最近 %.1f 公尺" % mine_gap)
	say(apart > 4.0, "　戰車彼此不相撞", "最近 %.1f 公尺" % apart)
	say(lift < 0.45, "　履帶貼著地面，沒有懸空或陷進去", "最多差 %.2f 公尺" % lift)

func _drive() -> void:
	var a: AlliedArmour = bt.armour
	var mine := a.tanks.duplicate()
	bt.landing.skip()
	var kills: int = bt.hud.kills
	var earned: int = bt.ledger.xp
	var me: Unit = bt.player
	var health := _health(me)
	var t := 0.0
	var top := {}                      # 每輛最快幾公尺／秒
	var aim := 0.0                     # 開火時砲管和目標差幾度
	var fired := {}
	var trunk_bad := 0
	while t < TIME and not (t > 40.0 and a.tanks.all(func(k: AlliedTank) -> bool: return k.state == "hold") and a.tanks.reduce(func(sum: int, k: AlliedTank) -> int: return sum + k.shots, 0) >= 24):
		await process_frame
		t += 1.0 / 30.0
		bt.ai.grace = 1e9              # 這一段只看它們怎麼開、怎麼打
		for tank: AlliedTank in a.tanks:
			if not tank.ashore():
				continue
			tank.stay = minf(tank.stay, 1.0)      # 這一段只看堤腳支援，還不推進（推進看 --case=push）
			tank.tried = tank.tried.slice(-1)
			_watch(tank)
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
	say(back.min() > 5.0 and back.max() < 40.0, "　先停在海堤前面的堤腳支援", "離卵石堤 %s 公尺" % str(back.map(func(d: float) -> int: return roundi(d))))
	_clean()
	say(top.keys().all(func(k: AlliedTank) -> bool: return top[k] <= AlliedTank.DATA[k.kit].speed + 0.01), "　速度不超過該有的", "、".join(top.keys().map(func(k: AlliedTank) -> String: return "%s %.1f" % [k.kit, top[k]])))
	# 履帶（units/rolling.gd）：左右兩條平均走了多遠要和車子開過的距離一樣；停著的不再動
	var ran: Array = ok.map(func(k: AlliedTank) -> float: return (k._wheels.gears[0].far.x + k._wheels.gears[0].far.y) * 0.5 / k.travelled)
	say(ran.all(func(k: float) -> bool: return absf(k - 1.0) < 0.05), "　履帶照著開過的距離繞", "是車子走的 %s 倍" % "、".join(ran.map(func(k: float) -> String: return "%.3f" % k)))
	var parked := ok.filter(func(k: AlliedTank) -> bool: return k.state == "hold")      # 停著的會把車頭轉向目標，轉的時候履帶會動；沒有在轉的才看
	var belts := parked.map(func(k: AlliedTank) -> Array: return [k._wheels.gears[0].far, k.yaw, k.travelled])
	await wait(2)
	var still := range(parked.size()).filter(func(i: int) -> bool: return parked[i].yaw == belts[i][1] and parked[i].travelled == belts[i][2])
	say(not still.is_empty() and still.all(func(i: int) -> bool: return parked[i]._wheels.gears[0].far == belts[i][0]), "　停好的戰車履帶不動", "%d 輛" % still.size())
	say(ok.all(func(k: AlliedTank) -> bool: return not k._nodes.has("trunk")) and trunk_bad == 0, "　上岸後把涉水筒拋掉", "")
	var shots: int = ok.reduce(func(sum: int, k: AlliedTank) -> int: return sum + k.shots, 0)
	var hits: int = ok.reduce(func(sum: int, k: AlliedTank) -> int: return sum + k.hits, 0)
	say(shots >= 6 and hits >= shots * 0.4, "停在堤腳對敵人開火，多數打得中", "打了 %d 發、中 %d 發" % [shots, hits])
	say(aim < 3.0, "　砲彈照著砲管指的方向出去", "最多差 %.1f 度" % aim)
	var main: float = Arsenal.SHELLS.ap.dmg / Arsenal.SHELLS.ap.cd
	say(AlliedTank.DATA.values().all(func(k: Dictionary) -> bool: return k.damage / k.reload < main * 0.1), "　火力很低：一輛每秒打出去的傷害不到座機主砲的一成", "")
	say(bt.hud.kills == kills and bt.ledger.xp == earned and is_equal_approx(_health(me), health), "　打掉的不算座機的戰果，也沒有誤傷座機", "")

## 等到有戰車上岸，回傳第一輛；敵人先不要來攪和
func _ashore() -> AlliedTank:
	bt.landing.skip()
	var t := 0.0
	while t < 40.0:
		await process_frame
		t += 1.0 / 30.0
		bt.ai.grace = 1e9
		for k: AlliedTank in bt.armour.tanks:
			if k.ashore():
				return k
	return null

## 只看這一輛：其他的停在很遠的海上不動，不要擋路、不要搶著打
func _alone(tank: AlliedTank) -> void:
	for o: AlliedTank in bt.armour.tanks.duplicate():
		if o != tank:
			bt.armour.tanks.erase(o)
			o.position.z -= 400.0
			if o._prop >= 0:
				bt.map.move_prop(o._prop, o.position.x, o.position.z)

func _place(tank: AlliedTank, x: float, z: float, facing := 0.0) -> void:
	tank._path.clear()
	tank.job = null
	tank.state = "hold"
	tank.yaw = facing
	tank.speed = 0.0
	tank.position = Vector3(x, Gfx.height(x, z), z)
	tank._stand(9.0)
	tank.force_update_transform()
	bt.map.move_prop(tank._prop, x, z)

func _push() -> void:
	var a: AlliedArmour = bt.armour
	var tank: AlliedTank = await _ashore()
	say(tank != null, "戰車開上沙灘", "")
	if tank == null:
		return
	_alone(tank)
	# 陡坎上（彈坑把邊坡炸塌，剛好停在上面）：出得來
	var ledge := _ledge()
	_place(tank, ledge.x, ledge.y)
	a.advance(tank)
	var t := 0.0
	while t < 20.0 and Vector2(tank.position.x, tank.position.z).distance_to(ledge) < 10.0:
		await process_frame
		t += 1.0 / 30.0
		bt.ai.grace = 1e9
	say(t < 20.0, "停在陡坎上也開得出來", "%.0f 秒" % t)
	# 從堤腳出發：支援夠久了就推進
	_place(tank, -200.0, -757.0)
	tank.pushing = false
	tank.prize = null
	tank.stay = AlliedArmour.SUPPORT
	tank.travelled = 0.0
	inside = 0.0
	var farthest := -INF
	var stopped := 0.0                 # 推進途中停下來打敵人幾秒
	var dull := 0.0
	var dullest := 0.0
	var aims := {}
	t = 0.0
	while t < 150.0 and tank.position.z < CLIFF_TOP + 90.0:
		await process_frame
		t += 1.0 / 30.0
		bt.ai.grace = 1e9
		_watch(tank)
		farthest = maxf(farthest, tank.position.z)
		if tank._halt > 0.0 and tank.target:
			stopped += 1.0 / 30.0
		dull = 0.0 if tank.speed > 0.2 or tank.target or tank.breach >= 0 else dull + 1.0 / 30.0
		dullest = maxf(dullest, dull)
		if a.holds(tank.prize):
			aims[tank.prize] = true
	say(tank.pushing and not aims.is_empty() and farthest > CLIFF_TOP + 60.0, "支援一陣子之後往內陸推進，去打任務目標", "%.0f 秒開了 %.0f 公尺" % [t, tank.travelled])
	say(aims.keys().all(func(u: Variant) -> bool: return not is_instance_valid(u) or bt.mission.objectives.any(func(ob: Mission.Objective) -> bool: return bt.mission._counts(u, ob, bt.ai))), "　挑的都是任務目標", "%d 個" % aims.size())
	say(stopped > 2.0, "　途中看到敵人，停下來打幾砲再走", "停了 %.0f 秒" % stopped)
	say(dullest < 12.0, "　不會停在路上發呆", "最久 %.0f 秒" % dullest)
	_clean()
	# 真的繞不過去、擋著的東西打得壞：停下來轟開
	var wall := -1
	for i in bt.map.props.size():
		var p: Dictionary = bt.map.prop_info[i]
		if wall < 0 and bt.map.props[i] != null and p.get("hp", 0.0) >= 60.0 and p.hp <= 200.0 and p.kind == "brick" and not p.has("tank") and absf(p.x) < 260.0 and Gfx.height(p.x, p.z) > 1.0 and a.fits(tank, Vector2(p.x, p.z - 18.0)) and a.free_to_fire(tank, Vector3(p.x, Gfx.height(p.x, p.z - 18.0) + 2.0, p.z - 18.0), Vector3(p.x, Gfx.height(p.x, p.z) + 0.8, p.z), null):
			wall = i
	var brick: Dictionary = bt.map.prop_info[wall]
	_place(tank, brick.x, brick.z - 18.0)
	tank.tried.clear()
	tank.road = PackedVector2Array([Vector2(brick.x, brick.z - 18.0), Vector2(brick.x, brick.z + 30.0)])
	tank.leg = 1
	var stopped_by := AlliedRoute.new()
	stopped_by.plan = "leg"
	stopped_by.from = Vector2(tank.position.x, tank.position.z)
	stopped_by.to = Vector2(brick.x, brick.z + 30.0)
	stopped_by.path = PackedVector2Array([Vector2(brick.x, brick.z - 4.0)])
	a._blocked(tank, stopped_by)
	var picked: bool = tank.breach == wall
	t = 0.0
	while t < 40.0 and bt.map.props[wall] != null:
		await process_frame
		t += 1.0 / 30.0
		bt.ai.grace = 1e9
		bt.map.prop_info[tank._prop].hp = STURDY
	await wait(2)
	say(picked and bt.map.props[wall] == null and tank.breach < 0, "　繞不過去、擋著的磚牆打得壞：停下來轟開", "%.0f 秒" % t)
	# 目標附近：停在打得到要害的地方，打得中
	var battery: Array = bt.combat.units.filter(func(u: Unit) -> bool: return u.alive and str(u.data.get("eid", "")) == "h669")
	if battery.is_empty():
		battery = bt.combat.units.filter(func(u: Unit) -> bool: return u.alive and str(u.data.get("eid", "")) == "r667")
	var prize: Unit = battery[0]
	_place(tank, prize.pos.x + 70.0, prize.pos.z - 40.0)
	tank.pushing = true
	tank.prize = prize
	tank.tried.clear()
	tank.skipped.clear()
	var vital := func() -> float: return a.vitals(prize).reduce(func(sum: float, p: Part) -> float: return sum + p.hp, 0.0)
	var had: float = vital.call()
	a.perch(tank, Vector2(tank.position.x, tank.position.z))
	t = 0.0
	while t < 75.0 and vital.call() > had - 30.0 and tank.prize == prize:
		await process_frame
		t += 1.0 / 30.0
		bt.ai.grace = 1e9
		_watch(tank)
	say(vital.call() < had, "到了目標附近：自己找一個打得到要害的位置停下來打", "%.0f 秒，離 %.0f 公尺，要害扣了 %.0f" % [t, Vector2(prize.pos.x - tank.position.x, prize.pos.z - tank.position.z).length(), had - vital.call()])
	# 打不出去就換角度；換了幾次都不行就改打別的
	var spots := {}
	t = 0.0
	while t < 90.0 and tank.prize == prize and prize.alive:
		await process_frame
		t += 1.0 / 30.0
		bt.ai.grace = 1e9
		bt.map.prop_info[tank._prop].hp = STURDY
		tank._reload = 9.0              # 砲打不出去
		if tank.state == "hold":
			tank.vain = maxf(tank.vain, AlliedTank.VAIN - 1.0)
			spots[Vector2i(roundi(tank.position.x / 6.0), roundi(tank.position.z / 6.0))] = true
	say(spots.size() >= 2 and tank.prize != prize, "一直打不到：換角度，換了幾次還是不行就改打別的目標", "換過 %d 個位置，%.0f 秒後放棄" % [spots.size(), t])

## 灘頭上找一處陡坎的正中間
func _ledge() -> Vector2:
	for x in range(-290, 200, 2):
		for z in range(-800, -760, 2):
			var steep := func(px: float, pz: float) -> bool: return maxf(absf(Gfx.height(px + 1, pz) - Gfx.height(px - 1, pz)), absf(Gfx.height(px, pz + 1) - Gfx.height(px, pz - 1))) > AlliedRoute.STEEP
			if Array(range(-2, 3)).all(func(k: int) -> bool: return steep.call(x + k, z) and steep.call(x, z + k)) and Array(bt.map.props_near(x, z)).all(func(i: int) -> bool: return bt.map.props[i] == null or Vector2(bt.map.prop_info[i].x - x, bt.map.prop_info[i].z - z).length() > 8.0):
				return Vector2(x, z)
	return Vector2(-282, -782)

func _small() -> void:
	var a: AlliedArmour = bt.armour
	var tank: AlliedTank = await _ashore()
	say(tank != null, "戰車開上沙灘", "")
	if tank == null:
		return
	_alone(tank)
	bt.ai.set_process(false)               # 敵人站著不動，看得準
	var far: Array = bt.combat.units.duplicate()
	var foes := {}
	for id: String in ["m_ir", "m_kw"]:
		for u: Unit in far:
			if u.alive and str(u.data.get("eid", "")) == id and not foes.has(id):
				foes[id] = u
	var armoured: Unit = null
	var bird: Unit = null
	for u: Unit in far:
		if armoured == null and u.alive and str(u.data.get("eid", "")) == "c677":
			armoured = u
		if bird == null and u.alive and u.data.get("air", false) and u.mobile:
			bird = u
	var spot := _clearing()
	for u: Unit in far:                    # 附近別的敵人先挪走，只看要測的那一個
		if u.pos.distance_to(Vector3(spot.x, 0, spot.y)) < 160.0:
			_move(u, u.pos + Vector3(0, 0, 420))
	for id: String in foes:
		var u: Unit = foes[id]
		_place(tank, spot.x, spot.y)
		tank.stay = -1e9
		tank.shots = 0
		for g in tank.guns:
			g.rounds = 0
			g.hits = 0
		_move(u, Vector3(spot.x + (3.0 if id == "m_ir" else -7.0), 0, spot.y + 34.0))      # 不要疊在上一隻的殘骸上
		u.claimed = false
		var full := u.hull().hp
		var t := 0.0
		while t < 20.0 and u.alive:
			await process_frame
			t += 1.0 / 30.0
			bt.ai.grace = 1e9
			bt.map.prop_info[tank._prop].hp = STURDY
		var rounds: int = tank.guns.reduce(func(sum: int, g: AlliedMg) -> int: return sum + g.rounds, 0)
		var hits: int = tank.guns.reduce(func(sum: int, g: AlliedMg) -> int: return sum + g.hits, 0)
		say(rounds > 0 and hits > 0, "面前的雜魚（%s）：機槍會打、打得中" % u.data.get("name", id), "打 %d 發、中 %d 發" % [rounds, hits])
		say(not u.alive, "　打得掉", "%.0f 秒，原本 %.0f 滴" % [t, full])
	# 每一挺都會開火；車長縮進去的時候車頂那挺停下來
	var used := tank.guns.filter(func(g: AlliedMg) -> bool: return g.rounds > 0).map(func(g: AlliedMg) -> String: return g.key)
	say(used.size() >= 1, "　用到的機槍", "、".join(used))
	var roof: Array = tank.guns.filter(func(g: AlliedMg) -> bool: return g.at.get("crew", false))
	if not roof.is_empty():
		tank._duck = 5.0
		var shut: bool = not roof[0].manned()
		tank._duck = 0.0
		say(shut and roof[0].manned(), "　車長縮進去，車頂機槍就沒人打", "")
	# 天上的
	if bird:
		_place(tank, spot.x, spot.y)
		tank.stay = -1e9
		var fired := 0
		var aimed := {}
		for g in tank.guns:
			g.rounds = 0
		var high: float = bird.hull().aim_point().y - bird.pos.y      # pos 是地面上的投影點，機身在上面
		for f in 30 * 14:
			bird.pos = tank.position + Vector3(4, 11.0 - high, 38)
			bird.vel = Vector3.ZERO
			await process_frame
			bt.ai.grace = 1e9
			fired += int(tank.target == bird)
			for g in tank.guns:
				if g.target == bird:
					aimed[g.key] = true
		var up: int = tank.guns.reduce(func(sum: int, g: AlliedMg) -> int: return sum + g.rounds, 0)
		say(up > 0 and not aimed.is_empty() and fired == 0, "天上的用機槍打，主砲不浪費砲彈", "%s，打了 %d 發" % ["、".join(aimed.keys()), up])
	# 打不穿的裝甲
	if armoured:
		var shot := Shots.Shot.new()
		shot.pen = AlliedMg.GUNS.m1919.pen
		shot.dmg = AlliedMg.GUNS.m1919.dmg
		shot.ally = tank
		shot.mount = tank.guns[0]
		shot.d = Vector3(0, 0, 1)
		var gun: Part = armoured.parts.gun
		var before := gun.hp
		a.struck(shot, gun, gun.center(), Vector3(0, 0, -1))
		var kept := gun.hp == before
		shot.mount = null
		shot.big = true
		shot.pen = AlliedTank.PEN
		a.struck(shot, gun, gun.center(), Vector3(0, 0, -1))
		say(kept and gun.hp < before and gun.hp > before - 20.0, "打不穿的裝甲：機槍只有火花，主砲打得動但扣得少", "扣 %.0f／%.0f" % [before - gun.hp, before])

func _move(u: Unit, to: Vector3) -> void:
	to.y = Gfx.height(to.x, to.z)
	u.pos = to                             # 模型照 pos 擺（units/unit.gd），節點本身留在原點
	u.vel = Vector3.ZERO

## 沙灘上一塊前後左右都沒有東西擋著的平地
func _clearing() -> Vector2:
	for z in range(-830, -770, 4):
		for x in range(-160, 160, 6):
			var clear := true
			for d in range(0, 46, 5):
				for i: int in bt.map.props_near(x, z + d):
					var p: Dictionary = bt.map.prop_info[i]
					if bt.map.props[i] != null and p.kind != "flat" and Vector2(p.x - x, p.z - z - d).length() < 6.0:
						clear = false
				if absf(Gfx.height(x, z + d) - Gfx.height(x, z)) > 2.0:
					clear = false
			if clear:
				return Vector2(x, z)
	return Vector2(0, -800)

func _credit() -> void:
	var a: AlliedArmour = bt.armour
	var tank: AlliedTank = await _ashore()
	if tank == null:
		say(false, "戰車開上沙灘", "")
		return
	for o: AlliedTank in a.tanks:
		o.set_process(false)
	a.set_process(false)
	bt.ai.set_process(false)
	var ob: Mission.Objective = bt.mission.objectives.filter(func(o: Mission.Objective) -> bool: return o.total > 1 and not o.done())[0]
	var list: Array = bt.combat.units.filter(func(u: Unit) -> bool: return u.alive and bt.mission._counts(u, ob, bt.ai))
	var left: int = list.size()
	say(left >= 2, "任務目標「%s」" % ob.squad, "%d 座" % left)
	var shot := Shots.Shot.new()
	shot.pen = 999.0
	shot.big = true
	shot.ally = tank
	shot.d = Vector3(0, 0, 1)
	for mine: bool in [false, true]:
		var u: Unit = list.pop_front()
		if mine:
			u.claimed = true
		var kills: int = bt.hud.kills
		var xp: int = bt.ledger.xp
		for k: Part in a.vitals(u) + [u.hull()]:
			if u.alive and k.alive:
				k.hp = 1.0
				a.struck(shot, k, k.center(), Vector3(0, 0, -1))
		await wait(4)
		say(not u.alive, "%s：友軍補最後一下" % ("座機先打傷過的" if mine else "友軍自己打掉的"), str(u.data.get("eid", u.kind)))
		if mine:
			say(bt.hud.kills == kills + 1 and bt.ledger.xp > xp and not u.by_ally, "　算座機的戰果", "擊毀 +%d、功勳 +%d" % [bt.hud.kills - kills, bt.ledger.xp - xp])
		else:
			say(bt.hud.kills == kills and bt.ledger.xp == xp and u.by_ally, "　不算座機的戰果", "擊毀 +%d、功勳 +%d" % [bt.hud.kills - kills, bt.ledger.xp - xp])
		say(bt.combat.units.filter(func(o: Unit) -> bool: return o.alive and bt.mission._counts(o, ob, bt.ai)).size() < left, "　任務目標照樣少一座", "")
		left -= 1

func _fight() -> void:
	bt.landing.skip()
	var a: AlliedArmour = bt.armour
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
	tank.stay = -1e9                    # 待在原地，不換位置也不推進
	_alone(tank)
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
		bt.player.pos = tank.position + Vector3(to.x, 0, to.z).normalized() * (9.0 if ahead else maxf(6.0, to.length() * 0.35))      # 要近到八成以內才算比較近（prey.gd 的 STICK）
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

## 三批援軍（battle/beach_ambience.gd）
func _waves() -> void:
	bt.landing.skip()
	var a: AlliedArmour = bt.armour
	var amb: BeachAmbience = bt.ambience
	var battery: Array = bt.combat.units.filter(func(u: Unit) -> bool: return str(u.data.get("eid", "")) == BeachAmbience.BATTERY and u.alive)
	var most := [0]
	var tight := [INF]                   # 船和船最近多遠
	var sled := [INF]                    # 補給離障礙物最近多遠
	var pass_time := func(seconds: float) -> void:
		for f in int(seconds * 30.0):
			await process_frame
			bt.ai.grace = 1e9
			amb._shell = 9.0
			bt.mission.refresh(bt.combat.units, bt.ai)      # 測試裡戰場算是已經結束，作戰目標要自己更新
			most[0] = maxi(most[0], a.tanks.size())
			for r: CraftRun in amb._waves:
				for q: CraftRun in amb._waves:
					if q != r:
						tight[0] = minf(tight[0], r.craft.position.distance_to(q.craft.position))
				if r.state == "unload" and r.craft.cargo:
					for i: int in bt.map.props_near(r.x, r.craft.cargo.global_position.z):
						var p: Dictionary = bt.map.prop_info[i]
						if bt.map.props[i] and not p.get("metal", false):
							sled[0] = minf(sled[0], Vector2(p.x - r.x, p.z - r.craft.cargo.global_position.z).length())
	var wipe := func() -> void:
		for k: AlliedTank in a.tanks.duplicate():
			k.lost()
	say(battery.size() >= 2 and amb.wave == 1 and not a.tanks.is_empty(), "開場只有一批", "%d 輛，海岸砲 %d 門" % [a.tanks.size(), battery.size()])
	wipe.call()
	await pass_time.call(12.0)
	say(amb.wave == 1 and a.tanks.is_empty() and amb._waves.is_empty(), "全部被打光、海岸砲還在：不會補充", "")
	for u: Unit in battery.slice(1):
		bt.combat.break_part(u.hull(), Vector3.FORWARD, true)
	await pass_time.call(2.0)
	say(amb.wave == 1, "　只拆掉幾門還不來", "")
	var landed: int = a.landed                # 最後一艘可能要等空位，那時前面幾輛早就下船了：從派出之前算起
	bt.combat.break_part(battery[0].hull(), Vector3.FORWARD, true)
	await pass_time.call(1.0)
	while not amb._boats.is_empty():          # 一艘接一艘開進來
		await pass_time.call(1.0)
	say(amb.wave == 2 and a.tanks.size() == AlliedArmour.MOST and amb._waves.size() >= AlliedArmour.MOST, "海岸砲全部拆掉：來第二批", "戰車 %d 輛、登陸艇 %d 艘" % [a.tanks.size(), amb._waves.size()])
	var crates := func() -> int: return range(bt.map.props.size()).filter(func(i: int) -> bool: return bt.map.props[i] != null and bt.map.prop_info[i].kind == "crate").size()
	var had: int = crates.call()
	await pass_time.call(45.0)
	say(a.landed - landed >= AlliedArmour.MOST - 1 and amb.wave == 2, "　開上沙灘；還沒被打光就不再來", "上岸 %d 輛" % (a.landed - landed))
	say(crates.call() == had + 1 and sled[0] > 3.0, "　補給推上沙灘，不會推進障礙物裡", "%d 組，最近 %.1f 公尺" % [crates.call() - had, sled[0]])
	wipe.call()
	await pass_time.call(1.0)
	while not amb._boats.is_empty():          # 一艘接一艘開進來
		await pass_time.call(1.0)
	say(amb.wave == 3 and a.tanks.size() == AlliedArmour.MOST, "又全部被打光：來第三批", "戰車 %d 輛" % a.tanks.size())
	wipe.call()
	await pass_time.call(12.0)
	say(amb.wave == BeachAmbience.LAST and a.tanks.is_empty() and amb._boats.is_empty(), "第三批也沒了：不再補充", "")
	say(most[0] <= AlliedArmour.MOST, "同時在場的戰車有上限", "最多 %d 輛" % most[0])
	say(tight[0] > 8.0, "船和船不會撞在一起", "最近 %.1f 公尺" % tight[0])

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
