class_name HangarView
extends Node
## 基地的 3D 背景：座機站在停機坪上，鏡頭在它前方慢慢左右擺。場景是 ui/hangar_base.gd。
## 座機照目前的配備組出來；待機時砲塔與手臂會輕輕晃。

var view := PixelView.new()
var unit: Unit
var _t := 0.0
var centered := false          # 整備頁：座機放在畫面正中
var _shown := {}               # 模型現在是照哪一組配備組的

func _ready() -> void:
	add_child(view)
	view.send_back()
	Game.apply(view)
	view.add_sun()
	Gfx.terrain = null                 # 基地是平地
	if DevArgs.has("oldhq"):
		_old()
	else:
		view.world.add_child(HangarBase.new())
	show_mod(Game.loadout.mod)
	_t = DevArgs.number("hangart")      # 開發用：從擺動的哪一刻開始（26＝最右、78＝最左）
	view.camera.near = 1.0
	view.camera.far = 170.0

## 2027 年以前的舊場景（開發參數 --oldhq，拿來比對）
func _old() -> void:
	var scene: Node3D = (load("res://assets/maps/hq_old.scn") as PackedScene).instantiate()
	var surface := Gfx.surface_material([0, 0, 0, 0, 0, 0, 0, 0])
	var ident := Gfx.ident_material(Gfx.next_obj(), 0.0)
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		Gfx.dress(mi, surface, ident)
	view.world.add_child(scene)

func _process(dt: float) -> void:
	_t += dt
	var a := 0.62 + sin(_t * 0.06) * 0.32
	var d := 13.6 if view.is_landscape() else 19.0
	view.camera.fov = 38.0
	var side := Vector3(cos(a), 0, -sin(a)) * (3.2 if view.is_landscape() and not centered else 0.0)     # 橫拿時選單在左邊，把鏡頭往左挪，座機才會出現在右半邊
	view.camera.look_at_from_position(Vector3(sin(a) * d, 4.4, cos(a) * d) - side, Vector3(0, 3.2, 0) - side)
	unit.aim_yaw = sin(_t * 0.23) * 0.25
	unit.pitch = 0.05 + sin(_t * 0.31) * 0.06

## 照這一組配備重新組座機（和現在的一樣就不動）
func show_mod(mod: Dictionary) -> void:
	if unit and mod == _shown:
		return
	_shown = mod.duplicate()
	if unit:
		unit.queue_free()
	unit = PlayerBuilder.build(mod)
	view.world.add_child(unit)
	unit.place(0, 0, 0)
