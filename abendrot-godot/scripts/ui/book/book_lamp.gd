class_name BookLamp
extends RefCounted
## 百科示範哨站的探照燈：燈左右掃，光柱照在腳邊的地上。怎麼照、光柱長什麼樣子都用戰場那一份（battle/searchlight.gd）。
## 和戰場唯一的差別是照得近：戰場照 45～70 公尺外，百科的鏡頭看不到那麼遠。

const FAR := 15.0                # 照在離塔多遠的地上（公尺）
const SIDE := -0.95              # 以哪一邊為中心掃（弧度）：預設鏡頭在左前方，往正前方照會整道光擋在塔前面
const SWEEP := 0.6               # 左右各掃多少（弧度）
const TURN := 0.9

var _pan: Node3D
var _tilt: Node3D
var _eye: Node3D
var _look: Searchlight.Look

static func has(u: Unit) -> bool:
	return u.data.get("lamp") is Dictionary

func arm(u: Unit, fx: Node3D) -> void:
	off(true)
	_pan = null
	if not has(u):
		return
	_pan = u.get_node_or_null(u.data.lamp.pan) as Node3D
	_tilt = u.get_node_or_null(u.data.lamp.tilt) as Node3D
	_eye = u.get_node_or_null(u.data.lamp.eye) as Node3D
	_look = Searchlight.Look.new(fx)
	_look.hide()

## on＝亮著掃；熄燈時燈慢慢轉回正前方
func step(u: Unit, on: bool, t: float, dt: float) -> void:
	if _pan == null or not is_instance_valid(_pan):
		return
	var want := Vector2.ZERO
	if on:
		var a := u.yaw + SIDE + sin(t * 0.7) * SWEEP
		var from := _eye.global_position
		want = Searchlight.aim(from, Vector3(from.x + sin(a) * FAR, 0.0, from.z + cos(a) * FAR))
		want.x = angle_difference(u.yaw, want.x)
	_pan.rotation.y = rotate_toward(_pan.rotation.y, want.x, TURN * dt)
	_tilt.rotation.x = move_toward(_tilt.rotation.x, want.y, TURN * 0.7 * dt)
	if on:
		Searchlight.shine(_look, _eye)
	else:
		_look.hide()

func off(gone := false) -> void:
	if _look == null:
		return
	if gone and is_instance_valid(_look.beam):
		_look.free_all()
	elif not gone:
		_look.hide()
	if gone:
		_look = null
