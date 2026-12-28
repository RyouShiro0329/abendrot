extends "res://tests/battle_case.gd"
# 火箭陣地（主人 2026-12-28：「火箭基地除了一開始好像後面幾乎沒有再被他打過」）：
# 一、覆蓋：地圖上每個作戰目標旁邊，至少有一個火箭陣地打得到。
# 二、裝填不等人回報：每 30 秒只有 10 秒有人回報座標，300 秒內要打好幾輪，而且每輪之間留得出喘息。
# 三、點了火就停不下來：打到一半沒人回報，剩下的照樣打完。
# 四、兩個陣地都打得到的時候輪流打，不會疊在一起；拆掉就停。
# 用法見 battle_case.gd；參數：--at=0,120 --grace=0

const GOALS := ["海岸砲台", "近砲兵陣地", "中砲兵陣地", "遠砲兵陣地", "機場", "指揮所", "雷達站"]      # 七項作戰目標裡在內陸的（灘頭砲廓在射程外，由海岸砲與重榴彈砲負責）

var volleys: Array[float] = []       # 每一輪齊射開始的時間
var _last := -1e9
var _clock := 0.0

func cases() -> void:
	bt._ended = true
	var all: Array = bt.combat.units.duplicate()
	var sites := {}                                # 陣地名稱 → 火箭砲
	for u: Unit in all:
		if str(u.data.get("eid", "")) == "nw41":
			var n: String = bt.ai.brain(u).squad.name
			if not sites.has(n):
				sites[n] = []
			sites[n].append(u)
	_cover(sites)
	var names := sites.keys()
	bt.combat.announced.connect(func(t: String) -> void:
		if t == "火箭齊射來襲" and _clock - _last > 20.0:
			volleys.append(_clock)
			_last = _clock)
	for n: String in names:
		var near: Unit = sites[n][0]
		await _keep_firing(n, sites[n], Vector3(clampf(-signf(near.pos.x) * 60.0, -200, 200), 0, near.pos.z))
	await _finish(sites[names[0]])
	await _take_turns(sites)

func _cover(sites: Dictionary) -> void:
	var line := []
	var miss := []
	for g: Array in bt.map.info.labels:
		if not GOALS.has(str(g[0])):
			continue
		var got := []
		for n: String in sites:
			for u: Unit in sites[n]:
				if Spec.in_reach(Spec.of(u), Vector2(float(g[1]) - u.pos.x, float(g[2]) - u.pos.z).length()):
					got.append(n)
					break
		line.append("%s←%s" % [g[0], "、".join(got) if not got.is_empty() else "無"])
		if got.is_empty():
			miss.append(g[0])
	say(sites.size() >= 2 and miss.is_empty() and line.size() == GOALS.size(), "每個作戰目標都在火箭陣地的射程內", "　".join(line))

func _only(guns: Array, at: Vector3) -> void:
	bt.combat.units.clear()
	for u: Unit in guns:
		bt.combat.units.append(u)
		var b: Object = bt.ai.brain(u)
		b.squad.fighting = false
		b.cooldown = 2.0
		b.salvo = 0
		b.mem.clear()
	bt.ai.gunnery._volley = -1e9
	bt.ai.report_time = -1e9
	bt.player.place(at.x, at.z, 0.0)
	volleys.clear()
	_last = -1e9

## 走 t 秒，told(秒) 是真的那幾秒才有人回報座標；回傳發射的火箭總數
func _run_for(t: float, told: Callable) -> int:
	var fired := 0
	var before := {}
	for u: Unit in bt.combat.units:
		before[u] = 0
	for f in roundi(t * 30.0):
		await process_frame
		_clock += 1.0 / 30.0
		var me: Unit = bt.player
		me.vel = Vector3.ZERO
		for k in me.parts:
			(me.parts[k] as Part).hp = (me.parts[k] as Part).max_hp
		if told.call(f / 30.0):
			bt.ai.force_report()
		for u: Unit in bt.combat.units:
			var left := int(bt.ai.brain(u).salvo)
			if left < int(before.get(u, 0)):            # 中途會有列車、偵察機加進來
				fired += int(before[u]) - left
			before[u] = left
	return fired

func _keep_firing(n: String, guns: Array, at: Vector3) -> void:
	_only(guns, at)
	var start := _clock
	var fired: int = await _run_for(300.0, func(t: float) -> bool: return fmod(t, 30.0) < 0.1)      # 座標 10 秒內有效
	var gaps := []
	for i in range(1, volleys.size()):
		gaps.append(volleys[i] - volleys[i - 1])
	var least: float = gaps.min() if not gaps.is_empty() else 0.0
	say(volleys.size() >= 3 and least >= 45.0, "%s 會一直打、也留得出喘息" % n, "離 %d 公尺，300 秒打 %d 輪 %d 發，第一輪在 %.0f 秒，最短隔 %.0f 秒" % [at.distance_to(guns[0].pos), volleys.size(), fired, volleys[0] - start if not volleys.is_empty() else -1.0, least])

func _finish(guns: Array) -> void:
	_only(guns, Vector3(guns[0].pos.x - signf(guns[0].pos.x) * 400.0, 0, guns[0].pos.z))
	var fired: int = await _run_for(45.0, func(t: float) -> bool: return volleys.is_empty())
	say(fired == guns.size() * 6, "點了火就把整輪打完", "開打後就沒人回報：%d 門打了 %d 發（要 %d）" % [guns.size(), fired, guns.size() * 6])

func _take_turns(sites: Dictionary) -> void:
	var guns := []
	for n: String in sites:
		guns += sites[n]
	_only(guns, Vector3(0, 0, 0))
	await _run_for(250.0, func(_t: float) -> bool: return true)
	var gaps := []
	for i in range(1, volleys.size()):
		gaps.append(volleys[i] - volleys[i - 1])
	say(volleys.size() >= 3 and gaps.min() >= 55.0, "兩個陣地輪流打，不會疊在一起", "250 秒 %d 輪，間隔 %s 秒" % [volleys.size(), "、".join(gaps.map(func(g: float) -> String: return "%.0f" % g))])
	for u: Unit in guns:
		bt.combat.kill(u, false)
	volleys.clear()
	var fired: int = await _run_for(90.0, func(_t: float) -> bool: return true)
	say(fired == 0 and volleys.is_empty(), "拆掉就停", "全部拆掉後 90 秒 %d 發" % fired)
