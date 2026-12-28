class_name MapGeo
extends RefCounted
## 一張地圖的地理資料：低潮線、崖腳、谷口、鐵道、地雷、分區、戰術格。GameMap 載入地圖時呼叫 setup()。
## 為什麼要有：這些東西以前散在各個程式裡寫死，換一張圖就全部不對。資料在 map.json 的 geo（tools/map/build_map.py 產生）。

const COLUMNS := ["A", "B", "C", "D", "E", "F", "G", "H", "J", "K", "L", "M", "N", "P", "Q", "R", "S", "T", "U", "V"]   # 照軍用慣例跳過 I 和 O（容易和 1、0 混淆）

## 方位：世界裡面向北（+z）時，右手邊是 -x。所以 -x 是東、+x 是西；畫地圖、羅盤、箭頭、戰術格一律用下面 on_map()、heading()、arrow()、cell_*()，不要自己換算
## （主人 2026-12-26 回報地圖左右相反：以前把 +x 當成東邊，舊版就是這樣）。

static var half_x := 700.0                # 地圖東西半寬、南北半長
static var half_z := 950.0
static var cols := 14                     # 戰術格（每格 100 公尺）的欄數、列數
static var rows := 19
static var bay := Vector2.ZERO            # 有沙灘的海灣東西範圍
static var seawall := Vector2.ZERO         # 混凝土海堤的東西範圍（座機爬不過去）
static var draws: Array = []              # 谷口：[中心 x, 寬度]
static var beach_back := 0.0              # z 比這小的算灘頭區（灘頭火網、灘頭氣氛只算這一區的砲）
static var rail: Array = []               # 裝甲列車走的路線
static var routes: Array = []             # 列車走得通的整條路線：[{n＝名稱, q＝[[x, z, 路基面高度]…]}…]，頭尾是地圖邊緣或終點站（隨機事件的武裝列車用）
static var turntable: Array = []          # 列車砲的轉車台：[x, z, 環形軌半徑]
static var gun_track: Array = []          # 列車砲從掩蔽的路塹開到轉車台正中央的路線：[[x, z]…]
static var mines: Array = []              # 地雷位置（擺障礙物時一起決定）
static var zones: Array = []              # 戰術地圖的分區框：[x0, z0, x1, z1, 顏色]
static var reinforce: Array = []          # 裝甲增援從哪裡出發：[地名, x, z]，都在路上，排前面的優先
static var observer_route: Array = []     # 增派的砲兵觀測機：起點、離開點
static var _x0 := 0.0
static var _shore := PackedFloat32Array() # 以下三條都是「從 x 最小那一邊起每公尺一個值」
static var _foot := PackedFloat32Array()
static var _tide := PackedFloat32Array()

static func setup(info: Dictionary, data: TerrainData) -> void:
	half_x = float(info.hx)
	half_z = float(info.half)
	cols = clampi(roundi(half_x * 2.0 / 100.0), 1, COLUMNS.size())
	rows = maxi(1, roundi(half_z * 2.0 / 100.0))
	var g: Dictionary = info.geo
	_x0 = -half_x
	_shore = data.shore
	_foot = PackedFloat32Array(g.foot)
	_tide = PackedFloat32Array(g.tide)
	bay = Vector2(g.bay[0], g.bay[1])
	draws = g.draws
	seawall = Vector2(g.seawall[0], g.seawall[1])
	beach_back = float(g.beach_back)
	rail = g.rail
	routes = g.get("routes", [{"n": "正線", "q": g.rail}])
	turntable = g.get("turntable", [])
	gun_track = g.get("gun_track", [])
	mines = g.mines
	zones = g.zones
	reinforce = g.reinforce
	RoadNet.setup(g.roads)
	observer_route = g.observer_route

static func _line(a: PackedFloat32Array, x: float) -> float:
	return a[clampi(int(x - _x0), 0, a.size() - 1)] if not a.is_empty() else 0.0

## 低潮線的 z
static func shore(x: float) -> float:
	return _line(_shore, x)

## 崖腳的 z
static func cliff(x: float) -> float:
	return _line(_foot, x)

## 潮間帶的寬度（低潮線到堤）
static func tide(x: float) -> float:
	return _line(_tide, x)

## 混凝土海堤：直壁，有腿的也爬不上去，只能走谷口的道路（規劃時就是要擋住的）。其他壕溝、河岸是土坡，爬得上去
static func on_seawall(x: float, z: float) -> bool:
	return x > seawall.x - 6.0 and x < seawall.y + 6.0 and absf(z - shore(x) - tide(x)) < 6.0

static func in_draw(x: float, margin := 0.0) -> bool:
	for d: Array in draws:
		if absf(x - float(d[0])) < float(d[1]) / 2.0 + margin:
			return true
	return false

## 世界座標在地圖上的位置（0～1，左上角是 0,0；北邊朝上、東邊在右）
static func on_map(x: float, z: float) -> Vector2:
	return Vector2(half_x - x, half_z - z) / Vector2(half_x * 2.0, half_z * 2.0)

## 世界裡朝（dx, dz）的方向在地圖上的箭頭方向
static func arrow(dx: float, dz: float) -> Vector2:
	return Vector2(-dx, -dz).normalized()

## 羅盤度數：北 0、東 90（orbit 是鏡頭繞垂直軸的角度，0 是朝北）
static func heading(orbit: float) -> float:
	return fposmod(-rad_to_deg(orbit), 360.0)

## 戰術格：第 col 欄、第 row 列（從 0 算，西邊是第 0 欄、北邊是第 0 列）
static func cell_name(col: int, row: int) -> String:
	return "%s%d" % [COLUMNS[clampi(col, 0, cols - 1)], row + 1]

static func cell_center(col: int, row: int) -> Vector3:
	return Vector3(half_x - 50.0 - col * 100.0, 0, half_z - 50.0 - row * 100.0)

static func cell_of(pos: Vector3) -> Vector2i:
	return Vector2i(clampi(int(floor((half_x - pos.x) / 100.0)), 0, cols - 1), clampi(int(floor((half_z - pos.z) / 100.0)), 0, rows - 1))

## 格子裡的細位置：往東第幾個、往南第幾個十公尺（0～9），例如 46
static func cell_spot(pos: Vector3) -> String:
	var c := cell_of(pos)
	return "%d%d" % [clampi(int((half_x - pos.x - c.x * 100.0) / 10.0), 0, 9), clampi(int((half_z - pos.z - c.y * 100.0) / 10.0), 0, 9)]
