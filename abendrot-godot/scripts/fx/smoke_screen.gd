class_name SmokeScreen
extends Node3D
## 座機的煙幕：砲塔兩側各三枚煙霧彈「砰、砰、砰」打出去，落在七、八公尺外，在前方與兩側噴成一道煙牆；機身兩側的發煙筒同時一路冒煙，走到哪裡拖到哪裡。
## 正前方留一道縫，看得到要打的目標；擋在鏡頭和座機中間的煙由 Particles.see_through 變稀。
## 以前只有一小顆煙從機身正中央冒出來，被機體擋住，看不出有放煙幕（主人 2026-12-28 同意改）。這是有作用的煙，不算「沒必要的煙」。

const PALE := Color(0.65, 0.65, 0.61)
const AIM := [38.0, 72.0, 108.0]      # 三枚各往偏離正面幾度打
const BEATS := [0.0, 0.12, 0.25]      # 三枚各在第幾秒打出去：和「砰、砰、砰」同一個節奏（workbench/tools/cut_metal.py 的 smoke）
const FLIGHT := 0.6              # 飛幾秒落地
const POT := 0.17                # 落地後每幾秒噴一團
const SIDE := 0.14                # 機身兩側每幾秒噴一團

class Pot:
	var at: Vector3              # 落點
	var from := 0.0              # 第幾秒開始噴
	var next := 0.0

var fx: Fx
var _who: Unit
var _t := 0.0
var _long := 0.0
var _next := 0.0
var _pots: Array[Pot] = []
var _shots := []                 # 還沒打出去的：[第幾秒, 左右, 第幾枚]

## 放一次煙幕。sec＝遊戲上有作用的秒數：噴到快結束時停，最後一團剛好散掉
func launch(u: Unit, sec: float) -> void:
	_who = u
	_t = 0.0
	_long = sec
	_next = 0.15
	_pots.clear()
	_shots.clear()
	for k in AIM.size():
		for side: float in [-1.0, 1.0]:
			_shots.append([BEATS[k], side, k])

func _process(dt: float) -> void:
	if _who == null or not is_instance_valid(_who):
		return
	_t += dt
	while not _shots.is_empty() and _shots[0][0] <= _t:
		_fire(_shots.pop_front())
	var going := _t < _long - 1.4
	for p in _pots:
		if going and _t >= p.next and _t >= p.from:
			p.next = _t + POT
			_puff(p.at + Vector3(randf_range(-1.1, 1.1), 0.5, randf_range(-1.1, 1.1)), Vector3(randf_range(-0.7, 0.7), randf_range(0.9, 2.6), randf_range(-0.7, 0.7)), minf(1.0, 0.45 + (_t - p.from) * 0.5))
	if going and _who.alive and _t >= _next:
		_next = _t + SIDE
		for side: float in [-1.0, 1.0]:
			var out := _who.turret_point(Vector3(side * 3.0, 0.4, -0.6))
			var way := (_who.turret_point(Vector3(side * 4.0, 0.4, -0.9)) - out).normalized()
			_puff(out, way * randf_range(1.6, 2.6) + _who.vel * 0.25 + Vector3(0, randf_range(-0.5, 0.2), 0), 0.75)
	if _t > _long:
		_who = null
		_pots.clear()

## 打出一枚：發射口一小團火光與白煙，彈體拖著煙劃一道弧線
func _fire(s: Array) -> void:
	var side: float = s[1]
	var a := deg_to_rad(AIM[s[2]]) * side
	var from := _who.turret_point(Vector3(side * 1.9, 0.9, 0.3 - 0.35 * s[2]))
	var yaw := _who.aim_yaw + a
	var far := randf_range(7.0, 8.6)
	var to := Vector3(_who.pos.x + sin(yaw) * far, 0, _who.pos.z + cos(yaw) * far)
	to.y = Gfx.height(to.x, to.z) + 0.2
	var v := (to - from) / FLIGHT
	v.y += 0.5 * 18.0 * FLIGHT
	fx.light(from, 1.4)
	var flash := fx.dot(from + v.normalized() * 0.4, v * 0.1, 0.7, Color(1, 0.7, 0.35), 0.07, 3)
	flash.grow = 0.8
	for k in 3:
		var d := fx.dot(from, v.normalized() * randf_range(1.5, 4.5), randf_range(0.35, 0.6), Color(PALE, 0.9), randf_range(0.35, 0.6))
		d.grow = 1.8
		d.drag = 3.0
	var shell := fx.dot(from, v, 0.26, Color(0.2, 0.21, 0.19), FLIGHT)      # 彈體
	shell.gravity = -18.0
	shell.fade = false
	for k in 8:                      # 拖在後面的白煙：先算好每一段什麼時候出現在哪裡
		var t := FLIGHT * (k + 0.5) / 8.0
		var d := fx.dot(from + v * t + Vector3(0, -9.0 * t * t, 0), Vector3(0, 0.3, 0), 0.24, Color(PALE, 0.85), 0.5)
		d.delay = t
		d.grow = 1.6
	var p := Pot.new()
	p.at = to
	p.from = _t + FLIGHT
	_pots.append(p)

func _puff(at: Vector3, v: Vector3, size: float) -> void:
	var tone := 1.0 if randf() < 0.6 else 0.92
	var d := fx.dot(at, v + Vector3(0.45, 0, 0.25), 1.75 * size * randf_range(0.8, 1.2), Color(PALE.r * tone, PALE.g * tone, PALE.b * tone, 0.97), randf_range(1.9, 2.6))
	d.grow = 1.8
	d.drag = 0.7
