class_name LandingFire
extends RefCounted
## 搶灘過場裡打過來的東西：岬角海岸砲的砲彈、四周的落彈水柱、跳板放下後灘頭機槍的掃射。
## 海岸砲的規則照舊版：射擊指揮所還在就打得準；落在船 5 公尺內座機車體受傷 48，不會低於三成。
## 過場比以前長（挨打的時間從 7.5 秒變成約 13 秒），所以間隔跟著拉長，一趟仍然是兩到四發，挨打的機會和以前一樣（tests/landing-scene.gd 有算）。

const FLIGHT := 1.6              # 砲聲到落彈隔幾秒
const HIT := 5.0                 # 落在船多近算中彈
const EVERY := Vector2(3.4, 6.0)  # 隔幾秒打一發
const NEAR := 330.0              # 離航道這麼近的海岸砲才拿來拍開火的鏡頭

var landing: Landing
var hits := 0
var fired := 0
var _shell := 2.4
var _splash := 0.8
var _mg := 0.3
var _incoming: Array[Vector3] = []      # x、z＝離船中心多遠，y＝還有幾秒落下
var _warned := false

func approach(dt: float) -> void:
	_splash -= dt
	if _splash <= 0.0:                 # 四周的落彈，不會打中船
		_splash = randf_range(0.7, 1.5)
		var c := landing.craft.position
		var q := Vector3(c.x + randf_range(9.0, 40.0) * (1.0 if randf() < 0.5 else -1.0), 0.1, c.z + randf_range(-14, 34))
		for r in landing.fleet.runs:       # 不要剛好落在旁邊那艘船上
			if absf(q.x - r.x) < 5.0:
				q.x += 10.0
		if q.z < MapGeo.shore(q.x) - 2.0:
			Impact.water(landing.battle.fx, q, randf_range(0.8, 1.3))
			Sound.i.boom(q, 0.35)
	_shell -= dt
	if _shell <= 0.0:
		_shell = randf_range(EVERY.x, EVERY.y)
		_coastal_gun()

## 岸砲還擊那個鏡頭拍哪一座：近的 15 公分海岸砲，太遠就改拍灘頭的側射砲廓。都不在了就回傳 null（跳過這個鏡頭）
func gun() -> Unit:
	var best: Unit = null
	var least := INF
	for u: Unit in landing.battle.combat.units:
		var eid := str(u.data.get("eid", ""))
		var b: EnemyAI.Brain = landing.battle.ai.brain(u)
		if not u.alive or not eid in ["m272", "c677", "r667"] or b == null or b.muzzle == null or not Spec.armed(u, b.reserve):
			continue
		var d := absf(u.pos.x - landing._x)
		var rank := d if eid == "m272" and d < NEAR else d + 1000.0
		if rank < least:
			least = rank
			best = u
	return best

## 那座砲開火（只有畫面和聲音，落彈另外照機會算）
func show_gun(u: Unit) -> void:
	var b: EnemyAI.Brain = landing.battle.ai.brain(u)
	var p := b.muzzle.global_position
	var dir := GunLay.bore(b.muzzle)
	Gunfire.fire(landing.battle.fx, p, dir, Gunfire.HEAVY)
	Gunfire.ground(landing.battle.fx, p, dir, Gunfire.HEAVY)
	Sound.i.cannon(p, 1.35)
	u.recoil = 1.0
	landing.battle.rig.shake = maxf(landing.battle.rig.shake, 0.35)

## 剛才那門岸砲打出來的砲彈：差一點點，落在船邊。水柱衝得比船還高，水灑進艙裡，船被推歪，耳朵一時聽不見。演出用，不傷座機
func near_miss() -> void:
	var fx: Fx = landing.battle.fx
	var c := landing.craft
	var at := c.to_global(Vector3(-5.8, 0.0, 4.5))
	at.y = 0.1
	Sound.i.boom(at, 1.6)
	Sound.i.play("spray", 0.9, 0.8, c.position, 0.25)
	Sound.i.daze(2.2)
	fx.flash(at + Vector3(0, 1.0, 0), 3.0, 6.0)
	Impact.water(fx, at, 2.6)
	for n in 26:                       # 又高又白的水柱
		var up := randf_range(9.0, 21.0)
		var d := fx.dot(at + Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)), Vector3(randf_range(-1.2, 1.6), up, randf_range(-1.5, 1.5)), randf_range(1.4, 2.8), Impact.FOAM.darkened(randf() * 0.16), 0.5 + up * 0.1, 0)
		d.gravity = -13.0
		d.drag = 0.3
		d.grow = 0.8
	for n in 90:                       # 晚一點灑下來的水珠：掉進船艙，也掉在鏡頭前面
		var d := fx.dot(c.to_global(Vector3(randf_range(-3.0, 3.4), randf_range(6.5, 10.0), randf_range(-5.5, 8.0))), Vector3(randf_range(0.5, 2.5), randf_range(-3.0, 0.0), randf_range(-1.0, 1.0)), randf_range(0.07, 0.2), Impact.FOAM.darkened(randf() * 0.2), 1.0, 0)
		d.gravity = -14.0
		d.fade = false
		d.delay = randf_range(0.35, 1.3)
	landing.battle.rig.shake = 1.0
	landing.shove = 1.0

## 已經在空中的砲彈
func step(dt: float) -> void:
	for i in range(_incoming.size() - 1, -1, -1):
		_incoming[i].y -= dt
		if _incoming[i].y <= 0.0:
			_land(_incoming[i])
			_incoming.remove_at(i)

func _coastal_gun() -> void:
	var battle := landing.battle
	var guns: Array[Unit] = []
	for u: Unit in battle.combat.units:
		var b: EnemyAI.Brain = battle.ai.brain(u)
		if u.alive and str(u.data.get("eid", "")) == "m272" and b and Spec.armed(u, b.reserve):
			guns.append(u)
	if guns.is_empty():
		return
	Sound.i.artillery((guns.pick_random() as Unit).pos, 0.5)      # 遠方岬角上的砲聲，砲彈隨後才到
	if not _warned:
		_warned = true
		battle.combat.announced.emit("瓦勒岬海岸砲正在打登陸艇")
	fired += 1
	var o := LandingFire.scatter(battle.ai.observer_alive("fcp"))
	_incoming.append(Vector3(o.x, FLIGHT, o.y))

## 落點離船中心多遠。舊版的船開得快（砲彈在空中時船又往前跑了一、二十公尺），多半落在船後面；船變慢之後用同樣的落後距離補回來
static func scatter(directed: bool) -> Vector2:
	var r := randf_range(2.0, 24.0) if directed else randf_range(7.0, 40.0)
	var a := randf() * TAU
	return Vector2(cos(a) * r * 0.7, 6.0 + sin(a) * r - randf_range(8.0, 26.0))

func _land(o: Vector3) -> void:
	var battle := landing.battle
	var c := landing.craft.position
	var at := Vector3(c.x + o.x, 0.2, c.z + o.z)
	Sound.i.boom(at, 1.0)
	battle.rig.shake = maxf(battle.rig.shake, 0.25)
	var side := 1.0 if o.x >= 0.0 else -1.0
	if absf(o.x) < 4.2 and absf(o.z) < LandingCraft.BOW + 1.0:      # 落點在船身範圍裡：是貼著船舷的近失彈，水柱從船邊衝上來
		at.x = c.x + side * 4.2
	Impact.water(battle.fx, at, 2.0)
	if Vector2(o.x, o.z).length() >= HIT:
		return
	hits += 1
	battle.fx.sparks(Vector3(c.x + side * 3.3, 1.6, at.z), 14, Vector3(side, 0.5, 0), 10.0)      # 破片打在船身
	var hull: Part = landing.player.hull()
	hull.hp = maxf(hull.max_hp * 0.3, hull.hp - 48.0)
	battle.rig.shake = 0.7
	battle.fx.flash(at + Vector3(0, 1.5, 0), 3.0, 6.0)
	Sound.i.hit(c)
	battle.combat.noted.emit(landing.player.pos + Vector3(0, 4, 0), "登陸艇中彈", "r")

## 跳板放下後，灘頭看得到船頭的機槍朝艙口掃（ai/beach_fire.gd）；打在鋼殼上的會濺火花
func rake(dt: float) -> void:
	_mg -= dt
	if _mg > 0.0:
		return
	_mg = randf_range(0.5, 1.1)
	landing.battle.beach.rake(landing.craft.to_global(Vector3(0, 1.6, LandingCraft.BOW + 1.0)))
