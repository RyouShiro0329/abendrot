class_name Masonry
extends RefCounted
## 把一棟建築的模型切成一塊一塊有厚度的磚石（模型本身只有一層外皮，切開後往裡面補出厚度與斷面），給 fx/collapse.gd 倒塌用。
## 切好的存起來，同一種建築只切一次；載入地圖時先切好（world/game_map.gd），打垮的那一刻才不會頓。
## 磚石的頂點留在原本的模型座標：表面的磚紋是照座標畫的，換成磚石的那一瞬間看不出來。

const WALL := 0.55               # 牆多厚
const ROOF := 0.28               # 屋頂多厚
const CORE := Color(0.5, 0.46, 0.39)      # 牆的斷面：碎石和灰漿
const BEAM := Color(0.34, 0.26, 0.18)     # 屋頂底下的木板
const SOIL := Color(0.36, 0.29, 0.2)      # 覆土的斷面

## 哪些模型會這樣倒。數字是模型裡的零件編號：
## stem＝又高又瘦、會先歪再垮的部分（"all"＝整棟）；limbs＝一整根掉下來、不切開的（風車的葉片）；roof＝屋頂；soil＝覆土；heap＝瓦礫堆多高；
## step＝一塊大約幾公尺；tip＝最多歪幾弧度（風車圓胖、底下先碎，多半垮在原地；鐘樓細長，歪得多）
const PLANS := {
	"church": {"stem": [210, 250, 200, 40, 80, 120, 160], "roof": [100, 200], "heap": 1.5, "tip": 0.85, "step": 2.9},
	"windmill": {"stem": "all", "roof": [100], "heap": 2.0, "tip": 0.26, "step": 2.4,
		"limbs": [[10, 50, 90, 130, 170], [210, 250, 40, 80, 120], [160, 200, 240, 30], [70, 110, 150, 190, 230], [220]]},
	"ammo": {"stem": [], "soil": [50], "heap": 0.4, "tip": 0.0, "step": 1.9},
}

class Block:
	var mesh: ArrayMesh
	var at: Vector3              # 中心（模型座標）
	var half: Vector3            # 長寬高的一半
	var stem := false
	var limb := false
	var tone: Color
	var arrays: Array            # 併成一整堆瓦礫時要用
	var _box := AABB()
	var _v := PackedVector3Array()
	var _n := PackedVector3Array()
	var _c := PackedColorArray()
	var _q := PackedFloat32Array()

static var _cut := {}            # 網格 → Array[Block]

static func plan(mesh: Mesh) -> Dictionary:
	return PLANS.get(mesh.resource_path.get_file().get_slice("_", 0).get_basename() if mesh else "", {})

static func warm(mesh: Mesh) -> Array:
	if _cut.has(mesh):
		return _cut[mesh]
	var how := plan(mesh)
	if how.is_empty():
		return []
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var info: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var box := mesh.get_aabb()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var xs := _planes(box.position.x, box.end.x, how.step, rng)
	var grid := {}                   # 每一欄自己切：上下左右的縫錯開，不會是一格一格的
	var blocks := {}
	for t in range(0, ix.size(), 3):
		var i := ix[t]
		var tri := PackedVector3Array([v[i], v[ix[t + 1]], v[ix[t + 2]]])
		var n := (tri[2] - tri[0]).cross(tri[1] - tri[0])
		if n.length() < 0.0001:
			continue
		n = n.normalized()
		if n.y < -0.9 and tri[0].y < 0.5:
			continue                     # 貼地的底面
		var part := roundi(info[i * 4 + 1] * 255.0)
		var skin := {"n": n, "c": col[i], "q": [info[i * 4], info[i * 4 + 1], info[i * 4 + 2], info[i * 4 + 3]], "d": 0.0, "in": CORE}
		var limb := -1
		for k in how.get("limbs", []).size():
			if part in how.limbs[k]:
				limb = k
		if limb >= 0:                    # 整根的，不切
			_face(_block(blocks, "葉%d" % limb, true, true), tri, skin)
			continue
		var dark: bool = col[i].get_luminance() < 0.2      # 門窗的暗色薄片：貼在那塊牆上就好
		if part in how.get("roof", []):
			skin.d = ROOF
			skin["in"] = BEAM
		elif part in how.get("soil", []):
			skin.d = WALL
			skin["in"] = SOIL
		elif not dark:
			skin.d = WALL
		var stem: bool = how.stem is String or part in how.stem
		for x in xs.size() - 1:
			var px := _between(tri, Vector3.RIGHT, xs[x], xs[x + 1])
			if px.is_empty():
				continue
			if not grid.has(x):
				grid[x] = _planes(box.position.z, box.end.z, how.step, rng)
			var zs: PackedFloat32Array = grid[x]
			for z in zs.size() - 1:
				var pz := _between(px, Vector3.BACK, zs[z], zs[z + 1])
				if pz.is_empty():
					continue
				var key := Vector2i(x, z)
				if not grid.has(key):
					grid[key] = _planes(box.position.y, box.end.y, how.step, rng)
				var ys: PackedFloat32Array = grid[key]
				for y in ys.size() - 1:
					var p := _between(pz, Vector3.UP, ys[y], ys[y + 1])
					if not p.is_empty():
						_face(_block(blocks, "%d %d %d %s" % [x, z, y, stem], stem, false), p, skin)
	var out := []
	for b: Block in blocks.values():
		b.at = b._box.get_center()
		b.half = (b._box.size / 2.0).max(Vector3.ONE * 0.05)
		if b.half.length() < 0.35:
			continue                     # 太小的碎屑：交給飛濺的碎塊
		b.arrays = [b._v, b._n, b._c, b._q]
		b.tone = b._c[0]
		b.mesh = build(b.arrays)
		out.append(b)
	_cut[mesh] = out
	return out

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
		return PackedVector3Array()
	if least >= lo and most <= hi:
		return p
	var out := _clip(_clip(p, axis, lo), -axis, -hi)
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
	var q: Array = skin.q
	for k in range(1, p.size() - 1):
		_tri(b, p[0], p[k], p[k + 1], n, skin.c, q)
	if skin.d <= 0.0:
		return
	var back := n * -float(skin.d)
	var inner := [q[0], q[1], 0.0, q[3]]
	var core: Color = skin["in"]
	for k in range(1, p.size() - 1):
		_tri(b, p[0] + back, p[k + 1] + back, p[k] + back, -n, core, inner)
	for k in p.size():
		var a := p[k]
		var c := p[(k + 1) % p.size()]
		var side := (c - a).cross(n).normalized() * -1.0
		_tri(b, a, a + back, c, side, core, inner)
		_tri(b, c, a + back, c + back, side, core, inner)

static func _tri(b: Block, p0: Vector3, p1: Vector3, p2: Vector3, n: Vector3, c: Color, q: Array) -> void:
	if (p2 - p0).cross(p1 - p0).dot(n) < 0.0:      # Godot 的正面是順時針
		var t := p1
		p1 = p2
		p2 = t
	for p: Vector3 in [p0, p1, p2]:
		b._box = AABB(p, Vector3.ZERO) if b._v.is_empty() else b._box.expand(p)
		b._v.append(p)
		b._n.append(n)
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
