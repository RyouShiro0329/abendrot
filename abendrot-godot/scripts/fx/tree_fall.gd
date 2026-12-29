class_name TreeFall
extends Node3D
## 樹、燈柱、號誌桿、木樁被打斷或撞倒：從根部折斷，順著受力的方向像鉸鏈一樣倒下，越倒越快；樹冠著地被壓扁、撐住樹幹，樹樁留在原地。
## 以前是當成裝甲碎片往上拋、繞著自己的中心翻滾（主人 2026-12-28：「那些樹倒下的非常詭異」）。
## 灌木不會倒，直接壓平；反登陸斜木架是釘死的架子，整座往旁邊翻。底下撐著它的牆或樹籬被打掉，會再往下倒。

const GRAVITY := 9.8
const TIP := 9.0                # 樹梢最快每秒幾公尺（枝葉有空氣阻力）
const SQUASH := 0.6              # 樹冠著地後，朝下那個方向剩幾成厚
const SOFT := 0.45               # 樹冠貼地的那幾成是細枝，插進土裡、折斷，撐不住樹幹
const TRODDEN := 0.3             # 被踩過的樹冠剩幾成厚
const BINS := 12                 # 樹身由下到上分幾段量粗細
const STEPS := 12                # 倒下的那條線上量幾個點的地面
const FLORA := {"oak": 0.55, "poplar": 0.5, "apple": 0.4}      # 樹種：離地多高折斷（模型的公尺數）
## 折斷聲是一聲一聲放的：倒到碰地角度的幾成時放第幾聲，所以倒得快就密、靠在牆上停住就沒有、每種樹都對得上（主人 2026-12-28：「音效要配合動畫」）。
## 數字＝錄音原本的節奏換算成橡樹倒下的角度
const CRACKS := [0.0, 0.21, 0.33, 0.36, 0.46, 0.54, 0.58, 0.65, 0.77, 0.89, 0.97]
const LOUD := 3                  # 同時最多幾棵樹有折斷聲（走進樹林會一口氣撞倒好幾棵）
const TIMBER := ["stake", "ramp", "mine"]      # 木樁、木架、木牌：只有第一聲
const IRON := ["lamp", "signal"]      # 鐵的：打斷時照樣是金屬撕裂聲，木頭的沒有
const WOOD := Color(0.66, 0.53, 0.34)      # 折斷面的木頭色

class Fall:
	var node: Node3D
	var start: Transform3D       # 倒下以前的位置
	var hinge: Vector3           # 折斷的地方，繞著它轉
	var dir: Vector3             # 往哪邊倒（水平）
	var length := 1.0
	var lean := 0.0              # 重心原本就歪向 dir 幾弧度（木樁本來就是斜的）
	var tall := PackedFloat32Array()      # 每一段離折斷處多高
	var out := PackedFloat32Array()       # 每一段往 dir 伸出去多遠
	var leafy := false
	var angle := 0.0
	var spin := 0.0
	var touch := 0.0             # 樹冠碰到地面的角度
	var rest := 0.0              # 最後躺著的角度
	var flat := 1.0              # 樹冠現在剩幾成厚
	var by: Unit                 # 撞倒它的座機或車輛：頂著它往前壓
	var line := PackedFloat32Array()      # 倒下那條線上的地面高度
	var reach := 1.0             # 這條線多長
	var measured := false        # 倒到一半再量一次地面（遠處的命中外形可能剛建好）
	var landed := false
	var still := 0.0
	var full := 0.0              # 沒有東西擋著時，倒到幾度碰地（折斷聲照這個算）
	var cracks := 0              # 折斷聲總共放幾聲
	var heard := 0               # 已經放了幾聲
	var pitch := 1.0             # 越大的樹聲音越低

class Bush:
	var node: Node3D
	var start: Transform3D
	var t := 0.0

var fx: Fx
var map: GameMap
var walker: Unit                 # 座機：走過倒樹時會把樹冠踏扁
var _falls: Array[Fall] = []
var _down: Array[Fall] = []      # 已經躺好的
var _bushes: Array[Bush] = []
var _gone: Array[Vector3] = []   # 剛被打掉的牆：x、z、再等幾秒（等它的命中外形真的消失再量）

static var _cuts := {}           # 樹的網格 → [折斷後的上半截, 樹樁]
static var _points := {}         # 網格 → 量粗細用的點（大約 300 個就夠）

static func species(node: Node3D) -> String:
	return _name((node as MeshInstance3D).mesh) if node is MeshInstance3D and (node as MeshInstance3D).mesh else ""

static func _name(mesh: Mesh) -> String:
	return mesh.resource_path.get_file().get_basename().get_slice("_", 0)      # oak_a.res → oak

## 這個物件被打倒。push＝受力的方向，kick＝一開始倒得多快（每秒弧度），by＝是誰撞倒的
func fell(node: Node3D, m: GameMap, push: Vector3, kick: float, by: Unit = null) -> void:
	map = m
	var kind := species(node)
	if kind == "bush":
		var b := Bush.new()
		b.node = node
		b.start = node.global_transform
		_bushes.append(b)
		return
	var f := Fall.new()
	f.node = node
	f.start = node.global_transform
	f.leafy = FLORA.has(kind)
	f.by = by
	var size := f.start.basis.get_scale().y
	var way := Vector3(push.x, 0, push.z)
	f.dir = way.normalized().rotated(Vector3.UP, randf_range(-0.25, 0.25)) if way.length() > 0.05 else Vector3.BACK.rotated(Vector3.UP, randf() * TAU)
	if kind == "ramp":                  # 架子只有左右窄，往旁邊翻
		var side := Vector3(f.start.basis.x.x, 0, f.start.basis.x.z).normalized()
		f.dir = side if side.dot(f.dir) >= 0.0 else -side
	var cut := float(FLORA[kind]) * size if f.leafy else 0.08
	f.hinge = f.start.origin
	f.hinge.y = maxf(f.hinge.y, Gfx.height(f.hinge.x, f.hinge.z)) + cut
	_measure(f, cut, kind == "ramp")
	if f.leafy:
		_snap(node as MeshInstance3D)
	f.spin = kick
	f.reach = f.length * 1.15 + 1.0
	for k in STEPS + 1:
		var q := f.hinge + f.dir * (f.reach * k / STEPS)
		f.line.append(Gfx.height(q.x, q.z) if k > 0 else f.hinge.y - 1.0)
	f.full = _contact(f, 1.0, 6)
	_solve(f)
	f.pitch = clampf(sqrt(6.9 / f.length), 0.85, 1.3)
	if _falls.reduce(func(n: int, o: Fall) -> int: return n + int(o.heard < o.cracks and not o.landed), 0) < LOUD:
		f.cracks = CRACKS.size() if f.leafy else int(TIMBER.has(kind))
	_falls.append(f)
	_crack(f)

## 量每一段多高、往倒下的方向伸出多遠。tip＝架子：繞著倒下那一側的腳轉，不是從中間折斷
func _measure(f: Fall, cut: float, tip: bool) -> void:
	var pts := points((f.node as MeshInstance3D).mesh)
	var foot := 0.0
	var top := 0.0
	var list := PackedVector2Array()
	for p in pts:
		var q := f.start.basis * p
		var s := q.x * f.dir.x + q.z * f.dir.z
		top = maxf(top, q.y)
		if tip and q.y < 0.6:
			foot = maxf(foot, s)
		list.append(Vector2(s, q.y))
	if tip:
		f.hinge += f.dir * foot
		f.hinge.y = Gfx.height(f.hinge.x, f.hinge.z) + cut
	f.length = maxf(0.5, top - cut)
	f.tall.resize(BINS)
	f.out.resize(BINS)
	f.out.fill(-99.0)
	var mid := Vector2.ZERO
	var n := 0
	for q in list:
		var h := q.y - cut
		if h < 0.1:
			continue
		var k := clampi(int(h / f.length * BINS), 0, BINS - 1)
		if q.x - foot > f.out[k]:
			f.out[k] = q.x - foot
			f.tall[k] = h
		mid += Vector2(q.x - foot, h)
		n += 1
	f.lean = atan2(mid.x, mid.y) if n > 0 else 0.0

## 倒下那條線上的地面與擋在路上的東西（房屋、牆、樹籬、工事）：樹會靠在上面，不會穿過去
func _solve(f: Fall) -> void:
	f.line.clear()
	f.reach = f.length * 1.15 + 1.0
	if map:
		map.ensure_line(f.hinge, f.hinge + f.dir * f.reach)
	for k in STEPS + 1:
		var q := f.hinge + f.dir * (f.reach * k / STEPS)
		f.line.append(_top(q, f) if k > 0 else f.hinge.y - 1.0)
	f.touch = _contact(f, 1.0, 6)
	f.rest = maxf(f.touch, _contact(f, minf(f.flat, SQUASH) * (1.0 - SOFT), 6)) if f.leafy else f.touch
	f.measured = f.measured or f.angle > 0.4

## 轉到幾度時第一次碰到東西。thick＝樹冠往下算幾成厚，from＝從幾度開始找
func _contact(f: Fall, thick: float, from: int) -> float:
	for d in range(from, 150):
		var a := deg_to_rad(d)
		var c := cos(a)
		var s := sin(a)
		for k in BINS:
			if f.out[k] < -90.0:
				continue
			var o := f.out[k] * thick
			var along := clampf((o * c + f.tall[k] * s) / f.reach * STEPS, 0.0, STEPS - 0.001)
			var i := int(along)
			if f.hinge.y + f.tall[k] * c - o * s < lerpf(f.line[i], f.line[i + 1], along - i):
				return deg_to_rad(d - 1)
	return deg_to_rad(150)

## 這一點上面能撐住樹的最高處
func _top(q: Vector3, f: Fall) -> float:
	var ground := Gfx.height(q.x, q.z)
	if not is_inside_tree() or map == null:
		return ground
	var skip: Array[RID] = []
	for n in 4:
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			Vector3(q.x, f.hinge.y + f.length + 2.0, q.z), Vector3(q.x, ground, q.z), Gfx.HIT_PROP | Gfx.HIT_UNIT, skip))
		if hit.is_empty():
			return ground
		var o: Object = hit.collider
		if o.has_meta("part"):
			if Mover.solid(o.get_meta("part").unit):
				return hit.position.y
		elif o.has_meta("prop"):
			var kind := str(map.prop_info[int(o.get_meta("prop"))].kind)
			if kind == "hedge":
				return maxf(ground, hit.position.y - 0.6)      # 樹籬是軟的，會陷進去一點
			if kind != "tree" and kind != "bush" and kind != "wire":
				return hit.position.y
		skip.append(hit.rid)
	return ground

func _process(dt: float) -> void:
	for k in range(_gone.size() - 1, -1, -1):
		_gone[k].z -= dt
		if _gone[k].z <= 0.0:
			var at := _gone[k]
			_gone.remove_at(k)
			_wake(at.x, at.y)
	for f: Fall in _falls.duplicate():
		if not is_instance_valid(f.node):
			_falls.erase(f)
			continue
		_step(f, dt)
	for f in _down:
		if is_instance_valid(f.node):
			_trample(f, dt)
	for b: Bush in _bushes.duplicate():
		if not is_instance_valid(b.node):
			_bushes.erase(b)
			continue
		b.t = minf(1.0, b.t + dt / 0.25)
		var k := 1.0 - (1.0 - b.t) * (1.0 - b.t)
		b.node.global_transform = Transform3D(b.start.basis.scaled(Vector3(lerpf(1.0, 1.15, k), lerpf(1.0, 0.24, k), lerpf(1.0, 1.15, k))), b.start.origin)
		if b.t >= 1.0:
			_bushes.erase(b)

func _step(f: Fall, dt: float) -> void:
	if not f.measured and f.angle > 0.4:
		_solve(f)
	if f.angle < f.touch:                 # 還在半空：重力把它越拉越快
		f.spin += 1.5 * GRAVITY / f.length * sin(f.angle + f.lean) * dt
		f.spin = clampf(f.spin, -1.0 if f.landed else 0.6 if f.angle + f.lean < 0.0 else 0.12, TIP / f.length)      # 重心還在支點後面的（木架）要先被推過去
		if f.by and is_instance_valid(f.by):  # 撞倒它的還在往前走：樹幹一直被頂在前面，不會從樹冠裡穿過去
			var past := f.by.pos - f.hinge
			var s := past.x * f.dir.x + past.z * f.dir.z + 1.6
			if s > 0.0 and s < f.length and Vector2(past.x, past.z).length() < s + 1.5:
				f.spin = maxf(f.spin, minf((atan2(s, 2.0) - f.angle) * 9.0, 3.0))
	else:
		if not f.landed:
			f.landed = true
			_thud(f)
		if f.rest - f.touch > 0.02:       # 樹冠被壓扁，慢慢撐住
			f.spin += ((f.rest - f.angle) * 70.0 - f.spin * 13.0) * dt
		if f.angle >= f.rest and f.spin > 0.0:      # 樹幹硬碰硬：小小彈一下
			f.spin *= -0.18 if not f.leafy else -0.08
	if f.landed:
		f.still += dt
	f.angle = minf(f.angle + f.spin * dt, f.rest)
	_crack(f)
	if f.leafy:
		f.flat = minf(f.flat, lerpf(1.0, SQUASH, clampf((f.angle - f.touch) / maxf(0.01, f.rest - f.touch), 0.0, 1.0)))
	if f.still > 1.6:
		f.angle = f.rest
		_falls.erase(f)
		_down.append(f)
	_trample(f, dt)
	_pose(f)

## 座機（或撞倒它的車）踩上去：樹冠被踏扁，樹幹跟著往下沉
func _trample(f: Fall, dt: float) -> void:
	if not f.leafy or not f.landed or f.flat <= TRODDEN:
		return
	for u: Unit in [walker, f.by]:
		if u == null or not is_instance_valid(u):
			continue
		var past := u.pos - f.hinge
		var s := past.x * f.dir.x + past.z * f.dir.z
		if s > f.length * 0.2 and s < f.length + 1.5 and absf(past.x * f.dir.z - past.z * f.dir.x) < 3.0:
			f.flat = maxf(TRODDEN, f.flat - dt * 0.9)
			f.rest = maxf(f.rest, _contact(f, f.flat * (1.0 - SOFT), maxi(6, int(rad_to_deg(f.rest)))))
			f.angle = move_toward(f.angle, f.rest, dt * 0.6)
			_pose(f)
			return

func _pose(f: Fall) -> void:
	var d := f.dir
	var q := f.flat - 1.0
	var press := Basis(Vector3(1.0 + q * d.x * d.x, 0, q * d.x * d.z), Vector3.UP, Vector3(q * d.x * d.z, 0, 1.0 + q * d.z * d.z))
	var turn := Basis(Vector3.UP.cross(d).normalized(), f.angle) * press
	f.node.global_transform = Transform3D(turn * f.start.basis, f.hinge + turn * (f.start.origin - f.hinge))

## 倒到哪裡，折斷聲就放到哪裡。著地或靠在牆上就停；牆沒了再往下倒時接著放剩下的
func _crack(f: Fall) -> void:
	while not f.landed and f.heard < f.cracks and f.angle >= CRACKS[f.heard] * f.full:
		if Sound.i:
			Sound.i.crack(f.hinge, f.heard, 1.15 if f.leafy else 0.55, f.pitch)
		f.heard += 1

## 著地：樹冠掃過地面的聲音，抖落葉子
func _thud(f: Fall) -> void:
	var along := f.dir * sin(f.touch) + Vector3.UP * cos(f.touch)
	var at := f.hinge + along * f.length * 0.65
	var size := clampf(f.length / 7.0, 0.25, 1.0)
	if Sound.i and f.leafy and f.cracks > 0:
		Sound.i.play("timber", maxf(0.5, size), f.pitch, at)
	elif Sound.i:                          # 桿子，或同時倒太多棵：只有一聲悶響
		Sound.i.play("thud", 0.5 * size, 0.95, at)
	if fx and f.leafy:
		for k in 4:
			var p := f.hinge + along * f.length * (0.45 + 0.15 * k)
			fx.splinter(Vector3(p.x, maxf(p.y - 0.6, Gfx.height(p.x, p.z) + 0.3), p.z), 4, Color(0.31, 0.38, 0.2), 3.0, 0.16)

## 撐著樹的東西被打掉了：附近靠著的樹再往下倒
func wake(x: float, z: float) -> void:
	if not _down.is_empty():
		_gone.append(Vector3(x, z, 0.12))

func _wake(x: float, z: float) -> void:
	for f: Fall in _down.duplicate():
		if not is_instance_valid(f.node):
			_down.erase(f)
		elif Vector2(f.hinge.x - x, f.hinge.z - z).length() < f.length + 4.0:
			var was := f.rest
			_solve(f)
			if f.rest > was + 0.05:
				f.landed = false
				f.still = 0.0
				f.spin = 0.25
				_down.erase(f)
				_falls.append(f)
			else:
				f.rest = was

## 換成折斷後的上半截，原地留一截樹樁
func _snap(mi: MeshInstance3D) -> void:
	var pair := warm(mi.mesh)
	if pair.is_empty():
		return
	var twin := mi.get_node_or_null("Ident") as MeshInstance3D
	var stump := MeshInstance3D.new()
	stump.mesh = pair[1]
	mi.get_parent().add_child(stump)
	stump.global_transform = mi.global_transform
	Gfx.dress(stump, mi.material_override, twin.material_override if twin else Gfx.ident_material(Gfx.next_obj(), 0.0))
	mi.mesh = pair[0]
	if twin:
		twin.mesh = pair[0]

static func points(mesh: Mesh) -> PackedVector3Array:
	if not _points.has(mesh):
		var all := mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var some := PackedVector3Array()
		for i in range(0, all.size(), maxi(1, all.size() / 300)):
			some.append(all[i])
		_points[mesh] = some
	return _points[mesh]

## 先把每種樹的上半截與樹樁做好（載入地圖時叫一次，倒下的那一刻才不會頓）
static func warm(mesh: Mesh) -> Array:
	if mesh == null:
		return []
	if _cuts.has(mesh):
		return _cuts[mesh]
	var cut := float(FLORA.get(_name(mesh), 0.0))
	if cut <= 0.0 or mesh.get_surface_count() != 1:
		return []
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var info: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var bark := Color(0.33, 0.26, 0.19)
	var thick := 0.0                      # 折斷處的半徑：找折斷處上下最近的那一圈
	var root := 0.0
	for i in v.size():
		var r := Vector2(v[i].x, v[i].z).length()
		if v[i].y < cut + 0.25 and v[i].y > cut - 0.35:
			thick = maxf(thick, r)
			bark = col[i]
		if v[i].y < cut - 0.35:
			root = maxf(root, r)
	thick = clampf(thick, 0.08, 0.6)
	root = maxf(root, thick)
	for i in v.size():
		if v[i].y < cut:                  # 折斷處以下的收到斷面上，倒下時後面不會拖著樹根
			var r := Vector2(v[i].x, v[i].z)
			r = r.limit_length(thick * 0.96)
			v[i] = Vector3(r.x, cut, r.y)
	a[Mesh.ARRAY_VERTEX] = v
	var top := {v = v, n = a[Mesh.ARRAY_NORMAL], c = col, q = info, i = a[Mesh.ARRAY_INDEX]}
	var low := {v = PackedVector3Array(), n = PackedVector3Array(), c = PackedColorArray(), q = PackedFloat32Array(), i = PackedInt32Array()}
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	const SIDES := 9
	var ring := PackedFloat32Array()
	for k in SIDES:
		ring.append(rng.randf_range(-0.1, 0.16) if k % 2 else rng.randf_range(0.02, 0.24))      # 撕裂的木刺，高高低低
	for k in SIDES:
		var a0 := TAU * k / SIDES
		var a1 := TAU * (k + 1) / SIDES
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var h0 := Vector3.UP * (cut + ring[k])
		var h1 := Vector3.UP * (cut + ring[(k + 1) % SIDES])
		var b0 := d0 * root + Vector3.DOWN * 0.3
		var b1 := d1 * root + Vector3.DOWN * 0.3
		_tri(low, b0, b1, d1 * thick + h1, bark, d0 + d1)
		_tri(low, b0, d1 * thick + h1, d0 * thick + h0, bark, d0 + d1)
		_tri(low, d0 * thick + h0, d1 * thick + h1, Vector3.UP * (cut - 0.06), WOOD, Vector3.UP)
		_tri(top, d0 * thick * 0.96 + Vector3.UP * cut, d1 * thick * 0.96 + Vector3.UP * cut, Vector3.UP * (cut - 0.22), WOOD, Vector3.DOWN)      # 上半截的斷面
	_cuts[mesh] = [_build(top), _build(low)]
	return _cuts[mesh]

## 一片三角形，正面朝 face 那一側
static func _tri(m: Dictionary, a: Vector3, b: Vector3, c: Vector3, col: Color, face: Vector3) -> void:
	var n := (c - a).cross(b - a).normalized()
	if n.dot(face) < 0.0:
		n = -n
		var t := b
		b = c
		c = t
	for p: Vector3 in [a, b, c]:
		m.i.append(m.v.size())
		m.v.append(p)
		m.n.append(n)
		m.c.append(col)
		for x: float in [15.0 / 255.0, 60.0 / 255.0, 5.0 / 255.0, 1.0]:
			m.q.append(x)

static func _build(m: Dictionary) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = m.v
	a[Mesh.ARRAY_NORMAL] = m.n
	a[Mesh.ARRAY_COLOR] = m.c
	a[Mesh.ARRAY_CUSTOM0] = m.q
	a[Mesh.ARRAY_INDEX] = m.i
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out
