class_name Debris
extends Node3D
## 被打飛的零件：拋出去、翻滾、重重落地時濺起一點土、一聲悶響，彈一兩下後照地面的坡度躺平留在原地。最多留 40 件，多了從最舊的開始清掉。
## 每一件都裝在一個放在它正中央的轉軸底下：繞著自己的中心翻滾，落地高度照零件真正的厚度算（主人 2026-12-26：碎片浮在半空）。

const LIMIT := 40
const G := 18.0

class Piece:
	var node: Node3D           # 轉軸，零件是它的子節點
	var vel: Vector3
	var spin: Vector3
	var rest := false
	var touched := false       # 落過地了：開始慢慢躺平
	var thin := Vector3.UP     # 最薄的那個方向（自己的座標），躺平時朝上或朝下
	var half := 0.1            # 沿最薄的方向，中心到表面多遠
	var long := Vector3.BACK   # 最長的那個方向
	var wide := 0.5            # 最長方向的半長
	var slim := 0.3            # 剩下那個方向的半長

var fx: Fx
var _pieces: Array[Piece] = []

## 把一個模型節點從單位身上拆下來拋出去（保留它現在的位置與姿態）
func throw(node: Node3D, vel: Vector3) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return
	var xf := node.global_transform
	var p := Piece.new()
	p.node = Node3D.new()
	add_child(p.node)
	_measure(p, node, xf)
	node.get_parent().remove_child(node)
	p.node.add_child(node)
	node.global_transform = xf
	node.visible = true
	p.vel = vel
	p.spin = Vector3(randf_range(-5, 5), randf_range(-3, 3), randf_range(-5, 5)) * clampf(1.6 / p.wide, 0.3, 1.0)      # 大塊的翻得慢
	_pieces.append(p)
	while _pieces.size() > LIMIT:
		var old: Piece = _pieces.pop_front()
		if is_instance_valid(old.node):
			old.node.queue_free()

## 量零件的中心、最薄的方向與長寬厚（實心的部分，扣掉天線、尾桁這些細長的突出）：鐵板會平躺、砲管會橫躺，不會用尖角立在地上
func _measure(p: Piece, node: Node3D, xf: Transform3D) -> void:
	var turn := Transform3D(xf.basis.orthonormalized(), xf.origin)
	var box := AABB()
	var first := true
	var parts := node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		parts.append(node)
	for m: MeshInstance3D in parts:
		if m.mesh and m.name != "Ident":
			var b := turn.affine_inverse() * m.global_transform * Wreckage.box(m.mesh)
			box = b if first else box.merge(b)
			first = false
	const AXES := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var flat := box.size.min_axis_index()
	var far := box.size.max_axis_index() if box.size.max_axis_index() != flat else (flat + 1) % 3
	p.thin = AXES[flat]
	p.long = AXES[far]
	p.half = maxf(0.02, box.size[flat] / 2.0)
	p.wide = maxf(0.1, box.size[far] / 2.0)
	p.slim = maxf(0.05, box.size[3 - flat - far] / 2.0)
	p.node.global_transform = turn.translated_local(box.get_center())

func _process(dt: float) -> void:
	for p in _pieces:
		if p.rest or not is_instance_valid(p.node):
			continue
		p.vel.y -= G * dt
		p.node.global_position += p.vel * dt
		var l := p.spin.length()
		if l > 0.01:
			p.node.global_transform.basis = Basis(p.spin / l, l * dt) * p.node.global_transform.basis
		var at := p.node.global_position
		var run := p.node.global_transform.basis * p.long
		var bed := Wreckage.bed(at, atan2(run.x, run.z), p.wide * 0.8, p.slim * 0.8)      # 照它自己的長、寬量地面
		var up: Vector3 = bed[1]
		var lean := (p.node.global_transform.basis * p.thin).normalized().dot(up)
		var ground := float(bed[0]) + absf(lean) * p.half + sqrt(maxf(0.0, 1.0 - lean * lean)) * p.wide * 0.5
		if at.y < ground:
			p.node.global_position.y = ground
			if p.vel.y < -3.0 and fx:
				fx.splinter(p.node.global_position, 3, Color(0.5, 0.42, 0.3), 2.5, 0.1)
				if Sound.i:
					Sound.i.play("thud", 0.25, 1.1, p.node.global_position)
			p.touched = true
			p.vel = Vector3(p.vel.x * 0.5, -p.vel.y * 0.3, p.vel.z * 0.5)
			p.spin *= 0.45
			if absf(p.vel.y) < 0.6:
				p.vel.y = 0.0
		if p.touched and _settle(p, up, dt) and p.vel.length() < 0.4 and p.node.global_position.y < ground + 0.02:
			p.rest = true

## 把最薄的方向慢慢轉成垂直於地面。回傳是不是已經躺平
func _settle(p: Piece, up: Vector3, dt: float) -> bool:
	var axis := (p.node.global_transform.basis * p.thin).normalized()
	var to := -up if axis.dot(up) < 0.0 else up
	var angle := axis.angle_to(to)
	if angle < 0.03:
		return true
	var turn := axis.cross(to)
	if turn.length() > 0.001:
		p.node.global_transform.basis = Basis(turn.normalized(), angle * minf(1.0, dt * 9.0)) * p.node.global_transform.basis
	return false
