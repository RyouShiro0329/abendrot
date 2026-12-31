class_name Theater
extends Node
## 戰區連動（等級一五區一體，照舊版）：三座重砲陣地輪流往座機位置砲擊；指揮中樞還在時，敵方反應比較快，通報也馬上轉到後方砲兵（ai/contact.gd）。
## 砲擊同樣要有人看到座機。有人觀測彈著時（ai/spotting.gd）只有砲本身的散布：沿著砲擊方向的細長橢圓，有遠有近（scatter.gd；往砲線的旁邊走最安全，順著砲線前後跑還在落彈帶裡）；
## 只有普通通報、起霧、陣地的觀測所被打掉時，座標還會報錯（圓的，普通通報最多約 18 公尺）；普通通報的間隔也長。
## 輪到的那座陣地幾秒前先轉過去、把砲管搖起來（gunnery.gd 照這裡下的令動作），對準的砲才打，砲彈沿著砲管飛出去（主人 2026-12-29）；打完放平裝填。
## 鏡頭看得到的砲，開火有砲口火光（主人 2026-12-29）。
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
var _next := ""                  # 下一輪齊射的陣地（小隊名）：已經下令抬砲
var _volley: Array[Dictionary] = []      # 等著擊發的砲：gun 哪一門、wait 還要等幾秒、to 打哪裡、src 數據報告上的名稱
const ORDER := 6.0               # 齊射前幾秒下令：抬砲要兩秒多，剩下的時間左右微調
const LATE := 8.0                # 輪到了還沒對準的，最多再等幾秒（剛開始接到座標時，砲口可能要轉大半圈）
const SEEN := 230.0              # 砲離落點這麼近就從真的砲口打出去；再遠鏡頭看不到那門砲，砲彈從落點外 AFAR 公尺、HIGH 公尺高的地方開始飛
const AFAR := 160.0
const HIGH := 60.0
const BLAST := 14.8              # 爆風半徑
var _gen_down := false
## 打掉有效果的設施（主人 2026-12-21：油料堆棧、彈藥庫、變電所都做成可以打的目標）。lost 裡有的就是已經被打掉的：
##   油料 → 敵方車輛缺油：行駛速度 ×0.7，裝甲增援不會來
##   彈藥 → 各砲兵陣地齊射的間隔 ×1.6
##   供電 → 靠電的砲兵陣地停擺
##   預備隊 → 裝甲增援不會來
##   轉台供電 → 轉車台只剩列車砲自己帶的小發電機，轉得很慢
##   岸砲彈藥（外海）、（海灣）→ 靠那一座供彈的兩門海岸砲，每一發要等更久（ai/coast_battery.gd）
##   列車砲彈體、列車砲裝藥 → 列車砲每一發要等更久（兩座都沒了更久）；庫房殉爆會炸傷旁邊（combat.gd 的 hit_prop）
## 觀測所（教堂鐘樓、風車…）被打掉，它指揮的那座砲兵陣地就打不準（散布 ×1.8）。
var lost := {}
var blind := {}                  # 失去觀測所的砲兵陣地（作戰目標的顯示名稱）
const PLACE := {"油料": "林中油料堆棧", "彈藥": "採石場彈藥庫", "預備隊": "裝甲預備隊", "轉台供電": "轉車台發電機房", "列車砲彈體": "列車砲彈體庫", "列車砲裝藥": "列車砲裝藥庫",
	"岸砲彈藥（外海）": "瓦勒岬外海側彈藥庫", "岸砲彈藥（海灣）": "瓦勒岬海灣側彈藥庫"}
const LOST_TEXT := {"油料": "敵方車輛缺油，行動變慢，裝甲增援不會來", "彈藥": "各砲兵陣地彈藥不繼，齊射間隔拉長", "預備隊": "敵方失去裝甲預備隊，增援不會來",
	"轉台供電": "轉車台只剩車上的小發電機，轉得很慢", "列車砲彈體": "砲彈接不上，每一發要等更久", "列車砲裝藥": "發射藥接不上，每一發要等更久",
	"岸砲彈藥（外海）": "朝外海的兩門海岸砲只剩待發彈，每一發要等更久", "岸砲彈藥（海灣）": "朝海灣的兩門海岸砲只剩待發彈，每一發要等更久"}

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
			var why := str(LOST_TEXT.get(k, ""))
			if (k == "轉台供電" or k.begins_with("列車砲")) and not ai.rail_gun.working() or k.begins_with(CoastBattery.AMMO) and not ai.coast.fed_by(k):
				why = ""              # 那門砲已經被打掉，就不用再說它會怎樣
			combat.announced.emit("%s%s%s" % [PLACE.get(k, k), "停止供油" if k == "油料" and standing > 0 else "已經摧毀", "　" + why if why != "" else ""])
	ai.fuel_short = lost.has("油料")
	ai.rail_gun.power = not lost.has("轉台供電")
	ai.coast.lost = lost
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
	_fire_volley(dt)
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
	ai.contact.relay = false
	for s: Dictionary in SOURCES:
		var n := 0 if (s.k == "artyA" and not gen) else _count(s.grp)
		var was: int = alive.get(s.k, -1)
		alive[s.k] = n
		if was > 0 and n == 0 and _count(s.grp) == 0:      # 斷電停擺的不算摧毀（上面已經報過停擺）
			combat.announced.emit("%s已經摧毀　%s" % [title(s.grp, s.n), "少 3 門重砲火力" if str(s.k).begins_with("arty") else ("不再有空襲" if s.k == "air" else "後方砲兵的座標晚好幾秒才到，走動就躲得掉")])
		if n > 0 and s.k == "c3":
			ai.command = 0.8
			ai.contact.relay = true
	if ai.is_safe() or player.pos.z < shore(player.pos.x) + 20.0:
		return
	var active := []
	for s: Dictionary in SOURCES:
		if str(s.k).begins_with("arty") and int(alive.get(s.k, 0)) > 0 and _reaches(s.grp, player.pos):
			active.append(s)
	if active.is_empty():
		return
	var observed := ai.spotting.on()
	if not observed and not ai.reported(true):
		return
	_arty -= 0.4
	var center := player.pos if observed else ai.contact.where(true)
	if _arty < ORDER and not active.any(func(s: Dictionary) -> bool: return s.grp == _next):
		_next = str((active[(_turn + 1) % active.size()] as Dictionary).grp)
		for u in _guns(_next):         # 每一門偏到哪裡先抽好，砲才對得準
			ai.brain(u).mem.off = Spotting.roll()
			ai.brain(u).mem.stray = Scatter.spread("how", Scatter.roll())
	var src: Dictionary = {}
	for s: Dictionary in active:
		if s.grp == _next:
			src = s
	if src.is_empty():
		return
	var no_eyes := blind.has(title(src.grp, src.n))      # 這座陣地的觀測所被打掉了
	var fog: bool = events != null and events.fog
	var wrong := 0.0 if observed and not fog and not no_eyes else (6.0 if observed else Spotting.error(Vector2.RIGHT, BLAST).x) * (1.5 if fog else 1.0) * (1.8 if no_eyes else 1.0)      # 座標報錯多少公尺
	for u in _guns(_next):
		var b := ai.brain(u)
		var off: Vector2 = b.mem.get("off", Vector2.ZERO) * wrong
		b.raise = GunLay.HOLD
		b.mem.mark = Scatter.fall(u.pos, Vector3(center.x + off.x, 0, center.z + off.y), b.mem.get("stray", Vector2.ZERO))
	if _arty > 0.0:
		return
	_turn += 1
	_arty = randf_range(18.0, 26.0) * ai.command * (1.0 if observed else Spotting.SLOW) * (1.6 if lost.has("彈藥") else 1.0)
	var n := int(alive[src.k])
	combat.announced.emit("%s砲擊　還有 %d 門重砲%s" % [title(src.grp, src.n), n, "（失去觀測所，打不準）" if no_eyes else "（彈著觀測中，打得準）" if observed else "（普通通報，打不準）"])
	var i := 0
	for u in _guns(_next):
		_volley.append({"gun": u, "wait": i * 0.9 + randf_range(0.0, 0.4), "to": ai.brain(u).mem.mark, "src": title(src.grp, src.n)})
		i += 1
	_next = ""

## 這座陣地還在的重砲
func _guns(grp: String) -> Array[Unit]:
	return combat.units.filter(func(u: Unit) -> bool:
		var b := ai.brain(u)
		return b != null and b.squad.name == grp and str(b.spec.get("mode", "")) == "how")

## 齊射：輪到的砲抬到位、對準了就打。半路被打掉的不打，一直轉不過去的（方向機壞了）也不打
func _fire_volley(dt: float) -> void:
	if _volley.is_empty():
		return
	var keep: Array[Dictionary] = []
	for q in _volley:
		var u: Unit = q.gun if is_instance_valid(q.gun) else null
		var b := ai.brain(u) if u else null
		if b == null or not u.alive or not combat.player.alive:
			continue
		b.raise = GunLay.HOLD
		b.mem.mark = q.to
		q.wait -= dt
		if q.wait > 0.0 or not _fire(u, b, q):
			if q.wait > -LATE:
				keep.append(q)
	_volley = keep

## 一門重砲擊發。回傳打出去了沒
func _fire(u: Unit, b: EnemyAI.Brain, q: Dictionary) -> bool:
	if b.muzzle == null or not GunLay.up(u) or absf(angle_difference(u.aim_yaw, ai.gunnery._toward(u, b, q.to))) > GunLay.AIMED:
		return false
	var dir := GunLay.bore(b.muzzle)
	var from := b.muzzle.global_position
	var t := GunLay.fall(from, dir, q.to)
	var far := Vector2(t.x - from.x, t.z - from.z).length()
	var seen := far <= SEEN
	if not seen:
		var back := Vector2(dir.x, dir.z).normalized() * AFAR
		from = Vector3(t.x - back.x, HIGH, t.z - back.y)
		far = AFAR
	if rockets.lob(u, from, dir, t, GunLay.hang("how", far), true, BLAST, 98.0, q.src) == null:
		return false
	if seen:                           # 砲口火光；砲聲從砲那裡傳過來，隔得遠就先看到光、再聽到聲
		Gunfire.lob(ai.fx, from, dir, "how")
		Sound.i.artillery(from, 0.9)
	else:
		Sound.i.artillery(t, 0.6)
	combat.noted.emit(t + Vector3(0, 1, 0), "砲擊落點", "r")
	return true
