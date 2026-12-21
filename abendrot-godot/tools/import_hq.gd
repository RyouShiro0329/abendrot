# 把 tools/bake_hq.mjs 轉出的基地機庫場景（data/hq.bin、hq.json）存成 assets/maps/hq.scn。
# 用法：godot --headless --path abendrot-godot -s tools/import_hq.gd
extends SceneTree

func _init() -> void:
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/hq.json"))
	var bin := FileAccess.get_file_as_bytes("res://data/hq.bin")
	var root := Node3D.new()
	root.name = "Hangar"
	for i in list.size():
		var mi := MeshInstance3D.new()
		mi.name = "Part%d" % i
		mi.mesh = MeshIO.mesh(bin, int(list[i]), true)
		root.add_child(mi)
		mi.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, "res://assets/maps/hq.scn", ResourceSaver.FLAG_COMPRESS)
	print("基地場景 ", list.size(), " 個模型")
	quit()
