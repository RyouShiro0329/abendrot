class_name Searchlight
extends RefCounted
## 探照燈（哨站，主人 2026-12-28：「再增加一個哨站 武裝有機槍跟探照燈」）。
## 平時左右慢慢掃；光柱照到座機、而且中間沒東西擋著，就停在座機身上，整座哨站開始交戰。
## 連續照住 HOLD 秒，座標就會報給砲兵（和觀測所、報死鳥同一條路：ai.report_time）。躲到遮蔽物後面、放煙幕、跑出光圈，它就在原地找幾秒，找不到再回去掃。
## 燈或發電機被打掉就熄。機槍被打掉但燈還亮著，哨站仍然有用（ai/spec.gd 的 armed）。
## 光柱與地上的光圈怎麼畫在 shaders/searchlight.gdshader；百科示範也用這裡的 aim() 與 Look。

const REACH := 115.0             # 照得到多遠（公尺）。像素畫面的雲霧裡再遠就看不見光柱了
const SPREAD := 0.075            # 光柱半徑的張角（弧度，約 4.3 度）
const SWEEP := 1.15              # 平時往左右各掃多少（弧度）
const SWEEP_TIME := 17.0         # 掃一個來回幾秒
const TURN := 0.9                # 追著座機時每秒轉幾弧度
const HOLD := 1.5                # 連續照住這麼久才算標定座標
const SEARCH := 7.0              # 跟丟之後在原地找多久
const SHOW := 230.0              # 離座機比這遠就不畫（看不到）

const SHADER := preload("res://shaders/searchlight.gdshader")

class Lamp:
	var unit: Unit
	var pan: Node3D
	var tilt: Node3D
	var eye: Node3D
	var look: Look
	var clock := 0.0
	var caught := 0.0            # 連續照住多久
	var left := 0.0              # 還會在原地找多久
	var last := Vector3.ZERO     # 最後看到座機的位置
	var tick := 0.0
	var sees := false
	var told := false

## 看得到的光：一根光柱、一圈地上的光
class Look:
	var beam: MeshInstance3D
	var pool: MeshInstance3D
	var _at := Vector3.INF

	func _init(parent: Node3D) -> void:
		beam = MeshInstance3D.new()
		beam.mesh = Searchlight.cone()
		beam.material_override = _paint(0.0)
		pool = MeshInstance3D.new()
		pool.mesh = ArrayMesh.new()
		pool.material_override = _paint(1.0)
		for m: MeshInstance3D in [beam, pool]:
			m.layers = Gfx.LAYER_COLOR
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(m)

	static func _paint(kind: float) -> ShaderMaterial:
		var mat := ShaderMaterial.new()
		mat.shader = Searchlight.SHADER
		mat.set_shader_parameter("pool", kind)
		return mat

	func hide() -> void:
		beam.visible = false
		pool.visible = false

	## 從 a 照到 b（grounded＝b 在地面上，要畫光圈）
	func draw(a: Vector3, b: Vector3, grounded: bool) -> void:
		var way := b - a
		var n := way.length()
		if n < 1.0:
			hide()
			return
		beam.visible = true
		var side := way.cross(Vector3.UP).normalized() if absf(way.normalized().y) < 0.99 else Vector3.RIGHT
		var r := n * Searchlight.SPREAD
		beam.global_transform = Transform3D(Basis(side * r, side.cross(way).normalized() * r, way), a)
		pool.visible = grounded
		if grounded and _at.distance_to(b) > 0.05:
			_at = b
			var flat := Vector2(way.x, way.z)
			pool.mesh = Searchlight.patch(b, r, minf(n / maxf(absf(way.y), 0.1), 3.5), atan2(flat.x, flat.y))
			pool.global_position = b

	func free_all() -> void:
		beam.queue_free()
		pool.queue_free()

var ai: EnemyAI
var _lamps: Array[Lamp] = []

func add(u: Unit) -> void:
	if not u.data.get("lamp") is Dictionary:
		return
	var l := Lamp.new()
	l.unit = u
	l.pan = u.get_node_or_null(u.data.lamp.pan) as Node3D
	l.tilt = u.get_node_or_null(u.data.lamp.tilt) as Node3D
	l.eye = u.get_node_or_null(u.data.lamp.eye) as Node3D
	l.clock = randf() * SWEEP_TIME
	if l.pan and l.tilt and l.eye:
		_lamps.append(l)

## 燈還亮不亮
static func lit(u: Unit) -> bool:
	return u.parts.has("lamp") and (u.parts.lamp as Part).alive and Spec.role_ok(u, "pow")

## 這一刻有沒有燈照住座機（開發測試與除錯用）
func holding() -> bool:
	return _lamps.any(func(l: Lamp) -> bool: return l.caught > 0.0)

func tick(dt: float) -> void:
	for i in range(_lamps.size() - 1, -1, -1):
		var l := _lamps[i]
		if not is_instance_valid(l.unit) or not l.unit.alive or not lit(l.unit):
			if l.look:
				l.look.free_all()
			if is_instance_valid(l.unit):
				_blacken(l.unit)
			_lamps.remove_at(i)
			continue
		_step(l, dt)

## 燈熄了：玻璃不再發亮
static func _blacken(u: Unit) -> void:
	(u.parts.lamp as Part).light(false)

func _step(l: Lamp, dt: float) -> void:
	var me := ai.combat.player
	var body := me.hull().center()
	var from := l.eye.global_position
	var d := from.distance_to(body)
	if d > SHOW:
		if l.look:
			l.look.hide()
		return
	l.tick -= dt
	if l.tick <= 0.0:
		l.tick = 0.2
		l.sees = d < REACH and not ai.is_safe() and ai.combat.clock >= ai.combat.player_smoke_until and _angle(l, body) < SPREAD * 1.3 + 1.5 / d and ai.line_of_sight(from, body)
	if l.sees:
		if l.caught <= 0.0 and l.left <= 0.0:
			ai.combat.noted.emit(from + Vector3(0, 1.5, 0), "探照燈照到你", "r")
		l.caught += dt
		l.left = SEARCH
		l.last = body
		ai.alert(l.unit)
		if l.caught >= HOLD:
			ai.report_time = ai.now()
			ai.report_pos = me.pos
			if not l.told:
				l.told = true
				ai.combat.announced.emit("探照燈照住你，正在把你的座標報給砲兵")
				Sound.i.alert("radio", 0.4)
				Morse.report(Morse.POSITION, Morse.who(l.unit), me.pos, ai.brain(l.unit).squad.name, 0.45)
	else:
		l.caught = 0.0
		l.left -= dt
	var want: Vector2
	if l.left > 0.0:
		want = aim(from, l.last + (Vector3.ZERO if l.sees else Vector3(sin(l.left * 2.1), 0, cos(l.left * 1.7)) * 7.0))      # 跟丟了：在最後看到的地方附近晃
		l.clock = 0.0
	else:
		l.told = false
		l.clock += dt
		want = sweep(l.unit, from, l.clock)
	var turn := TURN if l.left > 0.0 else 0.5
	l.pan.rotation.y = rotate_toward(l.pan.rotation.y, angle_difference(l.unit.yaw, want.x), turn * dt)
	l.tilt.rotation.x = move_toward(l.tilt.rotation.x, want.y, turn * 0.7 * dt)
	if l.look == null:
		l.look = Look.new(ai.fx)
	shine(l.look, l.eye)

## 光柱方向和 at 差幾弧度
func _angle(l: Lamp, at: Vector3) -> float:
	return l.eye.global_basis.z.normalized().angle_to(at - l.eye.global_position)

## 要照到 at，燈該朝哪：x＝世界方位，y＝俯角（往下是正的）
static func aim(from: Vector3, at: Vector3) -> Vector2:
	var way := at - from
	return Vector2(atan2(way.x, way.z), clampf(atan2(-way.y, Vector2(way.x, way.z).length()), -0.35, 1.0))

## 平時掃到哪：左右慢慢來回，照在 45～70 公尺外的地面
static func sweep(u: Unit, from: Vector3, clock: float) -> Vector2:
	var a := u.yaw + sin(clock / SWEEP_TIME * TAU) * SWEEP
	var far := 57.0 + 13.0 * sin(clock * 0.31)
	var at := Vector3(from.x + sin(a) * far, 0, from.z + cos(a) * far)
	at.y = Gfx.height(at.x, at.z)
	return Vector2(a, aim(from, at).y)

## 沿著燈面的方向照出去，碰到地面為止
static func shine(look: Look, eye: Node3D) -> void:
	var from := eye.global_position
	var dir := eye.global_basis.z.normalized()
	var far := 4.0
	while far < REACH:
		var p := from + dir * far
		var g := maxf(Gfx.height(p.x, p.z), 0.0)
		if p.y <= g:
			look.draw(from, Vector3(p.x, g, p.z), true)
			return
		far += 1.0
	look.draw(from, from + dir * REACH, false)

## 單位光柱：從原點往 z 長 1、遠端半徑 1 的圓錐。局部座標 x、y 是截面，z 是長度方向
static func cone() -> ArrayMesh:
	const N := 20
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in 2:
		for i in N + 1:
			var a := TAU * i / N
			var r := 1.0 if j == 1 else 0.06
			v.append(Vector3(cos(a) * r, sin(a) * r, float(j)))
			n.append(Vector3(cos(a), sin(a), 0))
			uv.append(Vector2(float(i) / N, float(j)))
			if j == 0 and i < N:
				idx.append_array([i, i + N + 1, i + 1, i + 1, i + N + 1, i + N + 2])
	return _mesh(v, n, uv, idx)

## 地上的光圈：貼著地形的橢圓，斜著照時沿照射方向拉長
static func patch(at: Vector3, radius: float, stretch: float, yaw: float) -> ArrayMesh:
	const AROUND := 20
	const ACROSS := 4
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var along := Vector2(sin(yaw), cos(yaw))
	var across := Vector2(along.y, -along.x)
	for j in ACROSS + 1:
		for i in AROUND + 1:
			var a := TAU * i / AROUND
			var o := Vector2(cos(a), sin(a)) * j / ACROSS
			var p := (across * o.x + along * o.y * stretch) * radius
			v.append(Vector3(p.x, maxf(Gfx.height(at.x + p.x, at.z + p.y), 0.0) - at.y + 0.1, p.y))
			n.append(Vector3.UP)
			uv.append(o)
			if j < ACROSS and i < AROUND:
				var k := j * (AROUND + 1) + i
				idx.append_array([k, k + AROUND + 1, k + 1, k + 1, k + AROUND + 1, k + AROUND + 2])
	return _mesh(v, n, uv, idx)

static func _mesh(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, idx: PackedInt32Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh
