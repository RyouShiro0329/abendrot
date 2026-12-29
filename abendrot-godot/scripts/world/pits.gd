class_name Pits
extends RefCounted
## 工事挖在地裡的坑與坑道：迫擊砲坑、托布魯克坑、火箭砲的淺坑、觀測所與碉堡的後門坑道。
## 起因（主人 2026-12-28）：8 公分迫擊砲整座埋在土裡。坑壁、坑底都在模型裡，但地形是一整片，草皮直接蓋在坑口上。
## 坑口的形狀寫在單位規格表的 dig（abendrot-game/emplace.js）：[x, z, 半徑] 圓坑；[x, z, 寬, 長, 轉角] 方坑或坑道，數字是單位自己的座標、公尺。
## 單位都擺好之後 battle.gd 叫一次 dig()，之後：
##   地面    terrain.gd 照坑口把地面剪開（真的有洞，看得到裡面）；草不長在坑口上（grass.gd）
##   彈道    砲彈、火箭可以飛進坑裡打到裡面的東西（Gfx.bottom()）；以前會先撞到蓋在上面的地面
##   走路    坑口當成擋路的東西（mover.gd），座機與車輛走不進去，也就不會掉下去卡住。走路用的高度（Gfx.height()）不變

## 砲廓的室內地板（規格表的 floor，格式和 dig 一樣）：地板和外面的地面同高，草地會從地板裡透出來、兩個面搶著顯示。所以室內的草地也照輪廓剪掉、不長草；
## 但它不是坑：走路、彈道都照舊，只有 terrain.gd 和 grass.gd 看得到。輪廓的邊要埋在牆裡，後門那一端不能超出地板，不然會看到洞。

const DEEP := 3.0                # 坑裡的「地面」算低多少（彈道用；比最深的坑再深一點，砲彈才會打到模型的坑底）
const CELL := 16.0
const SIDES := 20                # 圓坑用幾邊形

static var all: Array[PackedVector2Array] = []           # 每個坑口一個凸多邊形（世界座標 x、z）
static var indoor := 0           # all 從第幾個開始是室內地板，不是坑
static var _grid := {}

static func clear() -> void:
	all.clear()
	indoor = 0
	_grid.clear()

static func dig(units: Array) -> void:
	clear()
	for key: String in ["dig", "floor"]:
		indoor = all.size()
		for u: Unit in units:
			if u.is_static:
				for shape: Variant in Spec.of(u).get(key, []):      # 三個數字的在匯入時會變成 Vector3
					_add(_outline([shape.x, shape.y, shape.z] if shape is Vector3 else shape, u))

static func _outline(s: Array, u: Unit) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var c := Vector2(s[0], s[1])
	if s.size() == 3:
		for i in SIDES:
			pts.append(c + Vector2.from_angle(TAU * i / SIDES) * float(s[2]))
	else:
		var turn := -float(s[4]) if s.size() > 4 else 0.0
		for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			pts.append(c + (k * Vector2(s[2], s[3]) * 0.5).rotated(turn))
	if u.mirrored:                   # 整座左右鏡像的側射砲廓：輪廓也鏡像，順序倒過來才還是同一個繞向
		for i in pts.size():
			pts[i].x = -pts[i].x
		pts.reverse()
	var out := PackedVector2Array()
	for p in pts:
		out.append(Vector2(u.pos.x, u.pos.z) + p.rotated(-u.yaw))
	return out

static func _add(poly: PackedVector2Array) -> void:
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	box = box.grow(6.0)              # 留 6 公尺：推開座機時查得到旁邊的坑
	for i in range(floori(box.position.x / CELL), floori(box.end.x / CELL) + 1):
		for j in range(floori(box.position.y / CELL), floori(box.end.y / CELL) + 1):
			var key := Vector2i(i, j)
			if not _grid.has(key):
				_grid[key] = []
			_grid[key].append(all.size())
	all.append(poly)

static func _near(x: float, z: float) -> Array:
	return _grid.get(Vector2i(floori(x / CELL), floori(z / CELL)), [])

## 是不是坑（走不進去、砲彈飛得進去）
static func has(x: float, z: float) -> bool:
	return _inside(x, z, indoor)

## 地面有沒有被剪開：坑，或砲廓的室內
static func open(x: float, z: float) -> bool:
	return _inside(x, z, all.size())

static func _inside(x: float, z: float, upto: int) -> bool:
	for i: int in _near(x, z):
		if i < upto and _depth(all[i], Vector2(x, z)) < 0.0:
			return true
	return false

## 離凸多邊形邊線多遠（裡面是負的，取最近的那條邊）
static func _depth(poly: PackedVector2Array, p: Vector2) -> float:
	var worst := -INF
	for i in poly.size():
		var a := poly[i]
		var e := (poly[(i + 1) % poly.size()] - a).normalized()
		worst = maxf(worst, (p - a).dot(Vector2(e.y, -e.x)))
	return worst

## 把站在坑口（含 pad 公尺以內）的單位推出去
static func block(u: Unit, pad: float) -> void:
	for i: int in _near(u.pos.x, u.pos.z):
		if i >= indoor:
			continue
		var p := Vector2(u.pos.x, u.pos.z)
		var depth := _depth(all[i], p)
		if depth >= pad:
			continue
		p = _out(all[i], p, pad) if depth < 0.0 else _off(all[i], p, pad)
		u.pos.x = p.x
		u.pos.z = p.y

## 站在坑口外面、太靠近坑邊：往外推到離坑邊 pad 公尺
static func _off(poly: PackedVector2Array, p: Vector2, pad: float) -> Vector2:
	var at := p
	var best := INF
	for k in poly.size():
		var q := Geometry2D.get_closest_point_to_segment(p, poly[k], poly[(k + 1) % poly.size()])
		if q.distance_to(p) < best:
			best = q.distance_to(p)
			at = q
	if best >= pad:
		return p
	return at + (p - at).normalized() * pad if best > 0.001 else _out(poly, p, pad)

## 已經在坑口裡面：從最近的一邊出去。砲位和坑道連在一起時，那一邊外面可能是另一個坑口，就換下一邊
static func _out(poly: PackedVector2Array, p: Vector2, pad: float) -> Vector2:
	var ways := []
	for k in poly.size():
		var a := poly[k]
		var e := poly[(k + 1) % poly.size()] - a
		var q := Geometry2D.get_closest_point_to_segment(p, a, a + e) + Vector2(e.y, -e.x).normalized() * pad
		ways.append([q.distance_to(p), q])
	ways.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for w: Array in ways:
		if not has(w[1].x, w[1].y):
			return w[1]
	return ways[0][1]

## 把一個三角形（頂點 xyz）扣掉所有碰得到的坑口，回傳剩下的三角形頂點（每三個一組，繞向不變）
static func carve(tri: PackedVector3Array, near: Array) -> PackedVector3Array:
	var left: Array[PackedVector3Array] = [tri]
	for i: int in near:
		var next: Array[PackedVector3Array] = []
		for poly in left:
			next.append_array(_minus(poly, all[i]))
		left = next
	var out := PackedVector3Array()
	for poly in left:
		for k in range(1, poly.size() - 1):
			if (poly[k] - poly[0]).cross(poly[k + 1] - poly[0]).length() > 0.0001:      # 坑角剛好在格線上會剪出面積是零的碎片，不要
				out.append_array([poly[0], poly[k], poly[k + 1]])
	return out

## 凸多邊形減凸多邊形：沿著坑口每條邊切一刀，外側的留下來，內側的再給下一刀切
static func _minus(poly: PackedVector3Array, hole: PackedVector2Array) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var rest := poly
	for i in hole.size():
		var a := hole[i]
		var e := hole[(i + 1) % hole.size()] - a
		var n := Vector2(e.y, -e.x).normalized()
		var outer := _clip(rest, a, n)
		rest = _clip(rest, a, -n)
		if outer.size() >= 3:
			out.append(outer)
		if rest.size() < 3:
			return out if out.size() > 0 and rest.size() < 3 else [poly]
	return out

static func _clip(poly: PackedVector3Array, a: Vector2, n: Vector2) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in poly.size():
		var p := poly[i]
		var q := poly[(i + 1) % poly.size()]
		var dp := (Vector2(p.x, p.z) - a).dot(n)
		var dq := (Vector2(q.x, q.z) - a).dot(n)
		if dp >= 0.0:
			out.append(p)
		if dp * dq < 0.0:
			out.append(p.lerp(q, dp / (dp - dq)))
	return out

## 這塊範圍（世界座標 x、z）碰得到哪些坑
static func touching(box: Rect2) -> Array:
	var out := []
	for i in all.size():
		for k in all[i].size():
			if box.grow(4.0).has_point(all[i][k]):
				out.append(i)
				break
	return out
