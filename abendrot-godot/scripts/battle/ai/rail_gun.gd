class_name RailGun
extends RefCounted
## 陵寢列車砲（28 公分 K5）：開場從路塹沿鐵軌慢慢開到轉車台正中央，停穩之後整台砲車連同會轉的鋼梁一起轉向目標，全方位射擊。
## 為什麼要有（主人 2026-12-27：「好像一直都沒有受到列車砲攻擊」）：它停在地圖北端，原本的射程只有 900 公尺，灘頭（約 1,640 公尺）、科勒維（約 1,380）、
## 地圖中段（剛好 900 多）全部打不到；就算進了射程，裝填又跟著附近交戰的敵人數一起變慢，常常兩分鐘才一發。不是射界問題，原本根本沒有射界限制。
## 依據：真的 K5 砲身在車上只能左右擺 1 度，要打別的方向就開上 Vögele 轉車台，連車一起轉。
## 座標和其他砲兵一樣（主人 2026-12-29：「列車砲也吃普通通報」，取代先前「只認偵察機」）：普通通報就會打，但打得散、裝填更久；
##   機場派來的偵察機（battle/gun_recon.gd）或別的觀測單位在觀測彈著時才打得準（spotting.gd）。座機還在海灘的水邊時不打。
## 轉向架被打壞：不能走也不能轉，等於廢了（停在原地，不開火，機場也不再派偵察機）。砲身被打掉就是喪失戰鬥能力。
## 陣地的配套設施打得壞（theater.gd 看著，擺放在 tools/map/gunsite.py）：發電機房沒了，轉車台只剩車上那台小發電機，轉得很慢；彈體庫、裝藥庫沒了，每一發要等更久。
##   依據：K5 車上本來就有一台發電機；真的陣地旁邊有好幾座彈藥庫。所以是變慢，不是停擺。
## 地圖沒有轉車台的資料（MapGeo.turntable、gun_track）時不接手，照原本的規則停在原地打（gunnery.gd）。
## 射程、安全距離、裝填、爆風、散布都讀規格表（b.spec，正本在舊版 mobile.js）；下面的常數是上了轉車台才有的部分。

const SPEED := 2.5               # 開往轉車台的速度（公尺／秒）
const START := 0.3               # 起步每秒加速多少：兩百多噸，八秒多才到全速
const BRAKE := 0.2               # 煞車每秒減多少（從全速到停要滑 15 公尺）
const LOCK := 4.0                # 停穩之後把砲車固定在鋼梁上的時間
const TURN := deg_to_rad(4.0)    # 轉車台每秒轉幾度。史實更慢（一圈好幾分鐘），太慢的話偵察機在的時間轉不到位；4 度＝轉半圈 45 秒
const TURN_WEAK := deg_to_rad(1.0)      # 發電機房被打掉之後每秒轉幾度：轉半圈要三分鐘，偵察機待不了那麼久，繞到它側面、背後就安全得多
const SCARCE := 1.6             # 彈體庫、裝藥庫每少一座，裝填時間乘幾倍
const TURN_UP := deg_to_rad(1.2) # 轉動起步與停下的快慢（每秒每秒幾度）
const AIMED := deg_to_rad(0.6)   # 差多少度以內算對準
const LAY := deg_to_rad(50.0)    # 射擊仰角（K5 的最大仰角）
const REST := deg_to_rad(12.0)   # 行駛與裝填時砲身放低的角度
const RAISE := deg_to_rad(4.0)   # 高低機每秒幾度
const FLIGHT := 11.0             # 砲彈最多飛幾秒。照拋物線從一千多公尺外打過來要 20 秒，紅圈裡早就沒人了；看不到砲口的距離把前段省掉
const LEAD := 40.0               # 目標在走時，提前量最多幾公尺
const RAIL := 0.32               # 軌面比地面高多少
const AXLE := 7.9                # 前後轉向架的中心離車中心多遠
const HOME := 12.5               # 起點至少離路線的頭這麼遠：半節車十一公尺，配置點就在鐵軌的盡頭，不往前挪的話車尾會壓在止衝擋上、掛在鐵軌外面
const CAR := AABB(Vector3(-1.63, 0, -10.98), Vector3(3.26, 7, 21.96))      # 車身的範圍（擋路用）
const KICK := 1.1                # 砲身後座退多遠（公尺）

var ai: EnemyAI
var unit: Unit                   # 接手的那一台；沒有就是 null
var phase := ""                  # roll 開往轉車台、lock 停穩固定、ready 到定位、stuck 轉向架壞了
var at := 0.0                    # 車中心走到路線的第幾公尺
var speed := 0.0
var reload := 6.0                # 還要幾秒裝填好
var shots := 0                   # 打了幾發
var power := true                # 陣地的發電機房還在（theater.gd 設定）
var short := 0                   # 彈體庫、裝藥庫少了幾座（theater.gd 設定）
var marks := FallMark.new()
var bridge: Node3D               # 會轉的鋼梁橋
var _runners := Rolling.new()    # 橋兩端在環形軌上滾的走行輪
var _looked := false
var _path := PackedVector2Array()
var _run := PackedFloat32Array() # 每個點離起點多遠
var _face := 1.0                 # 砲口朝行進方向是 1，朝後是 -1
var _center := Vector2.ZERO
var _radius := 0.0
var _deck := 0.0                 # 轉車台上的軌面高度
var _lock := 0.0
var _turning := 0.0              # 現在每秒轉幾弧度
var _elev := REST
var _cradle: Node3D              # 砲身的俯仰軸
var _barrel: Node3D
var _barrel_z := 0.0
var _kick := 0.0
var _vague := Spotting.roll()    # 普通通報時，這一發的座標偏到哪裡
var _pace := Vector3.ZERO        # 目標走動的速度（平滑過）
var _ahead := 0.6                # 這一發抓幾成的提前量

func owns(u: Unit) -> bool:
	return unit != null and u == unit

## 到定位、砲和轉向架都還能用：機場才會派偵察機
func ready() -> bool:
	return phase == "ready" and unit.alive

## 還能打的列車砲在場上（開過來的路上也算）
func working() -> bool:
	return unit != null and is_instance_valid(unit) and unit.alive and phase != "stuck"

## 開發測試用：直接放到轉車台上，不等它慢慢開
func skip_ride() -> void:
	_enlist()
	if phase == "roll" or phase == "lock":
		at = _run[-1]
		speed = 0.0
		phase = "ready"
		_settle()

## 每幀（enemy_ai.gd 呼叫；不受遠處單位降低更新頻率影響，隔著整張地圖也照樣轉得順）
func tick(dt: float) -> void:
	marks.step(ai.rockets)
	_enlist()
	if unit == null or not is_instance_valid(unit):
		return
	var player := ai.combat.player
	if unit.pos.distance_to(player.pos) < 20.0 and not player.riding():      # 車身二十多公尺長：整節都要擋路，開過來、轉過來都會把座機往外推
		Mover._obb_push(player, 1.5, _root().global_transform, CAR)
	_recoil(dt)
	if not unit.alive:
		return
	if phase != "stuck" and not Spec.role_ok(unit, "trk"):
		phase = "stuck"
		ai.combat.announced.emit("陵寢列車砲轉向架炸斷　無法再轉向射擊")
	match phase:
		"roll", "stuck":
			if not player.riding():          # 座機還在登陸艇上（開場過場）時不動
				_drive(dt)
		"lock":
			_lock -= dt
			if _lock <= 0.0:
				phase = "ready"
				ai.combat.announced.emit("陵寢列車砲開上轉車台　可以全方位射擊")
		"ready":
			_serve(dt)

# ───────────── 鐵軌 ─────────────

func _enlist() -> void:
	if _looked:
		return
	_looked = true
	if MapGeo.turntable.size() < 3 or MapGeo.gun_track.size() < 2:
		return
	for u in ai.combat.units:
		if u.alive and str(u.data.get("mid", "")) == "ms":
			unit = u
			break
	if unit == null:
		return
	for q: Array in MapGeo.gun_track:
		_path.append(Vector2(q[0], q[1]))
	_run.append(0.0)
	for i in range(1, _path.size()):
		_run.append(_run[i - 1] + _path[i].distance_to(_path[i - 1]))
	_center = Vector2(MapGeo.turntable[0], MapGeo.turntable[1])
	_radius = float(MapGeo.turntable[2])
	# 轉車台上的軌面和進來的鐵軌同高：量環形軌外面一點的地面，不量正中央（萬一地圖把圓坑挖低，正中央是坑底）
	var edge := _on_track(_run[-1] - _radius - 1.0)
	_deck = Gfx.height(edge.x, edge.y) + RAIL
	at = minf(maxf(_nearest(Vector2(unit.pos.x, unit.pos.z)), HOME), _run[-1])
	var way := _on_track(at + AXLE) - _on_track(at - AXLE)
	_face = 1.0 if absf(angle_difference(unit.yaw, atan2(way.x, way.y))) < PI / 2.0 else -1.0
	unit.floor_at = func(_x: float, _z: float) -> float: return unit.pos.y      # 高度由這裡決定（鐵軌面），不是腳下的地面
	var barrel: Array = (unit.parts["gun"] as Part).meshes if unit.parts.has("gun") else []
	if not barrel.is_empty():
		_barrel = barrel[0]
		_barrel_z = _barrel.position.z
		_cradle = _barrel.get_parent() as Node3D
		_cradle.rotation.x = -_elev
	_build_bridge()
	phase = "roll"
	_settle()

func _root() -> Node3D:
	return unit.get_node(unit.data.root) as Node3D

## 路線上第 s 公尺的位置；超出兩端就沿著頭尾的方向延伸（車有前後兩組轉向架，車中心在端點時一定有一組在外面）
func _on_track(s: float) -> Vector2:
	var i := 1
	while i < _run.size() - 1 and _run[i] < s:
		i += 1
	return _path[i - 1] + (_path[i] - _path[i - 1]).normalized() * (s - _run[i - 1])

func _nearest(p: Vector2) -> float:
	var best := 0.0
	var far := INF
	for i in range(1, _path.size()):
		var q := Geometry2D.get_closest_point_to_segment(p, _path[i - 1], _path[i])
		if q.distance_to(p) < far:
			far = q.distance_to(p)
			best = _run[i - 1] + q.distance_to(_path[i - 1])
	return best

## 那一點的軌面高度：前後各兩公尺平均（一組轉向架有好幾根軸，不會跟著一個小坑上下）
func _rail_height(s: float) -> float:
	var sum := 0.0
	for o: float in [-2.0, 0.0, 2.0]:
		var p := _on_track(s + o)
		sum += _deck if p.distance_to(_center) < _radius else Gfx.height(p.x, p.y) + RAIL
	return sum / 3.0

## 照前後兩組轉向架在鐵軌上的位置擺車：方向、前後高低都跟著軌道
func _settle() -> void:
	var f := _on_track(at + AXLE * _face)
	var r := _on_track(at - AXLE * _face)
	var hf := _rail_height(at + AXLE * _face)
	var hr := _rail_height(at - AXLE * _face)
	unit.last_pos = unit.pos
	unit.pos = Vector3((f.x + r.x) / 2.0, (hf + hr) / 2.0, (f.y + r.y) / 2.0)
	unit.yaw = atan2(f.x - r.x, f.y - r.y)
	unit.aim_yaw = unit.yaw
	_root().rotation.x = -atan2(hf - hr, f.distance_to(r))
	unit.wake()                      # 規格上是固定工事，平常不更新姿勢

func _drive(dt: float) -> void:
	var left := _run[-1] - at
	var want := minf(SPEED, maxf(sqrt(2.0 * BRAKE * maxf(left, 0.0)), 0.03)) if phase == "roll" else 0.0
	speed = move_toward(speed, want, (START if want > speed else (BRAKE * 1.5 if phase == "roll" else 1.2)) * dt)
	if speed <= 0.0 and phase == "stuck":
		unit.vel = Vector3.ZERO
		return
	at = minf(at + speed * dt, _run[-1])
	if phase == "roll" and _run[-1] - at < 0.003:
		at = _run[-1]
		speed = 0.0
		phase = "lock"
		_lock = LOCK
		Sound.i.play("thump", 0.6, 0.6, unit.pos)
	_settle()
	unit.vel = Vector3(sin(unit.yaw), 0, cos(unit.yaw)) * speed * _face      # 鎖定射擊抓前置量用
	_rumble(dt, speed / SPEED)

# ───────────── 轉車台 ─────────────

## 會轉的鋼梁橋：開場就在，和進來的鐵軌對齊。模型由 tools/blender/turntable.py 產生
func _build_bridge() -> void:
	const FILE := "res://assets/turntable/bridge.res"
	if not ResourceLoader.exists(FILE):
		return
	var mi := MeshInstance3D.new()
	mi.name = "TurntableBridge"
	mi.mesh = load(FILE)
	Gfx.dress(mi, Gfx.surface_material([0, 0, 0, 0, 0, 0, 0, 0]), Gfx.ident_material(Gfx.next_obj(), 0.0))      # 顏色存在頂點上，用不到色票
	ai.world.add_child(mi)
	var way := _path[-1] - _path[-2]
	mi.position = Vector3(_center.x, _deck - RAIL, _center.y)
	mi.rotation.y = atan2(way.x, way.y)
	bridge = mi
	_runners.add(mi, mi)

## 慢慢轉向 bearing（NAN＝不轉，停下來）。回傳還差多少弧度
func _turn(bearing: float, dt: float) -> float:
	var off := 0.0 if is_nan(bearing) else angle_difference(unit.yaw, bearing)
	var want := signf(off) * minf(TURN if power else TURN_WEAK, sqrt(2.0 * TURN_UP * absf(off)))
	_turning = move_toward(_turning, want, TURN_UP * 1.5 * dt)
	if absf(_turning) < 0.0005 and absf(off) < 0.002:
		_turning = 0.0
		return absf(off)
	unit.yaw = wrapf(unit.yaw + _turning * dt, -PI, PI)
	unit.aim_yaw = unit.yaw
	_root().rotation.x = move_toward(_root().rotation.x, 0.0, 0.02 * dt)      # 轉車台是平的
	if bridge:
		bridge.rotation.y = unit.yaw
		_runners.step(bridge.position, unit.yaw)
	unit.wake()
	_rumble(dt, 0.6 * absf(_turning) / TURN)
	return absf(off)

# ───────────── 射擊 ─────────────

func _serve(dt: float) -> void:
	unit.vel = Vector3.ZERO
	reload -= dt / pow(SCARCE, short)      # 庫房被打掉，正在裝的這一發也一起變慢。不看附近有幾台在交戰，沒座標時也照樣裝填
	var b := ai.brain(unit)
	_pace = _pace.lerp(ai.combat.player.vel, minf(1.0, dt * 0.8))
	var aim := Vector3.ZERO
	var me := ai.combat.player.pos
	var live := (ai.reported(true) or ai.spotting.on()) and not ai.is_safe() and me.z >= MapGeo.shore(me.x) + BattleEvents.SHORE_MARGIN
	if live and ai.spotting.on():    # 有人觀測彈著：目標在走就打它前面
		aim = me + (_pace * FLIGHT * _ahead).limit_length(LEAD)
	elif live:
		var off := Spotting.error(_vague, float((b.spec.he as Array)[0]))
		aim = ai.contact.where(true) + Vector3(off.x, 0, off.y)
	if live:
		live = Spec.in_reach(b.spec, Vector2(aim.x - unit.pos.x, aim.z - unit.pos.z).length())
	var left := _turn(atan2(aim.x - unit.pos.x, aim.z - unit.pos.z) if live else NAN, dt)
	var up := LAY if live and reload < (LAY - REST) / RAISE else REST      # 裝填時砲身放低，快裝好才抬起來
	_elev = move_toward(_elev, up, RAISE * dt)
	if _cradle and is_instance_valid(_cradle):
		_cradle.rotation.x = -_elev
	if live and reload <= 0.0 and left < AIMED and _elev >= LAY - 0.001:
		_fire(b, aim)

func _fire(b: EnemyAI.Brain, aim: Vector3) -> void:
	var s := b.spec
	var he: Array = s.get("he", [16.0, 120.0])
	var from := ai.gunnery._muzzle(unit, b)
	ai.gunnery._roll(b)
	var to := ai.gunnery._fall_point(b, Vector3(aim.x, 0, aim.z), false, 0.0, INF, Scatter.spread("rail", ai.gunnery._dice(b), float(s.get("sc", 16))))
	reload = float(s.get("cd", 45.0)) * (1.0 if ai.spotting.on() else Spotting.SLOW) * ai.gunnery._feed(unit) * randf_range(0.9, 1.15)
	_ahead = randf_range(0.3, 1.0)
	_vague = Spotting.roll()
	shots += 1
	var shell := ai.rockets.launch(unit, from, to, LAY, true, float(he[0]), float(he[1]))
	# 發射的公式沒有把砲口和落點的高低差算準（砲口比灘頭高 20 多公尺時會近落十幾公尺，掉在紅圈外面）：照拋物線重算初速
	var flat := Vector2(to.x - from.x, to.z - from.z)
	var time := flat.length() / (sqrt(9.8 * flat.length() / sin(2.0 * LAY)) * cos(LAY))
	shell.v = Vector3(flat.x / time, (to.y - from.y) / time + 4.9 * time, flat.y / time)
	var skip := maxf(0.0, time - FLIGHT)
	shell.p += shell.v * skip + Vector3(0, -4.9 * skip * skip, 0)
	shell.v.y -= 9.8 * skip
	marks.add(shell, to, float(he[0]), ai.fx)
	_kick = 1.0
	unit.wake()
	var dir := (_barrel.global_transform.basis.z if _barrel and is_instance_valid(_barrel) else Vector3.UP).normalized()
	Gunfire.lob(ai.fx, from, dir, Gunfire.lob_style(s))
	Sound.i.artillery(from, 1.8)
	ai.combat.noted.emit(to + Vector3(0, 1, 0), str(s.get("lbl", "列車砲落點")), "r")
	ai.combat.announced.emit("陵寢列車砲開火：注意地上的紅圈")
	ai.gunnery._used(unit, b)

## 砲身後座：一下退到底，再慢慢推回去
func _recoil(dt: float) -> void:
	if _kick <= 0.0 or _barrel == null or not is_instance_valid(_barrel) or not unit.alive:
		return
	_kick = maxf(0.0, _kick - dt / 2.6)
	_barrel.position.z = _barrel_z - KICK / 2.0 * _kick * _kick      # 模型放大兩倍，所以除以 2

## 車輪在鐵軌上滾動的聲響：越快越大聲、越尖
func _rumble(dt: float, k: float) -> void:
	if k >= 0.05:
		Sound.i.engine(unit.get_instance_id(), "roll", minf(1.0, k), lerpf(0.6, 0.9, minf(1.0, k)), unit.pos, dt)
