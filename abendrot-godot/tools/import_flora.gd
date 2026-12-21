# 一次性轉檔：把 tools/blender/flora.py 產生的 data/flora/ 轉成 Godot 的網格，放到 res://assets/flora/<名稱>.res
# 用法：blender --background --python abendrot-godot/tools/blender/flora.py
#       godot --headless --path abendrot-godot -s tools/import_flora.gd
extends SceneTree

func _init() -> void:
	var dst := "res://assets/flora/"
	DirAccess.make_dir_recursive_absolute(dst)
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/flora/flora.json"))
	var bin := FileAccess.get_file_as_bytes("res://data/flora/flora.bin")
	for name: String in index:
		var m := MeshIO.mesh(bin, int(index[name].off), true)
		ResourceSaver.save(m, dst + name + ".res", ResourceSaver.FLAG_COMPRESS)
		print(name, " ", index[name].tris, " 面")
	quit()
