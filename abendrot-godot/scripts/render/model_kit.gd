class_name ModelKit
extends RefCounted
## 直接拿模型檔（assets/models/）組出不是「單位」的東西：支援飛機、補給箱、炸彈。穿上像素畫風的材質就能放進戰場。

## 空中支援用的配色（舊版 PAL.air）
const AIR := [0x5d6148, 0x4f5342, 0x6c705a, 0x8a8c80, 0x5a5852, 0x26282a, 0xd8d2bd, 0x6e5a3e]

static var _materials := {}

## 一個模型。key＝模型檔名（不含副檔名）
static func part(key: String, pal: Array = AIR) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://assets/models/%s.res" % key)
	if not _materials.has(pal):
		_materials[pal] = [Gfx.surface_material(pal), Gfx.ident_material(Gfx.next_obj(), 0.0)]
	Gfx.dress(mi, _materials[pal][0], _materials[pal][1])
	return mi

## 機身加幾具螺旋槳（props＝每具的位置），整個放大 scale 倍；螺旋槳的節點名字是 prop0、prop1…
static func plane(hull: String, prop: String, props: Array, scale: float) -> Node3D:
	var g := Node3D.new()
	g.add_child(part(hull))
	for i in props.size():
		var p := part(prop)
		p.name = "prop%d" % i
		p.position = props[i]
		g.add_child(p)
	g.scale = Vector3.ONE * scale
	return g

static func spin(plane_node: Node3D, speed: float, dt: float) -> void:
	for c in plane_node.get_children():
		if str(c.name).begins_with("prop"):
			(c as Node3D).rotation.z += speed * dt
