class_name LandingArmada
extends Node3D
## 搶灘過場裡最遠的一層：三艘戰艦後面、海平面上的船團（巡洋艦、攻擊運輸艦、戰車登陸艦）、登陸艦上空的防空氣球。空戰在 battle/landing_raid.gd。
## 只有畫面，不挨打、不靠岸，過場一結束就整組拿掉。
## 船用背景版模型（tools/blender/convoy.py 的 convoy_*，和戰艦一樣是縮小的），一種船一次畫完，再多艘也只多畫兩次。
## 鏡頭每次換位置就重新排：以鏡頭正前方為準，一格一格往兩側排開，避開戰艦站的方位，輪廓才不會疊在一起。

const SHIPS := ["convoy_lst", "convoy_transport", "convoy_lst", "convoy_cruiser", "convoy_lst", "convoy_transport"]      # 從左排到右的順序，一直重複
const AWAY := {"convoy_lst": [235.0, 290.0], "convoy_transport": [270.0, 340.0], "convoy_cruiser": [290.0, 340.0]}      # 離鏡頭多遠
## 船頭朝哪裡：登陸艦對著岸開、運輸艦下了錨、船頭頂著海流，巡洋艦側舷對岸開砲
const HEAD := {"convoy_lst": 0.25, "convoy_transport": 1.05, "convoy_cruiser": 1.5}
const STEP := 6.0                # 每隔幾度一艘
const SPREAD := 66.0             # 正前方左右各排到幾度
const CLEAR := 3.5               # 離戰艦的方位幾度以內不擺
const OUT := 190.0               # 至少離水邊多遠，不會排到沙灘上
const BALLOON := 21.0            # 氣球離海面多高（船團縮成兩成，換算起來約一百公尺）
const SCALE := 0.33              # 氣球：照船團的比例是 0.2，放大一點才看得清楚

## 沿著戰艦隊伍一路移過去的那一段：從隊伍中間往外排，兩側排得更開，鏡頭移到哪裡、轉到哪裡海平面上都有船
const ALONG := Vector3(60, 0, 12)
const WIDER := 100.0

var _crowd := {}                 # 船的種類 → MultiMesh
var _balloons: MultiMesh
var _x := 0.0
var _scene := ""
var _surface := ShaderMaterial.new()

func _init(x: float) -> void:
	_x = x
	_surface.shader = Gfx.UNIT_SHADER
	for kind: String in AWAY:
		_crowd[kind] = _layer(Allies.mesh(kind))
	_balloons = _layer(Allies.mesh("balloon_far"))

func _layer(mesh: Mesh) -> MultiMesh:
	return LandingArmada.crowd(self, mesh, _surface, Gfx.ident_material(Gfx.next_obj(), 0.0))

## 同一種模型一次畫完：顏色、編號兩個畫面各一次，不投影子。ident 不給：模型自己帶材質、不要外輪廓的，只畫顏色
static func crowd(owner: Node3D, mesh: Mesh, surface: Material, ident: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	for skin: Array in [[Gfx.LAYER_COLOR, surface], [Gfx.LAYER_IDENT, ident]].slice(0, 2 if ident else 1):
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.layers = skin[0]
		mi.material_override = skin[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		owner.add_child(mi)
	return mm

func _fill(mm: MultiMesh, at: Array) -> void:
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])

## 換到這個鏡頭了：看得到海的才排
func sight(scene: String, cam: Camera3D) -> void:
	if scene == _scene:
		return
	var same := LandingCams.joined(_scene, scene)      # 一鏡到底：船團留在原地
	_scene = scene
	if same:
		return
	visible = Warships.CLOSE_UPS.has(scene) or Warships.SPOTS.has(scene)
	if not visible:
		return
	var ahead := -cam.global_basis.z
	var facing := atan2(ahead.x, -ahead.z)
	var eye := cam.global_position
	var spread := SPREAD
	if scene == Warships.RAISED:
		facing = 0.0
		eye = Vector3(_x, 0, MapGeo.shore(_x)) + Warships.CLOSE + ALONG
		spread = WIDER
	var busy: Array = Warships.SPOTS.get(scene, []).filter(func(s: Array) -> bool: return not s.is_empty()).map(func(s: Array) -> float: return s[0])
	var at := {}
	for kind: String in AWAY:
		at[kind] = []
	var high: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()      # 每次都排一樣，換鏡頭看起來才是同一支船團
	rng.seed = hash(scene)
	var n := 0
	var a := -spread
	while a <= spread:
		var off := a + rng.randf_range(-1.8, 1.8)
		var kind: String = SHIPS[n % SHIPS.size()]
		var far := rng.randf_range(AWAY[kind][0], AWAY[kind][1])
		var turn := rng.randf_range(-0.2, 0.2)
		a += STEP
		n += 1
		var way := facing + deg_to_rad(off)
		var p := Vector3(eye.x + sin(way) * far, 0, eye.z - cos(way) * far)
		if p.z > MapGeo.shore(_x) - OUT or busy.any(func(b: float) -> bool: return absf(b - off) < CLEAR):
			continue
		at[kind].append(Transform3D(Basis(Vector3.UP, HEAD[kind] * (1.0 if n % 4 < 2 else -1.0) + turn), p))
		if kind == "convoy_lst":
			high.append(Transform3D(Basis(Vector3.UP, 1.9 + turn * 0.3).scaled(Vector3.ONE * SCALE), p + Vector3(turn * 8.0, BALLOON + rng.randf_range(-3.0, 4.0), 0)))
	for kind: String in at:
		_fill(_crowd[kind], at[kind])
	_fill(_balloons, high)
