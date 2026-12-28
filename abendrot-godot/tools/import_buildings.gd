# 一次性轉檔：把 tools/blender/buildings.py 做的新外形換進任務目標建築的單位檔（assets/units/）。
# 支援新增獨立弱點部位（如機庫的 gen/crane/ammo/fab、油槽的 tank/pump/pipe），並同步寫入 unit.data.parts。
# 之後如果從舊版重新轉單位（tools/import_models.gd），要再跑一次這個工具。
# 用法：blender --background --python abendrot-godot/tools/blender/buildings.py
#       godot --headless --path abendrot-godot -s tools/import_buildings.gd
extends SceneTree

const PART_SPECS := {
	"flugzeughalle": {
		"fireP": Vector3(0.0, 5.5, 0.0),
		"parts": {
			"hull": {"label": "機庫主體", "hp": 950.0, "max": 950.0, "ar": 45.0, "main": true},
			"gen": {"label": "發電機屋", "hp": 260.0, "max": 260.0, "ar": 18.0, "power": true},
			"crane": {"label": "維修天車", "hp": 220.0, "max": 220.0, "ar": 15.0, "repair": true},
			"ammo": {"label": "自動彈藥庫", "hp": 200.0, "max": 200.0, "ar": 16.0, "mag": true},
			"fab": {"label": "組裝滑軌", "hp": 240.0, "max": 240.0, "ar": 14.0, "fab": true},
		},
		# 走路會撞到的地方：[部位, x0, z0, x1, z1]（公尺，大門朝 +z）。沒寫的照模型外框算；機庫的外框包含整塊停機坪，
		# 會在離大門 3.5 公尺的空地上撞到看不見的牆，所以分開寫。大門裡面有天車與機具，座機進不去
		"walls": [["hull", -17.0, -13.1, 17.0, 11.7], ["gen", 17.0, -8.5, 22.3, 4.0], ["ammo", -22.3, -3.4, -17.0, 6.6], ["ammo", -17.9, 10.4, -13.0, 13.3]],
	},
	"treibstofflager": {
		"fireP": Vector3(0.0, 3.0, 0.0),
		"parts": {
			"hull": {"label": "防爆圍堰", "hp": 420.0, "max": 420.0, "ar": 30.0, "main": true},
			"tank": {"label": "壓力油槽", "hp": 240.0, "max": 240.0, "ar": 18.0, "ammo": true, "fuel_tank": true},
			"pump": {"label": "電動泵房", "hp": 160.0, "max": 160.0, "ar": 16.0, "pump": true},
			"pipe": {"label": "輸油管架", "hp": 130.0, "max": 130.0, "ar": 12.0, "pipe": true},
		},
	},
}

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
		if not done and PART_SPECS.has(file):
			var body := root.get_node_or_null("root/body") as Node3D
			if body:
				var mi := MeshInstance3D.new()
				mi.name = "parts_%s_mesh" % part
				mi.mesh = MeshIO.mesh(bin, int(index[name].off), true)
				mi.set_meta("part", part)
				body.add_child(mi)
				mi.owner = root
				done = true
		print(file, " ", part, " ", index[name].tris, " 面", "" if done else "　找不到這個零件")
	for file: String in files:
		var root: Node = files[file]
		if PART_SPECS.has(file):
			var spec: Dictionary = PART_SPECS[file]
			var data: Dictionary = (root.get("data") as Dictionary).duplicate(true)
			data["fireP"] = spec["fireP"]
			if spec.has("walls"):
				data["walls"] = spec["walls"]
			var new_parts := {}
			var spec_parts: Dictionary = spec["parts"]
			for pk: String in spec_parts:
				var path := "root/body/parts_%s_mesh" % pk
				var entry: Dictionary = (spec_parts[pk] as Dictionary).duplicate(true)
				entry["alive"] = true
				entry["key"] = pk
				entry["mesh"] = path
				entry["meshes"] = [path]
				entry["nobl"] = true
				new_parts[pk] = entry
			data["parts"] = new_parts
			root.set("data", data)
		var ps := PackedScene.new()
		ps.pack(root)
		ResourceSaver.save(ps, "res://assets/units/%s.scn" % file, ResourceSaver.FLAG_COMPRESS)
		root.free()
	quit()

