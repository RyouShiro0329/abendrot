# 一次性轉檔：把 tools/blender/ 的腳本（flora.py、obstacles.py…）產生的 data/<組>/ 轉成 Godot 的網格，放到 res://assets/<組>/<名稱>.res
# 用法：blender --background --python abendrot-godot/tools/blender/flora.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd [-- 組名]        組名預設 flora；障礙物是 obstacles
extends SceneTree

func _init() -> void:
	var group := "flora"
	if OS.get_cmdline_user_args().size() > 0:
		group = OS.get_cmdline_user_args()[0]
	var dst := "res://assets/%s/" % group
	DirAccess.make_dir_recursive_absolute(dst)
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s/%s.json" % [group, group]))
	var bin := FileAccess.get_file_as_bytes("res://data/%s/%s.bin" % [group, group])
	for name: String in index:
		var m := MeshIO.mesh(bin, int(index[name].off), true)
		if group == "allies" or group == "turntable":
			m = RollMesh.add(m, name)            # 履帶與輪子怎麼動
		ResourceSaver.save(m, dst + name + ".res", ResourceSaver.FLAG_COMPRESS)
		print(name, " ", index[name].tris, " 面")
	quit()
