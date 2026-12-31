class_name LandingArmada
extends Node3D
## 搶灘過場裡最遠的一層：三艘戰艦後面、海平面上的船團（巡洋艦、攻擊運輸艦、戰車登陸艦）、登陸艦上空的防空氣球、從海上飛進內陸的噴火戰鬥機。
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

const FLIGHT := [Vector3(0, 0, 0), Vector3(17, -2, -15), Vector3(-15, 3, -14), Vector3(-31, 5, -29)]      # 四機隊形：兩架長機各帶一架僚機，像攤開的四根手指
const SPEED := 105.0             # 公尺／秒，低空巡航約每小時 380 公里
const HEIGHT := 46.0
const FLY := {"shore": 420.0}    # 哪個鏡頭飛過來、開始時離鏡頭多遠

var _crowd := {}                 # 船的種類 → MultiMesh
var _balloons: MultiMesh
var _planes: MultiMesh
var _props: MultiMesh            # 螺旋槳中間的整流罩
var _discs: MultiMesh            # 轉到看不清楚的槳葉
var _x := 0.0
var _scene := ""
var _lead := Vector3.INF         # 帶頭那一架在哪裡
var _spin := 0.0
var _surface := ShaderMaterial.new()

func _init(x: float) -> void:
	_x = x
	_surface.shader = Gfx.UNIT_SHADER
	for kind: String in AWAY:
		_crowd[kind] = _layer(Allies.mesh(kind))
	_balloons = _layer(Allies.mesh("balloon_far"))
	_planes = _layer(Allies.fused("spitfire", ["hull", "eng", "tail", "wingL", "wingR", "glass"]))
	var whirl := Allies.whirling("spitfire")
	_props = _layer(whirl[0])
	_discs = _layer(whirl[1], false)

## 同一種模型一次畫完：顏色、編號兩個畫面各一次，不投影子。solid＝false：模型自己帶材質、不要外輪廓的，只畫顏色
func _layer(mesh: Mesh, solid := true) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	for skin: Array in [[Gfx.LAYER_COLOR, _surface], [Gfx.LAYER_IDENT, Gfx.ident_material(Gfx.next_obj(), 0.0)]]:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.layers = skin[0]
		if solid:
			mi.material_override = skin[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		if not solid:
			break
	return mm

func _fill(mm: MultiMesh, at: Array) -> void:
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])

## 換到這個鏡頭了：看得到海的才排
func sight(scene: String, cam: Camera3D) -> void:
	if scene == _scene:
		return
	_scene = scene
	visible = Warships.CLOSE_UPS.has(scene) or Warships.SPOTS.has(scene)
	_lead = Vector3.INF
	if not visible:
		return
	var ahead := -cam.global_basis.z
	var facing := atan2(ahead.x, -ahead.z)
	var busy: Array = Warships.SPOTS.get(scene, []).filter(func(s: Array) -> bool: return not s.is_empty()).map(func(s: Array) -> float: return s[0])
	var at := {}
	for kind: String in AWAY:
		at[kind] = []
	var high: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()      # 每次都排一樣，換鏡頭看起來才是同一支船團
	rng.seed = hash(scene)
	var n := 0
	var a := -SPREAD
	while a <= SPREAD:
		var off := a + rng.randf_range(-1.8, 1.8)
		var kind: String = SHIPS[n % SHIPS.size()]
		var far := rng.randf_range(AWAY[kind][0], AWAY[kind][1])
		var turn := rng.randf_range(-0.2, 0.2)
		a += STEP
		n += 1
		var way := facing + deg_to_rad(off)
		var p := Vector3(cam.global_position.x + sin(way) * far, 0, cam.global_position.z - cos(way) * far)
		if p.z > MapGeo.shore(_x) - OUT or busy.any(func(b: float) -> bool: return absf(b - off) < CLEAR):
			continue
		at[kind].append(Transform3D(Basis(Vector3.UP, HEAD[kind] * (1.0 if n % 4 < 2 else -1.0) + turn), p))
		if kind == "convoy_lst":
			high.append(Transform3D(Basis(Vector3.UP, 1.9 + turn * 0.3).scaled(Vector3.ONE * SCALE), p + Vector3(turn * 8.0, BALLOON + rng.randf_range(-3.0, 4.0), 0)))
	for kind: String in at:
		_fill(_crowd[kind], at[kind])
	_fill(_balloons, high)
	_fill(_planes, [])
	_fill(_props, [])
	_fill(_discs, [])
	if FLY.has(scene):
		_lead = Vector3(cam.global_position.x + 10.0, HEIGHT, cam.global_position.z - float(FLY[scene]))
		_planes.instance_count = FLIGHT.size()
		_props.instance_count = FLIGHT.size()
		_discs.instance_count = FLIGHT.size()
		_step_flight(0.0)

func _process(dt: float) -> void:
	if _lead != Vector3.INF:
		_step_flight(dt)

func _step_flight(dt: float) -> void:
	_lead.z += SPEED * dt
	_spin += Allies.WHIRL * dt
	for i in FLIGHT.size():
		var t := Transform3D(Basis.from_euler(Vector3(0, 0, sin(_spin * 0.07 + i * 1.7) * 0.05)), _lead + FLIGHT[i] + Vector3(0, sin(_spin * 0.05 + i) * 0.5, 0))
		_planes.set_instance_transform(i, t)
		var nose := t.translated_local(Allies.place("spitfire", "prop"))
		_props.set_instance_transform(i, nose)
		_discs.set_instance_transform(i, nose.rotated_local(Vector3.BACK, _spin + i))
	Sound.i.engine(get_instance_id(), "prop", 1.0, 1.15, _lead, dt)
