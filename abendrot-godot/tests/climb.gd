extends "res://tests/battle_case.gd"
# 座機不會走進去就出不來（主人 2026-12-26 回報：走下反戰車壕就卡死）：壕溝每 12 公尺從溝底往兩岸走都要上得來、海崖照樣擋得住、
# 全圖隨機走進各種地方之後都走得開。直接用遊戲的擋路判定（battle/mover.gd）一步一步算，每步 1/30 秒。

const DITCH := [[Vector2(-640, 60), Vector2(-520, 30), Vector2(-330, 70)], [Vector2(-270, 60), Vector2(-120, 105), Vector2(-30, 95)], [Vector2(30, 100), Vector2(150, 135), Vector2(170, 138)], [Vector2(210, 150), Vector2(290, 200)]]   # 照 tools/map/plan.py 的 DITCH
const DT := 1.0 / 30.0
var me: Unit

func cases() -> void:
	bt._ended = true
	me = bt.player
	bt.set_process(false)
	var t: TerrainData = bt.map.terrain_data
	# 一、反戰車壕
	var stuck := []
	var n := 0
	var slowest := 0.0
	for line: Array in DITCH:
		for i in line.size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			var steps := int(a.distance_to(b) / 12.0)
			for k in steps:
				var p := a.lerp(b, (k + 0.5) / steps)
				var out := (b - a).normalized().orthogonal()
				for side: float in [1.0, -1.0]:
					n += 1
					_stand(p)
					var sec := 0.0
					while sec < 12.0 and _off(p, out * side) < 8.0:
						_go(out * side)
						sec += DT
					slowest = maxf(slowest, sec)
					if sec >= 12.0:
						stuck.append("%s 往 %s 只走了 %.1f" % [p.round(), (out * side).snapped(Vector2(0.1, 0.1)), _off(p, out * side)])
	say(stuck.is_empty(), "反戰車壕全線：從溝底往兩岸都上得來", "%d 次，最慢 %.1f 秒；上不來的 %d 次 %s" % [n, slowest, stuck.size(), str(stuck.slice(0, 6))])
	# 主人卡住的地方：八個方向
	var far := []
	for k in 8:
		var p := Vector2(-420, 47)
		_stand(p)
		var dir := Vector2.RIGHT.rotated(k * PI / 4.0)
		for i in 240:
			_go(dir)
		far.append(snappedf(_off(p, dir), 0.1))
	say(far.min() > 8.0, "主人回報卡住的位置（M10 的壕溝）：八個方向都走得出來", "8 秒走了 %s 公尺" % str(far))
	# 混凝土海堤整段都要擋得住，只有中谷口的道路過得去（第 157 版開發時壕溝改成爬得上去，海堤跟著翻得過去，被整套測試抓到）
	var passed := []
	for x in range(int(MapGeo.seawall.x), int(MapGeo.seawall.y) + 1, 3):
		var z := MapGeo.shore(x) + MapGeo.tide(x)
		for side: float in [-0.4, 0.0, 0.4]:                  # 正對著走、斜著走都試
			_stand(Vector2(x, z - 10.0))
			for i in 200:
				_go(Vector2(side, 1).normalized())
				if me.pos.z > MapGeo.shore(me.pos.x) + MapGeo.tide(me.pos.x) + 6.0:
					if not MapGeo.in_draw(me.pos.x) and me.pos.x > MapGeo.seawall.x and me.pos.x < MapGeo.seawall.y:
						passed.append("%d→%d" % [x, int(me.pos.x)])
					break
	say(passed.is_empty() and MapGeo.seawall.y - MapGeo.seawall.x > 100.0, "混凝土海堤照樣翻不過去（中谷口以外）", "翻過去的 %s" % str(passed))
	# 二、海崖還是擋得住：崖腳每 5 公尺正對著崖往上走 8 秒。只算真的崖（往上 40 公尺內有 6 公尺以上標成陡坡；沒有的是規劃好的緩坡小徑，本來就走得上去）；
	# 被推到旁邊 12 公尺以外的不算，那是滑到谷口去了
	var over := []
	var cliffs := 0
	for x in range(-690, 700, 5):
		var z := MapGeo.cliff(x)
		if t.height(x, z + 30.0) - t.height(x, z - 4.0) < 7.0 or range(-4, 40).filter(func(i: int) -> bool: return t.steep(x, z + i)).size() < 6:
			continue
		cliffs += 1
		_stand(Vector2(x, z - 4.0))
		var h0 := t.height(x, z - 4.0)
		for i in 240:
			_go(Vector2(0, 1))
		var up := t.height(me.pos.x, me.pos.z) - h0
		if up > 6.0 and absf(me.pos.x - x) < 12.0:
			over.append([x, snappedf(up, 0.1)])
	say(cliffs > 20 and over.is_empty(), "海崖照樣爬不上去", "%d 處崖腳，爬上去的 %d 處 %s" % [cliffs, over.size(), str(over.slice(0, 8))])
	# 三、全圖隨機走：走 6 秒，之後要至少有一個方向走得開 8 公尺
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261226
	var trapped := []
	var walks := 0
	var began := Time.get_ticks_msec()
	while walks < 1500:
		var p := Vector2(rng.randf_range(-690, 690), rng.randf_range(-860, 940))
		if t.deep(p.x, p.y):
			continue
		walks += 1
		_stand(p)
		var d := Vector2.RIGHT.rotated(rng.randf() * TAU)
		for i in 180:
			_go(d)
		var here := Vector2(me.pos.x, me.pos.z)
		if not _free(here, here, d, 3):
			trapped.append(here.round())
	say(trapped.is_empty(), "全圖隨機走 1500 趟：沒有走進去就出不來的地方", "卡住 %d 處 %s（%.0f 秒）" % [trapped.size(), str(trapped.slice(0, 12)), (Time.get_ticks_msec() - began) / 1000.0])

## 從 at 出發，八個方向試著走離 home 8 公尺以上；都不行就從走得最遠的那一點再試（真人也會換方向繞出來），最多 tries 輪
func _free(home: Vector2, at: Vector2, d: Vector2, tries: int) -> bool:
	var best := at
	for k in 8:
		var dir := (-d).rotated(k * PI / 4.0)
		_stand(at)
		for i in 330:                 # 擠倒反戰車牆要 8 秒，所以給 11 秒
			_go(dir)
			if Vector2(me.pos.x, me.pos.z).distance_to(home) > 8.0:
				return true
		var got := Vector2(me.pos.x, me.pos.z)
		if got.distance_to(home) > best.distance_to(home) + 0.5:
			best = got
	return tries > 1 and best != at and _free(home, best, d, tries - 1)

func _stand(p: Vector2) -> void:
	me.pos = Vector3(p.x, Gfx.height(p.x, p.y), p.y)
	me.last_pos = me.pos
	me.vel = Vector3.ZERO

func _off(p: Vector2, dir: Vector2) -> float:
	return (Vector2(me.pos.x, me.pos.z) - p).dot(dir)

## 照 player_control.gd 的 _move：腳下越難走越慢，速度慢慢追上搖桿
func _go(dir: Vector2) -> void:
	var speed: float = PlayerControl.SPEED * (1.0 - 0.42 * bt.map.terrain_data.slow(me.pos.x, me.pos.z))
	me.vel = me.vel.lerp(Vector3(dir.x, 0, dir.y) * speed, minf(1.0, DT * 5.0))
	me.pos.x += me.vel.x * DT
	me.pos.z += me.vel.z * DT
	for i in Mover.block(me, 1.5, bt.map, bt.combat.wrecks, DT):
		var p: Dictionary = bt.map.prop_info[i]
		bt.combat.hit_prop(i, Vector3(p.x, Gfx.height(p.x, p.z) + 1.2, p.z), 99.0, p.has("seg"), true)
