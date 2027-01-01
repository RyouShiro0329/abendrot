class_name HangarBase
extends Node3D
## 前進基地「灰鴉」：選單後面的場景（assets/maps/hq.scn，tools/blender/hq.py 做的）。
## 建築、車輛、物資併成三個網格，所以整個基地只畫幾次；地面的材質在 shaders/hq_ground.gdshader。會動的東西與地勤也在這裡。

var _hook: MeshInstance3D
var _sock: MeshInstance3D
var _t := 0.0

func _ready() -> void:
	var scene: Node3D = (load("res://assets/maps/hq.scn") as PackedScene).instantiate()
	var surface := Gfx.surface_material([0, 0, 0, 0, 0, 0, 0, 0])      # 顏色都存在頂點上，用不到色票
	var ident := ShaderMaterial.new()
	ident.shader = preload("res://shaders/ident_many.gdshader")
	for n: MeshInstance3D in scene.get_children():
		if n.has_meta("spots"):
			_many(n.mesh, n.get_meta("spots"), surface, ident)
			n.queue_free()
			continue
		Gfx.dress(n, surface, ident)
		if n.name == "Far":
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # 在影子的範圍外面
	add_child(scene)
	_hook = scene.get_node("Hook")
	_hook.position = scene.get_meta("hook")
	_sock = scene.get_node("Sock")
	_sock.position = scene.get_meta("sock")
	_ground()

## 同一種樹籬、樹：一次畫完
func _many(mesh: Mesh, spots: Array, surface: Material, ident: Material) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
	for q: Array in [[Gfx.LAYER_COLOR, surface], [Gfx.LAYER_IDENT, ident]]:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.layers = q[0]
		mi.material_override = q[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _ground() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	var quad := PlaneMesh.new()
	quad.size = Vector2(76.8, 76.8)
	mi.mesh = quad
	mi.position = Vector3(-10.0, 0.0, -8.0)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/hq_ground.gdshader")
	mat.set_shader_parameter("mask", load("res://assets/maps/hq_ground.png"))
	var blank := ShaderMaterial.new()
	blank.shader = preload("res://shaders/ident.gdshader")      # 編號 0：地面不描邊
	Gfx.dress(mi, mat, blank)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _process(dt: float) -> void:
	_t += dt
	_hook.rotation = Vector3(sin(_t * 0.83) * 0.022, 0.0, sin(_t * 0.61 + 1.0) * 0.018)
	_sock.rotation = Vector3(0.0, 0.5 + sin(_t * 0.37) * 0.16 + sin(_t * 1.3) * 0.05, -0.30 + sin(_t * 0.9) * 0.07)
