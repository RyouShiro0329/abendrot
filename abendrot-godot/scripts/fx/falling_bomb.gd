class_name FallingBomb
extends Node3D
## 飛機丟下來的炸彈：掉下去的就是原本掛在機翼、機身下面的那一顆，一樣大、一樣的顏色（主人 2026-12-31：開場的炸彈「變很大顆 舊的也順便改 百科也是」。
## 以前一離開掛架就變成一個小黑點，開場用的是真的模型）。戰場（battle/rockets.gd）和百科的開火示範（ui/book/book_fire.gd）共用。
## 位置由叫的人每幀給（fly），這裡只管機頭慢慢朝下。左右各一枚的網格由 tools/bake_wreck.gd 切好（b_bomb__cut0 是 +x、__cut1 是 -x）。

const TURN := 2.5                # 機頭轉向落下方向的快慢（每秒）

## 從第 i 個掛架放一枚下去。單位沒有獨立的炸彈模型就回傳 null
static func drop(u: Unit, i: int, world: Node3D) -> FallingBomb:
	if u.data.has("rack"):                # 友軍轟炸機：炸彈在彈艙裡，另外一個模型（和戰場的 battle/support.gd 同一個）
		return _loose(u, i, world)
	var hung := carried(u)
	var racks: Array = u.data.bombQ if u.data.get("bombQ") is Array else []
	if hung == null or racks.is_empty():
		return null
	var rack := u.get_node(racks[i % racks.size()]) as Node3D
	var b := FallingBomb.new()
	world.add_child(b)
	b.global_transform = rack.global_transform
	var body := MeshInstance3D.new()
	body.mesh = load(hung.mesh.resource_path.get_basename() + "__cut%d.res" % int(rack.position.x < 0.0))
	Gfx.dress(body, Gfx.surface_material(hung.get_meta("pal", u.data.pal)), Gfx.ident_material(Gfx.next_obj(), float(u.data.get("flag", 0))))
	b.add_child(body)
	body.global_transform = hung.global_transform
	return b

static func _loose(u: Unit, i: int, world: Node3D) -> FallingBomb:
	var b := FallingBomb.new()
	world.add_child(b)
	b.global_transform = (u.get_node(u.data.rack[i % (u.data.rack as Array).size()]) as Node3D).global_transform
	b.add_child(Support.bomb())
	return b

## 掛著的那兩枚（丟掉之後藏起來）
static func carried(u: Unit) -> MeshInstance3D:
	return u.get_node_or_null(u.data.bombM) as MeshInstance3D if u.data.get("bombM") is NodePath else null

## 這一幀飛到 p、速度 v
func fly(p: Vector3, v: Vector3, dt: float) -> void:
	global_position = p
	if v.length() > 0.1:
		var size := global_basis.get_scale()
		var up := Vector3.UP if absf(v.normalized().y) < 0.99 else global_basis.y.normalized()
		global_basis = global_basis.orthonormalized().slerp(Basis.looking_at(v, up, true), 1.0 - exp(-dt * TURN)).scaled_local(size)
