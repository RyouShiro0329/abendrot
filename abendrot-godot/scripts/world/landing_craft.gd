class_name LandingCraft
extends Node3D
## 盟軍登陸艇（照舊版 theater.js 的積木做法）：平底鋼殼、船艏跳板、艉部駕駛艙。船頭朝 +Z，長 15 公尺。
## ramp 是跳板，轉 rotation.x：-1.45 收起、0.35 放下、0.9 是擱淺殘骸垂下來的樣子。

var ramp := Node3D.new()
var _ident: ShaderMaterial
static var _surface: ShaderMaterial

func _init(wreck := false) -> void:
	_ident = Gfx.ident_material(Gfx.next_obj(), 0.0)
	var o := [0x3a3833, 0x2f2d29, 0x45423c] if wreck else [0x5d6148, 0x4f5342, 0x6c705a]
	var dark := 0x26282a
	var hull := {}
	_box(hull, Vector3(5.4, 1.5, 15), Vector3(0, 0.2, 0), o[1], 6)
	_box(hull, Vector3(5.6, 0.25, 15.2), Vector3(0, 1, 0), o[0], 6)
	_box(hull, Vector3(4.4, 0.15, 11), Vector3(0, 0.8, 0.6), o[2], 6)
	for sd in [-1.0, 1.0]:
		_box(hull, Vector3(0.3, 2.4, 12.4), Vector3(sd * 2.65, 2.1, 0.4), o[0], 6)
		_box(hull, Vector3(0.36, 0.12, 12.6), Vector3(sd * 2.65, 3.32, 0.4), o[2], 6)
		_box(hull, Vector3(0.05, 0.9, 0.9), Vector3(sd * 2.82, 2.3, 2), 0xe8e2cc, 0, Vector3(0, 0, sd * 0.785))
		_cyl(hull, 0.16, 0.16, 2.0, Vector3(sd * 1.9, 4.6, -7.2), 0x3b3833, 2)      # 排氣管
		_cyl(hull, 0.22, 0.18, 0.3, Vector3(sd * 1.9, 5.7, -7.2), dark, 2)          # 排氣管口
		_box(hull, Vector3(0.08, 0.9, 1.6), Vector3(sd * 2.5, 2.4, -6.6), dark, 0)  # 進氣格柵
	_box(hull, Vector3(5, 2.6, 2.6), Vector3(0, 2.4, -6.2), o[0], 6)
	_box(hull, Vector3(3.2, 0.5, 0.08), Vector3(0, 3.1, -4.88), 0x1c1c1a, 0)
	_box(hull, Vector3(2.6, 1.2, 1.4), Vector3(0, 4.3, -6.5), o[2], 6)
	_commit(self, hull)
	ramp.position = Vector3(0, 0.9, 7.4)
	add_child(ramp)
	var rp := {}
	_box(rp, Vector3(4.6, 0.25, 3.6), Vector3(0, 0, 1.8), o[1], 6)
	for i in 6:
		_box(rp, Vector3(4.4, 0.08, 0.12), Vector3(0, 0.16, 0.4 + i * 0.55), o[2], 6)
	for sd in [-1.0, 1.0]:
		_box(rp, Vector3(0.2, 0.6, 3.6), Vector3(sd * 2.2, 0.3, 1.8), o[0], 6)
	_commit(ramp, rp)
	ramp.rotation.x = 0.9 if wreck else -1.45

## 舊版積木的材質種類（k）：0 素面、2 砲鋼、6 帆布條紋（舊版登陸艇的船殼就是這種條紋，2026-12-21 主人嫌 Godot 版「好粗糙」才補上）。
## 用單位的表面著色器畫，頂點顏色直接給（色鍵 15＝用頂點顏色），CUSTOM0 帶材質種類與環境遮蔽。
func _box(acc: Dictionary, size: Vector3, at: Vector3, color: int, kind: int, rot := Vector3.ZERO) -> void:
	var m := BoxMesh.new()
	m.size = size
	_add(acc, m.get_mesh_arrays(), Transform3D(Basis.from_euler(rot), at), color, kind)

func _cyl(acc: Dictionary, r_top: float, r_bot: float, h: float, at: Vector3, color: int, kind: int) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	m.radial_segments = 10
	m.rings = 1
	_add(acc, m.get_mesh_arrays(), Transform3D(Basis.IDENTITY, at), color, kind)

func _add(acc: Dictionary, a: Array, t: Transform3D, color: int, kind: int) -> void:
	if acc.is_empty():
		acc.merge({"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "x": PackedByteArray(), "i": PackedInt32Array()})
	var base: int = (acc.v as PackedVector3Array).size()
	var col := Gfx.hex(color)
	var seed := int(acc.get("seed", 0)) + 37
	acc.seed = seed
	for v: Vector3 in a[Mesh.ARRAY_VERTEX]:
		acc.v.append(t * v)
		acc.c.append(Color(col.x, col.y, col.z))
		acc.x.append_array(PackedByteArray([15, seed % 256, kind, 255]))
	for nrm: Vector3 in a[Mesh.ARRAY_NORMAL]:
		acc.n.append((t.basis * nrm).normalized())
	for i: int in a[Mesh.ARRAY_INDEX]:
		acc.i.append(base + i)

func _commit(parent: Node3D, acc: Dictionary) -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = acc.v
	arr[Mesh.ARRAY_NORMAL] = acc.n
	arr[Mesh.ARRAY_COLOR] = acc.c
	arr[Mesh.ARRAY_CUSTOM0] = acc.x
	arr[Mesh.ARRAY_INDEX] = acc.i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if _surface == null:
		_surface = ShaderMaterial.new()
		_surface.shader = Gfx.UNIT_SHADER
	Gfx.dress(mi, _surface, _ident)
	parent.add_child(mi)
