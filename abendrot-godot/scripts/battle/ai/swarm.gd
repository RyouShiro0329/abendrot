class_name Swarm
extends RefCounted
## 刺蝟自爆車：發現目標後一台一台從不同方向散開、蛇行衝過來，衝到身邊就自爆。
## 起因（主人 2027-01-01）：「不要讓他們打掉一台就全爆要一台一台被打掉才有威脅性　可以增加守軍的威脅」。
##   一台炸掉不會引爆旁邊的同伴，也不傷它們：車頭裝藥外面有裝甲殼，靠自己的引信起爆，旁邊炸不動。座機自己的砲彈、火箭爆風照樣傷得到每一台。
##   彼此保持幾公尺、輪流出發、各走各的方向，一發主砲或一串火箭掃不掉整群。
## 履帶斷一條就趴窩（combat.gd 的 _armed）；引擎壞了也停下來。離目標夠近才被打停的，引信已經啟動，照樣會炸。
## 座機和上岸的友軍戰車都是目標，挑近的。自爆不算座機的戰果。

const SEE := 48.0                # 離座機多近就發現（不必看得到：有感測鏡也聽得到腳步）
const SPEED := 5.3               # 比座機（5.4）慢一點點：往後退拖得住，但站著打別人就會被追上
const DASH := 6.4                # 最後一段衝刺
const DASH_FROM := 15.0
const SPREAD := 0.75             # 同隊各自偏開幾弧度過來，越近越收攏
const WAVE := Vector2(0.9, 1.5)  # 前後兩台隔幾秒出發
const APART := 4.0               # 同伴之間至少隔幾公尺
const FUSE := 7.5                # 這麼近引信就啟動
const BLOW := 4.6                # 這麼近就炸
const LIT := 1.3                 # 引信啟動後被打停，幾秒後炸
const TANK := 55.0               # 幾公尺內的友軍戰車也會衝過去
const SELF := [8.0, 70.0]        # 自爆的爆風［半徑, 傷害］
const SHOT := [5.0, 30.0]        # 在遠一點的地方被打爆：裝藥只有一部分爆開

var ai: EnemyAI

static func is_one(u: Unit) -> bool:
	return u.kind == "z"

func step(u: Unit, b: EnemyAI.Brain, dt: float) -> void:
	var player := ai.combat.player
	var m := b.mem
	var flat := Vector2(player.pos.x - u.pos.x, player.pos.z - u.pos.z).length()
	if not b.squad.fighting and not ai.is_safe() and (flat < SEE * (0.8 if Progress.has("m4") else 1.0) * ai.combat.player_loud or ai.combat.player_noise > 0.0 and flat < 70.0):
		ai.alert(u)
	_choose(u, b, flat)
	var running: bool = u.mobile and not (u.parts.has("eng") and not (u.parts.eng as Part).alive)
	if m.has("lit"):
		m.lit = float(m.lit) - dt
		if float(m.lit) <= 0.0:
			ai.combat.detonate(u, true)
			return
	var want := Vector3.ZERO
	if not running:
		pass
	elif b.hot():
		want = _charge(u, b, dt)
	else:
		want = ai.driving._patrol(u, b, dt)
	if not u.alive:
		return
	if running:
		Sound.i.engine(u.get_instance_id(), "diesel", 0.5 if b.hot() else 0.25, 1.7 if b.hot() else 1.35, u.pos, dt)
	want *= 1.0 - 0.4 * ai.map.terrain_data.slow(u.pos.x, u.pos.z)
	b.wants = want.length()
	u.vel = u.vel.lerp(want, minf(1.0, dt * 3.0))
	u.pos.x += u.vel.x * dt
	u.pos.z += u.vel.z * dt
	if u.vel.length() > 0.15:
		Mover.block(u, 0.8, ai.map, ai.units_near(u.pos).filter(func(o: Variant) -> bool: return is_instance_valid(o) and not (o as Unit).is_player), dt)
	if b.hot():
		if u.vel.length() > 0.3:
			u.yaw = rotate_toward(u.yaw, atan2(u.vel.x, u.vel.z), 4.0 * dt)
		u.aim_yaw = u.yaw
		if u.vel.length() > 3.0 and randf() < dt * 6.0:
			ai.fx.dust(Vector3(u.pos.x, u.pos.y + 0.05, u.pos.z), 1, 0.4)

## 目標：座機，或近得多的友軍戰車
func _choose(u: Unit, b: EnemyAI.Brain, flat: float) -> void:
	if b.mem.has("lit") or ai.armour == null:
		return
	var best := minf(TANK, flat * 0.8 if b.squad.fighting else TANK)
	b.foe = null
	for t in ai.armour.tanks:
		var d := Vector2(t.position.x - u.pos.x, t.position.z - u.pos.z).length()
		if t.alive() and t.ashore() and d < best:
			best = d
			b.foe = t

## 衝過去。回傳想走的速度
func _charge(u: Unit, b: EnemyAI.Brain, dt: float) -> Vector3:
	var m := b.mem
	var slot := b.squad.members.find(u)
	if not m.has("wait"):            # 第一次發現目標：排出發順序
		m.wait = slot * randf_range(WAVE.x, WAVE.y)
		m.side = (1.0 if slot % 2 == 0 else -1.0) * SPREAD * (0.35 + 0.65 * float(slot) / maxf(1.0, b.squad.members.size() - 1.0))
		m.sway = randf() * TAU
	m.wait = float(m.wait) - dt
	if float(m.wait) > 0.0:
		return Vector3.ZERO
	var goal := ai.prey.at(b)
	var to := Vector2(goal.x - u.pos.x, goal.z - u.pos.z)
	var d := to.length()
	var gap := b.foe.gap_to(u.pos) + 2.0 if b.foe else d      # 戰車又長又寬，量到車殼
	if gap < FUSE and not m.has("lit"):
		m.lit = LIT
		ai.combat.noted.emit(u.pos + Vector3(0, 1.8, 0), "引信啟動", "r")
		Sound.i.play("latch", 0.9, 1.3, u.pos)
	if gap < BLOW:
		ai.combat.detonate(u, true)
		return Vector3.ZERO
	ai.driving._unstick(u, b, dt)
	var a := atan2(to.x, to.y)
	if b.detour != Vector3.INF:
		a = atan2(b.detour.x - u.pos.x, b.detour.z - u.pos.z)
	elif d > 9.0:
		a += float(m.side) * clampf((d - 9.0) / 22.0, 0.0, 1.0) + sin(ai.now() * 2.3 + float(m.sway)) * 0.5
	var push := Vector2.ZERO
	for o in b.squad.members:
		if o != u and is_instance_valid(o) and o.alive:
			var away := Vector2(u.pos.x - o.pos.x, u.pos.z - o.pos.z)
			var q := away.length()
			if q < APART and q > 0.01:
				push += away / q * (APART - q)
	var v := (DASH if d < DASH_FROM else SPEED) * (0.7 if ai.fuel_short else 1.0)
	var go := Vector2(sin(a), cos(a)) * v + push * 1.6
	go = go.limit_length(v)
	return Vector3(go.x, 0, go.y)
