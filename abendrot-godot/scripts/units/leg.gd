class_name Leg
extends RefCounted
## 一條腿：三節模型、髖關節與落腳點、兩節長度、踝高、膝蓋彎的方向，以及這一步走到哪裡。

var up: Node3D                   # 大腿
var lo: Node3D                   # 小腿
var ft: Node3D                   # 腳掌
var hip: Vector3                 # 髖關節（車體座標）
var home: Vector3                # 站立時腳該在的位置（車體座標）
var pole: Vector3                # 膝蓋彎的方向（車體座標）
var l1: float                    # 大腿長
var l2: float                    # 小腿長
var ank: float                   # 踝高
var grp: int                     # 步伐分組：同組的腿一起動
var foot: Vector3                # 腳現在的位置（世界座標）
var from: Vector3                # 這一步的起點
var to: Vector3                  # 這一步的終點
var t := 1.0                     # 這一步的進度（1＝踩在地上）
var yaw := 0.0                   # 腳掌朝向
var off := 0.0                   # 離該踩的位置多遠
var part: Part                   # 這條腿對應的部位（斷了就不再動）

static func from_data(owner: Node, d: Dictionary) -> Leg:
	var l := Leg.new()
	l.up = owner.get_node(d.up)
	l.lo = owner.get_node(d.lo)
	l.ft = owner.get_node(d.ft)
	l.hip = d.hip
	l.home = d.home
	l.pole = d.pole
	l.l1 = d.l1
	l.l2 = d.l2
	l.ank = d.ank
	l.grp = int(d.get("grp", 0))
	return l

## 腳可以離「站立時該在的位置」多遠，腿還拉得住（公尺）。body_h＝車體離地高度。
## 用腿長的 93% 當上限：完全打直的腿看起來像被扯開，而且沒有餘裕吸收車體起伏
func room(body_h: float) -> float:
	var reach := (l1 + l2) * 0.93
	var drop := body_h + hip.y - ank
	var flat := Vector2(home.x - hip.x, home.z - hip.z).length()
	return maxf(0.12, sqrt(maxf(0.0, reach * reach - drop * drop)) - flat)

## 依髖關節和腳的位置解出大腿、小腿的角度（兩節反向運動學）
func solve(hip_world: Vector3, body_yaw: float, reverse_knee: bool, foot_pitch: float) -> void:
	var ankle := foot + Vector3(0.0, ank, 0.0)
	var dir := ankle - hip_world
	var reach := clampf(dir.length(), absf(l1 - l2) + 0.1, l1 + l2 - 0.02)
	dir = dir.normalized()
	var p := pole.rotated(Vector3.UP, body_yaw)
	p = (p - dir * p.dot(dir)).normalized()
	var ca := clampf((l1 * l1 + reach * reach - l2 * l2) / (2.0 * l1 * reach), -1.0, 1.0)
	var knee := hip_world + dir * (l1 * ca) + p * (l1 * sqrt(1.0 - ca * ca))
	ankle = hip_world + dir * reach
	_bone(up, hip_world, knee, p)
	_bone(lo, knee, ankle, -p if reverse_knee else p)
	ft.global_transform = Transform3D(Basis.from_euler(Vector3(foot_pitch, yaw, 0.0), EULER_ORDER_YXZ), ankle - Vector3(0.0, ank, 0.0))

## 腿的一節：原點放在上端，Y 軸指向上端，Z 軸朝膝蓋彎的方向
static func _bone(n: Node3D, top: Vector3, bottom: Vector3, bend: Vector3) -> void:
	var y := (top - bottom).normalized()
	var z := (bend - y * bend.dot(y)).normalized()
	n.global_transform = Transform3D(Basis(y.cross(z), y, z), top)
