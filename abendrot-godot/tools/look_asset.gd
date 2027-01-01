extends SceneTree
## 模型預覽：用遊戲同一套像素畫面，把 assets/ 裡的網格擺在平地、海面或空中，從固定幾個角度各拍一張，拼成一張圖。做新模型時邊做邊看用，主人要看的放工作台。
## 用法（要有畫面，走 xvfb；在 abendrot-godot 底下跑）：
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --fixed-fps 30 --resolution 800x360 -s tools/look_asset.gd -- --shot=輸出.png --parts="allies/sherman_hull;allies/sherman_turret@0,1.9,0.2;…"
## --parts   用分號隔開，每件「組/檔名@x,y,z,偏航度,俯仰度,側滾度」，@ 後面可以省略，數字可以只寫前幾個。側滾正的是左舷（+x）抬高；原點相同的各部位寫一樣的角度就會整架一起轉
##           組寫 ship 是整艘戰艦連砲塔（ship/ship_bismarck），寫 kit 是組好的盟軍車輛、飛機（kit/sherman），寫 unit 是組好的敵方單位（unit/igel）
## --at      鏡頭對準哪一點 x,y,z（預設對準整組的中心；天線很長的時候中心會偏高）
## --keep    只留 unit 裡的哪幾個模型檔，逗號隔開（例如 p_hull,p_plF）；其他部位藏起來，單獨看一個部位用
## --paint   座機換塗裝（assets/data/paints.json 的代號）；沒有那個檔案就不用寫
## --size    模型大約多大（公尺，預設 8），鏡頭照這個退開
## --on      ground 平地（預設）、sea 海面、air 空中（沒有地面）
## --views   要哪些角度，逗號隔開；預設 front,side,rear,top,low,far。另有 left、back、nose（正前方）、under（從下往上）、at:方位度:仰角度:距離倍數（方位 0＝正前方、90＝左舷）
## --far     far 那一張離多遠（公尺，預設 90）：遊戲裡大概就是這個距離看到它
## 每張圖左上角不寫字，順序就是 --views 的順序，由左到右、由上到下，一列三張。同時印出每件的面數與整組大小。

const VIEWS := {"front": [35.0, 16.0, 1.0], "side": [90.0, 6.0, 1.0], "left": [-90.0, 6.0, 1.0], "rear": [150.0, 18.0, 1.0], "back": [180.0, 8.0, 1.0], "nose": [0.0, 5.0, 1.0], "top": [90.0, 80.0, 1.05], "low": [-30.0, 3.0, 0.8], "under": [40.0, -35.0, 1.0]}

var view := PixelView.new()

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	root.add_child(view)
	view.add_sun()
	var on := DevArgs.text("on", "ground")
	if on == "ground":
		var terrain := Terrain.new()
		view.world.add_child(terrain)
		terrain.build(TerrainData.noise(140.0, 0, 0.0))
		Gfx.terrain = terrain
	elif on == "sea":
		_sea()
	var surface := ShaderMaterial.new()
	surface.shader = Gfx.UNIT_SHADER
	var ident := Gfx.ident_material(Gfx.next_obj(), 0.0)
	var box := AABB()
	var total := 0
	for item: String in DevArgs.text("parts", "").split(";", false):
		var bits := item.split("@")
		var n := (bits[1] if bits.size() > 1 else "").split_floats(",")
		n.resize(6)
		var at := Transform3D(Basis.from_euler(Vector3(deg_to_rad(n[4]), deg_to_rad(n[3]), deg_to_rad(n[5]))), Vector3(n[0], n[1], n[2]))
		var path := bits[0].strip_edges()
		var pieces: Array[MeshInstance3D] = []
		if path.begins_with("ship/"):
			var ship := Battleship.new(path.get_file())
			ship.transform = at
			view.world.add_child(ship)
			ship.lay_on(Vector3(0, 0, 1), true)
			pieces = [ship.get_node("Hull")]
		elif path.begins_with("unit/"):
			var u: Unit = load("res://assets/units/%s.scn" % path.get_file()).instantiate()
			u.pos = at.origin
			if DevArgs.text("paint", "") != "":
				for q: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/paints.json")):
					if q.id == DevArgs.text("paint", ""):
						u.data.pal = (q.pal as Array).map(func(h: String) -> int: return h.hex_to_int())
			u.yaw = deg_to_rad(n[3])
			view.world.add_child(u)
			for i in 8:
				await process_frame
			var keep := DevArgs.text("keep", "").split(",", false)
			for mi: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh and not keep.is_empty() and not keep.has(mi.mesh.resource_path.get_file().get_basename()):
					mi.layers = 0
				if mi.mesh and mi.visible and mi.layers & Gfx.LAYER_COLOR and mi.mesh.get_surface_count() > 0:
					pieces.append(mi)
		elif path.begins_with("kit/"):
			var holder := Node3D.new()
			holder.transform = at
			view.world.add_child(holder)
			pieces.assign(Allies.build(path.get_file(), holder, surface, ident).values())
		else:
			var mi := MeshInstance3D.new()
			mi.mesh = load("res://assets/%s.res" % path)
			mi.transform = at
			Gfx.dress(mi, surface, ident)
			view.world.add_child(mi)
			pieces = [mi]
		var tris := 0
		for mi in pieces:
			tris += mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3
			var b := mi.global_transform * mi.mesh.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
		total += tris
		print("%s　%d 面" % [path, tris])
	print("合計 %d 面；左右 %.2f、高 %.2f、前後 %.2f 公尺；最低點 y＝%.2f" % [total, box.size.x, box.size.y, box.size.z, box.position.y])
	var size := DevArgs.number("size", 8.0)
	var mid := box.get_center()
	var aim := DevArgs.text("at", "").split_floats(",")
	if aim.size() == 3:
		mid = Vector3(aim[0], aim[1], aim[2])
	var shots: Array[Image] = []
	for name: String in DevArgs.text("views", "front,side,rear,top,low,far").split(",", false):
		var v: Array = VIEWS.get(name, [35.0, 8.0, 1.0])
		if name.begins_with("at:"):
			var q := name.substr(3).split_floats(":")
			v = [q[0], q[1], q[2]]
		var back := DevArgs.number("far", 90.0) if name == "far" else size * 1.75 * float(v[2])
		var a := deg_to_rad(v[0])
		var up := deg_to_rad(v[1])
		var eye := mid + Vector3(sin(a) * cos(up), sin(up), cos(a) * cos(up)) * back
		if on != "air":
			eye.y = maxf(eye.y, 0.6)
		view.camera.near = 0.3
		view.camera.far = back + 400.0
		view.camera.fov = 34.0
		view.camera.look_at_from_position(eye, mid, Vector3.UP if absf(up) < 1.3 else Vector3.BACK)
		for i in 4:
			await process_frame
		shots.append(root.get_texture().get_image())
	var w := shots[0].get_width()
	var h := shots[0].get_height()
	var sheet := Image.create(w * mini(3, shots.size()), h * ceili(shots.size() / 3.0), false, Image.FORMAT_RGB8)
	for i in shots.size():
		shots[i].convert(Image.FORMAT_RGB8)
		sheet.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i(i % 3 * w, i / 3 * h))
	sheet.save_png(DevArgs.text("shot", "look.png"))
	quit()

## 一片平的海，只給預覽襯底：看吃水線有沒有對上
func _sea() -> void:
	var mi := MeshInstance3D.new()
	var m := PlaneMesh.new()
	m.size = Vector2(1600, 1600)
	mi.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.30, 0.38, 0.38)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	mi.layers = Gfx.LAYER_COLOR
	view.world.add_child(mi)
	var mark := MeshInstance3D.new()       # 編號畫面也要有海，水面下的輪廓線才不會透出來
	mark.mesh = m
	mark.material_override = Gfx.ident_material(Gfx.next_obj(), 0.0)
	mark.layers = Gfx.LAYER_IDENT
	view.world.add_child(mark)
