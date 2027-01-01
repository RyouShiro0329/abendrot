class_name RollMesh
extends RefCounted
## 替車輛的網格補上「履帶與輪子怎麼動」的頂點資料（CUSTOM1、CUSTOM2），畫的時候由 shaders/roll.gdshaderinc 照行走距離移動頂點。
## 不改外形、面數、顏色；帶身接縫上的頂點會多一份（位置相同），花紋才接得起來。
## 資料來源是建模腳本裡已知的尺寸（下面的 SPEC：輪心、半徑，照抄腳本裡的數字），履帶每一節怎麼走到下一節則直接從網格裡相鄰兩節的位置算。
## import_models.gd、import_flora.gd 匯入完會自動呼叫；只想替現有的 .res 補資料就跑 tools/add_roll.gd。
##
## 每個頂點：
##   CUSTOM1 ＝ (a, b, c, 類別)    正負號＝左側（+x）或右側；整數部分 ＝ 種類 ＋ 8 × 附加值（0～63）＋ 512（零件編號要跟著板子交錯）
##   CUSTOM2 ＝ (第幾節, 一圈幾節, 節距, 走動時的陰影或顏色)
## 種類（和 roll.gdshaderinc 一致）。0 是不動；沒帶資料的網格，顯示卡讀到的預設值是 (0,0,0,1)，也要當成不動：
const RING := 1         # 轉車台兩端的走行輪：輪軸朝著圓心，在環形軌上滾。輪心＝(CUSTOM2.y, a, b)，c＝1／半徑；沒帶資料的網格讀到的 (0,0,0,1) 的 c 是 0，分得出來
const WHEEL := 7        # 繞 (y,z)＝(a,b) 轉，c＝1／半徑。CUSTOM2：花紋編號、每次最多轉幾弧度（0＝不限）、－、陰影
const LINK := 2         # 履帶板：走到下一節的位置。c＝每節轉幾弧度，(a,b)＝轉動中心；c＝0 時 (a,b)＝每節平移多少
const RISE := 3         # 同上，但這一節前面沒有板：從帶身裡長出來。附加值＝深度（公尺×250＋32）
const SINK := 4         # 同上，但下一節沒有板：沉進帶身裡
const ROD := 5          # 連桿、曲柄銷：不轉，跟著曲柄畫圓。(a,b)＝曲柄向量、c＝1／動輪半徑
const BAND := 6         # 帶身：不動，只有泥和亮斑沿著它流。附加值 1＝帶身上沒有另外做履帶板（要畫出一節一節的縫）
const FMT := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT

## 網格名稱（結尾的 * 代表 L 和 R 兩個，尺寸相同）→ 尺寸，單位是建模腳本的公尺：
##   k     網格是用幾分之一的比例存的（mob_* 是 0.5，場景裡再放大兩倍）
##   w     輪子 [z, y, 半徑]，照抄建模腳本
##   n     網格裡總共該找到幾個輪子（雙片輪、左右兩側都各算一個），對不上就報錯
##   out   輪子外緣最多到半徑的幾倍（凸緣、齒、胎紋）
##   tooth 主動輪的齒是哪個零件編號（超出輪緣，另外認）
##   link  外側履帶板 [零件編號, 面數]；horn 內側導齒
##   one   網格只有一側（左右各放一個，或正中央的單輪），不分左右
##   lop   履帶板、導齒的側面形狀前後或內外不對稱：量轉動時拿各頂點的平均當中心，不能用外框的中心（外框的中心不會跟著板子轉）
##   belt  有帶身；bare 帶身上沒有另外做履帶板，節距用這個數字
##   shape 用建模腳本的路線公式認每一節（面被修剪過，相鄰兩節的頂點對不起來）
const VK := {"link": [21, 12], "horn": [23, 12], "belt": true}
const SPEC := {
	"p3_trk*": {"k": 0.5, "lop": true, "n": 21, "tooth": 25, "link": [20, 20], "horn": [23, 10], "belt": true, "w": [[1.3236, .316, .26], [.754, .316, .26], [.1844, .316, .26], [-.3852, .316, .26], [-.9548, .316, .26], [-1.5244, .316, .26], [1.1897, 1.0, .155], [-.0824, 1.0, .155], [-1.1021, 1.0, .155], [2.1269, .7056, .394], [-2.1836, .7622, .385]]},      # pz3.py
	"p4_trk*": {"k": 0.5, "n": 8, "w": [[-2.05, .40, .36], [-1.23, .40, .36], [-.41, .40, .36], [.41, .40, .36], [1.23, .40, .36], [2.05, .40, .36], [2.62, .70, .38], [-2.58, .68, .36]]},
	"tg_trk*": {"k": 0.5, "n": 9, "w": [[-2.16, .48, .44], [-.72, .48, .44], [.72, .48, .44], [2.16, .48, .44], [-1.44, .48, .44], [0., .48, .44], [1.44, .48, .44], [2.86, .82, .45], [-2.84, .80, .43]]},
	"fm_trk*": {"k": 0.5, "n": 6, "w": [[-1.65, .42, .36], [-.85, .42, .36], [-.05, .42, .36], [.75, .42, .36], [-2.40, .50, .38], [1.90, .50, .38]]},
	"gf_trk*": {"k": 0.5, "n": 8, "tooth": 107, "w": [[-2.0, .50, .42], [-1.3, .50, .42], [-.3, .50, .42], [.4, .50, .42], [1.4, .50, .42], [2.1, .50, .42], [2.75, .60, .48], [-2.85, .60, .46]]},
	"gh_trk*": {"k": 0.5, "n": 17, "tooth": 151, "w": [[-1.55, .34, .27], [-.93, .34, .27], [-.31, .34, .27], [.31, .34, .27], [.93, .34, .27], [1.55, .34, .27], [2.25, .33, .30], [-2.35, .33, .27], [-1.1, .50, .08], [0., .50, .08], [1.1, .50, .08]]},
	"sh_trk*": {"k": 0.5, "n": 17, "tooth": 178, "w": [[-1.6, .33, .27], [-.96, .33, .27], [-.32, .33, .27], [.32, .33, .27], [.96, .33, .27], [1.6, .33, .27], [2.30, .40, .30], [-2.40, .35, .27], [-1.1, .50, .08], [0., .50, .08], [1.1, .50, .08]]},
	"gs_trk*": {"k": 0.5, "n": 13, "w": [[-1.95, .40, .25], [-1.45, .40, .25], [-.95, .40, .25], [-.45, .40, .25], [.05, .40, .25], [.55, .40, .25], [1.05, .40, .25], [1.55, .40, .25], [-2.46, 1.0, .43], [2.26, 1.0, .58], [-1.4, 1.62, .13], [-.2, 1.62, .13], [1.0, 1.62, .13]]},
	"kw_trk*": {"k": 0.5, "n": 5, "w": [[-.85, .30, .25], [-.50, .30, .25], [-.15, .30, .25], [.15, .30, .25], [.30, .30, .24]]},
	"tk_trk*": {"k": 0.5, "n": 9, "tooth": 187, "w": [[-2.1, .38, .32], [-1.68, .38, .32], [-1.26, .38, .32], [-.84, .38, .32], [-.42, .38, .32], [0., .38, .32], [.50, .45, .38], [-2.55, .45, .32], [2.20, .42, .42]]},
	"tm2_trk": {"k": 0.5, "n": 36, "tooth": 175, "w": [[-1.96, .49, .44], [-1.41, .49, .44], [-.86, .49, .44], [-.31, .49, .44], [.24, .49, .44], [.79, .49, .44], [1.34, .49, .44], [1.89, .49, .44], [2.52, .72, .48], [-2.52, .68, .40]]},
	"t_trk": {"k": 1.0, "one": true, "n": 11, "link": [13, 12], "belt": true, "w": [[-2.15, .4, .36], [-1.3, .4, .36], [-.45, .4, .36], [.4, .4, .36], [1.25, .4, .36], [2.1, .4, .36], [2.85, .62, .40], [-2.88, .58, .36], [-1.5, .98, .10], [0., .98, .10], [1.5, .98, .10]]},
	"h_trk": {"k": 1.0, "one": true, "n": 14, "belt": true, "bare": .24, "w": [[-2.75, .38, .34], [-1.97, .38, .34], [-1.19, .38, .34], [-.41, .38, .34], [.37, .38, .34], [1.15, .38, .34], [1.93, .38, .34], [2.71, .38, .34], [3.35, .66, .41], [-3.38, .60, .37], [-2.0, .98, .095], [-.7, .98, .095], [.6, .98, .095], [1.9, .98, .095]]},
	"z_whl*": {"k": 1.0, "lop": true, "n": 9, "tooth": 25, "link": [20, 18], "horn": [23, 12], "belt": true, "w": [[.4119, -.3471, .054], [.1203, -.3471, .054], [-.1712, -.3471, .054], [-.4628, -.3471, .054], [.5936, -.2638, .054], [.3992, .1817, .047], [-.3124, .1817, .047], [.788, -.0254, .1386], [-.7845, -.1735, .131]]},      # igel.py
	"kw_body": {"k": 0.5, "one": true, "n": 1, "w": [[1.42, .34, .34]]},
	"ir_body": {"k": 0.5, "n": 4, "w": [[1.02, .40, .40], [-1.0, .40, .40]]},
	"lb_body": {"k": 0.5, "n": 4, "w": [[2.25, .62, .62], [-1.95, .62, .62]]},
	"op_truck": {"k": 0.5, "n": 6, "w": [[3.8, .475, .475], [.2, .475, .475]]},
	"sh_trl": {"k": 0.5, "n": 2, "w": [[-2.38, -.50, .42]]},
	"tz_whl": {"k": 0.5, "n": 4, "w": [[-1.9, .50, .50], [1.9, .50, .50]]},
	"ms_bog": {"k": 0.5, "n": 24, "out": 1.14, "w": [[-10.1, .46, .46], [-9.1, .46, .46], [-8.1, .46, .46], [-7.1, .46, .46], [-6.1, .46, .46], [-5.1, .46, .46], [5.1, .46, .46], [6.1, .46, .46], [7.1, .46, .46], [8.1, .46, .46], [9.1, .46, .46], [10.1, .46, .46]]},
	"r_gdeck": {"k": 1.0, "n": 8, "w": [[-3.95, .46, .46], [-1.95, .46, .46], [1.95, .46, .46], [3.95, .46, .46]]},
	"r_fdeck": {"k": 1.0, "n": 8, "w": [[-3.95, .46, .46], [-1.95, .46, .46], [1.95, .46, .46], [3.95, .46, .46]]},
	"r_mdeck": {"k": 1.0, "n": 8, "w": [[-3.95, .46, .46], [-1.95, .46, .46], [1.95, .46, .46], [3.95, .46, .46]]},
	"r_loco": {"k": 1.0, "n": 8, "w": [[-1.9, .56, .56], [0., .56, .56], [1.9, .56, .56], [.95, .62, .25]], "rod": [.56, .24]},      # 最後一個是副軸，跟著連桿轉；rod＝動輪半徑、曲柄長
	"bridge": {"k": 1.0, "ring": 12.0, "n": 4, "w": [[11.855, .46, .30]]},      # 列車砲轉車台（tools/blender/turntable.py）；ring＝環形軌半徑
	"sherman_trk*": {"k": 1.0, "shape": "sherman", "n": 11},
	"churchill_trk*": {"k": 1.0, "shape": "churchill", "n": 13},
}

static func spec_name(key: String) -> String:
	if SPEC.has(key):
		return key
	var pair := key.substr(0, key.length() - 1) + "*"
	return pair if SPEC.has(pair) and (key.ends_with("L") or key.ends_with("R")) else ""

# ---- 主程式 ----

## 網格裡一塊相連的零件
class Bit_:
	var v := PackedInt32Array()      # 頂點序號
	var id := 0                      # 零件編號
	var tris := 0
	var lo := Vector3.INF
	var hi := -Vector3.INF
	func mid() -> Vector3:
		return (lo + hi) * 0.5

## 一節履帶的位置：車身側面圖上的 (y, z)、往前走的方向
class Slot:
	var at := Vector2.ZERO
	var dir := Vector2.ZERO
	func into(p: Vector2) -> Vector2:                     # → (沿走向, 朝外)
		var q := p - at
		return Vector2(q.dot(dir), q.dot(out()))
	func out() -> Vector2:
		return Vector2(dir.y, -dir.x)

var pos: PackedVector3Array
var nor: PackedVector3Array
var info: PackedFloat32Array
var color: PackedColorArray
var tri: PackedInt32Array
var how: PackedFloat32Array          # CUSTOM1
var at: PackedFloat32Array           # CUSTOM2
var bits: Array[Bit_] = []
var k := 1.0
var spec := {}
var key := ""
var note := ""
var wrong := ""
var closed := true                   # 履帶板繞成完整一圈（沒有缺口）
var copies := PackedInt32Array()     # 接縫多做的頂點各是哪一個的複製品（重跑時要拿掉）
var sizes := {}                      # 記進網格的 meta：履帶中心離中線多遠、節距、節數…（執行時與測試用）

## 回傳補好資料的新網格；這個網格沒有會動的東西就原樣回傳
static func add(mesh: ArrayMesh, name: String) -> ArrayMesh:
	if spec_name(name) == "":
		return mesh
	var r := RollMesh.new()
	return r.run(mesh, name)

func run(mesh: ArrayMesh, name: String) -> ArrayMesh:
	key = name
	spec = SPEC[spec_name(name)]
	if not spec.has("shape") and not spec.has("link") and not spec.has("belt") and name.contains("_trk"):
		spec = spec.merged(VK)
	k = spec.k
	var a := mesh.surface_get_arrays(0)
	a[Mesh.ARRAY_TANGENT] = null             # 引擎自己補的，沒有用到；匯入時也沒給
	_strip(a, (mesh.get_meta("roll", {}) as Dictionary).get("copies", PackedInt32Array()))
	pos = a[Mesh.ARRAY_VERTEX]
	nor = a[Mesh.ARRAY_NORMAL]
	info = a[Mesh.ARRAY_CUSTOM0]
	color = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	tri = a[Mesh.ARRAY_INDEX]
	how.resize(pos.size() * 4)
	at.resize(pos.size() * 4)
	_split()
	if spec.has("shape"):
		_allied(spec.shape)
	elif spec.has("ring"):
		_ring()
	else:
		_wheels()
		if spec.has("rod"):
			_rods()
		_tracks()
	_widths()
	if wrong != "":
		push_error("roll_mesh %s：%s" % [name, wrong])
		printerr("roll_mesh ", name, "：", wrong)
	a[Mesh.ARRAY_VERTEX] = pos
	a[Mesh.ARRAY_NORMAL] = nor
	a[Mesh.ARRAY_CUSTOM0] = info
	if not color.is_empty():
		a[Mesh.ARRAY_COLOR] = color
	a[Mesh.ARRAY_INDEX] = tri
	a[Mesh.ARRAY_CUSTOM1] = how
	a[Mesh.ARRAY_CUSTOM2] = at
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, FMT)
	sizes["copies"] = copies
	out.set_meta("roll", sizes)
	print("  滾動 ", name, "：", note)
	return out

## 已經補過的網格再跑一次：先回到補之前的樣子（接縫多出來的頂點排在最後面，拿掉、指回原本的），結果才會一樣
func _strip(a: Array, copies: PackedInt32Array) -> void:
	if copies.is_empty():
		return
	var n: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() - copies.size()
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in idx.size():
		if idx[i] >= n:
			idx[i] = copies[idx[i] - n]
	a[Mesh.ARRAY_INDEX] = idx
	a[Mesh.ARRAY_VERTEX] = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).slice(0, n)
	a[Mesh.ARRAY_NORMAL] = (a[Mesh.ARRAY_NORMAL] as PackedVector3Array).slice(0, n)
	a[Mesh.ARRAY_CUSTOM0] = (a[Mesh.ARRAY_CUSTOM0] as PackedFloat32Array).slice(0, n * 4)
	if a[Mesh.ARRAY_COLOR] != null:
		a[Mesh.ARRAY_COLOR] = (a[Mesh.ARRAY_COLOR] as PackedColorArray).slice(0, n)

func gid(v: int) -> int:
	return roundi(info[v * 4 + 1] * 255.0)

func yz(v: int) -> Vector2:
	return Vector2(pos[v].y, pos[v].z)

func set_how(v: int, a: float, b: float, c: float, kind: int, extra := 0) -> void:
	how[v * 4] = a
	how[v * 4 + 1] = b
	how[v * 4 + 2] = c
	how[v * 4 + 3] = float(kind + 8 * extra) * (-1.0 if pos[v].x < -0.02 and not spec.has("one") else 1.0)

func set_at(v: int, a: float, b: float, c: float, d: float) -> void:
	at[v * 4] = a
	at[v * 4 + 1] = b
	at[v * 4 + 2] = c
	at[v * 4 + 3] = d

## 走動時用的顏色：敵方是陰影值；友軍的顏色存在頂點上，把三個顏色塞進一個數字
func tone(v: int) -> float:
	if color.is_empty() or roundi(info[v * 4] * 255.0) <= 14:
		return info[v * 4 + 3]
	return pack(color[v])

static func pack(c: Color) -> float:
	return float(clampi(roundi(c.r * 255.0), 0, 255) * 65536 + clampi(roundi(c.g * 255.0), 0, 255) * 256 + clampi(roundi(c.b * 255.0), 0, 255))

## 切成一塊一塊相連的零件（位置、編號、色鍵都相同的頂點算同一點），照頂點順序排
func _split() -> void:
	var same := {}
	var up := PackedInt32Array()
	up.resize(pos.size())
	for v in pos.size():
		var q := (pos[v] * 20000.0).round()
		var s := Vector4(q.x, q.y, q.z, roundf(info[v * 4 + 1] * 255.0) * 256.0 + roundf(info[v * 4] * 255.0))
		up[v] = same.get_or_add(s, v)
	var top := func(x: int) -> int:
		while up[x] != x:
			up[x] = up[up[x]]
			x = up[x]
		return x
	for i in range(0, tri.size(), 3):
		up[top.call(tri[i + 1])] = top.call(tri[i])
		up[top.call(tri[i + 2])] = top.call(tri[i])
	var list := {}
	for v in pos.size():
		var r: int = top.call(v)
		if not list.has(r):
			list[r] = Bit_.new()
			list[r].id = gid(v)
			bits.append(list[r])
		var b: Bit_ = list[r]
		b.v.append(v)
		b.lo = b.lo.min(pos[v])
		b.hi = b.hi.max(pos[v])
	for i in range(0, tri.size(), 3):
		(list[top.call(tri[i])] as Bit_).tris += 1

## 這塊零件的頂點離 c 最遠、最近多少
func _reach(b: Bit_, c: Vector2) -> Vector2:
	var r := Vector2(INF, 0)
	for v in b.v:
		var d := yz(v).distance_to(c)
		r = Vector2(minf(r.x, d), maxf(r.y, d))
	return r

# ---- 輪子 ----

## 照零件在網格裡的順序走：同心的圓件＝換到那個輪子，後面跟著的螺栓、胎紋、輻條只要整塊在圓裡就是它的
func _wheels() -> void:
	var list: Array = spec.w
	var now := -1
	var x := Vector2.ZERO             # 現在這個輪子的左右範圍
	var found := 0
	var stuck := 0
	var seen := {}
	var sum := {}
	for b in bits:
		if _is_link(b):
			continue
		var mid := Vector2(b.mid().y, b.mid().z)
		var hit := -1
		var far := _reach(b, mid)
		for i in list.size():
			var c := Vector2(list[i][1], list[i][0]) * k
			var r: float = list[i][2] * k
			if mid.distance_to(c) < 0.014 * k + 0.004 and far.y < r * float(spec.get("out", 1.12)) + 0.006 and far.y > r * 0.45 and b.tris > 12:
				hit = i
				break
		if hit >= 0:
			if hit != now or b.lo.x > x.y + 0.03 * k or b.hi.x < x.x - 0.03 * k:
				found += 1
				seen[hit] = true
				now = hit
				x = Vector2(b.lo.x, b.hi.x)
			x = Vector2(minf(x.x, b.lo.x), maxf(x.y, b.hi.x))
		elif now >= 0:
			var c := Vector2(list[now][1], list[now][0]) * k
			var room: float = list[now][2] * k * (1.22 if b.id == spec.get("tooth", -1) else float(spec.get("out", 1.12))) + 0.004
			if _reach(b, c).y > room or b.lo.x < x.x - 0.07 * k or b.hi.x > x.y + 0.07 * k:
				if b.id == spec.get("tooth", -1):
					wrong += "主動輪的齒對不上；"
				continue
			hit = now
			stuck += 1
		if hit < 0:
			continue
		for v in b.v:
			set_how(v, list[hit][1] * k, list[hit][0] * k, 1.0 / (list[hit][2] * k), WHEEL)
			set_at(v, float(hit + 1), 0.0, 0.0, tone(v))
	if found != int(spec.n) or seen.size() != list.size():
		wrong += "找到 %d 個輪子（該有 %d 個），表上 %d 種只對到 %d 種；" % [found, spec.n, list.size(), seen.size()]
	_even(range(pos.size()).filter(func(v: int) -> bool: return kind(v) == WHEEL))
	note += "輪子 %d 個、跟著轉的小件 %d 塊　" % [found, stuck]
	sizes["wheels"] = found

func kind(v: int) -> int:
	return int(absf(how[v * 4 + 3]) + 0.5) & 7

func side(v: int) -> int:
	return 1 if how[v * 4 + 3] >= 0.0 else -1

## 烤在輪子上的陰影是停著時的樣子（上半被車身遮住比較暗），轉起來不能跟著轉：換成同一圈的平均
func _even(list: Array) -> void:
	var sum := {}
	var name := func(v: int) -> Vector4:
		var c := Vector2(how[v * 4], how[v * 4 + 1])
		var q := yz(v) - c
		var n := Vector2(nor[v].y, nor[v].z)
		return Vector4(at[v * 4] * 100.0 + roundf(nor[v].x * 2.0), roundf(q.length() / k * 40.0), roundf(pos[v].x / k * 25.0), roundf(n.dot(q.normalized()) * 2.0) * 1000.0 + info[v * 4] * 255.0)
	for v: int in list:
		var s: Vector4 = name.call(v)
		var c := color[v] if tone(v) > 1.0 else Color(info[v * 4 + 3], 0, 0)
		sum[s] = (sum.get(s, Vector4.ZERO) as Vector4) + Vector4(c.r, c.g, c.b, 1.0)
	for v: int in list:
		var q: Vector4 = sum[name.call(v)]
		q /= q.w
		at[v * 4 + 3] = pack(Color(q.x, q.y, q.z)) if tone(v) > 1.0 else q.x

## 車頭的連桿、曲柄銷、副軸銷
func _rods() -> void:
	var r: float = spec.rod[0]
	var crank: float = spec.rod[1]
	var n := 0
	for b in bits:
		var c := b.mid()
		if absf(c.y - (r - crank)) > 0.012 or absf(c.x) < 0.78 or b.hi.y - b.lo.y > 0.26:
			continue
		var round_ := [-1.9, 0.0, 1.9, 0.95].any(func(z: float) -> bool: return absf(z - c.z) < 0.012) and b.hi.z - b.lo.z < 0.26
		var bar := b.hi.z - b.lo.z > 3.8 and b.hi.z - b.lo.z < 4.1
		if not round_ and not bar:
			continue
		n += 1
		for v in b.v:
			set_how(v, -crank, 0.0, 1.0 / r, ROD)
			set_at(v, 0.0, 0.0, 0.0, tone(v))
	if n != 16:
		wrong += "連桿組該有 16 塊（每側 1 根桿、3 個套環、3 支曲柄銷、1 支副軸銷），找到 %d 塊；" % n
	# 副軸跟著動輪同速轉，不是照自己的半徑
	for v in pos.size():
		if kind(v) == WHEEL and absf(how[v * 4 + 1] - 0.95) < 0.01:
			how[v * 4 + 2] = 1.0 / r
	note += "連桿 %d 塊　" % n

## 轉車台的走行輪
func _ring() -> void:
	var w: Array = spec.w[0]
	var n := 0
	for b in bits:
		var c := b.mid()
		if absf(absf(c.z) - float(w[0])) > 0.02 or absf(c.y - float(w[1])) > 0.02 or absf(b.hi.y - b.lo.y - 2.0 * float(w[2])) > 0.05 or absf(Vector2(c.x, c.z).length() - float(spec.ring)) > 0.02:
			continue
		n += 1
		var axle := Vector3(c.x, 0, c.z).normalized()
		var sum := [Vector4.ZERO, Vector4.ZERO]            # 胎面、側面各用一種平均色，轉起來烤進去的陰影才不會跟著轉
		for v in b.v:
			sum[int(absf(nor[v].dot(axle)) > 0.5)] += Vector4(color[v].r, color[v].g, color[v].b, 1.0)
		for v in b.v:
			var q: Vector4 = sum[int(absf(nor[v].dot(axle)) > 0.5)]
			q /= q.w
			set_how(v, c.y, c.z, 1.0 / float(w[2]), RING)
			set_at(v, float(n), c.x, 0.0, pack(Color(q.x, q.y, q.z)))
	if n != int(spec.n):
		wrong += "找到 %d 個走行輪（該有 %d 個）；" % [n, spec.n]
	sizes["wheels"] = n
	sizes["ring"] = spec.ring
	note += "走行輪 %d 個　" % n

# ---- 履帶 ----

func _is_link(b: Bit_) -> bool:
	for q: String in ["link", "horn"]:
		if spec.has(q) and b.id == int(spec[q][0]) and b.tris == int(spec[q][1]):
			return true
	return false

func _tracks() -> void:
	if not spec.has("belt"):
		return
	for s: float in [1.0, -1.0]:
		var band: Bit_ = null
		var plates: Array[Bit_] = []
		var teeth: Array[Bit_] = []
		for b in bits:
			if (b.mid().x < -0.02) != (s < 0.0) or (b.v.size() and kind(b.v[0]) != 0):
				continue
			if spec.has("link") and b.id == int(spec.link[0]) and b.tris == int(spec.link[1]):
				plates.append(b)
			elif spec.has("horn") and b.id == int(spec.horn[0]) and b.tris == int(spec.horn[1]):
				teeth.append(b)
			elif b.hi.z - b.lo.z > 1.0 * k and b.hi.y - b.lo.y > 0.25 * k and (band == null or b.v.size() > band.v.size()):
				band = b
		if band == null and plates.is_empty():
			continue
		if band == null:
			wrong += "找不到履帶的帶身；"
			return
		var pitch: float = spec.get("bare", 0.0) * k
		if not plates.is_empty():
			pitch = _chain(plates)
			if not teeth.is_empty():
				var whole := closed
				_chain(teeth, pitch)           # 齒和板子要用同一個節距，不然走久了會錯開
				closed = whole
		_band(band, pitch, plates)

## 把一圈履帶板照順序接起來，每一節算出怎麼走到下一節。回傳節距。same＝照別的零件的節距走
func _chain(list: Array[Bit_], same := 0.0) -> float:
	var n := list.size()
	# 走動方向：車往前開，貼地的那一側往車尾走（側面圖上逆著時鐘：車頂往前、車頭往下、車底往後）
	var mid := Vector2.ZERO
	for b in list:
		mid += Vector2(b.mid().y, b.mid().z) / n
	var gap := PackedFloat32Array()
	for i in n:
		var p := Vector2(list[i].mid().y, list[i].mid().z)
		var near := INF
		for j in n:
			if j != i:
				near = minf(near, p.distance_to(Vector2(list[j].mid().y, list[j].mid().z)))
		gap.append(near)
	gap.sort()
	var pitch := gap[n / 2]
	# 每一節的下一節：在走動方向那一側、距離最接近一個節距的
	var next := PackedInt32Array()
	var prev := PackedInt32Array()
	next.resize(n)
	prev.resize(n)
	prev.fill(-1)
	for i in n:
		var p := Vector2(list[i].mid().y, list[i].mid().z)
		var best := 1.6 * pitch
		next[i] = -1
		for j in n:
			var q := Vector2(list[j].mid().y, list[j].mid().z)
			if j == i or p.distance_to(q) >= best or _spin(p - mid, q - mid) <= 0.0:
				continue
			best = p.distance_to(q)
			next[i] = j
		if next[i] >= 0:
			if prev[next[i]] >= 0:
				wrong += "履帶板的順序接不起來；"
				return pitch
			prev[next[i]] = i
	var heads: Array[int] = []
	for i in n:
		if prev[i] < 0:
			heads.append(i)
	closed = heads.is_empty()
	if closed:
		heads.append(0)
		# 節距用著地那一段量：模型在直線和轉彎處的間隔差幾個百分點，貼地的板子要剛好相對地面不動
		var flat := PackedFloat32Array()
		var loop := 0.0
		for i in n:
			var p := yz_mid(list[i])
			var way := yz_mid(list[next[i]]) - p
			loop += way.length()
			if p.x < mid.x and absf(way.x) < way.length() * 0.02:
				flat.append(way.length())
		flat.sort()
		pitch = flat[flat.size() / 2] if flat.size() > 3 else loop / n
	if same > 0.0:
		pitch = same
	# 有缺口的（弧段沒有做板子）：一圈的節數由帶身的長度決定，這裡先照走過的順序編號，_band 再補上缺口占幾節
	var number := 0
	var used := 0
	for h in heads:
		var i := h
		while i >= 0:
			used += 1
			_step(list[i], list[next[i]] if next[i] >= 0 else null, list[prev[i]] if prev[i] >= 0 else null, number, n, pitch)
			number += 1
			i = next[i]
			if i == h:
				break
	if used != n:
		wrong += "履帶板只接到 %d／%d 節；" % [used, n]
	note += "%s %d 節、節距 %.3f　" % ["一圈" if closed else "分段", n, pitch / k]
	return pitch

func yz_mid(b: Bit_) -> Vector2:
	return Vector2(b.mid().y, b.mid().z)

## 兩個方向（y, z）之間往「走動方向」轉了多少（正＝對）
func _spin(a: Vector2, b: Vector2) -> float:
	return a.x * b.y - a.y * b.x

## 一節板子走到下一節的剛體運動
func _step(b: Bit_, to: Bit_, from: Bit_, number: int, n: int, pitch: float) -> void:
	var move := _motion(b, to) if to else (_motion(from, b) if from else Vector3.ZERO)
	if to == null:                      # 後面沒有了：照原本的方向直直走
		move = Vector3(move.x, move.y, 0.0) if absf(move.z) < 0.02 else move
	var what := LINK
	var extra := 0
	if to == null or from == null:
		what = SINK if to == null else RISE
		extra = _depth(_thick(b, move) + 0.012 * k)
	for i in b.v.size():
		var v := b.v[i]
		set_how(v, move.x, move.y, move.z, what, extra)
		var shade := info[v * 4 + 3]
		if to:
			var q := yz(v)
			q = q + Vector2(move.x, move.y) if move.z == 0.0 else (q - Vector2(move.x, move.y)).rotated(move.z) + Vector2(move.x, move.y)
			var twin := _nearest(to, q, pos[v].x, _turned(nor[v], move.z))
			if twin >= 0:
				shade = info[twin * 4 + 3]
		set_at(v, float(number), float(n), pitch, shade)

static func _depth(d: float) -> int:
	return clampi(roundi(d * 250.0) + 32, 0, 63)

## 板子在朝外的方向有多厚
func _thick(b: Bit_, move: Vector3) -> float:
	var c := Vector2(b.mid().y, b.mid().z)
	var dir := Vector2(move.x, move.y).normalized() if move.z == 0.0 else (Vector2(-(c.y - move.y), c.x - move.x) * signf(move.z)).normalized()
	var out := Vector2(dir.y, -dir.x)
	var lo := INF
	var hi := -INF
	for v in b.v:
		lo = minf(lo, yz(v).dot(out))
		hi = maxf(hi, yz(v).dot(out))
	return hi - lo

## 兩塊同形狀的零件之間的轉動：回傳 (轉動中心 y, z, 角度)；幾乎沒轉就是 (平移 y, z, 0)
func _motion(a: Bit_, b: Bit_) -> Vector3:
	var ca := _core(a) if spec.has("lop") else Vector2(a.mid().y, a.mid().z)
	var cb := _core(b) if spec.has("lop") else Vector2(b.mid().y, b.mid().z)
	# 板子是方的，轉 0、90、180 度都疊得起來：從轉得最少的試起，整塊的頂點都對得上才算
	var from := _faces(a)[0]
	var tries := _faces(b).map(func(n: Vector2) -> float: return from.angle_to(n))
	tries.sort_custom(func(p: float, q: float) -> bool: return absf(p) < absf(q))
	for turn: float in tries:
		if not Array(a.v).all(func(v: int) -> bool: return _nearest(b, (yz(v) - ca).rotated(turn) + cb, pos[v].x, _turned(nor[v], turn)) >= 0):
			continue
		var tip := a.v[0]                                  # 法線存檔會少幾位數字：找到對應的頂點之後，用離中心最遠那一點的位置重算角度
		for v in a.v:
			if yz(v).distance_to(ca) > yz(tip).distance_to(ca) + 0.0005:
				tip = v
		var twin := _nearest(b, (yz(tip) - ca).rotated(turn) + cb, pos[tip].x, _turned(nor[tip], turn))
		return motion(ca, cb, (yz(tip) - ca).angle_to(yz(twin) - cb))
	wrong += "第 %d 塊走一節對不上下一塊；" % bits.find(a)
	return motion(ca, cb, 0.0)

## 各角的平均位置（同一個角有好幾個頂點只算一次）
func _core(b: Bit_) -> Vector2:
	var seen := {}
	for v in b.v:
		seen[(pos[v] * 4000.0).round()] = yz(v)
	var sum := Vector2.ZERO
	for p: Vector2 in seen.values():
		sum += p / seen.size()
	return sum

## 這塊板子側面圖上看得到的各個面朝哪裡（單位向量）
func _faces(b: Bit_) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for v in b.v:
		var n := Vector2(nor[v].y, nor[v].z)
		if n.length() > 0.9 and not out.any(func(o: Vector2) -> bool: return o.distance_to(n.normalized()) < 0.05):
			out.append(n.normalized())
	return out

static func _turned(n: Vector3, turn: float) -> Vector3:
	var q := Vector2(n.y, n.z).rotated(turn)
	return Vector3(n.x, q.x, q.y)

## b 上面和這一點同位置（差 4 公釐內）、左右相同的頂點，同一點有好幾個就挑法線最像的；沒有就是 -1
func _nearest(b: Bit_, q: Vector2, x: float, n: Vector3) -> int:
	var best := -1
	var least := INF
	for v in b.v:
		var d := yz(v).distance_to(q) + absf(pos[v].x - x)
		if d >= 0.004:
			continue
		d = snappedf(d, 0.001) + snappedf(1.0 - n.dot(nor[v]), 0.02)
		if d < least - 0.0001:
			best = v
			least = d
	return best

## 從 a 移到 b、同時轉 turn：回傳轉動中心與角度（角度太小就當平移）
static func motion(a: Vector2, b: Vector2, turn: float) -> Vector3:
	if absf(turn) < 0.002:
		return Vector3(b.x - a.x, b.y - a.y, 0.0)
	var d := b - a
	var c := (a + b) * 0.5 + Vector2(-d.y, d.x) * 0.5 / tan(turn * 0.5)
	return Vector3(c.x, c.y, turn)

## 帶身：花紋沿著一圈的長度流。沿外緣量長度，每個頂點照它從帶身中心看過去的方向查
func _band(b: Bit_, pitch: float, plates: Array[Bit_]) -> void:
	var c := Vector2(b.mid().y, b.mid().z)
	var points := PackedVector2Array()
	for v in b.v:
		points.append(yz(v) - c)
	var rim := Geometry2D.convex_hull(points)            # 帶身是繃緊的，外緣就是凸包。頭尾同一點，(y, z) 平面上角度變大＝走動方向
	if Geometry2D.is_polygon_clockwise(rim):
		rim.reverse()
	var run := PackedFloat32Array([0.0])
	for i in rim.size() - 1:
		run.append(run[-1] + rim[i].distance_to(rim[i + 1]))
	var loop := run[-1]
	var n := plates.size() if closed and not plates.is_empty() else roundi(loop / pitch)
	var where := func(p: Vector2) -> float:                     # 這個方向在一圈的第幾節（小數）
		var far := (p - c).normalized() * 100.0
		for i in rim.size() - 1:
			var hit: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, far, rim[i], rim[i + 1])
			if hit != null:
				return (run[i] + rim[i].distance_to(hit)) / loop * n
		wrong += "帶身的頂點查不到位置；"
		return 0.0
	var zero := 0.0
	if not plates.is_empty():
		if not closed:                 # 有缺口：履帶板改用它在帶身上的位置編號
			for q in plates:
				var i := roundf(where.call(Vector2(q.mid().y, q.mid().z)))
				for v in q.v:
					at[v * 4] = fposmod(i, n)
					at[v * 4 + 1] = n
		else:
			for q in plates:
				if at[q.v[0] * 4] == 0.0:
					zero = where.call(Vector2(q.mid().y, q.mid().z))
	for v in b.v:
		set_how(v, 0.0, 0.0, 0.0, BAND, 1 if spec.has("bare") else 0)
		set_at(v, fposmod(float(where.call(yz(v))) - zero, n), n, loop / n if spec.has("bare") else pitch, info[v * 4 + 3])
	_seam(b, n)
	sizes["pitch"] = pitch / k
	sizes["links"] = n
	note += "帶身一圈 %.2f 公尺＝%d 節　" % [loop / k, n]

## 接縫：同一個三角形的頂點一個在最後一節、一個在第一節，中間會把整圈的花紋擠在一起。第一節那邊的頂點多做一份，編到最後一節後面
func _seam(b: Bit_, n: int) -> void:
	var mine := {}
	for v in b.v:
		mine[v] = true
	var twin := {}
	for i in range(0, tri.size(), 3):
		if not mine.has(tri[i]):
			continue
		var hi := maxf(at[tri[i] * 4], maxf(at[tri[i + 1] * 4], at[tri[i + 2] * 4]))
		for j in 3:
			var v := tri[i + j]
			if hi - at[v * 4] < n * 0.5:
				continue
			if not twin.has(v):
				twin[v] = pos.size()
				copies.append(v)
				pos.append(pos[v])
				nor.append(nor[v])
				if not color.is_empty():
					color.append(color[v])
				for q in 4:
					info.append(info[v * 4 + q])
					how.append(how[v * 4 + q])
					at.append(at[v * 4 + q])
				at[twin[v] * 4] += n
			tri[i + j] = twin[v]

## 履帶（沒有履帶就是輪子）的中心離這個網格的中線多遠：左右兩側走的距離差多少要用
func _widths() -> void:
	var lo := INF
	var hi := -INF
	var any := range(pos.size()).any(func(v: int) -> bool: return kind(v) in [LINK, BAND])
	for v in pos.size():
		if kind(v) in ([LINK, BAND] if any else [WHEEL, RING]):
			lo = minf(lo, absf(pos[v].x))
			hi = maxf(hi, absf(pos[v].x))
	sizes["x"] = 0.0 if spec.has("one") else (lo + hi) * 0.5
	sizes["k"] = k
	sizes["band"] = any

# ---- 友軍戰車 ----
# 這兩輛的網格刪過看不見的面，每一節剩下的面不完全一樣，沒辦法拿相鄰兩節比對：照建模腳本的路線公式重算每一節的位置，再看每塊零件屬於哪一節。

## 雪曼的路線（tools/blender/sherman.py 的 belt()）：主動輪、頭尾路輪、惰輪、三個托帶輪的外切線，等分 79 節
const SHERMAN := {"links": 79, "sprocket": [2.50, .745, .315], "idler": [-2.51, .70, .279], "bogies": [1.59, .115, -1.33], "teeth": 13}
## 邱吉爾的路線（tools/blender/churchill.py 的 track_path()）：路輪、惰輪、驅動輪外面的凸包，每節 .2022 公尺
const CHURCHILL := {"idler": [3.08, 1.15], "sprocket": [-3.0, 1.10], "pitch": .2022}

static func sherman_path() -> Array[Slot]:
	var b: Array = SHERMAN.bogies
	var c := [SHERMAN.sprocket, [b[0] + .425, .340, .260], [b[2] - .425, .340, .260], SHERMAN.idler, [b[2] - .48, .91, .085], [b[1] - .48, .91, .085], [b[0] - .48, .91, .085]]
	var n := c.size()
	var touch := []
	for i in n:
		var p := Vector2(c[i][0], c[i][1])
		var q := Vector2(c[(i + 1) % n][0], c[(i + 1) % n][1])
		touch.append((q - p).angle() + acos((c[i][2] - c[(i + 1) % n][2]) / p.distance_to(q)))
	var pts := PackedVector2Array()       # (z, y)
	for i in n:
		var a0: float = touch[i - 1]
		var turn := fposmod(a0 - touch[i], TAU)
		if turn > 1.5 * PI:
			turn = 0.0
		var steps := maxi(1, roundi(turn / .12))
		for j in steps + 1:
			pts.append(Vector2(c[i][0], c[i][1]) + Vector2.from_angle(a0 - turn * j / steps) * float(c[i][2]))
	return _cut(pts, SHERMAN.links, 0.5)

static func churchill_path() -> Array[Slot]:
	var pts := PackedVector2Array()
	var list := [[2.52, .446, .195]]
	for i in 9:
		list.append([1.92 - .4834 * i, .27, .195])
	list.append_array([[-2.59, .434, .195], [CHURCHILL.idler[0], CHURCHILL.idler[1], .385], [CHURCHILL.sprocket[0], CHURCHILL.sprocket[1], .36]])
	for w: Array in list:
		for i in 40:
			pts.append(Vector2(w[0], w[1]) + Vector2.from_angle(i / 40.0 * TAU) * float(w[2]))
	var hull := Geometry2D.convex_hull(pts)
	hull.remove_at(hull.size() - 1)
	if not Geometry2D.is_polygon_clockwise(hull):       # (z, y)：車頂往前、車頭往下、車底往後
		hull.reverse()
	var from := 0
	for i in hull.size():                               # 從車頂最後面那一點開始
		if (10.0 if hull[i].y > 1.3 else 0.0) - hull[i].x > (10.0 if hull[from].y > 1.3 else 0.0) - hull[from].x:
			from = i
	var loop := PackedVector2Array()
	for i in hull.size():
		loop.append(hull[(from + i) % hull.size()])
	var total := 0.0
	for i in loop.size():
		total += loop[i].distance_to(loop[(i + 1) % loop.size()])
	return _cut(loop, roundi(total / float(CHURCHILL.pitch)), 0.0)

## 把封閉的折線（z, y）等分成 n 節；off＝第一節從第幾節開始
static func _cut(pts: PackedVector2Array, n: int, off: float) -> Array[Slot]:
	var total := 0.0
	for i in pts.size():
		total += pts[i].distance_to(pts[(i + 1) % pts.size()])
	var out: Array[Slot] = []
	for i in n:
		var s := (i + off) / n * total
		for j in pts.size():
			var a := pts[j]
			var b := pts[(j + 1) % pts.size()]
			var d := a.distance_to(b)
			if s <= d or j == pts.size() - 1:
				var p := a.lerp(b, s / d)
				var slot := Slot.new()
				slot.at = Vector2(p.y, p.x)
				out.append(slot)
				break
			s -= d
	for i in n:                                         # 雪曼的板子朝前後兩節的連線，邱吉爾朝下一節
		var a := out[i - 1].at if off > 0.0 else out[i].at
		out[i].dir = (out[(i + 1) % n].at - a).normalized()
	return out

func _allied(which: String) -> void:
	var path := sherman_path() if which == "sherman" else churchill_path()
	var n := path.size()
	var pitch := 0.0
	for i in n:
		pitch += path[i].at.distance_to(path[(i + 1) % n].at) / n
	var wheels := []                    # [z, y, 半徑, 零件編號…, 每次最多轉幾弧度]
	if which == "sherman":
		wheels = [[2.50, .745, pitch * float(SHERMAN.teeth) / TAU, [32], 0.0], [-2.51, .70, .272, [33], 0.0]]
		for z: float in SHERMAN.bogies:
			wheels.append_array([[z + .42, .334, .252, [31], 0.0], [z - .42, .334, .252, [31], 0.0], [z - .48, .91, .083, [28, 29, 30], 0.0]])
	else:
		wheels = [[3.08, 1.15, .335, [34], 0.0], [-3.0, 1.10, .31, [34], 0.0], [2.52, .446, .168, [35, 37], 0.0], [-2.59, .434, .168, [35, 37], 0.0]]
		for i in 9:
			wheels.append([1.92 - .4834 * i, .27, .168, [35, 37], 0.0])
	var done := {}
	var stuck := 0
	for b in bits:
		for i in wheels.size():
			var w: Array = wheels[i]
			var far := _reach(b, Vector2(w[1], w[0]))
			if not (w[3] as Array).has(b.id) or far.y > float(w[2]) * 1.16 or maxf(absf(b.lo.x), absf(b.hi.x)) < 0.93:
				continue
			done[i] = true
			stuck += 1
			var tooth := which == "churchill" and i == 1 and far.x > .28           # 齒圈只做了車尾露出來的那一半：每次只轉一齒，再跳回來
			for v in b.v:
				set_how(v, w[1], w[0], 1.0 / float(w[2]), WHEEL)
				set_at(v, float(i + 1), 0.55 if tooth else 0.0, 0.0, tone(v))
			break
	if done.size() != wheels.size() or wheels.size() != int(spec.n):
		wrong += "找到 %d 個輪子（該有 %d 個）；" % [done.size(), spec.n]
	_even(range(pos.size()).filter(func(v: int) -> bool: return kind(v) == WHEEL))
	var plates := _sherman_belt(path, pitch) if which == "sherman" else _churchill_belt(path, pitch)
	sizes["wheels"] = done.size()
	sizes["pitch"] = pitch
	sizes["links"] = n
	note += "輪子 %d 個（%d 塊）　履帶 %d 節、節距 %.4f、%d 塊" % [done.size(), stuck, n, pitch, plates]

## 每一節走到下一節的運動
func _moves(path: Array[Slot]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in path.size():
		var q := path[(i + 1) % path.size()]
		out.append(motion(path[i].at, q.at, path[i].dir.angle_to(q.dir)))
	return out

## 這塊零件在第 i 節自己的座標裡佔的範圍：x＝沿走向、y＝朝外
func _local(b: Bit_, s: Slot) -> Rect2:
	var r := Rect2(s.into(yz(b.v[0])), Vector2.ZERO)
	for v in b.v:
		r = r.expand(s.into(yz(v)))
	return r

const SWAP := 64                       # 附加值加上這個：零件編號跟著板子交錯（34、35 或 32、33 成對）

func _sherman_belt(path: Array[Slot], pitch: float) -> int:
	var n := path.size()
	var moves := _moves(path)
	var list := []                     # [零件, 第幾節, 種類, 範圍]
	var have := {"plate": {}, "rib": {}}      # 哪幾節有單片板、防滑筋
	var long := {}                     # 哪幾節屬於併起來的長板
	for b in bits:
		if b.id != 34 and b.id != 35:
			continue
		var wide := b.hi.x - b.lo.x > 0.3
		var best := INF
		var at_ := 0
		var box := Rect2()
		var what := ""
		for i in range(b.id - 34, n, 2):
			var r := _local(b, path[i])
			var name := "edge" if not wide else ("rib" if r.position.y > .03 else "plate")
			var off := absf(r.position.x + pitch * 0.5 - .007) if name == "plate" else absf(r.get_center().x - (0.0 if name == "rib" else pitch * 0.5))
			off += absf(r.position.y) if name == "plate" else (0.0 if r.position.y > -0.08 and r.end.y < 0.13 else 1.0)
			if off < best:
				best = off
				at_ = i
				box = r
				what = name
		if best > 0.03:
			wrong += "第 %d 塊找不到是哪一節（差 %.3f）；" % [bits.find(b), best]
		list.append([b, at_, what, box])
		if what == "plate" and box.size.x > pitch * 1.5:
			for q in roundi((box.size.x + .014) / pitch):
				long[posmod(at_ + q, n)] = box.end.y
		elif what != "edge":
			have[what][at_] = box.end.y
	if long.size() + have.plate.size() != n:
		wrong += "履帶板只認出 %d／%d 節；" % [long.size() + have.plate.size(), n]
	var groups := {}                   # 走動時的顏色：同一種面、前後幾節平均
	for q: Array in list:
		var b: Bit_ = q[0]
		var i: int = q[1]
		var after := (i + 1) % n
		for v in b.v:
			var p := path[i].into(yz(v))
			if q[2] == "plate" and long.has(i):
				var end := posmod(i + roundi(((q[3] as Rect2).size.x + .014) / pitch) - 1, n)
				var mine := i
				# 長板本身不動；只有接著單片板的那一頭，邊跟著板子伸縮，接縫才不會露空
				if p.x < 0.0 and have.plate.has(posmod(i - 1, n)):
					set_how(v, moves[i].x, moves[i].y, moves[i].z, LINK, SWAP)
				elif p.x > (q[3] as Rect2).size.x * 0.5 and have.plate.has((end + 1) % n):
					mine = end
					set_how(v, moves[end].x, moves[end].y, moves[end].z, LINK, SWAP)
				else:
					set_how(v, 0, 0, 0, BAND, 1 + SWAP)
				var s := path[mine].into(yz(v)).x / pitch
				if mine != i:
					s += float(posmod(end - i, n))
				set_at(v, i + s, n, pitch, 0)
			elif q[2] == "plate":
				var next: float = have.plate.get(after, long.get(after, 0.0))
				var step_: float = float((q[3] as Rect2).end.y) - next
				if p.y > .03 and absf(step_) > .004:         # 壓進地裡的那幾節板子比較厚：走過去時慢慢變薄
					set_how(v, moves[i].x, moves[i].y, moves[i].z, SINK, _depth(step_) + SWAP)
				else:
					set_how(v, moves[i].x, moves[i].y, moves[i].z, LINK, SWAP)
				set_at(v, i, n, pitch, 0)
			else:
				var kind_ := LINK
				var extra := SWAP
				if q[2] == "rib" and not have.rib.has(after):
					kind_ = SINK
					extra = _depth(.036) + SWAP
				elif q[2] == "rib" and not have.rib.has(posmod(i - 1, n)):
					kind_ = RISE
					extra = _depth(.036) + SWAP
				set_how(v, moves[i].x, moves[i].y, moves[i].z, kind_, extra)
				set_at(v, i, n, pitch, 0)
			_group(groups, v, str(q[2]) + str(b.tris > 4), path[i], i + p.x / pitch if q[2] == "plate" else float(i))
	_blend(groups, n)
	return list.size()

func _churchill_belt(path: Array[Slot], pitch: float) -> int:
	var n := path.size()
	var moves := _moves(path)
	var list := []
	var have := {}
	for b in bits:
		if b.id != 32 and b.id != 33:
			continue
		var what: String = {43: "slab", 56: "shoe", 38: "pad", 9: "horn"}.get(roundi((b.hi.x - b.lo.x) * 100.0), "")
		var mid: float = {"slab": .101, "shoe": .09, "pad": .168, "horn": .105}.get(what, 0.0)
		var best := INF
		var at_ := 0
		for i in n:
			var r := _local(b, path[i])
			var off := absf(r.get_center().x - mid) + (0.0 if r.position.y > -.1 and r.end.y < .08 else 1.0)
			if off < best:
				best = off
				at_ = i
		if what == "" or best > .05:
			wrong += "第 %d 塊找不到是哪一節（%s 差 %.3f）；" % [bits.find(b), what, best]
		list.append([b, at_, what])
		have.get_or_add(what, {})[at_] = true
	var groups := {}
	for q: Array in list:
		var b: Bit_ = q[0]
		var i: int = q[1]
		var mine: Dictionary = have[q[2]]
		var first := not mine.has(posmod(i - 1, n))
		var last := not mine.has((i + 1) % n)
		for v in b.v:
			var p := path[i].into(yz(v))
			var kind_ := LINK
			var extra := SWAP
			if q[2] != "slab" and (first or last):
				kind_ = SINK if last else RISE
				extra = _depth(-.075 if q[2] == "horn" else .065) + SWAP
			if q[2] == "slab" and first and p.x < 0.1:      # 剛從護板底下出來的那一節：後緣留在護板裡、只有前緣往前走，才不會露出空隙
				set_how(v, 0, 0, 0, BAND, SWAP)
			else:
				set_how(v, moves[i].x, moves[i].y, moves[i].z, kind_, extra)
			set_at(v, i, n, pitch, 0)
			_group(groups, v, str(q[2]), path[i], float(i))
	_blend(groups, n)
	return list.size()

## 停著的時候每一節顏色都不一樣（沾泥、生鏽、烤進去的陰影）。走動時每一節會跳回原位，這些差別就會在原地閃：
## 所以走動時換成前後幾節的平均，深淺改由 roll.gdshaderinc 的花紋提供（跟著板子走）
func _group(groups: Dictionary, v: int, what: String, s: Slot, where: float) -> void:
	var n := Vector2(nor[v].y, nor[v].z)
	var name := "%s %d %d %d" % [what, roundi(n.dot(s.dir)), roundi(n.dot(s.out())), roundi(nor[v].x * signf(pos[v].x))]
	(groups.get_or_add(name, []) as Array).append([v, where])

func _blend(groups: Dictionary, n: int) -> void:
	for g: String in groups:
		var sum: Array[Vector4] = []
		sum.resize(n)
		sum.fill(Vector4.ZERO)
		for q: Array in groups[g]:
			var c := color[q[0]]
			sum[posmod(roundi(q[1]), n)] += Vector4(c.r, c.g, c.b, 1.0)
		for q: Array in groups[g]:
			var s := Vector4.ZERO
			var reach := 4
			while s.w < 1.0 or reach == 4:
				s = Vector4.ZERO
				for o in range(-reach, reach + 1):
					s += sum[posmod(roundi(q[1]) + o, n)]
				reach += 4
			at[int(q[0]) * 4 + 3] = pack(Color(s.x / s.w, s.y / s.w, s.z / s.w))
