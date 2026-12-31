class_name LandingFlight
extends RefCounted
## 搶灘過場的空戰，每一架飛機的航線（戲怎麼演在 battle/landing_raid.gd）。只算「第幾秒在哪裡、什麼姿勢」，沒有畫面。
## 順序是主人 2026-12-31 排的：「敵人戰鬥機聯隊護航要來俯衝轟炸的飛機　然後軍艦發現了然後我方戰鬥機聯隊去攔截他們　然後開始纏鬥」。
##   敵機編隊從外海直直飛過來，噴火編隊從船隊頭上迎上去 → 第 BREAK 秒各自散開 → 大約三秒內繞進四個圈，咬著打到過場結束。
## 座標：原點是第 0 秒時座機那艘船的中心，+z 朝岸上、+x 是看著海的右邊；第 0 秒＝散開、開始纏鬥的那個鏡頭。
## 飛機照航線飛：機頭順著航跡，壓坡度照向心力算（升力要同時托住重量、把飛機拉過彎，所以機背朝著「加速度＋重力」的方向）。

const G := 9.8
## 敵機編隊的中心：[在哪裡, 每秒多快, 那是第幾秒]。三架禿鷲（俯衝轟炸機）在中間排成人字，五架渡鴉在兩側和上面護航
const INBOUND := [Vector3(45, 90, -215), Vector3(-28, 0, 47), -0.3]
## 編隊裡各自的位置：[往飛行方向的左邊, 往上, 往後] 幾公尺
const BOMBERS := [Vector3(0, 0, 0), Vector3(17, -2, 14), Vector3(-17, -2, 14)]
const ESCORT := [Vector3(-38, 9, 4), Vector3(38, 9, 4), Vector3(-26, 14, 38), Vector3(26, 14, 38), Vector3(0, 18, 26)]
const PATROL := [Vector3(0, 0, 0), Vector3(15, -1, 12), Vector3(-15, -1, 12), Vector3(30, -2, 24), Vector3(-30, -2, 24)]
## 噴火編隊：本來在灘頭上空巡邏，衝下來換速度，從船隊頭上低低地過去，再拉起來迎上敵機。格式同 ROUTE
const CLIMB := [[-9.0, Vector3(-60, 96, 560)], [-6.0, Vector3(-40, 62, 296)], [-4.0, Vector3(-24, 34, 122)], [-2.6, Vector3(-8, 37, -4)], [-1.4, Vector3(17, 64, -104)], [-0.3, Vector3(42, 90, -198)], [1.0, Vector3(72, 120, -310)]]
## 帶頭那架禿鷲：[第幾秒, 在哪裡]，中間用平滑的曲線接起來。闖過攔截，俯衝下來投彈，斷翼之後就往下掉（那時改由 landing_raid.gd 算）；
## 咬它的噴火晚 LAG 秒跟著飛同一條，打完順著拉起來回到海上
const ROUTE := [[-9.0, Vector3(288.6, 90, -623.9)], [-1.0, Vector3(64.6, 90, -247.9)], [0.0, Vector3(36.6, 89, -201)], [1.0, Vector3(14, 83, -160)], [1.8, Vector3(16, 73, -123)], [2.6, Vector3(34, 61, -82)],
	[3.3, Vector3(26, 47, -43)], [4.0, Vector3(-2, 33, -12)], [4.65, Vector3(-32, 20, 19)], [5.2, Vector3(-58, 15, 43)], [5.7, Vector3(-90, 17, 56)], [6.2, Vector3(-123, 22, 61)], [6.8, Vector3(-162, 31, 55)],
	[7.6, Vector3(-206, 46, 26)], [8.6, Vector3(-236, 64, -26)], [9.8, Vector3(-232, 78, -96)], [11.0, Vector3(-186, 84, -150)], [12.2, Vector3(-120, 86, -180)]]
const LAG := 0.62
const HIGHER := Vector3(0, 2.0, 0)       # 噴火比禿鷲的航線高一點，不會吃到它的尾流
const REJOIN := 12.0             # 打完那一架，從這一秒開始在船隊上空盤旋（這時鏡頭看著岸上）
const ORBIT := [Vector3(0, 60, -96), Vector3(52, 4, 0), Vector3(0, 6, 40), 1.1, 0.0, 1]
## 第三架禿鷲被衝散，丟掉炸彈往外海逃
const FLEE := [[-9.0, Vector3(281.2, 88, -644.6)], [-0.5, Vector3(43.2, 88, -245.1)], [0.5, Vector3(12, 87, -204)], [1.6, Vector3(-34, 88, -196)], [2.7, Vector3(-78, 94, -224)], [4.0, Vector3(-102, 102, -292)], [6.0, Vector3(-118, 112, -410)], [9.0, Vector3(-130, 122, -590)]]
## 四個圈：[中心, 橫的半軸, 直的半軸, 每秒轉幾弧度, 從哪裡開始, 1 繞圈／2 八字]
const RINGS := [
	[Vector3(-90, 70, -130), Vector3(46, 8, 6), Vector3(4, 18, 40), 1.18, 3.47, 1],
	[Vector3(89, 79, -127), Vector3(44, -10, 8), Vector3(-6, 18, -42), 1.20, 4.00, 1],
	[Vector3(0, 133, -158), Vector3(54, 6, 0), Vector3(0, -14, 42), 1.06, 2.53, 1],
	[Vector3(21, 52, -258), Vector3(96, 0, 0), Vector3(0, 9, 33), 0.60, 3.05, 2],
]
## 每一架進哪一圈、晚幾秒（0＝被追的那一架）。順序同 PATROL、ESCORT；噴火長機不進圈，去咬帶頭的禿鷲
const PATROL_RING := [[-1, 0.0], [0, 0.80], [3, 0.0], [2, 0.95], [1, 0.0]]
const ESCORT_RING := [[0, 0.0], [1, 0.85], [2, 0.0], [3, 0.80], [3, 1.55]]
## 散開之後怎麼繞進圈裡：每 STEP 秒一個點（x, y, z, x, y, z…），前面照編隊、後面照圈，用 B 樣條連成一條，速度和轉彎都不會突然變。
## 數字是 tools/plan_dogfight.py 算出來的：全部飛機兩兩不靠近、不急轉、不忽快忽慢。改了編隊、圈、ROUTE 就要重算
const STEP := 0.5
const BREAK := -1.0
const SCATTER := [
	[26, 95, -170, 14, 105, -188, -10, 107, -193, -29, 97, -179, -29, 84, -158, -13, 75, -138],
	[9, 62, -169, 3, 58, -194, -14, 55, -210, -38, 52, -214, -59, 50, -201, -68, 53, -179],
	[41, 73, -148, 27, 76, -168, 2, 72, -173, -18, 63, -183, -26, 56, -205, -19, 55, -228],
	[-12, 81, -145, -28, 91, -159, -51, 101, -155, -63, 122, -152, -62, 144, -164, -49, 152, -183],
	[70, 92, -132, 85, 118, -140, 104, 136, -131, 127, 132, -121, 140, 111, -123, 135, 91, -135],
]
const SCATTER_FOE := [
	[15, 102, -254, 1, 109, -236, -7, 117, -216, -17, 119, -195, -31, 108, -176, -38, 86, -149],
	[80, 101, -198, 65, 98, -155, 67, 90, -114, 79, 81, -88, 99, 70, -79, 121, 63, -86],
	[35, 105, -279, 7, 97, -265, -10, 91, -247, -20, 98, -226, -21, 117, -211, -6, 137, -202],
	[80, 113, -252, 39, 123, -245, -7, 128, -242, -39, 120, -235, -55, 102, -228, -54, 78, -225],
	[59, 99, -264, 31, 80, -271, -10, 68, -286, -44, 63, -289, -66, 60, -278, -75, 59, -256],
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
