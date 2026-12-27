class_name Theater
extends Node
## 戰區連動（等級一五區一體，照舊版）：三座重砲陣地輪流往座機位置砲擊；指揮中樞還在時，敵方反應比較快。
## 砲擊同樣要有人看到座機：觀測所指揮時落點準（半徑 6 公尺），只有小隊回報時散布大（15 公尺）、間隔也長。
## 機場空襲與隨機事件在 battle/events.gd，友軍支援在 battle/support.gd。

## 來源：k 代號、grp 小隊名、n 顯示名稱
const SOURCES := [
	{"k": "artyA", "grp": "甲砲兵陣地", "n": "甲砲兵陣地"},
	{"k": "artyB", "grp": "乙砲兵陣地", "n": "乙砲兵陣地"},
	{"k": "artyC", "grp": "丙砲兵陣地", "n": "丙砲兵陣地"},
	{"k": "air", "grp": "機場設施", "n": "勒弗雷機場"},
	{"k": "c3", "grp": "指揮中樞", "n": "聖阿芒指揮中樞"},
]
const GENERATOR := "砲兵連發電機"   # 這個小隊全滅，甲砲兵陣地就斷電停擺

var combat: Combat
var ai: EnemyAI
var rockets: Rockets
var events: BattleEvents           # 濃霧時砲擊散布 ×1.5
var alive := {}                  # 代號 → 還有幾台
var _tick := 0.0
var _arty := 12.0
var _turn := 0
var _gen_down := false
## 打掉有效果的設施（主人 2026-12-21：油料堆棧、彈藥庫、變電所都做成可以打的目標）。lost 裡有的就是已經被打掉的：
##   油料 → 敵方車輛缺油：行駛速度 ×0.7，裝甲增援不會來
##   彈藥 → 各砲兵陣地齊射的間隔 ×1.6
##   供電 → 靠電的砲兵陣地停擺
##   預備隊 → 裝甲增援不會來
##   轉台供電 → 轉車台只剩列車砲自己帶的小發電機，轉得很慢
##   列車砲彈體、列車砲裝藥 → 列車砲每一發要等更久（兩座都沒了更久）；庫房殉爆會炸傷旁邊（combat.gd 的 hit_prop）
## 觀測所（教堂鐘樓、風車…）被打掉，它指揮的那座砲兵陣地就打不準（散布 ×1.8）。
var lost := {}
var blind := {}                  # 失去觀測所的砲兵陣地（作戰目標的顯示名稱）
const PLACE := {"油料": "林中油料堆棧", "彈藥": "採石場彈藥庫", "預備隊": "裝甲預備隊", "轉台供電": "轉車台發電機房", "列車砲彈體": "列車砲彈體庫", "列車砲裝藥": "列車砲裝藥庫"}
const LOST_TEXT := {"油料": "敵方車輛缺油，行動變慢，裝甲增援不會來", "彈藥": "各砲兵陣地彈藥不繼，齊射間隔拉長", "預備隊": "敵方失去裝甲預備隊，增援不會來",
	"轉台供電": "轉車台只剩車上的小發電機，轉得很慢", "列車砲彈體": "砲彈接不上，每一發要等更久", "列車砲裝藥": "發射藥接不上，每一發要等更久"}

## 小隊在這張地圖上的顯示名稱（甲／乙／丙砲兵陣地顯示成近／中／遠）
func title(grp: String, fallback: String) -> String:
	for o: Dictionary in ((ai.map.info.get("ms", [{}]) as Array)[0] as Dictionary).get("op", []):
		if str(o.get("g", "")) == grp:
			return str(o.get("n", fallback))
	return fallback

func _part_alive(u: Unit, key: String) -> bool:
	if not u.parts.has(key):
		return true
	return (u.parts[key] as Part).alive

## 儲油站是否仍在供油（油槽、泵房、管架都完好才能輸油）
func fuel_depot_active(u: Unit) -> bool:
	return u.alive and _part_alive(u, "tank") and _part_alive(u, "pump") and _part_alive(u, "pipe")

## 機庫各子系統存活統計：total 存活機庫、powered 有電、can_fab 可製造新機、can_repair 可維修、can_reload 可自動填彈
func hangar_stats() -> Dictionary:
	var st := {"total": 0, "powered": 0, "can_fab": 0, "can_repair": 0, "can_reload": 0}
	for u in combat.units:
		var b := ai.brain(u)
		if b == null or b.squad.name != "機場設施" or str(u.data.get("sub", "")) != "H":
			continue
		st.total = int(st.total) + 1
		if _part_alive(u, "gen"):
			st.powered = int(st.powered) + 1
			if _part_alive(u, "fab"):
				st.can_fab = int(st.can_fab) + 1
			if _part_alive(u, "crane"):
				st.can_repair = int(st.can_repair) + 1
			if _part_alive(u, "ammo"):
				st.can_reload = int(st.can_reload) + 1
	return st

func _facilities() -> void:
	var left := {}                # 還在的：效果 → 數量
	var seen := {}
	var standing := 0             # 油料堆棧還有幾座立著：只打掉泵房或管架，油是斷了，但站還在、還鎖得到，不能說「已經摧毀」
	for sq in ai.squads:           # 單位組成的設施（油料堆棧、預備隊集結地）
		var k := str(sq.info.get("hit", ""))
		if k != "" and k != "供電":
			seen[k] = true
			left[k] = int(left.get(k, 0)) + (_count_fuel(sq.name) if k == "油料" else _count(sq.name))
			if k == "油料":
				standing += _count(sq.name)
	for i in ai.map.prop_info.size():   # 場景物件組成的設施（彈藥掩體）與觀測所
		var p: Dictionary = ai.map.prop_info[i]
		if p.has("hit"):
			seen[str(p.hit)] = true
			if ai.map.props[i] != null:
				left[str(p.hit)] = int(left.get(str(p.hit), 0)) + 1
		elif p.has("op") and ai.map.props[i] == null and not blind.has(str(p.op)):
			blind[str(p.op)] = true
			combat.announced.emit("%s已經摧毀　%s失去觀測，砲擊變得不準" % [str(p.get("name", "觀測所")), str(p.op)])
	for k: String in seen:
		if int(left.get(k, 0)) == 0 and not lost.has(k):
			lost[k] = true
			var why := str(LOST_TEXT.get(k, "")) if not (k == "轉台供電" or k.begins_with("列車砲")) or ai.rail_gun.working() else ""      # 列車砲已經被打掉，就不用再說它會怎樣
			combat.announced.emit("%s%s%s" % [PLACE.get(k, k), "停止供油" if k == "油料" and standing > 0 else "已經摧毀", "　" + why if why != "" else ""])
	ai.fuel_short = lost.has("油料")
	ai.rail_gun.power = not lost.has("轉台供電")
	ai.rail_gun.short = int(lost.has("列車砲彈體")) + int(lost.has("列車砲裝藥"))

func _count_fuel(grp: String) -> int:
	var n := 0
	for u in combat.units:
		var b := ai.brain(u)
		if b and b.squad.name == grp and fuel_depot_active(u):
			n += 1
	return n

func _count(grp: String) -> int:
	var n := 0
	for u in combat.units:
		var b := ai.brain(u)
		if b and b.squad.name == grp:
			n += 1
	return n

func _has_squad(grp: String) -> bool:
	for s in ai.squads:
		if s.name == grp:
			return true
	return false

func where(grp: String) -> Vector3:
	for u in combat.units:
		var b := ai.brain(u)
		if b and b.squad.name == grp:
			return u.pos
	return Vector3.ZERO

## 這座陣地的重砲打不打得到 at：每一門都要在安全距離以外、最大射程以內（走進安全距離，這座陣地就停止曲射，改由砲手放平直射）
func _reaches(grp: String, at: Vector3) -> bool:
	for u in combat.units:
		var b := ai.brain(u)
		if b and b.squad.name == grp and str(b.spec.get("mode", "")) == "how" and not Spec.in_reach(b.spec, Vector2(u.pos.x - at.x, u.pos.z - at.z).length()):
			return false
	return true

## 低潮線（地圖的地理資料 MapGeo）；座機還在海灘上時不砲擊
func shore(x: float) -> float:
	return MapGeo.shore(x)

func _process(dt: float) -> void:
	_tick += dt
	if _tick < 0.4:
		return
	_tick = 0.0
	var player := combat.player
	if player == null or not player.alive:
		return
	_facilities()
	var gen := not _has_squad(GENERATOR) or _count(GENERATOR) > 0
	if not gen and not _gen_down:
		_gen_down = true
		combat.announced.emit("變電所已經摧毀　%s斷電停擺" % title("甲砲兵陣地", "甲砲兵陣地"))
	ai.command = 1.0
	for s: Dictionary in SOURCES:
		var n := 0 if (s.k == "artyA" and not gen) else _count(s.grp)
		var was: int = alive.get(s.k, -1)
		alive[s.k] = n
		if was > 0 and n == 0 and _count(s.grp) == 0:      # 斷電停擺的不算摧毀（上面已經報過停擺）
			combat.announced.emit("%s已經摧毀　%s" % [title(s.grp, s.n), "少 3 門重砲火力" if str(s.k).begins_with("arty") else ("不再有空襲" if s.k == "air" else "敵人失去指揮與雷達")])
		if n > 0 and s.k == "c3":
			ai.command = 0.8
	if ai.is_safe() or player.pos.z < shore(player.pos.x) + 20.0:
		return
	var active := []
	for s: Dictionary in SOURCES:
		if str(s.k).begins_with("arty") and int(alive.get(s.k, 0)) > 0 and _reaches(s.grp, player.pos):
			active.append(s)
	if active.is_empty():
		return
	var observed := ai.observer_sees("ost", 150.0)
	if not observed and not ai.reported():
		return
	_arty -= 0.4
	if _arty > 0.0:
		return
	_turn += 1
	var src: Dictionary = active[_turn % active.size()]
	var origin := where(src.grp)
	_arty = randf_range(18.0, 26.0) * ai.command * (1.0 if observed else 1.5) * (1.6 if lost.has("彈藥") else 1.0)
	var n := int(alive[src.k])
	var no_eyes := blind.has(title(src.grp, src.n))      # 這座陣地的觀測所被打掉了
	combat.announced.emit("%s砲擊　還有 %d 門重砲%s" % [title(src.grp, src.n), n, "（失去觀測所，打不準）" if no_eyes else "（觀測所指揮）" if observed else "（小隊回報，散布大）"])
	var radius := (6.0 if observed else 15.0) * (1.5 if events and events.fog else 1.0) * (1.8 if no_eyes else 1.0)
	var center := player.pos if observed else ai.report_pos
	for i in n:
		get_tree().create_timer(i * 0.9 + randf_range(0.0, 0.4), false).timeout.connect(func():
			if not combat.player.alive:
				return
			var a := randf() * TAU
			var r := randf_range(radius * 0.3, radius)
			var t := Vector3(center.x + cos(a) * r, 0, center.z + sin(a) * r)
			t.y = Gfx.height(t.x, t.z)
			var back := Vector2(origin.x - t.x, origin.z - t.z).normalized()
			rockets.launch(null, Vector3(t.x + back.x * 160.0, 60.0, t.z + back.y * 160.0), t, 0.85, true, 14.8, 98.0, null, title(src.grp, src.n))
			Sound.i.artillery(t, 0.6)
			combat.noted.emit(t + Vector3(0, 1, 0), "砲擊落點", "r"))
