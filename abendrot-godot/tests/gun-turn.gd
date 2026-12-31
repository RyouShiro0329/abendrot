extends "res://tests/battle_case.gd"
# 露天的砲位要轉得過來（主人 2026-12-26：沙包後面的機槍、圓形砲坑裡的重榴彈砲，明明很空曠卻不會轉過來射）：
# 每種砲位從八個方向各站一次，等它轉過來開火，看有沒有真的打到座機。
# 只有混凝土砲廓的射口會限制射界（那種站在側面本來就打不到，是玩家該利用的弱點），所以砲廓反過來檢查：側面與背後不能開火。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。--part=fmg,sfh 只測這幾種（分組同時跑）。

## 代號 → [站多遠, 每個方向最多等幾秒]
const OPEN := {"fmg": [25.0, 9.0], "tbmg": [25.0, 9.0], "fv38": [30.0, 9.0], "pak40": [35.0, 16.0], "pak43": [40.0, 18.0], "flak88": [40.0, 14.0], "tbr35": [30.0, 14.0], "sfh": [45.0, 26.0]}
const CLOSED := {"c677": 40.0, "h669": 40.0, "r667": 40.0}

func cases() -> void:
	bt._ended = true
	var me: Unit = bt.player
	var all: Array = bt.combat.units.duplicate()
	var pick := {}
	for id: String in OPEN.keys() + CLOSED.keys():
		pick[id] = nearest(id)
	for id: String in OPEN.keys() + CLOSED.keys():
		if DevArgs.text("part") != "" and not DevArgs.text("part").split(",").has(id):
			continue
		var u: Unit = pick[id]
		if u == null:
			say(false, id, "地圖上沒有這種砲位")
			continue
		for v: Unit in all:                     # 只留這一座，別人的砲彈不會混進來
			if v != u and is_instance_valid(v):
				bt.combat.units.erase(v)
		if not bt.combat.units.has(u):
			bt.combat.units.append(u)
		var b: Object = bt.ai.brain(u)
		b.squad.fighting = true
		var line := []
		var turned := 0
		var fired := 0
		var struck := 0
		for i in 8:
			var a := TAU * i / 8.0
			var far: float = OPEN[id][0] if OPEN.has(id) else CLOSED[id]
			var p := u.pos + Vector3(sin(u.yaw + a), 0, cos(u.yaw + a)) * far
			me.place(p.x, p.z, u.yaw + a + PI)
			me.vel = Vector3.ZERO
			for k in me.parts:
				(me.parts[k] as Part).hp = (me.parts[k] as Part).max_hp
			u.aim_yaw = u.yaw                    # 每次都從朝正前方開始轉
			b.facing = NAN
			b.cooldown = 0.5
			b.shift_to = NAN
			bt.shots._shots.clear()
			bt.combat.last_hit = {}
			var hp := _hp(me)
			var t := 0.0
			var ok := false
			var shot := false
			var wait_left: float = b.cooldown
			while t < (float(OPEN[id][1]) if OPEN.has(id) else 8.0):
				await process_frame
				t += 1.0 / 30.0
				me.vel = Vector3.ZERO
				shot = shot or b.cooldown > wait_left + 0.5 or bt.shots._shots.any(func(s: Object) -> bool: return s.by == u)
				wait_left = b.cooldown
				var from: Vector3 = b.turret.global_position if b.turret else u.pos      # PaK 40 打兩發就往旁邊挪，要從砲現在的位置量
				ok = ok or absf(angle_difference(u.aim_yaw, atan2(me.pos.x - from.x, me.pos.z - from.z))) < 0.12
				if _hp(me) < hp - 0.5:
					break
			turned += int(ok)
			fired += int(shot)
			struck += int(_hp(me) < hp - 0.5)
			line.append("%d°%s" % [roundi(rad_to_deg(a)), ("打中 %.0f 秒" % t if _hp(me) < hp - 0.5 else ("開火沒中" if shot else ("只轉過來" if ok else "不動")))])
		var text := "　".join(line)
		if OPEN.has(id):
			say(turned == 8 and fired == 8 and struck >= 7, "%s 八個方向都轉得過來、打得到" % u.data.name, text)
		else:
			say(fired > 0 and fired <= 3, "%s 只打得到射口前面" % u.data.name, text)
		if b.spec.has("shift"):
			await _shoved(u, b)
		bt.combat.units.erase(u)

## 換過陣地的砲（PaK 40 往旁邊挪了幾公尺）：八個方向一樣要開得了火。以前砲架照基座的位置轉，差那一點就永遠對不準
func _shoved(u: Unit, b: EnemyAI.Brain) -> void:
	var me: Unit = bt.player
	for side: float in [-1.0, 1.0]:
		var dumb := []
		for i in 8:
			var a := TAU * i / 8.0
			var p := u.pos + Vector3(sin(u.yaw + a), 0, cos(u.yaw + a)) * 35.0
			me.place(p.x, p.z, u.yaw + a + PI)
			me.vel = Vector3.ZERO
			u.aim_yaw = u.yaw
			b.facing = NAN
			b.cooldown = 0.5
			b.shift_to = NAN
			b.shift_at = float(b.spec.shift) * side
			b.turret.position.x = b.turret_home.x + b.shift_at / 2.0
			bt.shots._shots.clear()
			var t := 0.0
			while t < 12.0 and not bt.shots._shots.any(func(s: Object) -> bool: return s.by == u):
				await process_frame
				t += 1.0 / 30.0
				me.vel = Vector3.ZERO
			if t >= 12.0:
				dumb.append("%d°" % roundi(rad_to_deg(a)))
		say(dumb.is_empty(), "%s 往%s挪了 %.0f 公尺，八個方向還是都開得了火" % [u.data.name, "右" if side < 0.0 else "左", float(b.spec.shift)], "不開火：%s" % ("沒有" if dumb.is_empty() else "、".join(dumb)))

func _hp(u: Unit) -> float:
	var s := 0.0
	for k in u.parts:
		s += maxf(0.0, (u.parts[k] as Part).hp)
	return s
