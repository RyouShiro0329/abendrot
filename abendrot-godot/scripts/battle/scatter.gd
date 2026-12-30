class_name Scatter
extends RefCounted
## 曲射砲彈落點的散布：同一門砲、同樣的諸元，每一發還是會落在不同的地方。
## 現實裡是一個細長的橢圓（主人 2026-12-29 同意照做）：裝藥、彈重差一點，初速就差一點，加上空氣阻力，誤差大多積在遠近方向；左右只看砲管指得準不準，小得多。
## 依據：15 公分 sFH 18 的射表，一半砲彈落進的範圍在 4 公里外是長 56 公尺、寬 7 公尺，13.3 公里外長 81、寬 13（英國陸軍部 1943 年 2 月整理的德軍火砲資料，26-Pubs-897 第 82 頁）。
##   10.5 公分 K 18 這種長管砲更細長：最大射程是長 190、寬 20 公尺（同一份）。迫擊砲初速低、飛得近，比較胖；沒查到原始射表，2.5 比 1 是照彈道原理定的。
##   火箭砲沒有放進來：真的火箭離開發射框才加速，左右也飛得很散，本來就接近圓的（gunnery.gd 照舊）。
## 遊戲的距離是壓縮過的，所以照形狀、不照公尺數。目標位置報錯、射擊指揮壞掉造成的誤差是另一回事（圓的），由叫用的地方自己加。

## 射擊方式 → [左右, 遠近] 的標準差。重榴彈砲是公尺；其他的是單位規格表「散布」的幾倍，調到平均傷害和以前的圓形差不多。一半的砲彈落在 ±0.67 倍以內，最多 2 倍
const SPREAD := {"how": [3.5, 22.0], "mort": [0.25, 0.62], "coast": [0.12, 0.95], "rail": [0.09, 0.7]}

## 抽一發，還沒乘上散布：x 往右、y 往遠
static func roll() -> Vector2:
	return Vector2(_bell(), _bell())

## 抽到的 dice 對這種砲是往右偏幾公尺（x）、打遠幾公尺（y，負的是打近）
static func spread(mode: String, dice: Vector2, scale := 1.0) -> Vector2:
	return dice * Vector2(float(SPREAD[mode][0]), float(SPREAD[mode][1])) * scale

## 從 from 打向 at，偏了 off（spread() 算出來的）會落在哪裡。高度不管
static func fall(from: Vector3, at: Vector3, off: Vector2) -> Vector3:
	var line := Vector2(at.x - from.x, at.z - from.z).normalized()
	return Vector3(at.x + line.x * off.y - line.y * off.x, at.y, at.z + line.y * off.y + line.x * off.x)

## 常態分布，超過兩個標準差的重抽
static func _bell() -> float:
	var x := randfn(0.0, 1.0)
	while absf(x) > 2.0:
		x = randfn(0.0, 1.0)
	return x
