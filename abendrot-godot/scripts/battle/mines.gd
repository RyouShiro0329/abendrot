class_name Mines
extends Node
## 灘頭的地雷（位置規則照舊版 l1n.js，每次出擊重新擺）：
## 木樁障礙有三分之一在朝海那一側綁了地雷、斜木樁每根都有；崖腳前有一整排（谷口與固定間隔留缺口）；三個谷口的反戰車牆前各有幾顆。
## 座機踩到（1.6 公尺內）就爆：半徑 3.6 公尺、傷害 80（英系套件可以減傷）。地雷看不到，只有踩到才知道。


var combat: Combat
var fx: Fx
var map: GameMap
var factor := 1.0                # 傷害倍率（英系套件）
var spots: Array[Vector2] = []

func _in_draw(x: float, margin := 0.0) -> bool:
	return MapGeo.in_draw(x, margin)

func _near_unit(x: float, z: float) -> bool:
	for u in combat.units:
		if Vector2(u.pos.x - x, u.pos.z - z).length() < 6.0:
			return true
	return false

func _ready() -> void:
	if not MapGeo.mines.is_empty():          # 新圖：地雷的位置由地圖資料直接給（tools/map/build_map.py 擺障礙物時一起決定）
		for m: Array in MapGeo.mines:
			spots.append(Vector2(float(m[0]), float(m[1])))
		return
	for p: Dictionary in map.prop_info:        # 舊圖：照舊版的規則從障礙物推
		if str(p.kind) != "tree" or float(p.z) > -440.0 or _in_draw(float(p.x)):
			continue
		var hp := float(p.get("hp", 0))
		if is_equal_approx(hp, 30.0) and is_equal_approx(float(p.r), 0.3) and randf() < 0.33:
			spots.append(Vector2(float(p.x), float(p.z) - 1.2))
		elif is_equal_approx(hp, 40.0) and is_equal_approx(float(p.r), 0.5):
			spots.append(Vector2(float(p.x), float(p.z)))
	var x := -200.0
	while x < 200.0:
		var z := BeachAmbience.cliff(x) - 16.0
		if not _in_draw(x, 3.0) and fmod(x + 400.0, 48.0) >= 8.0 and not _near_unit(x, z):
			spots.append(Vector2(x, z + randf_range(-2.0, 2.0)))
		x += 5.0
	for d: Array in MapGeo.draws:
		var dx := float(d[0])
		var wall := BeachAmbience.cliff(dx) - 12.0
		var east := is_equal_approx(dx, 150.0)
		var spread := 30.0 if east else 2.0 * (38.0 if dx < 0.0 else 22.0) + 13.0
		for i in (6 if east else 8):
			var mx := dx + randf_range(-0.5, 0.5) * spread
			var mz := wall - (6.0 + randf() * 8.0 if east else 5.0 + randf() * 9.0)
			if absf(mx - dx) >= 4.0 and not _near_unit(mx, mz):
				spots.append(Vector2(mx, mz))

func _process(_dt: float) -> void:
	var player := combat.player
	if player == null or not player.alive or player.pos.z > MapGeo.cliff(player.pos.x) + 60.0 or not is_nan(player.ride_y):
		return
	for i in spots.size():
		var m := spots[i]
		if Vector2(player.pos.x - m.x, player.pos.z - m.y).length() < 1.6:
			spots.remove_at(i)
			var at := Vector3(m.x, Gfx.height(m.x, m.y) + 0.2, m.y)
			fx.boom(at, 1.1)
			fx.scorch(at, 1.6)
			Sound.i.boom(at, 1.0)
			combat.splash(player, at, 3.6, 80.0 * factor)
			combat.noted.emit(at + Vector3(0, 3, 0), "踩到地雷", "r")
			return
