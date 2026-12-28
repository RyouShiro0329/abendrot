class_name ArmoredTrain
extends Node
## 武裝列車巡邏（隨機事件，battle/events.gd 觸發）：車頭拖著 2～4 節砲車與防空車，從路線的一頭開進來沿線巡邏。
## 平時：慢慢加速到巡航速度，到路線盡頭或被東西擋住就停一下，再倒車往回走（火車不能掉頭，車頭在後面推）。
## 交戰：開到射程內停車開火；座機貼近就往遠處退開。打得準不準看車速（train_guns.gd）。
## 離場：到過座機附近之後一段時間沒挨打、火力全毀，或待得太久，就挑一頭走得通的開出去；從地圖邊緣出去的一節一節消失，進終點站的等座機看不到才收掉。
## 被打：車頭毀掉＝整列沒有動力，慢慢滑停；車廂炸毀＝它和後面的脫鉤、煞停在原地（煞車管斷了，後半列會自己煞車），前面的繼續跑；
## 　　　只是武器被打掉的車廂還掛在車上，算喪失戰力。脫鉤留在軌道上的照樣會開火，直到被打掉。
## 位置：每一節各自踩在軌道上（rail_path.gd），整列只有一個「走到哪裡」，所以間距永遠不變。前面有沒有被擋住看 rail_traffic.gd。
## 座機站在軌道上：列車不煞車，鳴笛之後直接撞過去（train_strike.gd）；停著的車廂只擋路（mover.gd 用車廂真正的外框擋）。

const FILES := {"L": "panzerlok", "G": "geschuetzwagen", "F": "flakwagen"}
const CONSISTS := [["G", "F"], ["F", "G", "F"], ["F", "G", "F", "G"]]      # 車頭後面依序掛什麼
const GAP := 0.06                # 兩節車廂的緩衝器之間留多少：模型的緩衝器量得到，幾乎頂在一起
const BOGIE := {"L": 1.9, "G": 2.95, "F": 2.95}    # 轉向架（車頭是最外側的動輪）離車廂中心幾公尺：模型沒有寫（data.bogie）時用的

const CRUISE := 7.0              # 巡航速度（公尺／秒，時速 25 公里；送葬列車是 5）
const SHIFT := 5.0               # 交戰中換位置的速度
const START := 0.6               # 起步、正常煞車、緊急煞車（公尺／秒平方）：一列火車上百噸，都很慢
const BRAKE := 1.0
const EMERGENCY := 2.5
const SPARE := 0.8               # 停車點前面本來就留了一點餘裕：正常煞車會多滑這麼遠以內就不必急煞
const COAST := 0.35              # 沒有動力，靠摩擦慢慢停
const PARTED := 1.2              # 脫鉤的後半列：煞車管斷掉，自動煞車

const RUN := 100.0               # 進場之後前面至少要有這麼長的路可以走，不然不來
const TURN := 24.0               # 巡邏到離地圖邊緣這麼近就往回走
const BUFFER := 6.0              # 終點站有止衝擋，離它這麼遠停下
const LAYOVER := 5.0             # 停多久才倒車
const FIRE_FAR := 85.0           # 交戰：整列中間比這遠就靠過去，近到 FIRE_AT 停下來打（防空車射程 75 公尺，掛在最後面也要打得到）；比 FIRE_NEAR 近就退開，退到 FIRE_BACK
const FIRE_AT := 62.0
const FIRE_NEAR := 38.0
const FIRE_BACK := 58.0
const MEET := 250.0              # 離座機這麼近，才算巡邏到它這裡（地圖很大，開過來就要兩分鐘，還沒碰面不能先走）
const QUIET := 150.0             # 碰面之後這麼久沒挨打就離場
const STAY := 420.0              # 再怎麼打，待這麼久也要離場
const LOOK := 100.0              # 看整列中間周圍多遠的路況：最長的一列半長 25 公尺，加上煞車距離 37 公尺還有餘
const CLOSE := 60.0              # 脫鉤的車廂沿線離這麼近，算是同一段路上的
const WATCH := 0.2               # 每隔幾秒重看一次路況、車廂狀況

class Car:
	var unit: Unit
	var sub := ""
	var behind := 0.0            # 在車頭後面多遠（沿軌道，中心到中心）
	var half := 5.0
	var bogie := 2.9             # 轉向架離車廂中心多遠
	var top := 0.0               # 現在腳下的軌面高度

## 掛在一起的一串車。一開始整列是一串，脫鉤就變成兩串
class Rake:
	var cars: Array[Car] = []
	var at := 0.0                # 車頭（或原本車頭該在的位置）的中心在路線上多遠
	var v := 0.0                 # 沿路線的速度：正的往線尾
	var powered := true
	var slow := 0.0              # 沒有動力時每秒減多少
	var hard: Array = []         # 附近佔住軌道的殘骸與別的列車（RailTraffic.bodies）
	var soft: Array = []         # 附近停在軌道上的車輛

var battle: Node
var combat: Combat
var ai: EnemyAI
var path: RailPath
var squad: Squad
var face := 1.0                  # 車頭朝線尾（1）還是線頭（-1）
var rakes: Array[Rake] = []
var leaving := false
var _dir := 1.0                  # 巡邏方向
var _out := 0.0                  # 離場往哪一頭（0＝兩頭都走不通，留在原地）
var _shift := 0                  # 交戰時：1 靠過去、-1 退開、0 停著打
var _held := 0.0                 # 想走卻走不了，已經停了多久
var _age := 0.0
var _met := false
var _quiet := 0.0
var _hp := 0.0
var _tick := 0.0
var _puff := 0.0

static var _halves := {}         # 車種 → 半長：照模型量，量一次就記著

## 這種車廂的半長。還沒開進來之前也要知道（路線放不放得下），所以做一台出來量完就丟
static func half_of(c: Combat, sub: String) -> float:
	if not _halves.has(sub):
		var u := UnitCatalog.make(FILES[sub])
		c.player.get_parent().add_child(u)
		_halves[sub] = RailTraffic.half(u)
		u.free()
	return _halves[sub]

## 整列多長（公尺）
static func span(c: Combat, consist: Array) -> float:
	var out := 2.0 * half_of(c, "L")
	for k: String in consist:
		out += 2.0 * half_of(c, k) + GAP
	return out

## 現在能不能來一列：能就回傳 {path, tail, open, rank, consist}，沒有合適的路線（太短、被殘骸擋住、端點離座機太近）就回傳空的
static func plan(c: Combat) -> Dictionary:
	var pick := CONSISTS.duplicate()
	pick.shuffle()
	for consist: Array in pick:
		var list := RailTraffic.entries(c, span(c, consist), RUN)
		if not list.is_empty():
			(list[0] as Dictionary)["consist"] = consist
			return list[0]
	return {}

## 照 plan() 的結果把整列擺在路線的那一頭，車頭朝裡面
func start(on: Node, how: Dictionary) -> void:
	battle = on
	combat = on.combat
	ai = on.ai
	path = how.path
	face = -1.0 if how.tail else 1.0
	_dir = face
	name = "ArmoredTrain"
	process_priority = -11           # 先決定車在哪裡，再輪到各車廂瞄準（ai 是 -10），最後才更新姿勢
	squad = ai.new_squad("武裝列車")
	combat.killed.connect(_on_killed)
	var rake := Rake.new()
	rakes.append(rake)
	var back := 0.0
	for k: String in ["L"] + (how.consist as Array):
		var car := Car.new()
		car.sub = k
		car.unit = battle.spawn(FILES[k], 0.0, 0.0, 0.0)
		car.half = RailTraffic.half(car.unit)
		car.bogie = float(car.unit.data.get("bogie", BOGIE[k]))
		if not rake.cars.is_empty():
			back += rake.cars[-1].half + GAP + car.half
		car.behind = back
		rake.cars.append(car)
		car.unit.lean_rate = 0.0     # 車輪在鐵軌上，加速時車身不會前傾
		car.unit.floor_at = func(_x: float, _z: float) -> float: return car.top
		TrainGuns.fit(car.unit)
	# 車尾貼著路線的端點，整列都在路線上。通到地圖外面的那一頭：它是一路開過來的；從終點站出來的是起步
	rake.at = (path.length if how.tail else 0.0) + face * (back + rake.cars[-1].half + 1.0)
	rake.v = CRUISE * face if RailTraffic.leaves_map(path, how.tail) else 0.0
	_seat(rake, 0.0)
	for car in rake.cars:
		var u := car.unit
		u.place(u.pos.x, u.pos.z, u.yaw)
		combat.units.append(u)
		ai.join(u, squad)
	battle.add_child(self)

## 車頭還活著、還在場上
func active() -> bool:
	return rakes.any(func(r: Rake) -> bool: return r.powered)

func _process(dt: float) -> void:
	_age += dt
	_tick -= dt
	if _tick <= 0.0:
		_tick = WATCH
		_watch(WATCH)
	for r: Rake in rakes.duplicate():
		_roll(r, dt)
		_seat(r, dt)
		if leaving:
			_drop_off(r)
	_engine(dt)
	if rakes.is_empty() or (not active() and rakes.all(func(r: Rake) -> bool: return r.v == 0.0 and not r.cars.any(func(c: Car) -> bool: return c.unit.alive))):
		queue_free()                 # 都開走了，或只剩停住的殘骸：沒有事要管了

func _mine() -> Array[Unit]:
	var out: Array[Unit] = []
	for r in rakes:
		for c in r.cars:
			out.append(c.unit)
	return out

## r 和沿線離它不遠的車廂。脫鉤的另一半平常照「沿線差多遠」算（_limit 最後一段），這裡不當成障礙；
## 但環線會繞回同一段軌道，繞一圈開回來時，留在那裡的車廂就和別人的殘骸一樣擋路
func _close(r: Rake) -> Array[Unit]:
	var out: Array[Unit] = []
	for o in rakes:
		for c in o.cars:
			var s := o.at - face * c.behind
			if o == r or (s > _lead(r, -1.0) - CLOSE and s < _lead(r, 1.0) + CLOSE):
				out.append(c.unit)
	return out

## 每隔一小段時間：路況、車廂還有沒有武器、該不該離場
func _watch(dt: float) -> void:
	var mine := _mine()
	for r in rakes:
		var mid := path.on_rail(_middle(r))
		r.hard = RailTraffic.bodies(combat, _close(r), true, mid, LOOK)
		r.soft = RailTraffic.bodies(combat, mine, false, mid, LOOK)
	var hp := 0.0
	for u in mine:
		if u.alive and TrainGuns.spent(u):
			combat.kill(u, false)
		for k in u.parts:
			hp += maxf(0.0, (u.parts[k] as Part).hp)
	var me := combat.player.pos
	_met = _met or mine.any(func(u: Unit) -> bool: return u.pos.distance_to(me) < MEET)
	_quiet = 0.0 if hp < _hp - 0.01 or not _met else _quiet + dt
	_hp = hp
	if squad.fighting:
		squad.helping = true         # 射程比一般部隊長，離座機 85 公尺就解除交戰的話會一直反覆（ai/enemy_ai.gd 的 _squads）
	for r in rakes:
		if not r.powered:
			continue
		if not leaving and (_quiet > QUIET or _age > STAY or not r.cars.any(func(c: Car) -> bool: return c.sub != "L" and c.unit.alive)):
			leaving = true
			_out = _way_out(r)
		elif leaving and _out == 0.0:
			_out = _way_out(r)

# ---- 開車 ----

## 沿 m 方向最前面的那一端在哪裡
func _lead(r: Rake, m: float) -> float:
	var out := -INF
	for c in r.cars:
		out = maxf(out, m * (r.at - face * c.behind) + c.half)
	return m * out

func _middle(r: Rake) -> float:
	return (_lead(r, 1.0) + _lead(r, -1.0)) / 2.0

## 往 m 方向還能開多快、最多還能走幾公尺（撞到鐵軌上的東西之前）。回傳 Vector2（速度上限, 距離上限）
func _limit(r: Rake, m: float) -> Vector2:
	var lead := _lead(r, m)
	var tail := m > 0.0
	var room := INF
	var wall := INF
	var open_end := RailTraffic.leaves_map(path, tail)
	if not (leaving and open_end):       # 線的盡頭
		wall = m * ((path.length if tail else 0.0) - lead)
		room = wall - (TURN if open_end else BUFFER)
	var reach := r.v * r.v / (2.0 * BRAKE) + 12.0
	var clear := RailTraffic.room(path, lead, m, reach, r.hard)
	if clear < reach:
		room = minf(room, clear - 1.0)
		wall = minf(wall, clear)
	clear = RailTraffic.room(path, lead, m, reach, r.soft)
	if clear < reach:
		room = minf(room, clear - 2.0)
	var cap := sqrt(2.0 * BRAKE * maxf(0.0, room))
	for o in rakes:                      # 自己脫鉤的另一半：可以貼著它走，不能撞進去
		if o == r:
			continue
		var gap := m * (_lead(o, -m) - lead)
		if gap > -1.0:
			cap = minf(cap, maxf(0.0, m * o.v) + sqrt(2.0 * BRAKE * maxf(0.0, gap - GAP)))
			wall = minf(wall, maxf(0.0, gap - GAP * 0.5) + maxf(0.0, m * o.v) * 0.04)
	return Vector2(cap, maxf(0.0, wall))

func _roll(r: Rake, dt: float) -> void:
	var want := _order(r, dt) if r.powered else 0.0
	var m := signf(r.v) if absf(r.v) > 0.01 else signf(want)
	if m == 0.0:
		r.v = 0.0
		return
	var road := _limit(r, m)
	var fast := absf(r.v)
	var goal := minf(maxf(0.0, m * want), road.x)      # 想往反方向走就先停下來
	var rate := START if goal > fast else (BRAKE if r.powered else r.slow)
	if fast * fast - road.x * road.x > 2.0 * BRAKE * SPARE:      # 照正常煞車會衝過頭太多
		rate = maxf(rate, EMERGENCY)
	fast = move_toward(fast, goal, rate * dt)
	var go := fast * dt
	if go > road.y:                      # 煞不住：最多頂到為止，不會穿過去
		go = road.y
		fast = 0.0
	r.v = m * fast
	r.at += m * go

## 車頭現在想往哪邊開多快（正的往線尾）
func _order(r: Rake, dt: float) -> float:
	var want := _goal(r)
	if want == 0.0 or absf(r.v) > 0.1 or _limit(r, signf(want)).x > 0.8:
		_held = 0.0
		return want
	_held += dt                          # 走不了：到盡頭了，或前面被擋住
	if _held > LAYOVER:
		_held = 0.0
		if leaving:
			_out = _way_out(r, _out)
		else:
			_dir = -_dir
	return 0.0

func _goal(r: Rake) -> float:
	if leaving:
		return _out * CRUISE
	if not squad.fighting or not combat.player.alive:
		_shift = 0
		return _dir * CRUISE
	var me := combat.player.pos
	var mid := _middle(r)
	var here := path.at(mid)
	var d := here.distance_to(Vector2(me.x, me.z))
	if d > FIRE_FAR:
		_shift = 1
	elif d < FIRE_NEAR:
		_shift = -1
	elif (_shift == 1 and d < FIRE_AT) or (_shift == -1 and d > FIRE_BACK):
		_shift = 0
	var to := path.near(me.x, me.z) - mid      # 沿著鐵軌，離座機最近的地方在前面還是後面
	if _shift == 0 or (_shift == 1 and absf(to) < 3.0):
		return 0.0
	return SHIFT * _shift * (1.0 if to >= 0.0 else -1.0)

## 離場往哪一頭：要走得通（沒有殘骸擋著）；兩頭都通就挑通到地圖外面的、近的、離座機遠的。都不通回傳 0。
## stuck_at＝剛剛往這一頭開卻被擋住（車輛停在軌道上），除非只有這一頭，不然改走另一頭
func _way_out(r: Rake, stuck_at := 0.0) -> float:
	var mine: Array[Unit] = []
	for c in r.cars:
		mine.append(c.unit)
	var stuck := RailTraffic.bodies(combat, mine, true)      # 這裡要算自己脫鉤留下的車廂
	var best := 0.0
	var rank := INF
	for m: float in [1.0, -1.0]:
		var to := path.length if m > 0.0 else 0.0
		var far := maxf(0.0, m * (to - _lead(r, m)))
		if RailTraffic.room(path, _lead(r, m), m, far, stuck) < far - RailTraffic.STEP:
			continue
		var p := path.at(to)
		var k := (0.0 if RailTraffic.leaves_map(path, m > 0.0) else 400.0) + (9999.0 if m == stuck_at else 0.0) + far * 0.3 - minf(300.0, p.distance_to(Vector2(combat.player.pos.x, combat.player.pos.z)))
		if k < rank:
			rank = k
			best = m
	return best

# ---- 車廂 ----

## 每一節擺到軌道上。殘骸也一樣：它還在鐵軌上，跟著整串一起滑
func _seat(r: Rake, dt: float) -> void:
	for c in r.cars:
		var u := c.unit
		var q := path.stand(r.at - face * c.behind, c.bogie, face)
		var at: Vector3 = q[0]
		c.top = at.y
		u.vel = Vector3(sin(q[1]), 0, cos(q[1])) * r.v * face
		u.pos = at
		u.aim_yaw += angle_difference(u.yaw, q[1])
		u.yaw = q[1]
		u.tilt_target = Vector3(q[2], 0.0, 0.0 if u.alive else 0.03)      # 順著坡度；殘骸歪一點點，但車輪還在鐵軌上
		var b := ai.brain(u)
		if dt > 0.0 and b and u.alive:
			TrainGuns.step(u, b, r.v)

func _on_killed(u: Unit, ammo: bool) -> void:
	for r: Rake in rakes.duplicate():
		for i in r.cars.size():
			var c := r.cars[i]
			if c.unit != u:
				continue
			if c.sub == "L":
				r.powered = false
				r.slow = COAST
				combat.noted.emit(u.pos + Vector3(0, 5, 0), "列車失去動力", "y")
			elif ammo:
				_part(r, i)
			return

## 從第 i 節開始脫鉤
func _part(r: Rake, i: int) -> void:
	var rest := Rake.new()
	rest.at = r.at
	rest.v = r.v
	rest.powered = false
	rest.slow = PARTED
	for c: Car in r.cars.slice(i):
		rest.cars.append(c)
	r.cars.resize(i)
	if r.cars.is_empty():
		rakes.erase(r)
	rakes.append(rest)
	if r.powered:
		combat.noted.emit(rest.cars[0].unit.pos + Vector3(0, 5, 0), "車廂脫鉤", "y")

## 開出地圖的那幾節收掉（離場途中被打掉車頭、滑出去的也一樣）；進了終點站的，等座機離得夠遠、看不到了才整列收掉
func _drop_off(r: Rake) -> void:
	var tail := _out > 0.0
	if _out != 0.0 and RailTraffic.leaves_map(path, tail):
		for c: Car in r.cars.duplicate():
			var s := r.at - face * c.behind
			if s < 0.0 or s > path.length:
				_retire(r, c)
	elif r.powered and _out != 0.0 and r.v == 0.0 and _limit(r, _out).x < 0.8 and _out * ((path.length if tail else 0.0) - _lead(r, _out)) < BUFFER + 2.0:
		var me := combat.player.pos
		if r.cars.all(func(c: Car) -> bool: return c.unit.pos.distance_to(me) > RailTraffic.AWAY):
			for c: Car in r.cars.duplicate():
				_retire(r, c)
	if r.cars.is_empty():
		rakes.erase(r)
		if r.powered:
			combat.announced.emit("敵軍武裝列車駛離戰區")

## 收掉一節：不算擊毀。晚一點才真的刪掉，因為飛在半空中的砲彈、鎖定與受損圖還記得它
func _retire(r: Rake, c: Car) -> void:
	r.cars.erase(c)
	var u := c.unit
	combat.units.erase(u)
	combat.wrecks.erase(u)
	ai.leave(u)
	if combat.last_hit.get("unit") == u:
		combat.last_hit = {}
	u.alive = false
	u.mobile = false
	u.visible = false
	u.process_mode = Node.PROCESS_MODE_DISABLED
	for body: StaticBody3D in u.find_children("*", "StaticBody3D", true, false):
		body.collision_layer = 0
	u.get_tree().create_timer(12.0, false).timeout.connect(u.queue_free)

## 車頭的聲音：每走 3 公尺「噗」一聲（照舊版），所以跑得越快越密；停著不出聲
func _engine(dt: float) -> void:
	for r in rakes:
		if not r.powered or r.cars.is_empty():
			continue
		_puff -= absf(r.v) * dt / 3.0
		if _puff <= 0.0 and absf(r.v) > 0.5:
			_puff = 1.0
			Sound.i.tone(70, 48, 0.16, 0.06, "triangle", r.cars[0].unit.pos)
