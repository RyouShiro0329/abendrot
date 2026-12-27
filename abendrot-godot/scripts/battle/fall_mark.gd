class_name FallMark
extends RefCounted
## 大口徑砲彈會落在哪裡：貼著地面的警戒圈（主人 2026-12-27：原本的閃爍紅星「看起來有點微妙」，換掉）。
## 外圈＝爆風範圍，固定不動；裡面一道橘黃色的圈隨砲彈接近往中心縮，縮到底就落地；圈掃過的地方留下斜紋，斜紋鋪滿＝時間到。
## 為什麼這樣畫：玩家要看懂的只有兩件事——站在這裡會不會中、還有幾秒可以走。前者看外圈，後者看斜紋鋪了多少。
## 畫法在 shaders/fall_mark.gdshader。目前只有列車砲用（battle/ai/rail_gun.gd）。

const SHADER := preload("res://shaders/fall_mark.gdshader")
const AROUND := 56               # 一圈切幾段
const ACROSS := 9                # 從中心到外圈切幾段（跟著地形起伏）

class Spot:
	var shell: Rockets.Shell
	var at: Vector3
	var total := 1.0             # 剛標出來的時候離落地幾秒
	var left := 1.0              # 還剩幾秒
	var view: MeshInstance3D

var list: Array[Spot] = []

func add(shell: Rockets.Shell, at: Vector3, radius: float, parent: Node3D) -> void:
	var s := Spot.new()
	s.shell = shell
	s.at = at
	s.total = maxf(_eta(shell, at.y), 0.1)
	s.left = s.total
	s.view = make(at, radius)
	parent.add_child(s.view)
	list.append(s)

## 每幀：砲彈還在飛就更新，落地了就收掉
func step(rockets: Rockets) -> void:
	for i in range(list.size() - 1, -1, -1):
		var s := list[i]
		if not rockets.flying(s.shell):
			s.view.queue_free()
			list.remove_at(i)
			continue
		s.left = _eta(s.shell, s.at.y)
		(s.view.material_override as ShaderMaterial).set_shader_parameter("left", clampf(s.left / s.total, 0.0, 1.0))

func clear() -> void:
	for s in list:
		s.view.queue_free()
	list.clear()

## 照拋物線，還要幾秒落到這個高度
static func _eta(shell: Rockets.Shell, ground: float) -> float:
	var up := shell.v.y
	return (up + sqrt(maxf(up * up + 19.6 * (shell.p.y - ground), 0.0))) / 9.8

## 一片貼著地形的圓盤（水面上貼著水面）。預熱也用（render/preheat.gd）
static func make(at: Vector3, radius: float) -> MeshInstance3D:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in ACROSS + 1:
		for i in AROUND + 1:
			var a := TAU * i / AROUND
			var o := Vector2(sin(a), cos(a)) * j / ACROSS
			var y := maxf(Gfx.height(at.x + o.x * radius, at.z + o.y * radius), 0.0)
			v.append(Vector3(o.x * radius, y - at.y, o.y * radius))
			uv.append(o * radius)
			if j < ACROSS and i < AROUND:
				var k := j * (AROUND + 1) + i
				idx.append_array([k, k + AROUND + 1, k + 1, k + 1, k + AROUND + 1, k + AROUND + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("radius", radius)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.layers = Gfx.LAYER_COLOR
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
