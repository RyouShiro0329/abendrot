# 把小型直升機的炸彈從機身拆出來（做法見 tools/bomb_mesh.gd）。已經拆過的不動，重跑幾次結果都一樣。
# 用法：godot --headless --path abendrot-godot -s tools/split_bombs.gd，再跑 tools/bake_wreck.gd（殘骸、左右各一枚）與 --import
extends SceneTree

func _init() -> void:
	for key: String in BombMesh.SPEC:
		var path := "res://assets/models/%s.res" % key
		var parts := BombMesh.split(load(path), key)
		if parts.is_empty():
			print(key, "：已經拆過")
			continue
		var was := (load(path) as Mesh).get_faces().size() / 3
		ResourceSaver.save(parts[1], "res://assets/models/%s.res" % BombMesh.SPEC[key][0], ResourceSaver.FLAG_COMPRESS)
		ResourceSaver.save(parts[0], path, ResourceSaver.FLAG_COMPRESS)
		print(key, "：原本 %d 面 → 機身 %d、炸彈 %d，炸彈外框 %s" % [was, parts[0].get_faces().size() / 3, parts[1].get_faces().size() / 3, parts[1].get_aabb()])
	for name: String in ["mob_th", "mob_thp"]:
		var path := "res://assets/units/%s.scn" % name
		var root: Node3D = (load(path) as PackedScene).instantiate()
		if BombMesh.hang(root):
			var ps := PackedScene.new()
			ps.pack(root)
			ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
			print(name, "：掛上 ", root.get("data").bombM)
		root.free()
	quit()
