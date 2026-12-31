extends SceneTree
## 人物預覽：把車（或飛機）加上人擺在地面，用遊戲的像素畫面從近、遊戲鏡頭、遠各方位拍，拼成一張；加 --film 就改拍一段影片的分格。
## 用法（在 abendrot-godot 底下）：
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --fixed-fps 30 --resolution 800x360 -s tools/look_people.gd -- --kits=sherman,churchill --shot=輸出.png
## --kits    要哪些（sherman、churchill、spitfire），一台一張大圖，檔名後面自動加名稱
## --set     near（5 公尺，八個方位）、game（21 公尺、俯角 35 度，放大 3 倍）、far（60 公尺，放大 4 倍）、all（預設：三種都拍）
## --near    近的那一組離多遠（預設 5）、--el 近的那一組的仰角（預設 12）
## --turret  砲塔轉幾度、--roll 飛機側滾幾度、--sun 太陽的方位（度，預設照遊戲）
## --film    影片分格放哪個資料夾：鏡頭繞一圈、砲塔同時轉，再拉遠；飛機側傾轉彎飛過
## --flat    只放人、不放車（看圖本身）、--glass 座艙玻璃鏤空的比例（0～1）

var view := PixelView.new()
var kit := {}
var who: People
var holder: Node3D
var ms := 0.0

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	root.add_child(view)
	var sun := view.add_sun()
	if DevArgs.has("sun"):
		var a := deg_to_rad(DevArgs.number("sun"))
		sun.look_at_from_position(Vector3(sin(a) * 0.7, 0.95, cos(a) * 0.7) * 50.0, Vector3.ZERO)
	var terrain := Terrain.new()
	view.world.add_child(terrain)
	terrain.build(TerrainData.noise(140.0, 0, 0.0))
	Gfx.terrain = terrain
	view.camera.near = 0.3
	view.camera.fov = 34.0
	for name: String in DevArgs.text("kits", "sherman").split(",", false):
		_place(name)
		if DevArgs.has("film"):
			await _film(name, DevArgs.text("film"))
		else:
			await _sheet(name)
		holder.queue_free()
	quit()

func _place(name: String) -> void:
	holder = Node3D.new()
	view.world.add_child(holder)
	var surface := Gfx.surface_material([])
	surface.set_shader_parameter("pal", null)
	var ident := Gfx.ident_material(Gfx.next_obj(), 0.0)
	kit = {}
	if DevArgs.has("flat"):
		who = People.add(holder, People.SEATS[name].who, Vector3(0, 1.05, 0), 0.0, ident)
		return
	kit = Allies.build(name, holder, surface, ident, ["crew", "trunk"])
	if kit.has("hatch") and ResourceLoader.exists("res://assets/allies/%s_hatch_open.res" % name):
		kit.hatch.mesh = Allies.mesh(name + "_hatch_open")
		kit.hatch.get_node("Ident").mesh = kit.hatch.mesh
	if kit.has("prop"):          # 發動機轉著：槳葉換成網點圓盤
		var whirl := Allies.whirling(name)
		kit.prop.mesh = whirl[0]
		kit.prop.get_node("Ident").mesh = whirl[0]
		var disc := MeshInstance3D.new()
		disc.mesh = whirl[1]
		disc.layers = Gfx.LAYER_COLOR
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kit.prop.add_child(disc)
		kit.disc = disc
	if kit.has("glass"):         # 玻璃畫成網點，看得到裡面
		var glass: ShaderMaterial = surface.duplicate()
		kit.glass.material_override = glass
		kit.glass.get_node("Ident").visible = false
	who = People.seat(name, kit, ident)
	if kit.has("tur"):
		kit.tur.rotation.y = deg_to_rad(DevArgs.number("turret", 0.0))
	else:
		holder.position.y = 2.2
	holder.rotation.z = deg_to_rad(DevArgs.number("roll", 0.0))

func _aim(az: float, el: float, back: float) -> void:
	var mid := who.global_position + Vector3(0, 0.25, 0)
	var a := deg_to_rad(az)
	var e := deg_to_rad(el)
	view.camera.far = back + 300.0
	if kit.has("glass"):         # 遠的時候網點比人還大，再鏤空一點
		kit.glass.material_override.set_shader_parameter("ghost", DevArgs.number("glass", 0.9 if back < 12.0 else 0.95))
	view.camera.look_at_from_position(mid + Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e)) * back, mid)

func _process(dt: float) -> bool:
	if kit.has("disc") and is_instance_valid(kit.disc):
		kit.disc.rotation.z += Allies.WHIRL * dt
	return false

func _snap(crop: Vector2i, zoom: int) -> Image:
	for i in 4:
		await process_frame
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var c := img.get_region(Rect2i((img.get_size() - crop) / 2, crop))
	c.resize(crop.x * zoom, crop.y * zoom, Image.INTERPOLATE_NEAREST)
	return c

func _sheet(name: String) -> void:
	var which := DevArgs.text("set", "all")
	for part: String in (["near", "game", "far"] if which == "all" else [which]):
		var shots: Array[Image] = []
		for k in 8:
			match part:
				"near":
					_aim(k * 45.0 + 8.0, DevArgs.number("el", 12.0), DevArgs.number("near", 5.0))
					shots.append(await _snap(Vector2i(400, 340), 1))
				"game":
					_aim(k * 45.0 + 8.0, 35.0, 21.0)
					shots.append(await _snap(Vector2i(160, 110), 3))
				"far":
					_aim(k * 45.0 + 8.0, 20.0, 60.0)
					shots.append(await _snap(Vector2i(120, 80), 4))
		var w := shots[0].get_width()
		var h := shots[0].get_height()
		var sheet := Image.create(w * 4, h * 2, false, Image.FORMAT_RGB8)
		for i in 8:
			sheet.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i(i % 4 * w, i / 4 * h))
		sheet.save_png(DevArgs.text("shot", "people.png").replace(".png", "_%s_%s.png" % [name, part]))

func _film(name: String, dir: String) -> void:
	var total := 270 if kit.has("tur") else 240
	for i in total:
		var t := float(i) / total
		if kit.has("tur"):
			kit.tur.rotation.y = sin(t * TAU) * 1.2
			_aim(-30.0 + 420.0 * t, 18.0 + 14.0 * t, 6.0 + maxf(0.0, t - 0.55) / 0.45 * 34.0)
		else:                    # 側傾左轉：機頭跟著航向；鏡頭在轉彎的內側伴飛，先拍到整個機頭和螺旋槳，靠近看人，由前繞到後，再讓它飛遠
			var turn := 1.9 * t * t
			var bank := sin(minf(t * 1.6, 1.0) * PI * 0.5) * 0.95
			holder.transform = Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.BACK, -bank), Vector3(60.0 * t * sin(turn * 0.5), 9.0 + 5.0 * t, 60.0 * t * cos(turn * 0.5)))
			_aim(rad_to_deg(turn) + 25.0 + 120.0 * t, 8.0 + 22.0 * t, 5.5 + maxf(0.0, 0.25 - t) / 0.25 * 6.0 + maxf(0.0, t - 0.6) / 0.4 * 26.0)
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png("%s/%s_%04d.png" % [dir, name, i])
