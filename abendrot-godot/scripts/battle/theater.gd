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

## 低潮線（和舊版地形同一條式子）；座機還在海灘上時不砲擊
func shore(x: float) -> float:
	return -665.0 + 7.0 * sin(x * 0.021 + 0.4) + 75.0 * smoothstep(215.0, 330.0, absf(x))

func _process(dt: float) -> void:
	_tick += dt
	if _tick < 0.4:
		return
	_tick = 0.0
	var player := combat.player
	if player == null or not player.alive:
		return
	var gen := not _has_squad(GENERATOR) or _count(GENERATOR) > 0
	if not gen and not _gen_down:
		_gen_down = true
		combat.announced.emit("砲兵連發電機碉堡已經摧毀　甲砲兵陣地斷電停擺")
	ai.command = 1.0
	for s: Dictionary in SOURCES:
		var n := 0 if (s.k == "artyA" and not gen) else _count(s.grp)
		var was: int = alive.get(s.k, -1)
		alive[s.k] = n
		if was > 0 and n == 0:
			combat.announced.emit("%s已經摧毀　%s" % [s.n, "少 3 門重砲火力" if str(s.k).begins_with("arty") else ("不再有空襲" if s.k == "air" else "敵人失去指揮與雷達")])
		if n > 0 and s.k == "c3":
			ai.command = 0.8
	if ai.is_safe() or player.pos.z < shore(player.pos.x) + 20.0:
		return
	var active := []
	for s: Dictionary in SOURCES:
		if str(s.k).begins_with("arty") and int(alive.get(s.k, 0)) > 0:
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
	if Vector2(origin.x - player.pos.x, origin.z - player.pos.z).length() < 160.0:
		return                         # 太近了，重砲打不到自己腳邊
	_arty = randf_range(18.0, 26.0) * ai.command * (1.0 if observed else 1.5)
	var n := int(alive[src.k])
	combat.announced.emit("%s砲擊　還有 %d 門重砲%s" % [src.n, n, "（觀測所指揮）" if observed else "（小隊回報，散布大）"])
	var radius := (6.0 if observed else 15.0) * (1.5 if events and events.fog else 1.0)
	var center := player.pos if observed else ai.report_pos
	for i in n:
		get_tree().create_timer(i * 0.9 + randf_range(0.0, 0.4)).timeout.connect(func():
			if not combat.player.alive:
				return
			var a := randf() * TAU
			var r := randf_range(radius * 0.3, radius)
			var t := Vector3(center.x + cos(a) * r, 0, center.z + sin(a) * r)
			t.y = Gfx.height(t.x, t.z)
			var back := Vector2(origin.x - t.x, origin.z - t.z).normalized()
			rockets.launch(null, Vector3(t.x + back.x * 160.0, 60.0, t.z + back.y * 160.0), t, 0.85, true, 14.8, 98.0)
			Sound.i.artillery(t, 0.6)
			combat.noted.emit(t + Vector3(0, 1, 0), "砲擊落點", "r"))
