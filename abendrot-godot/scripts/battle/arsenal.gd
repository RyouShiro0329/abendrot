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
## 近距離重火力組（主人 2027-01-02 挑的第一批新武器）。共同的規則：只有貼近才有用，換來主砲和機砲做不到的事。開火在 battle/close_arms.gd
##   sct 霰彈砲：一發 pellets 顆鋼珠，near 公尺內傷害完整，飛到 far 公尺剩三成後消失；轉輪 drum 發，打空要重裝（每發 load 秒）
##   flm 噴火器：rng 公尺內不看裝甲厚薄，每 cd 秒用掉 1 份燃料；燒到的東西離開火焰後再燒 after 秒。燒不動混凝土與沙包
##   pil 打樁機：砲口前 rng 公尺內才打得到，打出去的同時整台往前頂一步（lunge 公尺／秒），幾乎什麼都打得穿，打混凝土傷害 wall 倍
const CLOSE := {
	"sct": {"name": "霰彈砲", "pellets": 9, "pen": 70.0, "dmg": 16.0, "sp": 0.045, "v": 80.0, "near": 35.0, "far": 60.0, "cd": 0.8, "drum": 6, "load": 0.7},
	"flm": {"name": "噴火器", "dmg": 6.0, "rng": 30.0, "v": 42.0, "wide": 2.2, "cd": 0.1, "after": 4.0, "burn": 8.0},
	"pil": {"name": "打樁機", "pen": 420.0, "dmg": 320.0, "wall": 2.0, "rng": 4.0, "lunge": 8.0, "cd": 4.0},
}
## 背部多管火箭：一輪 salvo 發落在瞄準點周圍 wide 公尺內，不追蹤；near 公尺內彈道太高打不到
const RACK := {"name": "多管火箭", "salvo": 8, "gap": 0.12, "cd": 14.0, "near": 45.0, "wide": 9.0, "up": 0.3}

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
## T-025 兩段式自動供彈主砲（主人 2027-01-02 核定 4/6/6 彈夾制）：
##   clip＝臂上彈夾發數、clip_cd＝打空後回平透過肩橋補滿秒數、cd＝彈夾內連射間隔、muzzle＝砲口 Z
const T025 := {
	"c17p": {"name": "17 磅砲", "pen": 185.0, "dmg": 96.0, "v": 82.0, "sp": 0.006, "cd": 1.8, "clip": 4, "clip_cd": 5.8, "muzzle": 4.20},
	"c85z": {"name": "85mm ZiS-S-53", "pen": 145.0, "dmg": 112.0, "v": 72.0, "sp": 0.008, "cd": 2.0, "clip": 6, "clip_cd": 7.2, "muzzle": 3.74},
	"c75p": {"name": "7.5cm KwK 42", "pen": 195.0, "dmg": 90.0, "v": 92.0, "sp": 0.004, "cd": 1.7, "clip": 6, "clip_cd": 6.6, "muzzle": 4.68},
}
## 預設攜彈
const CANNON_AMMO := 60
const GATLING_AMMO := 1500
