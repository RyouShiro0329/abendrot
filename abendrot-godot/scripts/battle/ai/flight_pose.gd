class_name FlightPose
extends RefCounted
## 飛行單位的姿勢與墜落（battle/ai/air.gd 每幀呼叫）：
## 定翼機：機頭順著航跡（爬升抬頭、俯衝低頭），轉彎時照向心力壓坡度。
## 直升機：往前飛就低頭、側飛就側傾（旋翼推力要有水平分量才會走）；離地 10 公尺內把地面的塵土或水花吹起來。
## 墜落：不是原地垂直掉——照原本的速度往前衝，邊掉邊冒煙；定翼機機頭往下栽並翻滾，直升機少了一組旋翼，扭力沒人抵消，機身打轉。

const WASH_HEIGHT := 10.0

## 定翼機。climb＝這一刻每秒爬升幾公尺，turn＝每秒轉幾弧度
static func wing(u: Unit, climb: float, turn: float) -> void:
	u.lean_rate = 0.0
	var v := maxf(u.vel.length(), 1.0)
	var nose := clampf(-atan2(climb, v) * 1.4, -0.45, 0.55)       # 像素畫面離得遠，角度放大四成才看得出來
	var bank := clampf(atan(v * turn / 9.8), -0.8, 0.8)
	u.tilt_target = Vector3(nose, 0.0, -bank)

static func heli(u: Unit) -> void:
	u.lean_rate = 0.0
	var fwd := u.vel.x * sin(u.yaw) + u.vel.z * cos(u.yaw)
	var side := u.vel.x * cos(u.yaw) - u.vel.z * sin(u.yaw)
	u.tilt_target = Vector3(clampf(fwd * 0.03, -0.3, 0.3), 0.0, clampf(-side * 0.03, -0.3, 0.3))

## 旋翼下洗：低空時地面揚塵，在水面上是水花
static func wash(u: Unit, fx: Fx, dt: float) -> void:
	if u.fly_height >= WASH_HEIGHT or randf() > dt * 14.0:
		return
	var x := u.pos.x + randf_range(-4, 4)
	var z := u.pos.z + randf_range(-4, 4)
	var y := Gfx.height(x, z)
	if y < 0.05:
		fx.smoke(Vector3(x, 0.2, z), 2, 0.8, Color(0.88, 0.92, 0.93), 0.6, 1.2)
	else:
		fx.dust(Vector3(x, y, z), 2, 1.0)

## 墜落中的一幀。m＝這台自己的狀態（第一次呼叫時決定怎麼翻）
static func fall(u: Unit, m: Dictionary, fx: Fx, dt: float) -> void:
	var rotary := is_heli(u)
	if not m.has("roll"):
		m.roll = randf_range(0.5, 0.9) * (1.0 if randf() < 0.5 else -1.0)
		m.power = 1.0
		m.twist = 0.0
	u.lean_rate = 0.0
	m.power = float(m.power) * exp(-dt * 0.7)
	Rotor.spin(u, dt, float(m.power))
	u.vel *= exp(-dt * (0.6 if rotary else 0.12))
	u.pos += u.vel * dt
	u.pos.x = clampf(u.pos.x, 5.0 - MapGeo.half_x, MapGeo.half_x - 5.0)
	u.pos.z = clampf(u.pos.z, 5.0 - MapGeo.half_z, MapGeo.half_z - 5.0)
	if rotary:
		m.twist = move_toward(float(m.twist), 3.2, dt * 2.0)
		u.yaw += float(m.twist) * signf(float(m.roll)) * dt
		u.aim_yaw = u.yaw
		u.tilt_target = Vector3(0.2, 0.0, float(m.roll) * 0.35)
	else:
		u.tilt_target = Vector3(clampf(atan2(u.fall_speed(), maxf(u.vel.length(), 1.0)), 0.0, 0.8), 0.0, float(m.roll))
	if randf() < dt * 22.0:
		var at := u.pos + Vector3(0, u.air_height(), 0)
		fx.smoke(at, 1, 1.5, Color(0.13, 0.12, 0.11), 2.2)
		if randf() < 0.5:
			fx.fire(at, 0.9)

## 落地：停下來，歪在地上
static func land(u: Unit, m: Dictionary) -> void:
	u.vel = Vector3.ZERO
	u.tilt_target = Vector3(randf_range(0.05, 0.2), 0.0, float(m.get("roll", 0.5)) * 0.35)

static func is_heli(u: Unit) -> bool:
	return u.kind == "v" or str(u.data.get("mid", "")) == "th"
