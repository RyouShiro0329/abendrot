class_name CoastBlast
extends RefCounted
## 海岸砲（15 公分）與列車砲（28 公分）開火。主人 2026-12-30 要求重做。
## 和戰艦主砲同一種火雲（fx/naval_blast.gd，粒子種類 4：自己從火燒成煙），份量照單管重砲：
##   砲口先一閃，火柱往前衝出比砲管還長的一段；火球往四周翻、從外圍開始冷成棕色的煙；砲口外一圈煙環邊往前跑邊張開；
##   砲口風壓把砲廓前面的地面掃出一片往外推的塵土；火熄了之後，煙留在砲口前面慢慢往上散。
## 只管長相，聲音由叫它的人播。

const LENGTH := 5.4              # 火柱衝多遠（k＝1 時的公尺）

## at 砲口、dir 射向、ground 砲口正下方的地面、k＝大小（海岸砲、列車砲各多大見 gunfire.gd 的 COAST、RAIL）
static func fire(fx: Fx, at: Vector3, dir: Vector3, ground: Vector3, k := 1.0) -> void:
	NavalBlast._puff(fx, at + dir * 1.6 * k, dir * 8.0 * k, 5.2 * k, 0.9, 0.17, NavalBlast.POWDER, 3.0, 3.0)      # 那一閃
	for i in 7:                      # 火柱：越前面衝得越快，最後面那一團留在砲口，火才不會和砲管脫開
		var s := i / 6.0
		NavalBlast._puff(fx, at + dir * (0.4 + LENGTH * s) * k, dir * lerpf(5.0, 27.0, s) * k + _side(1.2 * s) * k, lerpf(1.5, 2.3, s) * k, lerpf(1.5, 1.7, s), randf_range(1.9, 2.6), NavalBlast.POWDER.darkened(randf() * 0.2), randf_range(0.38, 0.52), 5.0)
	for i in 7:                      # 前端翻成一群火雲
		var out := dir * randf_range(17.0, 23.5) + _side(7.0)
		out.y = absf(out.y) * 0.8
		NavalBlast._puff(fx, at + (dir * (LENGTH + randf_range(-0.6, 1.4)) + _side(1.1)) * k, out * k, randf_range(1.6, 2.4) * k, 1.6, randf_range(2.1, 3.0), NavalBlast.POWDER.darkened(randf() * 0.24), randf_range(0.34, 0.48), 4.6)
	for i in 8:                      # 砲口旁邊往四周翻的火雲
		var out := (dir * 0.8 + _side(1.0).normalized()) * randf_range(7.0, 14.0) * k
		out.y = absf(out.y)
		NavalBlast._puff(fx, at + dir * randf_range(0.6, 3.4) * k, out, randf_range(1.4, 2.2) * k, 1.6, randf_range(2.2, 3.2), NavalBlast.POWDER.darkened(randf() * 0.24), randf_range(0.26, 0.42), 3.8)
	var right := dir.cross(Vector3.UP).normalized()
	var up := right.cross(dir)
	for i in 12:                     # 煙環
		var a := TAU * i / 12.0
		NavalBlast._puff(fx, at + dir * 2.2 * k, (right * cos(a) + up * sin(a)) * 9.0 * k + dir * 15.0 * k, 1.1 * k, 1.5, randf_range(1.5, 2.1), NavalBlast.POWDER.lightened(randf() * 0.12), randf_range(0.34, 0.44), 3.2)
	for i in 14:                     # 沒燒完的發射藥，拖著光飛出去
		var d := fx.dot(at + dir * k, (dir + _side(0.42)) * randf_range(22.0, 52.0) * k, 0.13 * k, Color(1, 0.62, 0.24), randf_range(0.3, 0.75), 2)
		d.stretch = 9.0
		d.gravity = -9.0 * k
		d.drag = 1.5
	for i in 5:                      # 留在砲口前面的煙：順著風慢慢往上散
		var d := NavalBlast._puff(fx, at + (dir * randf_range(1.5, 6.0) + _side(1.2)) * k, Vector3(1.4, randf_range(1.2, 2.4), 0.5) * k, randf_range(2.6, 3.6) * k, 1.0, randf_range(3.2, 4.6), NavalBlast.POWDER.lerp(Color(0.6, 0.57, 0.52), randf_range(0.3, 0.6)), 0.0, 0.5)
		d.delay = randf_range(0.35, 0.8)
	if at.y - ground.y < 8.0 * k:    # 砲口風壓：往前扇形推出去的塵土
		var flat := Vector3(dir.x, 0, dir.z).normalized()
		for i in 34:                 # 圓心壓在地面上，只露出上半截，連成薄薄一片往外掃
			var far := randf()
			var way := flat.rotated(Vector3.UP, randf_range(-1.2, 1.2))
			var d := NavalBlast._puff(fx, ground + (way * randf_range(0.4, 3.0) + Vector3(0, -0.1, 0)) * k, (way * lerpf(3.0, 25.0, far) + Vector3(0, 0.35, 0)) * k, lerpf(1.3, 0.8, far) * k, 1.4, randf_range(1.1, 1.9), NavalBlast.SAND.darkened(randf() * 0.16), 0.0, 2.8)
			d.delay = randf_range(0.02, 0.1)

static func _side(k: float) -> Vector3:
	return Vector3(randf_range(-k, k), randf_range(-k, k), randf_range(-k, k))
