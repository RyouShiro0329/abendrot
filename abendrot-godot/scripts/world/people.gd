class_name People
extends MeshInstance3D
## 坐在車上、飛機上的人：一片永遠立著面向鏡頭的圖，依鏡頭在他的哪一邊、多高、多遠，從圖集（assets/people/，tools/blender/people.py 拍的）挑一格。
## 用法：People.add(掛在哪個節點, "us_tanker", 皮帶的位置, 面向（弧度，0＝朝 +z）, 車子的編號材質) → 回傳節點，不要了就 queue_free()。
##   站在登陸艇上的人在 world/landing_craft.gd 的 CREW。
##   或 People.seat("sherman", 部位, 編號材質)：照 SEATS 坐進車長艙口、座艙；部位是 Allies.build() 回傳的那一份。
## 掛著的東西轉了、傾斜了，挑圖與影子都會跟著對。

const DIR := "res://assets/people/"
const SEEN := 110.0                 # 鏡頭多遠以內才畫：再遠只剩一兩格
const OFF := 99.0
const STICK := 0.11                 # 超過兩格中線多少才換圖（占一格的幾成）：剛好在中線上時才不會來回抖

## 誰坐在哪裡：掛在哪個部位、皮帶的位置（那個部位的座標，公尺）、面向（度，正的是往左）、大小
const SEATS := {
	"sherman": {"on": "tur", "at": Vector3(-0.43, 0.70, -0.38), "who": "us_tanker", "yaw": 20.0, "size": 1.0},
	"churchill": {"on": "tur", "at": Vector3(0.42, 0.93, -0.43), "who": "gb_tanker", "yaw": 0.0, "size": 1.0},
	"spitfire": {"on": "hull", "at": Vector3(0.0, -0.10, -1.73), "who": "raf_pilot", "yaw": 0.0, "size": 1.0},
}

static var _book := {}              # 名稱 → 圖集的資料
static var _quad: ArrayMesh

var surface: ShaderMaterial
var ident: ShaderMaterial

var inside := false:                # 縮進車裡了
	set(to):
		inside = to
		visible = visible and not to
## 會動的人（基地的維修兵）：圖集裡一格動作接一格往下排，這是現在演到第幾格。資料裡的 beats＝總共幾格，沒寫就是不會動
var beats := 1
var beat := 0:
	set(to):
		to = posmod(to, beats)
		if to != beat:
			beat = to
			_cue()
var _middle := Vector3.ZERO         # 圖中央（從皮帶量）
var _rows := PackedFloat32Array()   # 各排的仰角；不是這一格動作的排寫成 OFF，怎麼挑都不會挑到
var _all := PackedFloat32Array()
var _turns := 8                     # 一圈拍幾個方位
var _dir := -1
var _row := 0

## mark：車子的編號材質（同一個物件，外輪廓連在一起），或自己指定物件編號（數字）
static func add(parent: Node3D, who: String, at: Vector3, yaw := 0.0, mark: Variant = 0, size := 1.0) -> People:
	var p := People.new()
	p._dress(who, mark)
	p.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)
	parent.add_child(p)
	return p

static func seat(kit: String, parts: Dictionary, mark: Variant = 0) -> People:
	var s: Dictionary = SEATS[kit]
	return add(parts[s.on], s.who, s.at, deg_to_rad(s.yaw), mark, s.size)

func _dress(who: String, mark: Variant) -> void:
	if _book.is_empty():
		_book = JSON.parse_string(FileAccess.get_file_as_string(DIR + "people.json"))
	var d: Dictionary = _book[who]
	mesh = _shape()
	surface = ShaderMaterial.new()
	surface.shader = preload("res://shaders/person.gdshader")
	ident = ShaderMaterial.new()
	ident.shader = preload("res://shaders/person_ident.gdshader")
	var boxes := PackedVector4Array()
	var ppm := PackedFloat32Array()
	for l: Array in d.levels:
		boxes.append(Vector4(l[0], l[1], l[2], l[3]))
		ppm.append(l[4])
	var el := PackedFloat32Array()
	var lean := PackedFloat32Array()
	_turns = int(d.get("turns", 8))
	for i in d.rows.size():
		el.append(deg_to_rad(d.rows[i]))
		lean.append(deg_to_rad(d.lean[i]))
	_all = el
	beats = int(d.get("beats", 1))
	_middle = Vector3(d.centre[0], d.centre[1] - d.belt, d.centre[2])
	var same := {"atlas": load(DIR + who + ".png"), "levels": boxes, "ppm": ppm, "row_el": el, "row_lean": lean, "rows": _all.size(), "turns": _turns, "frame": Vector2(d.frame[0], d.frame[1]), "centre": _middle, "span": d.span, "pal_y": d.size[1] - 1}
	for k: String in same:
		surface.set_shader_parameter(k, same[k])
		ident.set_shader_parameter(k, same[k])
	var from: ShaderMaterial = mark if mark is ShaderMaterial else null
	ident.set_shader_parameter("obj", from.get_shader_parameter("obj") if from else float(mark))
	ident.set_shader_parameter("flag", from.get_shader_parameter("flag") if from else 0.0)
	Gfx.dress(self, surface, ident)
	_cue()
	process_priority = 90            # 鏡頭動完才挑圖

## 換到這一格動作：只留它的那幾排可以挑（影子在著色器裡自己挑，所以仰角也要告訴它）
func _cue() -> void:
	var each := _all.size() / beats
	_rows = _all.duplicate()
	for i in _rows.size():
		if i / each != beat:
			_rows[i] = OFF
	_row = beat * each + _row % each
	for m: ShaderMaterial in [surface, ident]:
		m.set_shader_parameter("row_el", _rows)
		m.set_shader_parameter("row", _row)

## 一片 1×1 的四邊形；真正的位置在著色器裡算，所以要自己給範圍，不然會被當成在畫面外
static func _shape() -> ArrayMesh:
	if _quad:
		return _quad
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, -0.5, 0), Vector3(-0.5, 0.5, 0), Vector3(0.5, 0.5, 0), Vector3(0.5, -0.5, 0)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	_quad = ArrayMesh.new()
	_quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_quad.custom_aabb = AABB(Vector3(-1.0, -1.2, -1.0), Vector3(2.0, 2.3, 2.0))
	return _quad

func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	visible = not inside and global_position.distance_squared_to(cam.global_position) < SEEN * SEEN
	if not visible:
		return
	var v := global_transform.affine_inverse() * cam.global_position - _middle
	var az := atan2(v.x, v.z)
	var up := atan2(v.y, Vector2(v.x, v.z).length())
	var turn := TAU / _turns
	var d := _dir
	if d < 0 or absf(angle_difference(d * turn, az)) > turn * (0.5 + STICK):
		d = posmod(roundi(az / turn), _turns)
	var r := _row
	for i in _rows.size():
		if absf(_rows[i] - up) + STICK * absf(_rows[i] - _rows[r]) < absf(_rows[r] - up):
			r = i
	if d != _dir or r != _row:
		_dir = d
		_row = r
		for m: ShaderMaterial in [surface, ident]:
			m.set_shader_parameter("dir", d)
			m.set_shader_parameter("row", r)
