class_name T025Loader
extends RefCounted
## 玩家座機 T-025 主砲的兩段式自動供彈動畫控制器（比照 Dreizack 的 triple_gun.gd）：
##   ・小循環（彈夾內連射）：後座復進 → 開閂退殼 → 轉運／揚彈／擺臂 → 托盤 → 推彈入膛 → 閉鎖
##   ・大循環（彈夾打空）：鎖射 → 砲管回平對準肩部 → 車尾主彈藥艙過渡橋 p_feed_bridge 伸出補滿 → 收橋解鎖

var kind := ""                   # c17p | c85z | c75p
var pfx := ""                    # 17p | 85z | 75p
var holder: Node3D
var bridge: Node3D
var brl: Node3D
var blk: Node3D
var trn: Node3D
var tray: Node3D
var ram: Node3D
var rnd: Node3D
var cas: Node3D

var gate: Node3D                 # 彈倉側面的補彈門
var door: Node3D                 # 底下的拋殼門
var seen: Array = []             # 觀察孔裡看得到的彈底，照打掉的順序

var clip_max := 4
var clip := 4
var clip_cd := 6.0
var feed := 1.0                  # 這次要補的佔整夾幾成
var refill_t := -1.0             # >= 0 表示正在進行大循環補彈
var small_t := -1.0              # >= 0 表示正在播放小循環動作
var small_dur := 1.8
var cased := true                # 這一發的空彈殼退出來了沒
var slide: GunSlide

const BRIDGE := Vector2(0.2, -0.06)      # 過渡橋收著、伸出時的位置：收著要離開彈夾，砲管才能自由俯仰
const SEALED := ["c17p"]         # 砲彈全部包在裝甲裡的砲（T-048 重做，主人 2027-01-02）：看得到的只有觀察孔裡的彈底、補彈門、拋殼門
const BRIDGE_SEALED := Vector2(0.126, 0.0)
const FEED_A := 0.34             # 橋伸到位，開始推砲彈
const FEED_B := 0.70             # 推完，開始收橋
const CRANK := Vector3(-1.755, 0.06, -0.66)         # 17 磅砲後膛手搖臂的軸
const DOOR_HINGE := Vector3(-1.44, -0.252, -1.28)   # 17 磅砲拋殼門的鉸鏈
const CASE_OUT := 0.44           # 小循環走到幾成，空彈殼離開砲尾

## 過渡橋收著、伸出時的位置
static func bridge_travel(k: String) -> Vector2:
	return BRIDGE_SEALED if SEALED.has(k) else BRIDGE

static func fit(unit: Unit) -> T025Loader:
	var h := unit.get_node_or_null(str(unit.data.arm) + "/T025Gun") as Node3D
	if h == null:
		return null
	var k := str(h.get_meta("t025_kind", ""))
	if not Arsenal.T025.has(k):
		return null
	var l := T025Loader.new()
	l.kind = k
	l.pfx = k.substr(1) # 17p / 85z / 75p
	l.holder = h
	var tur := unit.get_node_or_null(unit.data.tur) as Node3D
	if tur:
		l.bridge = tur.get_node_or_null("T025MainMag/p_feed_bridge") as Node3D
	l.brl = h.get_node_or_null("p_b" + l.pfx) as Node3D
	l.blk = h.get_node_or_null("p_%s_blk" % l.pfx) as Node3D
	var trn_name := "p_%s_hst" % l.pfx if l.pfx == "85z" else "p_%s_arm" % l.pfx
	l.trn = h.get_node_or_null(trn_name) as Node3D
	l.tray = h.get_node_or_null("p_%s_tray" % l.pfx) as Node3D
	l.ram = h.get_node_or_null("p_%s_ram" % l.pfx) as Node3D
	l.rnd = h.get_node_or_null("p_%s_rnd" % l.pfx) as Node3D
	l.cas = h.get_node_or_null("p_%s_cas" % l.pfx) as Node3D
	l.gate = h.get_node_or_null("p_%s_gate" % l.pfx) as Node3D
	l.door = h.get_node_or_null("p_%s_door" % l.pfx) as Node3D
	for i in int(Arsenal.T025[k].clip):
		var r := h.get_node_or_null("p_%s_r%d" % [l.pfx, i + 1]) as Node3D
		if r:
			l.seen.append(r)
	var spec: Dictionary = Arsenal.T025[k]
	l.clip_max = int(spec.clip)
	l.clip = l.clip_max
	l.clip_cd = float(spec.clip_cd)
	l.small_dur = float(spec.cd)
	l.slide = unit.slide
	if l.cas:
		l.cas.visible = false
	if l.rnd:
		l.rnd.visible = false
	return l

func is_refilling() -> bool:
	return refill_t >= 0.0

## 彈夾還缺幾發（備彈不夠就只算補得到的）
func lacking(reserve_left: int) -> int:
	return maxi(0, mini(clip_max, reserve_left) - clip)

## 補彈要幾秒：裝填改裝、天賦、手臂受損讓每發變快變慢多少，這裡就跟著變多少。
## 回平、伸橋、收橋的時間固定；中間推砲彈那一段（FEED_A～FEED_B）照要補幾發算，所以補得越少越快
func refill_time() -> float:
	return _full_time() * (1.0 - (FEED_B - FEED_A) * (1.0 - feed))

func _full_time() -> float:
	return clip_cd * small_dur / float(Arsenal.T025[kind].cd)

## 動作走到哪（0～1，照補滿整夾的動作表）：推砲彈那一段照比例縮短
func _stage() -> float:
	var full := _full_time()
	var a := full * FEED_A
	var b := full * (FEED_B - FEED_A) * feed
	if refill_t < a:
		return refill_t / full
	if refill_t < a + b:
		return FEED_A + (refill_t - a) / b * (FEED_B - FEED_A)
	return FEED_B + (refill_t - a - b) / full

func refill_left() -> float:
	return maxf(0.0, refill_time() - refill_t) if refill_t >= 0.0 else 0.0

## 打出一發：cd＝這一發的裝填秒數
func on_fire(reserve_left: int, cd: float) -> void:
	small_dur = cd
	clip = maxi(0, clip - 1)
	small_t = 0.0
	cased = false
	if clip <= 0:
		start_refill(reserve_left)

func start_refill(reserve_left: int) -> void:
	if refill_t < 0.0 and lacking(reserve_left) > 0:
		refill_t = 0.0
		feed = float(lacking(reserve_left)) / clip_max

## 每幀推進。回傳 true＝這一幀空彈殼剛退出來（掉到地上的那一顆由 player_control.gd 拋）
func step(dt: float, reserve_left: int) -> bool:
	# 1. 大循環：打空鎖射、回平、伸出肩部過渡橋補滿彈夾、收橋
	var u := 0.0
	if refill_t >= 0.0:
		refill_t += dt
		u = _stage()
		if u >= 1.0:
			refill_t = -1.0
			clip = mini(clip_max, reserve_left)
			u = 0.0
	if slide:                        # 只有右邊的砲回平，左手的武器照樣瞄準
		slide.level[-1] = smoothstep(0.0, 0.16, u) - smoothstep(0.88, 1.0, u)
	if is_instance_valid(bridge):
		var way := bridge_travel(kind)
		bridge.position.x = lerpf(way.x, way.y, smoothstep(0.18, 0.34, u) - smoothstep(0.70, 0.86, u))
	if is_instance_valid(gate):      # 補彈門往上滑開，讓送彈橋接上來
		gate.position.y = 0.27 * (smoothstep(0.12, 0.20, u) - smoothstep(0.84, 0.92, u))
	_show_rounds(u)

	# 2. 小循環：開閂退殼 → 轉運補彈 → 推彈入膛 → 閉鎖
	if small_t < 0.0:
		return false
	small_t += dt
	var p := small_t / small_dur
	if p >= 1.0:
		small_t = -1.0
		_reset_small()
		return false
	_pose_small(p)
	if clip <= 0 and is_instance_valid(rnd):      # 彈夾空了：沒有下一發可以裝
		rnd.visible = false
	var out := p >= CASE_OUT and not cased
	cased = cased or out
	return out

## 觀察孔裡亮幾顆：打一發少一顆，補彈時一顆一顆補回來
func _show_rounds(u: float) -> void:
	var n := clip
	if refill_t >= 0.0:
		n += floori(clampf((u - FEED_A) / (FEED_B - FEED_A), 0.0, 1.0) * feed * clip_max + 0.01)
	for i in seen.size():
		if is_instance_valid(seen[i]):
			seen[i].visible = i >= seen.size() - n

func _reset_small() -> void:
	for n: Node3D in [brl, blk, door, trn, tray, ram, rnd]:
		if is_instance_valid(n):
			n.position = Vector3.ZERO
			n.rotation = Vector3.ZERO
	if is_instance_valid(rnd):
		rnd.visible = false
	if is_instance_valid(cas):
		cas.visible = false

static func _s(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)

func _place_around(node: Node3D, orig: Vector3, target: Vector3, rot: Vector3) -> void:
	node.rotation = rot
	node.position = target - Basis.from_euler(rot) * orig

## 零件繞自己的轉軸轉（模型都畫在砲的座標上）
func _turn_at(node: Node3D, pivot: Vector3, rot: Vector3) -> void:
	_place_around(node, pivot, pivot, rot)

func _pose_small(p: float) -> void:
	# p: 0.0 ~ 1.0
	var recoil := p / 0.06 if p < 0.06 else maxf(0.0, 1.0 - _s(0.06, 0.30, p))
	var open := _s(0.14, 0.24, p) - _s(0.76, 0.88, p)
	var ej := (p - 0.18) / 0.26
	var tray_out := _s(0.38, 0.48, p) - _s(0.84, 0.94, p)
	var ram_out := _s(0.50, 0.66, p) - _s(0.68, 0.78, p)

	if is_instance_valid(brl):
		brl.position = Vector3(0, 0, -0.28 * recoil)
	if is_instance_valid(tray):
		tray.position = Vector3(0, 0, 0.16 * tray_out)
	if is_instance_valid(ram):
		ram.position = Vector3(0, 0, 0.48 * ram_out)

	if pfx == "17p":
		if is_instance_valid(blk):
			_turn_at(blk, CRANK, Vector3(1.1 * open, 0, 0))
		if is_instance_valid(door):
			_turn_at(door, DOOR_HINGE, Vector3(1.25 * (_s(0.10, 0.18, p) - _s(0.50, 0.64, p)), 0, 0))
		if is_instance_valid(cas):
			cas.visible = ej > 0.0 and ej < 1.0
			if cas.visible:
				cas.position = Vector3(0, -0.95 * ej * ej, 0)      # 在彈倉裡往後退出砲膛，從拋殼門掉下去
	elif pfx == "85z":
		if is_instance_valid(blk):
			blk.position = Vector3(0, -0.18 * open, 0)
		if is_instance_valid(trn):
			var lift := _s(0.26, 0.42, p) - _s(0.54, 0.68, p)
			trn.position = Vector3(0, 0.12 * lift, 0)
		if is_instance_valid(cas):
			cas.visible = ej > 0.0 and ej < 1.0
			if cas.visible:
				cas.position = Vector3(0, lerpf(0.0, -0.46, ej), lerpf(0.0, -0.82, ej))
				cas.rotation = Vector3(-0.32, 0, 0)
		if is_instance_valid(rnd):
			rnd.visible = p >= 0.26 and p < 0.66
			if rnd.visible:
				if p < 0.42:
					var k := _s(0.26, 0.42, p)
					rnd.position = Vector3(-0.40, lerpf(-0.24, 0.0, k), lerpf(0.26, 0.18, k))
				elif p < 0.50:
					var k := _s(0.42, 0.48, p)
					rnd.position = Vector3(lerpf(-0.40, 0.0, k), 0.0, lerpf(0.18, 0.0, k))
				else:
					rnd.position = Vector3(0, 0, 0.48 * _s(0.50, 0.66, p))
	else:
		if is_instance_valid(blk):
			blk.position = Vector3(0, -0.17 * open, 0)
		if is_instance_valid(trn):
			var ad := _s(0.26, 0.46, p) - _s(0.52, 0.66, p)
			trn.position = Vector3(0, -0.14 * ad, 0.05 * ad)
		if is_instance_valid(cas):
			cas.visible = ej > 0.0 and ej < 1.3
			if cas.visible:
				var q := clampf(ej / 0.7, 0.0, 1.0)
				cas.position = Vector3(0, lerpf(0.0, -0.36, q * q), lerpf(0.0, -0.20, q))
				cas.rotation = Vector3(lerpf(0.0, -0.14, q), 0, 0)
		if is_instance_valid(rnd):
			rnd.visible = p >= 0.26 and p < 0.66
			if rnd.visible:
				var orig := Vector3(-1.42, 0.04, -0.96)
				var up_pos := Vector3(-1.42 + 0.14, 0.36, -1.14)
				if p < 0.48:
					var k := _s(0.26, 0.46, p)
					_place_around(rnd, orig, up_pos.lerp(orig, k), Vector3(lerpf(-1.5708, 0.0, k), 0, 0))
				else:
					rnd.rotation = Vector3.ZERO
					rnd.position = Vector3(0, 0, 0.48 * _s(0.50, 0.66, p))
