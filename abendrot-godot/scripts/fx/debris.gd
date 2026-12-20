class_name Debris
extends Node3D
## 被打飛的零件：拋出去、翻滾、落地後留在原地。最多留 40 件，多了從最舊的開始清掉。

const LIMIT := 40

class Piece:
	var node: Node3D
	var vel: Vector3
	var spin: Vector3
	var rest := false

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
	_pieces.append(p)
	while _pieces.size() > LIMIT:
		var old: Piece = _pieces.pop_front()
		if is_instance_valid(old.node):
			old.node.queue_free()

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
			p.vel = Vector3(p.vel.x * 0.5, -p.vel.y * 0.3, p.vel.z * 0.5)
			p.spin *= 0.45
			if absf(p.vel.y) < 0.6:
				p.rest = true
