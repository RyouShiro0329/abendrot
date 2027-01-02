class_name RigBlast
extends RefCounted
## 座機「真正的改裝」兩種主砲的開火與裝填特效（T-049）：甲的 57 公釐彈匣砲、乙的 21 公分砲。
## 21 公分砲的火雲用海岸砲那一套（fx/coast_blast.gd），另外加這門砲自己的：雙室制退器往兩側斜後方噴的火、四隻腳邊被震起來的塵土、
## 開閂時砲尾和砲口冒出來的殘煙、退出來的空藥筒還在冒煙。57 公釐用火砲的共用骨架（fx/gunfire.gd），連打的時候煙少一點，才不會擋住準星。
## 只管長相，聲音由叫它的人播。

const HEAVY := 1.15              # 21 公分砲的火有多大（海岸砲 15 公分 1.5、列車砲 28 公分 2.2；玩家就站在旁邊看，不能再大，會整片蓋住畫面）
const BAFFLES := [0.32, 0.61]    # 制退器兩個側孔離砲口多遠
const FUMES := Color(0.66, 0.63, 0.57)

## 21 公分砲開火。at 砲口、dir 射向、feet＝四隻腳踩的地方
static func heavy(fx: Fx, at: Vector3, dir: Vector3, feet: Array[Vector3]) -> void:
	var ground := Vector3(at.x, Gfx.height(at.x, at.z), at.z)
	CoastBlast.fire(fx, at, dir, ground, HEAVY)
	Gunfire._star(fx, at + dir * 0.8, 6.5, 0.07)
	var right := dir.cross(Vector3.UP).normalized()
	for s: float in [-1.0, 1.0]:
		for back: float in BAFFLES:
			var way := (right * s - dir * 0.16).normalized()
			var from := at - dir * back + right * s * 0.25
			Gunfire._star(fx, from + way * 0.5, 2.4, 0.06)
			for i in 5:              # 側噴的火：貼著孔口最亮，越遠越大、冷成煙
				var far := i / 4.0
				var d := NavalBlast._puff(fx, from + way * (0.2 + 1.5 * far), way * lerpf(5.0, 19.0, far) + Vector3(0, randf_range(0.0, 1.4), 0), lerpf(0.45, 0.9, far), 1.5, randf_range(0.6, 0.95), NavalBlast.POWDER.lightened(randf() * 0.15), randf_range(0.34, 0.5), 5.2)
				d.gravity = 0.4
			Gunfire._embers(fx, from, way, 3, 20.0)
	if at.y - ground.y < 8.0:        # 側噴打到地面，往兩邊掃出去的塵土
		for s: float in [-1.0, 1.0]:
			for i in 7:
				var way := Vector3(right.x * s, 0, right.z * s).rotated(Vector3.UP, randf_range(-0.7, 0.7))
				var d := NavalBlast._puff(fx, ground + way * randf_range(0.8, 2.4) - dir * 0.5, way * randf_range(6.0, 16.0) + Vector3(0, 0.3, 0), randf_range(0.9, 1.4), 1.5, randf_range(1.0, 1.7), NavalBlast.SAND.darkened(randf() * 0.16), 0.0, 3.0)
				d.delay = randf_range(0.04, 0.12)
	for p in feet:                   # 後座力經過腿壓進地面
		fx.dust(p, 7, 1.0)
		fx.splinter(p, 2, Color(0.5, 0.42, 0.3), 2.6, 0.1)
	fx.jolt(at, 0.6 * HEAVY)
	fx.light(at, 12.0)

## 57 公釐彈匣砲開火。hot＝連打到第幾發（0 起算）：第一發煙最多，接著打的火光一樣、煙減半
static func auto57(fx: Fx, at: Vector3, dir: Vector3, hot := 0) -> void:
	var k := 0.82
	Gunfire._star(fx, at + dir * 0.35, 2.5)
	Gunfire._star(fx, at + dir * 1.1, 1.4, 0.06)
	for i in 7:                      # 火舌：制退器擋掉一半，往前的比較窄
		Gunfire._flame(fx, at + dir * randf_range(0.3, 1.3), dir * randf_range(5, 17) + Gunfire._jitter(0.7), randf_range(0.34, 0.66), randf_range(0.05, 0.12), 1.6, 7.0)
	for i in 3:
		Gunfire._flame(fx, at + dir * randf_range(0.6, 1.8), dir * randf_range(1, 3), randf_range(0.5, 0.8), randf_range(0.08, 0.14), 0.8, 4.0, Color(1, 0.55, 0.15))
	Gunfire._embers(fx, at, dir, 6, 26.0)
	var right := dir.cross(Vector3.UP).normalized()
	for s: float in [-1.0, 1.0]:
		var way := (right * s - dir * 0.3).normalized()
		Gunfire._star(fx, at - dir * 0.12 + way * 0.25, 0.9, 0.05)
		for i in 4:
			Gunfire._flame(fx, at - dir * 0.12 + way * 0.1 * i, way * randf_range(5, 10) + Gunfire._jitter(0.4), randf_range(0.24, 0.42), randf_range(0.05, 0.1), 1.6, 7.0)
		for i in (2 if hot == 0 else 1):
			Gunfire._puff(fx, at, way * randf_range(3, 5.5) + Vector3(0, randf_range(0.2, 0.8), 0), randf_range(0.4, 0.6), randf_range(0.6, 1.0), Color(0.7, 0.66, 0.58, 0.8), 2.3, 3.0, 0.05)
	for i in (6 if hot == 0 else 3):
		Gunfire._puff(fx, at + dir * randf_range(0.2, 2.2), dir * randf_range(0.8, 3.5) + Vector3(0.5, randf_range(0.1, 0.7), 0.2) + Gunfire._jitter(0.4), randf_range(0.5, 0.8), randf_range(0.9, 1.6), Color(0.72, 0.69, 0.63, 0.75), 2.1, 1.3, randf_range(0.08, 0.13))
	var ground := Vector3(at.x, Gfx.height(at.x, at.z), at.z)
	if at.y - ground.y < 4.5 and hot % 2 == 0:
		Gunfire._ring(fx, ground + dir * 1.2, 9, 6.0 * k, 0.45, 0.55)
	fx.light(at, 4.2)

## 開閂：砲膛裡的殘煙從砲尾湧出來。at 砲尾開口、out＝往後的方向、big＝21 公分砲
static func breech(fx: Fx, at: Vector3, out: Vector3, big: bool) -> void:
	var k := 1.0 if big else 0.42
	for i in (9 if big else 3):
		Gunfire._puff(fx, at + Gunfire._jitter(0.06 * k), out * randf_range(0.8, 2.6) * k + Vector3(randf_range(-0.2, 0.35), randf_range(0.25, 0.8), randf_range(-0.2, 0.2)), randf_range(0.24, 0.4) * k, randf_range(1.0, 1.9) * (1.0 if big else 0.5), Color(FUMES, 0.72), 2.3, 1.6, randf_range(0.0, 0.35) * k)

## 砲口留著的煙：打完以後還慢慢冒一陣子（每 0.12 秒左右叫一次，left＝還剩幾成）
static func barrel(fx: Fx, at: Vector3, dir: Vector3, left: float, big: bool) -> void:
	var k := 1.0 if big else 0.5
	Gunfire._puff(fx, at, dir * 0.35 + Vector3(randf_range(0.1, 0.4), randf_range(0.5, 1.0), randf_range(-0.1, 0.2)), randf_range(0.16, 0.26) * k, randf_range(0.9, 1.6) * (0.5 + 0.5 * left), Color(FUMES, 0.3 + 0.4 * left), 2.4, 0.7)

## 剛退出來、還在冒煙的空藥筒。mouth＝筒口
static func casing(fx: Fx, mouth: Vector3, big: bool) -> void:
	var k := 1.0 if big else 0.45
	Gunfire._puff(fx, mouth, Vector3(randf_range(0.0, 0.25), randf_range(0.3, 0.7), randf_range(-0.1, 0.1)), randf_range(0.10, 0.17) * k, randf_range(0.6, 1.1), Color(FUMES, 0.6), 2.2, 0.8)
