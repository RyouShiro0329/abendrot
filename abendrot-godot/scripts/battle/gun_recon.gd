class_name GunRecon
extends Node
## 替列車砲標定座標的偵察機（主人 2026-12-27：列車砲一到定位，機場就像空襲一樣每隔一段時間派一架偵察機給它座標）。
## 從機場跑道起飛 → 飛到座機上空盤旋（沿用報死鳥的飛法與「座標標定完成」，ai/air.gd）→ 標定的位置交給列車砲（ai/rail_gun.gd）→ 待夠久了就飛回機場。
## 同時只有一架；打下來就沒有座標，列車砲停火，等下一架。
## 派不出來的情況和機場空襲一樣（events.gd 的 _raid_step）：機場設施全毀、機庫全部沒電。列車砲還沒到定位、被打掉、轉向架斷了也不派，已經在天上的就返航。

const FIRST := [12.0, 20.0]      # 列車砲到定位後，第一架隔幾秒出發
const GAP := [70.0, 95.0]        # 上一架離場（或被打下來）之後隔幾秒再派，和機場空襲同樣的間隔
const STAY := 80.0               # 在座機上空待多久就返航：夠列車砲打兩發，不會永遠賴著不走
const CLEAR := 200.0             # 起飛、降落都要離座機這麼遠，不在眼前憑空出現或消失
const FERRY := 24.0              # 往返的速度（公尺／秒）；盤旋時照報死鳥自己的速度
const HIGH := 30.0
const NEAR := 110.0              # 離座機這麼近就開始盤旋標定

var battle: Node                 # battle.gd（生成單位用）
var combat: Combat
var ai: EnemyAI
var theater: Theater
var plane: Unit                  # 正在天上的那一架
var sent := 0                    # 派過幾架
var _wait := -1.0                # 再幾秒派下一架；-1＝列車砲還沒到定位
var _tick := 0.0
var _stay := 0.0
var _home := false
var _squad: Squad

func _process(dt: float) -> void:
	var player := combat.player
	if player == null or not player.alive:
		return
	if plane != null:
		_watch(dt, ai.rail_gun)
		return
	_tick += dt
	if _tick < 0.4:
		return
	var passed := _tick
	_tick = 0.0
	if not ai.rail_gun.ready() or ai.is_safe() or player.pos.z < theater.shore(player.pos.x) + BattleEvents.SHORE_MARGIN:
		return
	if _wait < 0.0:
		_wait = randf_range(FIRST[0], FIRST[1])
	if int(theater.alive.get("air", 0)) <= 0 or int(theater.hangar_stats().powered) <= 0:
		return
	_wait -= passed
	if _wait <= 0.0:
		_wait = 0.0
		_send()

## 有電的機庫裡，門口離座機夠遠的最近一座；座機就在機場裡時沒有地方起飛，回傳空的（等它離開再派）
func _strip() -> Array:
	var best := []
	var near := INF
	for u in combat.units:
		var b := ai.brain(u)
		if b == null or b.squad.name != "機場設施" or str(u.data.get("sub", "")) != "H" or not theater._part_alive(u, "gen"):
			continue
		var at := u.pos + Vector3(sin(u.yaw), 0, cos(u.yaw)) * 45.0      # 大門外面的跑道
		var d := _flat(at, combat.player.pos)
		if d >= CLEAR and d < near:
			near = d
			best = [at, u.yaw + PI / 2.0]
	return best

func _send() -> void:
	var strip := _strip()
	if strip.is_empty():
		return
	var at: Vector3 = strip[0]
	_squad = ai.new_squad("列車砲偵察機", {"raid": true, "r": [[at.x, at.z]], "pilot": self})
	_squad.fighting = true
	_squad.helping = true
	plane = battle.spawn("mob_tv", at.x, at.z, strip[1])
	plane.fly_height = 2.5             # 剛離地，邊飛邊爬升
	combat.units.append(plane)
	ai.join(plane, _squad)
	sent += 1
	_stay = 0.0
	_home = false
	combat.announced.emit("敵偵察機自勒弗雷機場升空　替列車砲校射　優先擊落")
	Sound.i.tone(600, 420, 0.45, 0.05, "triangle")
	Morse.send(Morse.READY, _squad.name, 0.6)

func _watch(dt: float, gun: RailGun) -> void:
	if not is_instance_valid(plane) or not plane.alive or not plane.mobile:      # 被打下來了（正在墜落就不能標定了）
		gun.lose()
		plane = null
		_wait = _gap()
		return
	var d := plane.pos.distance_to(combat.player.pos)
	if d < NEAR + 30.0:
		_stay += dt
	if not _home and (_stay > STAY or not gun.ready()):
		_home = true
		gun.lose()
	if _home and d > CLEAR and _flat(plane.pos, _exit()) < 25.0:
		_dismiss()
		_wait = _gap()

func _gap() -> float:
	return randf_range(GAP[0], GAP[1]) * ai.command

func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _field() -> Vector3:
	return Vector3(float(_squad.info.r[0][0]), 0, float(_squad.info.r[0][1]))

## 返航要去哪：起飛的地方；座機正好在那附近，就往座機的反方向飛到看不見
func _exit() -> Vector3:
	var me := combat.player.pos
	if _flat(_field(), me) > CLEAR + 30.0:
		return _field()
	var way := plane.pos - me
	way.y = 0.0
	return me + way.normalized() * (CLEAR + 60.0)

## 回到機場，收進機庫
func _dismiss() -> void:
	combat.units.erase(plane)
	ai._brains.erase(plane)
	ai.squads.erase(_squad)
	plane.queue_free()
	plane = null

## 怎麼飛（ai/air.gd 每幀叫）
func fly(u: Unit, b: EnemyAI.Brain, dt: float, d: float) -> void:
	var me := combat.player.pos
	if _home:
		var to := _exit()
		var alt := clampf(_flat(u.pos, to) * 0.16, 3.0, HIGH) if to == _field() else HIGH      # 快到跑道時降低高度
		ai.air._fly(u, b, to.x, to.z, alt, FERRY, 0.6, dt)
	elif d > NEAR:
		ai.air._fly(u, b, me.x, me.z, HIGH, FERRY, 0.6, dt)
	else:
		var before := float(b.mem.mark)
		ai.air._spotter(u, b, dt, d)
		if float(b.mem.mark) > before and float(b.mem.mark) >= 2.5:      # 這一次看到了，而且已經連續看到 2.5 秒
			ai.rail_gun.report(me)
