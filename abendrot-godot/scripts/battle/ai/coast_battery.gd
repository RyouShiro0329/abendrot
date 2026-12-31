class_name CoastBattery
extends RefCounted
## 瓦勒岬砲台的四門海岸砲怎麼一起打（主人 2026-12-29：「感覺指揮所有點沒有存在感 岸砲也是」→「岸砲跟指揮所都照你說的改」）。
## 射擊指揮所（算彈所，藏在四門砲正中央）還在：射得到座機的幾門等大家都裝好、對準了才一起齊射。
##   它不必自己看得到座機（主人 2026-12-29：「讓他不用真的看到就好了 改為只要他存在就有效果」）：任何敵人正看著座機，它就用回報來的位置算出準的諸元。
##   沒有人看著的時候，砲兵手上只剩最後一次通報的座標，打在附近（和其他砲兵一樣）。
## 每門砲靠比較近的那一座彈藥庫供彈（地圖物件資料的 hit＝「岸砲彈藥…」，配置在 tools/map/coastsite.py）；庫房炸掉，那幾門只剩掩蔽部裡的待發彈，裝填慢 SCARCE 倍。
## 射擊指揮所沒了：各打各的，觀測單位的修正也沒有人替它們換算諸元，所以又散又慢（gunnery.gd：散布 3 倍、一律照普通通報的間隔）。

const POST := "fcp"
const AMMO := "岸砲彈藥"
const SCARCE := 1.6               # 和列車砲、砲兵陣地少了彈藥庫的時候一樣（rail_gun.gd、theater.gd）
const PATIENCE := 8.0             # 第一門就緒以後，最多再等其他門幾秒：剛收到座標時，有的砲要轉大半個射界（裝填機構壞掉的那一門不等）
const RIPPLE := 0.3               # 齊射時一門接著一門，差幾秒
const LATE := 6.0                 # 下令之後一直對不準（座機跑出射界）的，過這麼久就算了
const FRESH := 0.8                # 遠處的砲幾幀才算一次（enemy_ai.gd 的 FAR_EVERY），這麼久沒消息才算退出

var ai: EnemyAI
var salvos := 0                   # 齊射過幾次
# ---- 打登陸艇 ----
# 後續波次的登陸艇中彈，是這裡的砲真的打過去的（battle/craft_run.gd 要求）：砲台全部打掉，船就不會再中彈。
# 一門砲同時只顧一個目標：去打船的那一門，這一輪就不跟著齊射打座機。
const SEA := 14.0                # 轉太久就算了（船早就靠岸了）
const STRAIGHT := 0.004          # 對得多準才打（弧度）：四百公尺外差 0.03 就偏出船舷了
const WILD := Vector2(8.0, 18.0) # 射擊指揮所沒了，多半偏這麼遠
const LUCK := 0.3                # 沒有指揮所還是打中的機會
var _boats := {}                 # 正在瞄登陸艇的砲 → {run 哪一艘, left 還等幾秒, off 偏多遠}

var pace := 1.0                   # 這一輪大家共用的裝填長短，下一輪才會同時裝好
var lost := {}                    # 已經打掉的設施（theater.gd 設定）
var _store := {}                  # 砲 → 供彈給它的彈藥庫
var _led := false
var _tick := 0.0
var _guns := {}                   # 射得到座機的砲 → {at 最近一次回報的時間, left 還要裝幾秒, since 什麼時候就緒（-1＝還沒）}
var _go := {}                     # 已經下令的砲 → 幾點擊發

## 射擊指揮所還在不在
func led() -> bool:
	return _led

## 海岸砲打得準不準：指揮所還在，而且現在有任何敵人看著座機
func exact() -> bool:
	return _led and (ai.contact.live() or ai.spotting.on())

## 供彈給這門砲的彈藥庫叫什麼（最近的那一座；地圖上沒有就是空字串）
func store(u: Unit) -> String:
	if not _store.has(u):
		var near := INF
		_store[u] = ""
		for p: Dictionary in ai.map.prop_info:
			var d := Vector2(p.x - u.pos.x, p.z - u.pos.z).length()
			if str(p.get("hit", "")).begins_with(AMMO) and d < near:
				near = d
				_store[u] = str(p.hit)
	return _store[u]

## 裝填要多等幾倍
func feed(u: Unit) -> float:
	return SCARCE if lost.has(store(u)) else 1.0

## 還有沒有砲靠這一座供彈
func fed_by(what: String) -> bool:
	return ai.combat.units.any(func(u: Unit) -> bool: return _gun(u) and store(u) == what)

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

## 派一門裝好的砲打這艘正在靠岸的登陸艇。回傳有沒有砲可以打
func shell(run: CraftRun) -> bool:
	var set_: Array[Unit] = ai.combat.units.filter(func(u: Unit) -> bool:
		if not _gun(u) or _boats.has(u) or ai.brain(u).muzzle == null or ai.brain(u).cooldown > 3.0:
			return false
		var from := ai.brain(u).muzzle.global_position
		var to := run.spot(6.0)
		var way := atan2(to.x - from.x, to.z - from.z)
		return ai.gunnery._in_arc(u, ai.brain(u), way) and ai.gunnery._clears(from, Vector3(sin(way), tan(float(GunLay.LAY.m272[1])), cos(way)).normalized(), to))
	if set_.is_empty():
		return false
	var off := Vector3.ZERO if _led or randf() < LUCK else Vector3([-1.0, 1.0].pick_random() * randf_range(WILD.x, WILD.y), 0, randf_range(-8.0, 8.0))
	var u: Unit = set_.pick_random()
	_boats[u] = {"run": run, "left": SEA, "off": off}
	ai.brain(u).mem.beach = true       # 告訴 gunnery.gd 這一門正忙著
	return true

func _shell_boats(dt: float) -> void:
	for u: Variant in _boats.keys():
		var o: Dictionary = _boats[u]
		var run: CraftRun = o.run
		o.left -= dt
		var b := ai.brain(u) if is_instance_valid(u) else null
		if b == null or not _gun(u) or run.state != "in" or o.left < 0.0:
			_boats.erase(u)
			if b:
				b.mem.erase("beach")
			continue
		var from := b.muzzle.global_position
		var far := Vector2(run.x - from.x, run.craft.position.z - from.z).length()
		var t: Vector3 = run.spot(GunLay.hang("coast", far)) + o.off
		var turn := float(b.spec.get("tr", 0.0)) if Spec.role_ok(u, "tur") else 0.0
		(u as Unit).wake()
		GunLay.lay(u, true, dt)
		if absf(ai.gunnery._turn_to(u, b, ai.gunnery._toward(u, b, t), turn, dt)) > STRAIGHT or not GunLay.up(u):
			continue
		_boats.erase(u)
		b.mem.erase("beach")
		from = b.muzzle.global_position
		var dir := GunLay.bore(b.muzzle)
		var y := t.y
		t = GunLay.fall(from, dir, t)
		t.y = y
		var he: Array = b.spec.he
		run.incoming = ai.rockets.lob(u, from, dir, t, GunLay.hang("coast", Vector2(t.x - from.x, t.z - from.z).length()), true, float(he[0]), float(he[1]))
		b.cooldown = float(b.spec.cd) * 1.3 * feed(u)
		fired(u)
		Sound.i.artillery(from, 1.6)
		Gunfire.lob(ai.fx, from, dir, Gunfire.lob_style(b.spec))
		ai.gunnery._used(u, b)

func tick(dt: float) -> void:
	_shell_boats(dt)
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
	ai.combat.announced.emit("瓦勒岬砲台%s（%s）" % ["齊射　%d 門" % set_.size() if set_.size() > 1 else "開火", "射擊指揮所算好諸元，打得準" if exact() else "沒有人看著你，打在最後回報的位置"])

func _gun(u: Unit) -> bool:
	return u.alive and str(u.data.get("eid", "")) == "m272" and ai.brain(u) != null and Spec.armed(u, ai.brain(u).reserve)
