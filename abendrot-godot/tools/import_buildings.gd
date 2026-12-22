# 一次性轉檔：把 tools/blender/buildings.py 做的新外形換進任務目標建築的單位檔（assets/units/）。
# 只換網格：零件、耐久、名稱、節點結構都不動。之後如果從舊版重新轉單位（tools/import_models.gd），要再跑一次這個工具。
# 用法：blender --background --python abendrot-godot/tools/blender/buildings.py
#       godot --headless --path abendrot-godot -s tools/import_buildings.gd
extends SceneTree

func _init() -> void:
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/buildings/buildings.json"))
	var bin := FileAccess.get_file_as_bytes("res://data/buildings/buildings.bin")
	var files := {}
	for name: String in index:
		var cut := name.rfind("_")
		var file := name.substr(0, cut)
		var part := name.substr(cut + 1)
		if not files.has(file):
			files[file] = (load("res://assets/units/%s.scn" % file) as PackedScene).instantiate()
		var root: Node = files[file]
		var done := false
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			if str(mi.get_meta("part", "")) == part:
				mi.mesh = MeshIO.mesh(bin, int(index[name].off), true)
				if mi.has_meta("hit_shape"):
					mi.remove_meta("hit_shape")      # 舊的簡化命中外形是照舊模型做的：拿掉，改用新模型本身
				done = true
		print(file, " ", part, " ", index[name].tris, " 面", "" if done else "　找不到這個零件")
	for file: String in files:
		var ps := PackedScene.new()
		ps.pack(files[file])
		ResourceSaver.save(ps, "res://assets/units/%s.scn" % file, ResourceSaver.FLAG_COMPRESS)
		(files[file] as Node).free()
	quit()
