extends Node
## 單位陳列場（開發用）：把清單裡的單位一頁 6 台排在平地上拍照，檢查模型有沒有轉壞。
## 用法：godot --path . res://scenes/gallery.tscn -- --page=0 --shot=輸出.png   （--page 從 0 開始）

const PER_PAGE := 6

var view := PixelView.new()
var _frames := 0

func _ready() -> void:
	add_child(view)
	view.add_sun()
	var terrain := Terrain.new()
	view.world.add_child(terrain)
	terrain.build(TerrainData.noise(140.0, 0, 0.0))
	Gfx.terrain = terrain
	var list := UnitCatalog.all()
	var page := int(DevArgs.number("page", 0))
	var names := []
	for i in PER_PAGE:
		var k := page * PER_PAGE + i
		if k >= list.size():
			break
		var u := UnitCatalog.make(k)
		view.world.add_child(u)
		u.place((1 - i % 3) * 19.0, (0.5 - i / 3) * 20.0, PI * 0.85)
		names.append("%d %s" % [k, list[k].file])
	print("第 %d 頁：%s" % [page, ", ".join(names)])
	view.camera.far = 400.0
	view.camera.look_at_from_position(Vector3(0, 40, -46), Vector3(0, 1, -2))

func _process(_dt: float) -> void:
	_frames += 1
	if DevArgs.has("shot") and _frames == 30:
		view.save_shot(DevArgs.text("shot"))
		get_tree().quit()
