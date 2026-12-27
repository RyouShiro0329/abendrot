class_name Targeting
extends RefCounted
## 鎖定目標與部位選擇（照舊版）：自動鎖定預設開啟，可以解除；鎖定後可以換目標、換要打的部位。
## 直接點畫面上的敵人（player_control.gd 的 tap）150 公尺內都能鎖，鎖住之後跑出 170 公尺才放掉（主人 2026-12-26）。
## 其他方式鎖的：目標跑出 140 公尺、被擊毀、失去戰力、起火等著殉爆或正在墜落，就馬上換下一個（主人 2026-12-26；舊版會在殘骸上停 1.8 秒）；附近沒有別的敵人就放掉鎖定。
## 自動找的候選是 100 公尺內、正在交戰或 70 公尺內的敵人；自己按鍵換目標、重新鎖定時 120 公尺內都算。優先選砲口方向上最近的。
## 鎖到碉堡、砲廓這種外殼打不穿的，看得到射口就自動瞄裡面的砲（scout；弱點怎麼挑在 battle/weak_spot.gd），看不到才瞄外殼；玩家自己挑的部位不會被改掉。
## 瞄著的部位被打掉：自動換到下一個還活著、看得到、打得穿的部位（WeakSpot.next），不是退回車體正中央——那個點常常就在剛打掉的部位後面，
## 看起來就像一直打同一個壞掉的地方（主人 2026-12-27）。
## 自由瞄準在 player_control.gd 與 world/camera_rig.gd；第一人稱舊版已拿掉，不搬。

const PICK := 150.0              # 直接點敵人最遠鎖多遠
const KEEP := 140.0              # 鎖住之後超過這個距離就放掉
const KEEP_PICKED := 170.0       # 自己點的多留 20 公尺，才不會走兩步就掉

var combat: Combat
var ai: EnemyAI
var auto := true                 # 自動鎖定
var foe: Unit
var part_key := "hull"
var _picked: Unit                # 自己點的那一台
var no_spot := false             # 鎖著打不穿的工事，而且從這裡看不到任何弱點（準星下面提示用）
var _manual := false             # 現在這個部位是玩家自己挑的
var _after := false              # 這台已經有瞄著的部位被打掉了：之後都由 scout 挑下一個（直到換目標或玩家自己挑）
var _spot := Vector3.INF         # 弱點的瞄準點（相對 _spot_key 那個部位的第一塊模型）；INF＝照部位自己的瞄準點
var _spot_key := ""
var _scout_wait := 0.0
var _misses := 0                 # 連續幾次看不到現在瞄的弱點
var _rise := 0                   # 連續幾次看到比現在更值得打的部位
var _dropped := {}               # 剛才瞄著、後來看不到的部位 → 還有幾秒不換回去
var _drops := {}                 # 站在差不多同一個地方，每個部位放掉過幾次
var _stood := Vector3.INF        # 站在哪裡（走開了，看得到什麼就不一樣，上面兩個都重算）
const SCOUT := 0.25              # 每隔幾秒找一次弱點
const STAY := 3.0                # 看不到而放掉的部位，過這麼久才會再自動換回去；同一個地方又放掉一次就加倍，最多 12 秒
const MOVED := 4.0               # 走開這麼多公尺，算是換了位置

## manual＝玩家自己按的
func _candidates(player: Unit, facing: float, manual := false) -> Array[Unit]:
	var list: Array[Unit] = []
	for u in combat.units:
		var d := u.pos.distance_to(player.pos)
		var b := ai.brain(u) if ai else null
		if u.in_fight() and (d < 120.0 if manual else d < 100.0 and ((b and b.squad.fighting) or d < 70.0)):
			list.append(u)
	list.sort_custom(func(a: Unit, b: Unit): return _score(a, player, facing) < _score(b, player, facing))
	return list

func _score(u: Unit, player: Unit, facing: float) -> float:
	var to := u.pos - player.pos
	var off := absf(angle_difference(facing, atan2(to.x, to.z)))
	return off * 90.0 + to.length() * 0.35 + (400.0 if off > 0.75 else 0.0)   # 舊版 aimScore：優先鏡頭正前方

## 每幀呼叫。force＝一定重新找
func update(player: Unit, facing: float, force := false) -> void:
	var lost := foe == null or not is_instance_valid(foe) or not foe.in_fight() or foe.pos.distance_to(player.pos) >= (KEEP_PICKED if foe == _picked else KEEP)
	if not auto:
		if lost:
			foe = null
			part_key = "hull"
		return
	if not force and not lost:
		_fix_part()
		return
	var list := _candidates(player, facing, force)
	_lock(list[0] if not list.is_empty() else null)

## 玩家直接點了這一台的這個部位
func pick(u: Unit, key: String) -> void:
	_lock(u, key)
	_picked = u
	_manual = key != "hull"        # 點在外殼上還是可以自動換成射口裡的砲

## 換下一個目標
func next_foe(player: Unit, facing: float) -> void:
	var list := _candidates(player, facing, true)
	if list.is_empty():
		foe = null
		return
	_lock(list[(list.find(foe) + 1) % list.size()])

func _lock(u: Unit, key := "hull") -> void:
	foe = u
	part_key = key
	_manual = false
	_after = false
	_spot = Vector3.INF
	_scout_wait = 0.0
	_misses = 0
	_rise = 0
	_dropped.clear()
	_drops.clear()
	no_spot = false
	_fix_part()

## 換下一個還在的部位
func next_part() -> void:
	if foe == null:
		return
	var keys := _alive_keys()
	if keys.is_empty():
		return
	part_key = keys[(keys.find(part_key) + 1) % keys.size()]
	_manual = true
	_after = false
	_spot = Vector3.INF

func toggle_auto(player: Unit, facing: float) -> void:
	auto = not auto and foe == null        # 自動鎖定關著、但自己點了目標時，這顆鍵是「解除鎖定」
	if auto:
		update(player, facing, true)
	else:
		foe = null
		part_key = "hull"

func _alive_keys() -> Array:
	var keys := []
	for k in foe.parts:
		if (foe.parts[k] as Part).alive:
			keys.append(k)
	return keys

## 選的部位被打掉了：護盾換成同一條腿，否則先回到車體，scout 在同一幀就會挑出下一個該打的
func _fix_part() -> void:
	if foe == null:
		return
	var p: Part = foe.parts.get(part_key)
	if p and p.alive:
		return
	_manual = false
	_after = p != null
	_spot = Vector3.INF
	_scout_wait = 0.0
	_misses = 0
	var keys := _alive_keys()
	var leg := "leg" + part_key.substr(2) if part_key.begins_with("sh") else ""
	part_key = leg if keys.has(leg) else ("hull" if keys.has("hull") else (keys[0] if not keys.is_empty() else "hull"))

## 瞄著的部位打掉之後挑下一個：挑定了就打到它壞掉為止，連續兩次看不到（目標轉身、被擋住）才重挑
func _follow_up(space: PhysicsDirectSpaceState3D, eye: WeakSpot.Eye, speed: float, pen: float, own: Array[RID]) -> void:
	if _spot.is_finite() and WeakSpot.visible(foe, part_key, space, eye, aim_point(), speed, own):
		_misses = 0
		return
	_misses += 1
	if _spot.is_finite() and _misses < 2:
		return
	var got := WeakSpot.next(foe, space, eye, speed, pen, own)
	if not got.is_empty():
		_aim_spot(got)

## 每幀呼叫：鎖著打不穿的工事時找弱點。eye 從哪裡看出去、speed 初速、pen 穿深、own 自己的命中外形
## 換部位要有把握才換，免得在射口邊緣來回跳：看不到現在這個，連續兩次才放掉，放掉的一陣子不換回去；看到更值得打的、或同一個部位要換一個點，也要連續兩次才換過去。
func scout(space: PhysicsDirectSpaceState3D, eye: WeakSpot.Eye, speed: float, pen: float, own: Array[RID], dt: float) -> void:
	if foe == null or not foe.alive:
		no_spot = false
		return
	if not WeakSpot.needed(foe):
		no_spot = false
		_scout_wait -= dt
		if _after and _scout_wait <= 0.0:
			_scout_wait = SCOUT
			_follow_up(space, eye, speed, pen, own)
		return
	if not _stood.is_finite() or _stood.distance_to(eye.pivot) > MOVED:
		_stood = eye.pivot
		_dropped.clear()
		_drops.clear()
	for k: String in _dropped.keys():
		_dropped[k] -= dt
		if _dropped[k] <= 0.0:
			_dropped.erase(k)
	_scout_wait -= dt
	if _scout_wait > 0.0:
		return
	_scout_wait = SCOUT
	var on := part_key != "hull"
	var got := WeakSpot.find(foe, space, eye, speed, pen, own, part_key, aim_point() if on else Vector3.INF, _dropped)
	if _manual:
		no_spot = got.is_empty()
		return
	if on and not got.is_empty() and got.key == part_key:
		# 同一個部位換一個點也要連續兩次：砲開火後座時，瞄著的點會被牆擋住零點幾秒，馬上換就會跳過去又跳回來
		if (got.at as Vector3).distance_to(aim_point()) > 0.15 and _misses == 0:
			_misses = 1
			return
		_misses = 0
		_rise = 0
		no_spot = false
		_aim_spot(got)
	elif on and WeakSpot.visible(foe, part_key, space, eye, aim_point(), speed, own):      # 現在這個還打得到，只是看到更值得打的
		_misses = 0
		_rise = _rise + 1 if not got.is_empty() else 0
		if _rise >= 2:
			_aim_spot(got)
	elif not on and not got.is_empty():
		_aim_spot(got)
	else:
		_rise = 0
		_misses += 1
		if _misses < 2:
			return
		if on:
			_dropped[part_key] = minf(12.0, STAY * pow(2.0, int(_drops.get(part_key, 0))))
			_drops[part_key] = int(_drops.get(part_key, 0)) + 1
		if not got.is_empty():
			_aim_spot(got)
		else:
			no_spot = true
			if on and foe.parts.has("hull"):
				part_key = "hull"
				_spot = Vector3.INF

func _aim_spot(got: Dictionary) -> void:
	_misses = 0
	_rise = 0
	no_spot = false
	part_key = got.key
	_spot_key = got.key
	var p := part()
	_spot = p.meshes[0].global_transform.affine_inverse() * (got.at as Vector3) if not p.meshes.is_empty() and is_instance_valid(p.meshes[0]) else Vector3.INF

## 現在要瞄的點（世界座標）
func aim_point() -> Vector3:
	var p := part()
	if p == null:
		return Vector3.ZERO
	if _spot.is_finite() and part_key == _spot_key and not p.meshes.is_empty() and is_instance_valid(p.meshes[0]) and p.meshes[0].is_inside_tree():
		return p.meshes[0].global_transform * _spot
	return p.aim_point()

func part() -> Part:
	return foe.parts.get(part_key) if foe else null
