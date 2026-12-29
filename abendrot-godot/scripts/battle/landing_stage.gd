class_name LandingStage
extends RefCounted
## 過場時從海上看不到的東西先不畫（崖頂後面、海灣兩側以外的場景物件與單位），手機才跑得順；過場一結束全部放回來。
## 平常的鏡頭只看 170 公尺，過場要看 300 公尺，不藏的話艙內那個鏡頭要多畫一倍的東西，而且都被懸崖擋住。
## 灘頭上看得到的障礙物、樹、鐵絲網也有兩百多個，一個一個畫要六、七百次，是整個遊戲最重的畫面：過場時同一種模型改成一次畫完。

const BEHIND := 45.0             # 崖腳往內陸幾公尺以外就看不到
const ASIDE := 230.0             # 離航道兩側多遠

const MANY := 3                   # 同一種模型有這麼多個，才合成一次畫

var _hidden: Array[Node3D] = []
var _crowds: Array[MultiMeshInstance3D] = []
var _keep := Vector3.INF

## keep＝岸砲還擊那個鏡頭要拍的砲：它和旁邊的東西不藏
func clear(battle: Node, x: float, keep: Unit = null) -> void:
	_keep = keep.pos if keep else Vector3.INF
	for i in battle.map.props.size():
		var p: Node3D = battle.map.props[i]
		if p:
			var info: Dictionary = battle.map.prop_info[i]
			_hide(p, info.x, info.z, x)
	for u: Unit in battle.combat.units:
		_hide(u, u.pos.x, u.pos.z, x)
	_gather(battle)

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
	if _keep != Vector3.INF and Vector2(nx - _keep.x, nz - _keep.z).length() < 30.0:
		return
	if n.visible and (nz > MapGeo.cliff(nx) + BEHIND or absf(nx - x) > ASIDE):
		n.visible = false
		_hidden.append(n)

func restore() -> void:
	for n in _hidden:
		if is_instance_valid(n):
			n.visible = true
	_hidden.clear()
	for mi in _crowds:
		mi.queue_free()
	_crowds.clear()
