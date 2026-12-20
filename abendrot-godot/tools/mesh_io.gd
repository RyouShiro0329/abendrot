class_name MeshIO
extends RefCounted
## 轉檔工具共用：把 bake 工具寫的模型資料讀成 Godot 的網格。
## 資料排法：頂點數、索引數、位置 float32×3、法線 float32×3、資訊 uint8×4（色鍵、零件編號、材質種類、環境遮蔽）、
##           （有顏色時）顏色 float32×4、索引 int32。

const FMT := Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT

static func mesh(b: PackedByteArray, off: int, with_color: bool) -> ArrayMesh:
	var nv := b.decode_u32(off)
	var ni := b.decode_u32(off + 4)
	var p := off + 8
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = b.slice(p, p + nv * 12).to_vector3_array()
	p += nv * 12
	a[Mesh.ARRAY_NORMAL] = b.slice(p, p + nv * 12).to_vector3_array()
	p += nv * 12
	a[Mesh.ARRAY_CUSTOM0] = b.slice(p, p + nv * 4)
	p += nv * 4
	if with_color:
		a[Mesh.ARRAY_COLOR] = b.slice(p, p + nv * 16).to_color_array()
		p += nv * 16
	if ni > 0:
		a[Mesh.ARRAY_INDEX] = b.slice(p, p + ni * 4).to_int32_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, FMT)
	return m

## 只取三角形的頂點位置（命中外形用）
static func faces(b: PackedByteArray, off: int) -> PackedVector3Array:
	var nv := b.decode_u32(off)
	var ni := b.decode_u32(off + 4)
	var verts := b.slice(off + 8, off + 8 + nv * 12).to_vector3_array()
	if ni == 0:
		return verts
	var idx := b.slice(off + 8 + nv * 44, off + 8 + nv * 44 + ni * 4).to_int32_array()
	var out := PackedVector3Array()
	out.resize(ni)
	for i in ni:
		out[i] = verts[idx[i]]
	return out
