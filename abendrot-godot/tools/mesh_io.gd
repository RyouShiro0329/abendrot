class_name MeshIO
extends RefCounted
## 轉檔工具共用：把 bake 工具寫的模型資料讀成 Godot 的網格。
## 資料排法：頂點數、索引數、位置 float32×3、法線 float32×3、資訊 uint8×4（色鍵、零件編號、材質種類、環境遮蔽）、
##           （有顏色時）顏色 float32×4、索引 int32。

## 資訊那四個數值在網格裡存成四個小數（0～1）。不能存成四個位元組：相容性算繪器讀位元組格式的自訂屬性時只讀得到第一個，
## 零件編號、材質種類、環境遮蔽都會變成 0（已用最小測試確認；半精度小數也有同樣問題）。
const FMT := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT

## 四個位元組一組的資訊 → 四個小數一組
static func info(bytes: PackedByteArray) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(bytes.size())
	for i in bytes.size():
		out[i] = bytes[i] / 255.0
	return out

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
	a[Mesh.ARRAY_CUSTOM0] = info(b.slice(p, p + nv * 4))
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

## bl.js、*_bl.js 裡的一個模型（int16 位置、int8 法線、四個位元組的資訊、uint16 索引）→ 遊戲的網格；轉法和 tools/bake.mjs 的 convBL 一樣
static func bl(b: PackedByteArray) -> ArrayMesh:
	var nv := b.decode_u32(0)
	var ni := b.decode_u32(4)
	var at := 8 + nv * 13
	at += at % 2
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in nv:
		pos.append(Vector3(b.decode_s16(8 + i * 6), b.decode_s16(10 + i * 6), b.decode_s16(12 + i * 6)) / 4000.0)
		var q := 8 + nv * 6 + i * 3
		nor.append(Vector3(b.decode_s8(q), b.decode_s8(q + 1), b.decode_s8(q + 2)) / 127.0)
	for i in range(0, ni, 3):
		for k: int in [0, 2, 1]:
			idx.append(b.decode_u16(at + (i + k) * 2))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pos
	a[Mesh.ARRAY_NORMAL] = nor
	a[Mesh.ARRAY_CUSTOM0] = info(b.slice(8 + nv * 9, 8 + nv * 13))
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, FMT)
	return m
