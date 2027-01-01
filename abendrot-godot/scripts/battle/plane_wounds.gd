class_name PlaneWounds
extends RefCounted
## 一架飛機的各部位挨了多少子彈、壞掉之後怎麼掉。搶灘過場的空戰用（battle/landing_raid.gd），不播排好的動作：
## 子彈真的從槍口飛過去，撞到哪個部位就傷哪個部位；部位壞了，剩下的機翼、尾翼、引擎還有多少力，就照那個力往下掉。
## 起因（主人 2027-01-01）：「為什麼敵人轟炸機被打壞之後會一直旋轉　看起來有點神奇」「我的意思是敵人轟炸機不是不能轉　我是希望像是真的遊戲中兩個模組打起來的樣子」。
##   引擎壞了：沒有推力，還有升力，邊飛邊沉。
##   斷一邊機翼：另一邊的升力把飛機往斷的那邊掀；空氣的阻力擋著，翻到一定快就不再加快，機頭跟著往下栽。
##   尾翼壞了：沒有東西壓住機尾，機頭一直往下栽，翻筋斗下去。
##   機身打爛了：操縱的機器和舵面的拉桿都在裡面，沒有人拉住機頭，帶著火往下栽。
## 部位的耐久和戰場上那一型相同（assets/units/*.scn）；一發機砲、機槍傷多少見 DAMAGE。

const G := 9.8
const DAMAGE := {"cannon": 15.0, "mg": 3.0}      # 2 公分機砲、.303 機槍打中一發。戰場上的禿鷲機翼耐久 60：四發機砲打斷
const THROUGH := 0.5             # 傷到部位，機身也跟著傷幾成
const LIFT := 1.7                # 拉到最大，升力是平飛的幾倍
const SLOPE := 6.0               # 機頭比航跡每抬高一弧度，升力多幾倍
const THICK := 0.10              # 阻力：平飛速度下每秒掉幾成；沒有推力才看得出來
const ROLL := [7.0, 2.2]         # 斷翼：[另一邊的升力掀得多快, 空氣擋得多快]（弧度／秒平方、每秒）
const VANE := [5.0, 3.0]         # 尾翼把機頭拉回航跡：[力道, 阻尼]
const SLACK := 0.55              # 機身打爛：機頭比航跡低幾弧度，升力跟著變成往下
const TUCK := [2.6, 1.3]         # 沒有尾翼：機頭往下栽的力道、阻尼

var boxes := {}                  # 部位 → 在機身上占哪幾塊範圍（公尺，機頭朝 +z）
var health := {}
var lost: Array[String] = []     # 壞掉的部位，照先後
var taken := 0                   # 中了幾發
var falling := false
var _turn := Vector3.ZERO        # 正在轉多快（機身座標：抬頭、左右、翻滾）
var _cruise := 1.0               # 平飛的速度

func _init(parts: Dictionary, life: Dictionary) -> void:
	boxes = parts
	health = life.duplicate()

## 子彈這一小段路（飛機的座標）有沒有撞到。回傳 [部位, 撞在哪裡]，沒撞到是空的
func struck(from: Vector3, to: Vector3) -> Array:
	var best := INF
	var out := []
	for key: String in boxes:
		if key in lost and key.begins_with("wing"):      # 已經斷掉的機翼不在了
			continue
		for box: AABB in boxes[key]:
			var at: Variant = box.intersects_segment(from, to)
			if at != null and from.distance_squared_to(at) < best:
				best = from.distance_squared_to(at)
				out = [key, at]
	return out

## 離這個點（飛機的座標）最近的部位
func nearest(at: Vector3) -> String:
	var best := "hull"
	var far := INF
	for key: String in boxes:
		for box: AABB in boxes[key]:
			var d := at.distance_to(at.clamp(box.position, box.end))
			if d < far and not (key in lost):
				far = d
				best = key
	return best

## 受傷。回傳是不是剛好把這個部位打壞
func hurt(key: String, dmg: float) -> bool:
	taken += 1
	if key in lost:
		return false
	health[key] = float(health[key]) - dmg
	if key != "hull":
		health.hull = float(health.hull) - dmg * THROUGH
	if float(health[key]) > 0.0:
		return false
	lost.append(key)
	return true

## 掌控不住、一定會掉下去：斷翼、斷尾、機身打爛。只壞引擎還能滑一段
func doomed() -> bool:
	return lost.any(func(key: String) -> bool: return key != "eng")

## 往下掉的一幀。at＝位置與姿勢，vel＝速度。回傳 [at, vel]
func fall(at: Transform3D, vel: Vector3, dt: float) -> Array:
	if not falling:
		falling = true
		_cruise = maxf(vel.length(), 10.0)
	var left := minf(dt, 0.1)
	while left > 0.0:                  # 一小步一小步算：手機跑得慢，掉下來的樣子也要一樣
		var h := minf(left, 1.0 / 60.0)
		left -= h
		var body := at.basis
		var speed := maxf(vel.length(), 0.1)
		var q := pow(speed / _cruise, 2.0)
		var flow := body.inverse() * (vel / speed)      # 空氣從哪個方向來（機身座標）
		var high := atan2(-flow.y, flow.z)              # 機頭比航跡高幾弧度
		var slip := atan2(flow.x, flow.z)
		var wings := 2.0 - float("wingL" in lost) - float("wingR" in lost)
		var cl := clampf(1.0 + SLOPE * high, -0.6, LIFT) * wings / 2.0
		var up := (body.y - vel / speed * body.y.dot(vel / speed)).normalized()
		vel += (up * cl * q * G + Vector3.DOWN * G - vel * (THICK * sqrt(q) * (1.0 + 1.5 * (2.0 - wings)))) * h
		if "eng" not in lost and "hull" not in lost:
			vel += body.z * THICK * _cruise * h
		var push := Vector3.ZERO
		if "tail" in lost:
			push.x = TUCK[0] - TUCK[1] * _turn.x
			push.y = -TUCK[1] * _turn.y
		else:
			push.x = (VANE[0] * (high + (SLACK if "hull" in lost else 0.0)) - VANE[1] * _turn.x) * minf(q, 2.0)
			push.y = (VANE[0] * slip - VANE[1] * _turn.y) * minf(q, 2.0)
		push.z = (ROLL[0] * (float("wingR" in lost) - float("wingL" in lost)) * absf(cl) * 2.0 - ROLL[1] * _turn.z) * minf(q, 2.0)
		_turn += push * h
		at.basis = (body * Basis.from_euler(_turn * h)).orthonormalized()
		at.origin += vel * h
	return [at, vel]
