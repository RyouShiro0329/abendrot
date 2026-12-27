extends "res://tests/battle_case.gd"
# 地圖做完要實際走一趟（主人 2026-12-18 定的規則）：不會被打的座機從每一個登陸點上岸、沿道路走到每一個作戰目標旁邊，一路不能卡住。
# 用遊戲的擋路判定（battle/mover.gd）一步一步算，每步 1/30 秒；走不動時往兩側各閃一下，跟真人一樣，連續 20 秒沒有前進才算卡住。
# 走的路包含所有平交道、橋與陸橋。同一段路（同一個方向）只走一次：不同目標的路大半重疊，全部重走要三分多鐘，走過的路不會變。

const DT := 1.0 / 30.0
var me: Unit
var _seen := {}                   # 走過的路段（起點、終點）

func cases() -> void:
	bt._ended = true
	bt.set_process(false)
	me = bt.player
	var goals := []
	for m in bt.mission.objectives:
		for at: Vector3 in m.spots:
			goals.append([m.name, Vector2(at.x, at.z)])
	var bad := []
	var total := 0.0
	var n := 0
	var far := 0.0
	for d: Dictionary in bt.map.info.dz:
		var from := Vector2(d.p[0], d.p[1])
		for g: Array in goals:
			var path := RoadNet.path(from, g[1])
			n += 1
			if path.is_empty():
				bad.append("%s→%s 沒有路" % [d.n, g[0]])
				continue
			far = maxf(far, path[-1].distance_to(g[1]))
			var got := [0.0, Vector2.INF]
			for leg: PackedVector2Array in _fresh(from, path):
				got = _walk(leg[0], leg.slice(1))
				total += got[0]
				if got[1] != Vector2.INF:
					break
			if got[1] != Vector2.INF:
				bad.append("%s→%s 卡在 (%.0f, %.0f)" % [d.n, g[0], got[1].x, got[1].y])
	var off := []
	var last := 0
	for g: Array in goals:                       # 最後一段：路的盡頭往目標直走，走到 30 公尺內
		var path := RoadNet.path(Vector2(bt.map.info.dz[0].p[0], bt.map.info.dz[0].p[1]), g[1])
		if path.is_empty() or path[-1].distance_to(g[1]) < 30.0:
			continue
		last += 1
		var near: Vector2 = g[1] + (path[-1] - (g[1] as Vector2)).limit_length(28.0)
		var got := _walk(path[-1], PackedVector2Array([near]))
		if got[1] != Vector2.INF:
			off.append("%s：從 (%.0f, %.0f) 走到 (%.0f, %.0f) 停住，離目標 %.0f 公尺" % [g[0], path[-1].x, path[-1].y, got[1].x, got[1].y, (got[1] as Vector2).distance_to(g[1])])
	say(off.is_empty(), "離開道路後走得到每個作戰目標旁邊", "%d 處不在路邊%s" % [last, "" if off.is_empty() else "　" + "　".join(off)])
	say(n > 0 and bad.is_empty(), "從每個登陸點沿路走到每個作戰目標都走得到", "%d 條路線、不重複的路共走 %.1f 公里，路的盡頭離目標最遠 %.0f 公尺%s" % [n, total / 1000.0, far, "" if bad.is_empty() else "　" + "　".join(bad.slice(0, 10))])

## 這條路線裡還沒走過的幾段；每段從前一個路口開始走，接得上之前走過的路
func _fresh(from: Vector2, path: PackedVector2Array) -> Array[PackedVector2Array]:
	var all := PackedVector2Array([from])
	all.append_array(path)
	var out: Array[PackedVector2Array] = []
	var open := false
	for k in range(1, all.size()):
		var key := [all[k - 1].snapped(Vector2.ONE * 0.1), all[k].snapped(Vector2.ONE * 0.1)]
		if _seen.has(key):
			open = false
			continue
		_seen[key] = true
		if not open:
			out.append(PackedVector2Array([all[k - 1]] if k < 2 else [all[k - 2], all[k - 1]]))
			open = true
		out[-1].append(all[k])
	return out

func _walk(from: Vector2, path: PackedVector2Array) -> Array:
	me.pos = Vector3(from.x, Gfx.height(from.x, from.y), from.y)
	me.last_pos = me.pos
	me.vel = Vector3.ZERO
	var gone := 0.0
	var i := 0
	var best := INF
	var idle := 0
	while i < path.size():
		var at := Vector2(me.pos.x, me.pos.z)
		var left := at.distance_to(path[i])
		if left < 4.0:
			i += 1
			best = INF
			idle = 0
			continue
		if left < best - 0.3:
			best = left
			idle = 0
		else:
			idle += 1
		if idle > 600:
			return [gone, at]
		var dir := (path[i] - at).normalized()
		if idle > 20:                                    # 被擋住：左右輪流閃，越閃越開
			dir = dir.rotated((1.2 if (idle / 60) % 2 == 0 else -1.2) * (1.0 if idle % 60 < 45 else 0.0))
		_go(dir)
		gone += at.distance_to(Vector2(me.pos.x, me.pos.z))
	return [gone, Vector2.INF]

## 照 player_control.gd 的 _move
func _go(dir: Vector2) -> void:
	var speed: float = PlayerControl.SPEED * (1.0 - 0.42 * bt.map.terrain_data.slow(me.pos.x, me.pos.z))
	me.vel = me.vel.lerp(Vector3(dir.x, 0, dir.y) * speed, minf(1.0, DT * 5.0))
	me.pos.x += me.vel.x * DT
	me.pos.z += me.vel.z * DT
	for i in Mover.block(me, 1.5, bt.map, bt.combat.units, DT):
		var p: Dictionary = bt.map.prop_info[i]
		bt.combat.hit_prop(i, Vector3(p.x, Gfx.height(p.x, p.z) + 1.2, p.z), 99.0, p.has("seg"), true)
