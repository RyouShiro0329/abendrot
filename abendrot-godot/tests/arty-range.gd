extends "res://tests/battle_case.gd"
# 砲兵的射程與安全距離（主人 2026-12-27：檢查所有砲兵的射程，要能合理覆蓋地圖，也要有安全範圍，範圍內不會直接開火）：
# 一、規格：每種曲射武器都有最大射程與安全距離，安全距離不小於「爆風半徑＋散布」（不會炸到自己）。
# 二、覆蓋：拿地圖上實際的陣地算，灘頭到北緣每一段都要有砲打得到，列車砲與重砲要蓋住幾乎整張圖。
# 三、實測：每種砲各站「安全距離內」「射程內」兩處，都有人回報座標，前者一發都不能打、後者要打。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。--part=mort,rock 只實測這幾種射擊方式（分組同時跑）。

const LOBBED := ["mort", "rock", "coast", "how"]

func cases() -> void:
	bt._ended = true
	var all: Array = bt.combat.units.duplicate()
	var guns := {}                             # 代號 → 地圖上所有這種砲
	for u: Unit in all:
		var s := Spec.of(u)
		if LOBBED.has(str(s.get("mode", ""))):
			var id := str(u.data.get("eid", u.data.get("mid", "")))
			if not guns.has(id):
				guns[id] = []
			guns[id].append(u)
	_specs(guns)
	_cover(guns)
	for id: String in guns:
		if DevArgs.text("part") == "" or DevArgs.text("part").split(",").has(str(Spec.of(guns[id][0]).mode)):
			await _fire(guns[id][-1], all)      # 取最後一座：重榴彈砲的甲陣地靠變電所供電，只留砲時會斷電

func _specs(guns: Dictionary) -> void:
	var line := []
	var bad := []
	for id: String in guns:
		var s := Spec.of(guns[id][0])
		var far := float(s.get("rng", 0.0))
		var near := float(s.get("min", 0.0))
		var he: Array = s.get("he", [14.8, 98.0])      # 重榴彈砲的爆風寫在戰區連動裡（theater.gd）：半徑 14.8、座標最多報錯 27
		var mode := "rail" if str(s.get("mv", "")) == "rail" else str(s.mode)
		var sc := float(s.get("sc", 27.0))
		var own := float(he[0]) + sc                    # 圓的散布（座標報錯、射擊指揮壞掉）
		if mode == "how":
			own += 2.0 * float(Scatter.SPREAD.how[1])    # 砲本身的散布最多兩個標準差（scatter.gd）
		elif Scatter.SPREAD.has(mode):
			own = float(he[0]) + 2.0 * float(Scatter.SPREAD[mode][1]) * sc
		line.append("%s %d～%d 公尺" % [s.n, near, far])
		if far <= near or near < own:
			bad.append("%s（安全距離 %d，自己的爆風加散布 %.0f）" % [s.n, near, own])
	say(bad.is_empty() and guns.size() >= 7, "每種砲兵都有射程與安全距離", "　".join(line) + ("" if bad.is_empty() else "　不合格：" + "、".join(bad)))

## 每 25 公尺取一點，算打得到的比例。海岸砲廓只算射口朝得到的方向
func _cover(guns: Dictionary) -> void:
	var bands := {"灘頭": [0, 0], "崖後到第二防線": [0, 0], "第二防線到機場": [0, 0], "北側": [0, 0]}
	var each := {}
	var land := 0
	for x in range(-690, 691, 30):
		for z in range(-930, 931, 30):
			if z < MapGeo.shore(x) + 20.0:
				continue
			land += 1
			var band := "灘頭" if z < MapGeo.cliff(x) else ("崖後到第二防線" if z < 100 else ("第二防線到機場" if z < 500 else "北側"))
			var any := false
			for id: String in guns:
				var ok := false
				for u: Unit in guns[id]:
					var s := Spec.of(u)
					var d := Vector2(x - u.pos.x, z - u.pos.z)
					if Spec.in_reach(s, d.length()) and (str(s.mode) != "coast" or absf(angle_difference(u.yaw, atan2(d.x, d.y))) <= float(s.arc)):
						ok = true
						break
				if ok:
					each[id] = int(each.get(id, 0)) + 1
					any = true
			bands[band][1] += 1
			bands[band][0] += int(any)
	var line := []
	var low := 100.0
	for b: String in bands:
		var pct: float = 100.0 * bands[b][0] / maxf(1.0, bands[b][1])
		low = minf(low, pct)
		line.append("%s %.0f%%" % [b, pct])
	say(low >= 99.0, "整張地圖都有砲兵打得到", "　".join(line))
	line = []
	for id: String in each:
		line.append("%s %d 座 %.0f%%" % [Spec.of(guns[id][0]).n, guns[id].size(), 100.0 * each[id] / land])
	var rail := 0.0
	for id: String in guns:
		if str(Spec.of(guns[id][0]).get("mv", "")) == "rail":
			rail = 100.0 * float(each.get(id, 0)) / land
	say(rail >= 90.0, "列車砲蓋得住整張地圖", "　".join(line))

func _fire(u: Unit, all: Array) -> void:
	var s := Spec.of(u)
	var b: Object = bt.ai.brain(u)
	var mates: Array = all.filter(func(v: Variant) -> bool: return is_instance_valid(v) and bt.ai.brain(v) and bt.ai.brain(v).squad == b.squad and str(Spec.of(v).get("mode", "")) == "how")
	bt.combat.units.clear()
	for v: Unit in (mates if str(s.mode) == "how" else [u]):
		bt.combat.units.append(v)
	# 指揮中樞留著：沒有它，後方砲兵的座標晚 6 秒才到（contact.gd 的 RELAY，由 tests/coast-battery.gd 檢查），這裡只看射程
	bt.combat.units.append_array(all.filter(func(v: Variant) -> bool: return is_instance_valid(v) and (v as Unit).scene_file_path.get_file().get_basename() in ["gefechtsstand", "radarstation"]))
	b.squad.fighting = true
	var me: Unit = bt.player
	var near := float(s.min)
	# 射程內的試射點：安全距離外 60 公尺（太遠要等很久才落地，這裡只看有沒有開火），射程很短的取中間
	var spots := [near * 0.6, minf(near + 60.0, (near + float(s.rng)) / 2.0)]
	var shots := [0, 0]
	var rail: RailGun = bt.ai.rail_gun if bt.ai.rail_gun.owns(u) else null      # 列車砲開上轉車台才打（tests/rail-gun.gd）
	if rail:
		rail.skip_ride()
	for i in 2:
		var at := _spot(u, spots[i])
		me.place(at.x, at.z, 0.0)
		me.vel = Vector3.ZERO
		for k in me.parts:
			(me.parts[k] as Part).hp = (me.parts[k] as Part).max_hp
		u.aim_yaw = atan2(at.x - u.pos.x, at.z - u.pos.z)      # 先朝著座機，只檢查射程（轉不轉得過來由 gun-turn.gd 檢查）
		b.cooldown = 0.5
		if rail:
			u.yaw = u.aim_yaw
			rail._elev = RailGun.LAY
			rail.reload = 0.5
		b.squad.fighting = str(s.mode) != "how"                # 重榴彈砲只看曲射，不算放平直射
		bt.theater._arty = 0.5
		bt.rockets._shells.clear()
		for f in roundi(9.0 * 30.0):
			await process_frame
			me.vel = Vector3.ZERO
			bt.ai.force_report()
			shots[i] = maxi(shots[i], bt.rockets._shells.size())
	say(shots[0] == 0 and shots[1] > 0, "%s 安全距離內不開火、射程內會打" % s.n, "離 %d 公尺（安全距離 %d）打 %d 發　離 %d 公尺打 %d 發" % [spots[0], near, shots[0], spots[1], shots[1]])

## 離砲位 d 公尺、不在水裡的點；海岸砲廓取射口正前方
func _spot(u: Unit, d: float) -> Vector3:
	var best := u.pos + Vector3(sin(u.yaw), 0, cos(u.yaw)) * d
	if str(Spec.of(u).mode) == "coast":
		return best
	for i in 16:
		var a := u.yaw + TAU * i / 16.0
		var p := u.pos + Vector3(sin(a), 0, cos(a)) * d
		if absf(p.x) < 680.0 and p.z > MapGeo.shore(p.x) + 30.0 and p.z < 930.0:
			return p
	return best
