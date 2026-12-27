extends "res://tests/battle_case.gd"
# 地圖做完要實際走一趟（主人 2026-12-18 定的規則）：不會被打的座機從每一個登陸點上岸、沿道路走到每一個作戰目標旁邊，一路不能卡住。
# 用遊戲的擋路判定（battle/mover.gd）一步一步算，每步 1/30 秒；走不動時往兩側各閃一下，跟真人一樣，連續 20 秒沒有前進才算卡住。
# 走的路包含所有平交道、橋與陸橋。

const DT := 1.0 / 30.0
var me: Unit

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
			var got := _walk(from, path)
			total += got[0]
			if got[1] != Vector2.INF:
				bad.append("%s→%s 卡在 (%.0f, %.0f)" % [d.n, g[0], got[1].x, got[1].y])
	say(n > 0 and bad.is_empty(), "從每個登陸點沿路走到每個作戰目標都走得到", "%d 趟、共 %.1f 公里，路的盡頭離目標最遠 %.0f 公尺%s" % [n, total / 1000.0, far, "" if bad.is_empty() else "　" + "　".join(bad.slice(0, 10))])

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
