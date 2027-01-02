extends SceneTree
## 拍縮圖的原稿：整備頁的裝備（真的裝在座機上的那個模型）與戰地百科的每一台單位，一張一張存成透明底的圖。
## 由 tools/bake_thumbs.py 呼叫，不用自己跑：xvfb-run … godot --path . -s tools/thumbs.gd -- --out=資料夾 [--only=gear|book] [--part=0/3]
## 畫法借用受損圖（ui/damage_view.gd）：同一套分階光影與輪廓線，縮圖才和遊戲裡看到的是同一種筆觸。

## 整備：名稱、配備、留下哪些部位、只留哪些模型檔（空的＝不挑）、從哪個角度看（左右、俯角）
const GEAR := [
	["w_can", {}, ["cannon"], [], 1.25, 0.32], ["w_c88", {"armR": "c88", "amR": "heavy"}, ["cannon"], ["p_c88", "p_b88"], 1.25, 0.32], ["w_gat", {"armR": "gat"}, ["cannon"], [], 1.25, 0.32], ["w_rkt", {"armR": "rkt"}, ["cannon"], [], 1.25, 0.32],
	["w_c17p", {"armR": "c17p"}, ["cannon"], ["p_c17p", "p_b17p", "p_17p"], 1.25, 0.32], ["w_c85z", {"armR": "c85z"}, ["cannon"], ["p_c85z", "p_b85z", "p_85z"], 1.25, 0.32], ["w_c75p", {"armR": "c75p"}, ["cannon"], ["p_c75p", "p_b75p", "p_75p"], 1.25, 0.32],
	["w_sct", {"armR": "sct"}, ["cannon"], [], 1.25, 0.32], ["w_flm", {"armR": "flm"}, ["cannon"], [], 1.25, 0.32], ["w_pil", {"armR": "pil"}, ["cannon"], [], 1.25, 0.32], ["back_mrl", {"back": "mrl"}, ["mrl"], [], 0.75, 0.35],
	["am_std", {}, ["cannon"], [], 0.5, 0.3], ["am_heavy", {"amR": "heavy"}, ["cannon"], [], 0.5, 0.3], ["am_lite", {"amR": "lite"}, ["cannon"], [], 0.5, 0.3],
	["back_msl", {}, ["podR", "podL"], [], 0.75, 0.4], ["back_how", {"back": "how"}, ["how"], [], 1.1, 0.35], ["back_rep", {"back": "rep"}, ["pack"], [], 2.5, 0.35], ["back_amm", {"back": "amm"}, ["pack"], [], 2.5, 0.35],
	["arm", {}, ["hull", "plF", "plL", "plR"], ["p_hull", "p_pl"], 0.7, 0.35],
	["ad_front", {"ad": "front"}, ["plF"], [], 0.5, 0.25], ["ad_side", {"ad": "side"}, ["plR"], [], 1.2, 0.25], ["ad_both", {"ad": "both"}, ["plF", "plL", "plR"], [], 0.7, 0.35],
	["leg", {}, ["legR", "legL"], [], 1.0, 0.15], ["eng_turbo", {"eng": "turbo"}, ["hull"], ["pm_eng"], 2.5, 0.35], ["eng_heavy", {"eng": "heavy"}, ["hull"], ["pm_eng"], 2.5, 0.35],
]

class Shot extends DamageView:
	var keep := []
	var meshes := []
	var yaw := 0.75
	var pitch := 0.3

	func _color(_p: Part) -> Color:
		return Color(0.80, 0.72, 0.55)

	## 只留要拍的模型，鏡頭改成平行投影、剛好框住
	func frame() -> void:
		var box := AABB()
		var first := true
		for c in _clones.duplicate():
			var mi: MeshInstance3D = c[0]
			var file := mi.mesh.resource_path.get_file()
			if not (keep.is_empty() or keep.has(str(mi.get_meta("part", "")))) or not (meshes.is_empty() or meshes.any(func(q: String) -> bool: return file.begins_with(q))):
				(c[1] as Node).free()
				_clones.erase(c)
				continue
			var b: AABB = (c[1] as MeshInstance3D).transform * mi.mesh.get_aabb()
			box = b if first else box.merge(b)
			first = false
		var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
		for cam: Camera3D in [_cam, _id_cam]:
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		_cam.look_at_from_position(box.get_center() + dir * (box.size.length() + 5.0), box.get_center())
		var lo := Vector2(INF, INF)
		var hi := -lo
		for i in 8:
			var q := _cam.global_transform.affine_inverse() * box.get_endpoint(i)
			lo = lo.min(Vector2(q.x, q.y))
			hi = hi.max(Vector2(q.x, q.y))
		_cam.size = maxf(hi.y - lo.y, (hi.x - lo.x) * size.y / size.x) * 1.04
		var mid := (lo + hi) / 2.0
		_cam.global_position += _cam.global_transform.basis.x * mid.x + _cam.global_transform.basis.y * mid.y

	func _process(_dt: float) -> void:
		for c in _clones:
			(c[3] as ShaderMaterial).set_shader_parameter("tint", _color(null))
		_id.size = size
		_id_cam.global_transform = _cam.global_transform
		_id_cam.size = _cam.size

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	var only := DevArgs.text("only")
	var jobs := []
	if only != "book":
		for g: Array in GEAR:
			jobs.append({"name": "gear_" + g[0], "mod": g[1], "keep": g[2], "meshes": g[3], "yaw": g[4], "pitch": g[5]})
	if only != "gear":
		jobs.append({"name": "book_player", "mod": {}})
		for e: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://assets/units/catalog.json")):
			jobs.append({"name": "book_" + str(e.file), "file": str(e.file)})
		for f in AllyRoster.LIST:
			jobs.append({"name": "book_" + f, "file": f})
	var share := DevArgs.text("part", "0/1").split("/")
	for i in jobs.size():
		if i % int(share[1]) == int(share[0]):
			await _shoot(jobs[i])
	quit()

func _shoot(j: Dictionary) -> void:
	var u: Unit = PlayerBuilder.build(j.mod) if j.has("mod") else UnitCatalog.make(j.file)
	root.add_child(u)
	u.place(0, 0, 0)
	if u is AllyRoster.AllyUnit:           # 人是貼圖片，縮圖只拍機器
		for p in (u as AllyRoster.AllyUnit).people:
			p.free()
		(u as AllyRoster.AllyUnit).people.clear()
	await process_frame
	var v := Shot.new()
	v.size = Vector2i(416, 224)
	v.keep = j.get("keep", [])
	v.meshes = j.get("meshes", [])
	v.yaw = j.get("yaw", 0.75)
	v.pitch = j.get("pitch", 0.3)
	root.add_child(v)
	v.show_unit(u)
	v.frame()
	var out := SubViewport.new()
	out.size = v.size
	out.transparent_bg = true
	out.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(out)
	var t := v.display()
	v._post.set_shader_parameter("grid", false)
	t.size = Vector2(v.size)
	out.add_child(t)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	out.get_texture().get_image().save_png("%s/%s.png" % [DevArgs.text("out"), j.name])
	out.queue_free()
	v.queue_free()
	u.queue_free()
	await process_frame
