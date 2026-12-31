extends "res://tests/battle_case.gd"
# 飛機在座機頭上被打下來（主人 2026-12-28：打壞飛機後座機被移位一下，掉下來的炸彈也沒有傷害）。
# 原因：以前飛機一被打死就算地面障礙物，殘骸還在三十公尺高、順著航向往前衝，就把座機一路推走 47 公尺，炸彈自然炸空。
# 一、四種來空襲的飛機在頭上被打下來：殘骸還在空中時座機一步都不會動。
# 二、殘骸直接摔在座機旁邊：慢慢擠開，一幀不會跳一大步。
# 三、禿鷲投完彈才被打下來：已經離開掛架的炸彈照樣落地爆炸，站著不動就會受傷。
# 參數：--calm --at=-400,400 --grace=9999。

const HOME := Vector2(-400.0, 400.0)

func cases() -> void:
	bt._ended = true
	bt.combat.units.clear()
	for file: String in ["geier", "hornisse", "mob_rb", "mob_th"]:
		await _overhead(file)
	await _bombs()

func _plane(file: String, back: float, high: float) -> Unit:
	var u: Unit = bt.spawn(file, HOME.x, HOME.y - back, 0.0)
	u.fly_height = high
	bt.combat.units.append(u)
	bt.ai.join(u, bt.ai.new_squad("測試"))
	u.vel = Vector3(0, 0, 26)
	return u

func _sum() -> float:
	var out := 0.0
	for k in bt.player.parts:
		out += (bt.player.parts[k] as Part).hp
	return out

func _heal() -> void:
	for k in bt.player.parts:
		(bt.player.parts[k] as Part).hp = 1e5

func _away() -> float:
	return Vector2(bt.player.pos.x, bt.player.pos.z).distance_to(HOME)

func _overhead(file: String) -> void:
	bt.player.place(HOME.x, HOME.y, 0.0)
	_heal()
	await wait(3)
	var u := _plane(file, 0.0, 30.0)
	await wait(2)
	u.pos = Vector3(HOME.x, u.pos.y, HOME.y - 3.0)      # 就在正上方，航向朝北
	u.vel = Vector3(0, 0, 26)
	bt.combat.kill(u, false)
	var pass_near := INF
	var t := 0.0
	var moved := 0.0
	while not u.has_meta("crashed") and t < 12.0:
		await process_frame
		t += 1.0 / 30.0
		if u.air_height() > 3.0:           # 只算還在空中的時候
			pass_near = minf(pass_near, Vector2(u.pos.x - bt.player.pos.x, u.pos.z - bt.player.pos.z).length())
		moved = maxf(moved, _away())
	say(u.has_meta("crashed") and pass_near < 3.0 and moved < 0.1, "%s 在頭上被打下來，殘骸飛過去時座機不會動" % u.data.name, "最近時水平距離 %.1f 公尺，座機移動 %.2f 公尺" % [pass_near, moved])
	# 殘骸就躺在 1.5 公尺外
	bt.player.place(u.pos.x + 1.5, u.pos.z, 0.0)
	var was: Vector3 = bt.player.pos
	var jump := 0.0
	var gone := 0.0
	for i in 90:
		await process_frame
		jump = maxf(jump, bt.player.pos.distance_to(was))
		gone += bt.player.pos.distance_to(was)
		was = bt.player.pos
	say(jump < 0.2 and gone > 1.0, "%s 的殘骸摔在旁邊，慢慢把座機擠開" % u.data.name, "一幀最多 %.2f 公尺，總共 %.1f 公尺" % [jump, gone])
	bt.combat.wrecks.erase(u)
	bt.combat.units.erase(u)
	u.queue_free()

func _bombs() -> void:
	bt.player.place(HOME.x, HOME.y, 0.0)
	_heal()
	await seconds(1.0)
	var before := _sum()
	var u := _plane("geier", 24.0, 14.0)
	await wait(2)
	var spots: Array = bt.ai.air._drop(u, bt.player.pos, 1.5, 7.0, 55.0)
	bt.combat.kill(u, false)               # 炸彈才剛離開掛架，飛機就被打掉
	var out: int = bt.rockets._shells.filter(func(s: Object) -> bool: return s.by == u).size()
	await seconds(4.0)
	var left: int = bt.rockets._shells.filter(func(s: Object) -> bool: return s.by == u).size()
	var stuck: int = bt.rockets.world.find_children("*", "FallingBomb", true, false).size()
	say(stuck == 0, "炸彈落地後模型有收掉", "還留著 %d 枚" % stuck)
	say(spots.size() == 2 and out == 2 and left == 0 and before - _sum() > 20.0 and _away() < 6.0, "投完彈才被打下來，炸彈照樣炸到原地不動的座機", "%d 枚，傷害 %.0f，座機離原地 %.1f 公尺" % [out, before - _sum(), _away()])
