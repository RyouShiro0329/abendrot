# 樣品放在專案外面，不登記 class_name
extends RefCounted
## 甲的 57 公釐自動砲：打一發、換彈匣的整套動作（T-049 樣品）。模型在 abendrot-game/rig_draft.py 的 rga_*，兩邊的位置是同一組數字。
## 每一發砲彈都真的有位置：砲膛、彈匣的哪一格、備用彈匣、供彈槽裡。
##   ・打一發：砲管和閂體一起後座 → 砲管復進、閂體帶著空彈殼繼續往後 → 彈殼從外側窗口拋出去 → 閂體往前走，凸榫把彈匣最下面那一發頂出來，彈頭順著斜坡進砲膛、閉鎖 → 彈匣裡的往下補一格
##   ・打完最後一發閂體停在後面。換彈匣：前後扣榫鬆開 → 吊臂夾走空彈匣、放進架上的空格 → 夾下一個滿的插上砲身 → 扣榫扣住、閂體推彈上膛
##   ・30 發：背包的彈鏈順著供彈槽走，打一發走一格；供彈槽跟著砲管俯仰彎
## 節奏照史實的 Molins 自動裝填 6 磅砲，每分鐘約 55 發（CYCLE）。

const CYCLE := 1.09
const AXIS := Vector2(-1.42, 0.04)               # 砲軸（手臂座標）
const MAG := Vector3(-1.42, 0.095, -0.26)        # 彈匣插在機匣裡的位置（手臂座標）：最下面那一發貼著閂體上緣，只比砲軸高 11.5 公分。
                                                 # 主人 2027-01-02：「彈夾懸空 然後子彈掉下來裝進去怎麼看都覺得很奇怪」，彈匣一定要插進砲身，砲彈不准自由落下
const FIRST := 0.06                              # 彈匣裡最下面那一發離插入面多高
const KAPPA := 0.36842                            # 彈匣每公尺往前彎幾弧度（rig_draft.py 的 KAPPA）
const COILS := 7
const BASE_Z := -0.35                            # 彈底在彈匣裡的前後位置
const FACE := 0.27                               # 閂面閉鎖時的位置
const BACK := 0.90                               # 閂體往後拉多遠
const KICK := 0.13
const KINDS := {6: {"cols": 1, "pitch": 0.100, "grip": 0.82, "gz": 0.07, "lid": 0.67, "slots": [-1.35, -1.13, -0.91, -0.69]},
	12: {"cols": 2, "pitch": 0.050, "grip": 0.87, "gz": 0.08, "lid": 0.72, "slots": [-1.32, -1.02, -0.72]}}
# 以下是砲塔座標
const SHELF := Vector2(0.42, -1.70)              # 彈匣放在架上的高度、前後
const POST := Vector2(-0.50, -1.10)              # 吊臂立柱（x、z）
const UPPER := 0.74
const FORE := 0.80
const HANG := 0.32                               # 爪子夾住的那一點比肩關節低多少
const LOW := 1.48                                # 肩關節最低
const OPEN_JAW := 0.75
# 換彈匣的時間軸（秒）：[到這個時間, 去哪裡, 高度：0＝上方、1＝夾住／放到底, 爪子：0 張開、1 夾緊]
const SWAP := [[0.60, "gun", 0, 0], [0.85, "gun", 1, 0], [1.00, "gun", 1, 1], [1.35, "gun", 0, 1], [2.05, "empty", 0, 1], [2.45, "empty", 1, 1], [2.57, "empty", 1, 0],
	[2.87, "empty", 0, 0], [3.10, "full", 0, 0], [3.42, "full", 1, 0], [3.56, "full", 1, 1], [3.96, "full", 0, 1], [4.66, "gun", 0, 1], [5.02, "gun", 1, 1], [5.14, "gun", 1, 0], [5.40, "gun", 0, 0], [6.10, "park", 0, 0]]
const TAKE := 1.00
const PUT := 2.45
const TAKE2 := 3.56
const SEAT := 5.02
const RIBS := 15

## 一個彈匣：外殼、托彈板、裡面每一發
class Mag:
	var node: Node3D
	var plate: Node3D
	var shells: Array[Node3D] = []
	var coils: Array[Node3D] = []
	var spec: Dictionary
	var left := 0.0
	func show(n: float) -> void:                  # n 可以是小數：往下走到一半
		left = n
		var all := shells.size()
		for i in all:
			var k := all - 1 - i                  # 第 0 發最先打
			shells[i].visible = k < ceili(n - 0.001)
			shells[i].transform = bend(FIRST + (i - (all - n)) * spec.pitch).translated_local(Vector3((i % int(spec.cols) - (spec.cols - 1) / 2.0) * 0.088, 0, BASE_Z))
		var top := FIRST + maxf(-0.03, (n - 1.0) * spec.pitch)          # 托彈板壓在最上面那一發上，彈簧撐在托彈板和匣蓋中間
		plate.transform = bend(top)
		for i in coils.size():
			coils[i].transform = bend(lerpf(top + 0.075, spec.lid, (i + 0.5) / coils.size()))
			if i % 2: coils[i].transform = coils[i].transform.rotated_local(Vector3.BACK, PI)
	## 彈匣裡離插入面 y 高的那一層：位置與傾斜
	static func bend(y: float) -> Transform3D:
		var t := maxf(0.0, y - FIRST) * KAPPA
		if t == 0.0: return Transform3D(Basis.IDENTITY, Vector3(0, y, 0))
		return Transform3D(Basis(Vector3.RIGHT, t), Vector3(0, FIRST + sin(t) / KAPPA, (1.0 - cos(t)) / KAPPA))

var size := 6
var gun: Node3D
var tur: Node3D
var dir := ""
var brl: Node3D
var blt: Node3D
var lats: Array[Node3D] = []
var round_: Node3D               # 離開彈匣、還沒進砲膛的那一發
var cas: Node3D
var on: Mag                      # 砲身上的
var rack: Array[Mag] = []        # 架上每一格（空格是 null）
var hand: Mag                    # 吊臂夾著的
var col: Node3D
var am1: Node3D
var am2: Node3D
var clw: Node3D
var jaws: Array[Node3D] = []
var ribs: Array[Node3D] = []
var belt: Array[Node3D] = []
var left := 30                   # 30 發那一款：砲膛＋供彈槽＋背包還剩幾發

var chambered := true
var fire_t := 99.0
var swap_t := -1.0
var chamber_t := -1.0            # 換好彈匣後推第一發上膛
var from_slot := 0
var to_slot := 0
var _done := {}
var ejected := true
var grip := 0.0

static func fit(u: Unit, folder: String, n: int) -> RefCounted:
	var f := new()
	f.size = n
	f.dir = folder
	f.tur = u.get_node(u.data.tur)
	for m: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if m.mesh and m.mesh.resource_path.get_file() == "rga_brl.res": f.brl = m
		if m.mesh and m.mesh.resource_path.get_file() == "rga_gun.res": f.gun = m
	f.blt = f._add(f.gun, "rga_blt")
	f.round_ = f._add(f.gun, "rga_rnd")
	f.cas = f._add(f.gun, "rga_cas")
	f._add(f.gun, "rga_w%d" % n)
	if n == 30:
		for i in RIBS: f.ribs.append(f._add(f.tur, "rga_rib"))
		for i in RIBS + 3: f.belt.append(f._add(f.tur, "rga_rnd"))
	else:
		for s in [1, -1]:
			var l := f._add(f.gun, "rga_lat", MAG + Vector3(0, 0.143, 0.468 * s))
			l.rotation.y = 0.0 if s > 0 else PI
			f.lats.append(l)
		f.on = f._mag(f.gun, MAG, n - 1)
		for x: float in KINDS[n].slots:
			f.rack.append(null if f.rack.is_empty() else f._mag(f.tur, Vector3(x, SHELF.x, SHELF.y), n))
		f.col = f._add(f.tur, "rga_col", Vector3(POST.x, LOW, POST.y))
		f.am1 = f._add(f.col, "rga_am1")
		f.am2 = f._add(f.am1, "rga_am2", Vector3(0, 0, UPPER))
		f.clw = f._add(f.am2, "rga_clw", Vector3(0, -HANG, FORE))
		for s in [1, -1]:
			var j := f._add(f.clw, "rga_jaw", Vector3(0.034 * s, 0.055, 0))
			f.jaws.append(j)
	f.step(0.0)
	return f

func _add(to: Node, res: String, at := Vector3.ZERO) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.name = res + str(to.get_child_count())
	mi.mesh = load("%s/%s.res" % [dir, res])
	mi.position = at
	mi.set_meta("part", "cannon" if to == gun else "hull")
	to.add_child(mi)
	return mi

func _mag(to: Node, at: Vector3, n: int) -> Mag:
	var m := Mag.new()
	m.spec = KINDS[size]
	m.node = _add(to, "rga_m%d" % size, at)
	m.plate = _add(m.node, "rga_f%d" % size)
	for i in COILS: m.coils.append(_add(m.node, "rga_s%d" % size))
	for i in size: m.shells.append(_add(m.node, "rga_rnd"))
	m.show(n)
	return m

static func _way(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)

func ready() -> bool:
	return chambered and fire_t >= CYCLE and swap_t < 0.0 and chamber_t < 0.0

## 砲身、彈匣裡還有幾發
func rounds() -> int:
	return left if size == 30 else roundi(on.left if on else 0.0) + int(chambered)

func fire() -> void:
	chambered = false
	fire_t = 0.0
	ejected = false

func can_swap() -> bool:
	return size != 30 and rack.any(func(m: Mag) -> bool: return m != null and m.left > 0.5)

func swap() -> void:
	swap_t = 0.0
	_done = {}
	to_slot = rack.find(null)
	from_slot = -1
	for i in rack.size():
		if rack[i] and rack[i].left > 0.5:
			from_slot = i
			break

## 回傳 true＝這一幀空彈殼剛離開窗口
func step(dt: float) -> bool:
	fire_t += dt
	if swap_t >= 0.0:
		swap_t += dt
		_swap()
	if chamber_t >= 0.0: chamber_t += dt
	var t := fire_t
	var more := left > 1 if size == 30 else on != null and on.left > 0.5 and swap_t < 0.0
	var feeding := not chambered and fire_t < 99.0 and (more or _feeding)
	# 後座與復進
	brl.position.z = -KICK * (t / 0.05 if t < 0.05 else 1.0 - _way(0.05, 0.40, t))
	var back := 0.0
	if not chambered:
		back = KICK * minf(1.0, t / 0.05) + (BACK - KICK) * _way(0.05, 0.28, t)
	# 下一發落到砲軸上，閂體推進去
	var u := t if chamber_t < 0.0 else 0.44 + chamber_t
	round_.visible = false
	if not chambered and u >= 0.44 and (chamber_t >= 0.0 or feeding):
		if not _feeding:
			_feeding = true
			_from = (float(left - 1) if size == 30 else on.left)
		var push := clampf((u - 0.48) / 0.40, 0.0, 1.0)
		push = push * push * (2.0 - push)
		round_.visible = true
		var x0 := 0.0
		if size != 30:
			x0 = on.shells[size - roundi(_from)].position.x
			on.show(_from - _way(0.76, 0.90, u))
			on.shells[size - roundi(_from)].visible = false
		# 彈頭先順著斜坡往下，彈底離開抱彈唇才跟著下來：整發是斜著推進去的
		var gone := (FACE - MAG.z - BASE_Z) * push
		var tail := lerpf(MAG.y + FIRST, AXIS.y, _way(0.17, 0.50, gone))
		var nose := lerpf(MAG.y + FIRST, AXIS.y, _way(0.0, 0.17, gone))
		round_.position = Vector3(AXIS.x + x0 * (1.0 - _way(0.03, 0.35, gone)), tail, MAG.z + BASE_Z + gone)
		round_.rotation.x = atan2(tail - nose, 0.70)
		back = BACK - maxf(0.0, gone - 0.01) * BACK / (FACE - MAG.z - BASE_Z - 0.01)
		if u >= 0.90:
			chambered = true
			_feeding = false
			chamber_t = -1.0
			if size == 30: left -= 1
			else: on.show(_from - 1.0)
			back = 0.0
			round_.visible = false
	blt.position.z = -back
	# 空彈殼：抓在閂面上往後，到底之後從外側窗口翻出去
	cas.visible = t < CYCLE and t > 0.0 and not ejected
	var out := false
	if cas.visible:
		var away := maxf(0.0, t - 0.28)
		cas.position = Vector3(AXIS.x - 4.0 * away, AXIS.y - 4.9 * away * away, FACE - back)
		var free := maxf(0.0, away - 0.07)         # 整個離開拋殼口才開始翻滾，不然筒口會刮到框
		cas.rotation = Vector3(free * 3.0, 0, free * 3.0)
		if away > 0.78:                            # 落到地上（進遊戲時改成離開窗口就交給戰場的拋殼）
			ejected = true
			cas.visible = false
			out = true
	_belt()
	return out

var _feeding := false
var _from := 0.0

## 砲身在砲塔座標裡的位置（砲管俯仰時跟著變）
func _seat() -> Transform3D:
	var t := gun.transform
	var n := gun.get_parent() as Node3D
	while n != tur:
		t = n.transform * t
		n = n.get_parent()
	return t

## ---- 換彈匣 ----
func _spot(w: String, low: float) -> Vector3:
	var g: float = KINDS[size].grip
	var x := 0.0
	var z := SHELF.y
	var y := SHELF.x + g
	if w == "gun":
		var p := _seat() * MAG
		x = p.x
		z = p.z
		y = p.y + g
	else:
		x = KINDS[size].slots[{"empty": to_slot, "full": from_slot, "park": maxi(0, rack.find(null))}[w]]
	# 上方＝提到別的彈匣頂端上面，夾著彈匣橫著走也不會碰到
	z += KINDS[size].gz
	return Vector3(x, lerpf(SHELF.x + g * 2.0 + 0.10 if w != "park" else LOW - HANG + 0.25, y, low), z)

func _swap() -> void:
	var a := ["park", 0, 0]
	var ta := 0.0
	var b: Array = []
	for k: Array in SWAP:
		if swap_t < k[0]:
			b = k
			break
		a = k.slice(1)
		ta = k[0]
	for s in lats.size():                         # 扣榫：夾走以前鬆開，插到底才扣回去
		lats[s].rotation.x = 0.7 * _way(0.62, 0.84, swap_t) * (1.0 - _way(SEAT, SEAT + 0.10, swap_t))
	_once(TAKE, func() -> void: _grab(on); on = null)
	_once(PUT, func() -> void:
		rack[to_slot] = hand
		_drop(tur, Vector3(KINDS[size].slots[to_slot], SHELF.x, SHELF.y)))
	_once(TAKE2, func() -> void: _grab(rack[from_slot]); rack[from_slot] = null)
	_once(SEAT, func() -> void:
		on = hand
		_drop(gun, MAG)
		if not chambered: chamber_t = -0.10)
	if b.is_empty():
		swap_t = -1.0
		_reach(_spot("park", 0.0), 0.0)
		return
	var w := _way(ta, b[0], swap_t)
	var p := _spot(a[0], a[1])
	var q := _spot(b[1], b[2])
	# 繞著立柱轉過去，不是走直線：直線會從車體頂上穿過去
	var pa := Vector2(p.x, p.z) - POST
	var qa := Vector2(q.x, q.z) - POST
	var ang := lerpf(atan2(pa.x, pa.y), atan2(qa.x, qa.y), w)
	var far := lerpf(pa.length(), qa.length(), w)
	_reach(Vector3(POST.x + sin(ang) * far, lerpf(p.y, q.y, w), POST.y + cos(ang) * far), lerpf(a[2], b[3], w))

func _once(at: float, f: Callable) -> void:
	if swap_t >= at and not _done.has(at):
		_done[at] = true
		f.call()

func _grab(m: Mag) -> void:
	hand = m
	m.node.reparent(clw, false)
	m.node.position = Vector3(0, -KINDS[size].grip, -KINDS[size].gz)
	m.node.rotation = Vector3.ZERO

func _drop(to: Node, at: Vector3) -> void:
	hand.node.reparent(to, false)
	hand.node.position = at
	hand.node.rotation = Vector3.ZERO
	hand = null

## 兩節手臂伸到 p（爪子夾住的那一點，砲塔座標），肘往外側彎；爪子自己轉，彈匣永遠朝前
func _reach(p: Vector3, closed: float) -> void:
	col.position.y = p.y + HANG
	var d := Vector2(p.x, p.z) - POST
	var l := clampf(d.length(), absf(UPPER - FORE) + 0.01, UPPER + FORE - 0.001)
	var dir_ := atan2(d.x, d.y)
	var a1 := dir_ + ELBOW * acos(clampf((UPPER * UPPER + l * l - FORE * FORE) / (2.0 * UPPER * l), -1.0, 1.0))
	var e := Vector2(sin(a1), cos(a1)) * UPPER
	var f := d.normalized() * l - e
	var a2 := atan2(f.x, f.y)
	am1.rotation.y = a1
	am2.rotation.y = a2 - a1
	clw.rotation.y = -a2
	for i in 2:
		jaws[i].rotation = Vector3(0, 0 if i == 0 else PI, OPEN_JAW * (1.0 - closed))

const ELBOW := 1.0

## ---- 背包供彈 ----
func _belt() -> void:
	if size != 30:
		if swap_t < 0.0: _reach(_spot("park", 0.0), 0.0)
		return
	var to := _seat()
	var a := Vector3(-0.60, 1.30, -0.72)
	var d := to * (MAG + Vector3(0, FIRST, 0))
	var up := to.basis.y.normalized()
	var c := PackedVector3Array()                  # 彎曲線：從背包側面出來，往上往外拱，從正上方落進砲身
	for i in 41:
		c.append(a.bezier_interpolate(a + Vector3(-0.48, 0.34, 0.06), d + up * 0.62, d, i / 40.0))
	var run := PackedFloat32Array([0.0])
	for i in range(1, 41): run.append(run[-1] + c[i].distance_to(c[i - 1]))
	var tilt := to.basis.get_rotation_quaternion()
	var at := func(s: float) -> Transform3D:      # s＝離砲身那一頭多遠
		var w := clampf(run[40] - s, 0.0, run[40])
		var i := 1
		while i < 40 and run[i] < w: i += 1
		var k := inverse_lerp(run[i - 1], run[i], w)
		var q := Quaternion.IDENTITY.slerp(tilt, w / run[40])
		var z := q * Vector3.BACK
		var y := c[i - 1] - c[i]
		y = (y - z * y.dot(z)).normalized()
		return Transform3D(Basis(y.cross(z), y, z), c[i - 1].lerp(c[i], k))
	for i in RIBS:
		ribs[i].transform = at.call(0.14 + (run[40] - 0.14) * (i + 0.5) / RIBS)
	var t := fire_t if _feeding else 99.0
	var moved := _way(0.70, 0.90, t) if _feeding else 0.0
	var pitch := (run[40]) / (RIBS - 1)
	for i in belt.size():
		var k := i + (1 if _feeding else 0)        # 第 0 發已經離開槽口往砲軸落
		var s := (k - moved) * pitch
		belt[i].visible = k < left - 1 and s < run[40] - 0.02
		var tr: Transform3D = at.call(s)
		belt[i].transform = tr.translated_local(Vector3(0, 0, BASE_Z))
