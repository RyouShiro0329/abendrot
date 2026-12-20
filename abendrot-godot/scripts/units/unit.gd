class_name Unit
extends Node3D
## 一台單位（座機、敵機、火砲、工事、載具）。節點樹與 data 由 tools/import_models.gd 從模型資料產生；
## 這裡負責材質、移動、身體姿勢與落腳。戰鬥相關（耐久、武器、行為）之後另外加，不寫在這個檔案。

## 腳踩到地上時發出（位置、腳掌朝向）
signal stepped(at: Vector3, foot_yaw: float)

@export var data: Dictionary = {}

var obj := 0
var is_player := false
var is_static := false           # 固定不動的工事、火砲陣地
var pos := Vector3.ZERO          # 腳下的位置
var vel := Vector3.ZERO          # 水平速度（公尺／秒）
var yaw := 0.0                   # 車體朝向（0＝朝 +Z）
var aim_yaw := 0.0               # 砲塔朝向
var pitch := 0.0                 # 火砲俯仰
var step_time := 0.36            # 一步要花的秒數
var step_lift := 0.75            # 抬腳高度
var materials := {}              # 「部位鑰匙」→ 表面材質（中彈閃白、燒焦是整個部位一起）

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
	else:
		step_time = data.get("stepT", 0.36)
		step_lift = data.get("lift", 0.75)
	var ident := Gfx.ident_material(obj, float(data.get("flag", 0)))
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, true):
		var pal: Array = mi.get_meta("pal", data.pal)
		var key := "%s/%d" % [mi.get_meta("part", ""), int(pal[0])]
		if not materials.has(key):
			materials[key] = Gfx.surface_material(pal)
		Gfx.dress(mi, materials[key], ident)
	_root = get_node(data.root)
	_body = get_node_or_null(data.get("body", ^""))
	_tur = get_node_or_null(data.get("tur", ^""))
	_arm = get_node_or_null(data.get("arm", ^""))
	for d: Dictionary in data.get("legs", []):
		_legs.append(Leg.from_data(self, d))
	# 混凝土工事與火砲陣地不會晃（主人 2026-12-19）：擺好之後就不必每幀更新
	var sp: Dictionary = data.get("sp", {}) if data.get("sp") is Dictionary else {}
	is_static = data.get("kind", "") == "e" or sp.get("stat", false)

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
	set_process(not is_static)

func _process(dt: float) -> void:
	_time += dt
	pos += vel * dt
	_gait(dt)
	_pose(dt)

## 這條腿在車體目前位置下該踩的地方
func _home(l: Leg) -> Vector3:
	var p := pos + Vector3(l.home.x, 0.0, l.home.z).rotated(Vector3.UP, yaw)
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
			stepped.emit(l.foot, l.yaw)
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

## 身體高度、前傾、砲塔與火砲角度，再解出每條腿的關節
func _pose(dt: float) -> void:
	if dt > 0.0:
		pos.y = lerpf(pos.y, Gfx.height(pos.x, pos.z), minf(1.0, dt * 6.0))
	_bob *= exp(-dt * 7.0)
	var stride := 0.0
	for l in _legs:
		if l.t < 1.0:
			stride = maxf(stride, l.t)
	_root.position = pos
	_root.rotation.y = yaw
	if _body:
		_body.position.y = float(data.get("bodyH", 0.0))
		if not is_static:
			_body.position.y += _bob + sin(stride * PI) * 0.09 + sin(_time * 2.0) * 0.015 + sin(_time * 31.0) * 0.006
		var fwd := vel.x * sin(yaw) + vel.z * cos(yaw)
		_lean = lerpf(_lean, fwd * 0.018, minf(1.0, dt * 4.0))
		_body.rotation = Vector3(_lean, 0.0, 0.0)
	if _tur:
		_tur.rotation.y = angle_difference(yaw, aim_yaw)
	if _arm:
		_arm.rotation.x = -pitch
	for l in _legs:
		var lift := sin(l.t * PI) if l.t < 1.0 else 0.0
		l.solve((_body if _body else _root).global_transform * l.hip, yaw, is_player, lift * 0.5 if is_player else 0.0)
