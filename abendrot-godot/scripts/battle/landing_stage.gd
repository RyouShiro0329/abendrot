class_name LandingStage
extends RefCounted
## 過場時從海上看不到的東西先不畫（崖頂後面、海灣兩側以外的場景物件與單位），手機才跑得順；過場一結束全部放回來。
## 平常的鏡頭只看 170 公尺，過場要看 300 公尺，不藏的話艙內那個鏡頭要多畫一倍的東西，而且都被懸崖擋住。
## 灘頭上看得到的障礙物、樹、鐵絲網也有兩百多個，一個一個畫要六、七百次，是整個遊戲最重的畫面：過場時同一種模型改成一次畫完。

const BEHIND := 45.0             # 崖腳往內陸幾公尺以外就看不到
const ASIDE := 230.0             # 離航道兩側多遠

const SMALL := 7.0                # 單位在畫面上不到幾個像素高就不畫（畫面短邊 288）：兩三百公尺外的機槍坑只有四、五個像素，一座卻要畫十幾次
const MANY := 3                   # 同一種模型有這麼多個，才合成一次畫

var _hidden: Array[Node3D] = []
var _crowds: Array[MultiMeshInstance3D] = []
var _far: Array[Node3D] = []      # 懸崖後面的地塊
var _tiny: Array[Unit] = []       # 這個鏡頭裡太小而不畫的單位
var _tall := {}                   # 單位 → 有多高
var _keep: Array[Unit] = []
var _aimed: Array[Unit] = []      # 艦砲要打的那幾座：再小也要畫，不然看不到它被炸垮

## keep＝過場裡會朝這裡開火的岸砲：它和旁邊的東西不藏。aimed＝艦砲要打的那幾座工事：不管在畫面上多小都畫
func clear(battle: Node, x: float, keep: Array[Unit] = [], aimed: Array[Unit] = []) -> void:
	_keep = keep
	_aimed = aimed
	for i in battle.map.props.size():
		var p: Node3D = battle.map.props[i]
		if p:
			var info: Dictionary = battle.map.prop_info[i]
			_hide(p, info.x, info.z, x)
	for u: Unit in battle.combat.units:
		_hide(u, u.pos.x, u.pos.z, x)
	_gather(battle)
	var sea := MapGeo.shore(x)
	for g in battle.map.terrain.behind([Vector3(x, 6, sea - 210.0), Vector3(x, 5, sea - 100.0), Vector3(x, 6, sea - 8.0)] as Array[Vector3], 420.0):
		var mid: Vector3 = (g as MeshInstance3D).get_aabb().get_center()
		if mid.z > MapGeo.cliff(mid.x) and not keep.any(func(u: Unit) -> bool: return (g as MeshInstance3D).get_aabb().grow(30.0).has_point(Vector3(u.pos.x, mid.y, u.pos.z))):
			g.visible = false
			_far.append(g)

## 換鏡頭了：在這個鏡頭裡只剩幾個像素高的單位先不畫。snap＝準備交還鏡頭，地面和單位全部放回來
func sight(battle: Node, cam: Camera3D, snap: bool) -> void:
	for u in _tiny:
		if is_instance_valid(u):
			u.visible = true
	_tiny.clear()
	if snap:
		for g in _far:
			g.visible = true
		_far.clear()
		return
	var scale := 288.0 * 0.5 / tan(deg_to_rad(cam.fov * 0.5))
	for u: Unit in battle.combat.units:
		if u != battle.player and u.visible and not u in _keep and not u in _aimed and _height(u) / maxf(1.0, cam.global_position.distance_to(u.global_position)) * scale < SMALL:
			u.visible = false
			_tiny.append(u)

func _height(u: Unit) -> float:
	if not _tall.has(u):
		var top := 0.0
		for m: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
			if m.mesh:
				top = maxf(top, (m.global_transform * m.get_aabb()).end.y - u.global_position.y)
		_tall[u] = top
	return _tall[u]

## 同一種模型的場景物件先藏起來，換成一個 MultiMesh：顏色、編號兩個畫面各只畫一次（影子也只有一次）
func _gather(battle: Node) -> void:
	var same := {}                     # 模型 → 同一種的物件
	for p: Node3D in battle.map.props:
		if p is MeshInstance3D and p.visible and p.mesh and p.find_children("*", "MeshInstance3D", true, false).size() == 1:      # 只有自己和它的編號分身
			same.get_or_add(p.mesh, []).append(p)
	for mesh: Mesh in same:
		var all: Array = same[mesh]
		if all.size() < MANY:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = all.size()
		for i in all.size():
			mm.set_instance_transform(i, all[i].global_transform)
			all[i].visible = false
			_hidden.append(all[i])
		for layer: Array in [[Gfx.LAYER_COLOR, all[0].material_override], [Gfx.LAYER_IDENT, (all[0].get_node("Ident") as MeshInstance3D).material_override]]:
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.layers = layer[0]
			mi.material_override = layer[1]
			mi.cast_shadow = all[0].cast_shadow if layer[0] == Gfx.LAYER_COLOR else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			battle.view.world.add_child(mi)
			_crowds.append(mi)

func _hide(n: Node3D, nx: float, nz: float, x: float) -> void:
	if _keep.any(func(u: Unit) -> bool: return Vector2(nx - u.pos.x, nz - u.pos.z).length() < 30.0):
		return
	if n.visible and (nz > MapGeo.cliff(nx) + BEHIND or absf(nx - x) > ASIDE):
		n.visible = false
		_hidden.append(n)

func restore() -> void:
	sight(null, null, true)
	for n in _hidden:
		if is_instance_valid(n):
			n.visible = true
	_hidden.clear()
	for mi in _crowds:
		mi.queue_free()
	_crowds.clear()
