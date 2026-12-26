class_name FrameLog
extends Node
## 這場作戰跑得順不順：平均幀數、最差 1% 的幀數、最慢的 10 秒發生在哪裡、卡頓幾次。給戰後「數據報告」用（主人只有手機，雲端量不到實機幀數）。
## 量的是真實時間（不是遊戲時間）。過場、暫停、剛接手操作的第一秒不算；兩幀隔超過 BREAK 秒當成被系統停住，也不算。

const BUCKETS := 251             # 第 n 格＝花了 n 毫秒的幀（最後一格是更慢的全部）
const HITCH := 100000            # 一幀超過 0.1 秒算一次卡頓（微秒）
const BREAK := 2000000
const WINDOW := 10000000         # 每 10 秒算一次平均，記最慢的那一段

var battle: Node
var hitches := 0
var worst := 0                   # 最久的一幀（微秒）
var _count := PackedInt64Array()
var _sum := PackedInt64Array()
var _last := 0
var _rest := 1000000             # 還要略過多久（微秒）
var _win_us := 0
var _win_n := 0
var _slow := []                  # 最慢的 10 秒：[幀數, 戰場第幾秒, 戰術格, 附近幾台敵人]

func _init() -> void:
	_count.resize(BUCKETS)
	_sum.resize(BUCKETS)

func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	var d := now - _last
	_last = now
	if battle.landing.active or d > BREAK or d <= 0:
		_pause()
		return
	if _rest > 0:
		_rest -= d
		return
	add(d)

func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_pause()

func _pause() -> void:
	_rest = 1000000
	_win_us = 0
	_win_n = 0

## 記一幀花了幾微秒
func add(usec: int) -> void:
	var i := mini(usec / 1000, BUCKETS - 1)
	_count[i] += 1
	_sum[i] += usec
	worst = maxi(worst, usec)
	if usec > HITCH:
		hitches += 1
	_win_us += usec
	_win_n += 1
	if _win_us < WINDOW:
		return
	var fps := _win_n * 1000000.0 / _win_us
	_win_us = 0
	_win_n = 0
	if _slow.is_empty() or fps < float(_slow[0]):
		_slow = [fps] + _where()

func _where() -> Array:
	if battle == null:
		return [0, "", 0]
	var at: Vector3 = battle.player.pos
	var c := MapGeo.cell_of(at)
	var near: int = battle.combat.units.filter(func(u: Unit) -> bool: return u.pos.distance_to(at) < 170.0).size()
	return [int(battle._clock), MapGeo.cell_name(c.x, c.y), near]

func average() -> float:
	var n := 0
	var us := 0
	for i in BUCKETS:
		n += _count[i]
		us += _sum[i]
	return n * 1000000.0 / us if us > 0 else 0.0

## 最慢的 1% 那些幀，平均下來是每秒幾幀：比「最低一幀」穩定，也最接近玩起來卡不卡的感覺
func low() -> float:
	var n := 0
	for i in BUCKETS:
		n += _count[i]
	var need := ceili(n * 0.01)
	var got := 0
	var us := 0.0
	for i in range(BUCKETS - 1, -1, -1):
		if _count[i] == 0 or got >= need:
			continue
		var k := mini(need - got, _count[i])
		us += float(_sum[i]) / _count[i] * k
		got += k
	return got * 1000000.0 / us if us > 0.0 else 0.0

func report() -> Dictionary:
	return {"avg": snappedf(average(), 0.1), "low": snappedf(low(), 0.1), "slow": _slow.duplicate(), "hitch": hitches, "worst": worst / 1000}
