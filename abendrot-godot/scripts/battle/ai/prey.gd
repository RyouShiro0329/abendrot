class_name Prey
extends RefCounted
## 每個敵人現在要打誰：座機，或上岸的友軍戰車。兩邊一樣看待
## （主人 2026-12-31：「友軍是不是不會被攻擊 要讓他們也會被打 讓他們跟玩家一樣會被打」）。
## 直射的砲、機槍、車輛：射程內、轉得過去、看得到的，挑最近的；沒有友軍可打就照舊打座機。
##   正在被哪輛戰車打，就還擊得到哪輛（戰車從堤腳打得到 115 公尺外的工事，工事平常只打 60～90 公尺：挨打不還手說不過去）。
##   打不穿戰車的機槍、小口徑機砲，看得到座機就打座機；座機躲起來了才去掃戰車（逼車長關艙門）。
## 迫擊砲、火箭砲：自己看不到，靠別人報座標。有報過的（座機、友軍都算）機會一樣大，打完一輪再抽下一個。
## 飛機：每次要俯衝、掃射之前挑最近的（air.gd）。灘頭預先標定的火網輪流打潮間帶上的每一個（beach_fire.gd）。
## 挑好之後的瞄準、前置量、散布、裝填、開火，和打座機是同一套程式；打中之後照穿深與裝甲算（battle/allied_armour.gd）。
## 後方的重砲陣地、列車砲、探照燈只管座機：那是針對座機的通報系統（contact.gd、spotting.gd）。
## 發現友軍不算發現座機：小隊不會因此進入交戰、不會發電報，座機照樣能偷偷靠近。

const LOOK := Vector2(0.6, 0.9)  # 直射的每幾秒重新挑一次
const CALL := 8.0                # 曲射的還沒輪到打之前，幾秒重抽一次
const STICK := 0.8               # 新的目標要近到現在的八成以內才換，不會在兩個差不多遠的中間一直轉來轉去
const BACK := AlliedTank.REACH + 5.0      # 還擊打得到多遠
const GRUDGE := 12.0             # 挨了一砲之後記著它幾秒（戰車六到十秒開一砲）
const FLY := 120.0               # 飛機挑目標的範圍
const CURVED := ["mort", "rock"]
const DIRECT := ["gun", "auto", "mg", "flame"]

var ai: EnemyAI

func _tanks() -> Array[AlliedTank]:
	return ai.armour.tanks if ai.armour else [] as Array[AlliedTank]

## 目標沒了（被打掉、收掉）就放手。齊射打到一半的不放：照原來的座標打完
func tidy(b: EnemyAI.Brain) -> void:
	if is_instance_valid(b.foe):
		if b.foe.alive() or b.salvo > 0:
			return
		b.look = 0.0
		b.warned = false
	b.foe = null

# ---- 目標在哪裡 ----

func at(b: EnemyAI.Brain) -> Vector3:
	return b.foe.position if b.foe else ai.combat.player.pos

func vel(b: EnemyAI.Brain) -> Vector3:
	return b.foe.pace() if b.foe else ai.combat.player.vel

func center(b: EnemyAI.Brain) -> Vector3:
	return b.foe.global_transform * Vector3(0, b.foe_up, 0) if b.foe else ai.combat.player.hull().center()

## 從 from 看不看得到現在的目標。spot＝要打的那一點（座機可能只露出一條手臂）
func sees(b: EnemyAI.Brain, from: Vector3, spot: Vector3) -> bool:
	return _open(from, spot, b.foe) if b.foe else ai.line_of_sight(from, spot)

## 從 from 看得到這輛戰車離地幾公尺的地方：先看車體，車體被堤擋住就看砲塔。都看不到是 -1
func clear(from: Vector3, t: AlliedTank) -> float:
	for up: float in [1.5, AlliedTank.EYE]:
		if _open(from, t.global_transform * Vector3(0, up, 0), t):
			return up
	return -1.0

## 中間沒有地形、也沒有別的東西
func _open(from: Vector3, to: Vector3, t: AlliedTank) -> bool:
	for i in range(1, 24):
		var p := from.lerp(to, i / 24.0)
		if from.distance_to(p) > 3.0 and p.y < Gfx.height(p.x, p.z) + 0.1:
			return false
	ai.map.ensure_line(from, to)
	var hit: Dictionary = ai.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Gfx.HIT_PROP))
	return hit.is_empty() or t.rids.has(hit.rid)

# ---- 挑目標 ----

## 每幀：地面上的敵人該打誰，記在 b.foe（null＝座機）
func choose(u: Unit, b: EnemyAI.Brain, dt: float) -> void:
	if _tanks().is_empty() or b.salvo > 0:
		return
	b.look -= dt
	if b.look > 0.0:
		return
	var mode := str(b.spec.get("mode", ""))
	b.look = CALL if CURVED.has(mode) else randf_range(LOOK.x, LOOK.y)
	var was := b.foe
	if b.muzzle == null and mode != "obs" or not Spec.armed(u, b.reserve) or b.squad.info.get("amb", false) and not b.squad.fighting and not _tanks().any(func(t: AlliedTank) -> bool: return _duel(u, t)):      # 埋伏的小隊等座機走近，不為戰車暴露位置；被它打了才還手
		b.foe = null
	elif DIRECT.has(mode):
		b.foe = _nearest(u, b)
	elif CURVED.has(mode):
		b.foe = _called(u, b)
	else:
		b.foe = null
		if mode == "obs":
			_report(u, b)
	if b.foe != was:
		b.warned = false

## 打完一輪：曲射的下一輪重新抽
func again(b: EnemyAI.Brain) -> void:
	b.look = 0.0

## 槍砲從哪裡看出去。托布魯克坑的武器收在坑裡，算升上來之後的高度
func _eye(u: Unit, b: EnemyAI.Brain) -> Vector3:
	if b.muzzle == null:
		return u.pos + Vector3(0, 2.5, 0)
	return b.muzzle.global_position + Vector3(0, (1.0 - b.lift) * float(b.spec.get("lift", 0.0)), 0)

## 這個單位現在打多遠：平常是武器的射程；目標正在打它，就打得到對方
func reach(u: Unit, b: EnemyAI.Brain, rng: float) -> float:
	return maxf(rng, BACK) if b.foe and _duel(u, b.foe) else rng

func _duel(u: Unit, t: AlliedTank) -> bool:
	return t.quarrel == u and ai.now() - t.quarrel_at < GRUDGE

func _far(u: Unit, p: Vector3) -> float:
	return Vector2(p.x - u.pos.x, p.z - u.pos.z).length()

func _nearest(u: Unit, b: EnemyAI.Brain) -> AlliedTank:
	var rng := float(b.spec.get("rng", 0))
	var near: Array[AlliedTank] = []
	for t in _tanks():
		if t.ashore() and _far(u, t.position) < (maxf(rng, BACK) if _duel(u, t) else rng) and ai.gunnery._in_arc(u, b, atan2(t.position.x - u.pos.x, t.position.z - u.pos.z)):
			near.append(t)
	if near.is_empty():
		return null
	var eye := _eye(u, b)
	var limit := INF                   # 看得到座機的話，比座機遠的就不用看了
	var me := ai.combat.player
	if me.alive and b.squad.fighting and not ai.is_safe() and _far(u, me.pos) < rng and ai.gunnery._in_arc(u, b, atan2(me.pos.x - u.pos.x, me.pos.z - u.pos.z)) and ai.line_of_sight(eye, me.hull().center()):
		limit = _far(u, me.pos) * (STICK if b.foe == null else 1.0)
		near = near.filter(func(t: AlliedTank) -> bool: return _bites(b.spec, t))
	var rank := func(t: AlliedTank) -> float: return _far(u, t.position) * (STICK if t == b.foe else 1.0)
	near.sort_custom(func(x: AlliedTank, y: AlliedTank) -> bool: return rank.call(x) < rank.call(y))
	for t in near:
		if rank.call(t) >= limit:
			return null
		var up := clear(eye, t)
		if up > 0.0:
			t.seen_at = ai.now()
			b.foe_up = up
			return t
	return null

## 這種武器傷不傷得了它：大口徑打不穿也震得掉一點（allied_armour.gd 的 HELD）
func _bites(s: Dictionary, t: AlliedTank) -> bool:
	return s.get("big", false) or float(s.get("pen", 0)) > float(AlliedTank.DATA[t.kit].armor.side)

## 曲射：射程內有人報過座標的隨機挑一個，座機也算一個
func _called(u: Unit, b: EnemyAI.Brain) -> AlliedTank:
	var out: Array[AlliedTank] = []
	for t in _tanks():
		if t.ashore() and spotted(t) and Spec.in_reach(b.spec, _far(u, t.position)):
			out.append(t)
	if out.is_empty():
		return null
	b.foe_up = 1.5
	var me := ai.combat.player
	if me.alive and not ai.is_safe() and Spec.in_reach(b.spec, _far(u, me.pos)) and (ai.reported(b.spec.mode == "rock" and u.is_static) or ai.spotting.on()):
		out.append(null)
	return out.pick_random()

## 這輛戰車的座標還能不能用：和座機一樣，幾秒沒人看到就作廢
func spotted(t: AlliedTank) -> bool:
	return ai.now() - t.seen_at < Contact.LOST

## 觀測所：看得到的戰車都報上去
func _report(u: Unit, b: EnemyAI.Brain) -> void:
	for t in _tanks():
		if t.ashore() and _far(u, t.position) < float(b.spec.get("see", 0)) and clear(_eye(u, b), t) > 0.0:
			t.seen_at = ai.now()

## 飛機：離它最近的，座機或戰車
func from_air(u: Unit, reach := FLY) -> AlliedTank:
	var me := ai.combat.player
	var best: AlliedTank = null
	var near := minf(reach, _far(u, me.pos))
	for t in _tanks():
		if t.ashore() and _far(u, t.position) < near:
			near = _far(u, t.position)
			best = t
	return best
