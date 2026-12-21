class_name LandingCraft
extends Node3D
## 盟軍登陸艇（照舊版 theater.js 的積木做法）：平底鋼殼、船艏跳板、艉部駕駛艙。船頭朝 +Z，長 15 公尺。
## ramp 是跳板，轉 rotation.x：-1.45 收起、0.35 放下、0.9 是擱淺殘骸垂下來的樣子。

const SHADER := preload("res://shaders/solid.gdshader")

var ramp := Node3D.new()
var _ident: ShaderMaterial
static var _materials := {}

func _init(wreck := false) -> void:
	_ident = Gfx.ident_material(Gfx.next_obj(), 0.0)
	var o := [0x3a3833, 0x2f2d29, 0x45423c] if wreck else [0x5d6148, 0x4f5342, 0x6c705a]
	var dark := 0x26282a
	_box(self, Vector3(5.4, 1.5, 15), Vector3(0, 0.2, 0), o[1])
	_box(self, Vector3(5.6, 0.25, 15.2), Vector3(0, 1, 0), o[0])
	_box(self, Vector3(4.4, 0.15, 11), Vector3(0, 0.8, 0.6), o[2])
	for sd in [-1.0, 1.0]:
		_box(self, Vector3(0.3, 2.4, 12.4), Vector3(sd * 2.65, 2.1, 0.4), o[0])
		_box(self, Vector3(0.36, 0.12, 12.6), Vector3(sd * 2.65, 3.32, 0.4), o[2])
		_box(self, Vector3(0.05, 0.9, 0.9), Vector3(sd * 2.82, 2.3, 2), 0xe8e2cc).rotation.z = sd * 0.785
		_box(self, Vector3(0.32, 2.0, 0.32), Vector3(sd * 1.9, 4.6, -7.2), 0x3b3833)      # 排氣管
		_box(self, Vector3(0.08, 0.9, 1.6), Vector3(sd * 2.5, 2.4, -6.6), dark)
	_box(self, Vector3(5, 2.6, 2.6), Vector3(0, 2.4, -6.2), o[0])
	_box(self, Vector3(3.2, 0.5, 0.08), Vector3(0, 3.1, -4.88), 0x1c1c1a)
	_box(self, Vector3(2.6, 1.2, 1.4), Vector3(0, 4.3, -6.5), o[2])
	ramp.position = Vector3(0, 0.9, 7.4)
	add_child(ramp)
	_box(ramp, Vector3(4.6, 0.25, 3.6), Vector3(0, 0, 1.8), o[1])
	for i in 6:
		_box(ramp, Vector3(4.4, 0.08, 0.12), Vector3(0, 0.16, 0.4 + i * 0.55), o[2])
	for sd in [-1.0, 1.0]:
		_box(ramp, Vector3(0.2, 0.6, 3.6), Vector3(sd * 2.2, 0.3, 1.8), o[0])
	ramp.rotation.x = 0.9 if wreck else -1.45

func _box(parent: Node3D, size: Vector3, at: Vector3, color: int) -> MeshInstance3D:
	if not _materials.has(color):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("tint", Gfx.hex(color))
		_materials[color] = m
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = at
	Gfx.dress(mi, _materials[color], _ident)
	parent.add_child(mi)
	return mi
