class_name Warships
extends Node3D
## 搶灘過場的戰艦：外海的俾斯麥號與羅德尼號側舷對著岸，朝內陸齊射。只在過場時存在，演完就整組拿掉。
## 船是縮小的（tools/blender/ships.py）：251 公尺的俾斯麥縮成 51 公尺，擺在 75～250 公尺外，看起來像在 370～1200 公尺外。
## 船怎麼組、砲塔怎麼轉在 world/battleship.gd；這裡只管擺在哪裡、什麼時候開砲、砲口的火光與砲彈、聲音多久傳到。
## 鏡頭每次換位置，船就跟著重新擺到看得到的地方；同一個鏡頭裡船不動，只隨浪起伏。

const LINE := [["ship_bismarck", 1.5], ["ship_rodney", -1.62]]      # 哪一艘、船頭朝哪裡（±1.57 是正側舷對岸）
const SCALE := 0.2053                    # 模型縮小多少（tools/blender/ships_kit.py 的 K）：看起來的距離要除以它，聲音晚多久到照看起來的距離算
const CLOSE := Vector3(0, 0, -95)        # 砲塔特寫：船在航道外海多遠（從水邊量）。羅德尼號在它後面
## 每個鏡頭裡兩艘船各擺在哪：[鏡頭正前方偏左（負）或偏右（正）幾度, 離鏡頭幾公尺]。挑登陸艇和障礙物之間看得到海平面的地方；朝岸上看的鏡頭不用管
const SPOTS := {"guns": [[7.5, 98.0], [23.0, 165.0]], "eye": [[-30.0, 230.0], [24.0, 190.0]], "shore": [[-9.8, 230.0], [10.2, 230.0]], "bow": [[37.0, 200.0], [53.0, 250.0]], "walk": [[-50.0, 230.0], [-35.0, 140.0]]}
## 前兩個鏡頭的齊射照劇本來：[第幾秒, 哪艘船, 哪幾座砲塔]。俾斯麥號真的常常這樣打：前面兩座一組、後面兩座一組，一組校正、一組接著打
const CUES := {"turret": [[1.9, 0, [0, 1]]], "guns": [[0.85, 0, [2, 3]], [2.35, 1, [0, 1, 2]]]}
const EVERY := Vector2(2.6, 3.4)         # 其他鏡頭當背景：隔幾秒換下一艘齊射
const RIPPLE := Vector2(0.16, 0.26)      # 一次齊射裡，下一座砲塔晚多久：各砲塔依序打，不是同一瞬間
const STAGGER := 0.05                    # 同一座砲塔裡，下一根砲管晚多久
## 砲聲多大：第一座砲塔最響，同一輪後面幾座墊在底下（都一樣大會糊成一片，聽不出層次）；背景的齊射只留一聲悶響，把前景讓給引擎、對話和配樂
const FIRST := 1.0
const REST := 0.5
const BACKDROP := 0.16
const FOAM := Color(0.92, 0.95, 0.95)
const SPEED := 155.0                     # 砲彈（畫面上的）飛多快

var fx: Fx
var ships: Array[Battleship] = []
var lane := 0.0                          # 座機那艘船的航道
var jolt := 0.0                          # 砲聲傳到鏡頭的那一刻震多大（landing.gd 每幀拿走）
var _next := 1.6
var _turn := 1
var _scene := ""
var _since := 0.0                        # 這個鏡頭演了幾秒
var _cue := 0
var _queue: Array[Array] = []            # 還沒打的砲管：[幾秒後, 哪艘船, 第幾座砲塔, 第幾根, 砲聲多大]
var _waves: Array[Array] = []            # 還在路上的砲聲：[幾秒後到, 看起來離鏡頭多遠, 多大聲]
var _t := 0.0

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
	_since = 0.0
	_cue = 0
	if scene == "turret":
		ships[0].position = Vector3(lane, 0, MapGeo.shore(lane)) + CLOSE
		ships[1].position = ships[0].position + Vector3(62, 0, -110)
		for ship in ships:
			ship.lay_on(Vector3(0, 0, 1), true)
		ships[0].lower()                 # 特寫：看著砲管抬上來，停住，開火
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
	_since += dt
	for i in ships.size():               # 幾萬噸的船在長浪裡只會很慢、很小地起伏
		ships[i].position.y = sin(_t * 0.55 + i * 2.1) * 0.05
		ships[i].rotation.z = sin(_t * 0.42 + i * 1.3) * 0.007
	if CUES.has(_scene):
		var plan: Array = CUES[_scene]
		if _cue < plan.size() and _since >= plan[_cue][0]:
			_salvo(ships[plan[_cue][1]], plan[_cue][2], FIRST, REST)
			_cue += 1
	else:
		_next -= dt
		if _next <= 0.0:
			_next = randf_range(EVERY.x, EVERY.y)
			_turn = (_turn + 1) % ships.size()
			_salvo(ships[_turn], range(ships[_turn].bearing.size()), BACKDROP, 0.0)
	for q in _queue.duplicate():
		q[0] -= dt
		if q[0] <= 0.0:
			_queue.erase(q)
			_fire(q[1], q[2], q[3], q[4])
	for w in _waves.duplicate():
		w[0] -= dt
		if w[0] <= 0.0:
			_waves.erase(w)
			_heard(w[1], w[2])

## 一艘船的這幾座砲塔依序開砲。first、rest：第一座與其他幾座的砲聲多大
func _salvo(ship: Battleship, turrets: Array, first: float, rest: float) -> void:
	var wait := 0.0
	for i: int in turrets:
		for j in ship.spec.bores.size():
			_queue.append([wait + j * STAGGER, ship, i, j, first if wait == 0.0 else rest])
		wait += randf_range(RIPPLE.x, RIPPLE.y)

## 一根砲管開砲：砲口噴火、砲管後座、往內陸飛的砲彈。蓋過整座砲塔的閃光、一小團順風的煙、海面的白浪，一座砲塔只算一次
func _fire(ship: Battleship, i: int, j: int, loud: float) -> void:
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
	if loud <= 0.0:
		return
	var ear: Vector3 = Sound.i.listener
	var far := 0.0 if ear == Vector3.INF or _scene == "turret" else ear.distance_to(p) / SCALE
	_waves.append([far / 343.0, far, loud])

## 砲聲傳到了：先看到火光，聲音照看起來的距離晚到。近的時候連空氣都會震
func _heard(far: float, loud: float) -> void:
	if far < 30.0:
		Sound.i.play("naval", 1.5 * loud)
		jolt = 0.9
	elif loud == BACKDROP:
		Sound.i.play("naval_far", loud)
	elif far < 700.0:
		Sound.i.play("naval", 1.15 * loud, 0.92)
		jolt = maxf(jolt, 0.3)
	else:
		Sound.i.play("naval_far", 0.6 * loud)

## 砲口風壓把底下的海面震出一片白浪：貼著水面往外推開，很快就散
func _churn(at: Vector3, out: Vector3) -> void:
	for n in 9:
		var away := out.rotated(Vector3.UP, randf_range(-1.1, 1.1))
		var d := fx.dot(at + away * randf_range(0.3, 3.4) + Vector3(0, 0.12, 0), away * randf_range(1.5, 4.0) + Vector3(0, 0.25, 0), randf_range(0.5, 0.95), FOAM.darkened(randf() * 0.12), randf_range(0.6, 1.2), 0)
		d.drag = 1.5
		d.grow = 0.6
		d.delay = 0.05
