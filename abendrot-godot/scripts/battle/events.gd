class_name BattleEvents
extends Node
## 戰場上會發生的事（等級一戰區，照舊版 game.js）：
## 機場空襲：機場設施還在時，每隔一陣子從機場方向飛來一批（派哪些飛機、待多久在 air_raid.gd；這裡管多久一次、機庫的條件）。
## 隨機事件：離開海灘後每隔一段時間抽一件（多久抽、輪到誰在 event_deck.gd），整場持續：
##   敵軍裝甲增援、低空空襲、濃霧（50 秒，砲兵落點散布 ×1.5）、友軍空投補給箱、敵方彈著觀測機、武裝列車巡邏（armored_train.gd）。
##   同一種還沒結束不會再來一次；事件叫來的敵人還有一批沒解決，就不再叫新的敵人來，免得越疊越多。條件不成立的直接改抽別的，不出聲。
##   訊息只說現在發生什麼事，不提它是隨機事件（主人 2026-12-27）。
## 計時只在離開海灘、不在開場保護時間內才走。

const SHORE_MARGIN := 20.0
const FOES := ["reinf", "strafe", "spotter", "train"]      # 會讓敵人變多的事件
const MOST := 1                  # 事件叫來的敵人最多同時有幾批

var battle: Node                 # battle.gd（生成單位用）
var combat: Combat
var ai: EnemyAI
var theater: Theater
var view: PixelView
var world: Node3D
var fog := false                 # 濃霧中（theater.gd 的砲擊散布會看）
var _tick := 0.0
var _raid := 50.0
var _deck := EventDeck.new()
var _parties := {}               # 事件代號 → 它叫來的那一批（Squad）
var _train: ArmoredTrain
var _way_in := {}                # 列車從哪裡進場（can 算好的，免得找路線找兩次）
var _fog_left := 0.0
var _crate: Node3D
var raid := AirRaid.new()

func _ready() -> void:
	raid.battle = battle
	raid.combat = combat
	raid.ai = ai
	if DevArgs.has("event"):           # 開發用：--event=代號 開場 3 秒後直接發生（條件不成立就不會）；--raid 立刻空襲，--raid=geier,mob_rb 指定派哪些
		_deck.only(DevArgs.text("event"), 3.0)
		if DevArgs.text("event") == "train":      # 送葬列車還在跑的時候不會有第二列，先請它讓開
			for u: Unit in combat.units.filter(RailTraffic.moving):
				combat.units.erase(u)
				ai.leave(u)
				u.queue_free()
	if DevArgs.has("raid"):
		_raid = 3.0

func _process(dt: float) -> void:
	var player := combat.player
	if player == null or not player.alive:
		return
	if _crate and player.pos.distance_to(_crate.position) < 10.0:
		_take_crate()
	_tick += dt
	if _tick < 0.4:
		return
	_tick = 0.0
	if fog:
		_fog_left -= 0.4
		if _fog_left <= 0.0:
			fog = false
			view.set_fog(-1.0, -1.0)
			combat.announced.emit("濃霧逐漸散去　能見度恢復正常")
	_air_stock = mini(STOCK, _air_stock + raid.watch(0.4))
	if ai.is_safe() or player.pos.z < theater.shore(player.pos.x) + SHORE_MARGIN:
		return
	if _deck.tick(0.4):
		var kind := _deck.draw(can)
		if kind != "":
			_run(kind)
		elif DevArgs.has("log"):
			print("［事件］這次沒有成立的事件")
	_raid_step()

## 這種事件現在成不成立
func can(kind: String) -> bool:
	if FOES.has(kind) and (busy(kind) or FOES.filter(busy).size() >= MOST):
		return false
	match kind:
		"reinf": return not theater.lost.has("油料") and not theater.lost.has("預備隊")      # 車輛沒有油、預備隊已經被殲滅：沒有人可以來
		"strafe": return _airfield_left() > 0 and int(theater.hangar_stats().powered) > 0 and not raid.alive()      # 機庫沒電就不能起飛（和機場空襲同一個條件）
		"weather": return not fog
		"supply": return _crate == null
		"spotter": return true
		"train":                       # 鐵軌上還有車在跑（包含送葬列車）就不來第二列；沒有放得下、走得通的路線也不來
			if RailTraffic.running(combat.units):
				return false
			_way_in = ArmoredTrain.plan(combat)
			return not _way_in.is_empty()
	return false

## 這種事件叫來的那一批敵人還在不在。列車看車頭：失去動力、停在軌道上的車廂不算（走不了，也不會追過來）
func busy(kind: String) -> bool:
	if kind == "train":
		return is_instance_valid(_train) and _train.active()
	return _parties.has(kind) and not (_parties[kind] as Squad).alive_members().is_empty()

func _airfield_left() -> int:
	return int(theater.alive.get("air", 0))

const STOCK := 4                 # 機庫最多停幾架備機
var _air_stock := 2              # 機庫備機數量（由 fab 組裝滑軌製造補充，返航的也算）
var _fab_timer := 0.0

## 機場空襲的倒數：機庫必須還有電（gen 存活）才能製造、填彈、維修與起飛；
##   fab 全毀：停止製造新機，只能靠現有備機出擊
##   ammo 全毀：人工填彈慢 ×1.45，一次只派得出一架，大黃蜂的火箭掛不上、不出動
##   crane 全毀：無法維修，起飛的飛機只有 75% 耐久
func _raid_step() -> void:
	var st := theater.hangar_stats()
	if int(st.powered) <= 0:
		return
	if int(st.can_fab) > 0 and _air_stock < STOCK:
		_fab_timer += 0.4 * float(st.can_fab)
		if _fab_timer >= 28.0:
			_fab_timer = 0.0
			_air_stock = mini(STOCK, _air_stock + 1)
	if _airfield_left() <= 0 or raid.alive() or _air_stock <= 0:
		return
	var field := theater.where("機場設施")
	if Vector2(field.x - combat.player.pos.x, field.z - combat.player.pos.z).length() < 220.0:
		return
	_raid -= 0.4
	if _raid > 0.0:
		return
	var reload_mult := 1.0 if int(st.can_reload) > 0 else 1.45
	_raid = randf_range(70.0, 95.0) * ai.command * reload_mult
	var heavy := int(st.can_reload) > 0 and _airfield_left() >= 3 and _air_stock >= 2
	var crew := raid.pick(AirRaid.PAIRS if heavy else AirRaid.SINGLES)
	_air_stock = maxi(0, _air_stock - crew.size())
	raid.send(crew, field, 200.0, 1.0 if int(st.can_repair) > 0 else 0.75)
	combat.announced.emit("勒弗雷機場的空襲機隊來襲　" + AirRaid.names(crew))
	Sound.i.alert("siren")

## 增援的出發點：照地圖資料的順序挑第一個離座機 200 公尺以上的（不然會憑空出現在眼前），都太近就挑最遠的
func _reinforce_from(at: Vector3) -> Array:
	var best: Array = MapGeo.reinforce[0]
	var far := 0.0
	for r: Array in MapGeo.reinforce:
		var d := Vector2(at.x - float(r[1]), at.z - float(r[2])).length()
		if d > 200.0:
			return r
		if d > far:
			far = d
			best = r
	return best

func _run(kind: String) -> void:
	var player := combat.player
	match kind:
		"reinf":
			var from: Array = _reinforce_from(player.pos)
			var squad := ai.new_squad("裝甲增援", RoadMarch.order(Vector2(from[1], from[2]), Vector2(player.pos.x, player.pos.z)))      # 沿路開到座機現在的位置，路上碰到就打
			_parties[kind] = squad
			var names := ["mob_gw4c", "mob_pz3"]
			for i in names.size():
				var u: Unit = battle.spawn(names[i], from[1], from[2], PI)
				combat.units.append(u)
				ai.join(u, squad)
				var at := RoadMarch.slot(squad, ai.brain(u), i, names.size())
				u.place(at[0].x, at[0].y, at[1])
			combat.announced.emit("敵軍裝甲增援從%s出發" % str(from[0]))
			Sound.i.alert("radio", 0.32)
			Morse.report(Morse.READY, Morse.who(squad.members[0]), player.pos, squad.name, 0.6, squad.members.size())
		"strafe":
			var crew := raid.pick(AirRaid.LOW)
			raid.send(crew, theater.where("機場設施"), 210.0)
			_parties[kind] = raid.squad
			combat.announced.emit("低空空襲警報　%s突襲" % AirRaid.names(crew))
			Sound.i.alert("siren")
		"weather":
			fog = true
			_fog_left = 50.0
			view.set_fog(24.0, 88.0)
			combat.announced.emit("濃霧籠罩　能見度大幅降低")
			Sound.i.alert("wind", 0.3)
		"supply":
			var a := randf() * TAU
			var r := randf_range(75.0, 115.0)
			var x := clampf(player.pos.x + cos(a) * r, -MapGeo.half_x + 60.0, MapGeo.half_x - 60.0)
			var z := clampf(player.pos.z + sin(a) * r, theater.shore(x) + 45.0, MapGeo.half_z - 50.0)
			_crate = ModelKit.part("xc_crate")
			_crate.scale = Vector3.ONE * 2.0
			_crate.position = Vector3(x, Gfx.height(x, z), z)
			world.add_child(_crate)
			combat.noted.emit(_crate.position + Vector3(0, 3, 0), "補給空投", "y")
			combat.announced.emit("友軍空投補給箱已降落　靠近即可回復耐久與彈藥")
			Sound.i.alert("supply")
		"spotter":
			var squad := ai.new_squad("彈著觀測機（增派）", {"r": [MapGeo.observer_route[0], [player.pos.x, player.pos.z], MapGeo.observer_route[1]]})
			squad.fighting = true
			_parties[kind] = squad
			var u: Unit = battle.spawn("mob_tv", float(MapGeo.observer_route[0][0]), float(MapGeo.observer_route[0][1]), PI)
			combat.units.append(u)
			ai.join(u, squad)
			combat.announced.emit("敵方彈著觀測機升空　優先擊落，砲擊就打不準")
			Sound.i.alert("radio", 0.32)
			Morse.report(Morse.READY, Morse.who(u), player.pos, squad.name, 0.6)
		"train":
			var how := _way_in if not _way_in.is_empty() else ArmoredTrain.plan(combat)
			_way_in = {}
			if how.is_empty():
				return
			_train = ArmoredTrain.new()
			_train.start(battle, how)
			var way := "從%s開進戰區" % RailTraffic.side(how.path, how.tail) if RailTraffic.leaves_map(how.path, how.tail) else "出動"
			combat.announced.emit("敵軍武裝列車%s　沿鐵路巡邏" % way)
			Sound.i.alert("horn", 0.14, 0.92)      # 遠遠的汽笛，很久才一次，完整拉完（主人 2026-12-28）；拉完才發報
			var loco: Unit = _train.squad.members[0]
			Morse.report(Morse.READY, Morse.who(loco), loco.pos, _train.squad.name, 3.0)

## 事件的補給箱還沒領的話放在哪（格式同 support.gd 的 supplies）
func supplies() -> Array:
	return [{"at": _crate.position, "kind": "gift", "falling": false}] if _crate else []

## 撿到事件的補給箱：每個還在的部位回復 35% 耐久，各武器補 40% 彈藥
func _take_crate() -> void:
	_crate.queue_free()
	_crate = null
	for k in combat.player.parts:
		var p: Part = combat.player.parts[k]
		if p.alive:
			p.mend(p.ratio() + 0.35)          # 停擺的也會恢復作用
	battle.pilot.resupply(0.4)
	combat.announced.emit("已回收友軍空投補給　耐久與彈藥補充")
	Sound.i.play("parts", 0.4)
