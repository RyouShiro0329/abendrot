class_name BombMesh
extends RefCounted
## 小型攻擊直升機（鬼臉天蛾兩款）的炸彈和機身是同一個網格，丟出去之後機身上還掛著。這裡把那兩枚拆成自己的網格（th_bomb、thp_bomb），
## 掛回機身底下叫 bombM，和禿鷲的 b_bomb 一樣：丟的時候藏起來，掉下去的就是同一顆（fx/falling_bomb.gd）。
## import_models.gd 重新匯入時會自己做；單獨補做用 tools/split_bombs.gd。

## 機身網格 → [炸彈網格, 右邊那枚的中軸（模型座標 x、y）, 彈體前後端 z]
const SPEC := {
	"th_body": ["th_bomb", Vector2(0.125, 0.19), Vector2(-0.47, -0.12)],
	"thp_body": ["thp_bomb", Vector2(0.68, 0.405), Vector2(-0.24, 0.28)],
}

## 拆成 [機身, 兩枚炸彈]。找不到炸彈（已經拆過）回傳空的。炸彈的彈體、銅環、尾翼都繞著同一條中軸，照「整塊的中心在不在軸上」認，不會拆到掛架
static func split(mesh: ArrayMesh, key: String) -> Array:
	var axis: Vector2 = SPEC[key][1]
	var span: Vector2 = SPEC[key][2]
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	var up := {}                               # 位置 → 上一層，同一塊的最後都指到同一個
	var top := func(p: Vector3) -> Vector3:
		while up[p] != p:
			p = up[p]
		return p
	for i in range(0, idx.size(), 3):
		for k in 3:
			var p := _at(v[idx[i + k]])
			if not up.has(p):
				up[p] = p
		for k in [1, 2]:
			up[top.call(_at(v[idx[i + k]]))] = top.call(_at(v[idx[i]]))
	var boxes := {}
	for p: Vector3 in up:
		var r: Vector3 = top.call(p)
		boxes[r] = (boxes[r] as AABB).expand(p) if boxes.has(r) else AABB(p, Vector3.ZERO)
	var body := PackedInt32Array()
	var bombs := PackedInt32Array()
	for i in range(0, idx.size(), 3):
		var b: AABB = boxes[top.call(_at(v[idx[i]]))]
		var c := b.get_center()
		var mine := Vector2(absf(c.x), c.y).distance_to(axis) < 0.012 and b.position.z > span.x and b.end.z < span.y and b.size.x < 0.2
		(bombs if mine else body).append_array([idx[i], idx[i + 1], idx[i + 2]])
	return [] if bombs.is_empty() else [_pick(mesh, a, body), _pick(mesh, a, bombs)]

static func _at(p: Vector3) -> Vector3:
	return (p * 20000.0).round() / 20000.0

## 只留這些頂點，其他資料照抄
static func _pick(mesh: ArrayMesh, a: Array, idx: PackedInt32Array) -> ArrayMesh:
	var n: int = a[Mesh.ARRAY_VERTEX].size()
	var to := {}
	var order := PackedInt32Array()
	var out_idx := PackedInt32Array()
	for i in idx:
		if not to.has(i):
			to[i] = order.size()
			order.append(i)
		out_idx.append(to[i])
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	for k in Mesh.ARRAY_MAX:
		if a[k] == null or k == Mesh.ARRAY_INDEX:
			continue
		var stride: int = a[k].size() / n
		var list: Variant = a[k].duplicate()
		list.resize(order.size() * stride)
		for i in order.size():
			for j in stride:
				list[i * stride + j] = a[k][order[i] * stride + j]
		b[k] = list
	b[Mesh.ARRAY_INDEX] = out_idx
	var custom := 0
	for c in 4:
		custom |= mesh.surface_get_format(0) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS))
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(mesh.surface_get_primitive_type(0), b, [], {}, custom)
	return out

## 把拆出來的炸彈掛回單位的機身底下
static func hang(root: Node3D) -> bool:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var key := mi.mesh.resource_path.get_file().get_basename() if mi.mesh else ""
		if not SPEC.has(key) or mi.has_node("bombM"):
			continue
		var bombs := MeshInstance3D.new()
		bombs.name = "bombM"
		bombs.mesh = load("res://assets/models/%s.res" % SPEC[key][0])
		if mi.has_meta("pal"):
			bombs.set_meta("pal", mi.get_meta("pal"))
		mi.add_child(bombs)
		bombs.owner = root
		var data: Dictionary = root.get("data")
		data["bombM"] = root.get_path_to(bombs)
		root.set("data", data)
		return true
	return false
