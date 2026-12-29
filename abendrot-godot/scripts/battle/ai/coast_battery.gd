class_name CoastBattery
extends RefCounted
## 瓦勒岬砲台的四門海岸砲怎麼一起打（主人 2026-12-29：「感覺指揮所有點沒有存在感 岸砲也是」→「岸砲跟指揮所都照你說的改」）。
## 射擊指揮所還在：射得到座機的幾門等大家都裝好、對準了才一起齊射。指揮所自己看得到座機、或有人在觀測彈著（spotting.gd）時打得準。
## 射擊指揮所沒了：各打各的，觀測單位的修正也沒有人替它們換算諸元，所以又散又慢（gunnery.gd：散布 3 倍、一律照普通通報的間隔）。
## 史實依據：隆格砲台的四門砲由前方崖邊的指揮所統一下射擊諸元。

const POST := "fcp"
const PATIENCE := 8.0             # 第一門就緒以後，最多再等其他門幾秒：剛收到座標時，有的砲要轉大半個射界（裝填機構壞掉的那一門不等）
const RIPPLE := 0.3               # 齊射時一門接著一門，差幾秒
const LATE := 6.0                 # 下令之後一直對不準（座機跑出射界）的，過這麼久就算了
const FRESH := 0.8                # 遠處的砲幾幀才算一次（enemy_ai.gd 的 FAR_EVERY），這麼久沒消息才算退出

var ai: EnemyAI
var salvos := 0                   # 齊射過幾次
var pace := 1.0                   # 這一輪大家共用的裝填長短，下一輪才會同時裝好
var _led := false
var _tick := 0.0
var _guns := {}                   # 射得到座機的砲 → {at 最近一次回報的時間, left 還要裝幾秒, since 什麼時候就緒（-1＝還沒）}
var _go := {}                     # 已經下令的砲 → 幾點擊發

## 射擊指揮所還在不在
func led() -> bool:
	return _led

## 海岸砲打得準不準：要有指揮所，而且有人看得到座機
func exact() -> bool:
	return _led and (ai.spotting.directed() or ai.spotting.on())

## 這一門現在射得到座機；left＝還要裝幾秒，ready＝裝好也對準了。回傳可不可以擊發
func may_fire(u: Unit, left: float, ready: bool) -> bool:
	if not _led:
		return ready
	var now := ai.now()
	var g: Dictionary = _guns.get_or_add(u, {"since": -1.0})
	g.at = now
	g.left = left
	g.since = -1.0 if not ready else (now if g.since < 0.0 else g.since)
	return ready and now >= float(_go.get(u, INF))

## 打出去了
func fired(u: Unit) -> void:
	_go.erase(u)
	_guns.erase(u)

func tick(dt: float) -> void:
	_tick -= dt
	if _tick <= 0.0:
		_tick = 0.25
		var was := _led
		_led = ai.observer_alive(POST)
		if was and not _led:
			_guns.clear()
			_go.clear()
			if ai.combat.units.any(_gun):
				ai.combat.announced.emit("瓦勒岬砲台失去射擊指揮　海岸砲各打各的，又散又慢")
	if not _led:
		return
	var now := ai.now()
	for u: Variant in _guns.keys():
		if not is_instance_valid(u) or not (u as Unit).alive or now - float(_guns[u].at) > FRESH or now - float(_go.get(u, INF)) > LATE:
			_guns.erase(u)
			_go.erase(u)
	if _guns.is_empty() or not _go.is_empty():
		return
	var set_: Array[Unit] = []
	var first := INF
	var waiting := false
	for u: Unit in _guns:
		if _guns[u].since >= 0.0:
			set_.append(u)
			first = minf(first, _guns[u].since)
		elif _guns[u].left < PATIENCE:
			waiting = true
	if set_.is_empty() or waiting and now - first < PATIENCE:
		return
	_order(set_, now)

func _order(set_: Array[Unit], now: float) -> void:
	set_.shuffle()
	for i in set_.size():
		_go[set_[i]] = now + i * RIPPLE
	pace = randf_range(0.95, 1.25)
	salvos += 1
	ai.combat.announced.emit("瓦勒岬砲台%s（%s）" % ["齊射　%d 門" % set_.size() if set_.size() > 1 else "開火", "射擊指揮所盯著你，打得準" if ai.spotting.directed() else ("彈著觀測中，打得準" if ai.spotting.on() else "普通通報，打不準")])

func _gun(u: Unit) -> bool:
	return u.alive and str(u.data.get("eid", "")) == "m272" and ai.brain(u) != null and Spec.armed(u, ai.brain(u).reserve)
