class_name MapGeo
extends RefCounted
## 一張地圖的地理資料：低潮線、崖腳、谷口、鐵道、地雷、分區、戰術格。GameMap 載入地圖時呼叫 setup()。
## 為什麼要有：這些東西以前散在各個程式裡寫死（都是舊圖 l1n 的數字），換一張圖就全部不對。
## 新圖把資料放在 map.json 的 geo（tools/map/build_map.py 產生）；舊圖沒有 geo，就用下面這組和舊版相同的預設值與公式。

const COLUMNS := ["A", "B", "C", "D", "E", "F", "G", "H", "J", "K", "L", "M", "N", "P", "Q", "R", "S", "T", "U", "V"]   # 照軍用慣例跳過 I 和 O（容易和 1、0 混淆）
const OLD_RAIL := [[-15, 760], [-15, 650], [-8, 560], [10, 470], [18, 400], [22, 330], [40, 250], [86, 130], [124, 10], [140, -110], [136, -200], [118, -262], [104, -300]]
const OLD_ZONES := [[-250, -750, 250, -250, "c9c24a"], [-500, -250, 0, 250, "9ebf6b"], [0, -250, 500, 250, "80b0bf"], [-500, 250, 0, 750, "c7b8a1"], [0, 250, 500, 750, "e08a6b"]]

static var legacy := true                 # 舊圖：用舊版的公式
static var half_x := 500.0                # 地圖東西半寬、南北半長
static var half_z := 750.0
static var cols := 10                     # 戰術格（每格 100 公尺）的欄數、列數
static var rows := 15
static var bay := Vector2(-205.0, 205.0)  # 有沙灘的海灣東西範圍
static var draws: Array = [[-140.0, 24.0], [10.0, 32.0], [150.0, 27.0]]   # 谷口：中心 x、寬度
static var beach_back := -200.0           # z 比這小的算灘頭區（灘頭火網、灘頭氣氛只算這一區的砲）
static var rail: Array = OLD_RAIL         # 裝甲列車走的路線
static var mines: Array = []              # 地雷位置；空的表示照舊版的規則從障礙物推
static var zones: Array = OLD_ZONES       # 戰術地圖的分區框：[x0, z0, x1, z1, 顏色]
static var reinforce_from := Vector2(204.0, 590.0)                 # 裝甲增援從哪裡出發
static var observer_route: Array = [[-120.0, 710.0], [120.0, 300.0]]   # 增派的砲兵觀測機：起點、離開點
static var _x0 := -500.0
static var _shore := PackedFloat32Array() # 以下三條都是「從西邊界起每公尺一個值」
static var _foot := PackedFloat32Array()
static var _tide := PackedFloat32Array()

static func setup(info: Dictionary, data: TerrainData) -> void:
	half_x = float(info.get("hx", info.get("half", 500)))
	half_z = float(info.get("half", 750))
	cols = clampi(roundi(half_x * 2.0 / 100.0), 1, COLUMNS.size())
	rows = maxi(1, roundi(half_z * 2.0 / 100.0))
	var g: Dictionary = info.get("geo", {})
	legacy = g.is_empty()
	bay = Vector2(-205.0, 205.0)
	draws = [[-140.0, 24.0], [10.0, 32.0], [150.0, 27.0]]
	beach_back = -200.0
	rail = OLD_RAIL
	mines = []
	zones = OLD_ZONES
	reinforce_from = Vector2(204.0, 590.0)
	observer_route = [[-120.0, 710.0], [120.0, 300.0]]
	_shore = PackedFloat32Array()
	_foot = PackedFloat32Array()
	_tide = PackedFloat32Array()
	if legacy:
		return
	_x0 = -half_x
	_shore = data.shore
	_foot = PackedFloat32Array(g.get("foot", []))
	_tide = PackedFloat32Array(g.get("tide", []))
	bay = Vector2(g.bay[0], g.bay[1])
	draws = g.draws
	beach_back = float(g.beach_back)
	rail = g.rail
	mines = g.get("mines", [])
	zones = g.zones
	reinforce_from = Vector2(g.reinforce_from[0], g.reinforce_from[1])
	observer_route = g.observer_route

static func _line(a: PackedFloat32Array, x: float) -> float:
	return a[clampi(int(x - _x0), 0, a.size() - 1)]

## 低潮線的 z
static func shore(x: float) -> float:
	if legacy or _shore.is_empty():
		return -665.0 + 7.0 * sin(x * 0.021 + 0.4) + 75.0 * smoothstep(215.0, 330.0, absf(x))
	return _line(_shore, x)

## 崖腳的 z
static func cliff(x: float) -> float:
	if legacy or _foot.is_empty():
		return -440.0 + 5.0 * sin(x * 0.031 + 0.7) + 3.0 * sin(x * 0.083)
	return _line(_foot, x)

## 潮間帶的寬度（低潮線到堤）
static func tide(x: float) -> float:
	return 137.0 if legacy or _tide.is_empty() else _line(_tide, x)

static func in_draw(x: float, margin := 0.0) -> bool:
	for d: Array in draws:
		if absf(x - float(d[0])) < float(d[1]) / 2.0 + margin:
			return true
	return false

## 戰術格：第 col 欄、第 row 列（從 0 算，北邊是第 0 列）
static func cell_name(col: int, row: int) -> String:
	return "%s%d" % [COLUMNS[clampi(col, 0, cols - 1)], row + 1]

static func cell_center(col: int, row: int) -> Vector3:
	return Vector3(col * 100.0 - half_x + 50.0, 0, half_z - 50.0 - row * 100.0)

static func cell_of(pos: Vector3) -> Vector2i:
	return Vector2i(clampi(int(floor((pos.x + half_x) / 100.0)), 0, cols - 1), clampi(int(floor((half_z - pos.z) / 100.0)), 0, rows - 1))
