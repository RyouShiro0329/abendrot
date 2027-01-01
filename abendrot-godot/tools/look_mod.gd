extends SceneTree
## 座機換了配備長什麼樣子：用遊戲的像素畫面、遊戲的鏡頭拍，一組配備一排，一個鏡頭一格。做配件時邊做邊看用。
## 用法（要有畫面，走 xvfb；在 abendrot-godot 底下跑）：
##   xvfb-run -a -s "-screen 0 1600x720x24" godot --path . --rendering-driver opengl3 --fixed-fps 30 --resolution 1600x720 -s tools/look_mod.gd -- --norotate --mods="muz:brake;skirt:mesh,back:how;" --views=front,rear,battle --out=資料夾
## --mods   用分號隔開，每組「欄位:代號,欄位:代號」，空的一組就是預設配備
## --views  front 整備頁、rear 整備頁的距離從右後方看、left／right／back／top 同一個距離、battle 戰場平常的鏡頭（放大 3 倍）、free 自由瞄準的肩後鏡頭
##          另有 at:方位度:仰角度:距離:看的高度[:x:z]，方位 0＝正前方、90＝左舷
## --pitch --yaw  手臂俯仰、砲塔轉向（度）；--walk 秒數：走幾秒再拍
## 輸出：資料夾/編號_鏡頭.png，並印出每組的面數

const STILL := {"front": [0.62, 4.4, 13.6], "rear": [3.76, 5.2, 13.6], "left": [1.5708, 4.0, 13.6], "right": [-1.5708, 4.0, 13.6], "back": [PI, 5.0, 13.6], "top": [3.5, 12.5, 7.0]}
const CELL := 720

var view := PixelView.new()

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	root.add_child(view)
	view.add_sun()
	var terrain := Terrain.new()
	view.world.add_child(terrain)
	terrain.build(TerrainData.noise(140.0, 0, 0.0))
	Gfx.terrain = terrain
	view.camera.near = 0.5
	var out := DevArgs.text("out", ".")
	DirAccess.make_dir_recursive_absolute(out)
	var i := 0
	for text: String in DevArgs.text("mods", "").split(";"):
		var mod: Dictionary = Loadout.DEFAULT.duplicate()
		for kv in text.split(",", false):
			mod[kv.get_slice(":", 0).strip_edges()] = kv.get_slice(":", 1)
		var u := PlayerBuilder.build(mod)
		view.world.add_child(u)
		u.place(0, 0, 0)
		u.pitch = deg_to_rad(DevArgs.number("pitch"))
		u.aim_yaw = deg_to_rad(DevArgs.number("yaw"))
		var tris := 0
		var own := 0
		for mi: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
			if mi.name != "Ident" and mi.mesh:
				var n: int = mi.mesh.surface_get_array_index_len(0) / 3
				tris += n if n else mi.mesh.surface_get_array_len(0) / 3
				own += n if mi.has_meta("look") else 0
		print("%d　%s　整台 %d 面，配件 %d 面" % [i, text, tris, own])
		for f in int(DevArgs.number("walk") * 30.0) + 6:
			if DevArgs.has("walk"):
				u.vel = Vector3(0, 0, 4)
				u.pos += u.vel / 30.0
			await process_frame
		for name: String in DevArgs.text("views", "front,rear,battle").split(","):
			_aim(name, u.pos)
			for f in 3:
				await process_frame
			var im := root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var side := CELL / 3 if name == "battle" else CELL
			var mid := Vector2i(im.get_width() / 2, im.get_height() / 2)
			if name == "battle" or name == "free":      # 這兩個鏡頭看的是座機前方，把座機擺回格子中間
				mid = Vector2i(view.camera.unproject_position(u.pos + Vector3(0, 3, 0)) * Vector2(im.get_size()) / view.camera.get_viewport().get_visible_rect().size)
			var at := (mid - Vector2i(side, side) / 2).clamp(Vector2i.ZERO, im.get_size() - Vector2i(side, side))
			im = im.get_region(Rect2i(at, Vector2i(side, side)))
			im.resize(CELL, CELL, Image.INTERPOLATE_NEAREST)
			im.save_png("%s/%02d_%s.png" % [out, i, name.replace(":", "_")])
		u.queue_free()
		await process_frame
		i += 1
	quit()

func _aim(name: String, at: Vector3) -> void:
	var cam := view.camera
	cam.fov = 38.0
	if name == "battle":                             # 和 world/camera_rig.gd 橫拿、俯角修正 -0.3 時一樣
		cam.fov = 34.0
		var mid := at + Vector3(0, 1.1, 12)
		var eye := mid + Vector3(-0.6, sin(0.5) * 44.5 + 0.33, -cos(0.5) * 44.5)
		cam.look_at_from_position(eye, mid)
	elif name == "free":
		cam.fov = 34.0
		var eye := at + Vector3(-3.2, 7.0, -12.0)
		cam.look_at_from_position(eye, eye + Vector3(0, -0.14, 1))
	elif name.begins_with("at:"):
		var v := name.substr(3).split_floats(":")
		var a := deg_to_rad(v[0])
		var e := deg_to_rad(v[1])
		var look := at + Vector3(v[4] if v.size() > 4 else 0.0, v[3], v[5] if v.size() > 5 else 0.0)
		cam.look_at_from_position(look + Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e)) * v[2], look)
	else:
		var s: Array = STILL[name]
		cam.look_at_from_position(at + Vector3(sin(s[0]) * s[2], s[1], cos(s[0]) * s[2]), at + Vector3(0, 3.0, 0))
