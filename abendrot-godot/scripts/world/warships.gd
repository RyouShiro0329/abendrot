class_name Warships
extends Node3D
## 搶灘過場的遠景：外海的俾斯麥號與羅德尼號側舷對著岸，輪流朝內陸齊射。只在過場時存在，演完就整組拿掉。
## 船是縮小的（tools/blender/ships.py）：251 公尺的俾斯麥縮成 51 公尺、擺在鏡頭外 130～250 公尺，看起來像在 640～1200 公尺外。
## 船怎麼組、砲塔怎麼轉在 world/battleship.gd；這裡只管擺在哪裡、什麼時候開砲、砲口的火光與砲彈。
## 鏡頭每次換位置，船就跟著重新擺到看得到的地方；同一個鏡頭裡船不動，只隨浪起伏。

const LINE := [["ship_bismarck", 1.5], ["ship_rodney", -1.62]]      # 哪一艘、船頭朝哪裡（±1.57 是正側舷對岸）
## 每個鏡頭裡兩艘船各擺在哪：[鏡頭正前方偏左（負）或偏右（正）幾度, 離鏡頭幾公尺]。挑登陸艇和障礙物之間看得到海平面的地方；朝岸上看的鏡頭不用管
const CLOSE := Vector3(0, 0, -95)        # 開場近看俾斯麥號的鏡頭：船在航道外海多遠（從水邊量）。羅德尼號在它後面
const SPOTS := {"shells": [[168.0, 90.0], [-160.0, 150.0]], "eye": [[-30.0, 230.0], [24.0, 190.0]], "shore": [[-9.8, 230.0], [10.2, 230.0]], "bow": [[37.0, 200.0], [53.0, 250.0]], "walk": [[-50.0, 230.0], [-35.0, 140.0]]}
const EVERY := Vector2(1.7, 2.15)        # 隔幾秒換下一艘齊射
const RIPPLE := Vector2(0.2, 0.32)       # 一次齊射裡，下一座砲塔晚多久：各砲塔依序打，不是同一瞬間
const STAGGER := 0.05                    # 同一座砲塔裡，下一根砲管晚多久
const FOAM := Color(0.92, 0.95, 0.95)
const SPEED := 155.0                     # 砲彈（畫面上的）飛多快

var fx: Fx
var ships: Array[Battleship] = []
var lane := 0.0                          # 座機那艘船的航道
var _next := 0.45
var _turn := 1                           # 上一艘打的是誰：俾斯麥先打，開場第一個鏡頭看的就是它
var _scene := ""
var _queue: Array[Array] = []            # 還沒打的砲管：[幾秒後, 哪艘船, 第幾座砲塔, 第幾根]
var _t := 0.0
var loud := 0.3                          # 砲聲多大：近看那個鏡頭開到最大，其他是遠遠的背景

func _init(effects: Fx) -> void:
	fx = effects
	for s: Array in LINE:
		var ship := Battleship.new(s[0])
		ship.rotation.y = s[1]
		add_child(ship)
		ships.append(ship)

## 換到這個鏡頭了：擺好船，砲塔對著岸
func sight(scene: String, cam: Camera3D) -> void:
	if scene == _scene:
		return
	_scene = scene
	loud = 1.0 if scene == "guns" else 0.3
	if scene == "guns":
		ships[0].position = Vector3(lane, 0, MapGeo.shore(lane)) + CLOSE
		ships[1].position = ships[0].position + Vector3(62, 0, -110)
		for ship in ships:
			ship.lay_on(Vector3(0, 0, 1), true)
	if not SPOTS.has(scene):
		return
	var ahead := -cam.global_basis.z
	for i in ships.size():
		var a := atan2(ahead.x, -ahead.z) + deg_to_rad(SPOTS[scene][i][0])
		var far: float = SPOTS[scene][i][1]
		ships[i].position = Vector3(cam.global_position.x + sin(a) * far, 0, cam.global_position.z - cos(a) * far)
		ships[i].lay_on(Vector3(0, 0, 1), true)

func _process(dt: float) -> void:
	_t += dt
	for i in ships.size():               # 幾萬噸的船在長浪裡只會很慢、很小地起伏
		ships[i].position.y = sin(_t * 0.55 + i * 2.1) * 0.05
		ships[i].rotation.z = sin(_t * 0.42 + i * 1.3) * 0.007
	_next -= dt
	if _next <= 0.0:
		_next = randf_range(EVERY.x, EVERY.y)
		_turn = (_turn + 1) % ships.size()
		var wait := 0.0
		for i in ships[_turn].bearing.size():
			for j in ships[_turn].spec.bores.size():
				_queue.append([wait + j * STAGGER, ships[_turn], i, j])
			wait += randf_range(RIPPLE.x, RIPPLE.y)
	for q in _queue.duplicate():
		q[0] -= dt
		if q[0] <= 0.0:
			_queue.erase(q)
			_fire(q[1], q[2], q[3])

## 一根砲管開砲：砲口噴火、砲管後座、往內陸飛的砲彈。蓋過整座砲塔的閃光、一小團順風的煙、海面的白浪和砲聲，一座砲塔只算一次
func _fire(ship: Battleship, i: int, j: int) -> void:
	var dir := ship.aim(i)
	var p := ship.muzzles(i)[j]
	var tongue := fx.dot(p + dir * 0.8, dir * 15.0, 2.6, Color(1, 0.6, 0.2), 0.32, 3)
	tongue.grow = 1.0
	tongue.drag = 3.0
	var shell := fx.dot(p, dir * SPEED + Vector3(randf_range(-6, 6), 0, 0), 0.5, Color(1, 0.75, 0.4), 3.2, 2)
	shell.gravity = -22.0
	shell.stretch = 2.2
	shell.fade = false
	ship.fire(i, j)
	if j > 0:
		return
	fx.dot(p + dir * 0.6, Vector3.ZERO, 6.0, Color(1, 0.62, 0.22), 0.14, 1).fade = false
	var puff := fx.dot(p + dir * 3.0, dir * 7.0 + Vector3(2.4, 0.4, 0), 2.2, Color(0.66, 0.56, 0.47, 0.8), 1.8, 0)
	puff.grow = 1.0
	puff.drag = 1.6
	_churn(Vector3(p.x, 0, p.z), Vector3(dir.x, 0, dir.z).normalized())
	Sound.i.artillery(ship.global_position, loud)

## 砲口風壓把底下的海面震出一片白浪：貼著水面往外推開，很快就散
func _churn(at: Vector3, out: Vector3) -> void:
	for n in 9:
		var away := out.rotated(Vector3.UP, randf_range(-1.1, 1.1))
		var d := fx.dot(at + away * randf_range(0.3, 3.4) + Vector3(0, 0.12, 0), away * randf_range(1.5, 4.0) + Vector3(0, 0.25, 0), randf_range(0.5, 0.95), FOAM.darkened(randf() * 0.12), randf_range(0.6, 1.2), 0)
		d.drag = 1.5
		d.grow = 0.6
		d.delay = 0.05
