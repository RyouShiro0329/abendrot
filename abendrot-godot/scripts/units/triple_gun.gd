class_name TripleGun
extends RefCounted
## 兩足三聯砲 Dreizack 的三根砲：一根一根後座、退殼、推彈、補彈。百科示範與戰場用同一份：誰要它開火就呼叫 fire(第幾根)，其餘由 unit.gd 每幀推進。
## 節點從單位資料的 load 來（abendrot-game/models.js 的 dreizack）；機構長什麼樣子、為什麼這樣排在 abendrot-game/walker.py 檔頭。
## 一發的流程（秒，從擊發算起）：
##   0～0.9 後座、復進（曲線和戰艦主砲 units/warship.gd 同一種）→ 開閂、空藥筒掉到排殼帶、往前送出車外 → 托盤送到砲尾 → 推彈鏈把彈推進藥室、收回 → 閉鎖、托盤退回
##   → 吊彈車去供彈槽頂端夾下一發、放到空的托盤上；這時揚彈機把再下一發送上車頂。
## 砲管抬高時砲尾會轉到托盤前下方，推不進去，所以裝填要等砲管放回接近水平（和榴彈砲一樣，見 gun_lay.gd）。
## 供彈尾艙打掉就斷了油與彈：推彈鏈停住，每根砲只剩膛裡那一發。

const KICK := 0.30               # 平射時後座多長（公尺）
const STEEP := 0.215             # 每抬高一弧度，後座縮短多少：抬到六十度只剩 0.075，不然砲尾會撞到砲塔地板（德軍榴彈砲也是仰角越大、後座越短）
const RUNOUT := 0.9              # 後座之後幾秒推回原位
const LEVEL := 0.1               # 砲管抬到幾弧度以內才能裝填
const OPEN := 0.15               # 閂體往下滑多少
const REACH := 0.34              # 托盤往前送多少
const STROKE := 1.02             # 推彈鏈伸出多長
const BASE := -0.05              # 彈停在托盤上時，藥筒底在哪裡（砲塔座標）
const HEAD := -0.14              # 推頭收著時的前端在哪裡
const PICK := Vector3(0.66, 0.84, 0.13)        # 吊彈車在哪裡夾彈（供彈槽頂端）
const QUEUE := -0.80             # 供彈槽裡排第一的那一發，藥筒底在哪裡（walker.py 的 w_feed）
const ADVANCE := 0.4             # 撥彈鏈把它往前送到取彈位要幾秒
const AXIS := 0.40               # 砲軸離座圈多高
const TROLLEY := 1.8             # 吊彈車每秒走幾公尺
const LIFT := 0.365              # 揚彈機的行程
# 裝填的時間點（秒，從開始裝填算起）
const DROP := [0.15, 1.1]        # 空藥筒從砲尾掉出來、送出車外
const SLIDE := [0.45, 0.7]
const RAM := [0.7, 1.1]
const PULL := [1.15, 1.5]
const SHUT := [1.5, 1.65]
const BACK := [1.65, 1.9]
## 散布（弧度）：射控機匣、感測圓頂各自打掉後放大幾倍。圓頂的數字照舊版（.016 → .05），機匣取它的八成
const SPREAD := 0.016
const NO_EYE := 3.0
const NO_BRAIN := 2.5

class Gun:
	var part: Part
	var barrel: Node3D
	var block: Node3D
	var tray: Node3D
	var ram: Node3D
	var round: Node3D
	var case: Node3D
	var since := 99.0            # 擊發後過了幾秒
	var work := -1.0             # 裝填做到第幾秒；負的＝沒有在裝填
	var loaded := true           # 膛裡有彈
	var tray_full := true        # 托盤上有彈

var unit: Unit
var guns: Array[Gun] = []
var _trolley: Node3D
var _rope: Node3D
var _grip: Node3D
var _hoist: Node3D
var _lifted: Node3D              # 彈托上的那一發
var _job := -1                   # 吊彈車正在送哪一根砲的彈
var _clock := 0.0
var _rise := 99.0                # 揚彈機這一趟走了幾秒

## 有這套機構的單位才有，其他的回傳 null
static func fit(u: Unit) -> TripleGun:
	var d: Variant = u.data.get("load")
	if not d is Dictionary:
		return null
	var t := TripleGun.new()
	t.unit = u
	for e: Dictionary in d.guns:
		var g := Gun.new()
		g.part = u.parts.get(str(e.key))
		g.barrel = u.get_node(e.brl)
		g.block = u.get_node(e.blk)
		g.tray = u.get_node(e.tray)
		g.ram = u.get_node(e.ram)
		g.round = u.get_node(e.rnd)
		g.case = u.get_node(e.cas)
		t.guns.append(g)
	t._trolley = u.get_node(d.trl)
	t._rope = u.get_node(d.rop)
	t._grip = u.get_node(d.grp)
	t._hoist = u.get_node(d.hst)
	t._lifted = u.get_node(d.hrn)
	return t

## 供彈尾艙還在，才有彈、有油壓
func fed() -> bool:
	var p: Part = unit.parts.get("feed")
	return unit.alive and p != null and p.alive

func standing(i: int) -> bool:
	return guns[i].part != null and guns[i].part.alive

## 第 i 根現在打不打得出去
func ready(i: int) -> bool:
	return standing(i) and guns[i].loaded

## 第幾根砲的砲口是 muzzle（不是這裡的就是 -1）
func index_of(muzzle: Node3D) -> int:
	for i in guns.size():
		if guns[i].part != null and guns[i].part.alive and is_instance_valid(guns[i].barrel) and guns[i].barrel.is_ancestor_of(muzzle):
			return i
	return -1

## 散布多大（弧度）
func spread() -> float:
	var out := SPREAD
	if unit.parts.has("opt") and not (unit.parts.opt as Part).alive:
		out *= NO_EYE
	if unit.parts.has("fcs") and not (unit.parts.fcs as Part).alive:
		out *= NO_BRAIN
	return out

## 第 i 根擊發：砲身後座，接著自己裝填。火光、聲音、砲彈由呼叫的人處理
func fire(i: int) -> void:
	guns[i].since = 0.0
	guns[i].loaded = false
	guns[i].work = -1.0

## 這個仰角後座多長
static func kick(pitch: float) -> float:
	return clampf(KICK - STEEP * maxf(0.0, pitch), 0.06, KICK)

static func _part_way(t: float, span: Array) -> float:
	return smoothstep(float(span[0]), float(span[1]), t)

func step(dt: float) -> void:
	for i in guns.size():
		_recoil(guns[i], dt)
		_load(guns[i], dt)
	_carry(dt)
	_rise += dt
	if is_instance_valid(_hoist):        # 揚彈托：上去、把彈交給供彈槽、空著下來再接一發
		_hoist.position.y = 0.125 + LIFT * (_part_way(_rise, [0.0, 0.5]) - _part_way(_rise, [0.7, 1.2]))
		_lifted.visible = _rise < 0.65 or _rise > 1.2

func _recoil(g: Gun, dt: float) -> void:
	g.since += dt
	if not standing(guns.find(g)):
		return
	var t := g.since
	g.barrel.position.z = -kick(unit.pitch) * (t / 0.05 if t < 0.05 else maxf(0.0, 1.0 - (t - 0.05) / (RUNOUT - 0.05)))

func _load(g: Gun, dt: float) -> void:
	if g.work < 0.0:
		if g.loaded or not g.tray_full or g.since < RUNOUT or absf(unit.pitch) > LEVEL or not fed() or not standing(guns.find(g)):
			return
		g.work = 0.0
	elif fed():                          # 尾艙打掉就停在原地
		g.work += dt
	else:
		return
	var t := g.work
	var open := _part_way(t, [0.0, 0.15]) - _part_way(t, SHUT)
	if standing(guns.find(g)):
		g.block.position.y = -OPEN * open
	var out := _part_way(t, SLIDE) - _part_way(t, BACK)
	g.tray.position.z = REACH * out
	var push := _part_way(t, RAM) - _part_way(t, PULL)
	g.ram.position.z = REACH * out * minf(1.0, push * 4.0) + (STROKE - REACH) * push if t < RAM[1] else STROKE * push
	if g.tray_full:
		g.round.position.z = maxf(BASE + REACH * out, HEAD + g.ram.position.z)
		if t >= RAM[1]:                  # 整發進了藥室
			g.tray_full = false
			g.loaded = true
			g.round.visible = false
	_eject(g, t)
	if t >= BACK[1]:
		g.work = -1.0

## 空藥筒：被抽筒子拉出來，往下掉到排殼帶，順著帶子從砲管底下送到車頭外面
func _eject(g: Gun, t: float) -> void:
	var k := (t - float(DROP[0])) / (float(DROP[1]) - float(DROP[0]))
	g.case.visible = k > 0.0 and k < 1.0
	if not g.case.visible:
		return
	var x := g.tray.position.x
	if k < 0.3:
		var q := k / 0.3
		g.case.position = Vector3(g.tray.position.x, lerpf(AXIS, 0.10, q * q), lerpf(0.80, 0.60, minf(1.0, q * 2.5)))
		g.case.rotation.x = -0.5 * sin(q * PI)
	else:
		var q := (k - 0.3) / 0.7
		g.case.position = Vector3(x, 0.10 - 1.2 * maxf(0.0, q - 0.72), lerpf(0.60, 1.9, q))
		g.case.rotation.x = maxf(0.0, q - 0.72) * 4.0

## 吊彈車：哪一根的托盤空了就送一發過去，一次一根
func _carry(dt: float) -> void:
	if not fed() and _job < 0:
		return
	if _job < 0:
		for i in guns.size():
			if not guns[i].tray_full and guns[i].work < 0.0:
				_job = i
				_clock = 0.0
				guns[i].round.visible = true
				_rise = -0.4            # 取彈位空了，揚彈機補下一發上來
				break
		if _job < 0:
			return
	if fed():
		_clock += dt
	var g := guns[_job]
	var x := g.tray.position.x
	var go := absf(PICK.x - x) / TROLLEY
	var t := _clock - ADVANCE - 0.15       # 撥彈鏈先把彈送到取彈位，再花 0.15 秒夾住
	var at := PICK
	at.x = lerpf(PICK.x, x, smoothstep(0.0, go, t) - smoothstep(go + 0.55, go * 2.0 + 0.55, t))
	at.y = lerpf(PICK.y, AXIS, smoothstep(go, go + 0.3, t) - smoothstep(go + 0.35, go + 0.55, t))
	_trolley.position.x = at.x
	_grip.position = at
	_rope.position.x = at.x
	_rope.scale.y = maxf(0.02, _rope.position.y - at.y - 0.09)
	if not g.tray_full:
		g.round.position = Vector3(at.x, at.y, lerpf(QUEUE, BASE, _part_way(_clock, [0.0, ADVANCE])))
		if t >= go + 0.3:
			g.tray_full = true
			g.round.position = Vector3(x, AXIS, BASE)
	if t >= go * 2.0 + 0.55:
		_job = -1
