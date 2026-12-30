extends "res://tests/battle_case.gd"
# 座機被擊毀之後、按下結算之前，戰場不能整個定格（HANDOFF K-012：天上的敵機停在半空）。
#   一、還在飛的五種敵機、列車砲的偵察機照樣飛：沒有一秒停在原地，也沒有往地上鑽，慢慢回到平常的高度
#   二、正在墜落的繼續掉下來、落地解體
#   三、沒有目標了：不再開火、不再投彈
#   四、正在開的車輛停下來，不會輪子、腿還在動、車子卻留在原地
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/after-death.gd -- --norotate --battle --seed=3 --nocine --nofoes --at=-400,-100 --grace=0 --calm

const SEC := 12                  # 看幾秒
const FLYERS := ["mob_tv", "mob_rb", "geier", "mob_th", "hornisse", "mob_tvp", "mob_thp"]
const CARS := ["mob_tg", "mob_gw4c", "spaeher", "spinne", "mob_lb"]      # 履帶、輪子、有腿的各挑幾種

func cases() -> void:
	bt._ended = true
	bt.events._deck._left = INF
	bt.events._raid = INF
	Supply.frozen = true
	var up: Array[Unit] = []
	for i in FLYERS.size():
		up.append(_fly(FLYERS[i], i * TAU / FLYERS.size()))
	var down: Array[Unit] = [_fly("mob_rb", 0.5), _fly("hornisse", 2.5)]
	var cars: Array[Unit] = []
	for i in CARS.size():
		cars.append(_fly(CARS[i], 0.6 + i * 1.1))
	await _alive(6.0)
	bt.combat.break_part(down[0].parts.wingL, Vector3.UP)
	bt.combat.break_part(down[1].parts.rot, Vector3.UP)
	await _alive(0.3)
	var hang := down.map(func(u: Unit) -> float: return u.air_height())
	bt.combat.kill(bt.player, false)
	await wait(2)
	say(not bt.player.alive and hang.min() > 4.0, "座機被擊毀時，兩架正在墜落", "離地 %s 公尺" % [hang.map(func(h: float) -> int: return roundi(h))])
	var fired := [0]                 # 這之後才發射的（座機死前已經飛在空中的不算）
	var known := {}
	for s: Shots.Shot in bt.shots._shots: known[s] = true
	for s: Rockets.Shell in bt.rockets._shells: known[s] = true
	process_frame.connect(func() -> void:
		for s: Object in bt.shots._shots + bt.rockets._shells:
			if not known.has(s):
				known[s] = true
				fired[0] += 1)
	var stuck := []
	var low := {}
	var was := up.map(func(u: Unit) -> Vector3: return u.pos)
	var slide := []
	for t in SEC:
		var from := cars.map(func(u: Unit) -> Vector3: return u.pos)
		await seconds(1.0)
		for i in cars.size():            # 腿和輪子照 vel 動；位置卻沒跟著走，就是在原地踏步
			var went := Vector2(cars[i].pos.x - from[i].x, cars[i].pos.z - from[i].z).length()
			if cars[i].alive and cars[i].vel.length() > 0.5 and went < 0.1:
				slide.append("%s 第 %d 秒時速 %.0f，位置沒有動" % [CARS[i], t + 1, cars[i].vel.length() * 3.6])
		for i in up.size():
			var u := up[i]
			var went := u.pos.distance_to(was[i])
			was[i] = u.pos
			if went < 1.0:
				stuck.append("%s 第 %d 秒只動 %.1f 公尺" % [FLYERS[i], t + 1, went])
			low[FLYERS[i]] = minf(low.get(FLYERS[i], INF), u.air_height())
	say(stuck.is_empty(), "還在天上的敵機繼續飛", "%d 架看 %d 秒%s" % [up.size(), SEC, "" if stuck.is_empty() else "；%d 次停住：" % stuck.size() + "；".join(stuck.slice(0, 7))])
	say(low.values().min() > 6.0, "沒有往地上鑽", "最低離地 %s" % [low])
	var left := down.filter(func(u: Unit) -> bool: return not u.has_meta("crashed") or u.air_height() > 2.0)
	say(left.is_empty(), "正在墜落的掉下來、落地解體", "還在天上 %s" % [left.map(func(u: Unit) -> String: return "%s %.0f 公尺" % [u.data.name, u.air_height()])])
	say(fired[0] == 0, "沒有目標了，不再開火投彈", "%d 發" % fired[0])
	say(slide.is_empty(), "地面單位沒有在原地踏步", "%d 台看 %d 秒%s" % [cars.size(), SEC, "" if slide.is_empty() else "；" + "；".join(slide.slice(0, 5))])

func _fly(id: String, a: float) -> Unit:
	var u: Unit = bt.spawn(id, bt.player.pos.x + sin(a) * 90.0, bt.player.pos.z + cos(a) * 90.0, a + PI)
	bt.combat.units.append(u)
	var squad: Squad = bt.ai.new_squad("試飛 " + id, {"raid": true, "r": [[bt.player.pos.x, bt.player.pos.z]]})
	squad.fighting = true
	bt.ai.join(u, squad)
	return u

## 等幾秒，期間座機不會被打死
func _alive(sec: float) -> void:
	for i in roundi(sec * 30.0):
		for k in bt.player.parts:
			var p: Part = bt.player.parts[k]
			p.hp = p.max_hp
		await process_frame
