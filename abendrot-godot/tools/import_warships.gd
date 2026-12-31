# 一次性轉檔：把 tools/blender/ships.py -- --fine 的模型與位置表組成參戰的戰艦（assets/units/bismarck.scn、rodney.scn、nevada.scn，登陸船團是 belfast.scn、bayfield.scn、lst.scn，程式在 scripts/units/warship.gd）。
# 部位的名稱、耐久、裝甲，每種砲的仰角、迴旋速度、射界寫在這裡；位置與尺寸只寫在 ships.py（實船公尺）。
# 用法：blender --background --python abendrot-godot/tools/blender/ships.py -- --fine
#       godot --headless --path abendrot-godot -s tools/import_warships.gd
extends SceneTree

## 每種砲：low／high 俯仰範圍（度）、turn／raise 迴旋與俯仰速度（度／秒）、stow 平常抬幾度、arc 射界（離正中央左右各幾度）；mid 不寫＝朝舷外，"rest"＝朝平常放的方向。
## 俾斯麥 38 公分 -5.5～30 度、5.4 與 6 度／秒、射界 290 度；15 公分 9 與 8 度／秒、-10～40 度；10.5 公分 -8～80 度、8 與 10 度／秒（kbismarck.com/armament.html，Wikipedia〈38 cm SK C/34 naval gun〉）。
## 羅德尼 16 吋 -3～40 度、6 吋 -5～60 度、4.7 吋 -5～90 度（Wikipedia 各砲條目）。查不到可靠數字的是判斷值：羅德尼的迴旋與俯仰速度、射界（B 砲塔較寬、X 砲塔被前後夾住），還有所有手搖機砲的速度
## 內華達 14 吋 -5～30 度、迴旋 2 度／秒、俯仰 4 度／秒、射界 ±150 度；5 吋雙聯裝 -15～85 度、迴旋 25 度／秒、俯仰 15 度／秒、舷側射界 ±80 度；20 公厘 -5～87 度（navweaps.com 的 WNUS_14-45_mk10、WNUS_5-38_mk12、WNUS_2cm-70_mk234）。40 公厘的速度、指揮儀與雷達天線的速度是判斷值
const GUNS := {
	"bismarck": {
		"main": {"low": -5.5, "high": 30.0, "turn": 5.4, "raise": 6.0, "stow": 2.5, "arc": [145.0], "mid": "rest"}, "side": {"low": -10.0, "high": 40.0, "turn": 9.0, "raise": 8.0, "stow": 2.0, "arc": [95.0]},
		"heavy": {"low": -8.0, "high": 80.0, "turn": 8.0, "raise": 10.0, "stow": 8.0, "arc": [110.0]}, "light": {"low": -9.0, "high": 85.0, "turn": 40.0, "raise": 30.0, "stow": 24.0, "arc": [115.0]},
		"single": {"low": -11.0, "high": 85.0, "turn": 60.0, "raise": 60.0, "stow": 28.0, "arc": [125.0]}, "quad": {"low": -10.0, "high": 90.0, "turn": 40.0, "raise": 30.0, "stow": 22.0, "arc": [110.0]},
		"finder": {"turn": 8.0, "arc": [170.0], "mid": "rest"}, "sphere": {"turn": 10.0, "arc": [140.0]}, "open": {"turn": 10.0, "arc": [170.0], "mid": "rest"},
	},
	"rodney": {
		"main": {"low": -3.0, "high": 40.0, "turn": 4.0, "raise": 10.0, "stow": 2.5, "arc": [149.0, 165.0, 120.0], "mid": "rest"}, "side": {"low": -5.0, "high": 60.0, "turn": 5.0, "raise": 8.0, "stow": 2.0, "arc": [100.0]},
		"heavy": {"low": -5.0, "high": 90.0, "turn": 10.0, "raise": 10.0, "stow": 10.0, "arc": [110.0]}, "pom": {"low": -10.0, "high": 80.0, "turn": 25.0, "raise": 25.0, "stow": 20.0, "arc": [115.0]},
		"single": {"low": -5.0, "high": 87.0, "turn": 60.0, "raise": 60.0, "stow": 28.0, "arc": [125.0]}, "quad": {"low": -10.0, "high": 80.0, "turn": 25.0, "raise": 25.0, "stow": 18.0, "arc": [170.0], "mid": "rest"},
		"control": {"turn": 6.0, "arc": [170.0], "mid": "rest"}, "hood": {"turn": 6.0, "arc": [130.0], "mid": "rest"}, "highdir": {"turn": 10.0, "arc": [175.0], "mid": "rest"}, "second": {"turn": 8.0, "arc": [110.0]}, "pomdir": {"turn": 20.0, "arc": [110.0]},
	},
	"nevada": {
		"main": {"low": -5.0, "high": 30.0, "turn": 2.0, "raise": 4.0, "stow": 2.5, "arc": [150.0], "mid": "rest"}, "side": {"low": -15.0, "high": 85.0, "turn": 25.0, "raise": 15.0, "stow": 4.0, "arc": [80.0]},
		"quad": {"low": -15.0, "high": 90.0, "turn": 26.0, "raise": 24.0, "stow": 22.0, "arc": [110.0]}, "single": {"low": -5.0, "high": 87.0, "turn": 60.0, "raise": 60.0, "stow": 28.0, "arc": [125.0]},
		"dual": {"turn": 15.0, "arc": [130.0], "mid": "rest"}, "control": {"turn": 6.0, "arc": [160.0], "mid": "rest"}, "search": {"turn": 27.0, "arc": [175.0], "mid": "rest"},
	},
	"belfast": {
		"main": {"low": -5.0, "high": 45.0, "turn": 6.0, "raise": 10.0, "stow": 3.0, "arc": [145.0], "mid": "rest"}, "heavy": {"low": -10.0, "high": 80.0, "turn": 15.0, "raise": 15.0, "stow": 12.0, "arc": [100.0]},
		"pom": {"low": -10.0, "high": 80.0, "turn": 25.0, "raise": 25.0, "stow": 20.0, "arc": [110.0]}, "light": {"low": -10.0, "high": 70.0, "turn": 40.0, "raise": 40.0, "stow": 26.0, "arc": [125.0]}, "single": {"low": -5.0, "high": 87.0, "turn": 60.0, "raise": 60.0, "stow": 28.0, "arc": [125.0]},
		"control": {"turn": 6.0, "arc": [170.0], "mid": "rest"}, "dual": {"turn": 15.0, "arc": [130.0], "mid": "rest"}, "lamp": {"turn": 20.0, "arc": [110.0]}, "tubes": {"turn": 8.0, "arc": [95.0]}, "crane": {"turn": 4.0, "arc": [80.0]},
	},
	"bayfield": {
		"heavy": {"low": -15.0, "high": 85.0, "turn": 15.0, "raise": 15.0, "stow": 6.0, "arc": [150.0], "mid": "rest"}, "twin": {"low": -10.0, "high": 90.0, "turn": 26.0, "raise": 24.0, "stow": 20.0, "arc": [150.0], "mid": "rest"},
		"single": {"low": -5.0, "high": 87.0, "turn": 60.0, "raise": 60.0, "stow": 28.0, "arc": [125.0]}, "control": {"turn": 15.0, "arc": [170.0], "mid": "rest"},
		"lcvp": {"low": -112.0, "high": 0.0, "turn": 0.0, "raise": 40.0, "stow": 0.0, "arc": [0.0], "mid": "rest"}, "lcm": {"low": -108.0, "high": 0.0, "turn": 0.0, "raise": 25.0, "stow": 0.0, "arc": [0.0], "mid": "rest"},
	},
	# 艏門的俯仰＝往外開幾度（0＝關著），艏跳板的俯仰＝抬多高（60＝收在門後面、負的＝放下去）；要先開門再放跳板
	"lst": {
		"heavy": {"low": -10.0, "high": 90.0, "turn": 26.0, "raise": 24.0, "stow": 20.0, "arc": [150.0], "mid": "rest"}, "single": {"low": -5.0, "high": 87.0, "turn": 60.0, "raise": 60.0, "stow": 28.0, "arc": [125.0]},
		"lcvp": {"low": -112.0, "high": 0.0, "turn": 0.0, "raise": 40.0, "stow": 0.0, "arc": [0.0], "mid": "rest"}, "ramp": {"low": -14.0, "high": 60.0, "turn": 0.0, "raise": 8.0, "stow": 60.0, "arc": [0.0], "mid": "rest"},
		"gate": {"low": 0.0, "high": 75.0, "turn": 0.0, "raise": 6.0, "stow": 0.0, "arc": [0.0], "mid": "rest"}, "gater": {"low": 0.0, "high": 75.0, "turn": 0.0, "raise": 6.0, "stow": 0.0, "arc": [0.0], "mid": "rest"},
	},
}
## 每個部位：[名稱, 耐久, 裝甲, 炸開多大（0＝不炸）]。船上有好幾座的用 %s 填第幾座；weld＝焊死的，燒黑留在原地。同一種有兩款時（內華達號的雙聯裝主砲塔）在 ships.py 的 alt 寫 spec，指到另一行
const NUM := ["一", "二", "三", "四", "五", "六", "七", "八"]
const BORE := {2: ["右", "左"], 3: ["右", "中", "左"]}      # 砲管的名字，看一座有幾根
const PARTS := {
	"bismarck": {
		"name": "俾斯麥號", "main": ["安東", "布魯諾", "凱薩", "朵拉"],
		"zones": {"hull": ["艦體", 9000.0, 130.0], "bridge": ["裝甲艦橋", 1500.0, 110.0], "tower": ["主塔", 900.0, 40.0], "funnel": ["煙囪", 800.0, 22.0], "mast": ["主桅", 260.0, 12.0], "catapult": ["彈射器", 320.0, 14.0]},
		"kinds": {"main": ["%s砲塔", 1500.0, 150.0, 2.4], "gun": ["%s%s砲管", 320.0, 70.0, 0.0], "side": ["%s副砲塔", 620.0, 80.0, 1.6], "heavy": ["%s高射砲", 260.0, 20.0, 0.9], "light": ["%s機砲", 130.0, 10.0, 0.0], "quad": ["%s四聯裝機砲", 130.0, 12.0, 0.0],
			"finder": ["%s測距儀", 300.0, 45.0, 0.0], "sphere": ["%s防空指揮儀", 220.0, 16.0, 0.0], "open": ["%s防空指揮儀", 180.0, 14.0, 0.0], "crane": ["%s吊車", 220.0, 12.0, 0.0], "plane": ["水上機", 90.0, 4.0, 0.8]},
		"spots": {"finder": ["司令塔", "桅樓", "後艦橋"], "open": ["後段", "艉部"]},
	},
	"rodney": {
		"name": "羅德尼號", "main": ["A ", "B ", "X "],
		"zones": {"hull": ["艦體", 9000.0, 130.0], "conn": ["司令塔", 1300.0, 130.0], "tower": ["高塔艦橋", 1500.0, 50.0], "funnel": ["煙囪", 700.0, 22.0], "mast": ["主桅", 320.0, 14.0], "roof_c": ["彈射器", 300.0, 14.0]},
		"kinds": {"main": ["%s砲塔", 1700.0, 150.0, 2.4], "gun": ["%s%s砲管", 320.0, 70.0, 0.0], "side": ["%s副砲塔", 520.0, 60.0, 1.6], "heavy": ["%s高射砲", 220.0, 16.0, 0.7], "pom": ["%s砰砰砲", 240.0, 16.0, 0.6], "quad": ["四聯裝砰砰砲", 160.0, 14.0, 0.4],
			"control": ["%s射控指揮儀", 300.0, 45.0, 0.0], "hood": ["司令塔測距儀", 280.0, 90.0, 0.0], "highdir": ["高射指揮儀", 200.0, 16.0, 0.0], "second": ["%s副砲指揮儀", 180.0, 16.0, 0.0], "pomdir": ["%s砰砰砲指揮儀", 120.0, 12.0, 0.0], "crane": ["水上機吊車", 220.0, 12.0, 0.0]},
		"spots": {"control": ["高塔", "後段"]},
	},
	# 裝甲照實船比例：砲塔正面三聯裝 18 吋、雙聯裝 16 吋（羅德尼 16 吋、俾斯麥 36 公分），舷側 13.5 吋；1942 年重建後沒有司令塔，艦橋與指揮儀只有薄鋼板。五吋砲塔是防破片的薄殼，不是裝甲砲塔
	"nevada": {
		"name": "內華達號", "main": ["一號", "二號", "三號", "四號"],
		"zones": {"hull": ["艦體", 8500.0, 130.0], "bridge": ["艦橋", 1100.0, 40.0], "fore": ["前桅", 420.0, 16.0], "funnel": ["煙囪", 800.0, 22.0], "mast": ["主桅", 360.0, 14.0], "catapult": ["彈射器", 300.0, 14.0]},
		"kinds": {"main": ["%s砲塔", 1600.0, 150.0, 2.4], "twin": ["%s砲塔", 1400.0, 145.0, 2.2], "gun": ["%s%s砲管", 300.0, 70.0, 0.0], "side": ["%s副砲塔", 340.0, 26.0, 1.2], "quad": ["%s四聯裝機砲", 170.0, 12.0, 0.4],
			"dual": ["%s高射指揮儀", 240.0, 20.0, 0.0], "control": ["%s射控雷達", 160.0, 12.0, 0.0], "search": ["對空搜索雷達", 90.0, 6.0, 0.0], "crane": ["水上機吊車", 200.0, 12.0, 0.0], "plane": ["水上機", 90.0, 4.0, 0.8]},
		"spots": {"quad": ["艦橋前", "後段"], "dual": ["前部", "後部"], "control": ["前桅", "主桅"]},
	},
	# 登陸船團（tools/blender/convoy.py）。裝甲照實船比例：貝爾法斯特號舷側 114、主砲塔最厚 102 公釐；其他都是薄鋼板。輪機艙、舵機是從船殼切出來的一段
	"belfast": {
		"name": "貝爾法斯特號", "main": ["A ", "B ", "X ", "Y "],
		"zones": {"hull": ["艦體", 5200.0, 60.0], "engine": ["輪機艙", 1100.0, 60.0], "steer": ["舵機與螺旋槳", 420.0, 24.0], "hangar": ["飛機庫", 520.0, 14.0], "bridge": ["艦橋", 700.0, 18.0], "after": ["後上層建築", 520.0, 14.0], "waist": ["四吋砲甲板", 700.0, 14.0], "funnelf": ["前煙囪", 360.0, 12.0], "funnela": ["後煙囪", 360.0, 12.0], "fore": ["前桅", 220.0, 10.0], "mast": ["主桅", 200.0, 10.0], "catapult": ["彈射器", 220.0, 12.0]},
		"kinds": {"main": ["%s砲塔", 760.0, 60.0, 1.8], "gun": ["%s%s砲管", 170.0, 36.0, 0.0], "heavy": ["%s四吋砲", 200.0, 14.0, 0.7], "pom": ["%s砰砰砲", 220.0, 14.0, 0.6],
			"control": ["%s射控指揮塔", 200.0, 20.0, 0.0], "dual": ["%s高射指揮儀", 150.0, 12.0, 0.0], "search": ["對海雷達", 80.0, 6.0, 0.0], "tubes": ["%s魚雷管", 160.0, 10.0, 1.6], "crane": ["%s吊車", 160.0, 10.0, 0.0], "launch": ["%s汽艇", 60.0, 4.0, 0.0], "cutter": ["%s划艇", 50.0, 3.0, 0.0], "whaler": ["%s捕鯨艇", 45.0, 3.0, 0.0]},
		"spots": {"control": ["艦橋", "後部"], "dual": ["後部"]},
	},
	# 商船船體：沒有裝甲，水密隔艙也少，比巡洋艦容易沉。艏跳板、吊桿是小艇與桅杆的一部分，小艇掛在吊艇架上，架子壞了一起掉
	"bayfield": {
		"name": "貝菲爾德號", "main": [],
		"zones": {"hull": ["艦體", 4200.0, 16.0], "engine": ["輪機艙", 800.0, 16.0], "steer": ["舵機與螺旋槳", 340.0, 16.0], "bridge": ["艦橋", 520.0, 10.0], "after": ["後甲板室", 520.0, 8.0], "funnel": ["煙囪", 300.0, 8.0], "king": ["艏吊桿柱", 240.0, 10.0], "mastf": ["前桅", 240.0, 10.0], "masta": ["主桅", 220.0, 10.0], "gunf": ["艏砲座", 320.0, 10.0], "guna": ["艉砲座", 340.0, 10.0]},
		"kinds": {"heavy": ["%s五吋砲", 180.0, 10.0, 0.7], "twin": ["%s機砲", 130.0, 8.0, 0.4], "control": ["射控指揮儀", 130.0, 10.0, 0.0], "search": ["對空雷達", 70.0, 4.0, 0.0], "davit": ["%s吊艇架", 140.0, 8.0, 0.0], "lcvp": ["%s登陸艇", 60.0, 5.0, 0.0], "lcm": ["%s機械化登陸艇", 110.0, 8.0, 0.0],
			"lcp": ["%s人員登陸艇", 55.0, 4.0, 0.0], "boom": ["%s吊桿", 60.0, 6.0, 0.0], "cover": ["%s艙蓋", 90.0, 5.0, 0.0]},
		"spots": {"heavy": ["艏", "艉"], "twin": ["艉部上層", "艉部下層"], "cover": ["一號", "二號", "三號", "四號"]},
	},
	# 坦克甲板裡的四台車算在艦體上（要開艏門才看得到），甲板上的車每台一個部位
	"lst": {
		"name": "戰車登陸艦", "main": [],
		"zones": {"hull": ["艦體", 3000.0, 14.0], "engine": ["輪機艙", 620.0, 14.0], "steer": ["舵機與螺旋槳", 300.0, 14.0], "house": ["艉甲板室", 460.0, 8.0], "conn": ["駕駛台", 260.0, 10.0], "mast": ["桅杆", 160.0, 8.0], "fore": ["艏砲座", 320.0, 10.0], "aftg": ["艉砲座", 360.0, 10.0]},
		"kinds": {"heavy": ["%s機砲", 130.0, 8.0, 0.4], "gate": ["左艏門", 260.0, 12.0, 0.0], "gater": ["右艏門", 260.0, 12.0, 0.0], "ramp": ["艏跳板", 240.0, 12.0, 0.0], "lift": ["車輛升降機", 160.0, 8.0, 0.0], "cover": ["艙蓋", 90.0, 5.0, 0.0], "davit": ["%s吊艇架", 140.0, 8.0, 0.0], "lcvp": ["%s登陸艇", 60.0, 5.0, 0.0],
			"truck": ["%s卡車", 55.0, 3.0, 0.8], "half": ["%s半履帶車", 80.0, 7.0, 0.8]},
		"spots": {"heavy": ["艏部前", "艏部後", "艉部中央", "艉端"], "truck": ["中排前", "中排後"], "half": ["中排"]},
	},
}
## 哪幾種跟哪一組一起瞄（後面會再加上左舷、右舷）
const BATTERY := {"main": "main", "side": "side", "heavy": "heavy", "sphere": "heavy", "light": "light", "single": "light", "quad": "light", "pom": "light", "pomdir": "light", "second": "side", "dual": "side"}
const NO_SHADE := ["single", "light", "quad", "heavy_g", "side_g", "finder", "sphere", "open", "plane", "ears", "pom_g", "second", "pomdir", "hood", "highdir", "roof_b", "control", "crane", "pom", "quad_g", "dual", "search"]     # 影子太小看不出來，省一次繪製
const FRAME := ["davit", "boom"]      # 鏤空的架子：命中外形用模型本身，包成凸塊的話裡面掛的小艇就打不到了
const CAM := 72                  # 射界限制：每 5 度一格
const SKIRT := 0.07              # 砲塔底緣坐在座圈裡的高度（公尺），這以下碰到船身不算

var _bin: PackedByteArray
var _index: Dictionary
var _mesh := {}
var _hits := {}

func _init() -> void:
	_index = JSON.parse_string(FileAccess.get_file_as_string("res://data/warships/warships.json"))
	_bin = FileAccess.get_file_as_bytes("res://data/warships/warships.bin")
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/warships/layout.json"))
	for ship: String in layout:
		_ship(ship, layout[ship])
	quit()

func _load(name: String) -> Mesh:
	if not _mesh.has(name):
		_mesh[name] = MeshIO.mesh(_bin, int(_index[name].off), true)
	return _mesh[name]

func _v(a: Array, k := 1.0) -> Vector3:
	return Vector3(a[0], a[1], a[2]) * k

func _ship(ship: String, d: Dictionary) -> void:
	var k := float(d.k)
	var pre := ship.left(3) + "_"
	var spec: Dictionary = PARTS[ship]
	var top := Warship.new()
	top.name = ship
	var base := Node3D.new()
	base.name = "root"
	top.add_child(base)
	var body := Node3D.new()
	body.name = "body"
	base.add_child(body)
	var parts := {}
	var mounts := []
	var solid := PackedVector3Array()                     # 整艘固定的部分，算射界限制用
	# 焊死的：艦體、艦橋、主塔、煙囪…
	for z: String in d.zones:
		var mi := _put(body, "z_" + z, _load(pre + z), z)
		solid.append_array(_load(pre + z).get_faces())
		var hit := _points(d.solids[z])
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(hit if hit.size() >= 24 else _load(pre + z).get_faces())
		mi.set_meta("hit_shape", shape)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _points(d.shades[z])
		var shade := ArrayMesh.new()
		shade.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		mi.set_meta("shade_mesh", shade)
		var info: Array = spec.zones[z]
		parts[z] = {"label": info[0], "hp": info[1], "max": info[1], "ar": info[2], "main": z == "hull", "weld": z != "hull", "bears": []}
	# 會動的：先照左右舷、前後排好順序，名字才會從船頭往船尾數
	var rows: Array = d.mounts
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.at[2] > b.at[2] if absf(a.at[2] - b.at[2]) > 0.01 else a.at[0] > b.at[0])
	var count := {}
	var guns: Dictionary = GUNS[ship]
	for r: Dictionary in rows:
		var kind := str(r.kind)
		var shape_of: Dictionary = d.kinds[kind]
		var x := float(r.at[0])
		var side := "L" if x > 0.05 else ("R" if x < -0.05 else "")
		var n: int = count.get(kind + side, 0)
		count[kind + side] = n + 1
		if shape_of.has("alt") and shape_of.alt.has(str(n)):       # 這一座換成另一款模型
			shape_of = shape_of.merged(shape_of.alt[str(n)], true)
		var key := kind + side + str(n)
		var on := str(r.on)
		var g: Dictionary = guns.get(kind, {"turn": 0.0, "arc": [0.0], "mid": "rest"})
		var rest_yaw := float(r.yaw)
		var mid := rest_yaw if g.get("mid", "") == "rest" or side == "" else (PI / 2.0 if side == "L" else -PI / 2.0)
		var home: Node3D = body if not on.begins_with("main") else body.get_node(on)
		var node := Node3D.new()
		node.name = key
		node.position = _v(r.at)
		node.rotation = Vector3(float(r.lean[0]), rest_yaw, float(r.lean[1])) if r.has("lean") else Vector3(0, rest_yaw, 0)      # lean＝軸是斜的（艏門的鉸鏈）
		home.add_child(node)
		# 自己算一個部位，或算在它站的那一塊上面（單管機砲）
		var pk := key
		if spec.kinds.has(kind):
			var info: Array = spec.kinds[shape_of.get("spec", kind)]
			var word := ""
			if str(info[0]).contains("%s"):
				var spots: Dictionary = spec.spots
				word = spec.main[n] if kind == "main" else (spots[kind][n] if spots.has(kind) and side == "" else ({"L": "左舷", "R": "右舷"}.get(side, "艉部") as String) + (NUM[n] + "號" if _many(rows, kind, x) else ""))
			parts[key] = {"label": str(info[0]) % word if word != "" else str(info[0]), "hp": info[1], "max": info[1], "ar": info[2], "bears": []}
			if float(info[3]) > 0.0:
				parts[key]["blast"] = info[3]
			if ["main", "side", "heavy"].has(kind):              # 打壞別的部位之後，準星先換瞄這些（battle/weak_spot.gd）
				parts[key]["weapon"] = true
			if parts.has(on) and on != "hull":
				parts[on].bears.append(key)
		else:
			pk = on if parts.has(on) else "hull"
		var scale := _v(r.get("size", [1.0, 1.0, 1.0]))
		if shape_of.has("yaw"):
			_put(node, "yaw", _load(shape_of.yaw), pk, true).scale = scale
			if shape_of.has("scar"):
				node.get_node("yaw").set_meta("stump", NodePath("../../%s_scar" % key))
		if shape_of.has("scar"):                          # 打掉以後才顯示的斷口：放在它站的那一塊上面，不跟著它轉
			var scar := MeshInstance3D.new()
			scar.name = key + "_scar"
			scar.mesh = _load("war_scar")
			scar.visible = false
			scar.position = node.position + Vector3(0, float(shape_of.scar[1]) * k, 0)
			scar.rotation.y = n * 1.7
			scar.scale = Vector3.ONE * float(shape_of.scar[0]) * scale.x
			scar.set_meta("scar", true)
			home.add_child(scar)
		var m := {"key": key, "kind": kind, "part": pk, "node": top.get_path_to(node) if top.is_inside_tree() else NodePath("root/body/" + str(body.get_path_to(node))), "mid": mid, "rest": rest_yaw,
			"arc": deg_to_rad(float(g.arc[mini(n, g.arc.size() - 1)])), "turn": deg_to_rad(float(g.turn)), "battery": _battery(kind, side, x, float(r.at[2]))}
		if shape_of.has("axis"):
			var arm := Node3D.new()
			arm.name = "arm"
			arm.position = _v(shape_of.axis, k)
			node.add_child(arm)
			m["arm"] = NodePath(str(m.node) + "/arm")
			for what: String in ["low", "high", "raise", "stow"]:
				m[what] = deg_to_rad(float(g[what]))
			var muz := []
			if shape_of.has("gun"):                       # 主砲：一根一根的砲管各是一個部位，會後座
				m["barrels"] = []
				for j in shape_of.bores.size():
					var b := _put(arm, "bore%d" % j, _load(shape_of.gun), key + "g%d" % j, true)
					b.position.x = float(shape_of.bores[j]) * k
					m.barrels.append(NodePath(str(m.arm) + "/bore%d" % j))
					var info: Array = spec.kinds.gun
					parts[key + "g%d" % j] = {"label": str(info[0]) % [spec.main[n], BORE[shape_of.bores.size()][j]], "hp": info[1], "max": info[1], "ar": info[2], "bears": []}
					parts[key].bears.append(key + "g%d" % j)
					muz.append(Vector3(float(shape_of.bores[j]), 0, float(shape_of.reach)) * k)
			else:
				var gun := _put(arm, "gun", _load(shape_of.pitch), pk, true)
				if shape_of.has("scar") and not shape_of.has("yaw"):
					gun.set_meta("stump", NodePath("../../../%s_scar" % key))
				for q: Array in shape_of.muz:
					muz.append(Vector3(float(q[0]), float(q[1]), float(shape_of.reach)) * k)
			m["muz"] = muz
		if shape_of.has("ears") and (shape_of.ears as Array).has(n):      # 砲塔測距儀的方罩：哪幾座有、縮成多大
			_put(node, "ears", _load(pre + "ears"), pk, true).scale = _v(shape_of.hood)
		if shape_of.has("tops") and shape_of.tops.has(str(n)):            # 砲塔頂上的砲座、彈射器：跟著砲塔轉
			var z := str(shape_of.tops[str(n)])
			_put(node, z, _load(pre + z), z if spec.zones.has(z) else pk, true)
			if spec.zones.has(z):
				var info: Array = spec.zones[z]
				parts[z] = {"label": info[0], "hp": info[1], "max": info[1], "ar": info[2], "bears": []}
				parts[key].bears.append(z)
		mounts.append(m)
	for m: Dictionary in mounts:
		_limits(m, top.get_node(m.node), body, solid, mounts, top)
	top.data = {"player": false, "kind": "f", "eid": ship, "flag": 0, "bodyH": 0.0, "pal": [0, 0, 0, 0, 0, 0, 0, 0], "root": ^"root", "body": ^"root/body", "parts": parts, "mounts": mounts, "big": true,
		"sp": {"stat": true, "name": spec.name, "P": parts.keys().filter(func(q: String) -> bool: return q.begins_with("main") or q.begins_with("side") or q.begins_with("heavy")).map(func(q: String) -> Array: return [q, parts[q].label, parts[q].hp, parts[q].ar, "gun"])}}
	for c in top.find_children("*", "Node3D", true, false):
		c.owner = top
	var ps := PackedScene.new()
	ps.pack(top)
	ResourceSaver.save(ps, "res://assets/units/%s.scn" % ship, ResourceSaver.FLAG_COMPRESS)
	var tri := 0
	for mi: MeshInstance3D in top.find_children("*", "MeshInstance3D", true, false):
		if not mi.has_meta("scar"): tri += mi.mesh.surface_get_array_index_len(0) / 3
	print(ship, " 部位 ", parts.size(), "　會動的 ", mounts.size(), "　畫出來 ", tri, " 面　長 ", snappedf(float(d.hull.length) * k, 0.1), " 公尺")
	top.free()

func _points(flat: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(0, flat.size(), 3):
		out.append(Vector3(flat[i], flat[i + 1], flat[i + 2]))
	return out

func _many(rows: Array, kind: String, x: float) -> bool:
	return rows.filter(func(r: Dictionary) -> bool: return r.kind == kind and signf(r.at[0]) == signf(x)).size() > 1

func _battery(kind: String, side: String, x: float, z: float) -> String:
	if kind == "main":
		return "main_f" if z > 0.0 else "main_a"
	if side != "" and BATTERY.has(kind):
		return "%s%s" % [BATTERY[kind], side]
	return "eyes" if ["finder", "control", "hood"].has(kind) else ("eyes_air" if ["open", "highdir", "dual"].has(kind) else kind)

func _put(home: Node3D, name: String, mesh: Mesh, part: String, batch := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.set_meta("part", part)
	if batch:                                             # 同款的合成一批畫；命中外形用包住整個零件的凸塊
		mi.set_meta("batch", true)
		var file: String = _mesh.find_key(mesh)
		mi.set_meta("shade", not NO_SHADE.any(func(s: String) -> bool: return file.ends_with("_" + s)))
		if not FRAME.any(func(s: String) -> bool: return file.get_slice("_", 1).begins_with(s)):
			if not _hits.has(mesh):
				_hits[mesh] = mesh.create_convex_shape(true, true)
			mi.set_meta("hit_shape", _hits[mesh])
	home.add_child(mi)
	return mi

## 這一座朝船的每個方向，砲管最少（cam）、最多（lid）抬幾弧度才不會碰到自己的船，以及實際轉得到的範圍（from、to：離正中央幾弧度）。
## 用模型真正的邊線量，砲塔本體與砲管都算。怎麼抬都碰得到的方向就不准轉過去：實船也裝了限位器，不會打到自己
func _limits(m: Dictionary, node: Node3D, body: Node3D, solid: PackedVector3Array, mounts: Array, top: Node3D) -> void:
	var arc: float = m.arc
	m["from"] = -arc
	m["to"] = arc
	if node.get_parent() != body or arc <= 0.0:           # 站在砲塔頂上的跟著砲塔轉；吊車、水上機不轉
		return
	var fixed := TriangleMesh.new()
	fixed.create_from_faces(solid)
	var all := solid.duplicate()
	for o: Dictionary in mounts:                          # 旁邊的砲塔、指揮儀也會擋到砲管；它們的砲管自己會動，不算
		var other := top.get_node(o.node) as Node3D
		var yaw := other.get_node_or_null(^"yaw") as MeshInstance3D
		if other != node and yaw and other.get_parent() == body and other.position.distance_to(node.position) < 26.0:
			var xf := other.transform * yaw.transform
			for v in yaw.mesh.get_faces():
				all.append(xf * v)
	var near := TriangleMesh.new()
	near.create_from_faces(all)
	var house := []
	var skin := PackedVector3Array()
	var wide := 0.0
	for n: String in ["yaw", "ears"]:
		if node.has_node(n):
			house.append_array(_edges(node.get_node(n), 0.0, SKIRT))
			for v in (node.get_node(n) as MeshInstance3D).mesh.get_faces():
				skin.append((node.get_node(n) as MeshInstance3D).transform * v)
				wide = maxf(wide, Vector2(skin[-1].x, skin[-1].z).length())
	var shell := TriangleMesh.new()                       # 反過來也要量：細欄杆插進大片的砲塔側板時，砲塔的邊碰不到它
	if not skin.is_empty():
		shell.create_from_faces(skin)
	var posts := []
	for i in range(0, solid.size() if not skin.is_empty() else 0, 3):
		for j in 3:
			var a := solid[i + j] - node.position
			var b := solid[i + (j + 1) % 3] - node.position
			var close := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, Vector2(a.x, a.z), Vector2(b.x, b.z))
			if a < b and maxf(a.y, b.y) > SKIRT and minf(a.y, b.y) < 3.0 and close.length() < wide:
				if minf(a.y, b.y) < SKIRT:                    # 只看高過座圈的那一段
					if a.y > b.y: a = a.lerp(b, (a.y - SKIRT) / (a.y - b.y))
					else: b = b.lerp(a, (b.y - SKIRT) / (b.y - a.y))
				posts.append([a, b])
	var tubes := []
	var arm := top.get_node_or_null(m.get("arm", ^"")) as Node3D
	if arm:
		for c in arm.get_children():
			tubes.append_array(_edges(c, 0.34, -9.0))
	var n := CAM * 2                                      # 每 2.5 度量一次：這個方向砲管抬在哪一段（least～most）才碰不到船；least＝INF 就是不能轉過去
	var least := PackedFloat32Array()
	var most := PackedFloat32Array()
	var why := {}
	var low := float(m.get("low", 0.0))
	var high := float(m.get("high", 0.0))
	for i in n:
		var bearing := i * TAU / n
		var off := angle_difference(float(m.mid), bearing)
		var turn := Transform3D(Basis(Vector3.UP, bearing), node.position)
		least.append(low)
		most.append(high)
		if absf(off) > arc + 0.05:
			continue
		var at := _strike(fixed, house, turn)
		if at == Vector3.INF and not posts.is_empty():
			at = _strike(shell, posts, Transform3D(Basis(Vector3.UP, -bearing), Vector3.ZERO))
			if at != Vector3.INF:
				at = turn * at
		if at != Vector3.INF:
			why[roundi(rad_to_deg(off))] = "本體 " + str(at.snappedf(0.1))
			least[i] = INF
			continue
		if tubes.is_empty():
			continue
		var steps := ceili((high - low) / deg_to_rad(1.5))    # 上面也可能有平台擋著：取最長的一段空檔
		var start := -1
		var best := Vector2(INF, -INF)
		for s in steps + 2:
			var pitch := lerpf(low, high, minf(1.0, float(s) / steps))
			at = _strike(near, tubes, turn * Transform3D(Basis(Vector3.RIGHT, -pitch), arm.position)) if s <= steps else Vector3.ZERO
			if at == Vector3.INF:
				if start < 0: start = s
				continue
			if s <= steps: why[roundi(rad_to_deg(off))] = "砲管 " + str(at.snappedf(0.1))
			if start >= 0:
				var a := low if start == 0 else lerpf(low, high, float(start) / steps) + deg_to_rad(1.0)
				var b := high if s > steps else lerpf(low, high, float(s - 1) / steps) - deg_to_rad(1.0)
				if b - a > best.y - best.x or best.x == INF: best = Vector2(a, b)
			start = -1
		least[i] = best.x if best.y > best.x else INF
		most[i] = best.y
	# 從平常放的方向往兩邊走，走到不能轉的地方為止，再留 2.5 度。左右 10 度裡要有同一段共用的空檔，轉過去的途中才不會碰到
	var pool := func(i: int, reach: int) -> Vector2:
		var out := Vector2(low, high)
		for j in range(-reach, reach + 1):
			var k := posmod(i + j, n)
			if least[k] != INF: out = Vector2(maxf(out.x, least[k]), minf(out.y, most[k]))
		return out
	var step := TAU / n
	var open := func(off: float) -> bool:
		var i := posmod(roundi((float(m.mid) + off) / step), n)
		var gap: Vector2 = pool.call(i, 4)
		return least[i] != INF and gap.y >= gap.x
	var rest := angle_difference(float(m.mid), float(m.rest))
	if not open.call(rest):
		push_error("%s 平常放的方向就碰到船身：%s" % [m.key, why])
	for way: float in [-1.0, 1.0]:
		var off := rest
		while absf(off + way * step) <= arc + 0.001 and open.call(off + way * step):
			off += way * step
		m["from" if way < 0.0 else "to"] = way * arc if absf(off + way * step) > arc + 0.001 else off - way * step
	if float(m.to) - float(m.from) < arc * 2.0 - 0.05:
		print("　%s 射界 %d～%d（規格 ±%d）　擋到：%s" % [m.key, roundi(rad_to_deg(m.from)), roundi(rad_to_deg(m.to)), roundi(rad_to_deg(arc)), why])
	if arm == null:
		return
	var cam := PackedFloat32Array()
	var lid := PackedFloat32Array()
	for i in CAM:
		var gap: Vector2 = pool.call(i * 2, 2)
		cam.append(gap.x)
		lid.append(gap.y)
	m["cam"] = cam
	m["lid"] = lid

## 線段裡第一個碰到 tri 的位置；都沒碰到就回 INF
func _strike(tri: TriangleMesh, lines: Array, xf: Transform3D) -> Vector3:
	for l: Array in lines:
		var h := tri.intersect_segment(xf * (l[0] as Vector3), xf * (l[1] as Vector3))
		if not h.is_empty():
			return h.position
	return Vector3.INF

## 模型不重複的邊（轉盤的座標）。from＝只要離原點這個比例以外的（砲管根部本來就在防盾裡）；low＝只要高過這裡的（砲塔底緣本來就坐在座圈裡）
func _edges(mi: MeshInstance3D, from: float, low: float) -> Array:
	var f := mi.mesh.get_faces()
	var far := 0.0
	for v in f:
		far = maxf(far, v.z)
	var seen := {}
	for i in range(0, f.size(), 3):
		for j in 3:
			var a := mi.transform * f[i + j]
			var b := mi.transform * f[i + (j + 1) % 3]
			if (from > 0.0 and minf(a.z, b.z) < far * from) or minf(a.y, b.y) < low:
				continue
			var key := [a, b] if a < b else [b, a]
			seen[key] = key
	return seen.values()
