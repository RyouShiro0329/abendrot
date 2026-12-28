class_name Preheat
extends Node
## 開遊戲時的預熱（主人 2026-12-21：「為什麼不能在遊戲一開始的時候就全部先處理好」）：
## 網頁版（WebGL）與手機顯示卡要到每種著色器組合「第一次被畫到」時才編譯，一次卡 0.5 秒以上；
## 編好的著色器整個遊戲期間都留著，所以在開始畫面後面偷偷把每一種都畫一次就好，進戰場不用再等。
## 這裡另開一個看不見的像素畫面，擺一小塊地面、草、座機、一台敵機、登陸艇、各種粒子、地面印記、碎塊、受損圖，
## 照戰場的設定（同一種太陽與陰影、顏色與編號兩個畫面、後製）畫幾幀，然後整個刪掉。

signal done

const FRAMES := 4

static var finished := false     # 這次開遊戲已經預熱過

var _view := PixelView.new()
var _fx := Fx.new()
var _damage := DamageView.new()
var _frame := 0

func _ready() -> void:
	add_child(_view)
	_view.set_covered(true)
	_view.add_sun()
	var terrain := Terrain.new()
	_view.world.add_child(terrain)
	terrain.build(TerrainData.noise(30.0, 1, 1.0))
	var grass := Grass.new()
	_view.world.add_child(grass)
	grass.build(terrain.data)
	grass.follow(Vector3.ZERO)
	var player := PlayerBuilder.build(Game.loadout.mod)
	_view.world.add_child(player)
	player.place(-4.0, 0.0, 0.3)
	var foe := UnitCatalog.make(0)
	_view.world.add_child(foe)
	foe.place(5.0, 2.0, 2.5)
	var craft := LandingCraft.new()
	_view.world.add_child(craft)
	craft.float_at(Vector3(0, 0, 14))
	craft.set_wake(1.0)            # 浪花有自己的著色器
	_view.world.add_child(_fx)
	_fx.particles.warm(true)
	_fx.decals.warm(true)
	_view.world.add_child(FallMark.make(Vector3(0, 0, 4), 6.0))      # 砲彈落點的警戒圈
	Searchlight.Look.new(_view.world).draw(Vector3(6, 6, -4), Vector3(0, 0, 4), true)      # 哨站探照燈的光柱與光圈
	_fx.chips.add(Vector3(0, 1, 0), Vector3.ZERO, Vector3.ONE * 0.3, Color.GRAY)
	_damage.size = Vector2i(64, 64)
	add_child(_damage)
	_damage.show_unit(foe)
	_damage.flash(foe.pos + Vector3(0, 1, 0))     # 命中閃光球與擴散圈
	var shown := _damage.display()                 # 受損圖的描邊後製（畫在畫面角落一個像素、幾乎全透明）
	shown.size = Vector2(1, 1)
	shown.modulate.a = 0.01
	add_child(shown)
	_view.camera.look_at_from_position(Vector3(0, 22, -26), Vector3(0, 1, 2))

func _process(_dt: float) -> void:
	_frame += 1
	if _frame > FRAMES:
		finished = true
		done.emit()
		queue_free()
