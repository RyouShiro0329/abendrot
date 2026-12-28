extends "res://tests/battle_case.gd"
# 鐵路網（主人 2026-12-27：希望鐵路能夠四通八達）：
# 一、每一條線都連得到正線（沒有孤立的鐵軌），通到地圖邊緣的出口至少 5 個。
# 二、列車開得過去：彎道半徑幹線 45 公尺、側線 35 公尺以上（真實山區幹線最小 180、站內側線 140 公尺，地圖比例約四分之一），縱坡 3.5% 以內。
# 三、每條行車路線都從地圖邊緣走到地圖邊緣，中間不跳點；列車砲支線通到轉車台中心。
# 四、任何一段鐵軌都沒有埋進土裡或懸空（橋上除外）。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。

const NAMES := ["正線", "海岸線", "正線東三角", "正線西三角", "河西線", "河西線東三角", "機場線", "機場專用線", "列車砲支線", "東北線", "海岸砲台支線", "採石場支線", "車站側線", "卸貨場側線", "中砲兵側線"]

func cases() -> void:
	bt._ended = true
	var geo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/brv/map.json")).geo
	var tracks: Array = geo.tracks
	_joined(tracks)
	_grade(tracks, geo.bridges)
	_routes(geo)

func _p(q: Array) -> Vector2:
	return Vector2(q[0], q[1])

func _edge(p: Vector2) -> bool:
	return absf(p.x) > MapGeo.half_x - 5.0 or absf(p.y) > MapGeo.half_z - 5.0

func _joined(tracks: Array) -> void:
	var on := {0: true}
	var grew := true
	while grew:
		grew = false
		for i in tracks.size():
			if on.has(i):
				continue
			for j: int in on.keys():
				if _touch(tracks[i], tracks[j]):
					on[i] = true
					grew = true
					break
	var out := []
	var gates := 0
	var total := 0.0
	for i in tracks.size():
		var t: Array = tracks[i]
		for k in t.size() - 1:
			total += _p(t[k]).distance_to(_p(t[k + 1]))
		if not on.has(i):
			out.append(NAMES[i])
		gates += int(_edge(_p(t[0]))) + int(_edge(_p(t[-1])))
	say(out.is_empty() and gates >= 5 and tracks.size() == NAMES.size(), "每條鐵路都連得到正線", "%d 條、共 %.1f 公里，通往地圖外 %d 處%s" % [tracks.size(), total / 1000.0, gates, "" if out.is_empty() else "　孤立：" + "、".join(out)])

## 其中一條的端點貼在另一條上
func _touch(a: Array, b: Array) -> bool:
	for pair: Array in [[a, b], [b, a]]:
		for e: Vector2 in [_p(pair[0][0]), _p(pair[0][-1])]:
			for q: Array in pair[1]:
				if _p(q).distance_to(e) < 3.0:
					return true
	return false

func _grade(tracks: Array, bridges: Array) -> void:
	var line := []
	var bad := []
	var worst := [INF, 0.0]
	for i in tracks.size():
		var t: Array = tracks[i]
		var bend := INF
		var steep := 0.0
		for k in range(1, t.size() - 1):
			var turn := absf((_p(t[k]) - _p(t[k - 1])).angle_to(_p(t[k + 1]) - _p(t[k])))
			if turn > 0.0001:
				bend = minf(bend, (_p(t[k]).distance_to(_p(t[k - 1])) + _p(t[k + 1]).distance_to(_p(t[k]))) / 2.0 / turn)
		for k in range(0, t.size() - 6, 2):                  # 每 12～18 公尺量一次高低差
			var a := _p(t[k])
			var b := _p(t[k + 6])
			if absf(a.x) > MapGeo.half_x or absf(a.y) > MapGeo.half_z or absf(b.x) > MapGeo.half_x or absf(b.y) > MapGeo.half_z:
				continue
			if bridges.any(func(w: Array) -> bool: return Vector2(w[0], w[1]).distance_to(a) < float(w[4]) + 14.0 or Vector2(w[0], w[1]).distance_to(b) < float(w[4]) + 14.0):
				continue
			steep = maxf(steep, 100.0 * absf(Gfx.height(a.x, a.y) - Gfx.height(b.x, b.y)) / a.distance_to(b))
		worst = [minf(worst[0], bend), maxf(worst[1], steep)]
		line.append("%s 半徑 %.0f 縱坡 %.1f%%" % [NAMES[i], bend, steep])
		if bend < (35.0 if NAMES[i].ends_with("側線") else 45.0) or steep > 3.5:
			bad.append(NAMES[i])
	say(bad.is_empty(), "列車開得過去（彎道與縱坡）", "最急的彎半徑 %.0f 公尺、最陡 %.1f%%%s" % [worst[0], worst[1], "" if bad.is_empty() else "　不合格 %s：%s" % ["、".join(bad), "　".join(line)]])

func _routes(geo: Dictionary) -> void:
	var bad := []
	for r: Dictionary in MapGeo.routes:
		var q: Array = r.q
		var jump := 0.0
		var turn := 0.0
		for k in range(1, q.size()):
			jump = maxf(jump, _p(q[k]).distance_to(_p(q[k - 1])))
			if k < q.size() - 1:
				turn = maxf(turn, rad_to_deg(absf((_p(q[k]) - _p(q[k - 1])).angle_to(_p(q[k + 1]) - _p(q[k])))))
		if not _edge(_p(q[0])) or not _edge(_p(q[-1])) or jump > 8.0 or turn > 12.0:
			bad.append("%s（最大間隔 %.1f、折角 %.1f）" % [r.n, jump, turn])
	say(MapGeo.routes.size() >= 6 and bad.is_empty(), "行車路線從地圖邊走到地圖邊、中間沒有斷", "%d 條%s" % [MapGeo.routes.size(), "" if bad.is_empty() else "　不合格：" + "　".join(bad)])
	var c := Vector2(geo.turntable[0], geo.turntable[1])
	var g: Array = geo.gun_track
	var low := INF
	var high := -INF
	for i in 24:
		var a := TAU * i / 24.0
		var y := Gfx.height(c.x + cos(a) * 11.0, c.y + sin(a) * 11.0)
		low = minf(low, y)
		high = maxf(high, y)
	say(_p(g[-1]).distance_to(c) < 1.0 and high - low < 0.15, "列車砲支線通到轉車台，轉車台是平的", "軌道終點離中心 %.2f 公尺，圓盤高低差 %.2f 公尺" % [_p(g[-1]).distance_to(c), high - low])
