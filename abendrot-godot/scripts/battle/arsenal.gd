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
const HE_RADIUS := 3.0
## 預設攜彈
const CANNON_AMMO := 60
const GATLING_AMMO := 1500
