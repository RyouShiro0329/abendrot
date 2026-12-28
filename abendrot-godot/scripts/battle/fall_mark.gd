class_name FallMark
extends RefCounted
## 大口徑砲彈會落在哪裡：貼著地面的紅色警戒區，範圍＝爆風，整片鋪滿斜紋，開火時亮起、落地就收掉，中間不變。
## 不倒數（主人 2026-12-28：「取消縮圈直接是填滿的狀態就好了」）：先前有一道圈往中心縮來報時間，太好心了；給了警戒區已經夠，什麼時候落下要自己看砲彈、聽呼嘯聲。
## 只有列車砲用（battle/ai/rail_gun.gd），因為它很強很痛；其他砲兵都不標落點。畫法在 shaders/fall_mark.gdshader。

const SHADER := preload("res://shaders/fall_mark.gdshader")
const AROUND := 56               # 一圈切幾段
const ACROSS := 9                # 從中心到外圈切幾段（跟著地形起伏）

class Spot:
	var shell: Rockets.Shell
	var at: Vector3
	var view: MeshInstance3D

var list: Array[Spot] = []

func add(shell: Rockets.Shell, at: Vector3, radius: float, parent: Node3D) -> void:
	var s := Spot.new()
	s.shell = shell
	s.at = at
	s.view = make(at, radius)
	parent.add_child(s.view)
	list.append(s)

## 每幀：砲彈落地了就收掉
func step(rockets: Rockets) -> void:
	for i in range(list.size() - 1, -1, -1):
		if not rockets.flying(list[i].shell):
			list[i].view.queue_free()
			list.remove_at(i)

func clear() -> void:
	for s in list:
		s.view.queue_free()
	list.clear()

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
