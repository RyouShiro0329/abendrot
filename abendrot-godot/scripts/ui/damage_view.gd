class_name DamageView
extends SubViewport
## 受損圖：另外一個小畫面，只畫某一台單位，每個部位依耐久上色（照舊版 xr.js 的兩種用法）。
## 敵機（self_view＝false）：從座機那一側斜上方看，綠／黃／紅三段，被打掉的部位變成網點半透明的青灰色殘影，深藍格線底。
## 座機（self_view＝true）：車頭朝上的高俯視，顏色從綠經黃到紅連續變化，停擺的部位暗紅閃爍，被打掉的部位近黑，背景透明。
##   姿勢固定（照舊版 xr.js 的 stat）：替身停在建立那一刻的站姿，不跟著走路、轉身、砲塔轉動而動（主人 2026-12-22：一直亂動）。
## 做法：把單位每個模型各複製一個替身，每幀照本尊的位置擺。本尊的模型被打飛後，替身留在最後的位置。
## 和戰場一樣畫兩張圖：顏色（這個小畫面）與編號（底下的 _id 小畫面，每個部位一個物件編號），
## 介面用 display() 拿到的 TextureRect 顯示，後製（shaders/damage_post.gdshader）靠編號畫外輪廓與部位分界線。
## 被打中的部位閃白，命中點有閃光球與擴散圈（flash()）。

## 座機不管塗什麼顏色，受損圖都用這組深灰：圖上的深淺跟著本色走，太黑或太亮就分不出綠、黃、紅
const PLAIN := [0x3e3d3a, 0x34332f, 0x5a5852, 0x2b2a27, 0x4a4844, 0x1f1e1c, 0xd8cfb4, 0x6b5a44]
const SHADER := preload("res://shaders/damage.gdshader")
const POST := preload("res://shaders/damage_post.gdshader")
const IDENT := 2                 # 編號替身的圖層（這個小畫面有自己的 3D 世界，不會和戰場混在一起）

var self_view := false
var subject: Unit
var viewer: Unit                 # 從誰那一側看（敵機受損圖用）

var _cam := Camera3D.new()
var _id := SubViewport.new()     # 編號圖
var _id_cam := Camera3D.new()
var _holder := Node3D.new()
var _clones: Array = []          # [本尊模型, 替身, 部位, 材質, 編號替身]
var _radius := 3.0
var _center := Vector3(0, 1.5, 0)     # 整台的中心（鏡頭對準這裡；單位的原點不一定在正中間）
var _flash := MeshInstance3D.new()
var _ring := MeshInstance3D.new()
var _flash_at := Vector3.ZERO    # 命中點（以單位腳下為原點、跟著單位轉）
var _flash_t := 9.0
var _post := ShaderMaterial.new()

func _init() -> void:
	own_world_3d = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	msaa_3d = Viewport.MSAA_DISABLED
	add_child(_holder)
	add_child(_cam)
	_cam.cull_mask = 1
	_cam.near = 0.5
	_cam.far = 400.0
	_id.transparent_bg = true
	_id.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_id.msaa_3d = Viewport.MSAA_DISABLED
	add_child(_id)               # 放在顏色小畫面底下：共用同一個 3D 世界
	_id_cam.cull_mask = IDENT
	_id_cam.near = 0.5
	_id_cam.far = 400.0
	_id.add_child(_id_cam)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.96, 0.85)
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 10
	sphere.rings = 5
	_flash.mesh = sphere
	_flash.material_override = glow
	var ring_mat := glow.duplicate() as StandardMaterial3D
	ring_mat.albedo_color = Color(1.0, 0.82, 0.29)
	ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ring := TorusMesh.new()
	ring.inner_radius = 0.9
	ring.outer_radius = 1.0
	ring.rings = 16
	ring.ring_segments = 3
	_ring.mesh = ring
	_ring.material_override = ring_mat
	for m in [_flash, _ring]:
		m.visible = false
		add_child(m)
	_post.shader = POST
	_post.set_shader_parameter("id_tex", _id.get_texture())

## 給介面顯示用：一張套了後製的圖（位置大小由介面決定）
func display() -> TextureRect:
	var r := TextureRect.new()
	r.texture = get_texture()
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = _post
	_post.set_shader_parameter("grid", not self_view)
	return r

## 格線間距（受損圖像素）：小畫面的像素比戰場細時要跟著放大，格子在螢幕上才一樣大
func grid_cell(px: float) -> void:
	_post.set_shader_parameter("cell", maxf(2.0, roundf(px)))

## 換一台單位來畫（null＝不畫）
func show_unit(u: Unit) -> void:
	if u == subject:
		return
	subject = u
	_flash_t = 9.0
	for c in _clones:
		(c[1] as Node).queue_free()
	_clones.clear()
	if u == null:
		return
	# 座機的姿勢只取這一次（之後不跟），所以先把砲塔轉回正前方、車體的前傾與後座歸零再取，取完還原
	var keep_tur := 0.0
	var keep_body := Vector3.ZERO
	if self_view:
		if u._tur:
			keep_tur = u._tur.rotation.y
			u._tur.rotation.y = 0.0
		if u._body:
			keep_body = u._body.rotation
			u._body.rotation = Vector3.ZERO
	var box := AABB()
	var first := true
	var inv := u._root.global_transform.affine_inverse() if self_view and u._root else _still()      # 座機：照模型實際擺的方向取（yaw 這一刻可能已經改了、模型還沒跟上）
	var part_ids := {}
	for mi: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if not _part_of(mi, u) or mi.mesh == null or mi.layers & Gfx.LAYER_IDENT:   # 戰場的編號分身不用複製
			continue
		var part: Part = u.parts.get(str(mi.get_meta("part", "")), u.hull())
		var pal: Array = mi.get_meta("pal", u.data.pal)      # 每個模型自己一份材質：色票不同，才留得住原本的明暗
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("pal", Gfx.colors(PLAIN if u.data.get("player", false) else pal).slice(0, 8))
		var copy := MeshInstance3D.new()
		copy.mesh = mi.mesh
		copy.material_override = m
		copy.layers = 1
		copy.transform = inv * mi.global_transform
		_holder.add_child(copy)
		if not part_ids.has(part):
			part_ids[part] = part_ids.size() + 1
		var twin := MeshInstance3D.new()                    # 編號替身：每個部位一個物件編號，後製才畫得出部位之間的分界線
		twin.mesh = mi.mesh
		twin.layers = IDENT
		twin.material_override = Gfx.ident_material(part_ids[part], 0.0)
		copy.add_child(twin)
		_clones.append([mi, copy, part, m, twin])
		var b := copy.transform * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if self_view:
		if u._tur:
			u._tur.rotation.y = keep_tur
		if u._body:
			u._body.rotation = keep_body
	_center = box.get_center()
	if self_view:
		_radius = clampf(maxf(maxf(box.size.x, box.size.z), box.size.y * 0.6) * 0.6, 1.6, 9.0)
	else:
		_radius = clampf(maxf(maxf(box.size.x, box.size.z), box.size.y) * 0.62, 1.3, 9.0)      # 小陣地也要填滿框（舊版最小 2.4，機槍陣地在框裡只剩一小點）

## 這個零件是不是藏著的。只看單位自己裡面：整台被過場藏起來（battle/landing.gd）時建立，也要抄得到，不然圖會一直空著
func _part_of(mi: MeshInstance3D, u: Unit) -> bool:
	var n: Node = mi
	while n != u:
		if n is Node3D and not (n as Node3D).visible:
			return false
		n = n.get_parent()
	return true

## 命中點閃光（世界座標）：閃光球縮小、擴散圈變大，0.7 秒（照舊版 xr.hit）
func flash(world_pos: Vector3) -> void:
	if subject == null:
		return
	_flash_at = _still() * world_pos
	_flash_t = 0.0

## 替身用的座標：以單位腳下為原點。座機的還要轉成車頭固定朝 +Z
func _frame() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, subject.yaw) if self_view else Basis.IDENTITY, subject.pos)

## 從世界座標換到替身的座標。敵機扣掉順著坡面的傾斜：主人指定這個螢幕不能改，車身照原本的樣子水平畫（tests/foe-screen.gd）
func _still() -> Transform3D:
	return _frame().affine_inverse() * (Transform3D.IDENTITY if self_view else subject.unslope())

func _color(p: Part) -> Color:
	if p == null:
		return Color(0.5, 0.5, 0.5)
	if not p.alive:
		return Color(0.07, 0.06, 0.06)
	if p.down:                       # 停擺：暗紅與近黑交替，和「脫落」分得出來
		return Color(0.62, 0.1, 0.07) if fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.55 else Color(0.2, 0.05, 0.04)
	var f := clampf(p.hp / p.max_hp, 0.0, 1.0)
	var green := Color(0.42, 0.78, 0.36)
	var yellow := Color(0.95, 0.78, 0.25)
	var red := Color(0.92, 0.24, 0.16)
	if self_view:
		return yellow.lerp(green, (f - 0.5) * 2.0) if f > 0.5 else red.lerp(yellow, f * 2.0)
	return green if f > 0.6 else (yellow if f > 0.3 else red)

func _process(dt: float) -> void:
	if subject == null or not is_instance_valid(subject):
		subject = null
		_flash.visible = false
		_ring.visible = false
		return
	var inv := _still()
	for c in _clones:
		var mi: Variant = c[0]           # 飛出去的零件太多會被清掉（fx/debris.gd 最多留 40 件），這時本尊已經不在了
		var part: Part = c[2]
		var m: ShaderMaterial = c[3]
		var on := part == null or part.alive
		if not self_view and is_instance_valid(mi) and mi.is_inside_tree() and on:      # 座機的姿勢固定，不跟
			(c[1] as MeshInstance3D).transform = inv * mi.global_transform
		m.set_shader_parameter("tint", _color(part))
		m.set_shader_parameter("ghost", 1.0 if not on and not self_view else 0.0)
		(c[4] as MeshInstance3D).visible = on or self_view         # 殘影不畫外輪廓
		m.set_shader_parameter("hit", float(part.materials[0].get_shader_parameter("hit")) if on and part and not part.materials.is_empty() else 0.0)
	_flash_t += dt
	var lit := _flash_t < 0.7 and not self_view
	_flash.visible = lit
	_ring.visible = lit
	if lit:
		var k := _flash_t / 0.7
		_flash.position = _flash_at
		_flash.scale = Vector3.ONE * (0.45 * (1.0 - k) + 0.12)
		_ring.position = _flash_at
		_ring.scale = Vector3(0.3 + _flash_t * 1.5, 1.0, 0.3 + _flash_t * 1.5)
	var mid := _center if not self_view else Vector3(0, _center.y, 0)
	if self_view:
		_cam.fov = 10.0
		var d := _radius / tan(deg_to_rad(5.0))
		_cam.look_at_from_position(mid + Vector3(0, d * cos(0.5), -d * sin(0.5)), mid, Vector3(0, 0, 1))
	else:
		_cam.fov = 40.0
		var to := (viewer.pos - subject.pos) if viewer else Vector3(0, 0, -1)
		var a := atan2(to.x, to.z) + 0.55
		_cam.look_at_from_position(mid + Vector3(sin(a) * _radius * 1.9, _radius * 1.0, cos(a) * _radius * 1.9), mid + Vector3(0, _radius * 0.1, 0))   # 距離照舊版；視線抬高一點，機體落在機名那一條的下面
	_id.size = size
	_id_cam.global_transform = _cam.global_transform
	_id_cam.fov = _cam.fov
