extends "res://tests/battle_case.gd"
# 戰場規則：2026-12-26 逐函式對照舊版 game.js，把搬到 Godot 時漏掉的行為一次補齊；這裡每一項查一次，免得以後又掉。
# --case=rules：訊息過濾、累計傷害字、換彈種要重新裝填、慢速地形說明、鎖定停留、震動隨距離變小、碎塊躺平、配彈互換、目標達成不會自己結束
# --case=beach：擱淺登陸艇會擋路、不擋座機的搶灘航道、谷口是迫擊砲預先標定的點
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/battle-rules.gd -- --norotate --battle --case=rules --nocine --at=-400,400 --grace=99 --calm --allopt --seed=3

var notes: Array = []

func cases() -> void:
	bt.combat.noted.connect(func(_at: Vector3, text: String, _style: String): notes.append(text))
	match DevArgs.text("case"):
		"rules": await _rules()
		"beach": await _beach()

func _count(piece: String) -> int:
	return notes.filter(func(t: String): return t.contains(piece)).size()

func _rules() -> void:
	bt._ended = true
	var me: Unit = bt.player
	await seconds(1.0)
	# 訊息
	var quiet := ["發現敵機", "支援車隊接近", "瞄準中", "敵方裝填", "包抄", "炸彈落點"]
	var loud := ["渡鴉俯衝：瞄準你的頂部裝甲", "火箭鎖定", "座標標定完成", "空襲機隊來襲", "中了埋伏", "裝填中", "擊毀", "左腿 損毀"]
	say(quiet.all(func(t): return not MessageFilter.shows(t)), "敵人的一般動靜不顯示", "%d 句" % quiet.size())
	say(loud.all(func(t): return MessageFilter.shows(t)), "吃大虧的警告和自己的動作一定顯示", str(loud.filter(func(t): return not MessageFilter.shows(t))))
	# 機槍的傷害字
	notes.clear()
	for i in 6:
		bt.combat._tally.add(me.hull(), 3.0, me.pos)
	await seconds(1.0)
	say(_count("-18") == 1 and _count(" -") == 1, "連續小傷害合成一個字", str(notes))
	# 換彈種
	var gun: PlayerControl.Slot = bt.pilot.slots[0]
	gun.shells = {"ap": 30, "he": 10, "apds": 10}
	gun.cooldown = 0.0
	bt.pilot.shell = "ap"
	bt.pilot.cycle_shell()
	say(bt.pilot.shell == "he" and gun.cooldown > 1.0, "換彈種要重新裝填", "%s，%.1f 秒" % [bt.pilot.shell, gun.cooldown])
	# 慢速地形
	var td: TerrainData = Gfx.terrain.data
	var spot := Vector2.INF
	for x in range(-690, 690, 6):
		for z in range(-700, 900, 6):
			if spot == Vector2.INF and td.slow(x, z) > 0.5 and td.slow_reason(x, z) != "":
				spot = Vector2(x, z)
	notes.clear()
	var hints := MoveHints.new()
	hints.step(me, bt.combat, 0.03)
	me.place(spot.x, spot.y, 0.0)
	hints.step(me, bt.combat, 0.03)
	hints.step(me, bt.combat, 0.03)
	say(_count("移動變慢") == 1, "踏進慢速地形說明一次", str(notes))
	me.place(-400, 400, 0.0)
	# 鎖定的目標被擊毀後停一下
	var foe := nearest("m_tm")
	foe.place(-400, 440, 0.0)
	bt.pilot.targeting.auto = false
	bt.pilot.targeting.foe = foe
	await wait(3)
	bt.combat.kill(foe, false)
	await seconds(1.3)
	var held: bool = bt.pilot.targeting.foe == foe
	await seconds(1.0)
	say(held and bt.pilot.targeting.foe != foe, "目標擊毀後，準星停留 1.8 秒才換", "1.3 秒時還在：%s" % held)
	# 震動
	var felt := []
	for d: float in [5.0, 30.0, 70.0]:
		bt.rig.shake = 0.0
		bt._on_jolt(me.pos + Vector3(d, 0, 0), 0.8, 60.0)
		felt.append(snappedf(bt.rig.shake, 0.01))
	say(felt[0] > 0.5 and felt[1] < felt[0] * 0.5 and felt[2] == 0.0, "爆炸越遠震得越輕", "5、30、70 公尺：%s" % str(felt))
	# 碎塊
	var plate := MeshInstance3D.new()
	plate.mesh = BoxMesh.new()
	(plate.mesh as BoxMesh).size = Vector3(2.0, 1.4, 0.15)
	bt.view.world.add_child(plate)
	plate.global_position = me.pos + Vector3(6, 3, 0)
	bt.fx.debris.throw(plate, Vector3(2, 5, 1))
	await seconds(4.0)
	var flat := absf(plate.global_transform.basis.z.normalized().y)
	say(flat > 0.99, "打飛的鐵板會平躺在地上", "板面朝上 %.3f" % flat)
	# 配彈
	var had := Progress.talents.duplicate()
	Progress.talents = ["fA", "fB"]        # 高爆彈、脫殼穿甲彈要有天賦才能帶
	var lo := Loadout.new()
	lo.mod.ap = lo.capacity("can"); lo.mod.he = 0; lo.mod.apds = 0
	lo.shift_shell("he", 5)
	var a := [int(lo.mod.ap), int(lo.mod.he)]
	lo.shift_shell("he", -1)
	say(a[0] + a[1] == lo.capacity("can") and a[1] == 5 and int(lo.mod.he) == 4 and int(lo.mod.ap) == a[0] + 1, "載滿時換彈種自動換掉穿甲彈", "%s → 穿甲 %d 高爆 %d" % [str(a), lo.mod.ap, lo.mod.he])
	Progress.talents = had
	# 列車：在整條線上來回，不是只在原地附近
	await _train()
	# 全部達成
	bt._ended = false
	for ob in bt.mission.objectives:
		for u: Unit in bt.combat.units.duplicate():
			if bt.mission._counts(u, ob, bt.ai):
				bt.combat.kill(u, false)
	await seconds(7.0)
	say(bt.mission.completed() and not bt._ended and bt.is_inside_tree(), "目標全部達成後留在戰場，等玩家按撤離", "")

func _train() -> void:
	var u: Unit = bt.combat.units[0]
	for e: Unit in bt.combat.units:
		if str(bt.ai.brain(e).spec.get("mv", "")) == "rail":
			u = e
	var b: EnemyAI.Brain = bt.ai.brain(u)
	var keep := [u.pos, u.yaw, b.mem, b.squad.fighting]
	b.mem = {}
	b.squad.fighting = false
	var drive: RefCounted = bt.ai.driving
	var lo := INF
	var hi := -INF
	var jerk := 0.0
	var last := 0.0
	for i in 5000:
		drive._rail(u, b, 0.1, 999.0, 0.0)
		lo = minf(lo, float(b.mem.at))
		hi = maxf(hi, float(b.mem.at))
		jerk = maxf(jerk, absf(float(b.mem.v) - last))
		last = float(b.mem.v)
	var total: float = drive._rail_length()
	say(hi - lo > total * 0.85 and jerk < 0.14, "列車在整條鐵路上來回，起步煞車都慢慢來", "走 %d／%d 公尺，每 0.1 秒最多變 %.2f" % [int(hi - lo), int(total), jerk])
	u.pos = keep[0]
	u.yaw = keep[1]
	b.mem = keep[2]
	b.squad.fighting = keep[3]

func _beach() -> void:
	bt._ended = true
	var me: Unit = bt.player
	var hulks: Array[LandingCraft] = []
	for c in bt.view.world.find_children("*", "", true, false):
		if c is LandingCraft and (c as Node3D).position.z > MapGeo.shore(c.position.x) - 30.0:
			hulks.append(c)
	var blocked := 0
	var stopped := 0
	var lane := float(bt.map.drop_zone(Game.drop_zone).x)
	var clear := INF
	for c in hulks:
		var side: Vector3 = c.global_transform.basis.x
		me.place(c.position.x + side.x * 9.0, c.position.z + side.z * 9.0, 0.0)
		await wait(2)
		var here := c.position + side * 9.0
		for i in 60:                       # 從側面往船身走 2 秒
			here -= side * 0.2
			me.pos.x = here.x
			me.pos.z = here.z
			me.vel = -side * 6.0
			Mover.block(me, 1.5, bt.map, [], 1.0 / 30.0)
			here = me.pos
		if (me.pos - c.position).dot(side) > 1.5:
			blocked += 1
		clear = minf(clear, absf(c.position.x - lane))
		bt.map.ensure_bodies(c.position.x, c.position.z)
		await physics_frame
		await physics_frame
		var from := c.position + side * 8.0 + Vector3(0, 1.2, 0)
		var ray := PhysicsRayQueryParameters3D.create(from, from - side * 16.0, Gfx.HIT_PROP, me.hit_rids)
		stopped += 0 if c.get_world_3d().direct_space_state.intersect_ray(ray).is_empty() else 1
	say(hulks.size() >= 3 and blocked == hulks.size(), "擱淺的登陸艇會擋路", "%d 艘擋住 %d 艘" % [hulks.size(), blocked])
	say(stopped == hulks.size(), "擱淺的登陸艇擋得住砲彈", "%d 艘擋住 %d 艘" % [hulks.size(), stopped])
	say(clear >= 14.0, "擱淺的登陸艇不在這次的搶灘航道上", "最近的離航道 %.0f 公尺" % clear)
	var g: Array = MapGeo.draws[1]
	var gun: RefCounted = bt.ai.gunnery
	say(gun._registered(Vector3(float(g[0]), 0, MapGeo.cliff(float(g[0])))) and not gun._registered(Vector3(float(g[0]) + 40.0, 0, MapGeo.cliff(float(g[0])))), "谷口是迫擊砲標定過的點", "")
