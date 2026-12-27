class_name TerrainData
extends Resource
## 一張地圖的地面資料：高度格點、地面底圖、通行資料。由 tools/import_map.gd 產生。

@export var nx := 0                       # 高度格點的行數（x 方向）
@export var nz := 0                       # 高度格點的列數（z 方向）
@export var origin := Vector2.ZERO        # 第一個格點的位置（x, z）
@export var cell := Vector2.ONE           # 格距（x, z）
@export var heights := PackedFloat32Array()
@export var ground: Image                 # 地面底圖：RGB＝顏色，A＝地表種類（0～11）；每 2 公尺一格
@export var ground_origin := Vector2.ZERO # 底圖左上角對應的世界座標（x, z）
@export var ground_size := Vector2.ONE    # 底圖涵蓋的範圍（公尺）
@export var paint: Image                  # 地面細圖（只給畫面用）：RGB＝顏色，A＝地表種類；每 1 公尺一格，不含道路（道路由 feat 畫）
@export var feat: Image                   # 線狀地物與河岸的距離圖（tools/map/build_map.py）：R＝到線中心的距離÷半寬，G＝線的種類，B＝到河心的距離
@export var field: Image                  # 田的資料：R＝離田界多遠（每格 0.1 公尺），G＝犁溝方向（0～255 對應 0～180 度）
@export var decks := PackedFloat32Array() # 橋面：每座 7 個數（中心 x、z，沿橋方向 x、z，半長，半寬，橋面高度）。橋下的地面是挖空的河道，站在橋面範圍內時高度算橋面
@export var shore := PackedFloat32Array()  # 低潮線：從 ground_origin.x 起每公尺一個 z（畫浪花與濕沙用）
@export var masks := PackedByteArray()    # 通行資料，和底圖同一組格子，每格 3 個位元組：減速×100、旗標（1 深水、2 陡坡）、減速原因序號
@export var slow_names := PackedStringArray()

## 沒有地圖時用的起伏地面（單位陳列場用）
static func noise(half: float, seed_value: int, relief: float) -> TerrainData:
	var d := TerrainData.new()
	var step := 2.0
	d.nx = int(half * 2.0 / step) + 1
	d.nz = d.nx
	d.origin = Vector2(-half, -half)
	d.cell = Vector2(step, step)
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.012
	n.fractal_octaves = 3
	d.heights.resize(d.nx * d.nz)
	for j in d.nz:
		for i in d.nx:
			d.heights[j * d.nx + i] = n.get_noise_2d(-half + i * step, -half + j * step) * relief
	return d

## 鋪成一整片草地（沒有路、河、田、海岸），給設定頁的畫面預覽這種小場景用。
## 地面著色器五張圖都要有：少給一張，讀到的是預設的白色，地面就會變成一片白（2026-12-25 設定頁預覽真的發生過）
func lawn(color: Color) -> void:
	ground_origin = origin
	ground_size = Vector2(nx - 1, nz - 1) * cell
	var w := nx - 1
	ground = Image.create(w, w, false, Image.FORMAT_RGBA8)
	ground.fill(Color(color, 0.0))                         # 透明度那一格是地面種類：0＝草
	paint = ground.duplicate()
	feat = Image.create(w, w, false, Image.FORMAT_RGB8)
	feat.fill(Color(1.0, 0.0, 1.0))                        # 離任何道路、河都很遠
	field = Image.create(w, w, false, Image.FORMAT_RG8)
	shore.resize(w)
	shore.fill(-9999.0)

## 五張圖齊不齊
func painted() -> bool:
	return ground != null and paint != null and feat != null and field != null and not shore.is_empty()

## 地面高度：和畫出來的地面用同一套三角形內插，腳才會剛好踩在地面上
func height(x: float, z: float) -> float:
	var fx := clampf((x - origin.x) / cell.x, 0.0, nx - 1.001)
	var fz := clampf((z - origin.y) / cell.y, 0.0, nz - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var a := heights[j * nx + i]
	var b := heights[j * nx + i + 1]
	var c := heights[(j + 1) * nx + i]
	var d := heights[(j + 1) * nx + i + 1]
	var ground := a + (b - a) * u + (c - a) * v if u + v <= 1.0 else d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)
	var k := deck_at(x, z)             # 在橋面範圍內：高度是橋面
	return maxf(ground, decks[k + 6]) if k >= 0 else ground

## 這個位置在哪一座橋的橋面上（回傳 decks 裡的起始位置，不在橋上回傳 -1）。橋只有幾座，逐一比就好。
func deck_at(x: float, z: float) -> int:
	var k := 0
	while k < decks.size():
		var dx := x - decks[k]
		var dz := z - decks[k + 1]
		if absf(dx * decks[k + 2] + dz * decks[k + 3]) < decks[k + 4] and absf(dx * decks[k + 3] - dz * decks[k + 2]) < decks[k + 5]:
			return k
		k += 7
	return -1

func _cell_index(x: float, z: float) -> int:
	if ground == null:
		return -1
	var w := ground.get_width()
	var h := ground.get_height()
	var i := int(floor((x - ground_origin.x) / ground_size.x * w))
	var j := int(floor((z - ground_origin.y) / ground_size.y * h))
	return -1 if i < 0 or j < 0 or i >= w or j >= h else j * w + i

## 地表種類（0～11；地圖外回傳 -1）。0、1、11 是會長草的地
func surface(x: float, z: float) -> int:
	var k := _cell_index(x, z)
	if k < 0:
		return -1
	var w := ground.get_width()
	return int(round(ground.get_pixel(k % w, k / w).a * 255.0))

## 減速權重（0＝正常；舊版的速度是 ×(1−0.42×權重)）
func slow(x: float, z: float) -> float:
	var k := _cell_index(x, z)
	return 0.0 if k < 0 or masks.is_empty() else masks[k * 3] / 100.0

func slow_reason(x: float, z: float) -> String:
	var k := _cell_index(x, z)
	return "" if k < 0 or masks.is_empty() else slow_names[masks[k * 3 + 2]]

## 深水（過不去）。站在橋面上不算
func deep(x: float, z: float) -> bool:
	var k := _cell_index(x, z)
	return k >= 0 and not masks.is_empty() and masks[k * 3 + 1] & 1 != 0 and deck_at(x, z) < 0

## 這附近 4 公尺內的高低差。壕溝、河岸約 3 公尺，海崖 6 公尺以上：用來分辨「爬得上去的矮坎」和「爬不上去的崖」
func relief(x: float, z: float) -> float:
	var lo := height(x, z)
	var hi := lo
	for i in 8:
		for r: float in [2.0, 4.0]:
			var h := height(x + sin(i * PI / 4.0) * r, z + cos(i * PI / 4.0) * r)
			lo = minf(lo, h)
			hi = maxf(hi, h)
	return hi - lo

## 陡坡（只擋往上走；矮坎有腿的還是爬得上去，見 battle/mover.gd）
func steep(x: float, z: float) -> bool:
	var k := _cell_index(x, z)
	return k >= 0 and not masks.is_empty() and masks[k * 3 + 1] & 2 != 0
