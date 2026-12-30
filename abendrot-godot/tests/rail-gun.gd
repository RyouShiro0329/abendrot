extends "res://tests/battle_case.gd"
# 列車砲（主人 2026-12-27：一直沒被列車砲打過 → 開場開到轉車台、360 度砲擊、機場定時派偵察機觀測彈著；2026-12-29：也吃普通通報）：
# ride：開場沿鐵軌開到轉車台、全程貼著鐵軌、到定位前不開火也不派偵察機、站在前面不會被卡住。
# fire：灘頭、科勒維、機場、河西、聖阿芒五個方向都轉得過去、打得到；紅圈和實際落點一致、來得及走開；沒有人通報不開火、只有普通通報打得散又慢；安全距離內不開火。
# recon：偵察機定時派出而且只有一架、開始觀測彈著後開火、打下來又沒人通報就停火、待太久會返航；機場全毀、機庫沒電、列車砲被打掉或轉向架斷了都不派；沒有轉車台資料時照舊規則、不出錯。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。--part=ride|fire|recon 只跑一部分，不給就全跑。
# 列車砲、偵察機、砲彈都是照經過的時間算的，所以這裡直接一格一格往前推（_run_for），不等畫面，幾分鐘的作戰幾秒就跑完。

const DT := 1.0 / 30.0
var gun: RailGun
var recon: GunRecon
var field: Array[Unit] = []      # 機場設施
var fly := true                  # 要不要讓機場派偵察機
var told: Array[String] = []     # 出現過的橫幅

func cases() -> void:
	bt._ended = true
	gun = bt.ai.rail_gun
	recon = bt.gun_recon
	if gun.unit == null:
		say(false, "列車砲有接手", "找不到列車砲或轉車台資料")
		return
	for u: Unit in bt.combat.units.duplicate():      # 只留列車砲和機場，其他的不讓它們插手
		if bt.ai.brain(u).squad.name == "機場設施":
			field.append(u)
		elif u != gun.unit and bt.ai.brain(u).squad.name != "列車砲陣地發電機":      # 發電機房也要留：沒有它轉車台會變慢（gun-site.gd 另外測）
			bt.combat.units.erase(u)
	bt.events.set_process(false)
	bt.beach.set_process(false)
	bt.ai.set_process(false)
	recon.set_process(false)
	bt.rockets.set_process(false)
	bt.combat.announced.connect(func(text: String) -> void: told.append(text))
	var part := DevArgs.text("part")
	if part == "" or part == "ride":
		await _ride()
	if part == "" or part == "fire":
		await _fire()
	if part == "" or part == "recon":
		await _recon()

## 往前推幾秒；each 每一格叫一次，回傳 true 就提早停。回傳過了幾秒
func _run_for(s: float, each := Callable()) -> float:
	var n := roundi(s * 30.0)
	for i in n:
		bt.ai._step(DT)
		for u: Unit in bt.combat.units + bt.combat.wrecks:
			if is_instance_valid(u) and (u == gun.unit or u.data.get("air", false)):
				u._process(DT)
		if fly:
			recon._process(DT)
		bt.rockets._process(DT)
		for k in bt.player.parts:                       # 只看有沒有打到，不讓座機被打死
			var p: Part = bt.player.parts[k]
			p.hp = p.max_hp
		if each.is_valid() and each.call():
			return (i + 1) * DT
		if i % 120 == 119:
			await process_frame
	return n * DT

## 有人在觀測彈著
func _watched() -> void:
	bt.ai.contact.mark()
	bt.ai.spotting._last = bt.ai.now()

## 沒有人知道座機在哪裡
func _blind() -> void:
	bt.ai.contact.forget()
	bt.ai.spotting.stop()

static func _mean(list: Array) -> float:
	return list.reduce(func(a: float, x: float) -> float: return a + x, 0.0) / maxi(list.size(), 1)

func _put(x: float, z: float) -> void:
	bt.player.place(x, z, 0.0)
	bt.player.vel = Vector3.ZERO
	await process_frame

## 這句橫幅出現過，而且不會被「一般動靜不顯示」的規則藏掉（ui/message_filter.gd）
func _told(part: String) -> void:
	var hit := told.filter(func(t: String) -> bool: return t.contains(part))
	say(not hit.is_empty() and MessageFilter.shows(hit[0]), "玩家看得到橫幅「%s」" % part, hit[0] if not hit.is_empty() else "沒有出現")

## 離路線多遠
func _off_track(p: Vector2) -> float:
	return gun._on_track(gun._nearest(p)).distance_to(p)

# ───────────── 開到轉車台 ─────────────

func _ride() -> void:
	var u := gun.unit
	await _put(60.0, 760.0)
	bt.ai.grace = 0.0
	var t: Array = MapGeo.turntable
	var center := Vector2(t[0], t[1])
	say(Vector2(u.pos.x, u.pos.z).distance_to(center) > 100.0 and gun.phase == "roll", "開場停在路塹裡，不在轉車台上", "離轉車台 %.0f 公尺" % Vector2(u.pos.x, u.pos.z).distance_to(center))
	var worst := {"off": 0.0, "low": 9.0, "high": -9.0, "jump": 0.0, "fast": 0.0, "step": 0.0}
	var seen := {"last": u.pos, "speed": gun.speed}
	var took := await _run_for(150.0, func() -> bool:
		_watched()                                       # 就算有人觀測彈著也不能開火
		var fwd := Vector2(sin(u.yaw), cos(u.yaw))
		var root: Node3D = gun._root()
		for s: float in [-1.0, 1.0]:
			var p := Vector2(u.pos.x, u.pos.z) + fwd * s * RailGun.AXLE
			var along := gun._nearest(p)
			if along > 0.5 and along < gun._run[-1] - 0.5:      # 頭尾伸出路線外的那一組不比
				worst.off = maxf(worst.off, _off_track(p))
			if p.distance_to(center) > float(t[2]):
				var y := u.pos.y - sin(root.rotation.x) * s * RailGun.AXLE - Gfx.height(p.x, p.y)      # 轉向架底下離地面多高
				worst.low = minf(worst.low, y)
				worst.high = maxf(worst.high, y)
		worst.jump = maxf(worst.jump, u.pos.distance_to(seen.last))
		worst.fast = maxf(worst.fast, gun.speed)
		worst.step = maxf(worst.step, absf(gun.speed - float(seen.speed)))
		seen.last = u.pos
		seen.speed = gun.speed
		return gun.phase == "ready")
	say(gun.ready() and Vector2(u.pos.x, u.pos.z).distance_to(center) < 0.3, "開到轉車台正中央停穩", "花 %.0f 秒，離中心 %.2f 公尺" % [took, Vector2(u.pos.x, u.pos.z).distance_to(center)])
	say(worst.off < 0.3 and worst.low > 0.12 and worst.high < 0.6 and worst.jump < 0.12, "全程貼著鐵軌：不出軌、不漂浮、不穿地、不瞬移", "離鐵軌最多 %.2f 公尺，輪底高出地面 %.2f～%.2f 公尺（軌面 0.32），一格最多動 %.2f 公尺" % [worst.off, worst.low, worst.high, worst.jump])
	say(worst.fast > 2.0 and worst.fast < 3.0 and worst.step < 0.06, "起步煞車都慢，停下來沒有頓一下", "最快每秒 %.1f 公尺，速度一格最多變 %.3f" % [worst.fast, worst.step])
	_told("開上轉車台")
	say(gun.shots == 0 and recon.sent == 0, "到定位之前不開火、不派偵察機", "%d 發、%d 架" % [gun.shots, recon.sent])
	# 站在前面：退回半路，座機擋在鐵軌正中間，什麼都不按
	gun.phase = "roll"
	gun.at = gun._run[-1] * 0.4
	gun.speed = RailGun.SPEED
	gun._settle()
	var ahead := gun._on_track(gun.at + 14.0)
	await _put(ahead.x, ahead.y)
	var inside := [0.0]
	await _run_for(25.0, func() -> bool:
		var q: Vector3 = gun._root().global_transform.affine_inverse() * bt.player.pos
		if absf(q.z) < 10.9:
			inside[0] = maxf(inside[0], 1.63 - absf(q.x))
		return false)
	var free := _off_track(Vector2(bt.player.pos.x, bt.player.pos.z))
	say(inside[0] < 0.6, "站在前面會被車身推開，不會穿過去", "最深陷進車身 %.2f 公尺，最後離鐵軌中心 %.1f 公尺" % [inside[0], free])
	var here: Vector3 = bt.player.pos
	var out := Vector2(here.x, here.z)
	var side: Vector3 = gun._root().global_transform.basis.x.normalized() * signf((gun._root().global_transform.affine_inverse() * here).x)
	for i in 60:                                       # 往旁邊走兩秒，要走得開
		bt.player.vel = side * 5.4
		bt.player.last_pos = bt.player.pos
		bt.player.pos += bt.player.vel * DT
		Mover.block(bt.player, 1.5, bt.map, bt.combat.units, DT)
		bt.ai._step(DT)
	say(Vector2(bt.player.pos.x, bt.player.pos.z).distance_to(out) > 4.0, "被推開之後走得走", "兩秒走了 %.1f 公尺" % Vector2(bt.player.pos.x, bt.player.pos.z).distance_to(out))

# ───────────── 全方位砲擊 ─────────────

## 附近沒有樹和房子的點：砲彈斜著落下來，先撞到旁邊的樹就會炸在紅圈外面（那是對的，只是這裡要量準度）
func _open(p: Vector2) -> Vector2:
	for r in 12:
		for k in 8:
			var q := p + Vector2.from_angle(TAU * k / 8.0) * r * 10.0
			if q.y > MapGeo.shore(q.x) + 30.0 and not Array(bt.map.props_near(q.x, q.y, 2)).any(func(i: int) -> bool:
				var o: Dictionary = bt.map.prop_info[i]
				return o.kind != "flat" and Vector2(o.x, o.z).distance_to(q) < 30.0):
				return q
	return p

## 砲彈照現在的速度落到地面的位置。不能只記最後一刻在哪裡：直接打中座機（高 5.5 公尺）的那一發在半空就炸了，離紅圈中心會差好幾公尺
func _landing(m: Rockets.Shell) -> Vector3:
	var high := m.p.y - Gfx.height(m.p.x, m.p.z)
	var t := (m.v.y + sqrt(maxf(0.0, m.v.y * m.v.y + 19.6 * high))) / 9.8
	return m.p + Vector3(m.v.x, 0, m.v.z) * t

func _fire() -> void:
	var u := gun.unit
	fly = false
	gun.skip_ride()
	gun.phase = "ready"
	bt.ai.grace = 0.0
	var spots := {"灘頭": Vector2(-30, -740), "科勒維": Vector2(-150, -440), "機場": Vector2(-400, 360), "河西": Vector2(-560, 700), "聖阿芒": Vector2(100, 560), "東北": Vector2(420, 880)}
	var s: Dictionary = bt.ai.brain(u).spec
	for name: String in spots:
		var at := _open(spots[name])
		await _put(at.x, at.y)
		gun.reload = 0.0
		gun._pace = Vector3.ZERO
		var before := gun.shots
		var log := {"mark": Vector3.INF, "last": Vector3.INF, "from": Vector3.ZERO, "t": 0.0, "off": 9.0, "bridge": 9.0}
		await _run_for(80.0, func() -> bool:
			if gun.shots == before:
				_watched()
				log.from = gun._root().global_transform.basis.z
				return false
			if not gun.marks.list.is_empty():
				log.t = float(log.t) + DT
				log.mark = gun.marks.list[0].at
				log.last = _landing(gun.marks.list[0].shell)
				return false
			return true)
		var d := Vector2(at.x - u.pos.x, at.y - u.pos.z)
		var facing := absf(angle_difference(atan2(log.from.x, log.from.z), atan2(d.x, d.y)))
		var hit: Vector3 = log.last
		var away := Vector2(hit.x, hit.z).distance_to(at)
		var gap := Vector2(hit.x, hit.z).distance_to(Vector2(log.mark.x, log.mark.z))
		say(gun.shots == before + 1 and facing < 0.03 and away < float(Scatter.SPREAD.rail[1]) * 2.0 * float(s.sc) + 2.0 and gap < 4.0, "打得到%s（%d 公尺外）" % [name, d.length()],
			"轉過去朝向差 %.1f 度，落點離座機 %.1f 公尺，離紅圈中心 %.1f 公尺，紅圈亮了 %.1f 秒" % [rad_to_deg(facing), away, gap, log.t])
		say(gun.bridge != null and absf(angle_difference(gun.bridge.rotation.y, u.yaw)) < 0.01 and float(log.t) > 6.0, "鋼梁跟著轉、來得及走出紅圈（%s）" % name, "走出 %d 公尺要 %.1f 秒" % [s.he[0], float(s.he[0]) / 5.4])
	await _put(-30.0, -740.0)
	# 沒有任何人通報就不打；只有普通通報也會打，但是打得散、裝填更久（主人 2026-12-29：「列車砲也吃普通通報」）
	_blind()
	gun.reload = 0.0
	var n := gun.shots
	var yaw := u.yaw
	await _run_for(20.0)
	say(gun.shots == n and absf(angle_difference(u.yaw, yaw)) < 0.05, "沒有人通報就不開火", "20 秒打 %d 發，轉了 %.1f 度" % [gun.shots - n, rad_to_deg(absf(angle_difference(u.yaw, yaw)))])
	var far := {}
	var wait := {}
	for seen: bool in [true, false]:
		var miss := []
		var gaps := []
		for i in 60:                   # 每一發的偏離差很多（1～35 公尺），打太少發平均會亂跳
			n = gun.shots
			gun.reload = 0.0
			await _run_for(80.0, func() -> bool:
				if seen:
					_watched()
				else:
					bt.ai.spotting.stop()
					bt.ai.contact.mark()
				return gun.shots > n)
			gaps.append(gun.reload)
			var at: Vector3 = gun.marks.list[-1].at if not gun.marks.list.is_empty() else Vector3.INF
			miss.append(Vector2(at.x - bt.player.pos.x, at.z - bt.player.pos.z).length())
			bt.rockets._shells.clear()
		far[seen] = _mean(miss)
		wait[seen] = _mean(gaps)
	say(far[false] > far[true] * 1.25 and wait[false] > wait[true] * 1.3, "普通通報也會打，但打得散、裝填更久", "平均偏離：彈著觀測 %.0f、普通通報 %.0f 公尺；裝填 %.0f、%.0f 秒" % [far[true], far[false], wait[true], wait[false]])
	var near := Vector2(u.pos.x, u.pos.z) + Vector2(0, -1) * float(s.min) * 0.6
	await _put(near.x, near.y)
	n = gun.shots
	gun.reload = 0.0
	_blind()
	await _run_for(20.0, func() -> bool:
		_watched()
		return false)
	say(gun.shots == n, "安全距離內不開火", "離 %.0f 公尺（安全距離 %d），20 秒打 %d 發" % [near.distance_to(Vector2(u.pos.x, u.pos.z)), s.min, gun.shots - n])
	bt.rockets._shells.clear()

# ───────────── 偵察機 ─────────────

func _planes() -> int:
	return bt.combat.units.filter(func(v: Unit) -> bool: return v.alive and str(v.data.get("mid", "")) == "tv").size()

func _shoot_down() -> void:
	var p := recon.plane
	bt.combat.break_part(p.parts["prop"], Vector3.UP)
	p.mobile = false

func _recon() -> void:
	var u := gun.unit
	fly = true
	gun.skip_ride()
	gun.phase = "ready"
	_blind()
	bt.ai.grace = 0.0
	recon._wait = -1.0
	await _put(-30.0, -300.0)
	await seconds(1.0)                                     # 等戰區連動數好機場還剩哪些設施
	var most := [0]
	var n := gun.shots
	var early := [false]
	var first := await _run_for(30.0, func() -> bool: return recon.plane != null)
	say(recon.plane != null and first >= 11.0 and first <= 21.0, "到定位後機場派出偵察機", "%.0f 秒後" % first)
	if recon.plane == null:
		return
	var from := recon.plane.pos
	var strip := INF
	for f in field:
		strip = minf(strip, Vector2(f.pos.x - from.x, f.pos.z - from.z).length())
	say(from.distance_to(bt.player.pos) >= GunRecon.CLEAR and strip < 60.0, "從機場跑道起飛，不在座機眼前出現", "離座機 %.0f 公尺，離最近的機庫 %.0f 公尺" % [from.distance_to(bt.player.pos), strip])
	var fixed := await _run_for(60.0, func() -> bool:
		early[0] = early[0] or (gun.shots > n and not bt.ai.spotting.on())
		return bt.ai.spotting.on())
	say(bt.ai.spotting.on() and not early[0], "飛到座機上空開始觀測彈著", "起飛後 %.0f 秒" % fixed)
	var shot := await _run_for(60.0, func() -> bool: return gun.shots > n)
	say(gun.shots > n, "開始觀測後列車砲開火", "%.0f 秒後" % shot)
	say(Pointers.aircraft(bt.combat).any(func(a: Dictionary) -> bool: return a.unit == recon.plane), "畫面邊緣的紅色方位箭頭指得到偵察機", "離座機 %.0f 公尺" % recon.plane.pos.distance_to(bt.player.pos))
	_told("彈著觀測機自勒弗雷機場升空")
	_told("彈著觀測機在頭上盤旋")
	_told("陵寢列車砲開火")
	_shoot_down()
	await _run_for(2.0)
	var over: bool = not bt.ai.spotting.on()
	await _run_for(Contact.LOST)
	n = gun.shots
	gun.reload = 0.0
	await _run_for(50.0)
	say(over and gun.shots == n, "觀測機被打下來就沒有彈著觀測；沒有別人通報，10 秒後座標過期就停火", "之後 50 秒打 %d 發" % (gun.shots - n))
	var sent := recon.sent
	var again := await _run_for(60.0, func() -> bool: return recon.sent > sent)
	say(recon.sent == sent + 1 and again + 62.0 >= GunRecon.GAP[0] * bt.ai.command - 1.0 and again + 62.0 <= GunRecon.GAP[1] * bt.ai.command + 1.0, "隔一段時間再派下一架", "上一架被打下來後 %.0f 秒" % (again + 62.0))
	var plane := recon.plane
	var life := await _run_for(260.0, func() -> bool:
		most[0] = maxi(most[0], _planes())
		return recon.plane == null)
	say(recon.plane == null and recon.sent == sent + 1 and most[0] == 1 and _planes() == 0, "待太久會返航離場，同時只有一架", "起飛後 %.0f 秒離場，同時最多 %d 架" % [life, most[0]])
	await process_frame
	var off: bool = not is_instance_valid(plane) or (not bt.combat.units.has(plane) and not bt.combat.wrecks.has(plane) and not bt.ai._brains.has(plane) and not plane.visible and not plane.alive)
	say(off and not bt.ai.spotting.on(), "離場當下就不在戰場上、看不見，也沒有人觀測彈著", "")
	await seconds(EnemyAI.LINGER + 1.0)         # 晚幾秒才真的刪掉：半空中的砲彈、鎖定可能還記得它（EnemyAI.withdraw）
	say(not is_instance_valid(plane), "過 %.0f 秒真的刪掉" % EnemyAI.LINGER, "")
	await _blocked("機庫全部沒電就不派", func() -> void:
		for f in field:
			if f.parts.has("gen"):
				(f.parts["gen"] as Part).alive = false, func() -> void:
		for f in field:
			if f.parts.has("gen"):
				(f.parts["gen"] as Part).alive = true)
	await _blocked("機場設施全毀就不派", func() -> void:
		for f in field:                                    # 被打掉的單位會移出場上名單，戰區連動數的就是這份名單
			bt.combat.units.erase(f), func() -> void:
		for f in field:
			bt.combat.units.append(f))
	# 偵察機在天上時把轉向架打斷：停火、偵察機返航，之後不再派
	recon._wait = 0.0
	await _run_for(60.0, func() -> bool: return bt.ai.spotting.on())
	bt.combat.break_part(u.parts["bog"], Vector3.UP)
	n = gun.shots
	gun.reload = 0.0
	sent = recon.sent
	await _run_for(50.0)
	say(u.alive and gun.phase == "stuck" and gun.shots == n and (recon.plane == null or recon._home), "轉向架斷了：留在原地、停火、偵察機返航", "50 秒打 %d 發，階段 %s" % [gun.shots - n, gun.phase])
	_told("轉向架炸斷")
	await _run_for(120.0)
	say(recon.sent == sent and recon.plane == null, "轉向架斷了就不再派", "多派了 %d 架" % (recon.sent - sent))
	(u.parts["bog"] as Part).alive = true
	u.mobile = true
	gun.phase = "ready"
	bt.combat.break_part(u.parts["gun"], Vector3.UP)
	await _run_for(130.0)
	say(not u.alive and recon.sent == sent and gun.shots == n, "砲身打掉：喪失戰鬥能力、不開火、不派偵察機", "多派了 %d 架、打了 %d 發" % [recon.sent - sent, gun.shots - n])
	await _no_table()

func _blocked(what: String, off: Callable, on: Callable) -> void:
	off.call()
	await seconds(1.0)                                    # 戰區連動每 0.4 秒數一次還剩哪些設施
	recon._wait = 0.0
	var sent := recon.sent
	await _run_for(30.0)
	say(recon.sent == sent, what, "30 秒派了 %d 架" % (recon.sent - sent))
	on.call()
	await seconds(1.0)

## 地圖沒有轉車台資料：不接手、不出錯，照原本的規則停在原地打（別的小隊回報就會打）
func _no_table() -> void:
	var keep := [MapGeo.turntable, MapGeo.gun_track]
	MapGeo.turntable = []
	MapGeo.gun_track = []
	var u: Unit = bt.spawn("mob_ms", 250.0, 866.0, -PI / 2.0)
	bt.combat.units.append(u)
	bt.ai.join(u, bt.ai.new_squad("測試列車砲"))
	bt.ai.brain(u).squad.fighting = true
	bt.ai.brain(u).cooldown = 1.0
	bt.ai.rail_gun = RailGun.new()
	bt.ai.rail_gun.ai = bt.ai
	bt.rockets._shells.clear()
	var from := u.pos
	await _put(-30.0, -300.0)
	var most := [0]
	for i in 300:
		bt.ai.force_report()
		bt.ai._step(DT)
		recon._process(DT)
		most[0] = maxi(most[0], bt.rockets._shells.size())
	say(not bt.ai.rail_gun.owns(u) and not bt.ai.rail_gun.ready() and u.pos.distance_to(from) < 0.01 and most[0] > 0, "沒有轉車台資料時照舊規則、不出錯", "10 秒打 %d 發，移動 %.1f 公尺" % [most[0], u.pos.distance_to(from)])
	MapGeo.turntable = keep[0]
	MapGeo.gun_track = keep[1]
