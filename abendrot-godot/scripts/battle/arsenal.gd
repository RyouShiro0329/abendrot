class_name Arsenal
extends RefCounted
## 武器數值表（照舊版）。之後做整備與改裝時，各種改裝的修正也從這裡算。

## 主砲彈種：pen 穿深、dmg 傷害、he 爆風傷害、cd 裝填秒數、v 初速、sp 散布
const SHELLS := {
	"ap": {"name": "穿甲彈", "pen": 140.0, "dmg": 88.0, "he": 0.0, "cd": 1.5, "v": 62.0, "sp": 0.008},
	"he": {"name": "高爆彈", "pen": 80.0, "dmg": 68.0, "he": 50.0, "cd": 1.5, "v": 55.0, "sp": 0.01},
	"apds": {"name": "脫殼穿甲彈", "pen": 185.0, "dmg": 78.0, "he": 0.0, "cd": 1.9, "v": 90.0, "sp": 0.004},
}
## 旋轉機砲：標準、高射速、重型
const GATLINGS := {
	"std": {"pen": 42.0, "dmg": 5.5, "cd": 0.07, "sp": 0.02},
	"fast": {"pen": 38.0, "dmg": 4.3, "cd": 0.045, "sp": 0.028},
	"heavy": {"pen": 62.0, "dmg": 10.0, "cd": 0.125, "sp": 0.016},
}
const GATLING_SPEED := 75.0

## 彈道下墜（主人 2026-12-22：做下墜，初速才有意義）。這個遊戲的距離與初速都是縮小過的（穿甲彈每秒 62 公尺、交戰多在 100 公尺內），
## 重力也跟著縮：每秒平方 2 公尺。穿甲彈打 100 公尺會掉 2.6 公尺、脫殼穿甲彈 1.2 公尺、高爆彈 3.3 公尺。
## 誰來修正仰角：鎖定射擊與敵方由火控算好（launch），打得到瞄準的那一點；自由瞄準與瞄準鏡是「歸零 50 公尺」的直瞄（zeroed），
## 比 50 公尺遠的目標彈著會偏低，要自己抬高，瞄準鏡裡有各距離的刻度（holdover）。
const GRAVITY := 2.0
const ZERO := 50.0
## 座機主砲的砲彈最多飛幾秒（原本 1.6 秒，穿甲彈只到 99 公尺就消失；有了下墜，射程改由彈道決定，放寬到 2.6 秒：穿甲彈約 160 公尺）
const SHELL_LIFE := 2.6

## 飛了 d 公尺會掉多少
static func drop(d: float, speed: float) -> float:
	var t := d / maxf(speed, 1.0)
	return 0.5 * GRAVITY * t * t

## 火控解算：要打到 to，砲口要朝哪個方向（低伸彈道；飛行時間用直線距離估，再修一次）
static func launch(from: Vector3, to: Vector3, speed: float) -> Vector3:
	var aim := to
	for i in 2:
		aim = to + Vector3(0, drop(from.distance_to(aim), speed), 0)
	return (aim - from).normalized()

## 歸零直瞄：視線方向 dir，砲口比視線多抬一點，讓砲彈在 ZERO 公尺處剛好回到視線上
static func zeroed(dir: Vector3, speed: float) -> Vector3:
	return (dir.normalized() * ZERO + Vector3(0, drop(ZERO, speed), 0)).normalized()

## 歸零直瞄時，d 公尺處的彈著比視線低多少公尺（負的＝偏高）
static func holdover(d: float, speed: float) -> float:
	return drop(d, speed) - drop(ZERO, speed) * d / ZERO
const HE_RADIUS := 3.0
## 預設攜彈
const CANNON_AMMO := 60
const GATLING_AMMO := 1500
