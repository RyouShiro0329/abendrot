extends SceneTree
## 遠景的飛機：把噴火、渡鴉、禿鷲的完整模型接成一個網格，再減面（主人 2026-12-30：「放背景的時候　需要少面再少面」）。
## 搶灘過場的空戰（scripts/battle/landing_raid.gd）裡，遠的那些用這個；衝到鏡頭前面的那一對、從鏡頭旁邊飛過的噴火編隊用完整模型。
## 完整模型改過之後重跑：godot --headless --path . -s tools/bake_far_planes.gd，再跑一次 --import
## 減面用 Godot 編輯器內建的（只挑要留的三角形，頂點、顏色、零件編號都沿用原本的）；匯出的遊戲裡沒有這個功能，所以先做好存檔。

const LEAVE := 3500              # 一架最多留幾面：在畫面上只有二三十個像素寬

func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/far")
	_save(Allies.fused("spitfire", ["hull", "eng", "tail", "wingL", "wingR", "glass"]), "res://assets/allies/spitfire_far.res")
	_save(_enemy(LandingRaid.ESCORT), "res://assets/far/rb_far.res")      # 不能放 assets/models：那裡的每一個都要算貼地範圍（tools/bake_wreck.gd）
	_save(_enemy(LandingRaid.BOMBER), "res://assets/far/b_far.res")
	quit()

## 敵機的零件接成一個。螺旋槳要轉、禿鷲的炸彈要丟，不接
func _enemy(kind: String) -> ArrayMesh:
	var unit: Node3D = load("res://assets/units/%s.scn" % kind).instantiate()
	var all := []
	var format := 0
	for p: Array in LandingRaid.pieces(unit):
		if not p[0] in ["prop", "bomb"]:
			all = Allies.join(all, (p[1] as Mesh).surface_get_arrays(0), p[2])
			format = (p[1] as Mesh).surface_get_format(0) & Allies.CUSTOM
	unit.free()
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all, [], {}, format)
	return out

func _save(from: ArrayMesh, file: String) -> void:
	var a := from.surface_get_arrays(0)
	var format := from.surface_get_format(0) & Allies.CUSTOM
	var thin := ImporterMesh.new()
	thin.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", format)
	thin.generate_lods(25.0, 60.0, [])
	var index := PackedInt32Array()
	for i in thin.get_surface_lod_count(0):
		index = thin.get_surface_lod_indices(0, i)
		if index.size() / 3 <= LEAVE:
			break
	var old: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var kept := {}                     # 去掉沒用到的頂點：舊編號 → 新編號
	for i in index.size():
		index[i] = kept.get_or_add(index[i], kept.size())
	var many: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for k in Mesh.ARRAY_MAX:
		if a[k] == null or k == Mesh.ARRAY_INDEX:
			continue
		var each: int = a[k].size() / many
		var part: Variant = a[k].slice(0, 0)
		for v: int in kept:
			part.append_array(a[k].slice(v * each, (v + 1) * each))
		a[k] = part
	a[Mesh.ARRAY_INDEX] = index
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, format)
	ResourceSaver.save(out, file, ResourceSaver.FLAG_COMPRESS)
	print("%s：%d 面 → %d 面" % [file.get_file(), old.size() / 3, index.size() / 3])
