class_name Mines
extends Node
## 灘頭的地雷。位置由地圖資料給（tools/map/build_map.py 擺障礙物時一起決定）：
## 木樁障礙有一部分在朝海那一側綁了地雷、斜木樁每根都有；崖腳前有一整排（谷口與固定間隔留缺口）；谷口的反戰車牆前各有幾顆。
## 座機踩到（1.6 公尺內）就爆：半徑 3.6 公尺、傷害 80（英系套件可以減傷）。地雷看不到，只有踩到才知道。

var combat: Combat
var fx: Fx
var factor := 1.0                # 傷害倍率（英系套件）
var spots: Array[Vector2] = []

func _ready() -> void:
	for m: Array in MapGeo.mines:
		spots.append(Vector2(float(m[0]), float(m[1])))

func _process(_dt: float) -> void:
	var player := combat.player
	if player == null or not player.alive or player.pos.z > MapGeo.cliff(player.pos.x) + 60.0 or player.riding():
		return
	for i in spots.size():
		var m := spots[i]
		if Vector2(player.pos.x - m.x, player.pos.z - m.y).length() < 1.6:
			spots.remove_at(i)
			var at := Vector3(m.x, Gfx.height(m.x, m.y) + 0.2, m.y)
			fx.boom(at, 1.1)
			fx.scorch(at, 1.6)
			Sound.i.boom(at, 1.0)
			combat.splash(player, at, 3.6, 80.0 * factor, null, "地雷")
			combat.noted.emit(at + Vector3(0, 3, 0), "踩到地雷", "r")
			return
