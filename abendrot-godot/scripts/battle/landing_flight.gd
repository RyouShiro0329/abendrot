class_name LandingFlight
extends RefCounted
## 搶灘過場的空戰，每一架飛機的航線（戲怎麼演在 battle/landing_raid.gd）。只算「第幾秒在哪裡、什麼姿勢」，沒有畫面。
## 順序是主人 2026-12-31 排的：「敵人戰鬥機聯隊護航要來俯衝轟炸的飛機　然後軍艦發現了然後我方戰鬥機聯隊去攔截他們　然後開始纏鬥」。
##   敵機編隊從內陸越過懸崖和沙灘飛過來，噴火編隊從外海、船隊頭上迎上去 → 護航的渡鴉一看到噴火就散開，兩側拉開、上面的爬高，噴火也拉開成一排（第 BREAK 秒開始）→ 對頭交火 → 繞進四個圈，咬著打到過場結束
##   （同一天：「他們被襲擊的時候突然開始抖動很奇怪　應該是會提前散開」）。
## 座標：原點是第 0 秒時座機那艘船的中心，+z 朝岸上、+x 是看著岸的左邊；第 0 秒＝散開、開始纏鬥的那個鏡頭。
## 飛機照航線飛：機頭順著航跡，壓坡度照向心力算（升力要同時托住重量、把飛機拉過彎，所以機背朝著「加速度＋重力」的方向）。

const G := 9.8
## 敵機編隊的中心：[在哪裡, 每秒多快, 那是第幾秒]。三架禿鷲（俯衝轟炸機）在中間排成人字，五架渡鴉在兩側和上面護航
const INBOUND := [Vector3(-45, 90, 215), Vector3(28, 0, -47), -0.3]
## 編隊裡各自的位置：[往飛行方向的左邊, 往上, 往後] 幾公尺
const BOMBERS := [Vector3(0, 0, 0), Vector3(17, -2, 14), Vector3(-17, -2, 14)]
const ESCORT := [Vector3(-38, 9, 4), Vector3(38, 9, 4), Vector3(-26, 14, 38), Vector3(26, 14, 38), Vector3(0, 18, 26)]
const PATROL := [Vector3(0, 0, 0), Vector3(15, -1, 12), Vector3(-15, -1, 12), Vector3(30, -2, 24), Vector3(-30, -2, 24)]
## 噴火編隊：艦砲齊射的時候就在外海的天上，一路往岸邊飛（主人 2026-12-31：「一開始艦炮的時候就可以讓戰鬥機在遠景開始過來了　不然看起來就像他們突然出現」）；衝下來換速度，從船隊頭上低低地過去，再拉起來、在沙灘上空迎上敵機。格式同 ROUTE
const CLIMB := [[-36.0, Vector3(2050, 640, -1600)], [-20.0, Vector3(950, 330, -760)], [-12.0, Vector3(290, 165, -690)], [-9.0, Vector3(60, 96, -545)], [-6.0, Vector3(40, 62, -296)], [-4.0, Vector3(24, 34, -122)], [-2.6, Vector3(8, 37, 4)], [-1.4, Vector3(-17, 64, 104)], [-0.3, Vector3(-42, 90, 198)], [1.0, Vector3(-72, 120, 310)]]
## 帶頭那架禿鷲：[第幾秒, 在哪裡]，中間用平滑的曲線接起來。闖過攔截，俯衝下來投彈，往岸上拉開想逃回去，斷翼之後就往下掉（那時改由 landing_raid.gd 算）；
## 咬它的噴火晚 LAG 秒跟著飛同一條，打完拉起來，繞一圈回到海上
const ROUTE := [[-9.0, Vector3(-288.6, 90, 623.9)], [-1.0, Vector3(-64.6, 90, 247.9)], [0.0, Vector3(-36.6, 89, 201)], [0.9, Vector3(-1, 97, 156)], [1.7, Vector3(25, 98, 115)], [2.4, Vector3(32, 85, 82)],
	[3.1, Vector3(23, 61, 57)], [3.7, Vector3(6, 40, 45)], [4.3, Vector3(-19, 27, 36)], [4.9, Vector3(-49, 20, 34.5)], [5.5, Vector3(-80, 17, 40)], [6.1, Vector3(-110, 21, 52)], [6.8, Vector3(-143, 35, 58)],
	[7.6, Vector3(-174, 58, 47)], [8.6, Vector3(-195, 89, 13)], [9.8, Vector3(-186, 113, -43)], [11.0, Vector3(-132, 110, -88)], [12.2, Vector3(-55, 84, -112)]]
const LAG := 0.62
const HIGHER := Vector3(0, 2.0, 0)       # 噴火比禿鷲的航線高一點，不會吃到它的尾流
const REJOIN := 12.0             # 打完那一架，從這一秒開始回頭加入纏鬥（這時鏡頭看著岸上，換過去的那一刻在畫面外）
const COVER := [1, 1.65]         # 加入哪一圈、晚幾秒：咬住原本在追第五架噴火的那架渡鴉
## 第三架禿鷲被衝散，丟掉炸彈掉頭往內陸逃
const FLEE := [[-9.0, Vector3(-281.2, 88, 644.6)], [-0.5, Vector3(-43.2, 88, 245.1)], [0.5, Vector3(-12, 87, 204)], [1.6, Vector3(34, 88, 196)], [2.7, Vector3(78, 94, 224)], [4.0, Vector3(102, 102, 292)], [6.0, Vector3(118, 112, 410)], [9.0, Vector3(130, 122, 590)]]
## 第二架禿鷲被對頭衝過來的噴火打中（第 LOST 秒），起火、往左側翻，斜斜栽進海裡：[往前的速度每秒掉幾成, 往左偏多快, 往下掉多快]
const LOST := -0.9
const FALLING := [0.06, 4.0, 9.5]
## 四個圈：[中心, 橫的半軸, 直的半軸, 每秒轉幾弧度, 從哪裡開始, 1 繞圈／2 八字]
const RINGS := [
	[Vector3(90, 70, 130), Vector3(-46, 8, -6), Vector3(-4, 18, -40), 1.18, 6.00, 1],
	[Vector3(-89, 79, 127), Vector3(-44, -10, -8), Vector3(6, 18, 42), 1.20, 2.93, 1],
	[Vector3(0, 133, 158), Vector3(-54, 6, 0), Vector3(0, -14, -42), 1.06, 4.96, 1],
	[Vector3(-21, 52, 258), Vector3(-96, 0, 0), Vector3(0, 9, -33), 0.60, 2.44, 2],
]
## 每一架進哪一圈、晚幾秒（0＝被追的那一架）。順序同 PATROL、ESCORT；噴火長機不進圈，去咬帶頭的禿鷲
const PATROL_RING := [[-1, 0.0], [0, 0.80], [3, 0.0], [2, 0.95], [1, 0.0]]
const ESCORT_RING := [[0, 0.0], [1, 0.85], [2, 0.0], [3, 0.80], [3, 1.55]]
## 第五架噴火被岸上的防空砲打下來（主人 2026-12-31：「可以讓一架噴火被打下來」）：被渡鴉咬著甩不掉，脫離纏鬥往岸上壓低，貼著懸崖繞出來時從岬角的防空砲前面經過，
## 第 HIT 秒中彈起火，PLUNGE 秒後栽進沙灘前面的海裡。這時候鏡頭正看著岬角（battery）。三個登陸點鏡頭朝的方向不一樣，各飛一條（東段、中段、西段）。
## DODGE：[從第幾個點開始離開圈, 三個登陸點各一條]，格式同 SCATTER。數字是 tools/plan_loss.py 算的：全程在畫面裡、不靠近別的飛機、不急轉、掉在海上又離船夠遠。改了圈、鏡頭、岸砲開火的時間就要重算
const SHOT := 4
const HIT := 8.9
const PLUNGE := 1.9
const DODGE := [9, [
	[-73, 95, 190, -71, 84, 215, -81, 67, 233, -101, 49, 240, -124, 37, 233, -145, 33, 218, -158, 35, 193, -157, 38, 163, -142, 40, 138, -119, 39, 125, -90, 33, 125],
	[-56, 106, 189, -38, 109, 209, -30, 99, 233, -33, 79, 251, -48, 57, 258, -68, 40, 254, -92, 33, 241, -117, 33, 223, -128, 36, 199, -125, 34, 171, -116, 29, 148],
	[-66, 101, 182, -51, 92, 204, -51, 73, 224, -63, 53, 236, -85, 37, 238, -110, 31, 232, -142, 35, 220, -166, 40, 196, -175, 37, 172, -170, 32, 145, -153, 35, 123],
]]
## 散開之後怎麼繞進圈裡：每 STEP 秒一個點（x, y, z, x, y, z…），前面照編隊、後面照圈，用 B 樣條連成一條，速度和轉彎都不會突然變。
## 數字是 tools/plan_dogfight.py 算出來的：全部飛機兩兩不靠近、不急轉、不忽快忽慢。改了編隊、圈、ROUTE 就要重算
const STEP := 0.5
const BREAK := [-1.5, -3.0]      # 噴火、渡鴉各從第幾秒離開編隊：護航的先發現，先散開
const SCATTER := [
	[-31, 73, 137, -44, 73, 163, -46, 60, 182, -30, 49, 197, -7, 45, 199, 14, 49, 188, 29, 61, 166, 36, 78, 131, 31, 82, 92],
	[-1, 85, 118, 10, 101, 134, 28, 112, 131, 48, 134, 121, 62, 152, 122, 84, 149, 134, 92, 129, 137, 104, 98, 126, 118, 81, 117],
	[-38, 67, 107, -46, 61, 127, -35, 49, 146, -13, 44, 155, 26, 42, 167, 48, 43, 179, 56, 45, 202, 49, 57, 220, 28, 60, 229],
	[15, 65, 104, -4, 77, 114, -27, 81, 108, -41, 86, 86, -44, 101, 67, -44, 124, 61, -41, 145, 73, -37, 150, 97, -28, 135, 115],
	[-62, 72, 86, -89, 75, 91, -128, 61, 95, -151, 47, 103, -166, 44, 121, -177, 56, 137, -174, 78, 145, -156, 94, 140, -132, 90, 140],
]
const SCATTER_FOE := [
	[-66, 98, 326, -35, 106, 296, -2, 108, 282, 27, 103, 275, 55, 91, 266, 75, 79, 255, 92, 71, 243, 117, 76, 231, 145, 87, 211, 157, 94, 191, 157, 86, 168, 145, 69, 155],
	[-137, 101, 289, -123, 108, 246, -121, 111, 208, -126, 104, 182, -126, 84, 169, -111, 64, 162, -85, 51, 152, -68, 48, 134, -66, 45, 110, -80, 45, 90, -103, 49, 83, -124, 57, 92],
	[-96, 115, 352, -67, 127, 318, -39, 129, 292, -25, 120, 273, -28, 112, 251, -31, 119, 228, -17, 129, 210, 2, 119, 198, 6, 99, 184, 0, 90, 163, 3, 95, 140, 19, 106, 126],
	[-147, 111, 321, -130, 120, 279, -112, 128, 247, -93, 128, 231, -71, 118, 230, -45, 102, 244, -8, 87, 271, 23, 82, 288, 48, 78, 290, 67, 72, 277, 72, 66, 254, 60, 61, 234],
	[-108, 117, 326, -87, 126, 287, -66, 128, 245, -49, 125, 220, -28, 133, 211, -4, 135, 219, 22, 123, 227, 42, 114, 223, 67, 115, 222, 86, 112, 237, 90, 92, 250, 82, 70, 248],
]

var _own := true
var _who := 0
var _dodge := []                 # 會被打下來的那一架：脫離纏鬥之後的點
var _knots := {}                 # 算過的控制點

## zone＝在哪個登陸點（0 東段、1 中段、2 西段）：會被防空砲打下來的那一架才要給，沒給就一直纏鬥下去
func _init(own: bool, who: int, zone := -1) -> void:
	_own = own
	_who = who
	if zone >= 0:
		_dodge = DODGE[1][zone]

## 第 t 秒在哪裡
func at(t: float) -> Vector3:
	return _sink(t) if not _dodge.is_empty() and t > HIT else _path(t)

## 中彈之後：往前的速度慢慢掉，越掉越快，PLUNGE 秒剛好碰到海面
func _sink(t: float) -> Vector3:
	const D := 0.02
	var from := _path(HIT)
	var way := (_path(HIT + D) - _path(HIT - D)) / (2.0 * D)
	var drop := func(s: float) -> float: return s * s * s / (s + 1.0)
	var glide := func(s: float) -> float: return (1.0 - exp(-FALLING[0] * s)) / FALLING[0]
	var sink: float = (from.y + way.y * glide.call(PLUNGE)) / drop.call(PLUNGE)
	return from + way * glide.call(t - HIT) + Vector3.DOWN * sink * drop.call(t - HIT)

func _path(t: float) -> Vector3:
	var k := floori(t / STEP)
	var u := t / STEP - k
	var flown := (_knot(k - 1) * (1.0 - u) ** 3 + _knot(k) * (3.0 * u ** 3 - 6.0 * u * u + 4.0) + _knot(k + 1) * (-3.0 * u ** 3 + 3.0 * u * u + 3.0 * u + 1.0) + _knot(k + 2) * u ** 3) / 6.0
	return flown.lerp(tail(t), smoothstep(3.0, 4.4, t)) if _own and _who == 0 and t > 3.0 else flown

func _knot(k: int) -> Vector3:
	if not _knots.has(k):
		var t := k * STEP
		var n := k - roundi(BREAK[0 if _own else 1] / STEP) - 1
		var turns: Array = (SCATTER if _own else SCATTER_FOE)[_who]
		var ring_of: Array = (PATROL_RING if _own else ESCORT_RING)[_who]
		var d: int = k - DODGE[0]
		if d >= 0 and d * 3 < _dodge.size():
			_knots[k] = Vector3(_dodge[d * 3], _dodge[d * 3 + 1], _dodge[d * 3 + 2])
		elif n < 0:
			_knots[k] = slot(along(t, CLIMB), CLIMB[-1][1] - CLIMB[-5][1], PATROL[_who]) if _own else inbound(t, ESCORT[_who])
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

## 繞圈、八字的航線（RINGS 裡的那六個數字）
static func ring(t: float, q: Array) -> Vector3:
	var a: float = t * q[3] + q[4]
	return q[0] + q[1] * cos(a) + q[2] * sin(a * q[5])

## 敵機還在內陸很遠的時候飛得高、比較靠正前方：看灘頭落彈的鏡頭裡，懸崖上面的天空就看得到它們。第 t 秒離航線多遠
static func early(t: float) -> Vector3:
	var high := maxf(0.0, -9.0 - t)
	var aside := maxf(0.0, -6.0 - t)
	return Vector3(33.0 * aside * aside / (aside + 8.0), 16.0 * high * high / (high + 4.0), 0)

## 第二架禿鷲：LOST 之前照編隊飛，中彈之後往左側翻，斜斜往下栽。一條算得出來的曲線，每次都掉在同一個地方
static func falling(t: float) -> Vector3:
	var s := maxf(0.0, t - LOST)
	var way: Vector3 = INBOUND[1]
	var left := Vector3(way.z, 0, -way.x).normalized()
	var grip := s * s / (s + 1.0)          # 先慢慢歪過去，再越掉越快
	return inbound(minf(t, LOST), BOMBERS[1]) + way * (1.0 - exp(-FALLING[0] * s)) / FALLING[0] + left * FALLING[1] * grip + Vector3.DOWN * FALLING[2] * s * grip

## 第 t 秒：[在哪裡, 機頭朝哪裡, 機翼要往哪裡抬]。機頭順著航跡；機翼的升力要同時托住重量、把飛機拉過彎，所以是「加速度＋重力」去掉機頭那個方向，長度就是要多大的力
static func course(curve: Callable, t: float) -> Array[Vector3]:
	const D := 0.16
	var a: Vector3 = curve.call(t - D)
	var b: Vector3 = curve.call(t)
	var c: Vector3 = curve.call(t + D)
	var ahead := (c - a).normalized()
	var lift := (a + c - 2.0 * b) / (D * D) + Vector3.UP * G
	return [b, ahead, lift - ahead * lift.dot(ahead)]
