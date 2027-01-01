class_name HangarBase
extends Node3D
## 前進基地「灰鴉」：選單後面的場景（assets/maps/hq.scn，tools/blender/hq.py 做的）。
## 建築、車輛、物資併成三個網格，所以整個基地只畫幾次；地面的材質在 shaders/hq_ground.gdshader。會動的東西與維修兵也在這裡。

var _hook: MeshInstance3D
var _sock: MeshInstance3D
var _beacon: MeshInstance3D
var _sparks := Particles.new(400)
var _weld := Vector3.ZERO           # 焊點
var _crew := {}                     # 名稱 → 人
var _burst := 1.5                   # 這一段焊接還剩幾秒；負的是停手
var _t := 0.0

const OBJ := 30                     # 維修兵的物件編號從這裡開始（基地本身從 50 起，座機用前面的）
const STEP := 0.30                  # 走路：一格動作走幾公尺
const PACE := 1.05                  # 每秒走幾公尺
## 搬彈藥的走這一條：抱著箱子走過去、空手走回來
const HAUL := [Vector3(-13.3, 1.05, -7.15), Vector3(-6.95, 1.05, -7.35)]
const REST := 1.6                   # 到了那一頭停幾秒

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
	_beacon = scene.get_node("Beacon")
	_weld = scene.get_meta("weld")
	_sparks.name = "Sparks"
	add_child(_sparks)
	_people(scene.get_meta("weld_yaw"))

func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("px_flash", Vector4.ZERO)      # 焊光是全域的，離開時要關掉

## 維修兵：焊接、搬彈藥、對清單、坐著的、站崗
func _people(weld_yaw: float) -> void:
	var spot := _weld + Basis(Vector3.UP, weld_yaw) * Vector3(0.06, 0, -0.68)
	for q: Array in [["hq_welder", Vector3(spot.x, 1.05, spot.z), weld_yaw], ["hq_loader", HAUL[0], PI / 2], ["hq_clerk", Vector3(-4.75, 1.05, 3.75), 2.1],
			["hq_sitter", Vector3(1.92, 1.05, -7.30), 0.3], ["hq_sentry", Vector3(-16.3, 1.05, -4.7), 0.45]]:
		_crew[q[0]] = People.add(self, q[0], q[1], q[2], OBJ + _crew.size())

func _act() -> void:
	_crew.hq_welder.beat = int(_t / 2.3) % 2
	_crew.hq_clerk.beat = [0, 1, 0, 1, 0, 1, 2, 2, 2, 0, 1, 2, 2][int(_t / 0.62) % 13]
	_crew.hq_sitter.beat = [0, 0, 1, 0, 0, 2, 2, 0][int(_t / 1.7) % 8]
	_crew.hq_sentry.beat = [0, 0, 1, 0, 1][int(_t / 2.9) % 5]
	var man: People = _crew.hq_loader
	var far: float = HAUL[0].distance_to(HAUL[1])
	var leg := far / PACE + REST
	var now := fmod(_t, leg * 2.0)
	var back := now >= leg
	var gone := minf(fmod(now, leg) * PACE, far)
	man.position = (HAUL[1] as Vector3).move_toward(HAUL[0], gone) if back else (HAUL[0] as Vector3).move_toward(HAUL[1], gone)
	man.rotation.y = -PI / 2 if back else PI / 2
	man.beat = (4 if back else 0) + (int(gone / STEP) % 4 if gone < far else 1)

## 電弧：一段一段地焊，每段一兩秒；光弱、範圍小，只照亮焊工和旁邊的東西
func _arc(dt: float) -> void:
	_burst -= dt
	if _burst < -1.9:
		_burst = randf_range(0.9, 2.4)
	var on := _burst > 0.0
	RenderingServer.global_shader_parameter_set("px_flash", Vector4(_weld.x, _weld.y + 0.25, _weld.z, randf_range(0.20, 0.45) if on else 0.0))
	if not on:
		return
	var glow := Particles.Dot.new()
	glow.pos = _weld + Vector3(0, 0.05, 0)
	glow.size = randf_range(0.10, 0.19)
	glow.color = Color(0.86, 0.95, 1.0)
	glow.kind = 1
	glow.life = 0.07
	glow.fade = false
	_sparks.add(glow)
	if randf() < dt * 22.0:
		var s := Particles.Dot.new()
		s.pos = glow.pos
		s.vel = Vector3(randf_range(-1.3, 1.3), randf_range(0.6, 2.2), randf_range(-1.3, 1.3))
		s.size = 0.035
		s.color = Color(1.0, 0.76, 0.36)
		s.kind = 2
		s.life = randf_range(0.25, 0.6)
		s.gravity = -7.0
		_sparks.add(s)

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
	_act()
	_arc(dt)
	_beacon.visible = fmod(_t, 2.4) < 1.1
	_hook.rotation = Vector3(sin(_t * 0.83) * 0.022, 0.0, sin(_t * 0.61 + 1.0) * 0.018)
	_sock.rotation = Vector3(0.0, 0.5 + sin(_t * 0.37) * 0.16 + sin(_t * 1.3) * 0.05, -0.30 + sin(_t * 0.9) * 0.07)
