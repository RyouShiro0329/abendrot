class_name Wreckage
extends RefCounted
## 飛機墜毀（battle/ai/air.gd、battle/support.gd 呼叫）：在空中殉爆的當場掉翅膀，其他的撞到地面才散；機身用機腹貼著地面的坡度躺平，尾段折斷。
## 為什麼要有：以前落地高度照「模型原點離地 0.3 公尺」算，機身靠起落架或一邊翼尖撐著，看起來浮在半空，也完全不會碎（主人 2026-12-26 回報）。
## 每個模型「貼著地面的範圍」與折斷後的各塊由 tools/bake_wreck.gd 事先算好（assets/models/rest.json、*__cut0.res…），戰鬥中不必算。

const SINK := 0.12               # 撞進土裡多深

static var _table := {}

## 模型貼著地面的範圍（模型自己的座標）：扣掉起落架、天線、撐桿這些細小突出後的外框。沒有記的用整個外框
static func box(mesh: Mesh) -> AABB:
	if _table.is_empty():
		_table = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/rest.json"))
	var r: Variant = _table.get(mesh.resource_path.get_file().get_basename())
	return AABB(Vector3(r[0], r[1], r[2]), Vector3(r[3], r[4], r[5])) if r is Array else mesh.get_aabb()

## 機身躺在地上時，模型原點離地多高
static func rest(u: Unit) -> float:
	var hull := u.hull()
	var base := u.get_node_or_null(u.data.get("body", ^"")) as Node3D
	if hull == null or base == null:
		return 0.3
	var low := INF
	for m in hull.meshes:
		if is_instance_valid(m) and m.is_inside_tree() and m.mesh:
			low = minf(low, (base.global_transform.affine_inverse() * m.global_transform * box(m.mesh)).position.y)
	return -low - SINK if is_finite(low) else 0.3

## 機身以外的零件全部扯下來。speed＝保留多少原本的速度
static func shed(u: Unit, fx: Fx, speed: float) -> void:
	var hull := u.hull()
	var bits: Array = u.find_children("*", "MeshInstance3D", true, false)
	bits.reverse()                                       # 裝在別的零件上面的先拆
	for mi: MeshInstance3D in bits:
		if mi.name != "Ident" and mi.mesh and mi.is_visible_in_tree() and (hull == null or not hull.meshes.has(mi)):
			for b in mi.find_children("*", "StaticBody3D", true, false):      # 飛出去的不再擋砲彈
				u.hit_rids.erase(b.get_rid())
				b.queue_free()
			_throw(mi, fx, u.pos, u.vel * speed, u.obj)
	for k in u.parts:
		var p: Part = u.parts[k]
		if not p.main:
			p.alive = false
			p.hp = 0.0
			p.meshes.clear()

## 撞地：零件散開、尾段折斷，機身照地面的坡度躺平
static func crash(u: Unit, fx: Fx, speed: float) -> void:
	shed(u, fx, speed)
	for mi: MeshInstance3D in (u.hull().meshes if u.hull() else []):
		var pieces := _pieces(mi.mesh)
		if pieces.is_empty():
			continue
		for mesh: Mesh in pieces.slice(1):
			var bit := copy(mi, mesh, u.obj)
			fx.debris.throw(bit, _push(bit, u.pos, u.vel * speed * 0.6))
		_wear(mi, pieces[0])
	lie(u)

## 不是單位的飛機（友軍支援機）在空中被打爆：整架拆成碎片掉下來
static func scatter(plane: Node3D, fx: Fx, vel: Vector3) -> void:
	var at := plane.global_position
	var bits := plane.find_children("*", "MeshInstance3D", true, false)
	bits.reverse()                                       # 裝在別的零件上面的先拆，不然機身會把機翼也算進自己的大小，躺不平
	for mi: MeshInstance3D in bits:
		if mi.name != "Ident" and mi.mesh:
			_throw(mi, fx, at, vel, Gfx.next_obj())

## 一件東西搭在地上會搭在多高、朝哪邊斜：量它兩端與兩側實際會碰到的地面（只看正中央的話，落在坡頂時兩端會懸空）。
## yaw＝長的那一邊朝哪；span＝往前後量多遠；side＝往左右量多遠。回傳 [高度, 朝上的方向, 前後差, 左右差]
static func bed(at: Vector3, yaw: float, span: float, side: float) -> Array:
	var f := Vector2(sin(yaw), cos(yaw)) * span
	var s := Vector2(cos(yaw), -sin(yaw)) * side         # 模型的 +x 那一側
	var a := Gfx.height(at.x + f.x, at.z + f.y)          # 前
	var b := Gfx.height(at.x - f.x, at.z - f.y)          # 後
	var c := Gfx.height(at.x + s.x, at.z + s.y)
	var d := Gfx.height(at.x - s.x, at.z - s.y)
	var up := Vector3(2.0 * f.x, a - b, 2.0 * f.y).cross(Vector3(2.0 * s.x, c - d, 2.0 * s.y))
	return [minf(a + b, c + d) / 2.0, up.normalized(), a - b, c - d]      # 取低的那一對：落在土坎上寧可壓進土裡一點，也不要兩端懸空

## 照機身下面那塊地的坡度擺，再歪一點點
static func lie(u: Unit) -> void:
	var b := bed(u.pos, u.yaw, 2.5, 1.0)
	u.tilt_target = Vector3(-atan2(b[2], 5.0) + randf_range(0.0, 0.05), 0.0, atan2(b[3], 2.0) + randf_range(0.04, 0.1) * (1.0 if randf() < 0.5 else -1.0))
	u.drop_target = u.body_height() - rest(u) + Gfx.height(u.pos.x, u.pos.z) - float(b[0])

## 斷成哪幾塊（第 0 塊是本體）；不會斷的回傳空的
static func _pieces(mesh: Mesh) -> Array:
	var out := []
	var path := mesh.resource_path.get_basename() + "__cut%d.res"
	while ResourceLoader.exists(path % out.size()):
		out.append(load(path % out.size()))
	return out

## 把一個零件拋出去；會斷的先斷開
static func _throw(mi: MeshInstance3D, fx: Fx, from: Vector3, vel: Vector3, obj: int) -> void:
	var pieces := _pieces(mi.mesh)
	for mesh: Mesh in pieces:
		var bit := copy(mi, mesh, obj)
		fx.debris.throw(bit, _push(bit, from, vel))
	if pieces.is_empty():
		for c in mi.find_children("Ident", "MeshInstance3D", true, false):
			(c as MeshInstance3D).material_override = Gfx.ident_material(obj, 0.0)      # 拿掉敵人紅框
		fx.debris.throw(mi, _push(mi, from, vel))
	else:
		mi.visible = false

## 往外、往上彈開，再加上原本的速度
static func _push(mi: MeshInstance3D, from: Vector3, vel: Vector3) -> Vector3:
	var c := mi.global_transform * mi.get_aabb().get_center()
	var out := Vector3(c.x - from.x, 0, c.z - from.z).limit_length(1.0)
	return vel * randf_range(0.6, 1.0) + out * randf_range(1.5, 4.0) + Vector3(randf_range(-1, 1), randf_range(2.0, 4.5), randf_range(-1, 1))

## 只扯下一件（友軍支援機斷翼、斷尾，battle/support_plane.gd）
static func fling(mi: MeshInstance3D, fx: Fx, from: Vector3, vel: Vector3) -> void:
	_throw(mi, fx, from, vel, Gfx.next_obj())

## 同一個零件的另一塊：位置、材質照原本的
static func copy(mi: MeshInstance3D, mesh: Mesh, obj: int) -> MeshInstance3D:
	var bit := MeshInstance3D.new()
	bit.mesh = mesh
	Gfx.dress(bit, mi.material_override, Gfx.ident_material(obj, 0.0))
	mi.get_parent().add_child(bit)
	bit.global_transform = mi.global_transform
	return bit

## 機身換成折斷後剩下的那一塊，命中外形也跟著換
static func _wear(mi: MeshInstance3D, mesh: Mesh) -> void:
	mi.mesh = mesh
	for c in mi.get_children():
		if c is MeshInstance3D and c.name == "Ident":
			c.mesh = mesh
		elif c is StaticBody3D:
			(c.get_child(0) as CollisionShape3D).shape = mesh.create_trimesh_shape()
