class_name NavalBlast
extends RefCounted
## 戰艦主砲的火光（muzzle、gust）、砲彈落地（strike）與落水（geyser）。主人 2026-12-29：「艦炮攻擊的特效可以弄有質感一點」。只管長相，什麼時候開砲、聲音怎麼播由叫它的人決定。
## 照 38 公分、16 吋艦砲齊射的照片與影片：
##   砲口：先一團白熱的氣體，往前衝出比砲管還長的火球，前端翻捲、從外圍開始冷成棕色的煙，火從煙的縫裡慢慢熄；砲口風壓同時把底下的海面壓平、吹起一片白霧。
##   落地：地面一閃，火球被掀起來的土吞掉；土柱往上直衝好幾層樓高、頂端散開往下掉，底下一圈塵土貼著地面滾出去。
## 每一團都是粒子種類 4（shaders/particle_common.gdshaderinc）：同一團自己從火燒成煙，不用火和煙各畫一套。

const POWDER := Color(0.5, 0.42, 0.35)          # 發射藥燒完的煙：帶棕色
const SOIL := Color(0.4, 0.33, 0.25)           # 掀起來的土
const SAND := Color(0.72, 0.62, 0.45)           # 貼地滾出去的沙塵
const SPRAY := Color(0.8, 0.85, 0.87)            # 海面吹起來的水霧

static func _puff(fx: Fx, at: Vector3, v: Vector3, size: float, grow: float, life: float, color: Color, burn: float, drag: float) -> Particles.Dot:
	var d := fx.dot(at, v, size, Color(color, burn), life, 4)
	d.grow = grow
	d.drag = drag
	return d

## 一根砲管噴出來的火。p 砲口、dir 砲管方向；k＝大小（1＝縮小後的 38 公分砲，砲管約 3 公尺長）
static func muzzle(fx: Fx, p: Vector3, dir: Vector3, k := 1.0) -> void:
	for i in 5:                      # 往前衝的火柱：越前面越大、越慢
		var s := i / 4.0
		_puff(fx, p + dir * (0.3 + 2.6 * s) * k, dir * lerpf(30.0, 17.0, s) * k, lerpf(0.9, 2.2, s) * k, lerpf(1.6, 2.1, s), randf_range(1.5, 2.1), POWDER.darkened(randf() * 0.18), randf_range(0.26, 0.36), 5.5)

## 整座砲塔一起的部分：罩住砲口的白熱光團、往四周翻的火雲、噴出去的火星。side＝兩邊砲管中間那一點
static func gust(fx: Fx, side: Vector3, dir: Vector3, k := 1.0) -> void:
	_puff(fx, side + dir * 1.2 * k, dir * 6.0 * k, 3.4 * k, 0.9, 0.16, POWDER, 3.0, 3.0)
	for i in 7:
		var out := (dir * 1.1 + Vector3(randf_range(-1, 1), randf_range(-0.7, 1), randf_range(-1, 1)).normalized()) * randf_range(7.0, 15.0) * k
		_puff(fx, side + dir * randf_range(1.0, 3.4) * k, out, randf_range(1.3, 2.1) * k, 1.7, randf_range(1.6, 2.6), POWDER.darkened(randf() * 0.22), randf_range(0.18, 0.3), 4.2)
	for i in 9:                      # 沒燒完的發射藥，拖著光飛出去
		var d := fx.dot(side + dir * k, (dir + Vector3(randf_range(-1, 1), randf_range(-0.6, 0.8), randf_range(-1, 1)) * 0.4) * randf_range(18.0, 42.0) * k, 0.09 * k, Color(1, 0.62, 0.24), randf_range(0.25, 0.6), 2)
		d.stretch = 9.0
		d.gravity = -9.0
		d.drag = 1.6

## 砲口風壓把底下的海面壓平、吹起一片往外推的水霧。at＝砲口正下方的水面、out＝砲管朝哪邊（水平）
static func churn(fx: Fx, at: Vector3, out: Vector3, k := 1.0) -> void:
	for i in 11:
		var way := out.rotated(Vector3.UP, randf_range(-1.35, 1.35))
		var d := _puff(fx, at + way * randf_range(0.3, 2.6) * k + Vector3(0, 0.12, 0), way * randf_range(5.0, 10.0) * k + Vector3(0, 0.35, 0), randf_range(0.7, 1.3) * k, 1.5, randf_range(0.9, 1.7), SPRAY.darkened(randf() * 0.1), 0.0, 3.0)
		d.delay = 0.05

## 一噸重的高爆彈砸在地上。p 落點（地面高度）、k＝大小（1＝土柱約 30 公尺高）。
## solid＝直接打中工事：砲彈鑽進混凝土裡才炸，沒有土可以掀，所以沒有土柱；後面的塵土、碎塊是工事自己垮下來的（fx/collapse.gd），和在戰場上打垮它看到的一樣
static func strike(fx: Fx, p: Vector3, k := 1.0, solid := false) -> void:
	_puff(fx, p + Vector3(0, 3.0, 0) * k, Vector3(0, 4.0, 0) * k, 10.0 * k, 0.6, 0.17, SOIL, 3.0, 2.0)
	fx.light(p + Vector3(0, 3.0, 0), 9.0)
	fx.jolt(p, 1.2, 240.0)
	for i in 6:                      # 火球：衝起來，很快被土蓋過去
		_puff(fx, p + Vector3(randf_range(-2.5, 2.5), randf_range(1.5, 4.0), randf_range(-2.5, 2.5)) * k, Vector3(randf_range(-9, 9), randf_range(8, 20), randf_range(-9, 9)) * k, randf_range(4.0, 6.5) * k, 1.0, randf_range(1.6, 2.4), SOIL.darkened(randf() * 0.3), randf_range(0.22, 0.36), 3.0)
	if solid:
		return
	for i in 16:                     # 土柱：一團接一團往上頂，連成一根；底下粗、頂端散開
		var s := i / 15.0
		var d := _puff(fx, p + Vector3(randf_range(-2.0, 2.0), 1.0 + 5.0 * s, randf_range(-2.0, 2.0)) * k, Vector3(randf_range(-3.2, 3.2) * (0.4 + s), lerpf(6.0, 42.0, s) * randf_range(0.92, 1.08), randf_range(-3.2, 3.2) * (0.4 + s)) * k, lerpf(6.4, 4.6, s) * k, lerpf(0.7, 1.7, s), lerpf(2.4, 3.6, s) * randf_range(0.9, 1.1), SOIL.darkened(randf() * 0.25), 0.0, 0.9)
		d.gravity = -9.0 * k
	for i in 16:     # 拋得最高的土塊：畫著弧線往四周掉
		var a := randf() * TAU
		var out := randf_range(3.0, 13.0) * k
		var d := fx.dot(p + Vector3(0, 2.0, 0) * k, Vector3(cos(a) * out, randf_range(20.0, 40.0) * k, sin(a) * out), randf_range(0.5, 1.3) * k, SOIL.darkened(randf_range(0.1, 0.45)), randf_range(2.2, 3.2))
		d.gravity = -17.0 * k
		d.drag = 0.2
	for i in 14:     # 貼著地面滾出去的一圈塵土
		var a := TAU * (i + randf() * 0.7) / 14.0
		_puff(fx, p + Vector3(cos(a), 0.5, sin(a)) * 2.0 * k, Vector3(cos(a) * 24.0, randf_range(0.8, 2.2), sin(a) * 24.0) * k, randf_range(2.2, 3.4) * k, 1.6, randf_range(1.6, 2.6), SAND.darkened(randf() * 0.2), 0.0, 2.4)
	for i in 4:                      # 散得很慢的殘煙，順著風斜過去
		var d := _puff(fx, p + Vector3(randf_range(-3, 3), randf_range(5, 14), randf_range(-3, 3)) * k, Vector3(2.4, randf_range(1.5, 3.0), 0.6), randf_range(5.0, 7.0) * k, 0.9, randf_range(4.0, 5.5), SOIL.lerp(Color(0.4, 0.38, 0.36), 0.5), 0.0, 0.4)
		d.delay = randf_range(0.5, 1.0)
	fx.scorch(p, 7.0 * k)

## 砲彈落在水裡：水柱往上直衝，頂端散成水霧再垮下來，底下一圈白浪推出去。k＝大小（1＝約 12 公尺高）、wall＝旁邊有船的那個方向（浪花不往那邊推，不然會穿進船艙）
static func geyser(fx: Fx, at: Vector3, k := 1.0, wall := Vector3.ZERO) -> void:
	for i in 12:
		var s := i / 11.0
		var d := _puff(fx, at + Vector3(randf_range(-0.6, 0.6), 0.4 + 1.2 * s, randf_range(-0.6, 0.6)) * k, Vector3(randf_range(-0.9, 1.1) * (0.3 + s), lerpf(4.0, 19.0, s) * randf_range(0.92, 1.08), randf_range(-0.9, 0.9) * (0.3 + s)) * k, lerpf(2.3, 1.6, s) * k, lerpf(0.5, 1.5, s), lerpf(1.3, 2.3, s) * randf_range(0.9, 1.1), SPRAY.lightened(randf() * 0.25), 0.0, 0.5)
		d.gravity = -11.0 * k
	for i in 10:
		var a := TAU * (i + randf() * 0.7) / 10.0
		var way := Vector3(cos(a), 0, sin(a))
		way = (way - wall * maxf(0.0, way.dot(wall) + 0.2)).normalized()
		_puff(fx, at + (way + Vector3(0, 0.2, 0)) * k, (way * 7.0 + Vector3(0, randf_range(0.5, 1.2), 0)) * k, randf_range(0.9, 1.4) * k, 1.4, randf_range(0.9, 1.5), SPRAY.lightened(randf() * 0.2), 0.0, 2.2)
	for i in 24:                     # 甩出去的水珠
		var a := randf() * TAU
		var d := fx.dot(at + Vector3(0, 1.0, 0) * k, Vector3(cos(a) * randf_range(1.0, 5.0), randf_range(9.0, 20.0), sin(a) * randf_range(1.0, 5.0)) * k, randf_range(0.12, 0.35) * k, Impact.FOAM, randf_range(1.2, 2.2))
		d.gravity = -13.0 * k
