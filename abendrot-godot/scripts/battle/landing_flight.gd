class_name LandingFlight
extends RefCounted
## 搶灘過場的空戰，每一架飛機的航線（戲怎麼演在 battle/landing_raid.gd）。只算「第幾秒在哪裡、什麼姿勢」，沒有畫面。
## 順序是主人 2026-12-31 排的：「敵人戰鬥機聯隊護航要來俯衝轟炸的飛機　然後軍艦發現了然後我方戰鬥機聯隊去攔截他們　然後開始纏鬥」。
##   敵機編隊從內陸越過懸崖和沙灘飛過來，噴火編隊從外海、船隊頭上迎上去 → 第 BREAK 秒各自散開 → 大約三秒內繞進四個圈，咬著打到過場結束。
## 座標：原點是第 0 秒時座機那艘船的中心，+z 朝岸上、+x 是看著岸的左邊；第 0 秒＝散開、開始纏鬥的那個鏡頭。
## 飛機照航線飛：機頭順著航跡，壓坡度照向心力算（升力要同時托住重量、把飛機拉過彎，所以機背朝著「加速度＋重力」的方向）。

const G := 9.8
## 敵機編隊的中心：[在哪裡, 每秒多快, 那是第幾秒]。三架禿鷲（俯衝轟炸機）在中間排成人字，五架渡鴉在兩側和上面護航
const INBOUND := [Vector3(-45, 90, 215), Vector3(28, 0, -47), -0.3]
## 編隊裡各自的位置：[往飛行方向的左邊, 往上, 往後] 幾公尺
const BOMBERS := [Vector3(0, 0, 0), Vector3(17, -2, 14), Vector3(-17, -2, 14)]
const ESCORT := [Vector3(-38, 9, 4), Vector3(38, 9, 4), Vector3(-26, 14, 38), Vector3(26, 14, 38), Vector3(0, 18, 26)]
const PATROL := [Vector3(0, 0, 0), Vector3(15, -1, 12), Vector3(-15, -1, 12), Vector3(30, -2, 24), Vector3(-30, -2, 24)]
## 噴火編隊：本來在船團上空巡邏，衝下來換速度，從船隊頭上低低地過去，再拉起來、在沙灘上空迎上敵機。格式同 ROUTE
const CLIMB := [[-9.0, Vector3(60, 96, -560)], [-6.0, Vector3(40, 62, -296)], [-4.0, Vector3(24, 34, -122)], [-2.6, Vector3(8, 37, 4)], [-1.4, Vector3(-17, 64, 104)], [-0.3, Vector3(-42, 90, 198)], [1.0, Vector3(-72, 120, 310)]]
## 帶頭那架禿鷲：[第幾秒, 在哪裡]，中間用平滑的曲線接起來。闖過攔截，俯衝下來投彈，往岸上拉開想逃回去，斷翼之後就往下掉（那時改由 landing_raid.gd 算）；
## 咬它的噴火晚 LAG 秒跟著飛同一條，打完拉起來，繞一圈回到海上
const ROUTE := [[-9.0, Vector3(-288.6, 90, 623.9)], [-1.0, Vector3(-64.6, 90, 247.9)], [0.0, Vector3(-36.6, 89, 201)], [0.9, Vector3(-1, 97, 156)], [1.7, Vector3(25, 98, 115)], [2.4, Vector3(32, 85, 82)],
	[3.1, Vector3(23, 61, 57)], [3.7, Vector3(6, 40, 45)], [4.3, Vector3(-19, 27, 36)], [4.9, Vector3(-49, 20, 33)], [5.5, Vector3(-80, 17, 40)], [6.1, Vector3(-110, 21, 52)], [6.8, Vector3(-143, 35, 58)],
	[7.6, Vector3(-174, 58, 47)], [8.6, Vector3(-195, 89, 13)], [9.8, Vector3(-186, 113, -43)], [11.0, Vector3(-132, 110, -88)], [12.2, Vector3(-55, 84, -112)]]
const LAG := 0.62
const HIGHER := Vector3(0, 2.0, 0)       # 噴火比禿鷲的航線高一點，不會吃到它的尾流
const REJOIN := 12.0             # 打完那一架，從這一秒開始在船隊上空盤旋（這時鏡頭看著岸上）
const ORBIT := [Vector3(0, 74, -70), Vector3(52, 4, 0), Vector3(0, 6, 40), 1.1, 0.0, 1]
## 第三架禿鷲被衝散，丟掉炸彈掉頭往內陸逃
const FLEE := [[-9.0, Vector3(-281.2, 88, 644.6)], [-0.5, Vector3(-43.2, 88, 245.1)], [0.5, Vector3(-12, 87, 204)], [1.6, Vector3(34, 88, 196)], [2.7, Vector3(78, 94, 224)], [4.0, Vector3(102, 102, 292)], [6.0, Vector3(118, 112, 410)], [9.0, Vector3(130, 122, 590)]]
## 四個圈：[中心, 橫的半軸, 直的半軸, 每秒轉幾弧度, 從哪裡開始, 1 繞圈／2 八字]
const RINGS := [
	[Vector3(90, 70, 130), Vector3(-46, 8, -6), Vector3(-4, 18, -40), 1.18, 3.54, 1],
	[Vector3(-89, 79, 127), Vector3(-44, -10, -8), Vector3(6, 18, 42), 1.20, 5.79, 1],
	[Vector3(0, 133, 158), Vector3(-54, 6, 0), Vector3(0, -14, -42), 1.06, 2.31, 1],
	[Vector3(-21, 52, 258), Vector3(-96, 0, 0), Vector3(0, 9, -33), 0.60, 3.18, 2],
]
## 每一架進哪一圈、晚幾秒（0＝被追的那一架）。順序同 PATROL、ESCORT；噴火長機不進圈，去咬帶頭的禿鷲
const PATROL_RING := [[-1, 0.0], [0, 0.80], [3, 0.0], [2, 0.95], [1, 0.0]]
const ESCORT_RING := [[0, 0.0], [1, 0.85], [2, 0.0], [3, 0.80], [3, 1.55]]
## 散開之後怎麼繞進圈裡：每 STEP 秒一個點（x, y, z, x, y, z…），前面照編隊、後面照圈，用 B 樣條連成一條，速度和轉彎都不會突然變。
## 數字是 tools/plan_dogfight.py 算出來的：全部飛機兩兩不靠近、不急轉、不忽快忽慢。改了編隊、圈、ROUTE 就要重算
const STEP := 0.5
const BREAK := -1.0
const SCATTER := [
	[-26, 98, 173, -17, 114, 191, 4, 127, 195, 25, 131, 182, 33, 129, 156, 26, 118, 127],
	[-13, 68, 155, -7, 77, 180, 12, 92, 197, 38, 93, 202, 58, 81, 195, 65, 68, 175],
	[-45, 67, 153, -37, 60, 175, -15, 53, 185, 5, 51, 198, 13, 52, 221, 3, 54, 244],
	[20, 79, 158, 31, 72, 187, 48, 75, 204, 64, 91, 213, 70, 115, 209, 61, 134, 197],
	[-78, 74, 135, -94, 64, 152, -97, 63, 176, -87, 72, 196, -67, 86, 199, -51, 97, 184],
]
const SCATTER_FOE := [
	[-22, 115, 250, -19, 139, 229, -16, 142, 206, -6, 127, 186, 13, 99, 169, 32, 84, 145],
	[-101, 83, 213, -117, 67, 205, -136, 66, 189, -141, 75, 168, -129, 89, 152, -106, 99, 152],
	[-56, 96, 273, -39, 100, 255, -18, 110, 252, 1, 125, 252, 11, 142, 237, 6, 151, 214],
	[-80, 105, 247, -37, 110, 231, 4, 119, 223, 30, 118, 220, 46, 99, 222, 44, 75, 226],
	[-58, 121, 255, -30, 130, 254, 12, 128, 262, 50, 115, 257, 71, 98, 248, 74, 78, 237],
]

var _own := true
var _who := 0
var _knots := {}                 # 算過的控制點

func _init(own: bool, who: int) -> void:
	_own = own
	_who = who

## 第 t 秒在哪裡
func at(t: float) -> Vector3:
	var k := floori(t / STEP)
	var u := t / STEP - k
	var flown := (_knot(k - 1) * (1.0 - u) ** 3 + _knot(k) * (3.0 * u ** 3 - 6.0 * u * u + 4.0) + _knot(k + 1) * (-3.0 * u ** 3 + 3.0 * u * u + 3.0 * u + 1.0) + _knot(k + 2) * u ** 3) / 6.0
	return flown.lerp(tail(t), smoothstep(2.2, 3.0, t)) if _own and _who == 0 and t > 2.2 else flown

func _knot(k: int) -> Vector3:
	if not _knots.has(k):
		var t := k * STEP
		var n := k - roundi(BREAK / STEP) - 1
		var turns: Array = (SCATTER if _own else SCATTER_FOE)[_who]
		var ring_of: Array = (PATROL_RING if _own else ESCORT_RING)[_who]
		if n < 0:
			_knots[k] = slot(along(t, CLIMB), CLIMB[-1][1] - CLIMB[2][1], PATROL[_who]) if _own else inbound(t, ESCORT[_who])
		elif n * 3 < turns.size():
			_knots[k] = Vector3(turns[n * 3], turns[n * 3 + 1], turns[n * 3 + 2])
		elif ring_of[0] < 0:
			_knots[k] = tail(t)
		else:
			_knots[k] = ring(t - ring_of[1], RINGS[ring_of[0]])
	return _knots[k]

## 咬著帶頭那架禿鷲的噴火
static func tail(t: float) -> Vector3:
	return along(t - LAG, ROUTE) + HIGHER

## 敵機編隊裡的一架
static func inbound(t: float, place: Vector3) -> Vector3:
	return slot(INBOUND[0] + INBOUND[1] * (t - INBOUND[2]), INBOUND[1], place)

## 編隊中心在 center、往 way 飛，place＝[左, 上, 後]
static func slot(center: Vector3, way: Vector3, place: Vector3) -> Vector3:
	var ahead := Vector3(way.x, 0, way.z).normalized()
	return center + Vector3(ahead.z, 0, -ahead.x) * place.x + Vector3.UP * place.y - ahead * place.z

## 照幾個點排出來的航線，第 t 秒在哪裡。每一點的速度取前後兩點的平均，兩點之間用三次曲線接，所以不會忽快忽慢
static func along(t: float, path: Array) -> Vector3:
	var n := path.size()
	var slope := func(k: int) -> Vector3:
		var a: Array = path[maxi(k - 1, 0)]
		var b: Array = path[mini(k + 1, n - 1)]
		return (b[1] - a[1]) / (b[0] - a[0])
	for end: int in [0, n - 1]:          # 還沒開始、已經飛完：照那一頭的速度直直飛
		if (t - path[end][0]) * (1.0 if end > 0 else -1.0) >= 0.0:
			return path[end][1] + slope.call(end) * (t - path[end][0])
	var i := 0
	while t > path[i + 1][0]:
		i += 1
	var span: float = path[i + 1][0] - path[i][0]
	var u: float = (t - path[i][0]) / span
	var from: Vector3 = path[i][1]
	var to: Vector3 = path[i + 1][1]
	return from * (2.0 * u ** 3 - 3.0 * u * u + 1.0) + slope.call(i) * span * (u ** 3 - 2.0 * u * u + u) + to * (3.0 * u * u - 2.0 * u ** 3) + slope.call(i + 1) * span * (u ** 3 - u * u)

## 繞圈、八字的航線（RINGS、ORBIT 裡的那六個數字）
static func ring(t: float, q: Array) -> Vector3:
	var a: float = t * q[3] + q[4]
	return q[0] + q[1] * cos(a) + q[2] * sin(a * q[5])

## 第 t 秒的姿勢：機頭順著航跡，機背朝著加速度加重力的方向
static func pose(curve: Callable, t: float) -> Transform3D:
	const D := 0.12
	var a: Vector3 = curve.call(t - D)
	var b: Vector3 = curve.call(t)
	var c: Vector3 = curve.call(t + D)
	var ahead := (c - a).normalized()
	var lift := (a + c - 2.0 * b) / (D * D) + Vector3.UP * G
	var up := (lift - ahead * lift.dot(ahead)).normalized()
	return Transform3D(Basis(up.cross(ahead), up, ahead), b)
