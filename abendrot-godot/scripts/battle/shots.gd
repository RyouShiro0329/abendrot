class_name Shots
extends Node
## 直射彈（主砲、機砲）：每幀沿彈道往前掃一段，打到單位的部位、場景物件或地面就結束。
## 敵方的砲彈一定飛到打中東西、落地，或飛出 GONE 公尺（看不見了）才收掉（主人 2026-12-28：機場的砲打過來，砲彈有時會突然消失）。
## 砲彈會下墜（Arsenal.GRAVITY）：每幀速度的垂直分量往下加一點，所以彈道是一條低伸的弧線，命中時的方向也略為朝下。

const GONE := 400.0              # 飛這麼遠就收掉：最遠的射程 180 公尺，再加鏡頭看得到的 170 公尺還有餘

## 一次打出好幾顆（座機的霰彈砲）：傷害加起來只跳一次字，最後一顆落地才跳
class Volley:
	var left := 0
	var total := 0.0
	var result := Pierce.SOLID    # 其中最好的結果：有一顆打穿就算打穿
	var unit: Unit
	var at := Vector3.ZERO

class Shot:
	var by: Unit                  # 誰射的。飛到一半那台可能已經離開戰場被刪掉，所以命中時只看下面兩項，不要再讀它
	var mine := false             # 座機射的
	var src := ""                # 誰打的（數據報告用）：座機的武器名稱或敵方單位的名稱
	var p: Vector3
	var d: Vector3               # 現在的飛行方向
	var speed: float             # 現在的速率
	var pen: float
	var dmg: float
	var he := 0.0                # 高爆彈的爆風傷害（0＝沒有）
	var big := false
	var tier := 0                # 口徑等級（fx/gunfire.gd），決定砲口、曳光、落地特效長什麼樣
	var t := 0.0
	var life := 1.6               # 飛多久沒打到東西就消失
	var burst := false            # 打到什麼都會爆炸、有爆風（敵方榴彈砲平射）。座機的高爆彈打在地上沒有爆風，不走這條
	var he_radius := 3.0
	var near := 0.0               # 飛超過這麼多公尺傷害開始變小，飛到盡頭剩三成（霰彈）；0＝不變
	var volley: Volley
	var exclude: Array[RID] = []
	var ally: AlliedTank         # 友軍戰車打的（battle/allied_tank.gd）；by 是空的
	var mount: AlliedMg          # 其中哪一挺機槍打的；空的＝主砲

var combat: Combat
var fx: Fx
var world: Node3D                # 用它取得物理空間
var _shots: Array[Shot] = []

## 開一槍（砲口特效一起放；show＝false 不放，噴火器用）。spread＝散布（方向上加的亂數幅度）。sight＝false：火控算好仰角，打得到 to（鎖定射擊、敵方）；
## life＝0：照彈速算，飛滿 GONE 公尺；座機的武器自己給（射程上限）。敵方的砲彈有 he 就是榴彈：打到什麼都爆炸
## sight＝true：歸零直瞄，to 只是視線對到的點，比歸零距離遠就會偏低（自由瞄準、瞄準鏡）；src＝數據報告上的名稱，沒給就照口徑分主砲、旋轉機砲
func fire(by: Unit, from: Vector3, to: Vector3, spread: float, speed: float, pen: float, dmg: float, big := false, he := 0.0, life := 0.0, he_radius := 3.0, sight := false, show := true, src := "") -> Shot:
	var d := Arsenal.zeroed(to - from, speed) if sight else Arsenal.launch(from, to, speed)
	d = (d + Vector3(randf_range(-spread, spread), randf_range(-spread, spread), randf_range(-spread, spread))).normalized()
	var s := Shot.new()
	s.mine = by != null and by.is_player
	s.burst = he > 0.0 and by != null and not s.mine
	s.tier = Gunfire.HEAVY if s.burst else Gunfire.tier(dmg, big)      # 傷害分成貫穿與爆風兩份，不能只看貫穿那份算口徑
	if show:
		Gunfire.fire(fx, from, d, s.tier)
	s.by = by; s.p = from; s.d = d; s.speed = speed; s.pen = pen; s.dmg = dmg; s.big = big; s.he = he; s.life = life if life > 0.0 else GONE / speed; s.he_radius = he_radius
	s.src = src if src != "" else (("主砲" if big else "旋轉機砲") if s.mine else BattleStats.name_of(by))
	if s.mine:
		combat.stats.fired(s.src)
	if by:
		s.exclude = by.hit_rids.duplicate()
	_shots.append(s)
	return s

func _process(dt: float) -> void:
	if _shots.is_empty():
		return
	var space := world.get_world_3d().direct_space_state
	var keep: Array[Shot] = []
	for s in _shots:
		var step := s.speed * dt
		combat.map.ensure_line(s.p, s.p + s.d * GameMap.LOOK_AHEAD)
		var q := PhysicsRayQueryParameters3D.create(s.p, s.p + s.d * step, Gfx.HIT_UNIT | Gfx.HIT_PROP, s.exclude)
		var hit := space.intersect_ray(q)
		s.t += dt
		var dead := s.t > s.life
		if not hit.is_empty():
			dead = true
			_impact(s, hit)
		else:
			s.p += s.d * step
			var v := s.d * s.speed + Vector3(0, -Arsenal.GRAVITY * dt, 0)      # 下墜
			s.speed = v.length()
			s.d = v / s.speed
			var ground := Gfx.bottom(s.p.x, s.p.z)
			if s.p.y < ground:
				dead = true
				s.p.y = ground + 0.1
				if s.burst:
					_burst(s, s.p)
				else:
					_ground(s)
			_tracer(s, step, dt)
		if not dead:
			keep.append(s)
		elif s.volley:
			_sum(s.volley)
	_shots = keep

## 這一發現在的傷害
static func bite(s: Shot) -> float:
	if s.near <= 0.0:
		return s.dmg
	var end := s.speed * s.life
	return s.dmg * lerpf(1.0, 0.3, clampf((s.speed * s.t - s.near) / maxf(1.0, end - s.near), 0.0, 1.0))

func _sum(v: Volley) -> void:
	v.left -= 1
	if v.left > 0 or v.unit == null or not is_instance_valid(v.unit):
		return
	var through := v.result == Pierce.THROUGH
	combat.noted.emit(v.at, "-%d" % roundi(v.total) if through else Pierce.WORD[v.result], "w" if through else "g")
	combat.last_hit = {unit = v.unit, text = ("擊穿 -%d" % roundi(v.total)) if through else Pierce.WORD[v.result], style = "y" if through else "g", at = combat.clock, pos = v.at}

func _impact(s: Shot, hit: Dictionary) -> void:
	var at: Vector3 = hit.position
	var n: Vector3 = hit.normal
	var body: Object = hit.collider
	if body.has_meta("part"):
		var part: Part = body.get_meta("part")
		if s.ally:
			s.ally.armour.struck(s, part, at, n)
			return
		var live := part.unit.alive
		combat.hurt(part, s.pen, bite(s), n, s.d, at, s.big, s.mine, s.src, s.he > 0.0 and not s.burst, s.volley != null)
		if s.volley and live:
			if s.volley.unit == null or combat.last_result == Pierce.THROUGH and s.volley.result != Pierce.THROUGH:
				s.volley.result = combat.last_result
				s.volley.at = at
			s.volley.unit = part.unit
			s.volley.total += combat.last_damage
		if live and s.mine:
			combat.stats.landed(s.src, combat.last_result)
		if s.burst:
			_burst(s, at, part)
		elif s.he > 0.0:
			combat.splash(part.unit, at, s.he_radius, s.he, part, s.src)
			Impact.shell(fx, at, s.tier)
	elif body.has_meta("prop"):
		var tank: AlliedTank = combat.map.prop_info[int(body.get_meta("prop"))].get("tank")
		if tank and tank.alive():            # 友軍戰車：穿深比裝甲，和打座機一樣算
			if s.ally:                       # 自己人開上來擋住了：只有火花
				Impact.stopped(fx, at, n, s.tier, Color(0.33, 0.34, 0.25), false)
				return
			tank.armour.hurt(tank, s.pen, s.dmg, n, s.d, at, s.big)
			if s.burst:
				_burst(s, at)
			return
		combat.hit_prop(int(body.get_meta("prop")), at, bite(s), s.big, false, s.d)
		if s.burst:
			_burst(s, at)

## 榴彈爆炸：和曲射彈落地同一種爆炸，附近的座機部位、友軍戰車都會受傷。skip＝已經被貫穿的部位，不重複算
func _burst(s: Shot, at: Vector3, skip: Part = null) -> void:
	Impact.blast(fx, at, s.he_radius, false)
	if combat.player and combat.player.alive:
		combat.splash(combat.player, at, s.he_radius, s.he, skip, s.src)
	combat.blast_allies(at, s.he_radius, s.he)

func _ground(s: Shot) -> void:
	Gunfire.ground(fx, s.p, s.d, s.tier)

func _tracer(s: Shot, step: float, dt: float) -> void:
	Gunfire.trace(fx, s.p, s.d, step, dt, s.tier, s.he > 0.0)
