class_name ModelPreview
extends SubViewportContainer
## 選單裡的模型檢視：一個小的像素畫面，裡面站一台單位，慢慢自轉；手指左右拖可以轉、上下拖改俯角。
## 百科看各種單位、整備畫面看座機現在的配備都用它。

var view := PixelView.new()
var unit: Unit
var yaw := 2.5                   # 鏡頭繞單位的角度
var pitch := 0.42
var zoom := 1.0
var spin := true                 # 沒在拖的時候自己慢慢轉
var _stage := SubViewport.new()
var _radius := 6.0
var _center := 2.0
var _dragging := false

func _init() -> void:
	stretch = true
	_stage.handle_input_locally = false
	_stage.audio_listener_enable_2d = false
	add_child(_stage)
	_stage.add_child(view)

func _ready() -> void:
	view.add_sun()
	var terrain := Terrain.new()
	view.world.add_child(terrain)
	terrain.build(TerrainData.noise(140.0, 0, 0.0))
	Gfx.terrain = terrain
	view.camera.far = 400.0
	Game.apply(view)

## 換一台單位來看（傳進來的單位由這裡負責釋放）
func show_unit(u: Unit) -> void:
	if unit:
		unit.queue_free()
	unit = u
	view.world.add_child(u)
	u.place(0, 0, 0)
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.name == "Ident":
			continue
		var b := mi.global_transform * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	_radius = clampf(maxf(maxf(box.size.x, box.size.z), box.size.y) * 0.62, 2.4, 30.0)
	_center = box.get_center().y

## 只看某個部位（空字串或 all＝整台）：其他部位的模型藏起來
func isolate(part_key: String) -> void:
	if unit == null:
		return
	for mi: MeshInstance3D in unit.find_children("*", "MeshInstance3D", true, false):
		if mi.name != "Ident":
			mi.visible = part_key == "" or part_key == "all" or str(mi.get_meta("part", "")) == part_key

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_dragging = ev.pressed
	elif ev is InputEventMouseMotion and _dragging:
		yaw -= ev.relative.x * 0.01
		pitch = clampf(pitch + ev.relative.y * 0.006, 0.05, 1.3)

func _process(dt: float) -> void:
	if unit == null:
		return
	if spin and not _dragging:
		yaw += dt * 0.35
	var d := _radius * 2.7 * zoom
	var mid := Vector3(0, _center, 0)
	view.camera.look_at_from_position(mid + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * d, mid)
