class_name Beam
extends RefCounted
## 第四代的電能武器長什麼樣子：軌道砲（電磁加速，一道白青色直線）、光束砲（一直照著的光束）、充能時砲口的聚光、瞄準用的紅色雷射。照舊版 game.js 的 beamFx() 與 bossAI()。

const CYAN := Color(0.55, 1.0, 0.95)

## 從 a 到 b 畫一條光：一節一節的短光條接起來
static func _line(fx: Fx, a: Vector3, b: Vector3, color: Color, width: float, life: float) -> void:
	var way := b - a
	var n := clampi(ceili(way.length() / 2.5), 1, 40)
	var dir := way.normalized()
	for i in n:
		var d := fx.dot(a + way * ((i + 0.5) / n), dir, width, color, life, 2)
		d.stretch = way.length() / n / width * 0.9
		d.fade = false

static func laser(fx: Fx, a: Vector3, b: Vector3, dt: float) -> void:
	_line(fx, a, b, Color(1, 0.15, 0.1), 0.05, dt * 1.01)

static func glow(fx: Fx, at: Vector3, size: float, dt: float) -> void:
	fx.dot(at, Vector3.ZERO, size, CYAN, dt * 1.01, 3).fade = false

static func ray(fx: Fx, a: Vector3, b: Vector3, dt: float) -> void:
	_line(fx, a, b, CYAN, 0.3, dt * 1.01)
	_line(fx, a, b, Color.WHITE, 0.12, dt * 1.01)

## 軌道砲開火：電弧與白光，沒有火藥的火球
static func rail(fx: Fx, at: Vector3, dir: Vector3, reach: float) -> void:
	for i in 4:
		_line(fx, at, at + dir * reach, Color(0.75, 1, 1), 0.14, 0.18 + i * 0.05)
	fx.dot(at, Vector3.ZERO, 2.4, CYAN, 0.12, 1).fade = false
	fx.sparks(at, 24, dir)
	fx.light(at, 6.0)
	fx.smoke(at, 10, 1.2, Color(0.7, 0.72, 0.72), 1.6)
