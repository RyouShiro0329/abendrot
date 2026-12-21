class_name EnemyAI
extends Node
## 敵方行為（等級一戰區用到的兩種）：接管火砲與工事、機動載具。照各單位的規格表行動（見 spec.gd）。
## 規則照舊版：小隊發現座機才交戰，交戰的小隊會叫附近的小隊；曲射火力要真的有人看到座機才打
## （自己看到、觀測所看到，或別的部隊把座標回報上來——回報的是當時的位置，座機走開了就打空）。
## 戰區連動在 battle/theater.gd、灘頭預先標定火力在 beach_fire.gd。
## 飛行單位在 air.gd；送葬列車沿鐵軌走（_rail）。
## 小隊層級的規則在 _squads()：離座機夠遠一陣子就回復警戒；固定陣地聽到附近交戰會「收到座標」加入。
## 特殊走位在 driving._special_goal()：誘餌小隊先後撤把座機引向伏擊組、安魂彌撒繞到側面、卡住時繞路。Opel 卡車會開車換位置（_truck）。
## 還沒搬：等級一以外單位（掘墓者、送葬者等）的行為、圓頂感測罩的掃視、報喪人雲梯與輓歌火箭框的升降動畫。

## 每台單位的行為狀態
class Brain:
	var squad: Squad
	var spec := {}
	var muzzle: Node3D
	var muzzle2: Node3D
	var turret: Node3D
	var turret_home := Vector3.ZERO
	var reserve := 0             # 動力壞掉後還能打幾發
	var cooldown := 2.0
	var burst := 0.0             # 機槍：正的時候在掃射，負的是停火
	var tick := 0.0              # 連發武器兩發之間的間隔
	var clip := -1               # 機關砲彈夾剩幾發
	var salvo := 0               # 火箭齊射還剩幾發
	var salvo_tick := 0.0
	var warned := false
	var lift := 0.0              # 升降柱升到哪（0～1）
	var shots := 0
	var shift_to := NAN          # 換陣地的目標偏移
	var shift_at := 0.0
	var sight_tick := 0.0
	var sees := false
	var aim_part := "hull"
	var weave := 1.0             # 載具迂迴的方向
	var weave_tick := 0.0
	var hull_mg := 0.0
	var hull_mg_tick := 0.0
	var mark := 0.0              # 觀測車連續看到座機多久
	var suppressed_until := 0.0  # 被機砲壓制到什麼時候（散布變 2.5 倍）
	var mem := {}                # 飛行單位與列車自己的狀態（air.gd、_rail 用）
	var stuck_tick := 0.0        # 卡住檢查的倒數
	var stuck_from := Vector3.INF
	var stuck_n := 0             # 連續卡住幾次
	var detour := Vector3.INF    # 繞路要先去的點
	var detour_left := 0.0
	var wants := 0.0             # 這一幀想走多快（卡住判定用）
	var flanked := false         # 側翼包抄到位了
	var flank_said := false

var combat: Combat
var shots: Shots
var rockets: Rockets
var fx: Fx
var map: GameMap
var world: Node3D
var squads: Array[Squad] = []
var report_time := -1e9          # 最近一次有人把座機座標回報給砲兵的時間
var report_pos := Vector3.ZERO
var grace := 0.0                 # 開場保護時間（秒）：這段期間敵人不會發現座機
var command := 1.0               # 指揮中樞還在時是 0.8：支援來得更快、叫得更遠

var spotter_time := -1e9         # 最近一次有會飛或升高的觀測單位（報死鳥、報喪人）看到座機的時間
var air := AirAI.new()
var gunnery := Gunnery.new()
var driving := Driving.new()

var _brains := {}                # Unit → Brain
var _time := 0.0
var _fighting_near := 1
var _report_tick := 0.0

## 把一台敵方單位交給行為系統。entry 是 foes.json 的一筆
func enlist(u: Unit, entry: Dictionary) -> void:
	var gi := int(entry.get("gi", -1)) if not entry.get("gi") is String else -1
	var squad: Squad = null
	for s in squads:
		if s.index == gi and gi >= 0:
			squad = s
	if squad == null:
		squad = Squad.new()
		squad.index = gi
		squad.name = str(entry.get("grp", ""))
		var patrols: Array = map.info.get("patrols", [])
		if gi >= 0 and gi < patrols.size():
			squad.info = patrols[gi]
		squads.append(squad)
	join(u, squad)

## 戰場上臨時出現的小隊（空襲、增援）
func new_squad(name: String, info := {}) -> Squad:
	var squad := Squad.new()
	squad.index = -1
	squad.name = name
	squad.info = info
	squads.append(squad)
	return squad

## 把一台單位編進某個小隊
func join(u: Unit, squad: Squad) -> void:
	squad.members.append(u)
	var b := Brain.new()
	b.squad = squad
	b.spec = Spec.of(u)
	b.muzzle = u.get_node_or_null(u.data.get("muz", ^"")) if u.data.get("muz") is NodePath else null
	b.muzzle2 = u.get_node_or_null(u.data.get("muz2", ^"")) if u.data.get("muz2") is NodePath else null
	b.turret = u.get_node_or_null(u.data.get("tur", ^"")) if u.data.get("tur") is NodePath else null
	if b.turret:
		b.turret_home = b.turret.position
	b.reserve = int(u.data.get("res", 0))
	b.cooldown = randf_range(1.5, 4.0)
	b.hull_mg = randf_range(2.5, 4.5)
	_brains[u] = b

func brain(u: Unit) -> Brain:
	return _brains.get(u)

func _ready() -> void:
	air.ai = self
	gunnery.ai = self
	driving.ai = self
	combat.hit.connect(func(u: Unit): alert(u))

func now() -> float:
	return _time

## 座機 75 公尺內有幾台交戰中的敵人（越多，每台開火的間隔越長）
func fighting_near() -> int:
	return _fighting_near

## 小隊進入交戰，並叫附近 60 公尺內的其他小隊（越近越快趕到）
func alert(u: Unit) -> void:
	var b := brain(u)
	if b == null or b.squad.fighting:
		return
	var squad := b.squad
	squad.fighting = true
	squad.calm = 0.0
	squad.fight_time = _time
	var ambush: bool = squad.info.get("amb", false)
	if ambush:
		combat.announced.emit("中了埋伏！%s開火" % squad.name)
		combat.shaken.emit(0.2)
	for m in squad.alive_members():
		combat.noted.emit(m.pos + Vector3(0, 3, 0), "伏擊" if ambush else "發現目標", "r")
		if ambush and str(m.data.get("role", brain(m).spec.get("role", ""))) == "sn":
			brain(m).cooldown = minf(brain(m).cooldown, 1.6)      # 伏擊的突擊砲第一發來得很快
	for o in squads:
		if o == squad or o.fighting or o.info.get("fixed", false) or o.info.get("amb", false):
			continue
		var nearest := INF
		for m in o.alive_members():
			nearest = minf(nearest, m.pos.distance_to(u.pos))
		if nearest < 60.0 / command:
			get_tree().create_timer((1.2 + nearest * 0.04) * command).timeout.connect(func():
				if not o.fighting and combat.player.alive:
					o.fighting = true
					o.helping = true
					for m in o.alive_members():
						combat.noted.emit(m.pos + Vector3(0, 3, 0), "趕來支援", "y"))

func _safe() -> bool:
	return _time < grace

func is_safe() -> bool:
	return _safe()

## 最近 10 秒內有沒有人把座機座標回報給砲兵
func reported() -> bool:
	return _time - report_time < 10.0

## 開發測試用：當成剛剛有人回報了座機座標
func force_report() -> void:
	report_time = _time
	report_pos = combat.player.pos

func observer_sees(eid: String, radius: float) -> bool:
	return _observer_sees(eid, radius)

## 兩點之間有沒有被地形或大型物件擋住
func line_of_sight(a: Vector3, b: Vector3) -> bool:
	var d := b - a
	var length := d.length()
	var s := 2.0
	while s < length - 2.0:
		var q := a + d * (s / length)
		if q.y < Gfx.height(q.x, q.z) + 0.2:
			return false
		s += 2.0
	if length <= 2.5:
		return true
	var hit := world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + d * ((length - 2.0) / length), Gfx.HIT_PROP))
	if hit.is_empty():
		return true
	var p: Dictionary = map.prop_info[int(hit.collider.get_meta("prop"))]
	return p.kind == "flat" or float(p.r) <= 0.5

func _process(dt: float) -> void:
	_time += dt
	var player := combat.player
	if player == null or not player.alive:
		return
	_fighting_near = 0
	for u in combat.units:
		var b := brain(u)
		if b and b.squad.fighting and u.pos.distance_to(player.pos) < 75.0:
			_fighting_near += 1
	_fighting_near = maxi(1, _fighting_near)
	_report_tick -= dt
	var report := _report_tick <= 0.0
	if report:
		_report_tick = 0.5
	var aim_center := player.hull().center()
	var list: Array[Unit] = combat.units.duplicate()
	air.tick()
	_squads(dt, report)
	for u in list:
		var b := brain(u)
		if b == null or not u.alive:
			continue
		var to_p := player.pos - u.pos
		var d := to_p.length()
		var bearing := atan2(to_p.x, to_p.z)
		if b.spec.is_empty():
			if u.data.get("air", false):   # 空襲的禿鷲、大黃蜂沒有規格表
				air.step(u, b, dt, d, bearing)
			elif u.data.get("antG") is NodePath and d < 260.0:      # 雷達站的天線：平時慢慢轉，交戰時轉得快；天線被打掉就停
				var ant: Part = u.parts.get("ant")
				var dish := u.get_node_or_null(u.data.antG) as Node3D
				if dish and (ant == null or ant.alive):
					dish.rotation.y += (1.1 if b.squad.fighting else 0.6) * dt
			continue
		var see := float(b.spec.get("see", 0))
		if b.squad.info.get("amb", false) and u.kind != "e":
			see = 50.0                     # 埋伏的小隊要等座機走到 50 公尺內才開火
		if not b.squad.fighting and see > 0.0 and d < see * (0.8 if map.terrain_data.slow(player.pos.x, player.pos.z) > 0.5 else 1.0) * (0.8 if Progress.has("m4") else 1.0) * combat.player_loud and not _safe():
			alert(u)
		# 座機開火的聲響：70 公尺內的敵人會被驚動（埋伏的小隊要 35 公尺內才動）
		if not b.squad.fighting and combat.player_noise > 0.0 and d < (35.0 if b.squad.info.get("amb", false) else 70.0) and not _safe():
			alert(u)
		# 直接看得到座機的交戰單位，會把座標回報給砲兵
		if report and b.squad.fighting and d < see and b.muzzle and line_of_sight(b.muzzle.global_position, aim_center):
			report_time = _time
			report_pos = player.pos
		if u.data.get("air", false):
			if u.mobile and not Spec.role_ok(u, "rot"):    # 螺旋槳或旋翼被打掉：墜落
				u.mobile = false
				u.drop_target = u.body_height() - 0.3
				combat.noted.emit(u.pos + Vector3(0, u.body_height(), 0), "墜落", "r")
			air.step(u, b, dt, d, bearing)
		elif b.spec.get("drive", false):
			if not driving._truck(u, b, dt, d):    # 開車途中不射擊
				gunnery._emplacement(u, b, dt, d, bearing)
		elif u.kind == "e" or b.spec.get("stat", false):
			gunnery._emplacement(u, b, dt, d, bearing)
		elif str(b.spec.get("mv", "")) == "rail":
			driving._rail(u, b, dt, d, bearing)
		else:
			driving._vehicle(u, b, dt, d, bearing)

## 小隊層級的規則，每幀一次
func _squads(dt: float, tick: bool) -> void:
	var player := combat.player
	var others_fighting := 0
	for sq in squads:
		if sq.fighting:
			others_fighting += 1
	for sq in squads:
		var alive := sq.alive_members()
		if alive.is_empty() or sq.info.get("raid", false):
			continue
		var lead := alive[0]
		var lead_brain := brain(lead)
		var d := lead.pos.distance_to(player.pos)
		if sq.fighting:
			# 回復警戒：離座機夠遠（被叫來支援的要更遠）持續 8 秒；砲兵要 130 公尺外、沒有別的小隊在打、持續 30 秒。工事一旦交戰就不會回復
			if lead.kind == "e" or (lead_brain and lead_brain.spec.get("stat", false)) or lead.data.get("air", false):
				continue
			var far := d > 130.0 and others_fighting <= 1 if lead.kind == "a" else d > (150.0 if sq.helping else 85.0)
			sq.calm = sq.calm + dt * (4.0 if _safe() else 1.0) if far else 0.0
			if sq.calm > (30.0 if lead.kind == "a" else 8.0):
				sq.fighting = false
				sq.helping = false
				sq.lured = false
				sq.calm = 0.0
				for m in alive:
					var mb := brain(m)
					mb.warned = false
					mb.salvo = 0
					mb.flanked = false
					mb.flank_said = false
		elif tick and sq.info.get("fixed", false) and not _safe() and (lead.kind == "a" or d < 125.0):
			# 固定陣地「收到座標」：附近有別的小隊正在座機 60 公尺內交戰
			var heard := false
			for o in squads:
				if o != sq and o.fighting:
					for m in o.alive_members():
						if m.pos.distance_to(player.pos) < 60.0:
							heard = true
			if heard:
				sq.fighting = true
				sq.fight_time = _time
				combat.announced.emit("%s收到座標" % sq.name)

func observer_alive(eid: String) -> bool:
	for u in combat.units:
		var b := brain(u)
		if u.alive and str(u.data.get("eid", "")) == eid and b and Spec.armed(u, b.reserve):
			return true
	return false

## 觀測所（ost）或射擊指揮所（fcp）有沒有看到座機
func _observer_sees(eid: String, radius: float) -> bool:
	if eid == "ost" and _time - spotter_time < 0.7:
		return true                    # 報死鳥、報喪人看到也算
	var tp := combat.player.hull().center()
	for u in combat.units:
		var b := brain(u)
		if not u.alive or str(u.data.get("eid", "")) != eid or b == null or not Spec.armed(u, b.reserve):
			continue
		if u.pos.distance_to(combat.player.pos) > radius:
			continue
		var eye: Part = u.parts.get("sch" if eid == "ost" else "rf")
		if eye and line_of_sight(eye.center(), tp):
			return true
	return false
