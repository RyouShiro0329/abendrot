class_name CraftRun
extends RefCounted
## 一艘登陸艇從開進來到離開的全程：開進來 → 擱淺 → 放跳板 → 戰車自己開下去，或是補給雪橇推上沙灘 → 收跳板倒退 → 掉頭 → 開回外海。
## 中彈的會起火、失去動力：靠近岸邊的停在淺水裡變成殘骸，在外面的慢慢沉下去。座機那艘在下船之後也走同一套離開（battle/landing.gd）。
## 速度照 LCM(6)：最高約 11 節，靠岸前減速。

const CRUISE := 5.5              # 公尺／秒，約 11 節
const TOUCH := 2.6               # 船頭碰到沙灘時的速度
const SLED := 1.3                # 雪橇推出去的速度
const CLEAR := 26.0              # 倒退到離岸這麼遠才掉頭
const SHALLOW := 22.0            # 船頭離岸這麼近，中彈的船才會坐在淺水裡
const SETTLE := 0.09             # 沉下去每秒幾公尺
const AHEAD := 45.0              # 轉砲加上砲彈飛過來要八、九秒：船離中彈的地方還有這麼遠，砲就要開始轉

var battle: Node
var craft: LandingCraft
var tank: AlliedTank             # 船上載的戰車，沒有就是 null（battle/allied_armour.gd）
var x := 0.0
var gap := 0.0                   # 船頭離靠岸點還有幾公尺
var state := "in"                # in 開進來、drop 放跳板、unload 推補給、wait 等、back 倒退、turn 掉頭、away 離開、adrift 失去動力、wreck 殘骸、sink 下沉
var burning := false
var done := false                # 開遠了，可以丟掉
var hit_at := -1.0               # 大約離岸多遠時挨打（負的＝沒被盯上）。砲彈是瓦勒岬的海岸砲真的打過來的（ai/coast_battery.gd），砲台沒了就不會中彈
var incoming: Rockets.Shell      # 正朝這艘船飛過來的那一發
var _t := 0.0
var _clock := randf() * 20.0     # 搖晃的相位，每艘不同
var _v := 0.0                    # 往船頭方向的速度
var _yaw := 0.0
var _pos := Vector3.ZERO
var _sled := 1.0                 # 雪橇在船上的位置（z）
var _puff := 0.0

static func speed(distance: float) -> float:
	return lerpf(TOUCH, CRUISE, clampf(distance / 14.0, 0.0, 1.0))

## 船頭離靠岸點 gap 公尺，t 秒後剩幾公尺
static func after(distance: float, t: float) -> float:
	while t > 0.0 and distance > 0.0:
		var dt := minf(t, 1.0 / 30.0)
		distance -= speed(distance) * dt
		t -= dt
	return maxf(0.0, distance)

## 反過來：t 秒後要剩 distance 公尺，現在離幾公尺
static func before(distance: float, t: float) -> float:
	while t > 0.0:
		var dt := minf(t, 1.0 / 30.0)
		distance += speed(distance) * dt
		t -= dt
	return distance

## 靠岸時船中心的位置：船頭剛好到低潮線
static func berth(at_x: float) -> float:
	return MapGeo.shore(at_x) - 1.0 - LandingCraft.BOW

## 海上的起伏：越靠岸越小，擱淺就不搖了。回傳（上下、俯仰、橫搖）
static func swell(clock: float, distance: float) -> Vector3:
	var k := clampf(distance / 12.0, 0.0, 1.0)
	return Vector3(sin(clock * 1.1) * 0.1, sin(clock * 0.9 + 0.6) * 0.024, sin(clock * 0.7) * 0.032) * k

func _init(owner: Node, boat: LandingCraft, at_x: float, distance: float) -> void:
	battle = owner
	craft = boat
	x = at_x
	gap = distance
	if not craft.is_inside_tree():
		battle.view.world.add_child(craft)
	if gap > 0.0:
		_float()

## 載一輛戰車。戰車跟著船搖，靠岸放下跳板之後自己開走
func carry(what: AlliedTank) -> void:
	tank = what

## 已經擱淺、放下跳板的船（座機那艘）：等 seconds 秒後收跳板離開
func leave_after(seconds: float) -> CraftRun:
	state = "wait"
	_t = seconds
	return self

func _float() -> void:
	var s := CraftRun.swell(_clock, gap)
	_pos = Vector3(x, s.x, CraftRun.berth(x) - gap)
	craft.float_at(_pos, 0.0, s.y, s.z)

## 過場切鏡頭時直接移到別的距離
func jump(distance: float) -> void:
	if state == "in":
		gap = distance
		_float()

## t 秒後船艙中央在哪裡（海岸砲抓前置量用）
func spot(t: float) -> Vector3:
	return Vector3(x, 1.2, CraftRun.berth(x) - CraftRun.after(gap, t))

## 飛過來的那一發掉進船艙了沒
func _shelled() -> void:
	if not battle.rockets.flying(incoming):
		incoming = null
		return
	var p := incoming.p
	if p.y > 2.4 or incoming.v.y > 0.0:
		return
	var hit := Vector2(p.x - x, p.z - craft.position.z).length() < 4.5
	if not hit and p.y > 0.2:
		return
	battle.rockets.spend(incoming)
	incoming = null
	if hit:
		Sound.i.boom(p, 2.2)
		Sound.i.hit(p, Gunfire.HEAVY)
		strike()
	else:                                  # 沒打中：船邊一道水柱
		Sound.i.boom(p, 1.5)
		NavalBlast.geyser(battle.fx, Vector3(p.x, 0.1, p.z), 1.2)

## 中彈：爆炸、起火、引擎停掉
func strike() -> void:
	if burning or state != "in":
		return
	burning = true
	state = "adrift"
	battle.fx.boom(craft.position + Vector3(0, 1.6, -2.0), 2.2)
	battle.fx.splinter(craft.position + Vector3(0, 2.0, -2.0), 26, Color(0.36, 0.38, 0.28), 8.0, 0.24)
	craft.char_black()
	if craft.cargo:
		craft.cargo.visible = false
	if tank:                               # 連人帶車燒掉，沉下去的時候一起不見
		tank.lost()
		tank = null

func step(dt: float) -> void:
	_clock += dt
	_t -= dt
	if burning:
		_burn(dt)
	if incoming:
		_shelled()
	match state:
		"in":
			_v = CraftRun.speed(gap)
			gap -= _v * dt
			if hit_at >= 0.0 and gap < hit_at + AHEAD:
				hit_at = -1.0
				battle.ai.coast.shell(self)
			if gap <= 0.0:
				gap = 0.0
				_aground("drop")
			_float()
			craft.set_wake(_v / CRUISE if state == "in" else 0.0)
		"adrift":                          # 靠慣性再滑一小段，吃水變深、往一邊歪，擱在淺水裡
			_v = maxf(0.0, _v - 1.5 * dt)
			gap = maxf(0.0, gap - _v * dt)
			var sink := 1.0 - _v / CRUISE
			_pos = Vector3(x, -0.35 * sink, CraftRun.berth(x) - gap)
			craft.float_at(_pos, 0.0, 0.03 * sink, 0.09 * sink)
			craft.set_wake(_v / CRUISE)
			if _v <= 0.0 and gap < SHALLOW:
				_aground("wreck")
			elif _v <= 0.0:
				state = "sink"
				_yaw = 0.0
		"sink":                            # 在深水裡：船尾先沉，越來越歪
			_pos.y -= SETTLE * dt
			var down := -_pos.y
			craft.float_at(_pos, 0.0, 0.03 - minf(0.3, down * 0.09), 0.09 + minf(0.3, down * 0.07))
			craft.set_wake(0.0)
			if down > 6.0:
				craft.queue_free()
				done = true
		"drop":
			if _t <= 0.0 and craft.drop_ramp(dt):
				CraftRun.slam(battle.fx, craft)
				state = "unload" if craft.cargo or tank else "wait"
				_t = 12.0
				if tank:
					tank.roll_off()
		"unload":
			if tank:
				if tank.ashore():
					tank = null
					state = "wait"
					_t = randf_range(3.0, 8.0)
			else:
				_unload(dt)
		"wait":
			if _t <= 0.0:
				craft.release(battle.map)
				_pos = craft.position
				state = "back"
				_v = 0.0
		"back", "turn", "away":
			_leave(dt)

func _aground(next: String) -> void:
	state = next
	_t = 0.6
	craft.obstruct(battle.map)

## 跳板砸在沙灘上：鋼板的聲音、濺起來的濕沙
static func slam(fx: Fx, boat: LandingCraft) -> void:
	var tip := boat.to_global(LandingCraft.HINGE + Vector3(0, 0, LandingCraft.RAMP))
	Sound.i.hit(tip, Gunfire.HEAVY)
	Sound.i.play("slam", 0.8, 1.0, tip)
	for i in 5:
		fx.dust(Vector3(tip.x - 2.2 + i * 1.1, maxf(0.05, Gfx.height(tip.x, tip.z)), tip.z), 2, 0.6, Color(0.62, 0.55, 0.42))

## 船上的絞盤把補給雪橇推下跳板，留在沙灘上（座機可以直接輾過去）
func _unload(dt: float) -> void:
	_sled += SLED * dt
	var sled := craft.cargo
	var z := craft.position.z + _sled
	var y0 := craft.floor_y(x, z - 1.6)
	var y1 := craft.floor_y(x, z + 1.6)
	sled.global_transform = Transform3D(Basis.from_euler(Vector3(atan2(y0 - y1, 3.2), 0, 0)), Vector3(x, (y0 + y1) * 0.5, z))
	if _sled < LandingCraft.BOW + LandingCraft.RAMP + 3.4:
		return
	sled.reparent(battle.view.world)
	battle.map.add_prop(sled, {"kind": "crate", "r": 1.4, "hp": 30.0, "col": 0x75603f, "x": x, "z": z})
	craft.cargo = null
	state = "wait"
	_t = randf_range(3.0, 8.0)

## 收跳板、倒退、掉頭開走。遠到看不見才拿掉
func _leave(dt: float) -> void:
	var up := craft.raise_ramp(dt)
	var want := -2.4
	if state == "back":
		if berth_gap() > CLEAR and up:
			state = "turn"
	elif state == "turn":                  # 慢慢往前、打滿舵
		want = 2.4
		_yaw = minf(PI, _yaw + 0.26 * dt * clampf(_v + 1.0, 0.0, 1.6))
		if _yaw >= PI:
			state = "away"
	else:
		want = CRUISE
	_v = move_toward(_v, want, dt * 0.7)
	_pos += Vector3(sin(_yaw), 0, cos(_yaw)) * _v * dt
	var s := CraftRun.swell(_clock, berth_gap())
	craft.float_at(Vector3(_pos.x, s.x, _pos.z), _yaw, s.y, s.z)
	craft.set_wake(maxf(0.0, _v / CRUISE) if _v > 0.0 else -_v / CRUISE * 0.7)
	if state == "away" and _pos.distance_to(battle.player.pos) > PixelView.FAR + 25.0:
		craft.queue_free()
		done = true

func berth_gap() -> float:
	return absf(_pos.z - CraftRun.berth(x))

func _burn(dt: float) -> void:
	_puff -= dt
	if _puff > 0.0 or craft.position.distance_to(battle.player.pos) > 220.0:
		return
	_puff = 0.12
	CraftRun.flames(battle.fx, craft)

## 受損起火的船：火從艙裡竄出來，上面一道黑煙
static func flames(fx: Fx, boat: LandingCraft) -> void:
	var at := boat.position + boat.basis.z * randf_range(-4.5, 4.0) + boat.basis.x * randf_range(-1.6, 1.6)
	fx.fire(at + Vector3(0, 1.6, 0), 0.9)
	fx.smoke(at + Vector3(0, 2.6, 0), 1, 1.3, Color(0.14, 0.13, 0.12), 3.0, 2.2)
