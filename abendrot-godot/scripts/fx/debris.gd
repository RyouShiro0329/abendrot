class_name Debris
extends Node3D
## 被打飛的零件：拋出去、翻滾、重重落地時濺起一點土、一聲悶響，彈一兩下後躺平留在原地。最多留 40 件，多了從最舊的開始清掉。

const LIMIT := 40

class Piece:
	var node: Node3D
	var vel: Vector3
	var spin: Vector3
	var rest := false
	var touched := false       # 落過地了：開始慢慢躺平
	var thin := Vector3.UP     # 最薄的那個方向（自己的座標），躺平時朝上或朝下

var fx: Fx
var _pieces: Array[Piece] = []

## 把一個模型節點從單位身上拆下來拋出去（保留它現在的位置與姿態）
func throw(node: Node3D, vel: Vector3) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree():
		return
	var xf := node.global_transform
	node.get_parent().remove_child(node)
	add_child(node)
	node.global_transform = xf
	node.visible = true
	var p := Piece.new()
	p.node = node
	p.vel = vel
	p.spin = Vector3(randf_range(-5, 5), randf_range(-3, 3), randf_range(-5, 5))
	p.thin = _thin(node)
	_pieces.append(p)
	while _pieces.size() > LIMIT:
		var old: Piece = _pieces.pop_front()
		if is_instance_valid(old.node):
			old.node.queue_free()

## 零件最薄的方向：鐵板會平躺、砲管會橫躺，不會用尖角立在地上
func _thin(node: Node3D) -> Vector3:
	var box := AABB()
	var first := true
	var parts := node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		parts.append(node)
	for m: MeshInstance3D in parts:
		if m.mesh == null or m.name == "Ident":
			continue
		var b := node.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return [Vector3.RIGHT, Vector3.UP, Vector3.BACK][box.size.min_axis_index()]

func _process(dt: float) -> void:
	for p in _pieces:
		if p.rest or not is_instance_valid(p.node):
			continue
		p.vel.y -= 18.0 * dt
		p.node.global_position += p.vel * dt
		var l := p.spin.length()
		if l > 0.01:
			p.node.global_transform.basis = Basis(p.spin / l, l * dt) * p.node.global_transform.basis
		var ground := Gfx.height(p.node.global_position.x, p.node.global_position.z) + 0.25
		if p.node.global_position.y < ground:
			p.node.global_position.y = ground
			if p.vel.y < -3.0 and fx:
				fx.splinter(p.node.global_position, 3, Color(0.5, 0.42, 0.3), 2.5, 0.1)
				if Sound.i:
					Sound.i.step(p.node.global_position, 0.6)
			p.touched = true
			p.vel = Vector3(p.vel.x * 0.5, -p.vel.y * 0.3, p.vel.z * 0.5)
			p.spin *= 0.45
			if absf(p.vel.y) < 0.6:
				p.vel.y = 0.0
		if p.touched and _settle(p, dt) and p.vel.length() < 0.4:
			p.rest = true

## 把最薄的方向慢慢轉成垂直。回傳是不是已經躺平
func _settle(p: Piece, dt: float) -> bool:
	var axis := (p.node.global_transform.basis * p.thin).normalized()
	var up := Vector3.DOWN if axis.y < 0.0 else Vector3.UP
	var angle := axis.angle_to(up)
	if angle < 0.03:
		return true
	var turn := axis.cross(up)
	if turn.length() > 0.001:
		p.node.global_transform.basis = Basis(turn.normalized(), angle * minf(1.0, dt * 9.0)) * p.node.global_transform.basis
	return false
