class_name RocketRack
extends RefCounted
## 座機背上的多管火箭：24 管，裝幾支就看得到幾支，打出去一支那一管就空了（主人 2027-01-02 問「為什麼有些是空的」：
## 原本是模型上隨便空三管，和實際帶 24 發對不上）。火箭彈整批是一個模型 p_mrr，這裡照還剩幾支只留前面那幾支的三角形。
## 第幾管在哪裡：六行四列，從最下面一列往上數；同一列左右跳著排，才不會一直從同一邊冒火。

const TUBES := 24
const GAP := Vector2(0.188, 0.182)      # 相鄰兩管隔多遠（abendrot-game/newarms.py 的 PX、PY）

static var _cuts := {}                  # 剩幾支 → 網格

## 第 i 管的中心（以砲口為原點）
static func tube(i: int) -> Vector3:
	return Vector3((i * 5 % 6 - 2.5) * GAP.x, (i / 6 - 1.5) * GAP.y, 0.0)

## 還剩 n 支。帶超過 24 支的時候，多的是備用彈，打完一輪自動補上，所以管子都是滿的
static func show(u: Unit, n: int) -> void:
	n = clampi(n, 0, TUBES)
	var p: Part = u.parts.get("mrl")
	for mi: Variant in (p.meshes if p else []):
		if not is_instance_valid(mi) or not (mi.has_meta("rockets") or mi.mesh.resource_path.get_file() == "p_mrr.res"):
			continue
		mi.set_meta("rockets", n)
		mi.mesh = _cut(n)
		var twin := mi.get_node_or_null("Ident") as MeshInstance3D
		if twin:
			twin.mesh = mi.mesh

static func _cut(n: int) -> ArrayMesh:
	if not _cuts.has(n):
		var full := load("res://assets/models/p_mrr.res") as ArrayMesh
		_cuts[n] = full if n == TUBES else _keep(full, n)
	return _cuts[n]

static func _keep(full: ArrayMesh, n: int) -> ArrayMesh:
	var a := full.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var left := PackedInt32Array()
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in range(0, idx.size(), 3):
		var c := (v[idx[i]] + v[idx[i + 1]] + v[idx[i + 2]]) / 3.0
		var col := roundi(c.x / GAP.x + 2.5)
		if roundi(c.y / GAP.y + 1.5) * 6 + col * 5 % 6 < n:
			left.append_array([idx[i], idx[i + 1], idx[i + 2]])
	var out := ArrayMesh.new()
	if not left.is_empty():
		a[Mesh.ARRAY_INDEX] = left
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, full.surface_get_format(0))
	return out
