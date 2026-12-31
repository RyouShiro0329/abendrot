class_name Collapse
extends Node3D
## 大型建築（教堂、風車、彈藥掩體）、碉堡與指揮所被打垮：從被打中的那一面開始，一路垮到另一面；高的部分（鐘樓、風車）先往缺口歪、一邊往下坐，
## 碰到地面的一段一段碎開，最後留下一堆瓦礫。以前是整棟瞬間消失（主人 2026-12-28 同意改）。
## 磚石怎麼切在 fx/masonry.gd。瓦礫堆擋路、擋砲彈，範圍不超過原本的建築，一開始垮就先擋著，座機不會走進正在垮的房子裡；
## 摔到這個範圍外面的磚石當場碎光，不會留下穿得過去的石塊，也不會插在旁邊的樹籬裡。
## 碉堡是單位，不是場景物件（fell()，名單在 fx/bunkers.gd）：牆基和室內地板留在原地，砲和機具被壓進瓦礫裡，屋頂上的潛望鏡、天線跟著掉下來。
## 裝著油料、彈藥的（blast，主人 2026-12-29：「存放會爆炸的例如油庫就是整個炸掉」）不是垮，是一處接一處炸開，碎塊往外飛，飛出範圍的落地碎光。
## 停下來以後，趁鏡頭沒看著的時候把整堆併成一個網格（一棟要畫的東西由一百多件變一件）。

const G := 11.0
const SWEEP := 1.15              # 從這一面垮到另一面要幾秒
const SAG := 7.5                 # 失去支撐的牆往下坐得多快（比自由落體慢：底下還在一層層壓碎）
const CELL := 2.0                # 瓦礫堆高度的格子
const SPILL := 1.4               # 可以落到原本的牆外幾公尺
const KEEP := 0.4                # 炸開的時候，幾成的碎塊落回原本的範圍裡（其餘飛出去，落地碎光）
const TIDY := 0.6                # 炸開後留下來的碎塊，落在原本範圍中間的幾成裡
const SNAPS := [0.01, 0.16]       # 木塔歪到幾弧度時響一聲折斷
const EMBER := 0.7               # 悶燒的煙：看中心和前後左右這麼遠的瓦礫有多高
const APART := 5.3              # 天線盤和操作艙落地以後，中心離多遠（公尺）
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
	var base: Transform3D        # 模型座標 → 世界（還沒垮的時候）
	var size: Vector3            # 長寬高的一半（公尺；模型可能放大過）
	var press := 0.0             # 放在地板上的機具：被壓下去多深（公尺）
	var stem := false            # 高的那部分：整根一起歪
	var flat := Vector3.ZERO     # 躺平時哪一軸朝上（自己的座標）；沒寫就看哪一邊最薄
	var goal := Vector3.INF      # 特別大的整件：落在哪裡（世界座標），彼此才不會疊在一起
	var from := Vector3.INF      # 裝著油料、彈藥的：被哪一處炸飛（世界座標）

class Ruin:
	var xf: Transform3D          # 這棟的位置與朝向，沒有縮放：下面的「模型座標」都是公尺
	var pieces: Array[Piece] = []
	var dust: Color
	var t := 0.0
	var way: Vector3             # 砲彈打過去的方向
	var stem_from := 0.0         # 高的那部分第幾秒開始歪
	var hinge: Vector3
	var tall := 1.0
	var cap := 0.0               # 碉堡：連翹起來的角都不能高過原本的幾成（屋頂是一大片厚板，只管中心的話會高到像沒垮；0＝不管）
	var tumble := 0.38           # 躺下來的石塊可以斜多少
	var tilt := 0.0
	var tip := 0.0               # 最多歪到這裡
	var tilt_v := 0.0
	var wood := false            # 木造的（哨塔）：歪倒時有木頭折斷聲
	var snaps := 0               # 折斷聲放了幾聲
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
	var big := Rect2()           # 比一塊磚石大得多的整件（天線盤、操作艙）中心只能停在這裡面，不然邊緣會插進旁邊的房子（bunkers.gd 的 big）
	var rubble: Rubble           # 停下來的磚石交給它收尾（fx/rubble.gd）
	var blast := 0.0             # 炸開的碎塊飛多快；0＝不是炸開的
	var unit: Unit               # 垮掉的是單位（碉堡、機庫…）時是哪一座；場景物件沒有
	var ember := 0.0             # 再過幾秒重看一次悶燒的煙要從多高冒；負的是不用再看了
	var charges: Array[Array] = []      # 還沒炸的地方 [位置（世界座標）, 爆炸多大, 第幾秒]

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
	var r := _open(node.global_transform, push)
	var surface := node.material_override
	var twin := node.get_node_or_null("Ident") as MeshInstance3D
	var ident := twin.material_override if twin else Gfx.ident_material(Gfx.next_obj(), 0.0)
	for b: Masonry.Block in Masonry.warm(node.mesh):
		var at: Vector3 = r.xf * b.at
		if b.base:                                    # 窄軌、地坪、牆腳：留在原地
			_add(r, b, r.xf, surface, ident).still = true
		elif at.y > Gfx.height(at.x, at.z) + 0.25:    # 本來就埋在地下的（牆腳、覆土的底）：不會垮，也不會被頂上來
			_add(r, b, r.xf, surface, ident)
	_begin(r, how, r.xf * node.mesh.get_aabb().get_center(), surface, ident)
	_block_way(r, info)
	node.queue_free()

## 這座碉堡、指揮所被摧毀了（battle/combat.gd 的 kill）。push＝打過來的方向。單位本身留在殘骸名單裡，模型藏起來、不再擋砲彈，由瓦礫堆接手
func fell(u: Unit, m: GameMap, push: Vector3) -> void:
	map = m
	var how := Bunkers.plan(u)
	var r := _open(Transform3D(Basis(Vector3.UP, u.yaw), u.pos), push)
	var surface: Material = null
	var ident := Gfx.ident_material(u.obj, 0.0)
	var box := AABB()
	for mi in Bunkers.meshes(u):
		var role := Bunkers.role(mi, how)
		if role == "out":
			continue
		if role == "cut" or role == "ride":
			var part: Part = u.parts.get(str(mi.get_meta("part", "")))      # 附屬間是獨立的部位，也要一起調
			(part if part else u.hull()).set_burn(float(how.soot))
		if role == "cut" and surface == null:
			surface = mi.material_override
			box = mi.global_transform * mi.mesh.get_aabb()
		for b: Masonry.Block in Bunkers.blocks(u, mi, how):
			var p := _add(r, b, mi.global_transform, mi.material_override, ident)
			p.stem = p.stem or role == "ride"
			p.flat = (how.flat as Dictionary).get(str(mi.get_meta("part", "")), Vector3.ZERO)
			if b.base:
				p.still = true
			elif role == "in":
				p.press = maxf(0.01, p.pos.y + _reach(r, p) - u.pos.y - float(how.heap) * 0.9)
		mi.visible = false
		for body in mi.get_children():
			if body is StaticBody3D:
				u.hit_rids.erase(body.get_rid())
				body.queue_free()
	u.set_meta("ruin", true)
	u.remove_meta("_obbs")               # 擋路外形重新量（battle/mover.gd）
	r.unit = u
	_begin(r, how, box.get_center(), surface, ident)
	var c := r.box.get_center()
	var tone := Bunkers.CONCRETE
	_block_way(r, {"r": Vector2(r.box.size.x, r.box.size.z).length() / 2.0, "col": tone.r8 << 16 | tone.g8 << 8 | tone.b8, "x": (r.xf * c).x, "z": (r.xf * c).z})

func _open(at: Transform3D, push: Vector3) -> Ruin:
	var r := Ruin.new()
	r.xf = at
	r.way = Vector3(push.x, 0, push.z).normalized() if Vector2(push.x, push.z).length() > 0.05 else Vector3.BACK
	return r

func _add(r: Ruin, b: Masonry.Block, base: Transform3D, surface: Material, ident: Material) -> Piece:
	var p := Piece.new()
	p.b = b
	p.base = base
	p.size = b.half * base.basis.get_scale().abs()
	p.mi = MeshInstance3D.new()
	p.mi.mesh = b.mesh
	add_child(p.mi)
	p.mi.global_transform = base
	Gfx.dress(p.mi, surface, ident)
	p.home = base * b.at
	p.pos = p.home
	p.stem = b.stem
	r.pieces.append(p)
	return p

## 每一塊排好什麼時候開始垮，鋪好底下的碎石堆
func _begin(r: Ruin, how: Dictionary, mid: Vector3, surface: Material, ident: Material) -> void:
	var near := INF
	var far := -INF
	var stem_s := 0.0
	var stems := 0
	var foot := Vector3.ZERO
	for p in r.pieces:
		if p.still or (p.b.whole and not p.stem):
			continue
		p.mass = p.size.x * p.size.y * p.size.z * (1.0 if p.b.whole else 8.0)      # 架在上面的機具是空心的，外框算起來太大
		r.mass += p.mass
		var s := p.home.dot(r.way)
		near = minf(near, s)
		far = maxf(far, s)
		if how.has("foot") and not p.b.limb:      # 天線塔不算樓高
			r.tall = maxf(r.tall, p.home.y + p.size.y - r.xf.origin.y)
		if p.stem and not p.b.limb:
			stem_s += s
			stems += 1
			foot += p.home
			r.tall = maxf(r.tall, p.home.y + p.size.y - r.xf.origin.y)
	var span := maxf(1.0, far - near)
	if stems > 0:
		r.stem_from = (stem_s / stems - near) / span * SWEEP + 0.12
		r.hinge = foot / stems
		r.hinge -= r.way * 1.6
		r.hinge.y = Gfx.height(r.hinge.x, r.hinge.z)
	else:
		r.stem_from = INF                    # 沒有會先歪的部分
	for p in r.pieces:
		p.start = clampf((p.home.dot(r.way) - near) / span, 0.0, 1.0) * SWEEP + randf() * 0.12
		if p.b.limb and stems > 0:
			p.start = r.stem_from + randf_range(0.55, 0.95)
		var inward := Vector3(mid.x - p.home.x, 0, mid.z - p.home.z)
		p.lean = Vector3.UP.cross((inward.normalized() * 0.7 - r.way * 0.5).normalized()) * randf_range(0.1, 0.45)
	r.cap = float(how.get("cap", 0.0))
	r.big = how.get("big", Rect2())
	if r.big.has_area():
		_part_ways(r)
	r.tumble = float(how.get("tumble", r.tumble))
	r.wood = how.get("core") == Bunkers.WOOD
	if how.has("blast"):
		_arm(r, how)
	_mound(r, how, surface, ident)
	_ruins.append(r)
	r.mid = mid
	if Sound.i:
		r.sound = RuinSound.new(r.mass, float(how.get("pace", 0.8)) if r.blast > 0.0 else 0.0)
		if r.blast == 0.0:                       # 炸開的有爆炸聲，不必再加牆面破開那一聲
			r.sound.start(mid, float(how.get("burst", 0.6)))

func _bulky(p: Piece) -> bool:
	return p.b.whole and p.size.length() > 3.0

## 特別大的整件一邊往下坐一邊分開：最大的（天線盤）往它原本突出去的那一邊，其他的（操作艙）往另一邊，不然兩件會插在一起
func _part_ways(r: Ruin) -> void:
	var all := r.pieces.filter(_bulky)
	all.sort_custom(func(a: Piece, b: Piece) -> bool: return a.size.length() > b.size.length())
	if all.size() < 2:
		return
	var side: Vector3 = r.xf.basis.inverse() * (all[0].home - all[1].home)
	var out := Vector2(side.x, side.z).normalized()
	var to := (r.big.get_center() + out * r.big.size.length() * 0.5).clamp(r.big.position, r.big.end)
	for p: Piece in all:
		var at := to if p == all[0] else (to - out * APART).clamp(r.big.position, r.big.end)
		p.goal = r.xf * Vector3(at.x, 0.0, at.y)

## 裝著油料、彈藥的：每一處什麼時候炸（從被打中的那一邊開始），每一塊歸最近的那一處
func _arm(r: Ruin, how: Dictionary) -> void:
	r.blast = float(how.blast)
	var when := []
	for c: Array in how.charges:
		when.append(c[4])
		r.charges.append([r.xf * Vector3(c[0], c[1], c[2]), float(c[3])])
	r.charges.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector3).dot(r.way) + a[0].y * 0.1 < (b[0] as Vector3).dot(r.way) + b[0].y * 0.1)
	for k in when.size():
		r.charges[k].append(when[k])
	for p in r.pieces:
		if not p.still:
			var near: Array = r.charges.reduce(func(a: Array, b: Array) -> Array: return b if p.home.distance_to(b[0]) < p.home.distance_to(a[0]) else a)
			p.from = near[0]
			p.start = near[2]
			p.press = 0.0
			p.stem = false

## 被炸飛：離爆心越近越快，輕的飛得遠。留在範圍裡的（一部分碎塊、所有整件的鐵器）挑一個落點，算好往那邊飛
func _hurl(r: Ruin, p: Piece) -> void:
	p.loose = true
	var off := p.home - p.from
	var v := off.normalized() * r.blast * randf_range(0.7, 1.2) / (1.0 + off.length() * 0.08)
	v.y = maxf(0.0, v.y) * 0.5 + r.blast * randf_range(0.4, 0.95)
	if p.b.whole or randf() < KEEP:
		var h := p.home.y - Gfx.height(p.home.x, p.home.z)
		var air := (v.y + sqrt(v.y * v.y + 2.0 * G * maxf(h, 0.0))) / G
		var to := r.xf.affine_inverse() * (p.home + Vector3(v.x, 0, v.z) * air)
		var mid := r.box.get_center()
		var half := r.box.size * 0.5 * TIDY      # 收在中間一堆，不要東一塊西一塊散在邊上
		to.x = clampf(to.x, mid.x - half.x, mid.x + half.x) + randf_range(-1.0, 1.0)
		to.z = clampf(to.z, mid.z - half.z, mid.z + half.z) + randf_range(-1.0, 1.0)
		var way := r.xf * to - p.home
		v = Vector3(way.x / air, v.y, way.z / air)
	p.vel = v
	p.spin = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * (3.0 if p.b.whole else 5.0)

## 瓦礫堆從一開始垮就擋路、擋砲彈
func _block_way(r: Ruin, info: Dictionary) -> void:
	r.prop = map.props.size()
	map.add_prop(r.mound, {"kind": "solid", "r": info.r, "col": info.col, "x": info.x, "z": info.z, "box": r.box})

## 底下那一堆碎石灰漿：隨著上面垮下來慢慢堆高
func _mound(r: Ruin, how: Dictionary, surface: Material, ident: Material) -> void:
	var box := AABB()
	var first := true
	for p in r.pieces:                       # 只看離地近的，屋簷和葉片伸出去的不算
		var at := r.xf.affine_inverse() * p.home
		if at.y < 4.5 and not p.b.limb and not p.b.whole and not p.b.base:
			var b := AABB(at - _spread(r, p), _spread(r, p) * 2.0)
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
	var roofs: Array[Rect2] = []
	if how.has("foot"):
		roofs = _roofs(r)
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
			var h := r.mound_h * edge * randf_range(0.45, 1.1) * (_cover(roofs, Vector2(x, z)) if how.has("foot") else 1.0) - 0.25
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
	r.rubble = Rubble.new(r.xf, Gfx.height(r.xf.origin.x, r.xf.origin.z) - r.xf.origin.y)
	r.rubble.heap(arr, nx)
	for p in r.pieces:
		if p.still:                          # 留在原地的牆基、室內地板
			r.rubble.lay(p)
	r.mound = MeshInstance3D.new()
	r.mound.mesh = Masonry.build(arr)
	add_child(r.mound)
	r.mound.global_transform = r.xf
	Gfx.dress(r.mound, surface, ident)
	_raise(r, 0.0)

## 這一塊在建築自己的座標裡，左右、上下、前後各伸出多少
func _spread(r: Ruin, p: Piece) -> Vector3:
	var m := r.xf.basis.inverse() * p.base.basis
	return (m.x * p.b.half.x).abs() + (m.y * p.b.half.y).abs() + (m.z * p.b.half.z).abs()

## 每一塊會垮的混凝土從上往下看佔哪裡（建築自己的座標）
func _roofs(r: Ruin) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var back := r.xf.affine_inverse()
	for p in r.pieces:
		if not p.b.base and not p.b.whole and not p.b.limb:
			var c := back * p.home
			var s := _spread(r, p)
			var box := Rect2(c.x - s.x, c.z - s.z, s.x * 2.0, s.z * 2.0)
			if not out.any(func(o: Rect2) -> bool: return o.encloses(box)):
				out.append(box)
	return out

## 這一點上面有沒有東西會垮下來（1＝正上方有，離得越遠越小）：碉堡有翼牆、有凹進去的射口，外框裡不是到處都該堆碎石
func _cover(roofs: Array[Rect2], at: Vector2) -> float:
	var best := INF
	for o in roofs:
		best = minf(best, at.distance_to(at.clamp(o.position, o.end)))
		if best == 0.0:
			return 1.0
	return 1.0 - smoothstep(0.0, 1.8, best)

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
		while r.wood and Sound.i and r.snaps < SNAPS.size() and r.tilt > SNAPS[r.snaps]:
			Sound.i.crack(r.mid, r.snaps, 1.0, 0.9)      # 和樹倒下去用的同一組（fx/tree_fall.gd）
			r.snaps += 1
	var whole := Transform3D()
	if r.tilt > 0.0 or r.sink > 0.0:
		var spin := Basis(Vector3.UP.cross(-r.way).normalized(), r.tilt)
		whole = Transform3D(spin, r.hinge - spin * r.hinge + Vector3.DOWN * r.sink)
	var moving := 0
	var stir := 0.0
	while not r.charges.is_empty() and r.t >= float(r.charges[0][2]):
		var c: Array = r.charges.pop_front()
		if fx:
			fx.boom(c[0], c[1])
		if r.sound and r.charges.is_empty():
			r.sound.last_bang()
	for p in r.pieces:
		if p.still:
			continue
		moving += 1
		var was := p.pos
		if p.loose:
			_roll(r, p, dt)
		elif r.blast > 0.0:
			if r.t >= p.start:
				_hurl(r, p)
		elif p.stem:
			p.pos = whole * p.home
			p.turn = whole.basis
			if p.goal != Vector3.INF:            # 往下坐的時候就各往各的方向分開，落地時已經在那裡，不必再從瓦礫上滑過去
				var k := smoothstep(0.0, 1.0, r.sink / maxf(1.0, p.home.y - p.size.y - r.xf.origin.y - r.mound_h))
				p.pos = Vector3(lerpf(p.pos.x, p.goal.x, k), p.pos.y, lerpf(p.pos.z, p.goal.z, k))
			if (p.b.limb and r.t > p.start) or (r.tilt > 0.05 and _dodge(p)) or p.pos.y - _reach(r, p) < _floor(r, p.pos) + 0.1:      # 整根歪下來碰到座機：那一段在它身上斷開，往旁邊落
				p.vel = Vector3.DOWN * r.sink_v + (Vector3.UP.cross(-r.way).normalized() * r.tilt_v).cross(whole * p.home - r.hinge)
				if p.goal != Vector3.INF:
					p.vel = Vector3(0, p.vel.y, 0)
				_break(r, p)
		elif p.press > 0.0:                      # 放在地板上的機具：屋頂壓下來，歪著陷進碎石裡
			var k := smoothstep(p.start + 0.3, p.start + 0.8, r.t)
			p.pos = p.home + Vector3.DOWN * p.press * k
			p.turn = Basis(p.lean.normalized(), p.lean.length() * 0.35 * k)
			p.still = k >= 1.0
		elif r.t > p.start:
			var a := r.t - p.start
			p.pos = p.home + Vector3.DOWN * 0.5 * SAG * a * a
			p.turn = Basis(p.lean.normalized(), p.lean.length() * a) if p.lean.length() > 0.01 else Basis()
			if p.pos.y - _reach(r, p) < _floor(r, p.pos) + 0.1:
				p.vel = Vector3.DOWN * SAG * a
				_break(r, p)
		stir += p.mass * was.distance_to(p.pos)
		_place(r, p)
		if p.still:
			r.rubble.lay(p)
	if moving > 0 or r.ember >= 0.0:         # 停下來那一刻再看最後一次
		if moving == 0:
			r.ember = 0.0
		_ember(r, dt)
		if moving == 0:
			r.ember = -1.0
	if r.sound:
		r.sound.step(r.mid, stir / maxf(dt, 0.001), dt)
	if moving > 0 and r.t > 9.0:             # 還有磚石卡著一直晃：不等了，就停在這裡
		for p in r.pieces:
			if not p.still:
				p.still = true
				r.rubble.lay(p)
	elif moving > 0:
		r.rubble.work(false)
		return false
	if r.sound:
		r.sound.finish()
	if not r.rubble.done:
		r.rubble.work(true)
		if not r.rubble.done:
			return false
		map.reshape(r.prop, r.rubble.hulls, r.rubble.shapes)      # 命中外形、擋路外形照最後的樣子重做
	if _seen(r):
		return false
	r.mound.mesh = r.rubble.full
	(r.mound.get_node("Ident") as MeshInstance3D).mesh = r.rubble.full
	for p in r.pieces:
		p.mi.queue_free()
	return true

## 悶燒的煙和火從哪裡冒（battle/combat.gd 的 ember）：車體中心那個位置的瓦礫頂端。屋子垮下去，煙也跟著下去，不會懸在半空。
## 從上往下看打到模型的哪裡：看外框的話，斜躺的長木料會高估 2 公尺
func _ember(r: Ruin, dt: float) -> void:
	r.ember -= dt
	if r.ember > 0.0 or r.unit == null or not is_instance_valid(r.unit) or r.unit.hull() == null:
		return
	r.ember = 0.12                           # 煙每 0.12 秒才冒一口
	var at := r.unit.hull().center()
	var ground := Gfx.height(at.x, at.z)
	var top := ground
	for p in r.pieces:
		if p.gone or Vector2(p.pos.x - at.x, p.pos.z - at.z).length() > EMBER + p.b.half.length() * p.base.basis.x.length():
			continue
		var mesh := p.mi.mesh.generate_triangle_mesh()
		if mesh == null:
			continue
		var back := p.mi.global_transform.affine_inverse()
		for off: Vector3 in [Vector3.ZERO, Vector3(EMBER, 0, 0), Vector3(-EMBER, 0, 0), Vector3(0, 0, EMBER), Vector3(0, 0, -EMBER)]:
			var hit := mesh.intersect_segment(back * (at + off + Vector3.UP * 30.0), back * Vector3(at.x + off.x, ground, at.z + off.z))
			if not hit.is_empty():
				top = maxf(top, (p.mi.global_transform * (hit.position as Vector3)).y)
	r.unit.set_meta("ember", Vector3(at.x, minf(maxf(at.y, ground + r.tall * 0.5), top), at.z))      # 半埋的掩體，車體中心在地面下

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

## 這一塊往下伸出多少（照現在的姿勢）
func _reach(r: Ruin, p: Piece) -> float:
	var m := p.turn * p.base.basis
	return absf(m.x.y) * p.b.half.x + absf(m.y.y) * p.b.half.y + absf(m.z.y) * p.b.half.z

## 碎開：從這裡開始自己滾
func _break(r: Ruin, p: Piece) -> void:
	p.loose = true
	if fx and randf() < 0.6:
		_plume(r, p.pos, Vector3(randf_range(-1.5, 1.5), randf_range(0.2, 1.4), randf_range(-1.5, 1.5)), 1.0)
	var out := Vector3(p.pos.x - r.xf.origin.x, 0, p.pos.z - r.xf.origin.z)
	p.vel += out.normalized() * randf_range(0.2, 1.6) + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8)) - r.way * randf_range(0.0, 1.0)
	p.spin = p.lean * 1.5 + Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * (0.9 if p.b.limb else 1.6)

## 不要砸進座機的模型裡：從旁邊落下。回傳有沒有擋到
func _dodge(p: Piece) -> bool:
	if walker == null or not is_instance_valid(walker):
		return false
	var off := Vector2(p.pos.x - walker.pos.x, p.pos.z - walker.pos.z)
	var room := 2.4 + maxf(p.size.x, p.size.z)
	if off.length() >= room or p.pos.y >= walker.pos.y + 7.0:
		return false
	off = off.normalized() * room if off.length() > 0.1 else Vector2(room, 0)
	p.pos.x = walker.pos.x + off.x
	p.pos.z = walker.pos.z + off.y
	return true

func _roll(r: Ruin, p: Piece, dt: float) -> void:
	p.vel.y -= G * dt
	p.pos += p.vel * dt
	if not p.down:
		_dodge(p)
	var l := p.spin.length()
	if l > 0.01:
		p.turn = Basis(p.spin / l, l * dt) * p.turn
	var low := _rest(r, p) if p.down else _floor(r, p.pos) + _reach(r, p)
	if p.pos.y > low or (p.vel.y > 0.0 and not p.down):      # 剛炸飛、還在往上的不算落地
		return
	if not p.down:
		_land(r, p)
		if p.gone:
			return
	p.pos.y = lerpf(p.pos.y, low, 1.0 - exp(-dt * 14.0)) if p.down else low
	p.vel = Vector3(p.vel.x, maxf(0.0, p.vel.y), p.vel.z) * exp(-dt * 5.0)
	p.spin *= exp(-dt * 9.0)
	var here := r.xf.affine_inverse() * p.pos              # 在地上滑也不會滑出範圍
	var room := Rect2(r.box.position.x, r.box.position.z, r.box.size.x, r.box.size.z).grow(0.5)
	if r.big.has_area() and _bulky(p):
		room = r.big
	here.x = clampf(here.x, room.position.x, room.end.x)
	here.z = clampf(here.z, room.position.y, room.end.y)
	p.pos = p.pos.lerp(r.xf * here, 1.0 - exp(-dt * 6.0))      # 慢慢滑進來，不要一格就跳過去
	var q := p.turn.get_rotation_quaternion().slerp(p.lie.get_rotation_quaternion(), 1.0 - exp(-dt * 7.0))
	p.turn = Basis(q)
	if p.vel.length() < 0.15 and q.angle_to(p.lie.get_rotation_quaternion()) < 0.03:
		p.still = true
		var c := _cell(p.pos)
		r.heap[c] = minf(float(r.heap.get(c, 0.0)) + p.size.x * p.size.y * p.size.z * 0.3, r.mound_h * 2.0)

## 躺平以後，中心離底下多高
func _flat(r: Ruin, p: Piece) -> float:
	var m := p.lie * p.base.basis
	return (absf(m.x.y) * p.b.half.x + absf(m.y.y) * p.b.half.y + absf(m.z.y) * p.b.half.z) * 0.5      # 陷進碎石裡一點，不會只靠尖角撐著

## 躺平以後的中心高度：疊在別塊上面的也會把底下壓碎、陷下去，整堆不會高過原本的 PILE 成
func _rest(r: Ruin, p: Piece) -> float:
	var flat := _flat(r, p)
	var ground := Gfx.height(p.pos.x, p.pos.z)
	if r.cap > 0.0:
		return minf(_floor(r, p.pos) + flat, ground + r.tall * r.cap - flat * 2.0)
	return minf(_floor(r, p.pos) + flat, ground + maxf(r.tall * PILE - flat * 2.0, flat))

## 第一次碰地：決定躺成什麼樣子，揚起一點塵土
func _land(r: Ruin, p: Piece) -> void:
	p.down = true
	r.landed += 1
	r.fallen += p.mass
	if r.sound:
		r.sound.land(p.mass, absf(p.vel.y))
	var m := p.turn * p.base.basis.orthonormalized()
	var h := p.size
	var axis := m.x
	if minf(h.x, minf(h.y, h.z)) < 0.6 * maxf(h.x, maxf(h.y, h.z)):      # 板狀的躺平
		axis = m.x if h.x <= h.y and h.x <= h.z else (m.y if h.y <= h.z else m.z)
	else:                                     # 牆角那種方塊：最接近朝上的那一面朝上
		for e: Vector3 in [m.y, m.z]:
			if absf(e.y) > absf(axis.y):
				axis = e
	if p.flat != Vector3.ZERO:
		axis = m * p.flat
	axis = axis.normalized() * (1.0 if axis.y >= 0.0 else -1.0)
	var up := Vector3(randf_range(-r.tumble, r.tumble), 1.0, randf_range(-r.tumble, r.tumble)).normalized()
	p.lie = Basis(Quaternion(axis, up)) * p.turn
	p.vel = Vector3(p.vel.x * 0.6, 0, p.vel.z * 0.6)
	var at := Vector3(p.pos.x, _floor(r, p.pos), p.pos.z)
	var here := r.xf.affine_inverse() * p.pos
	var off := Vector2(maxf(r.box.position.x - here.x, here.x - r.box.end.x), maxf(r.box.position.z - here.z, here.z - r.box.end.z))
	if maxf(off.x, off.y) + minf(h.x, h.z) > SPILL and not p.b.whole:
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
	var m := p.turn * p.base.basis
	p.mi.global_transform = Transform3D(m, p.pos - m * p.b.at)
