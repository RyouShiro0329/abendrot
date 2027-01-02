extends SceneTree
## 將 cannons_t025.py 產出的 JSON（base64 網格）轉存成 Godot 原生 ArrayMesh (.res)，
## 並將 bl.js 的 CCW 三角形繞序翻成 Godot 的 CW 繞序，供 PlayerBuilder 即時載入。
## 用法：godot --headless --path abendrot-godot -s tools/import_t025.gd -- --json=<path>

func _initialize() -> void:
	var jpath := DevArgs.text("json", "")
	if jpath == "" or not FileAccess.file_exists(jpath):
		push_error("Missing --json=<path>")
		quit(1)
		return
	var jdata: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(jpath))
	var out_dir := DevArgs.text("dir", "res://assets/meshes/t025")      # --dir=別的資料夾：還沒核准的樣品放在專案外面
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir) if out_dir.begins_with("res:") else out_dir)
	var count := 0
	for k: String in jdata:
		var m := _decode_b64_mesh(str(jdata[k]))
		var err := ResourceSaver.save(m, "%s/%s.res" % [out_dir, k])
		if err != OK:
			push_error("Failed to save %s: %d" % [k, err])
			quit(1)
			return
		count += 1
	print("IMPORTED_T025_MESHES count=%d dir=%s" % [count, out_dir])
	quit(0)

func _decode_b64_mesh(b64: String) -> ArrayMesh:
	var raw := Marshalls.base64_to_raw(b64)
	var nv := raw.decode_u32(0)
	var nf := raw.decode_u32(4)
	var off_p := 8
	var off_n := off_p + nv * 6
	var off_i := off_n + nv * 3
	var off_f := off_i + nv * 4
	if off_f % 2 == 1:
		off_f += 1
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var cus := PackedFloat32Array()
	pos.resize(nv)
	nrm.resize(nv)
	cus.resize(nv * 4)
	for i in nv:
		pos[i] = Vector3(
			raw.decode_s16(off_p + i * 6) / 4000.0,
			raw.decode_s16(off_p + i * 6 + 2) / 4000.0,
			raw.decode_s16(off_p + i * 6 + 4) / 4000.0
		)
		nrm[i] = Vector3(
			raw.decode_s8(off_n + i * 3) / 127.0,
			raw.decode_s8(off_n + i * 3 + 1) / 127.0,
			raw.decode_s8(off_n + i * 3 + 2) / 127.0
		).normalized()
		cus[i * 4 + 0] = raw.decode_u8(off_i + i * 4 + 0) / 255.0
		cus[i * 4 + 1] = raw.decode_u8(off_i + i * 4 + 1) / 255.0
		cus[i * 4 + 2] = raw.decode_u8(off_i + i * 4 + 2) / 255.0
		cus[i * 4 + 3] = raw.decode_u8(off_i + i * 4 + 3) / 255.0
	var idx := PackedInt32Array()
	idx.resize(nf)
	for i in range(0, nf, 3):
		idx[i] = raw.decode_u16(off_f + i * 2)
		idx[i + 1] = raw.decode_u16(off_f + (i + 2) * 2)
		idx[i + 2] = raw.decode_u16(off_f + (i + 1) * 2)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_CUSTOM0] = cus
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, MeshIO.FMT)
	return m
