class_name Masonry
extends RefCounted
## 把一棟建築的模型切成一塊一塊有厚度的磚石（模型本身只有一層外皮，切開後往裡面補出厚度與斷面），給 fx/collapse.gd 倒塌用。
## 切好的存起來，同一種建築只切一次；載入地圖時先切好（world/game_map.gd），打垮的那一刻才不會頓。
## 磚石的頂點留在原本的模型座標：表面的磚紋是照座標畫的，換成磚石的那一瞬間看不出來。

const WALL := 0.55               # 牆多厚
const ROOF := 0.28               # 屋頂多厚
const SMALL := 0.6               # 工事上比這還小的面（公尺）不補厚度
const CORE := Color(0.5, 0.46, 0.39)      # 牆的斷面：碎石和灰漿
const BEAM := Color(0.34, 0.26, 0.18)     # 屋頂底下的木板
const SOIL := Color(0.36, 0.29, 0.2)      # 覆土的斷面

## 哪些模型會這樣倒。數字是模型裡的零件編號：
## stem＝又高又瘦、會先歪再垮的部分（"all"＝整棟）；limbs＝一整根掉下來、不切開的（風車的葉片）；roof＝屋頂；soil＝覆土；heap＝瓦礫堆多高；
## foot＝離地這麼高以下的（窄軌、地坪、牆腳）留在原地；step＝一塊大約幾公尺；tip＝最多歪幾弧度（風車圓胖、底下先碎，多半垮在原地；鐘樓細長，歪得多）
const PLANS := {
	"church": {"stem": [210, 250, 200, 40, 80, 120, 160], "roof": [100, 200], "heap": 1.5, "tip": 0.85, "step": 2.9},
	"windmill": {"stem": "all", "roof": [100], "heap": 2.0, "tip": 0.26, "step": 2.4,
		"limbs": [[10, 50, 90, 130, 170], [210, 250, 40, 80, 120], [160, 200, 240, 30], [70, 110, 150, 190, 230], [220]]},
	"ammo_bunker_a": {"charges": [[-0.1, 1.4, 0.8, 2.3, 0.0], [-0.1, 1.0, -2.7, 1.6, 0.14], [-0.1, 0.8, -4.5, 1.2, 0.6]]},      # 庫房、門口的輸送軌、裝滿砲彈的小車
	"ammo_bunker_b": {"charges": [[-2.2, 1.4, 0.3, 2.0, 0.0], [1.75, 1.4, 0.6, 2.3, 0.14], [1.75, 1.0, -3.4, 1.4, 0.6]]},      # 裝藥那一間、彈體那一間、吊車底下的小車
}
## 海岸砲台的彈藥庫、雙室掩蔽部：門前是挖下去的壕，地面在壕底上面 1.6 公尺，所以離底 1.2 公尺以下的牆腳留在坑裡
const COAST := {
	"ammo_607": {"charges": [[-3.4, 1.9, 0.4, 2.6, 0.0], [3.4, 1.9, 0.4, 2.6, 0.18], [0.0, 1.4, -5.0, 1.5, 0.7]], "step": 2.6, "heap": 1.1, "foot": 1.2},      # 彈體那一間、裝藥那一間、門口
	"shelter_twin": {"charges": [[-1.8, 1.4, 0.0, 1.7, 0.0], [1.8, 1.4, 0.0, 1.9, 0.16]], "foot": 1.2},      # 兩間待發彈
}
## 野戰彈藥掩體兩款共用的：裡面是彈藥，整個炸開（fx/bunkers.gd 的說明）。
## iron＝零件編號尾數不是 0 的是鐵器（鋼門、輸送軌、小車、砲彈…），十位以上相同的是同一件，整件炸飛、留在瓦礫裡（編號在 tools/blender/ammo_bunker.py 排好）
const AMMO := {"stem": [], "soil": [50, 150], "iron": true, "heap": 0.9, "tip": 0.0, "step": 2.2, "foot": 0.25, "wall": 0.4, "small": 0.75, "cap": 0.35, "blast": 9.0}

class Block:
	var mesh: ArrayMesh
	var at: Vector3              # 中心（模型座標）
	var half: Vector3            # 長寬高的一半
	var stem := false
	var limb := false
	var base := false            # 埋在地下的牆基、室內地板：垮了也留在原地（切法有寫 foot 的才有）
	var whole := false           # 整件的鐵器（砲、機具、潛望鏡），不是磚石
	var tone: Color
	var arrays: Array            # 併成一整堆瓦礫時要用
	var _edges := PackedVector3Array()
	var _box := AABB()

	## 表面的每一條邊（兩個端點一組）：停下來以後量它佔了哪裡。算過就記著
	func edges() -> PackedVector3Array:
		if _edges.is_empty():
			var vs: PackedVector3Array = arrays[0]
			var ids := {}                    # 頂點 → 編號
			var seen := {}
			for t in range(0, vs.size(), 3):
				var id := Vector3i()
				for k in 3:
					id[k] = ids.get_or_add(vs[t + k], ids.size())
				for k in 3:
					var a := id[k]
					var b := id[(k + 1) % 3]
					var key := (a << 32) + b if a < b else (b << 32) + a      # 相鄰兩面共用的邊只算一次
					if not seen.has(key):
						seen[key] = true
						_edges.append(vs[t + k])
						_edges.append(vs[t + (k + 1) % 3])
		return _edges
	var _v := PackedVector3Array()
	var _n := PackedVector3Array()
	var _c := PackedColorArray()
	var _q := PackedFloat32Array()

static var _cut := {}            # 網格 → Array[Block]
const FIX := [Color(.690, .541, .243), Color(.906, .376, .290), Color(.953, .851, .541), Color(.945, .776, .353), Color(.620, .831, .816), Color(.604, .420, .235), Color(.702, .635, .494)]      # 色票 8～14 號，和 shaders/unit.gdshader 同一張

static func plan(mesh: Mesh) -> Dictionary:
	var file := mesh.resource_path.get_file().get_basename() if mesh else ""
	var how: Dictionary = PLANS.get(file, {})
	if COAST.has(file):
		return (COAST[file] as Dictionary).merged(AMMO)
	return how.merged(AMMO) if file.begins_with("ammo_bunker") else how

## how、pal＝工事的切法與色票（bunkers.gd）；場景建築不用給，照 PLANS、顏色直接存在頂點上
static func warm(mesh: Mesh, how := {}, pal := []) -> Array:
	var job := cutting(mesh, how, pal)
	if job:
		job.run(INF)
	return _cut.get(mesh, [])

## 切一棟要幾十到幾百毫秒。想分幾次切的（選單畫面後面先準備，battle/muster.gd）拿這個，一直呼叫 run() 到切完；已經切好、不會垮的回傳 null
static func cutting(mesh: Mesh, how := {}, pal := []) -> Cutting:
	if _cut.has(mesh):
		return null
	if how.is_empty():
		how = plan(mesh)
	return null if how.is_empty() else Cutting.new(mesh, how, pal)

class Cutting:
	var mesh: Mesh
	var how: Dictionary
	var pal: Array
	var unit: float
	var wall: float
	var step: float
	var small: float
	var foot: float
	var core: Color
	var solid: TriangleMesh
	var v: PackedVector3Array
	var ix: PackedInt32Array
	var col: PackedColorArray
	var info: PackedFloat32Array
	var box: AABB
	var rng := RandomNumberGenerator.new()
	var xs: PackedFloat32Array
	var grid := {}                   # 每一欄自己切：上下左右的縫錯開，不會是一格一格的
	var blocks := {}
	var _t := 0
	var _out := []
	var _left := []

	func _init(what: Mesh, plan_of: Dictionary, palette: Array) -> void:
		mesh = what
		how = plan_of
		pal = palette
		unit = 1.0 / float(how.get("scale", 1.0))      # 一公尺等於模型裡的幾格（工事的模型放大兩倍擺）
		wall = float(how.get("wall", WALL)) * unit
		step = float(how.step) * unit
		small = float(how.get("small", SMALL)) * unit
		foot = float(how.foot) * unit if how.has("foot") else -INF
		core = how.get("core", CORE)
		solid = mesh.generate_triangle_mesh() if how.has("foot") else null
		var a := mesh.surface_get_arrays(0)
		v = a[Mesh.ARRAY_VERTEX]
		ix = a[Mesh.ARRAY_INDEX]
		col = Masonry._colors(a)
		info = a[Mesh.ARRAY_CUSTOM0]
		box = mesh.get_aabb()
		rng.seed = 11
		xs = Masonry._planes(box.position.x, box.end.x, step, rng)
		if how.has("iron"):
			ix = Masonry._iron(blocks, a, ix, col, info)

	## 切 usec 微秒就先停。回傳切完了沒
	func run(usec: float) -> bool:
		var from := Time.get_ticks_usec()
		while _t < ix.size():
			_triangle(_t)
			_t += 3
			if _t >= ix.size():
				_left = blocks.values()
				_left.reverse()
			if Time.get_ticks_usec() - from > usec:
				return false
		while not _left.is_empty():
			_finish(_left.pop_back())
			if Time.get_ticks_usec() - from > usec and not _left.is_empty():
				return false
		Masonry._cut[mesh] = _out
		return true

	func _triangle(t: int) -> void:
		var i := ix[t]
		var tri := PackedVector3Array([v[i], v[ix[t + 1]], v[ix[t + 2]]])
		var n := (tri[2] - tri[0]).cross(tri[1] - tri[0])
		if n.length() < 0.0001:
			return
		n = n.normalized()
		if n.y < -0.9 and tri[0].y < 0.5 and foot == -INF:
			return                     # 貼地的底面
		var part := roundi(info[i * 4 + 1] * 255.0)
		var skin := {"n": n, "c": col[i], "q": [info[i * 4], info[i * 4 + 1], info[i * 4 + 2], info[i * 4 + 3]], "d": 0.0, "in": core}
		var limb := -1
		for k in how.get("limbs", []).size():
			if part in how.limbs[k]:
				limb = k
		if limb >= 0:                    # 整根的，不切
			Masonry._face(Masonry._block(blocks, "葉%d" % limb, true, true), tri, skin)
			return
		if solid:                        # 工事的陰影（環境遮蔽）存在頂點上，切開以後要照位置內插，不然整片三角形會忽明忽暗
			skin.tri = tri
			skin.ao = Vector3(info[i * 4 + 3], info[ix[t + 1] * 4 + 3], info[ix[t + 2] * 4 + 3])
		if solid and roundi(skin.q[2] * 255.0) < 5:      # 工事上的鐵件（欄杆、鋼門、電線管）：薄薄一層，黏在那一塊混凝土上
			skin.steel = true
		if foot > -INF:                  # 工事：地面以下的牆基、地板留在原地，上面的才切
			var low := Masonry._between(tri, Vector3.UP, -INF, foot)
			if not low.is_empty():
				var b := Masonry._block(blocks, "基", false, false)
				b.base = true
				skin.d = 0.0 if skin.has("steel") else Masonry._depth(solid, low, n, wall)
				Masonry._face(b, low, skin)
				skin.d = 0.0
			tri = Masonry._between(tri, Vector3.UP, foot, INF)
			if tri.is_empty():
				return
		var dark: bool = Masonry.tint(col[i], skin.q, pal).get_luminance() < 0.2      # 門窗的暗色薄片：貼在那塊牆上就好
		if part in how.get("roof", []):
			skin.d = ROOF
			skin["in"] = BEAM
		elif part in how.get("soil", []):
			skin.d = wall
			skin["in"] = SOIL
		elif not dark and not skin.has("steel"):
			skin.d = wall
		var stem: bool = how.stem is String or part in how.stem
		var lo := tri[0]
		var hi := tri[0]
		for q in tri:
			lo = lo.min(q)
			hi = hi.max(q)
		if solid and (hi - lo).length() < small:      # 螺栓、磚縫、把手：本來就是密密一小塊，不必補厚度
			skin.d = 0.0
		for x in xs.size() - 1:
			if xs[x] > hi.x or xs[x + 1] < lo.x:
				continue
			var px := Masonry._between(tri, Vector3.RIGHT, xs[x], xs[x + 1])
			if px.is_empty():
				continue
			if not grid.has(x):
				grid[x] = Masonry._planes(box.position.z, box.end.z, step, rng)
			var zs: PackedFloat32Array = grid[x]
			for z in zs.size() - 1:
				if zs[z] > hi.z or zs[z + 1] < lo.z:
					continue
				var pz := Masonry._between(px, Vector3.BACK, zs[z], zs[z + 1])
				if pz.is_empty():
					continue
				var key := Vector2i(x, z)
				if not grid.has(key):
					grid[key] = Masonry._planes(maxf(box.position.y, foot), box.end.y, step, rng)
				var ys: PackedFloat32Array = grid[key]
				for y in ys.size() - 1:
					if ys[y] > hi.y or ys[y + 1] < lo.y:
						continue
					var p := Masonry._between(pz, Vector3.UP, ys[y], ys[y + 1])
					if not p.is_empty():
						if solid and skin.d > 0.0 and skin["in"] != SOIL:      # 土堆裡面是實心的，不必量
							skin.d = Masonry._depth(solid, p, n, wall)
						Masonry._face(Masonry._block(blocks, "%d %d %d %s" % [x, z, y, stem], stem, false), p, skin)
	func _finish(b: Block) -> void:
		b.at = b._box.get_center()
		b.half = (b._box.size / 2.0).max(Vector3.ONE * 0.05)
		if b.half.length() < 0.35 * unit and not b.base:
			return                       # 太小的碎屑：交給飛濺的碎塊
		b.arrays = [b._v, b._n, b._c, b._q]
		b.tone = Masonry.tint(b._c[0], b._q, pal)
		b.mesh = Masonry.build(b.arrays)
		_out.append(b)

## 整件的鐵器先挑出來（零件編號尾數不是 0 的）：不切、不補厚度，原樣搬過去。回傳剩下要切的三角形
static func _iron(blocks: Dictionary, a: Array, ix: PackedInt32Array, col: PackedColorArray, info: PackedFloat32Array) -> PackedInt32Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var rest := PackedInt32Array()
	var last := -1
	var b: Block
	for t in range(0, ix.size(), 3):
		var part := roundi(info[ix[t] * 4 + 1] * 255.0)
		if part % 10 == 0:
			rest.append(ix[t])
			rest.append(ix[t + 1])
			rest.append(ix[t + 2])
			continue
		if part / 10 != last:
			last = part / 10
			b = _block(blocks, "鐵%d" % last, true, true)
			b.whole = true
			if b._v.is_empty():
				b._box = AABB(v[ix[t]], Vector3.ZERO)
		for k in 3:
			var i := ix[t + k]
			b._v.append(v[i])
			b._n.append(n[i])
			b._c.append(col[i])
			b._q.append_array(info.slice(i * 4, i * 4 + 4))
			b._box = b._box.expand(v[i])
	return rest

## 整件的鐵器：不切。mesh 照用原本的；arrays 是停下來以後併進瓦礫堆用的，顏色先照色票換成直接的顏色，鏡片與燈當成熄了
static func whole(mesh: Mesh, pal: Array) -> Block:
	if _cut.has(mesh):
		return _cut[mesh][0]
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var col := _colors(a)
	var info: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var b := Block.new()
	b.whole = true
	b.mesh = mesh
	for i: int in a[Mesh.ARRAY_INDEX]:
		var q := info.slice(i * 4, i * 4 + 4)
		var lamp := roundi(q[2] * 255.0) == 3
		var c := tint(col[i], q, pal)
		b._v.append(v[i])
		b._n.append(n[i])
		b._c.append(c.darkened(0.7) if lamp else c)
		b._q.append_array([15.0 / 255.0, q[1], 0.0 if lamp else q[2], q[3]])
	var box := mesh.get_aabb()
	b.at = box.get_center()
	b.half = (box.size / 2.0).max(Vector3.ONE * 0.02)
	b.arrays = [b._v, b._n, b._c, b._q]
	b.tone = b._c[0]
	_cut[mesh] = [b]
	return b

## 頂點顏色。工事的模型全部查色票，沒有存這一項
static func _colors(a: Array) -> PackedColorArray:
	if a[Mesh.ARRAY_COLOR] != null:
		return a[Mesh.ARRAY_COLOR]
	var out := PackedColorArray()
	out.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	out.fill(Color.WHITE)
	return out

## 這個頂點看起來是什麼顏色：色鍵 0～7 查這台單位的色票、8～14 查固定色票、更大的就是頂點自己的顏色
static func tint(c: Color, q: Variant, pal: Array) -> Color:
	var key := roundi(float(q[0]) * 255.0)
	if key > 14 or (key < 8 and key >= pal.size()):
		return c
	return FIX[key - 8] if key > 7 else Color.hex((int(pal[key]) << 8) | 0xff)

## 工事的牆和屋頂是真的有厚度的：量到對面那一面有多遠，斷面最多補到一半，兩面剛好在牆心碰頭，不會從另一邊穿出來
static func _depth(solid: TriangleMesh, p: PackedVector3Array, n: Vector3, wall: float) -> float:
	var mid := Vector3.ZERO
	for q in p:
		mid += q / p.size()
	var out := wall
	for k in p.size() + 1:
		var from := mid if k == p.size() else mid.lerp(p[k], 0.85)
		var hit := solid.intersect_ray(from - n * 0.004, -n)
		if not hit.is_empty():
			out = minf(out, from.distance_to(hit.position) * 0.5)
	return maxf(out, 0.01)

static func _block(all: Dictionary, key: String, stem: bool, limb: bool) -> Block:
	if not all.has(key):
		var b := Block.new()
		b.stem = stem
		b.limb = limb
		all[key] = b
	return all[key]

## 從 a 到 b 分成幾段，間隔不一樣寬。兩端多留一點，邊上的面才不會漏掉
static func _planes(a: float, b: float, step: float, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := maxi(1, roundi((b - a) / step))
	var out := PackedFloat32Array([a - 1.0])
	for k in range(1, n):
		out.append(a + (b - a) * (k + rng.randf_range(-0.22, 0.22)) / n)
	out.append(b + 1.0)
	return out

## 多邊形落在 lo～hi 之間的那一塊
static func _between(p: PackedVector3Array, axis: Vector3, lo: float, hi: float) -> PackedVector3Array:
	var least := INF
	var most := -INF
	for q in p:
		least = minf(least, q.dot(axis))
		most = maxf(most, q.dot(axis))
	if most <= lo or least >= hi:
		return PackedVector3Array() if most > least or most != lo else p      # 平躺在下緣那條縫上的面算上面這一塊，才不會兩邊都不要
	if least >= lo and most <= hi:
		return p
	var out := p if lo == -INF else _clip(p, axis, lo)
	if hi != INF:
		out = _clip(out, -axis, -hi)
	return out if out.size() >= 3 else PackedVector3Array()

static func _clip(p: PackedVector3Array, axis: Vector3, lo: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		var da := a.dot(axis) - lo
		var db := b.dot(axis) - lo
		if da >= 0.0:
			out.append(a)
		if (da > 0.0 and db < 0.0) or (da < 0.0 and db > 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out

## 一片外皮：正面照原本的顏色，往裡面長出厚度，斷面與背面是碎石（或木板、泥土）
static func _face(b: Block, p: PackedVector3Array, skin: Dictionary) -> void:
	var n: Vector3 = skin.n
	var q := PackedFloat32Array(skin.q)
	var q3 := q + q + q
	var col: Color = skin.c
	if b._v.is_empty():
		b._box = AABB(p[0], Vector3.ZERO)
	for v in p:
		b._box = b._box.expand(v)
	for k in range(1, p.size() - 1):
		_tri(b, p[0], p[k], p[k + 1], n, col, q3)
		if skin.has("ao"):
			for j in range(b._v.size() - 3, b._v.size()):
				b._q[j * 4 + 3] = _shade(skin, b._v[j])
	if skin.d <= 0.0:
		return
	var back := n * -float(skin.d)
	var inner := PackedFloat32Array([15.0 / 255.0, q[1], 0.0, q[3]])      # 斷面的顏色直接存在頂點上，不查色票
	inner = inner + inner + inner
	var core: Color = skin["in"]
	for v in p:
		b._box = b._box.expand(v + back)
	for k in range(1, p.size() - 1):
		_tri(b, p[0] + back, p[k + 1] + back, p[k] + back, -n, core, inner)
	for k in p.size():
		var a := p[k]
		var c := p[(k + 1) % p.size()]
		var side := (c - a).cross(n).normalized() * -1.0
		_tri(b, a, a + back, c, side, core, inner)
		_tri(b, c, a + back, c + back, side, core, inner)

## 原本那個三角形在這一點的環境遮蔽（照三個頂點內插）
static func _shade(skin: Dictionary, at: Vector3) -> float:
	var t: PackedVector3Array = skin.tri
	var n := (t[1] - t[0]).cross(t[2] - t[0])
	var w := Vector3((t[2] - t[1]).cross(at - t[1]).dot(n), (t[0] - t[2]).cross(at - t[2]).dot(n), 0.0) / n.length_squared()
	w.z = 1.0 - w.x - w.y
	return clampf(w.dot(skin.ao), 0.0, 1.0)

## q＝三個頂點的材質資料接在一起
static func _tri(b: Block, p0: Vector3, p1: Vector3, p2: Vector3, n: Vector3, c: Color, q: PackedFloat32Array) -> void:
	b._v.append(p0)
	if (p2 - p0).cross(p1 - p0).dot(n) < 0.0:      # Godot 的正面是順時針
		b._v.append(p2)
		b._v.append(p1)
	else:
		b._v.append(p1)
		b._v.append(p2)
	b._n.append(n)
	b._n.append(n)
	b._n.append(n)
	b._c.append(c)
	b._c.append(c)
	b._c.append(c)
	b._q.append_array(q)

## [頂點, 法線, 顏色, 材質資料] → 網格（每三個點一個三角形）
static func build(m: Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = m[0]
	a[Mesh.ARRAY_NORMAL] = m[1]
	a[Mesh.ARRAY_COLOR] = m[2]
	a[Mesh.ARRAY_CUSTOM0] = m[3]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out
