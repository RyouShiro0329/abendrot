extends "res://tests/battle_case.gd"
# 百科示範的攻擊，和戰場上真的一樣（主人 2026-12-27：俯衝轟炸機在戰場上是投彈，百科卻從機身射機槍）。
# 把每一種會開火的敵人單獨放到戰場上和座機打，記下它真的射出什麼，再和百科的武器清單（ui/book/book_arms.gd）逐項比對：
#   攻擊方式（直射、火箭、曲射、投彈、噴火）、口徑等級、從哪個砲口出來、每發間隔、一輪幾枚。多一種、少一種都算失敗。
# 不在這裡測的：列車砲陵寢（要開到轉車台才會打，tests/rail-gun.gd）、榴彈砲（遠距離由 theater.gd 整座陣地齊射，畫面上看不到砲口）、還沒上戰場的二、三、四代（數值照舊版抄，列在 BookArms.LATER）。
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/book-attack.gd -- --norotate --battle --seed=3 --nocine --nofoes --at=-330,60 --grace=0 --part=emp|mob|air

const DT := 1.0 / 30.0
const LONG := 60.0               # 一種最多等幾秒
const AWAY := {"mort": 130.0, "coast": 130.0, "rock": 150.0, "mg": 26.0, "flame": 18.0, "auto": 40.0}

var _was := {}                           # 砲口 → [上一格的位置, 這一格的位置]

func cases() -> void:
	bt._ended = true
	bt.ai.grace = 0.0
	bt.events._raid = INF
	bt.events._deck._left = INF
	Supply.frozen = true
	await seconds(0.5)
	var group := DevArgs.text("part", "all")
	var n := 0
	for e: Dictionary in UnitCatalog.all():
		var file := str(e.file)
		var g := "air" if AirRaid.NAMES.has(file) else ("emp" if file.begins_with("emp_") else ("mob" if file.begins_with("mob_") or file in ["panzerlok", "geschuetzwagen", "flakwagen"] else ""))
		if g == "" or (group != "all" and group != g) or file == "mob_ms" or DevArgs.has("only") and DevArgs.text("only") != file:
			continue
		n += int(await _one(file))
	say(n >= {"emp": 13, "mob": 15, "air": 4, "all": 32}[group] or DevArgs.has("only"), "會開火的都比對過了", "%d 種" % n)

## 一種單位：回傳有沒有比對
func _one(file: String) -> bool:
	var probe := UnitCatalog.make(file)
	var mode := str(Spec.of(probe).get("mode", ""))
	probe.free()
	if mode == "how":
		return false
	var me: Vector3 = bt.player.pos
	var away: float = 90.0 if AirRaid.NAMES.has(file) else (45.0 if file == "emp_tbmo" else AWAY.get(mode, 45.0))
	var home := me
	if file == "mob_tz":                   # 送葬列車只在鐵軌上走：座機站到鐵軌旁邊
		var line: RailPath = bt.ai.rail_ride.path()
		var q := line.stand(line.length * 0.5, RailRide.BOGIE, 1.0)
		me = Vector3(q[0].x + cos(q[1]) * 45.0, 0.0, q[0].z - sin(q[1]) * 45.0)
		me.y = Gfx.height(me.x, me.z)
		bt.player.pos = me
		away = 0.0
	var u: Unit = bt.spawn(file, me.x, me.z + away, PI)
	TrainGuns.fit(u)
	bt.combat.units.append(u)
	var squad: Squad = bt.ai.new_squad("比對", {"raid": true, "r": [[me.x, me.z]]})
	squad.fighting = true
	squad.helping = true
	bt.ai.join(u, squad)
	var arms := BookArms.of(u)
	if arms.is_empty():
		_away(u)
		await wait(2)
		return false
	var seen := {}                         # 攻擊方式 → {"at": [第幾幀], "off": 離砲口最遠多少, "from": 用過的砲口}
	var known := {}
	_was.clear()
	var frame := 0
	var more := 8.0                        # 全部都看到之後再多看幾秒：至少 8 秒，而且要看完一整輪，才量得到間隔與每一個砲口
	for a in arms:
		more = maxf(more, float(a.get("gap", 0.0)) * int(a.get("count", 1)) + 1.0)
	var last := 0
	while frame < LONG / DT and (last == 0 or frame < last + more / DT):
		frame += 1
		if last == 0 and seen.size() >= arms.size():
			last = frame
		squad.fighting = true
		bt.ai.contact.mark()               # 曲射的要有人通報座標
		for k in bt.player.parts:
			(bt.player.parts[k] as Part).hp = (bt.player.parts[k] as Part).max_hp
		if AirRaid.NAMES.has(file) == false:      # 地面的不要跑掉，固定距離比較快
			if mode in ["mort", "rock"]:
				u.pos = Vector3(me.x, u.pos.y, me.z + away)
		await process_frame
		for a in arms:                     # 砲彈是在這台移動之前或之後射出來的都有可能：砲口這一格、上一格的位置都留著比
			for path: NodePath in a.muz:
				var now: Vector3 = (u.get_node(path) as Node3D).global_position
				_was[path] = [(_was[path][1] as Vector3) if _was.has(path) else now, now]
		for s: Object in bt.shots._shots:
			if s.by == u and not known.has(s):
				known[s] = true
				_note(seen, "噴火" if mode == "flame" and s.speed < 40.0 else "直射 %d 級" % s.tier, frame, s.p - s.d * s.speed * s.t, u, arms)
		for r: Object in bt.rockets._shells:
			if r.by == u and not known.has(r):
				known[r] = true
				_note(seen, "投彈" if r.bomb > 0.0 else ("曲射" if r.big else "火箭"), frame, r.p - r.v * r.t, u, arms)
	var want := {}
	for a: Dictionary in arms:
		want[_word(a)] = a
	var bad := []
	for k: String in want:
		if not seen.has(k): bad.append("百科有「%s」，戰場上沒有" % k)
	for k: String in seen:
		if not want.has(k):
			bad.append("戰場上有「%s」，百科沒有" % k)
			continue
		var a: Dictionary = want[k]
		if seen[k].off > 1.3: bad.append("「%s」離百科的砲口 %.1f 公尺" % [k, seen[k].off])
		if a.kind in ["burst", "salvo", "bomb"]:
			var gaps := []                 # 一串之內的間隔；停頓（超過三倍）不算
			for i in range(1, seen[k].at.size()):
				var g: float = (seen[k].at[i] - seen[k].at[i - 1]) * DT
				if g < maxf(float(a.gap) * 3.0, 0.2): gaps.append(g)
			var mean: float = gaps.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / maxf(1.0, gaps.size())
			if a.kind != "bomb" and (gaps.is_empty() or absf(mean - float(a.gap)) > 0.045): bad.append("「%s」戰場每 %.2f 秒一發，百科 %.2f 秒" % [k, mean, a.gap])
			if seen[k].from.size() < mini(a.muz.size(), int(a.count)): bad.append("「%s」戰場用了 %d 個砲口，百科 %d 個" % [k, seen[k].from.size(), a.muz.size()])
	say(bad.is_empty(), "%s" % u.data.name, "、".join(want.keys()) if bad.is_empty() else "；".join(bad))
	_away(u)
	bt.shots._shots.clear()
	bt.rockets._shells.clear()
	bt.player.pos = home
	await wait(3)
	return true

func _word(a: Dictionary) -> String:
	return {"gun": "直射 %d 級" % a.get("tier", -1), "burst": "直射 %d 級" % a.get("tier", -1), "salvo": "火箭", "lob": "曲射", "bomb": "投彈", "flame": "噴火"}[a.kind]

func _note(seen: Dictionary, what: String, frame: int, at: Vector3, u: Unit, arms: Array[Dictionary]) -> void:
	if not seen.has(what):
		seen[what] = {"at": [], "off": 0.0, "from": {}}
	var best := INF
	var which := NodePath()
	for a in arms:
		if _word(a) != what: continue
		for path: NodePath in a.muz:
			var d: float = minf((_was[path][0] as Vector3).distance_to(at), (_was[path][1] as Vector3).distance_to(at))
			if d < best:
				best = d
				which = path
	seen[what].at.append(frame)
	if best < INF:
		seen[what].off = maxf(seen[what].off, best)
		seen[what].from[which] = true

func _away(u: Unit) -> void:
	bt.combat.units.erase(u)
	bt.combat.wrecks.erase(u)
	bt.ai.leave(u)
	u.queue_free()
