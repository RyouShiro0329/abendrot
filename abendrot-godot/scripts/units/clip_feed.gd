class_name ClipFeed
extends T025Loader
## 座機史實主砲的整套裝填機構（T-048，主人 2027-01-02：「我是想要像敵人兩足三聯發那台一樣擁有整套完整的裝填系統」）。
## 每一發砲彈都真的有位置：砲膛、轉輪的哪一格、托盤上、供彈槽裡；模型與排法在 abendrot-game/cannon_17p.py、cannon_kit.py 檔頭。
##   ・打一發：後座復進 → 開閂、空彈殼退出掉進排殼口 → 轉輪轉一格 → 托盤上去接彈、擺到砲膛後面 → 推彈鏈推進去 → 閉鎖
##   ・補彈：砲管回平、送彈橋伸出來 → 彈鼓轉一格 → 升降叉抬一發 → 推彈鏈直直推進轉輪，一發一發重複
## 補彈要多久由機構決定（TIME）：前置＋每發一趟＋收尾，缺幾發就跑幾趟。整夾的秒數和 Arsenal.T025 的 clip_cd 同一個數字。

## 各門砲的機構快慢（秒，以標準裝填速度算）：lead 回平與彈鼓就位、each 每多補一發、pass 一發從彈鼓走到轉輪、tail 送彈橋收回與砲管抬回去
const TIME := {"c17p": {"lead": 0.95, "each": 1.05, "pass": 1.05, "tail": 0.65}}
const LOAD := 1.12               # 托盤接彈到收回來（秒）
# 以下的位置和 cannon_17p.py、cannon_kit.py 是同一組數字
const AXIS := Vector2(-1.42, 0.04)              # 砲軸
const WHEEL := Vector2(-1.42, 0.36)             # 轉輪的軸心
const SEAT := 0.11                              # 砲彈離轉輪軸心多遠
const TRAY := Vector2(-1.62, 0.145)             # 托盤的轉軸
const TRAY_REST := -0.28                        # 托盤平常停的角度：讓開轉輪，也讓開退出來的彈殼
const TRAY_DOWN := -0.967                       # 擺到砲膛後面
const BACK_Z := -1.32                           # 彈底在轉輪、托盤上的前後位置
const PUSH := 0.88                              # 推彈鏈把彈推多遠
const HEAD := -1.345                            # 推頭收著時的前緣
const LINKS := 9
const PITCH := 0.096                            # 一節鏈條多長
const SPROCKET := Vector3(-1.42, 0.165, -1.47)
const SPROCKET_R := 0.105
const KICK := 0.26
const OPEN := 0.17
const DRUM := Vector2(-1.2848, 0.5330)          # 以下在砲塔座標：彈鼓中心、送彈線
const LINE := Vector2(-1.43, 0.98)
const DRUM_R := 0.345
const DRUM_SLOTS := 10
const FORK_IN := 0.066                          # 升降叉平常往圓心縮多少，彈鼓才轉得動
const DRUM_Z := -2.32
const CELL_Z := -1.22
const BRIDGE_BACK := -0.30                      # 送彈橋收著時往後多少
const FEED_LINKS := 13

var rotor: Node3D
var cells: Array = []            # 轉輪四格的砲彈
var full := [true, true, true, false]
var turn := 0                    # 轉輪轉了幾格（逆時針為正）；第 i 格現在在 (i + turn) 的位置：0 靠車體、1 上、2 外側、3 下
var turned := 0.0
var chambered := true            # 砲膛裡有彈
var on_tray: Node3D              # 托盤上（和正在推進去）的那一發
var wheel: Node3D
var head: Node3D
var links: Array = []
var drum: Node3D
var lift: Node3D
var span: Node3D                 # 送彈橋
var feed_wheel: Node3D
var feed_head: Node3D
var feed_links: Array = []
var moving: Node3D               # 從彈鼓到轉輪，正在路上的那一發

var fire_t := 99.0               # 擊發後幾秒（已換算成標準速度）
var load_t := -1.0               # 托盤這一趟走到幾秒
var _waiting := false            # 等轉輪把彈轉到最底下
var _taken := false              # 托盤接到彈了沒
var opened := 0.0                # 閂體開了幾成
var open_to := 0.0
var need := 0                    # 這次要補幾發
var filled := 0                  # 補了幾發
var turned_for := -1             # 這一發的空格轉好了沒
var dry := false                 # 這次補彈從全空開始：第一發直接送進砲膛

static func make(unit: Unit, h: Node3D, k: String) -> ClipFeed:
	var l := ClipFeed.new()
	l.kind = k
	l.pfx = k.substr(1)
	l.holder = h
	var mag := unit.get_node(unit.data.tur).get_node("T025MainMag") as Node3D
	l.drum = mag.get_node("p_bay_drm")
	l.lift = mag.get_node("p_bay_lft")
	l.span = mag.get_node("p_bay_brg")
	l.feed_wheel = mag.get_node("FeedWheel")
	l.feed_head = mag.get_node("FeedHead")
	for i in FEED_LINKS:
		l.feed_links.append(mag.get_node("Feed%d" % i))
	l.moving = mag.get_node("Moving")
	l.brl = h.get_node("p_b" + l.pfx)
	l.blk = h.get_node("p_%s_blk" % l.pfx)
	l.tray = h.get_node("p_%s_tray" % l.pfx)
	l.cas = h.get_node("p_%s_cas" % l.pfx)
	l.rotor = h.get_node("p_%s_rot" % l.pfx)
	l.wheel = h.get_node("p_%s_whl" % l.pfx)
	l.head = h.get_node("p_%s_hed" % l.pfx)
	l.on_tray = h.get_node("OnTray")
	for i in 4:
		l.cells.append(l.rotor.get_node("Cells/Cell%d" % i))
	for i in LINKS:
		l.links.append(h.get_node("Link%d" % i))
	var spec: Dictionary = Arsenal.T025[k]
	l.clip_max = int(spec.clip)
	l.clip = l.clip_max
	l.clip_cd = float(spec.clip_cd)
	l.small_dur = float(spec.cd)
	l.slide = unit.slide
	l._sync()
	l._pose(0.0)
	return l

## 組裝：把這門砲的零件掛上去（player_builder.gd 呼叫）。回傳砲身兩塊主模型以外不用管的東西都掛好了
static func mount(mag: Node3D, gun: Node3D, pfx: String, piece: Callable) -> void:
	var rnd := "p_%s_rnd" % pfx
	piece.call(mag, "p_bay", "hull")
	(piece.call(mag, "p_bay_drm", "hull") as Node3D).position = Vector3(DRUM.x, DRUM.y, 0)
	piece.call(mag, "p_bay_lft", "hull")
	(piece.call(mag, "p_bay_brg", "hull") as Node3D).position.z = BRIDGE_BACK
	var feed := piece.call(mag, "p_%s_whl" % pfx, "hull") as Node3D
	feed.name = "FeedWheel"
	feed.position = Vector3(LINE.x, LINE.y + 0.125, DRUM_Z - 0.17)
	(piece.call(mag, "p_%s_hed" % pfx, "hull") as Node3D).name = "FeedHead"
	var loose := func(to: Node3D, res: String, name: String) -> void:
		var n := piece.call(to, res, "") as Node3D
		n.name = name
		n.visible = false
	loose.call(mag, rnd, "Moving")
	for i in FEED_LINKS:
		loose.call(mag, "p_%s_lnk" % pfx, "Feed%d" % i)
	for n: String in ["p_c%s", "p_b%s", "p_%s_blk"]:
		piece.call(gun, n % pfx, "cannon")
	var wheel := piece.call(gun, "p_%s_rot" % pfx, "cannon") as Node3D
	wheel.position = Vector3(WHEEL.x, WHEEL.y, 0)
	var held := Node3D.new()                             # 轉輪上的砲彈跟著轉
	held.name = "Cells"
	wheel.add_child(held)
	for i in 4:
		var c := piece.call(held, rnd, "cannon") as Node3D
		c.name = "Cell%d" % i
		c.position = Vector3(cos(i * PI / 2) * SEAT, sin(i * PI / 2) * SEAT, BACK_Z)
		c.visible = i != 3                               # 最底下那一發在砲膛裡
	(piece.call(gun, "p_%s_tray" % pfx, "cannon") as Node3D).position = Vector3(TRAY.x, TRAY.y, 0)
	(piece.call(gun, "p_%s_whl" % pfx, "cannon") as Node3D).position = SPROCKET
	piece.call(gun, "p_%s_hed" % pfx, "cannon")
	loose.call(gun, rnd, "OnTray")
	loose.call(gun, "p_%s_cas" % pfx, "p_%s_cas" % pfx)
	for i in LINKS:
		loose.call(gun, "p_%s_lnk" % pfx, "Link%d" % i)

## 裝填改裝、天賦、手臂受損讓每發變快變慢多少，整套機構就跟著快慢多少
func _pace() -> float:
	return small_dur / float(Arsenal.T025[kind].cd)

static func seconds_for(k: String, rounds: int) -> float:
	var t: Dictionary = TIME[k]
	return t.lead + t.each * maxi(0, rounds - 1) + t.pass + t.tail

func reach() -> float:
	return 1.0 - span.position.z / BRIDGE_BACK

func refill_time() -> float:
	var t := seconds_for(kind, need)
	if dry and need == 1:                # 最後一發：還要等它進砲膛
		t += LOAD - float(TIME[kind].tail) + 0.4
	return t * _pace()

func on_fire(reserve_left: int, cd: float) -> void:
	small_dur = cd
	_sync()
	clip = maxi(0, clip - 1)
	chambered = false
	load_t = -1.0
	_waiting = false
	on_tray.visible = false
	fire_t = 0.0
	cased = false
	if clip <= 0:
		start_refill(reserve_left)

func start_refill(reserve_left: int) -> void:
	if refill_t >= 0.0 or lacking(reserve_left) <= 0:
		return
	_sync()
	refill_t = 0.0
	need = lacking(reserve_left)
	filled = 0
	turned_for = -1
	dry = clip <= 0

## 帳面上的發數被改掉（補給、換場、測試）時，轉輪裡的砲彈重新擺成那個樣子
func _sync() -> void:
	var has := full.count(true) + int(chambered or on_tray.visible)
	if has == clip or refill_t >= 0.0:
		return
	load_t = -1.0
	_waiting = false
	on_tray.visible = false
	chambered = clip > 0
	open_to = 0.0
	turn = -(clip_max - maxi(clip, 1))
	turned = turn
	for i in 4:
		full[i] = posmod(i + turn, 4) < clip - 1

func _cell(place: int) -> int:
	return posmod(place - turn, 4)

func step(dt: float, reserve_left: int) -> bool:
	var d := dt / _pace()
	_sync()
	if refill_t >= 0.0:
		refill_t += dt
		if refill_t >= refill_time():
			refill_t = -1.0
			clip = mini(clip_max, reserve_left)
	fire_t += d
	# 砲閂：復進到底才開；有彈要裝就開著等，裝好才關
	if fire_t > 0.42 and not chambered and load_t < 0.0 and not _waiting:
		open_to = 1.0
		if full.has(true) and refill_t < 0.0:
			turn -= 1                     # 靠車體那一格轉到最底下
			load_t = -0.26
			_load_begin()
	if load_t >= 0.0 or _waiting:
		load_t += d
		_waiting = load_t < 0.0
		if load_t >= 0.91:
			open_to = 0.0
		if load_t >= 0.79 and not chambered:
			chambered = true
		if load_t >= LOAD:
			load_t = -1.0
	opened = move_toward(opened, open_to, d / 0.13)
	turned = move_toward(turned, turn, d / 0.26)
	_pose(refill_t / _pace() if refill_t >= 0.0 else -1.0)
	var out := not cased and fire_t >= 0.97
	cased = cased or out
	return out

func _load_begin() -> void:
	_waiting = load_t < 0.0
	_taken = false

static func _way(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)

func _pose(u: float) -> void:
	brl.position.z = -KICK * (fire_t / 0.05 if fire_t < 0.05 else 1.0 - _way(0.05, 0.50, fire_t))
	blk.position = Vector3(0, -OPEN * opened, brl.position.z)
	# 空彈殼：往後退出砲膛，過了砲尾才往下掉進排殼口
	cas.visible = fire_t > 0.55 and fire_t < 0.97
	if cas.visible:
		var fall := maxf(0.0, fire_t - 0.75)
		cas.position = Vector3(AXIS.x, AXIS.y - 9.0 * fall * fall, -0.44 - 0.64 * _way(0.55, 0.79, fire_t))
		cas.rotation.x = -fall * 1.2
	rotor.rotation.z = turned * PI / 2
	_pose_load()
	for i in 4:
		cells[i].visible = full[i]
	_pose_bay(u)
	if slide:
		var t := refill_time() / _pace()
		slide.level[-1] = _way(0.0, 0.7, u) * (1.0 - _way(t - 0.5, t, u)) if u >= 0.0 else 0.0

func _pose_load() -> void:
	var t := load_t if load_t >= 0.0 else (0.0 if _waiting else 99.0)
	var a := TRAY_REST * (1.0 - _way(0.0, 0.14, t))
	if t >= 0.18:
		if not _taken and load_t >= 0.0:         # 托盤托住最底下那一格的砲彈，轉輪的彈簧夾放手
			_taken = true
			full[_cell(3)] = false
			on_tray.visible = true
		a = TRAY_DOWN * _way(0.18, 0.46, t)
	if t >= 0.93:
		a = lerpf(TRAY_DOWN, TRAY_REST, _way(0.93, LOAD, t))
	tray.rotation.z = a
	var push := PUSH * (_way(0.47, 0.79, t) - _way(0.80, 0.93, t))
	head.position = Vector3(AXIS.x, AXIS.y, HEAD + push)
	wheel.rotation.x = -push / SPROCKET_R
	for i in LINKS:
		links[i].position = Vector3(AXIS.x, AXIS.y, head.position.z - 0.035 - PITCH * (i + 1))
		links[i].visible = push > 0.01 and links[i].position.z > SPROCKET.z - 0.02
	if on_tray.visible:
		var at := TRAY + (WHEEL - Vector2(0, SEAT) - TRAY).rotated(a)
		on_tray.position = Vector3(at.x, at.y, maxf(BACK_Z, head.position.z))
		if t >= 0.79:
			on_tray.visible = false

## 車尾那一段。u＝補彈走到幾秒（標準速度），沒在補是 -1
func _pose_bay(u: float) -> void:
	var t: Dictionary = TIME[kind]
	var on := u >= 0.0
	var end: float = t.lead + t.each * (need - 1) + t.pass          # 最後一發放好的時間
	span.position.z = BRIDGE_BACK * (1.0 - _way(0.45, 0.85, u) * (1.0 - _way(end + 0.22, end + 0.50, u))) if on else BRIDGE_BACK
	var i := clampi(floori((u - t.lead + 0.31) / t.each), 0, maxi(0, need - 1))      # 彈鼓、升降叉輪到第幾發
	var w: float = u - t.lead - i * t.each if on else -9.0
	drum.rotation.z = TAU / DRUM_SLOTS * (_way(-0.31, -0.02, w) - 1.0) if w > -0.31 and w < 0.0 else 0.0
	var out := (LINE - DRUM).normalized()
	var rise := lerpf(-FORK_IN, 0.0, _way(0.0, 0.10, w))
	var top := (LINE - DRUM).length() - DRUM_R
	rise += top * _way(0.10, 0.36, w)
	rise = lerpf(rise, -FORK_IN, _way(0.64, 0.74, w)) if w > 0.0 else -FORK_IN
	var fork := DRUM + out * (DRUM_R + rise)
	lift.position = Vector3(fork.x, fork.y, 0)
	# 推彈鏈：推到底之後趁下一發還沒抬上來，先收回去
	var push := (CELL_Z - DRUM_Z) * _way(0.38, 1.02, w)
	var w2: float = u - t.lead - (i - 1) * t.each if on and i > 0 else -9.0
	if w2 < 1.24 and w2 > 1.02:
		push = maxf(push, (CELL_Z - DRUM_Z) * (1.0 - _way(1.04, 1.18, w2)))
	elif w > 1.02:
		push *= 1.0 - _way(1.04, 1.18, w)
	feed_head.position = Vector3(LINE.x, LINE.y, DRUM_Z - 0.005 + push)
	feed_wheel.rotation.x = -push / SPROCKET_R
	for k in FEED_LINKS:
		feed_links[k].position = Vector3(LINE.x, LINE.y, feed_head.position.z - 0.035 - PITCH * (k + 1))
		feed_links[k].visible = push > 0.01 and feed_links[k].position.z > DRUM_Z - 0.19
	var v: float = u - t.lead - filled * t.each if on and filled < need else -9.0
	moving.visible = v >= 0.0
	if moving.visible:
		var at := DRUM + out * (DRUM_R + top * _way(0.10, 0.36, v))
		moving.position = Vector3(at.x, at.y, lerpf(DRUM_Z, CELL_Z, _way(0.38, 1.02, v)))
	if v < 0.0:
		return
	if v >= 0.15 and turned_for < filled:                            # 砲彈送到以前，空格先轉到靠車體那一邊
		turned_for = filled
		if full[_cell(0)]:
			turn += 1
	if v >= t.pass:
		full[_cell(0)] = true
		filled += 1
		if dry and filled == 1:                                      # 全空的時候，第一發直接往砲膛送
			turn -= 1
			load_t = -0.26
			_load_begin()
