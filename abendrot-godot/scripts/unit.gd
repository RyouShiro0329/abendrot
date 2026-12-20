class_name Unit
extends Node3D
## 一台單位（座機或敵機）。節點樹與 data 由 tools/import_models.gd 從模型資料產生；
## 這裡負責材質、移動、身體姿勢，以及腿的落腳與關節角度。

@export var data: Dictionary = {}

## 一條腿：三節模型、髖關節與落腳點、兩節長度、踝高、膝蓋彎的方向，以及這一步走到哪裡
class Leg:
	var up: Node3D
	var lo: Node3D
	var ft: Node3D
	var hip: Vector3
	var home: Vector3
	var pole: Vector3
	var l1: float
	var l2: float
	var ank: float
	var grp: int
	var foot: Vector3
	var from: Vector3
	var to: Vector3
	var t := 1.0
	var yaw := 0.0
	var off := 0.0

var obj := 0
var is_player := false
var pos := Vector3.ZERO          # 腳下的位置
var vel := Vector3.ZERO          # 水平速度（公尺／秒）
var yaw := 0.0                   # 車體朝向（0＝朝 +Z）
var aim_yaw := 0.0               # 砲塔朝向
var pitch := 0.0                 # 火砲俯仰
var step_time := 0.36            # 一步要花的秒數
var step_lift := 0.75            # 抬腳高度
var materials := {}              # 部位鑰匙 → 表面材質

var _root: Node3D
var _body: Node3D
var _tur: Node3D
var _arm: Node3D
var _legs: Array[Leg] = []
var _bob := 0.0
var _lean := 0.0
var _time := 0.0

func _ready() -> void:
	obj = Gfx.next_obj()
	is_player = data.get("player", false)
	if is_player:
		step_time = 0.34
		step_lift = 0.62
	var ident := Gfx.ident_material(obj, float(data.get("flag", 0)))
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, true):
		var key: String = mi.get_meta("part", "")
		if not materials.has(key):
			materials[key] = Gfx.surface_material(data.pal)
		Gfx.dress(mi, materials[key], ident)
	_root = get_node(data.root)
	_body = get_node(data.body)
	_tur = get_node_or_null(data.get("tur", ^""))
	_arm = get_node_or_null(data.get("arm", ^""))
	for d: Dictionary in data.get("legs", []):
		var l := Leg.new()
		l.up = get_node(d.up)
		l.lo = get_node(d.lo)
		l.ft = get_node(d.ft)
		l.hip = d.hip
		l.home = d.home
		l.pole = d.pole
		l.l1 = d.l1
		l.l2 = d.l2
		l.ank = d.ank
		l.grp = int(d.get("grp", 0))
		_legs.append(l)

## 把單位放到地圖上，腳直接站在各自的落腳點
func place(x: float, z: float, facing: float) -> void:
	pos = Vector3(x, Gfx.height(x, z), z)
	yaw = facing
	aim_yaw = facing
	for l in _legs:
		l.foot = _home(l)
		l.yaw = yaw
		l.t = 1.0
	_pose(0.0)

func _process(dt: float) -> void:
	_time += dt
	pos += vel * dt
	_gait(dt)
	_pose(dt)

## 這條腿在車體目前位置下該踩的地方
func _home(l: Leg) -> Vector3:
	var h := l.home
	var p := pos + Vector3(h.x, 0.0, h.z).rotated(Vector3.UP, yaw)
	p.y = Gfx.height(p.x, p.z)
	return p

## 落腳：踩著的腳離該踩的地方太遠就跨一步。雙足一次只動一條腿，多足同一組的腿一起動。
func _gait(dt: float) -> void:
	var moving_grp := -1
	for l in _legs:
		if l.t >= 1.0:
			continue
		moving_grp = l.grp
		l.t = minf(1.0, l.t + dt / step_time)
		var e := l.t * l.t * (3.0 - 2.0 * l.t)
		var to := _home(l) + vel * (0.2 if is_player else 0.24)   # 往前進方向多踩一點
		to.y = Gfx.height(to.x, to.z)
		l.to = to
		l.foot = l.from.lerp(to, e)
		l.foot.y += sin(l.t * PI) * step_lift
		l.yaw = rotate_toward(l.yaw, yaw, dt * 6.0)
		if l.t >= 1.0:
			_bob = -0.11
	var threshold := 0.22
	if vel.length() > 0.3:
		threshold = 0.55 if is_player else 0.7
	var best: Leg = null
	for l in _legs:
		if l.t < 1.0:
			continue
		var h := _home(l)
		l.off = Vector2(h.x - l.foot.x, h.z - l.foot.z).length() + absf(angle_difference(yaw, l.yaw)) * 0.5
		if l.off > threshold and (moving_grp < 0 or (not is_player and l.grp == moving_grp)):
			threshold = l.off
			best = l
	if best == null:
		return
	for l in _legs:
		if l == best or (not is_player and l.grp == best.grp and l.t >= 1.0 and l.off > 0.25):
			l.from = l.foot
			l.t = 0.0

## 身體高度、前傾、砲塔與火砲角度，再依髖關節和腳的位置解出大腿、小腿的角度
func _pose(dt: float) -> void:
	pos.y = lerpf(pos.y, Gfx.height(pos.x, pos.z), minf(1.0, dt * 6.0)) if dt > 0.0 else pos.y
	_bob *= exp(-dt * 7.0)
	var stride := 0.0
	for l in _legs:
		if l.t < 1.0:
			stride = maxf(stride, l.t)
	_root.position = pos
	_root.rotation.y = yaw
	_body.position.y = float(data.bodyH) + _bob + sin(stride * PI) * 0.09 + sin(_time * 2.0) * 0.015 + sin(_time * 31.0) * 0.006
	var fwd := vel.x * sin(yaw) + vel.z * cos(yaw)
	_lean = lerpf(_lean, fwd * 0.018, minf(1.0, dt * 4.0))
	_body.rotation = Vector3(_lean, 0.0, 0.0)
	if _tur:
		_tur.rotation.y = angle_difference(yaw, aim_yaw)
	if _arm:
		_arm.rotation.x = -pitch
	for l in _legs:
		var hip := _body.global_transform * l.hip
		var ankle := l.foot + Vector3(0.0, l.ank, 0.0)
		var dir := ankle - hip
		var reach := clampf(dir.length(), absf(l.l1 - l.l2) + 0.1, l.l1 + l.l2 - 0.02)
		dir = dir.normalized()
		var pole := l.pole.rotated(Vector3.UP, yaw)
		pole = (pole - dir * pole.dot(dir)).normalized()
		var ca := clampf((l.l1 * l.l1 + reach * reach - l.l2 * l.l2) / (2.0 * l.l1 * reach), -1.0, 1.0)
		var knee := hip + dir * (l.l1 * ca) + pole * (l.l1 * sqrt(1.0 - ca * ca))
		ankle = hip + dir * reach
		_bone(l.up, hip, knee, pole)
		_bone(l.lo, knee, ankle, -pole if is_player else pole)
		var lift := sin(l.t * PI) if l.t < 1.0 else 0.0
		l.ft.global_transform = Transform3D(Basis.from_euler(Vector3(lift * 0.5 if is_player else 0.0, l.yaw, 0.0), EULER_ORDER_YXZ), ankle - Vector3(0.0, l.ank, 0.0))

## 腿的一節：原點放在上端，Y 軸指向上端，Z 軸朝膝蓋彎的方向
func _bone(n: Node3D, top: Vector3, bottom: Vector3, pole: Vector3) -> void:
	var y := (top - bottom).normalized()
	var z := (pole - y * pole.dot(y)).normalized()
	n.global_transform = Transform3D(Basis(y.cross(z), y, z), top)
