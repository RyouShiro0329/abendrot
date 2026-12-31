class_name Gunnery
extends RefCounted
## 敵方的射擊（接管火砲、工事，以及載具上的武器）：照各單位的規格表瞄準、等裝填、開火。
## 直射砲、速射砲、機槍、迫擊砲、火箭砲、海岸砲、噴火各有自己的打法；托布魯克坑的升降柱、PaK 40 換陣地也在這裡。
## 曲射砲：下一發要打哪裡先決定好，砲轉過去、砲管抬到位才擊發，砲彈沿著砲管飛出去（主人 2026-12-29）。砲管的角度與規則在 units/gun_lay.gd。
## 誰在交戰、看不看得到座機由 enemy_ai.gd 決定，打座機還是打友軍由 prey.gd 決定；載具怎麼走在 driving.gd。

var ai: EnemyAI

## 座機放煙幕時，28 公尺內的射手散布變 1.8 倍
func _smoke(u: Unit) -> float:
	return 1.8 if ai.combat.clock < ai.combat.player_smoke_until and u.pos.distance_to(ai.combat.player.pos) < 28.0 else 1.0

const HEAVE := 0.5               # 整門砲轉向的速度是砲架轉速的幾倍（要抬架尾、挪槍架，比搖方向輪慢，繞到側面還是佔便宜）
const OVER_BELLY := 0.2          # 重榴彈砲平射瞄車體中心上方幾公尺：座機車體底下、兩腿之間是空的，瞄正中央時飛低的砲彈會從胯下穿過去（實測 58 發有 13 發）

func _facing(u: Unit, b: EnemyAI.Brain) -> float:
	return u.yaw if (not u.is_static or is_nan(b.facing)) else b.facing

func _clamp_arc(u: Unit, b: EnemyAI.Brain) -> void:
	if b.spec.get("arc") != null:
		var arc := float(b.spec.arc)
		var f := _facing(u, b)
		u.aim_yaw = f + clampf(angle_difference(f, u.aim_yaw), -arc, arc)

## 打不打得到那個方向。只有從射口往外打的砲廓與無砲塔／有限射界機動載具會打不到；露天固定砲位可以整門轉過去
func _in_arc(u: Unit, b: EnemyAI.Brain, bearing: float) -> bool:
	if b.spec.get("arc") == null:
		return true
	if u.is_static and not Spec.casemate(u):
		return true
	return absf(angle_difference(_facing(u, b), bearing)) < float(b.spec.arc) + 0.05

## 露天的固定砲位：目標在砲架轉得到的範圍外，就把整門砲慢慢轉過去（主人 2026-12-26：沙包後面的機槍明明很空曠卻不會轉過來射）。機動載具由 driving.gd 轉車身，不動虛擬 facing。
func _lay(u: Unit, b: EnemyAI.Brain, bearing: float, turn: float, dt: float) -> void:
	if b.spec.get("arc") == null or Spec.casemate(u) or not u.is_static:
		return
	var f := _facing(u, b)
	if absf(angle_difference(f, bearing)) > float(b.spec.arc) * 0.9:
		b.facing = rotate_toward(f, bearing, turn * HEAVE * dt)

## 打一發之後：動力壞了就扣存量，扣完就失去戰力
func _used(u: Unit, b: EnemyAI.Brain) -> void:
	if not Spec.role_ok(u, "pow"):
		b.reserve -= 1
		if not Spec.armed(u, b.reserve):
			ai.combat.kill(u, false)

## 瞄得準：被壓制時和觀測鏡壞掉一樣打不準
func _eye(u: Unit, b: EnemyAI.Brain) -> bool:
	return Spec.role_ok(u, "eye") and ai.combat.clock >= b.suppressed_until

## 供彈機構壞了，裝填變慢
func _feed(u: Unit) -> float:
	return 1.0 if Spec.role_ok(u, "feed") else 2.5

## 同時交戰的越多，每台打得越慢。打友軍的看有幾台在打同一輛
func _crowd(b: EnemyAI.Brain) -> float:
	return sqrt(float(maxi(1, b.foe.hunters) if b.foe else ai.fighting_near()))

## 現在要瞄的那一點：座機的某個部位，或友軍戰車的車體
func _spot(b: EnemyAI.Brain) -> Vector3:
	if b.foe:
		return ai.prey.center(b)
	var player := ai.combat.player
	var part: Part = player.parts.get(b.aim_part)
	return part.center() if part and part.works() else player.hull().center()

func _muzzle(u: Unit, b: EnemyAI.Brain) -> Vector3:
	return b.muzzle.global_position if b.muzzle else u.pos + Vector3(0, 2, 0)

## 接管火砲與工事
func _emplacement(u: Unit, b: EnemyAI.Brain, dt: float, d: float, bearing: float) -> void:
	var s := b.spec
	if not Spec.armed(u, b.reserve) or ai.is_safe() and b.foe == null:
		return
	var live := b.hot()
	var turn := float(s.get("tr", 0)) if Spec.role_ok(u, "tur") else 0.0
	var eye := _eye(u, b)
	var feed := _feed(u)
	var mode := str(s.get("mode", ""))
	var near := Spec.direct(u)
	var rng := ai.prey.reach(u, b, float(near.get("rng", s.get("rng", 0))))
	var tp := _spot(b)
	var crowd := _crowd(b)
	if live and d < maxf(rng, Spec.see(u)) + 40.0:
		u.wake()
	# 托布魯克坑：武器裝在升降柱上，交戰時才升出坑口，升到頂才能射擊
	if s.has("lift") and b.turret:
		var up := live and d < rng + 20.0
		b.lift = clampf(b.lift + (0.7 if up else -0.4) * dt, 0.0, 1.0)
		b.turret.position.y = b.turret_home.y + b.lift * float(s.lift) / 2.0
		if b.lift > 0.0 and b.lift < 1.0:
			u.wake()
		if up and b.lift < 1.0:
			return
	# PaK 40：每打兩發往旁邊挪幾公尺，移動中不能開火
	if s.has("shift") and not is_nan(b.shift_to) and b.turret:
		var step := signf(b.shift_to - b.shift_at) * minf(absf(b.shift_to - b.shift_at), 1.2 * dt)
		b.shift_at += step
		b.turret.position.x = b.turret_home.x + b.shift_at / 2.0
		if absf(b.shift_to - b.shift_at) < 0.05:
			b.shift_to = NAN
		if live and turn > 0.0:
			u.aim_at(tp, turn * 0.5, dt)
		return
	if mode == "obs":
		if live and d < float(s.get("see", 0)) and turn > 0.0:
			u.aim_at(tp, turn, dt)
		return
	b.raise -= dt
	if mode == "how":                 # 重砲：座機走到跟前就放平直接打；遠的只把砲口轉過去，什麼時候抬砲、開火由戰區連動決定（battle/theater.gd）
		if live and not near.is_empty() and d < rng + 15.0:
			_gun(u, b, near, dt, d, bearing, float(near.tr) if turn > 0.0 else 0.0)
			return
		if b.raise > 0.0 and b.mem.has("mark"):
			u.aim_yaw = rotate_toward(u.aim_yaw, _toward(u, b, b.mem.mark), turn * dt)
		elif ai.reported(true):
			u.aim_yaw = rotate_toward(u.aim_yaw, bearing, turn * dt)
		GunLay.lay(u, b.raise > 0.0, dt)
		if b.raise > 0.0:
			u.wake()
		return
	if mode == "gun" or mode == "auto":
		_gun(u, b, s, dt, d, bearing, turn)
		return
	if mode == "mg":
		if not live or d > rng or not _in_arc(u, b, bearing) or not Spec.role_ok(u, "gun"):      # 哨站的機槍壞了，還有探照燈
			return
		_lay(u, b, bearing, turn, dt)
		u.aim_at(tp, turn, dt)
		_clamp_arc(u, b)
		var off := absf(angle_difference(u.aim_yaw, bearing))
		b.burst -= dt
		if b.burst < -1.3:
			b.burst = randf_range(1.2, 2.0)
		if b.burst > 0.0 and off < 0.2:
			b.tick -= dt
			if b.tick <= 0.0:
				b.tick = float(s.get("mt", 0.1)) * feed
				var m := _muzzle(u, b)
				ai.shots.fire(u, m, tp, float(s.sp) * _smoke(u) * (1.0 if eye else 2.0), 70.0, float(s.pen), float(s.dmg))
				Sound.i.gatling(m, false)
				b.next_barrel()
				b.shots += 1
				if b.shots % 40 == 0:
					_used(u, b)
		return
	# 曲射：迫擊砲、火箭砲、海岸砲。裝填隨時在進行，不必等有人回報座標；火箭一旦點火就停不下來，沒人回報也照原來的座標打完
	b.cooldown -= dt
	var salvo := mode == "rock" and b.salvo > 0
	var framed := u.data.get("rkF") is Array      # 火箭框：固定朝車頭，左右靠整台車轉（driving.gd）
	if framed:                         # 快要齊射與齊射中抬起來，打完放下
		b.lift = clampf(b.lift + (0.5 if b.raise > 0.0 else -0.4) * dt, 0.0, 1.0)
		GunLay.frames(u, b.lift)
	GunLay.lay(u, b.raise > 0.0, dt)
	if b.mem.has("beach"):             # 灘頭預先標定的火力正在用這一門（beach_fire.gd），打完再接著自己打
		return
	if not salvo and not Spec.in_reach(s, d):
		return
	if mode == "coast" and not _in_arc(u, b, bearing):
		return
	var see := float(s.get("see", 0))
	if live and d < see:
		b.sight_tick -= dt
		if b.sight_tick <= 0.0:
			b.sight_tick = 0.5
			b.sees = ai.prey.sees(b, _muzzle(u, b), tp)
			if b.sees and b.foe == null and b.squad.fighting:
				ai.contact.seen(u)
	else:
		b.sees = false
	var rear := mode == "rock" and u.is_static      # 後方的火箭陣地：座標要經過指揮中樞（contact.gd）
	var exact := b.sees or b.foe == null and (ai.coast.exact() if mode == "coast" else ai.spotting.on())      # 自己看得到，或有人觀測彈著
	var reported := ai.prey.spotted(b.foe) if b.foe else ai.reported(rear)
	var slow := 1.0 if exact else Spotting.SLOW
	var he: Array = s.get("he", [5.0, 40.0])
	if not exact and not reported and not salvo:
		return
	if exact or reported:
		if ai.now() - float(b.mem.get("told", -1e9)) > LOST:      # 剛收到新的座標：先算諸元，不會一露面砲彈就來
			b.cooldown = maxf(b.cooldown, randf_range(1.5, 4.0))
		b.mem.told = ai.now()
		b.mem.aim = tp
		if not exact:                      # 普通通報：座標有誤差。預先標定過的點不必報座標，照樣準
			var at := b.foe.position if b.foe else ai.contact.where(rear)
			var off := Vector2.ZERO if mode == "mort" and _registered(at) else Spotting.error(_vague(b), float(he[0]))
			b.mem.aim = Vector3(at.x + off.x, Gfx.height(at.x + off.x, at.z + off.y) + 1.0, at.z + off.y)
	var base: Vector3 = b.mem.aim
	var scatter := float(s.get("sc", 8))
	var blind := 1.0 if eye else 2.0       # 瞄得不準：散布放大幾倍
	if mode == "mort" and _registered(base):
		scatter = minf(scatter, 3.0)
	elif mode == "coast":              # 射擊指揮所還在，海岸砲才打得準
		scatter *= 1.0 + d / 400.0
		blind = 1.0 if ai.coast.led() else 3.0
	var t: Vector3                     # 這一發要打的地方
	if framed:                         # 火箭框一輪只對準一次，散布是火箭自己飛歪的
		t = _lead(b, base, exact)
	elif mode == "rock":
		t = _fall_point(b, base, exact, scatter * blind)
	else:                              # 砲本身的散布是橢圓；瞄不準的時候，圓的誤差另外加上去
		t = _fall_point(b, base, exact, scatter * blind if blind > 1.0 else 0.0, INF, Scatter.spread(mode, _dice(b), scatter))
	var aimed := absf(_turn_to(u, b, _toward(u, b, t), turn, dt)) < (AIMED_FRAME if framed else GunLay.AIMED) and GunLay.up(u) and (not framed or b.lift >= 1.0)
	u.wake()
	if mode == "rock":
		if b.salvo > 0:
			b.raise = GunLay.HOLD          # 一輪打完之前不放下來
			b.salvo_tick -= dt
			if b.salvo_tick > 0.0:
				return
			b.salvo_tick = float(s.get("st", 0.3))
			b.salvo -= 1
			var m := _muzzle(u, b)
			var dir := GunLay.bore(b.muzzle)
			if framed:
				t = _fall_point(b, base, exact, scatter * blind, d * STRAY)
				dir = dir.rotated(Vector3.UP, clampf(angle_difference(atan2(dir.x, dir.z), _toward(u, b, t)), -STRAY, STRAY))
			_loose(u, m, dir, t, mode, false, he)
			_roll(b, not framed or b.salvo == 0)
			ai.fx.smoke(m, 8, 1.4, Color(0.8, 0.78, 0.72), 3.0, 1.0, 1.6, 0.9)
			b.next_barrel()
			if b.salvo == 0:
				b.cooldown = float(s.cd) * slow * (1.0 if u.is_static else crowd) if Spec.role_ok(u, "feed") else 1e9      # 後方的火箭陣地離戰場很遠，前線多熱鬧都不影響裝填
				_used(u, b)
				ai.prey.again(b)
			return
		if b.cooldown < GunLay.LEAD:       # 快裝好了：抬起來
			b.raise = GunLay.HOLD
		if b.cooldown < 4.0 and not b.warned and d < 60.0:
			b.warned = true
			ai.combat.noted.emit(_muzzle(u, b) + Vector3(0, 2, 0), "火箭砲裝填完成", "r")
		if b.cooldown <= 0.0 and aimed and (not u.is_static or _my_turn(b)):
			b.salvo = int(s.get("salvo", 6))
			b.salvo_tick = 0.0
			b.warned = false
			if ai.prey.at(b).distance_to(ai.combat.player.pos) < DANGER:
				ai.combat.announced.emit("火箭齊射來襲")
				Sound.i.alert("howl", 0.32)
		return
	b.raise = GunLay.HOLD
	if b.cooldown < 1.5 and not b.warned and d < 60.0:
		b.warned = true
		ai.combat.noted.emit(_muzzle(u, b) + Vector3(0, 1.5, 0), "海岸砲裝填" if mode == "coast" else str(s.get("wl", "迫擊砲裝填")), "y")
	var go := b.cooldown <= 0.0 and aimed
	var m := _muzzle(u, b)
	var dir := GunLay.bore(b.muzzle)
	if mode == "coast":                # 齊射要等大家
		if go and not _clears(m, dir, GunLay.fall(m, dir, t)):      # 彈道被地形擋住：換一個落點再試。一直擋住的，別門就不等它
			go = false
			b.cooldown = 0.8
			b.mem.shut = int(b.mem.get("shut", 0)) + 1
			var flat := Vector2(dir.x, dir.z).length()
			for k in TRIES:            # 換的落點先算過彈道過得去再轉砲：隨便抽的話，朝灘頭打的時候常常連抽幾個都在崖後面，別門就先打了
				_roll(b)
				var q := _fall_point(b, base, exact, scatter * blind if blind > 1.0 else 0.0, INF, Scatter.spread(mode, _dice(b), scatter))
				var to := Vector2(q.x - m.x, q.z - m.z).normalized() * flat
				if _clears(m, Vector3(to.x, dir.y, to.y), q):
					break
		elif go:
			b.mem.shut = 0
		go = ai.coast.may_fire(u, b.cooldown if int(b.mem.get("shut", 0)) < BLOCKED else INF, go)
	if not go:
		return
	var shell := _loose(u, m, dir, t, mode, true, he)
	if shell == null:                  # 砲管壓得低的海岸砲被地形擋住，或目標比砲管指的還高：等一下再試（和直射砲看不到目標時一樣）
		b.cooldown = 0.8
		_roll(b)
		return
	b.warned = false
	t = GunLay.fall(m, dir, t)
	if mode == "mort":
		b.cooldown = float(s.cd) * slow * feed * randf_range(0.9, 1.2) * crowd
		Sound.i.cannon(m, 0.7)
		ai.combat.noted.emit(t + Vector3(0, 1, 0), str(s.get("lbl", "迫擊砲落點")), "r")
	else:
		b.cooldown = float(s.cd) * slow * feed * (ai.coast.pace if ai.coast.led() else randf_range(0.95, 1.25)) * 1.3 * ai.coast.feed(u)
		ai.coast.fired(u)
		Sound.i.artillery(m, 1.6)
		ai.combat.noted.emit(t + Vector3(0, 1, 0), "海岸砲落點", "r")
	Gunfire.lob(ai.fx, m, dir, Gunfire.lob_style(s))
	_roll(b)
	_used(u, b)
	ai.prey.again(b)

const DANGER := 60.0             # 火箭齊射的目標離座機這麼近才警告
const TRIES := 8                  # 彈道被擋住時，最多抽幾個落點來挑
const BLOCKED := 3                # 海岸砲連續幾次彈道被地形擋住，就算它現在打不到
const AIMED_FRAME := 0.05        # 火箭車靠整台車對準，差多少弧度以內就算（3 度）
const STRAY := 0.05              # 火箭離開發射框之後最多往旁邊飛歪幾弧度；散布多出來的部分變成打遠或打近

## 砲管現在朝哪個方位。車子停在坡上會歪，砲管的方位就和車身算出來的不一樣，所以拿砲口節點量
func _bearing_of(u: Unit, b: EnemyAI.Brain) -> float:
	if u.is_static or b.muzzle == null:
		return u.aim_yaw
	var dir := GunLay.bore(b.muzzle)
	return atan2(dir.x, dir.z)

## 從砲的轉軸看過去，at 在哪個方位
func _toward(u: Unit, b: EnemyAI.Brain, at: Vector3) -> float:
	var from := b.turret.global_position if b.turret and not u.data.get("rkF") is Array else u.pos
	return atan2(at.x - from.x, at.z - from.z)

## 把砲轉到 want 這個方位，回傳還差多少弧度。海岸砲廓只轉得到射口的邊
func _turn_to(u: Unit, b: EnemyAI.Brain, want: float, turn: float, dt: float) -> float:
	if u.data.get("rkF") is Array:
		b.mem.turn = angle_difference(_bearing_of(u, b), want)      # 整台車要轉多少，交給 driving.gd
		return b.mem.turn
	if b.spec.get("arc") != null:
		var f := _facing(u, b)
		want = f + clampf(angle_difference(f, want), -float(b.spec.arc), float(b.spec.arc))
	u.aim_yaw = rotate_toward(u.aim_yaw, u.aim_yaw + angle_difference(_bearing_of(u, b), want), turn * dt)
	_clamp_arc(u, b)
	return angle_difference(_bearing_of(u, b), want)

## 曲射砲打一發：砲彈沿著 dir 飛，落在那個方位上和 t 一樣遠的地方。打不到回傳 null
func _loose(u: Unit, m: Vector3, dir: Vector3, t: Vector3, mode: String, big: bool, he: Array) -> Rockets.Shell:
	var to := GunLay.fall(m, dir, t)
	var far := Vector2(to.x - m.x, to.z - m.z).length()
	if mode == "coast" and not _clears(m, dir, to):
		return null
	return ai.rockets.lob(u, m, dir, to, GunLay.hang(mode, far), big, float(he[0]), float(he[1]))

## 海岸砲的彈道很低：半路會不會先撞到山坡
func _clears(m: Vector3, dir: Vector3, to: Vector3) -> bool:
	var far := Vector2(to.x - m.x, to.z - m.z).length()
	var rise := far * dir.y / maxf(Vector2(dir.x, dir.z).length(), 0.01)
	var s := 6.0
	while s < far - 6.0:
		var k := s / far
		if m.y + rise * k - (rise - (to.y - m.y)) * k * k < Gfx.height(lerpf(m.x, to.x, k), lerpf(m.z, to.z, k)):
			return false
		s += 6.0
	return true

## 火箭陣地輪流齊射：同一個陣地的幾門一起打算一輪，下一輪（不管哪個陣地）至少隔 SPREAD 秒，中間是玩家的喘息時間
const SPREAD := 60.0
const LOST := 5.0                # 這麼久沒有座標，再收到就要重新算諸元
var _battery: Squad
var _volley := -1e9

func _my_turn(b: EnemyAI.Brain) -> bool:
	if ai.now() - _volley < 8.0 and _battery == b.squad:
		return true
	if ai.now() - _volley < SPREAD:
		return false
	_battery = b.squad
	_volley = ai.now()
	return true

## 迫擊砲預先標定過的點：灘頭通往內陸的谷口是必經之路，開戰前就試射量好諸元，所以特別準（照舊版：散布 3 公尺）
func _registered(at: Vector3) -> bool:
	for g: Array in MapGeo.draws:
		var x := float(g[0])
		if Vector2(at.x - x, at.z - MapGeo.cliff(x)).length() < 14.0:
			return true
	return false

## 下一發的提前量和散布先抽好，砲才來得及轉過去對準。打完一發叫一次；lead＝連提前量也重抽
func _roll(b: EnemyAI.Brain, lead := true) -> void:
	if lead or not b.mem.has("ahead"):
		b.mem.ahead = randf_range(0.4, 1.4)
	b.mem.miss = Vector2(randf(), randf() * TAU)      # 偏多遠（散布的幾成）、往哪一邊
	b.mem.dice = Scatter.roll()
	b.mem.jam = Vector2.from_angle(randf() * TAU) * randf_range(3.0, 5.0)
	if b.salvo == 0:                   # 一輪齊射照同一個座標打
		b.mem.vague = Spotting.roll()

## 普通通報這一次的座標偏到哪裡（spotting.gd）
func _vague(b: EnemyAI.Brain) -> Vector2:
	if not b.mem.has("vague"):
		b.mem.vague = Spotting.roll()
	return b.mem.vague

## 這一發的橢圓散布抽到多少（scatter.gd）
func _dice(b: EnemyAI.Brain) -> Vector2:
	if not b.mem.has("dice"):
		_roll(b)
	return b.mem.dice

## 看得到目標就抓提前量
func _lead(b: EnemyAI.Brain, base: Vector3, exact: bool) -> Vector3:
	if not b.mem.has("ahead"):
		_roll(b)
	return base + (ai.prey.vel(b) * float(b.mem.ahead) if exact else Vector3.ZERO)

## 這一發的落點：提前量加上散布。scatter＝圓的散布半徑，side＝往左右最多偏幾公尺，超過的變成打遠或打近（偏離目標的距離一樣）；
## off＝砲本身的橢圓散布，往右、往遠幾公尺（scatter.gd）
func _fall_point(b: EnemyAI.Brain, base: Vector3, exact: bool, scatter: float, side := INF, off := Vector2.ZERO) -> Vector3:
	var t := _lead(b, base, exact)
	if Progress.has("mY"):               # 電子反制網：落點偏移 3～5 公尺
		t += Vector3(b.mem.jam.x, 0, b.mem.jam.y)
	var miss: Vector2 = b.mem.miss
	var r := miss.x * scatter
	var across := clampf(sin(miss.y) * r, -side, side)
	var along := sqrt(maxf(0.0, r * r - across * across)) * signf(cos(miss.y))
	var from := b.muzzle.global_position if b.muzzle else t
	var line := Vector2(t.x - from.x, t.z - from.z).normalized()
	t.x += line.x * along + line.y * across
	t.z += line.y * along - line.x * across
	t = Scatter.fall(from, t, off)
	t.y = Gfx.height(t.x, t.z)
	return t

## 直射砲與機關砲：轉過去、算提前量、等裝填、開火。s 規格（平時就是單位的規格表，榴彈砲平射時是 Spec.DIRECT）、turn 轉速
func _gun(u: Unit, b: EnemyAI.Brain, s: Dictionary, dt: float, d: float, bearing: float, turn: float) -> void:
	var auto := str(s.get("mode", "")) == "auto"
	var rng := ai.prey.reach(u, b, float(s.get("rng", 0)))
	if not b.hot() or d > rng + 15.0:
		return
	if not _in_arc(u, b, bearing):
		_clamp_arc(u, b)
		return
	var tp := _spot(b)
	if b.foe == null and not Spec.direct(u).is_empty():
		tp.y += OVER_BELLY
	var eye := _eye(u, b)
	var feed := _feed(u)
	var crowd := _crowd(b)
	var big: bool = s.get("big", false)
	var t := tp + ai.prey.vel(b) * (d / float(s.spd)) * randf_range(0.3, 0.9)
	var at := b.turret.global_position if b.turret else u.pos       # PaK 40 會往旁邊挪：砲架轉到哪、對準了沒，都從砲現在的位置算
	_lay(u, b, atan2(tp.x - at.x, tp.z - at.z), turn, dt)
	u.aim_at(t, turn, dt)
	_clamp_arc(u, b)
	if big or auto:
		u.pitch = maxf(u.pitch, -float(s.get("dn", 0.15)))      # dn＝砲口最低能壓幾弧度（Opel 要掃得過自己的車頂）
	var off := absf(angle_difference(u.aim_yaw, atan2(t.x - at.x, t.z - at.z)))
	b.cooldown -= dt
	if d > rng:
		return
	if b.cooldown < 1.3 and not b.warned and off < 0.4:
		b.warned = true
		if b.foe == null:                  # 瞄的是友軍就不用警告座機
			ai.combat.noted.emit(_muzzle(u, b), "反戰車砲瞄準" if big else "瞄準中", "r" if big else "y")
	var m := _muzzle(u, b)
	if auto:
		if b.cooldown > 0.0 or off > 0.12:
			return
		b.tick -= dt
		if b.tick > 0.0:
			return
		b.tick = float(s.get("mt", 0.15))
		if b.clip < 0:
			b.clip = int(s.get("clip", 6))
		b.clip -= 1
		ai.shots.fire(u, m, t, float(s.sp) * _smoke(u) * (1.0 if eye else 3.0), float(s.spd), float(s.pen), float(s.dmg))
		Gunfire.sound(m, Gunfire.tier(float(s.dmg), false))
		b.next_barrel()
		if b.clip <= 0:
			b.clip = int(s.get("clip", 6))
			b.cooldown = float(s.cd) * feed * crowd
			b.warned = false
			_used(u, b)
		return
	if b.cooldown <= 0.0 and off < (0.06 if big else 0.1):
		if d > 60.0 and not ai.prey.sees(b, m, tp):
			b.cooldown = 0.8
			return
		b.cooldown = float(s.cd) * feed * randf_range(0.9, 1.15) * crowd
		b.warned = false
		# 十幾秒才一發的重榴彈砲平射時瞄車體正中央，不賭手臂這種小目標；裝填快的砲才輪流挑部位打
		if b.foe == null:
			b.aim_part = "hull" if not Spec.direct(u).is_empty() else _next_spot(m)
		var burst: Array = s.get("burst", [3.0, 0.0])       # 榴彈平射：[爆風半徑, 爆風傷害]
		ai.shots.fire(u, m, t, float(s.sp) * _smoke(u) * (1.0 if eye else 3.0), float(s.spd), float(s.pen), float(s.dmg), true, float(burst[1]), 0.0, float(burst[0]))
		Gunfire.sound(m, Gunfire.HEAVY if s.has("burst") else Gunfire.tier(float(s.dmg), true))
		if float(s.get("har", 0)) < 100.0:
			u.recoil = 1.5 if big else 1.1
		if s.has("shift"):
			b.shots += 1
			if b.shots % 2 == 0:
				b.shift_to = clampf(b.shift_at + (-1.0 if randf() < 0.5 else 1.0) * randf_range(3.0, float(s.shift)), -float(s.shift), float(s.shift))
				ai.combat.noted.emit(m + Vector3(0, 1.5, 0), "換陣地", "y")
		if u.pos.distance_to(ai.combat.player.pos) < 50.0:
			ai.combat.shaken.emit(0.1)
		_used(u, b)

## 裝填快的砲下一發瞄哪個部位：只挑露出來的。座機半身在樹籬後面，就打露在上面的，不會一直往樹籬上打；
## 整台都被擋住才照樣挑一個，把遮蔽物轟開。中心和往下 0.3 公尺都看得到才算露出來，免得剛好擦到樹籬頂
const SPOTS: Array[String] = ["hull", "plL", "plR", "legL", "legR", "gat", "cannon", "plF"]

func _next_spot(m: Vector3) -> String:
	var me := ai.combat.player
	var open := SPOTS.filter(func(k: String) -> bool:
		var q: Part = me.parts.get(k)
		return q != null and q.works() and ai.line_of_sight(m, q.center()) and ai.line_of_sight(m, q.center() - Vector3(0, 0.3, 0)))
	if open.is_empty():
		return SPOTS[randi() % SPOTS.size()]
	return open[randi() % open.size()]

## 噴火載具：30 公尺內往目標噴，一次噴 2.5 秒、停 2 秒（泵浦補壓）
func _flame(u: Unit, b: EnemyAI.Brain, dt: float, d: float) -> void:
	if not Spec.armed(u, b.reserve) or not b.hot() or b.foe == null and ai.is_safe():
		return
	var tp := ai.prey.center(b)
	var off := u.aim_at(tp, float(b.spec.get("tr", 0)) if Spec.role_ok(u, "tur") else 0.0, dt)
	u.pitch = maxf(u.pitch, 0.05)
	b.burst -= dt
	if b.burst < -2.0:
		b.burst = 2.5
	if d < float(b.spec.get("rng", 30)) and off < 0.25 and b.burst > 0.0:
		var m := _muzzle(u, b)
		var line := tp - m
		for i in 3:
			var q := m + line * randf()
			q.y += sin(PI * (q.distance_to(m) / maxf(line.length(), 0.01))) * 1.2
			ai.fx.fire(q, 0.9)
		b.tick -= dt
		if b.tick <= 0.0:
			b.tick = 0.22
			ai.shots.fire(u, m, tp, 0.05, 32.0, 60.0, 3.0, false, 0.0, 1.6, 3.0, false, false)
			Sound.i.play("flame", 0.4, 1.0, m)
			if not b.warned and b.foe == null:
				b.warned = true
				ai.combat.noted.emit(m, "噴火", "r")
	else:
		b.warned = false
