class_name AirRaid
extends RefCounted
## 空襲派什麼飛機來（主人 2026-12-27：除了俯衝轟炸和直升機，渡鴉與雙旋翼直升機都沒看過，要合理穿插進去）。
## 什麼時候派、機庫的條件在 battle/events.gd；飛機怎麼飛怎麼打在 ai/air.gd。
## 編隊像洗牌：一輪每種編隊各來一次才重洗，而且不會連續兩次同一種，所以一輪下來四種飛機都看得到。
## 每一種編隊都是一架打頂部或丟炸彈的、一架纏著你的，兩架要用不同的方法躲。
## 不會一直賴著：在座機附近待滿 STAY 秒（油料與彈藥有限）就飛回機場，回到機庫的還能再派。

const NAMES := {"geier": "禿鷲", "hornisse": "大黃蜂", "mob_rb": "渡鴉", "mob_th": "鬼臉天蛾"}
## 雙機編隊：俯衝轟炸＋火箭直升機、機砲攻擊機＋輕型直升機、兩架從高處輪流俯衝、兩架直升機從兩邊夾擊
const PAIRS := [["geier", "hornisse"], ["mob_rb", "mob_th"], ["geier", "mob_rb"], ["mob_th", "hornisse"]]
## 只派得出一架的時候。大黃蜂的火箭莢艙要靠機庫的彈藥吊掛區才掛得上，那裡沒了就派不出來
const SINGLES := [["geier"], ["mob_rb"], ["mob_th"]]
## 隨機事件的低空空襲：不從高處丟炸彈，貼著樹梢過來掃射的
const LOW := [["mob_rb", "mob_th"], ["mob_rb", "hornisse"], ["mob_th", "hornisse"]]
const STAY := 150.0              # 一架在座機附近待多久就返航
const NEAR := 160.0              # 離座機這麼近才開始算
const GAP := 16.0                # 編隊左右隔多遠

var battle: Node                 # battle.gd（生成單位用）
var combat: Combat
var ai: EnemyAI
var squad: Squad
var _bags := {}                  # 哪一副牌 → 還沒出過的編隊
var _last := {}                  # 哪一副牌 → 上一次的編隊

## 這一次派哪些：deck 是上面的 PAIRS、SINGLES、LOW 其中一副
func pick(deck: Array) -> Array:
	if DevArgs.text("raid", "1") != "1":      # 開發用：--raid=檔名,檔名
		return Array(DevArgs.text("raid").split(","))
	var bag: Array = _bags.get(deck, [])
	if bag.is_empty():
		bag = deck.duplicate()
		bag.shuffle()
		if bag.size() > 1 and bag[-1] == _last.get(deck):      # 重洗後的第一張和上一次一樣：換到最後面
			bag.push_front(bag.pop_back())
		_bags[deck] = bag
	var crew: Array = bag.pop_back()
	_last[deck] = crew
	return crew

static func names(crew: Array) -> String:
	return "、".join(crew.map(func(f: String) -> String: return NAMES[f]))

func alive() -> bool:
	return squad != null and not squad.alive_members().is_empty()

## 從座機往機場 field 方向 dist 公尺的地方飛來，直接交戰。hp：起飛時的耐久比例（機庫的維修天車毀了，飛機帶傷出擊）
func send(crew: Array, field: Vector3, dist: float, hp := 1.0) -> void:
	var player := combat.player
	var dir := Vector3(field.x - player.pos.x, 0, field.z - player.pos.z).normalized()
	var side := Vector3(-dir.z, 0, dir.x)
	squad = ai.new_squad("空襲機隊", {"raid": true, "r": [[player.pos.x, player.pos.z]], "base": field})
	squad.fighting = true
	squad.helping = true
	for i in crew.size():
		var at := player.pos + dir * dist + side * (i - (crew.size() - 1) / 2.0) * GAP
		var u: Unit = battle.spawn(crew[i], at.x, at.z, atan2(-dir.x, -dir.z))
		if hp < 0.99:
			for k: String in u.parts:
				var p: Part = u.parts[k]
				p.hp = maxf(1.0, p.max_hp * hp)
		combat.units.append(u)
		ai.join(u, squad)

## 每隔 dt 秒：待太久的返航。回傳這段時間有幾架平安飛回機場（機庫的備機補回去）
func watch(dt: float) -> int:
	if squad == null:
		return 0
	var back := 0
	for u: Unit in squad.alive_members():
		var m := ai.brain(u).mem
		if m.has("landed"):
			ai.air.remove(u)
			back += 1
		elif u.pos.distance_to(combat.player.pos) < NEAR:
			m.stay = float(m.get("stay", 0.0)) + dt
			if float(m.stay) > STAY and not m.has("home"):
				m.home = squad.info.base
	return back
