class_name Rolling
extends RefCounted
## 履帶與輪子怎麼轉：照車子實際走了多遠算，不是照油門。敵方車輛與列車（units/unit.gd）、友軍戰車（battle/allied_tank.gd）、列車砲的轉車台（battle/ai/rail_gun.gd）、戰地百科共用這一份。
## 真正移動頂點的是 shaders/roll.gdshaderinc（履帶板走到下一節、輪子繞輪心轉），資料由 tools/roll_mesh.gd 存在網格裡；這裡只告訴它「左邊、右邊各走了多遠」。
## 所以零件數和繪製次數都不變；離鏡頭太遠、在畫面外、停著不動的車完全不用更新。

const FAR := 110.0               # 離鏡頭幾公尺以外就不更新：履帶板只剩一兩個像素，看不出來在走
const NEAR := 9.0                # 車身外緣離鏡頭這麼近的，不管在不在畫面裡都更新（影子可能照進來）
const JUMP := 6.0                # 一幀移動超過幾公尺是被搬走（進場、百科歸位），不是開過去的
const SHOW := 1.5                # 開動之後走幾公尺，履帶上的泥和亮處完全浮現

## 一個有履帶或輪子的模型
class Gear:
	var node: MeshInstance3D
	var ident: MeshInstance3D        # 畫編號的分身
	var part: Part                   # 壞了就不轉（null＝沒有部位）
	var scale := 1.0                 # 模型放大幾倍：網格裡的一單位是幾公尺
	var left := 0.0                  # 左右兩側的履帶離車身中線多遠（公尺，左為正）
	var right := 0.0
	var rail := false                # 走鐵軌的：同一軸的兩個輪子一起轉
	var far := Vector3.ZERO          # 左、右各走了多遠（公尺），還有泥和亮處浮現到幾成
	var stale := false               # 走過了，但還沒告訴著色器

var gears: Array[Gear] = []
var _pos := Vector3.INF
var _yaw := 0.0
var _stale := false              # 有哪一組走過了，還沒告訴著色器
var _reach := 0.0                # 履帶和輪子離車子中心最遠幾公尺：陵寢列車砲有二十幾公尺長

static func has(mesh: Mesh) -> bool:
	return mesh != null and mesh.has_meta("roll")

## 這台單位有沒有履帶或輪子；沒有就回傳 null
static func fit(u: Unit) -> Rolling:
	var r := Rolling.new()
	for mi: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if mi.name != "Ident" and has(mi.mesh):
			r.add(mi, u.get_node(u.data.root), u.parts.get(mi.get_meta("part", "")), u.on_rails())
	return null if r.gears.is_empty() else r

## root＝車子的原點（車頭 +Z、左側 +X）
func add(mi: MeshInstance3D, root: Node3D, part: Part = null, rail := false) -> void:
	var at := Transform3D.IDENTITY
	var n: Node = mi
	while n != root and n != null:
		if n is Node3D:
			at = (n as Node3D).transform * at
		n = n.get_parent()
	var g := Gear.new()
	g.node = mi
	g.ident = mi.get_node("Ident")
	g.part = part
	g.scale = at.basis.x.length()
	var box := at * mi.mesh.get_aabb()
	_reach = maxf(_reach, maxf(Vector2(box.position.x, box.position.z).length(), Vector2(box.end.x, box.end.z).length()))
	var half := float(mi.mesh.get_meta("roll").x) * g.scale
	g.left = at.origin.x + half
	g.right = at.origin.x - half
	if mi.mesh.get_meta("roll").has("ring"):         # 列車砲轉車台：走行輪在環形軌上滾，往左轉多少弧度就走半徑的多少倍
		g.left = -float(mi.mesh.get_meta("roll").ring)
		g.right = g.left
	g.rail = rail
	gears.append(g)

## 車子現在在 pos、朝 yaw。每幀呼叫；自己算這一幀走了多遠、轉了多少
func step(pos: Vector3, yaw: float) -> void:
	var move := pos - _pos if _pos != Vector3.INF else Vector3.ZERO
	var turn := angle_difference(_yaw, yaw) if _pos != Vector3.INF else 0.0
	var mid := _yaw + turn * 0.5
	_pos = pos
	_yaw = yaw
	move.y = 0.0
	if move.length() > JUMP:
		return
	var ahead := move.x * sin(mid) + move.z * cos(mid)        # 只算車頭方向：被撞得橫著滑的時候輪子不會跟著轉
	if absf(ahead) > 0.00001 or absf(turn) > 0.00001:
		drive(ahead, turn)
	push(pos)

## 往前走 ahead 公尺（倒車是負的）、同時往左轉 turn 弧度：轉彎時外側的履帶走得多，原地轉向一邊往前一邊往後
func drive(ahead: float, turn: float) -> void:
	for g in gears:
		if g.part and not g.part.alive:
			continue
		var l := ahead - (0.0 if g.rail else g.left * turn)
		var r := ahead - (0.0 if g.rail else g.right * turn)
		if l == 0.0 and r == 0.0:
			continue
		g.far = Vector3(g.far.x + l, g.far.y + r, minf(1.0, g.far.z + maxf(absf(l), absf(r)) / SHOW))
		g.stale = true
		_stale = true

## 把走了多遠交給著色器。走過、離鏡頭夠近、在畫面裡的才需要
func push(pos: Vector3) -> void:
	if not _stale or not seen(pos):
		return
	_stale = false
	for g in gears:
		if not g.stale or not is_instance_valid(g.node):
			continue
		g.stale = false
		var v := Vector3(g.far.x / g.scale, g.far.y / g.scale, g.far.z)
		for m: Material in [g.node.material_override, g.ident.material_override]:      # 每次現查：百科會把材質換成自己的一份
			(m as ShaderMaterial).set_shader_parameter("roll", v)

func seen(pos: Vector3) -> bool:
	var cam := gears[0].node.get_viewport().get_camera_3d() if gears[0].node.is_inside_tree() else null
	if cam == null:
		return true
	var d := cam.global_position.distance_to(pos)
	if d < NEAR + _reach:
		return true
	if d > FAR + _reach:
		return false
	for up: float in [0.5, 3.0]:                     # 車子有好幾公尺長：周圍一圈取幾點，有一點在畫面裡就算
		for x: float in [-_reach, 0.0, _reach]:
			for z: float in [-_reach, 0.0, _reach]:
				if cam.is_position_in_frustum(pos + Vector3(x, up, z)):
					return true
	return false
