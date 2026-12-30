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
	"radarstation": {
		"fireP": Vector3(0.0, 2.0, 0.0),
		# 擋路：圓牆、掩體連後院與正面的沙包、旁邊的配電間、掩體和圓牆之間的電纜溝（scripts/world/footprint.gd 開頭的說明）
		"walls": [["hull", 0.0, 0.0, 5.05], ["gen", -10.75, -4.2, -6.45, 3.7], ["gen", -11.95, -2.0, -10.75, 3.7], ["gen", -6.45, -2.1, -4.9, 3.7]],
		# 會動的地方：[位置, 轉幾度]，數字和 tools/blender/radar.py 的 AXIS、TILT、MOUNT、FACE、HINGE、DOME 一樣（x, z, -y）
		"nodes": {"antG": [Vector3.ZERO, Vector3.ZERO], "antG/n4": [Vector3(0.0, 5.9, 0.35), Vector3(-17.0, 0.0, 0.0)],
			"antG/eyeG": [Vector3(0.5, 6.0, -1.98), Vector3.ZERO], "freyG": [Vector3(-8.72, 3.06, -0.35), Vector3(0.0, -22.0, 0.0)],
			"freyG/freyT": [Vector3(0.0, 0.62, 0.0), Vector3.ZERO]},
		# 模型 → [裝在哪個節點, 算哪個部位]。沒寫的裝在 body 上、部位就是模型自己的名字
		"on": {"cab": ["antG", "hull"], "eye": ["antG/eyeG", "hull"], "ant": ["antG/n4", "ant"], "chip": ["antG/n4", "ant"], "freyb": ["freyG", "gen"], "frey": ["freyG/freyT", "frey"]},
		"data": {"look": [^"root/body/antG/eyeG"], "freyG": ^"root/body/freyG"},
		"parts": {
			"hull": {"label": "雷達塔", "hp": 380.0, "max": 380.0, "ar": 35.0, "main": true},
			"ant": {"label": "雷達天線", "hp": 110.0, "max": 110.0, "ar": 15.0, "slump": [^"root/body/antG/n4", 4.0, 0.9]},
			"gen": {"label": "發電機", "hp": 150.0, "max": 150.0, "ar": 20.0, "power": true, "lost": "天線改用備用電池"},
			"frey": {"label": "警戒天線", "hp": 70.0, "max": 70.0, "ar": 8.0, "slump": [^"root/body/freyG/freyT", -104.0, 1.1]},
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
		var spec: Dictionary = PART_SPECS.get(file, {})
		var body := root.get_node_or_null("root/body") as Node3D
		for path: String in spec.get("nodes", {}):
			var g := body.get_node_or_null(path) as Node3D
			if g == null:
				g = Node3D.new()
				g.name = path.get_file()
				(body.get_node(path.get_base_dir()) if path.contains("/") else body).add_child(g)
				g.owner = root
			g.position = spec.nodes[path][0]
			g.rotation_degrees = spec.nodes[path][1]
		var on: Array = (spec.get("on", {}) as Dictionary).get(part, ["", part])
		var mi := root.find_child("parts_%s_mesh" % part) as MeshInstance3D
		if mi == null and not spec.is_empty():
			mi = MeshInstance3D.new()
			mi.name = "parts_%s_mesh" % part
			(body.get_node(str(on[0])) if on[0] != "" else body).add_child(mi)
			mi.owner = root
		if mi:
			mi.mesh = MeshIO.mesh(bin, int(index[name].off), true)
			mi.set_meta("part", on[1])
			if on[1] != part:
				mi.set_meta("bit", part)             # 同一個部位有好幾塊模型：垮掉時各自怎麼處理看這個（fx/bunkers.gd）
			if mi.has_meta("hit_shape"):
				mi.remove_meta("hit_shape")          # 舊的簡化命中外形是照舊模型做的：拿掉，改用新模型本身
		var done := mi != null
		print(file, " ", part, " ", index[name].tris, " 面", "" if done else "　找不到這個零件")
	for file: String in files:
		var root: Node = files[file]
		if PART_SPECS.has(file):
			var spec: Dictionary = PART_SPECS[file]
			var data: Dictionary = (root.get("data") as Dictionary).duplicate(true)
			data["fireP"] = spec["fireP"]
			if spec.has("walls"):
				data["walls"] = spec["walls"]
			data.merge(spec.get("data", {}), true)
			var new_parts := {}
			var spec_parts: Dictionary = spec["parts"]
			for pk: String in spec_parts:
				var own := root.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return str(m.get_meta("part", "")) == pk).map(func(m: MeshInstance3D) -> NodePath: return root.get_path_to(m))
				var path: NodePath = own[0]
				var entry: Dictionary = (spec_parts[pk] as Dictionary).duplicate(true)
				entry["alive"] = true
				entry["key"] = pk
				entry["mesh"] = path
				entry["meshes"] = own
				entry["nobl"] = true
				new_parts[pk] = entry
			data["parts"] = new_parts
			root.set("data", data)
		var ps := PackedScene.new()
		ps.pack(root)
		ResourceSaver.save(ps, "res://assets/units/%s.scn" % file, ResourceSaver.FLAG_COMPRESS)
		root.free()
	quit()

