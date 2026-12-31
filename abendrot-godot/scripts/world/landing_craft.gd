class_name LandingCraft
extends Node3D
## 盟軍登陸艇：模型由 tools/blender/boats.py 產生（尺寸與載重的根據寫在那裡）。船頭朝 +Z，長 18、寬 6.4 公尺。
## 原點在滿載水線的正中央，所以浮在海上就是 y＝0。float_at() 擺船、drop_ramp()／raise_ramp() 收放跳板。

const BOW := 9.0                 # 船中心到船頭
const DECK := 0.3                # 貨艙甲板比水線高多少
const RAMP := 3.0                # 跳板長
const HINGE := Vector3(0, DECK, BOW - 0.05)
const RAMP_UP := -1.36           # 收起：幾乎直立、往前斜 12 度
const DRAFT := 0.8               # 滿載吃水
const FALL := 3.4                # 跳板倒下的角加速度（桿子倒下是 1.5 × 9.8 ÷ 3 ＝ 4.9，絞盤的煞車拖住約三成）
const WINCH := 0.42              # 絞盤收跳板的速度（弧度／秒）
const SHEAVE := Vector3(0, 2.9, 8.3)     # 船艏立柱上的滑輪
const GUNS: Array[Vector3] = [Vector3(1.95, 2.98, -3.47), Vector3(-1.95, 2.98, -3.47)]      # 兩挺機槍的槍口
## 船員（world/people.gd 的 2D 人物）：誰、皮帶的位置。手的位置對著模型上的舵輪與機槍握把（tools/blender/boats.py）
const CREW := [["usn_coxswain", Vector3(-0.95, 2.84, -6.82)], ["usn_gunner", Vector3(1.95, 2.77, -5.78)], ["usn_gunner", Vector3(-1.95, 2.77, -5.78)]]
const HULK := 0x4c5040           # 中彈時碎屑的顏色

static var _cable_mesh: ArrayMesh      # 鋼索的網格，每艘船共用
var ramp := Node3D.new()
var crew: Array[People] = []
var cargo: MeshInstance3D        # 後續波次載的補給；座機那艘沒有
var angle := RAMP_UP              # 跳板現在的角度。不要讀 ramp.rotation.x 來判斷：讀回來有誤差，會永遠差一點點
var _swing := 0.0                # 跳板倒下的角速度
var _cable := MeshInstance3D.new()
var _wake := MeshInstance3D.new()
var _foam: Mesh                  # 擋彈外形不能包含浪花，擱淺時先收起來
var _props := PackedInt32Array() # 擱淺時登記在地圖上的擋路物件
var _ident: ShaderMaterial
var _skins: Array[MeshInstance3D] = []

static var _surface: ShaderMaterial
static var _burnt: ShaderMaterial

func _init(wreck := false, number := -1) -> void:
	_ident = Gfx.ident_material(Gfx.next_obj(), 0.0)
	if _surface == null:
		_surface = ShaderMaterial.new()
		_surface.shader = Gfx.UNIT_SHADER
		_burnt = _surface.duplicate()
		_burnt.set_shader_parameter("burn", 0.85)
	_skin(self, load("res://assets/boats/%s.res" % ("lcm_wreck" if wreck else "lcm_hull")))
	ramp.position = HINGE
	add_child(ramp)
	_skin(ramp, preload("res://assets/boats/lcm_ramp.res"))
	add_child(_cable)
	_cable.mesh = _cables()
	Gfx.dress(_cable, _surface, _ident)
	if wreck:
		set_ramp(0.5)
		char_black()
		return
	set_ramp(RAMP_UP)
	_skin(self, _number(number if number >= 0 else randi_range(10, 89)))
	for c: Array in CREW:
		crew.append(People.add(self, c[0], c[1], 0.0, _ident))
	var plane := PlaneMesh.new()
	plane.size = Vector2(28, 46)
	plane.center_offset = Vector3(0, 0, -12)
	_foam = plane
	_wake.mesh = plane
	_wake.layers = Gfx.LAYER_COLOR
	_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var foam := ShaderMaterial.new()
	foam.shader = preload("res://shaders/wake.gdshader")
	_wake.material_override = foam
	add_child(_wake)
	set_wake(0.0)

func _skin(parent: Node3D, mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	Gfx.dress(mi, _surface, _ident)
	parent.add_child(mi)
	_skins.append(mi)
	return mi

## 裝上補給（後續波次）
func stow() -> void:
	cargo = _skin(self, preload("res://assets/boats/lcm_sled.res"))
	cargo.position = Vector3(0, DECK, 1.0)

## 燒過的樣子：船員棄船，不留在上面
func char_black() -> void:
	for who in crew:
		who.queue_free()
	crew.clear()
	for mi in _skins:
		mi.material_override = _burnt

## 擺船：at 是船中心（y 是水面起伏）、pitch 正的是低頭。浪花永遠平貼海面，不跟著船搖
func float_at(at: Vector3, yaw := 0.0, pitch := 0.0, roll := 0.0) -> void:
	transform = Transform3D(Basis.from_euler(Vector3(pitch, yaw, roll)), at)
	_wake.transform = transform.affine_inverse() * Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, 0.05, at.z))

## 浪花大小：0＝停著、1＝全速
func set_wake(k: float) -> void:
	_wake.visible = k > 0.02
	if _wake.visible:
		(_wake.material_override as ShaderMaterial).set_shader_parameter("power", k)

func set_ramp(to: float) -> void:
	angle = to
	ramp.rotation.x = to
	_cable.transform = rope_at(to)

## 跳板在這個角度時，滑輪到跳板那一段鋼索怎麼擺（絞盤到滑輪那一段是固定的，畫在模型裡）。百科的登陸艇也用這一份
static func rope_at(a: float) -> Transform3D:
	var lug := HINGE + Vector3(0, 0.16 * cos(a) - 2.35 * sin(a), 2.35 * cos(a) + 0.16 * sin(a))      # 跳板上的掛耳
	var d := lug - SHEAVE
	return Transform3D(Basis(Vector3.RIGHT, -atan2(d.y, d.z)).scaled_local(Vector3(1, 1, d.length())), SHEAVE)

## 跳板碰到地面時的角度
func ramp_floor() -> float:
	var h := to_global(HINGE)
	var tip := to_global(HINGE + Vector3(0, 0, RAMP))
	return clampf(asin(clampf((h.y - 0.12 - maxf(0.0, Gfx.height(tip.x, tip.z))) / RAMP, -0.2, 0.8)) - rotation.x, -0.15, 0.8)

## 鬆開絞盤，跳板靠自己的重量往前倒。砸到地面的那一刻（以及之後）回傳 true
func drop_ramp(dt: float) -> bool:
	var down := ramp_floor()
	if angle >= down:
		return true
	_swing += FALL * sin(maxf(angle + PI * 0.5, 0.05)) * dt      # 離直立越多，重量的力臂越長，倒得越快
	set_ramp(minf(down, angle + _swing * dt))
	if angle < down:
		return false
	_swing = 0.0
	return true

## 絞盤把跳板拉起來。全部收好時回傳 true
func raise_ramp(dt: float) -> bool:
	set_ramp(maxf(RAMP_UP, angle - WINCH * dt))
	return angle <= RAMP_UP

## 站在船上時腳下多高：甲板、跳板，再往前就是地面（unit.gd 的 floor_at）
func floor_y(x: float, z: float) -> float:
	var p := Vector3(x - position.x, 0, z - position.z).rotated(Vector3.UP, -rotation.y)
	var ground := Gfx.height(x, z)
	if p.z > HINGE.z + RAMP:
		return ground
	var at := Vector3(p.x, DECK + 0.05, minf(p.z, HINGE.z))
	if p.z > HINGE.z:                   # 跳板上：沿著跳板的斜度
		at += Vector3(0, -sin(angle), cos(angle)) * (p.z - HINGE.z)
	return maxf((transform * at).y, ground)

## 擱淺後擋路、擋彈：船身 18 公尺長，用前後四個圓當擋路範圍，擋彈用整艘船的外形
func obstruct(map: GameMap) -> void:
	set_wake(0.0)
	_wake.mesh = null
	for along: float in [-2.2, -6.4, 2.2, 6.4]:
		var node: Node3D = self
		if not _props.is_empty():
			node = Node3D.new()
			add_child(node)
		var at := position + basis.z * along
		_props.append(map.props.size())
		map.add_prop(node, {"kind": "solid", "metal": true, "r": 3.0, "col": HULK, "x": at.x, "z": at.z})

## 退灘離開：不再擋路
func release(map: GameMap) -> void:
	for i in _props:
		map.take_prop(i)
	_props.clear()
	for b in find_children("*", "StaticBody3D", true, false):
		b.queue_free()
	_wake.mesh = _foam

## 左右兩條長 1 公尺、朝 +Z 的鋼索；set_ramp() 再拉到需要的長度
static func _cables() -> ArrayMesh:
	if _cable_mesh == null:
		var acc := {}
		for sd: float in [-1.0, 1.0]:
			_quad_box(acc, Vector3(sd * 2.6 - 0.035, -0.035, 0), Vector3(sd * 2.6 + 0.035, 0.035, 1), Color(0.16, 0.155, 0.14), 201)
		_cable_mesh = _mesh(acc)
	return _cable_mesh

## 船艏兩側的編號（兩位數，七段式的粗體）
static func _number(n: int) -> ArrayMesh:
	const SEG := ["abcdef", "bc", "abged", "abgcd", "fgbc", "afgcd", "afgecd", "abc", "abcdefg", "abcdfg"]
	const BOX := {"a": [0, 0.78, 0.5, 0.92], "d": [0, 0, 0.5, 0.14], "g": [0, 0.39, 0.5, 0.53], "f": [0, 0.39, 0.15, 0.92], "e": [0, 0, 0.15, 0.53], "b": [0.35, 0.39, 0.5, 0.92], "c": [0.35, 0, 0.5, 0.53]}
	var acc := {}
	for sd: float in [-1.0, 1.0]:
		for i in 2:
			for s: String in SEG[(n / 10 if i == 0 else n) % 10]:
				var b: Array = BOX[s]
				var u0: float = 5.75 + (i if sd < 0.0 else 1 - i) * 0.68
				var z0: float = b[0] if sd < 0.0 else 0.5 - b[2]       # 從左舷看，船頭在左邊：數字要反過來排
				var z1: float = b[2] if sd < 0.0 else 0.5 - b[0]
				_quad_box(acc, Vector3(minf(sd * 3.19, sd * 3.225), 1.5 + b[1] * 0.85, u0 + z0), Vector3(maxf(sd * 3.19, sd * 3.225), 1.5 + b[3] * 0.85, u0 + z1), Color(0.79, 0.77, 0.68), 90)
	return _mesh(acc)

static func _quad_box(acc: Dictionary, lo: Vector3, hi: Vector3, col: Color, part: int) -> void:
	if acc.is_empty():
		acc.merge({"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "x": PackedFloat32Array(), "i": PackedInt32Array()})
	var m := BoxMesh.new()
	m.size = hi - lo
	var a := m.get_mesh_arrays()
	var base: int = acc.v.size()
	for v: Vector3 in a[Mesh.ARRAY_VERTEX]:
		acc.v.append(v + (lo + hi) * 0.5)
		acc.c.append(col)
		acc.x.append_array(PackedFloat32Array([15 / 255.0, part / 255.0, 0.0, 1.0]))      # 一定要存成小數：相容性算繪器讀位元組格式只讀得到第一個
	acc.n.append_array(a[Mesh.ARRAY_NORMAL])
	for i: int in a[Mesh.ARRAY_INDEX]:
		acc.i.append(base + i)

static func _mesh(acc: Dictionary) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = acc.v
	arr[Mesh.ARRAY_NORMAL] = acc.n
	arr[Mesh.ARRAY_COLOR] = acc.c
	arr[Mesh.ARRAY_CUSTOM0] = acc.x
	arr[Mesh.ARRAY_INDEX] = acc.i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return mesh
