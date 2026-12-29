class_name Collapse
extends Node3D
## 大型建築（教堂、風車、彈藥掩體）被打垮：從被打中的那一面開始，一路垮到另一面；高的部分（鐘樓、風車）先往缺口歪、一邊往下坐，
## 碰到地面的一段一段碎開，最後留下一堆瓦礫。以前是整棟瞬間消失（主人 2026-12-28 同意改）。
## 磚石怎麼切在 fx/masonry.gd。瓦礫堆擋路、擋砲彈，範圍不超過原本的建築，一開始垮就先擋著，座機不會走進正在垮的房子裡；
## 摔到這個範圍外面的磚石當場碎光，不會留下穿得過去的石塊，也不會插在旁邊的樹籬裡。
## 停下來以後，趁鏡頭沒看著的時候把整堆併成一個網格（一棟要畫的東西由一百多件變一件）。

const G := 11.0
const SWEEP := 1.15              # 從這一面垮到另一面要幾秒
const SAG := 7.5                 # 失去支撐的牆往下坐得多快（比自由落體慢：底下還在一層層壓碎）
const CELL := 2.0                # 瓦礫堆高度的格子
const SPILL := 1.4               # 可以落到原本的牆外幾公尺
const PILE := 0.55               # 垮完最高剩原本的幾成（矮的掩體大塊疊大塊，會高到像沒垮一樣）

class Piece:
	var b: Masonry.Block
	var mi: MeshInstance3D
	var home: Vector3            # 原本的中心（世界座標）
	var pos: Vector3
	var turn := Basis()          # 相對於原本的姿勢轉了多少
	var vel := Vector3.ZERO
	var spin := Vector3.ZERO
	var start := 0.0             # 第幾秒開始失去支撐
	var loose := false           # 碎開了，自己滾
	var down := false            # 碰過地了
	var still := false
	var gone := false            # 摔到範圍外，碎光了
	var lie := Basis()           # 最後躺成什麼姿勢
	var lean := Vector3.ZERO     # 牆往裡面倒的轉軸
	var mass := 0.0              # 體積（立方公尺），聲音多大聲照這個算

class Ruin:
	var xf: Transform3D
	var pieces: Array[Piece] = []
	var dust: Color
	var t := 0.0
	var way: Vector3             # 砲彈打過去的方向
	var stem_from := 0.0         # 高的那部分第幾秒開始歪
	var hinge: Vector3
	var tall := 1.0
	var tilt := 0.0
	var tip := 0.0               # 最多歪到這裡
	var tilt_v := 0.0
	var sink := 0.0
	var sink_v := 0.0
	var heap := {}               # 瓦礫堆每一格現在多高
	var mound: MeshInstance3D
	var mound_h := 1.0
	var prop := -1
	var landed := 0
	var mass := 0.0              # 全部磚石
	var fallen := 0.0            # 已經落地的
	var crashed := false
	var mid: Vector3
	var sound: RuinSound         # 跟著磚石走的聲音（audio/ruin_sound.gd）
	var box: AABB                # 瓦礫堆的範圍（模型座標）
	var full: ArrayMesh          # 停下來以後併好的整堆

var fx: Fx
var map: GameMap
var walker: Unit
var _ruins: Array[Ruin] = []

## 正在垮的有幾棟（測試用）
func busy() -> int:
	return _ruins.size()

## 這棟打垮了。node 是拿下來的建築，push＝砲彈打過去的方向
func start(node: MeshInstance3D, m: GameMap, info: Dictionary, push: Vector3) -> void:
	map = m
	var how := Masonry.plan(node.mesh)
	var r := Ruin.new()
	r.xf = node.global_transform
	r.way = Vector3(push.x, 0, push.z).normalized() if Vector2(push.x, push.z).length() > 0.05 else Vector3.BACK
	var surface := node.material_override
	var twin := node.get_node_or_null("Ident") as MeshInstance3D
	var ident := twin.material_override if twin else Gfx.ident_material(Gfx.next_obj(), 0.0)
	var near := INF
	var far := -INF
	var stem_s := 0.0
	var stems := 0
	var foot := Vector3.ZERO
	for b: Masonry.Block in Masonry.warm(node.mesh):
		var at: Vector3 = r.xf * b.at
		if at.y < Gfx.height(at.x, at.z) + 0.25:
			continue                         # 本來就埋在地下的（牆腳、覆土的底）：不會垮，也不會被頂上來
		var p := Piece.new()
		p.b = b
		p.mi = MeshInstance3D.new()
		p.mi.mesh = b.mesh
		add_child(p.mi)
		p.mi.global_transform = r.xf
		Gfx.dress(p.mi, surface, ident)
		p.home = r.xf * b.at
		p.pos = p.home
		p.mass = b.half.x * b.half.y * b.half.z * 8.0
		r.mass += p.mass
		r.pieces.append(p)
		var s := p.home.dot(r.way)
		near = minf(near, s)
		far = maxf(far, s)
		if b.stem and not b.limb:
			stem_s += s
			stems += 1
			foot += p.home
			r.tall = maxf(r.tall, b.at.y + b.half.y)
	var span := maxf(1.0, far - near)
	if stems > 0:
		r.stem_from = (stem_s / stems - near) / span * SWEEP + 0.12
		r.hinge = foot / stems
		r.hinge -= r.way * 1.6
		r.hinge.y = Gfx.height(r.hinge.x, r.hinge.z)
	var mid := r.xf * node.mesh.get_aabb().get_center()
	for p in r.pieces:
		p.start = (p.home.dot(r.way) - near) / span * SWEEP + randf() * 0.12
		if p.b.limb:
			p.start = r.stem_from + randf_range(0.55, 0.95)
		var inward := Vector3(mid.x - p.home.x, 0, mid.z - p.home.z)
		p.lean = Vector3.UP.cross((inward.normalized() * 0.7 - r.way * 0.5).normalized()) * randf_range(0.1, 0.45)
	_mound(r, node.mesh, how, surface, ident)
	r.prop = map.props.size()
	map.add_prop(r.mound, {"kind": "solid", "r": info.r, "col": info.col, "x": info.x, "z": info.z, "box": r.box})
	node.queue_free()
	_ruins.append(r)
	r.mid = mid
	if Sound.i:
		r.sound = RuinSound.new(r.mass)
		r.sound.start(mid)

## 底下那一堆碎石灰漿：隨著上面垮下來慢慢堆高
func _mound(r: Ruin, mesh: Mesh, how: Dictionary, surface: Material, ident: Material) -> void:
	var box := AABB()
	var first := true
	for p in r.pieces:                       # 只看離地近的，屋簷和葉片伸出去的不算
		if p.b.at.y < 4.5 and not p.b.limb:
			var b := AABB(p.b.at - p.b.half, p.b.half * 2.0)
			box = b if first else box.merge(b)
			first = false
	r.mound_h = float(how.heap)
	r.tip = float(how.tip)
	r.box = box
	var stone := Color(0.58, 0.55, 0.49)
	if how.has("soil"):
		stone = Color(0.4, 0.34, 0.24)
	r.dust = stone.lerp(Fx.DUST, 0.35)
	var nx := maxi(4, roundi(box.size.x / 1.0))
	var nz := maxi(4, roundi(box.size.z / 1.0))
	var pts := []
	var c := box.get_center()
	for j in nz + 1:
		for i in nx + 1:
			var u := i * 2.0 / nx - 1.0
			var w := j * 2.0 / nz - 1.0
			var edge := (1.0 - pow(absf(u), 3.0)) * (1.0 - pow(absf(w), 3.0))
			var x := c.x + u * box.size.x / 2.0 * (1.0 - 0.12 * absf(w) * absf(w))
			var z := c.z + w * box.size.z / 2.0 * (1.0 - 0.12 * absf(u) * absf(u))
			var q := r.xf * Vector3(x, 0, z)
			var h := r.mound_h * edge * randf_range(0.45, 1.1) - 0.25
			pts.append(Vector3(x, Gfx.height(q.x, q.z) - r.xf.origin.y + h, z))
			r.heap[_cell(q)] = maxf(float(r.heap.get(_cell(q), 0.0)), h * 0.8)
	var arr := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedFloat32Array()]
	for j in nz:
		for i in nx:
			var a: Vector3 = pts[j * (nx + 1) + i]
			var b: Vector3 = pts[j * (nx + 1) + i + 1]
			var d: Vector3 = pts[(j + 1) * (nx + 1) + i]
			var e: Vector3 = pts[(j + 1) * (nx + 1) + i + 1]
			for tri: Array in ([[a, d, b], [b, d, e]] if (i + j) % 2 else [[a, d, e], [a, e, b]]):
				var n: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
				var tone := stone * randf_range(0.8, 1.15)
				for v: Vector3 in ([tri[0], tri[2], tri[1]] if n.y > 0.0 else tri):
					arr[0].append(v)
					arr[1].append(n if n.y > 0.0 else -n)
					arr[2].append(Color(tone.r, tone.g, tone.b))
					arr[3].append_array([15.0 / 255.0, 60.0 / 255.0, 0.0, 1.0])
	r.mound = MeshInstance3D.new()
	r.mound.mesh = Masonry.build(arr)
	add_child(r.mound)
	r.mound.global_transform = r.xf
	Gfx.dress(r.mound, surface, ident)
	_raise(r, 0.0)

func _raise(r: Ruin, k: float) -> void:
	r.mound.global_position.y = r.xf.origin.y - (1.0 - k) * (r.mound_h + 0.4)

func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))

## 這一點現在踩得到的高度：地面加上已經堆起來的瓦礫
func _floor(r: Ruin, p: Vector3) -> float:
	return Gfx.height(p.x, p.z) + float(r.heap.get(_cell(p), 0.0)) * clampf(r.t / 1.6, 0.0, 1.0)

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	for k in range(_ruins.size() - 1, -1, -1):
		if _step(_ruins[k], dt):
			_ruins.remove_at(k)

func _step(r: Ruin, dt: float) -> bool:
	r.t += dt
	_raise(r, smoothstep(0.25, 2.2, r.t))
	if r.t > r.stem_from:                    # 高的部分：往缺口歪，一邊往下坐
		var soft := clampf((r.t - r.stem_from) / 0.5, 0.0, 1.0)
		r.sink_v += SAG * soft * smoothstep(0.02, 0.2, r.tilt) * dt      # 先歪，歪到底下撐不住才整段往下坐
		r.sink += r.sink_v * dt
		r.tilt_v += (0.3 + 2.4 * G / r.tall * sin(r.tilt)) * soft * dt
		r.tilt = minf(r.tilt + r.tilt_v * dt, r.tip)
	var whole := Transform3D()
	if r.tilt > 0.0 or r.sink > 0.0:
		var spin := Basis(Vector3.UP.cross(-r.way).normalized(), r.tilt)
		whole = Transform3D(spin, r.hinge - spin * r.hinge + Vector3.DOWN * r.sink)
	var moving := 0
	var stir := 0.0
	for p in r.pieces:
		if p.still:
			continue
		moving += 1
		var was := p.pos
		if p.loose:
			_roll(r, p, dt)
		elif p.b.stem:
			p.pos = whole * p.home
			p.turn = whole.basis
			if (p.b.limb and r.t > p.start) or p.pos.y - _reach(r, p) < _floor(r, p.pos) + 0.1:
				p.vel = Vector3.DOWN * r.sink_v + (Vector3.UP.cross(-r.way).normalized() * r.tilt_v).cross(p.pos - r.hinge)
				_break(r, p)
		elif r.t > p.start:
			var a := r.t - p.start
			p.pos = p.home + Vector3.DOWN * 0.5 * SAG * a * a
			p.turn = Basis(p.lean.normalized(), p.lean.length() * a) if p.lean.length() > 0.01 else Basis()
			if p.pos.y - _reach(r, p) < _floor(r, p.pos) + 0.1:
				p.vel = Vector3.DOWN * SAG * a
				_break(r, p)
		stir += p.mass * was.distance_to(p.pos)
		_place(r, p)
	if r.sound:
		r.sound.step(r.mid, stir / maxf(dt, 0.001), dt)
	if moving > 0 and r.t < 9.0:
		return false
	if r.sound:
		r.sound.finish()
	if r.full == null:
		_merge(r)
		map.reshape(r.prop, r.full)          # 命中外形照最後的樣子重做
	if _seen(r):
		return false
	r.mound.mesh = r.full
	(r.mound.get_node("Ident") as MeshInstance3D).mesh = r.full
	for p in r.pieces:
		p.mi.queue_free()
	return true

## 鏡頭現在看不看得到這堆瓦礫
func _seen(r: Ruin) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	for k in 9:
		var at := r.xf * (r.box.get_center() if k == 8 else r.box.get_endpoint(k))
		if cam.is_position_in_frustum(at):
			return true
	return false

## 碎石堆和躺在上面的磚石併成一個網格
func _merge(r: Ruin) -> void:
	var a := r.mound.mesh.surface_get_arrays(0)
	var m := [a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_COLOR], a[Mesh.ARRAY_CUSTOM0]]
	var back := r.mound.global_transform.affine_inverse()
	for p in r.pieces:
		if p.gone:
			continue
		var to := back * p.mi.global_transform
		m[0].append_array(to * (p.b.arrays[0] as PackedVector3Array))
		m[1].append_array(Transform3D(to.basis, Vector3.ZERO) * (p.b.arrays[1] as PackedVector3Array))
		m[2].append_array(p.b.arrays[2])
		m[3].append_array(p.b.arrays[3])
	r.full = Masonry.build(m)

## 這一塊往下伸出多少（照現在的姿勢）
func _reach(r: Ruin, p: Piece) -> float:
	var m := p.turn * r.xf.basis
	return absf(m.x.y) * p.b.half.x + absf(m.y.y) * p.b.half.y + absf(m.z.y) * p.b.half.z

## 碎開：從這裡開始自己滾
func _break(r: Ruin, p: Piece) -> void:
	p.loose = true
	if fx and randf() < 0.6:
		_plume(r, p.pos, Vector3(randf_range(-1.5, 1.5), randf_range(0.2, 1.4), randf_range(-1.5, 1.5)), 1.0)
	var out := Vector3(p.pos.x - r.xf.origin.x, 0, p.pos.z - r.xf.origin.z)
	p.vel += out.normalized() * randf_range(0.2, 1.6) + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8)) - r.way * randf_range(0.0, 1.0)
	p.spin = p.lean * 1.5 + Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * (0.9 if p.b.limb else 1.6)

func _roll(r: Ruin, p: Piece, dt: float) -> void:
	p.vel.y -= G * dt
	p.pos += p.vel * dt
	if walker and is_instance_valid(walker) and not p.down:      # 不要砸進座機的模型裡：從旁邊落下
		var off := Vector2(p.pos.x - walker.pos.x, p.pos.z - walker.pos.z)
		var room := 2.4 + maxf(p.b.half.x, p.b.half.z)
		if off.length() < room and p.pos.y < walker.pos.y + 7.0:
			off = off.normalized() * room if off.length() > 0.1 else Vector2(room, 0)
			p.pos.x = walker.pos.x + off.x
			p.pos.z = walker.pos.z + off.y
	var l := p.spin.length()
	if l > 0.01:
		p.turn = Basis(p.spin / l, l * dt) * p.turn
	var low := _rest(r, p) if p.down else _floor(r, p.pos) + _reach(r, p)
	if p.pos.y > low:
		return
	if not p.down:
		_land(r, p)
		if p.gone:
			return
	p.pos.y = lerpf(p.pos.y, low, 1.0 - exp(-dt * 14.0)) if p.down else low
	p.vel = Vector3(p.vel.x, maxf(0.0, p.vel.y), p.vel.z) * exp(-dt * 5.0)
	p.spin *= exp(-dt * 9.0)
	var here := r.xf.affine_inverse() * p.pos              # 在地上滑也不會滑出範圍
	here.x = clampf(here.x, r.box.position.x - 0.5, r.box.end.x + 0.5)
	here.z = clampf(here.z, r.box.position.z - 0.5, r.box.end.z + 0.5)
	p.pos = p.pos.lerp(r.xf * here, 1.0 - exp(-dt * 6.0))      # 慢慢滑進來，不要一格就跳過去
	var q := p.turn.get_rotation_quaternion().slerp(p.lie.get_rotation_quaternion(), 1.0 - exp(-dt * 7.0))
	p.turn = Basis(q)
	if p.vel.length() < 0.15 and q.angle_to(p.lie.get_rotation_quaternion()) < 0.03:
		p.still = true
		var c := _cell(p.pos)
		r.heap[c] = minf(float(r.heap.get(c, 0.0)) + p.b.half.x * p.b.half.y * p.b.half.z * 0.3, r.mound_h * 2.0)

## 躺平以後，中心離底下多高
func _flat(r: Ruin, p: Piece) -> float:
	var m := p.lie * r.xf.basis
	return (absf(m.x.y) * p.b.half.x + absf(m.y.y) * p.b.half.y + absf(m.z.y) * p.b.half.z) * 0.5      # 陷進碎石裡一點，不會只靠尖角撐著

## 躺平以後的中心高度：疊在別塊上面的也會把底下壓碎、陷下去，整堆不會高過原本的 PILE 成
func _rest(r: Ruin, p: Piece) -> float:
	var flat := _flat(r, p)
	return minf(_floor(r, p.pos) + flat, Gfx.height(p.pos.x, p.pos.z) + maxf(r.tall * PILE - flat * 2.0, flat))

## 第一次碰地：決定躺成什麼樣子，揚起一點塵土
func _land(r: Ruin, p: Piece) -> void:
	p.down = true
	r.landed += 1
	r.fallen += p.mass
	if r.sound:
		r.sound.land(p.mass, absf(p.vel.y))
	var m := p.turn * r.xf.basis
	var h := p.b.half
	var axis := m.x
	if minf(h.x, minf(h.y, h.z)) < 0.6 * maxf(h.x, maxf(h.y, h.z)):      # 板狀的躺平
		axis = m.x if h.x <= h.y and h.x <= h.z else (m.y if h.y <= h.z else m.z)
	else:                                     # 牆角那種方塊：最接近朝上的那一面朝上
		for e: Vector3 in [m.y, m.z]:
			if absf(e.y) > absf(axis.y):
				axis = e
	axis = axis.normalized() * (1.0 if axis.y >= 0.0 else -1.0)
	var up := Vector3(randf_range(-0.38, 0.38), 1.0, randf_range(-0.38, 0.38)).normalized()
	p.lie = Basis(Quaternion(axis, up)) * p.turn
	p.vel = Vector3(p.vel.x * 0.6, 0, p.vel.z * 0.6)
	var at := Vector3(p.pos.x, _floor(r, p.pos), p.pos.z)
	var here := r.xf.affine_inverse() * p.pos
	var off := Vector2(maxf(r.box.position.x - here.x, here.x - r.box.end.x), maxf(r.box.position.z - here.z, here.z - r.box.end.z))
	if maxf(off.x, off.y) + minf(h.x, h.z) > SPILL:
		p.gone = true
		p.still = true
		p.mi.visible = false
		if fx:
			fx.splinter(at + Vector3.UP * 0.5, 5, p.b.tone, 4.0, 0.42)
	if fx:
		var out := Vector3(at.x - r.xf.origin.x, 0, at.z - r.xf.origin.z).normalized()
		_plume(r, at + Vector3.UP * 0.4, out * randf_range(1.0, 3.0) + Vector3.UP * randf_range(0.6, 1.8), 1.0)
		if r.landed % 2 == 0:
			fx.splinter(at + Vector3.UP * 0.3, 2, p.b.tone, 3.2, 0.26)
	if not r.crashed and r.t > 0.9 and r.fallen > r.mass * 0.4:      # 主體整個壓到地上：最重的那一下
		r.crashed = true
		if fx:
			fx.jolt(at, 0.35, 70.0)
			for k in 16:
				var w := TAU * k / 16.0
				var side := Vector3(cos(w), 0, sin(w))
				_plume(r, at + side * randf_range(1.0, 3.0) + Vector3.UP * 0.5, side * randf_range(4.0, 7.0) + Vector3.UP * randf_range(0.4, 1.4), 1.3)

## 灰漿揚起的塵土：石頭的顏色混一點土黃，一兩秒就散
func _plume(r: Ruin, at: Vector3, v: Vector3, size: float) -> void:
	var tone := r.dust * randf_range(0.9, 1.08)
	var d := fx.dot(at, v, size * randf_range(1.5, 2.4), Color(tone.r, tone.g, tone.b, 0.92), randf_range(1.1, 2.0))
	d.grow = 1.5
	d.drag = 1.8

func _place(r: Ruin, p: Piece) -> void:
	var m := p.turn * r.xf.basis
	p.mi.global_transform = Transform3D(m, p.pos - m * p.b.at)
