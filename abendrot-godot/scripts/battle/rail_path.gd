class_name RailPath
extends RefCounted
## 一條鐵路的幾何：沿線走多遠是在哪裡、離某一點最近的是線上哪裡、一節車廂架在前後兩個轉向架上時的位置與方向。
## 「沿線多遠」從頭（0）量到尾（length）。超出頭尾的部分順著最後的方向直直延伸，車廂開出地圖邊緣時才有地方去。
## 列車怎麼開在 battle/armored_train.gd，軌道有沒有被佔住在 battle/rail_traffic.gd。

const RAIL := 0.3                # 鐵軌面比地面高多少
const SPAN := 1.5

var length := 0.0
var _q := PackedVector2Array()
var _run := PackedFloat32Array() # 走到每一點時累計多遠

## line＝[[x, z], …]
func _init(line: Array) -> void:
	for p: Array in line:
		var at := Vector2(float(p[0]), float(p[1]))
		if not _q.is_empty():
			var step := _q[-1].distance_to(at)
			if step < 0.01:
				continue                 # 重複的點：方向算不出來
			length += step
		_q.append(at)
		_run.append(length)

func usable() -> bool:
	return _q.size() >= 2

func at(s: float) -> Vector2:
	var i := clampi(_run.bsearch(s) - 1, 0, _q.size() - 2)
	return _q[i].lerp(_q[i + 1], (s - _run[i]) / (_run[i + 1] - _run[i]))

## 鐵軌面上的那一點。高度取前後 SPAN 公尺三點的中間值：鐵橋一段一段的橋面之間有一公尺寬的縫，照量到的高度走，車廂過橋時會跳一下
func on_rail(s: float) -> Vector3:
	var p := at(s)
	var h := [_ground(s - SPAN), Gfx.height(p.x, p.y), _ground(s + SPAN)]
	h.sort()
	return Vector3(p.x, h[1] + RAIL, p.y)

func _ground(s: float) -> float:
	var p := at(s)
	return Gfx.height(p.x, p.y)

## 線上離（x, z）最近的地方
func near(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := 0.0
	var gap := INF
	for i in _q.size() - 1:
		var d := _q[i + 1] - _q[i]
		var t := clampf((p - _q[i]).dot(d) / d.length_squared(), 0.0, 1.0)
		var g := p.distance_to(_q[i] + d * t)
		if g < gap:
			gap = g
			best = _run[i] + d.length() * t
	return best

## 一節車廂：中心在 s、前後轉向架各離中心 bogie 公尺、車頭朝線尾（face＝1）或線頭（-1）。
## 兩個轉向架各自踩在軌道上，車身是連接兩點的直線，所以過彎時會自己跟著轉。回傳 [中心位置, 方向, 俯仰（給 Unit.tilt_target.x）]
func stand(s: float, bogie: float, face: float) -> Array:
	var a := on_rail(s + bogie * face)
	var b := on_rail(s - bogie * face)
	var d := a - b
	return [(a + b) / 2.0, atan2(d.x, d.z), -atan2(d.y, Vector2(d.x, d.z).length())]
