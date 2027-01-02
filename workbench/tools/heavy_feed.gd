# 樣品放在專案外面，不登記 class_name
extends RefCounted
## 乙的 21 公分砲：打一發、裝一發的整套動作（T-049 樣品）。模型在 abendrot-game/rig_draft.py 的 rgb_*，兩邊的位置是同一組數字。
## 彈頭和藥筒分開裝。每一發彈頭、每一個藥筒都真的有位置，每個動作都有東西在推：
##   砲管後座 → 砲放平 → 裝彈槽升到砲膛後面 → 砲閂往下滑、退出空藥筒 → 槽降低、往右側翻，空藥筒滾進砲手艙後面的架子
##   同時吊臂夾住彈頭提出彈庫、繞到後面、在半空把彈頭放平、放進裝彈槽
##   → 槽升起、推彈鏈把彈頭推到底 → 槽降低、閘門放一個藥筒滾進來 → 槽升起、推彈鏈推藥筒 → 砲閂往上關 → 槽降低，可以打
## 全程 CYCLE 秒。座標都是砲座（轉台）座標。

const CYCLE := 19.0
const BORE := 0.90                    # 砲軸高度（砲放平的時候）
const DROP := 0.25                    # 裝彈槽平常比砲軸低多少
const KICK := 0.36
const WEDGE := 0.29                   # 砲閂往下滑多遠
const CASE_IN := -0.472                # 藥筒底在砲膛裡的位置
const CASE_OUT := -1.945               # 藥筒底在裝彈槽上的位置
const SHELL_IN := 0.01
const SHELL_OUT := -1.84
const REST := -1.962                  # 推彈頭縮到底
const DRUM := Vector2(-0.095, -2.09)  # 推彈鏈捲在這個圓筒裡（離砲彈軸心線的高度、z）
const LINKS := 36
const PITCH := 0.056
const CLASP := 0.40                   # 夾爪夾在離彈底多高
const POST := Vector2(-0.47, -1.16)   # 吊臂立柱（x、z）
const UPPER := 0.65
const FORE := 0.62
const HANG := 0.72                    # 夾爪轉軸比大臂低多少
const LIFT := 1.58                    # 提到這麼高才繞過去（夾爪轉軸的高度）
const RACK := 6
const SHELLS := 6

var size := 21
var gun: Node3D
var tur: Node3D
var dir := ""
var brl: Node3D
var wdg: Node3D
var frm: Node3D
var try_: Node3D
var ram: Node3D
var gate: Node3D
var links: Array[Node3D] = []
var col: Node3D
var am1: Node3D
var am2: Node3D
var hed: Node3D
var arms: Array[Node3D] = []
var pads: Array[Node3D] = []
var shells: Array[Node3D] = []        # 彈庫裡的（第 0 發最先用）
var load_: Node3D                     # 正在裝的那一發彈頭
var cases: Array[Node3D] = []         # 架上的藥筒
var shot: Node3D                      # 砲膛裡、正在裝或正在退的那個藥筒
var plug: Node3D
var empties: Array[Node3D] = []
var left := 7                         # 砲膛裡＋彈庫裡
var spent := 0
var fire_t := 99.0
var level := 1.0                      # 1＝砲管照瞄準角度，0＝放平裝填（u.pitch 要乘上它）

static func fit(u: Unit, folder: String) -> RefCounted:
	var f := new()
	f.dir = folder
	f.tur = u.get_node(u.data.tur)
	for m: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if m.mesh and m.mesh.resource_path.get_file() == "rgb_brl.res": f.brl = m
		if m.mesh and m.mesh.resource_path.get_file() == "rgb_gun.res": f.gun = m
	f.wdg = f._add(f.brl, "rgb_wdg")
	f.frm = f._add(f.tur, "rgb_frm")
	f.try_ = f._add(f.frm, "rgb_try")
	f.ram = f._add(f.frm, "rgb_ram")
	for i in LINKS: f.links.append(f._add(f.frm, "rgb_lnk"))
	f.gate = f._add(f.tur, "rgb_gat", Vector3(-0.192, 0.600, 0))
	f.col = f._add(f.tur, "rgb_col")
	f.am1 = f._add(f.col, "rgb_am1")
	f.am2 = f._add(f.am1, "rgb_am2", Vector3(0, -0.09, UPPER))
	f.hed = f._add(f.am2, "rgb_hed", Vector3(0, 0.09 - HANG, FORE))
	for i in 2:
		f.arms.append(f._add(f.hed, "rgb_arm"))
		f.arms[i].rotation.y = PI * i
		f.pads.append(f._add(f.arms[i], "rgb_pad"))
	for i in SHELLS: f.shells.append(f._add(f.tur, "rgb_rnd"))
	f.load_ = f._add(f.tur, "rgb_rnd")
	for i in RACK:
		f.cases.append(f._add(f.tur, "rgb_cas"))
		f._add(f.cases[i], "rgb_plg")
	f.shot = f._add(f.tur, "rgb_cas")
	f.plug = f._add(f.shot, "rgb_plg")
	for i in 4: f.empties.append(f._add(f.tur, "rgb_cas"))
	f.step(0.0)
	return f

func _add(to: Node, res: String, at := Vector3.ZERO) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.name = res + str(to.get_child_count())
	mi.mesh = load("%s/%s.res" % [dir, res])
	mi.position = at
	mi.set_meta("part", "gun" if to == brl else "hull")
	to.add_child(mi)
	return mi

static func _way(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)

func ready() -> bool:
	return fire_t >= CYCLE and left > 0

func rounds() -> int:
	return left

func can_swap() -> bool:
	return false

func fire() -> void:
	fire_t = 0.0

## 彈庫第 i 發的彈底位置
static func _bin(i: int) -> Vector3:
	return Vector3(-0.84 + (0.15 if i % 2 == 0 else -0.15), 0.372, -0.36 + (1 - i / 2) * -0.31)

## 架上排第 k 個的藥筒（可以是小數：正在往前滾）
static func _queue(k: float) -> Vector2:
	var at := func(i: int) -> Vector2:
		if i < 0: return Vector2(0, BORE - DROP - 0.005)
		if i < 5: return Vector2(-0.305 - 0.204 * i, 0.696 + 0.0163 * i)
		return Vector2(-0.90, 1.020)
	var i := floori(k)
	var w := k - i
	var a: Vector2 = at.call(i)
	var b: Vector2 = at.call(i + 1)
	if i == 4:                          # 上層滾到盡頭才掉到下層
		if w < 0.35: return Vector2(a.x, lerpf(a.y, 0.897, sqrt(w / 0.35)))
		var x := lerpf(a.x, b.x, (w - 0.35) / 0.65)
		return Vector2(x, 0.897 + sqrt(maxf(0.0, 0.0102 - pow(minf(0.0, x + 1.02), 2.0))) + 0.02 * maxf(0.0, x + 1.02))
	if i == -1:                         # 離開斜軌，滾過槽邊、落進槽底
		var x := lerpf(a.x, b.x, w)
		return Vector2(x, lerpf(a.y, 0.690, _way(0.0, 0.14, -x)))
	return a.lerp(b, w)

func step(dt: float) -> void:
	var was := fire_t
	fire_t += dt
	if was < CYCLE and fire_t >= CYCLE: left -= 1; spent += 1
	var t := minf(fire_t, CYCLE)
	if fire_t >= CYCLE: t = 0.0          # 裝好了：所有東西回到起點，少一發
	var more := left > 1
	var used := SHELLS + 1 - left        # 彈庫已經用掉幾發
	# ---- 砲管、砲閂 ----
	brl.position.z = -KICK * (t / 0.09 if t < 0.09 else 1.0 - _way(0.09, 1.4, t)) * lerpf(1.0, 0.55, clampf(-_arm_pitch() / 0.6, 0.0, 1.0))
	level = 1.0 - _way(1.3, 2.4, t) * (1.0 - _way(17.9, 18.9, t))
	wdg.position.y = -WEDGE * _way(3.2, 3.55, t) * (1.0 - _way(16.75, 17.15, t))
	# ---- 裝彈槽升降、側翻 ----
	var up := _way(2.4, 3.15, t) - _way(4.3, 4.95, t) + _way(8.05, 8.75, t) - _way(12.3, 12.95, t) + _way(13.9, 14.5, t) - _way(17.15, 17.8, t)
	frm.position.y = BORE - DROP * (1.0 - up)
	var tip := _way(4.95, 5.4, t) * (1.0 - _way(6.0, 6.4, t))
	var turn := Basis(Vector3.BACK, -deg_to_rad(30.0) * tip)
	try_.transform = Transform3D(turn, Vector3(0, -0.16, 0) - turn * Vector3(0, -0.16, 0))
	# ---- 推彈鏈 ----
	var z := REST
	if t >= 8.8 and t < 12.3: z = lerpf(REST, SHELL_IN, _way(8.85, 10.9, t) - _way(11.1, 12.25, t))
	elif t >= 14.5 and t < 17.0: z = lerpf(REST, CASE_IN, _way(14.55, 16.0, t) - _way(16.1, 17.0, t))
	ram.position = Vector3(0, 0, z - 0.006)
	for i in LINKS:
		var back := z - 0.05 - PITCH * (i + 0.5)
		links[i].visible = back > DRUM.y - 0.50      # 再後面的捲在圓筒裡層，看不到
		links[i].transform = _link(back)
	# ---- 藥筒：退殼、滾進空架；新的一個滾進槽裡、推進砲膛 ----
	var pos := Vector3(0, BORE, CASE_IN)
	var spin := 0.0
	shot.visible = true
	plug.visible = false
	if t < 3.5:
		pos = Vector3(0, BORE, CASE_IN + brl.position.z)
		shot.visible = t > 3.2                # 砲閂關著的時候看不到砲膛裡面
	elif t < 4.95:
		pos.z = lerpf(CASE_IN, CASE_OUT, 1.0 - pow(1.0 - clampf((t - 3.5) / 0.6, 0.0, 1.0), 2.0))
		pos.y = BORE if t < 4.3 else frm.position.y
		pos.y -= 0.005 * _way(3.6, 4.0, t)
	elif t < 6.7:
		var p := Vector2(0, BORE - DROP - 0.16)                  # 先跟著槽一起側過去，再自己滾
		var q := turn * Vector3(0, 0.155, 0)
		p += Vector2(q.x, q.y)
		if t > 5.35: p = _dump(clampf((t - 5.35) / 1.3, 0.0, 1.0), mini(spent, 4))
		pos = Vector3(p.x, p.y, CASE_OUT)
		spin = -p.x / 0.095
	elif t < 13.0: shot.visible = false
	else:
		plug.visible = true
		var q := _queue(-_way(13.0, 13.75, t))
		pos = Vector3(q.x, q.y + (up * DROP if t > 13.8 else 0.0), CASE_OUT)
		spin = -q.x / 0.095
		if t > 14.5:
			pos.z = maxf(CASE_OUT, z)
			pos.y = lerpf(BORE - 0.005, BORE, _way(-1.5, -1.3, pos.z))
	if t > 17.15 or not more and t >= 13.0: shot.visible = false
	shot.position = pos
	shot.rotation.z = spin
	for i in empties.size():
		empties[i].visible = i < spent or (i == spent and t >= 6.7)
		var e := _dump(1.0, i)
		empties[i].position = Vector3(e.x, e.y, CASE_OUT)
		empties[i].rotation.z = -e.x / 0.095
	for i in RACK:
		var k := float(i - used)
		if t >= 13.0: k -= _way(13.05 + 0.10 * i, 13.7 + 0.10 * i, t)
		cases[i].visible = i >= used and not (i == used and t >= 13.0)
		var q := _queue(maxf(k, 0.0))
		cases[i].position = Vector3(q.x, q.y, CASE_OUT)
		cases[i].rotation.z = -q.x / 0.095
	gate.position.y = 0.600 - 0.10 * _way(12.9, 13.05, t) * (1.0 - _way(13.45, 13.6, t))
	# ---- 彈頭 ----
	for i in SHELLS:
		shells[i].visible = i > used or (i == used and t < 0.6)
		shells[i].position = _bin(i)
		shells[i].rotation.x = -PI / 2
	_crane(t, used, more)
	load_.visible = more and t >= 0.6 and t < 15.9        # 推到底以後藏在砲膛裡，藥筒跟進去就不用畫
	if t >= 7.35:
		load_.position = Vector3(0, frm.position.y if t < 8.9 else BORE, maxf(SHELL_OUT, z if t < 10.9 else SHELL_IN))
		load_.rotation = Vector3.ZERO

func _arm_pitch() -> float:
	return (gun.get_parent() as Node3D).rotation.x

## 空藥筒從槽裡滾到空架第 n 格，w＝0～1
static func _dump(w: float, n: int) -> Vector2:
	var x1 := 1.06 - 0.204 * n
	var p: Array[Vector2] = [Vector2(0.0775, 0.6242), Vector2(0.207, 0.594), Vector2(0.24, 0.579), Vector2(x1, 0.579 - (x1 - 0.24) * 0.064)]
	var s := p[0].distance_to(p[1]) + p[1].distance_to(p[2])
	var all := s + p[2].distance_to(p[3])
	var d := all * (w * w * (1.6 - 0.6 * w))           # 越滾越快，撞到前一個停住
	for i in 3:
		var l := p[i].distance_to(p[i + 1])
		if d <= l or i == 2: return p[i].lerp(p[i + 1], minf(1.0, d / l))
		d -= l
	return p[3]

## 推彈鏈的一節：z 還在圓筒前面就是直的，過了圓筒頂就一圈一圈捲進去
static func _link(z: float) -> Transform3D:
	if z >= DRUM.y: return Transform3D(Basis.IDENTITY, Vector3(0, 0, z))
	var s := DRUM.y - z
	var rad := 0.095
	var a := 0.0
	while s > 0.0:
		var d := minf(s, 0.01)
		rad = 0.095 - 0.029 * a / TAU
		a += d / rad
		s -= d
	return Transform3D(Basis(Vector3.RIGHT, -a), Vector3(0, DRUM.x + rad * cos(a), DRUM.y - rad * sin(a)))

## ---- 吊臂 ----
func _crane(t: float, used: int, more: bool) -> void:
	var home := _bin(mini(used, SHELLS - 1)) + Vector3(0, CLASP, 0)
	var next := _bin(mini(used + 1, SHELLS - 1)) + Vector3(0, CLASP, 0)
	var place := Vector3(0, BORE - DROP, SHELL_OUT + CLASP)
	var closed := 0.0
	var tilt := 0.0
	var wide := _way(7.0, 7.3, t) * (1.0 - _way(8.2, 8.8, t)) if more else 0.0      # 橫放的時候夾爪要張得比彈體寬才提得起來
	var a := _polar(home)
	var b := _polar(place)
	b.x -= TAU                            # 從車尾那一側繞過去，不從砲管上面過
	var c := _polar(next)
	var at := Vector3(a.x, a.y, home.y)
	if more:
		closed = _way(0.15, 0.5, t) * (1.0 - _way(7.0, 7.3, t))
		tilt = _way(4.5, 5.7, t) * (1.0 - _way(8.2, 9.2, t))
		if t < 2.3: at.z = lerpf(home.y, LIFT, _way(0.7, 2.2, t))
		elif t < 5.8:
			var w := _way(2.25, 4.6, t)
			at = Vector3(lerpf(a.x, b.x, w), lerpf(a.y, b.y, w), LIFT)
		elif t < 8.2: at = Vector3(b.x, b.y, lerpf(LIFT, place.y, _way(5.75, 6.95, t) - _way(7.35, 8.15, t)))
		elif t < 10.7:
			var w := _way(8.15, 10.5, t)
			at = Vector3(lerpf(b.x, c.x, w), lerpf(b.y, c.y, w), LIFT)
		else: at = Vector3(c.x, c.y, lerpf(LIFT, next.y, _way(10.7, 12.0, t)))
	var p := Vector3(POST.x + sin(at.x) * at.y, at.z, POST.y + cos(at.x) * at.y)
	col.position = Vector3(POST.x, p.y + HANG, POST.y)
	var l := at.y
	var a1 := at.x - acos(clampf((UPPER * UPPER + l * l - FORE * FORE) / (2.0 * UPPER * l), -1.0, 1.0))
	var e := Vector2(sin(a1), cos(a1)) * UPPER
	var f := Vector2(sin(at.x), cos(at.x)) * l - e
	var a2 := atan2(f.x, f.y)
	am1.rotation.y = a1
	am2.rotation.y = a2 - a1
	hed.rotation.y = -a2
	for i in 2:
		arms[i].position.x = (0.016 * (1.0 - closed) + 0.024 * wide) * (1.0 if i == 0 else -1.0)
		pads[i].rotation.x = (-PI / 2 + PI / 2 * tilt) * (1.0 if i == 0 else -1.0)
	if t < 7.35:
		load_.basis = Basis(Vector3.RIGHT, -PI / 2 + PI / 2 * tilt)
		load_.position = p - load_.basis.z * CLASP

static func _polar(p: Vector3) -> Vector2:
	var d := Vector2(p.x, p.z) - POST
	return Vector2(atan2(d.x, d.y), d.length())
