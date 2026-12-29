class_name Warships
extends Node3D
## 搶灘過場的戰艦：外海的俾斯麥號與羅德尼號側舷對著岸，朝內陸齊射。只在過場時存在，演完就整組拿掉。
## 船是縮小的（tools/blender/ships.py）：251 公尺的俾斯麥縮成 51 公尺，擺在 75～250 公尺外，看起來像在 370～1200 公尺外。
## 船怎麼組、砲塔怎麼轉在 world/battleship.gd，砲口的火長什麼樣子在 fx/naval_blast.gd；這裡只管擺在哪裡、什麼時候開砲、砲聲多大。
## 鏡頭每次換位置，船就跟著重新擺到看得到的地方；同一個鏡頭裡船不動，只隨浪起伏。

const LINE := [["ship_bismarck", 1.5], ["ship_rodney", -1.62]]      # 哪一艘、船頭朝哪裡（±1.57 是正側舷對岸）
const CLOSE := Vector3(0, 0, -95)        # 砲塔特寫：船在航道外海多遠（從水邊量）。羅德尼號在它後面
## 每個鏡頭裡兩艘船各擺在哪：[鏡頭正前方偏左（負）或偏右（正）幾度, 離鏡頭幾公尺]。挑登陸艇和障礙物之間看得到海平面的地方；朝岸上看的鏡頭不用管
const SPOTS := {"guns": [[7.5, 98.0], [23.0, 165.0]], "eye": [[-30.0, 230.0], [24.0, 190.0]], "shore": [[-9.8, 230.0], [10.2, 230.0]], "bow": [[37.0, 200.0], [53.0, 250.0]], "walk": [[-35.0, 190.0], [-21.0, 165.0]]}
## 前兩個鏡頭、座機下船那個鏡頭（第二次齊射，battle/naval_support.gd）的齊射照劇本來：[第幾秒, 哪艘船, 哪幾座砲塔]。俾斯麥號真的常常這樣打：前面兩座一組、後面兩座一組，一組校正、一組接著打
const CUES := {"turret": [[1.9, 0, [0, 1]]], "guns": [[0.85, 0, [2, 3]], [2.35, 1, [0, 1, 2]]], "walk": [[0.15, 1, [0, 1, 2]], [0.95, 0, [0, 1, 2, 3]]]}
const EVERY := Vector2(2.6, 3.4)         # 其他鏡頭當背景：隔幾秒換下一艘齊射
const RIPPLE := Vector2(0.16, 0.26)      # 一次齊射裡，下一座砲塔晚多久：各砲塔依序打，不是同一瞬間
const STAGGER := 0.05                    # 同一座砲塔裡，下一根砲管晚多久
## 砲聲多大：第一座砲塔最響，同一輪後面幾座墊在底下（都一樣大會糊成一片，聽不出層次）；背景的齊射只留一聲悶響，把前景讓給引擎、對話和配樂
const FIRST := 1.0
const REST := 0.5
const BACKDROP := 0.16
const FAR_FIRE := 1.5                    # 遠景的火球放大一點，才看得清楚
const GLOW := 0.45                       # 火光照亮四周幾秒
const BRIGHT := 6.0                      # 剛開火時多亮
const SPEED := 155.0                     # 砲彈（畫面上的）飛多快

var fx: Fx
var ships: Array[Battleship] = []
var lane := 0.0                          # 座機那艘船的航道
var jolt := 0.0                          # 剛開砲，鏡頭要震多大（landing.gd 每幀拿走）
var _next := 1.6
var _turn := 1
var _scene := ""
var _since := 0.0                        # 這個鏡頭演了幾秒
var _cue := 0
var _queue: Array[Array] = []            # 還沒打的砲管：[幾秒後, 哪艘船, 第幾座砲塔, 第幾根, 砲聲多大]
var _glow: Array = [Vector3.ZERO, 0.0]    # 砲口的火光照亮四周：[在哪裡, 還有幾秒]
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
	if _glow[1] > 0.0:                   # 火球燒著的時候一直照著船身與海面，跟著變暗
		_glow[1] -= dt
		fx.light(_glow[0], BRIGHT * maxf(0.0, _glow[1] / GLOW) ** 1.5)

## 一艘船的這幾座砲塔依序開砲。first、rest：第一座與其他幾座的砲聲多大
func _salvo(ship: Battleship, turrets: Array, first: float, rest: float) -> void:
	var wait := 0.0
	for i: int in turrets:
		for j in ship.spec.bores.size():
			_queue.append([wait + j * STAGGER, ship, i, j, first if wait == 0.0 else rest])
		wait += randf_range(RIPPLE.x, RIPPLE.y)

## 一根砲管開砲：砲口噴火、砲管後座、往內陸飛的砲彈。罩住整座砲塔的火雲、海面的水霧、照亮船身的光，一座砲塔只算一次（火長什麼樣子見 fx/naval_blast.gd）
func _fire(ship: Battleship, i: int, j: int, loud: float) -> void:
	var dir := ship.aim(i)
	var mouths := ship.muzzles(i)
	var p := mouths[j]
	var k := 1.0 if _scene == "turret" else FAR_FIRE
	NavalBlast.muzzle(fx, p, dir, k)
	var shell := fx.dot(p, dir * SPEED + Vector3(randf_range(-6, 6), 0, 0), 0.5, Color(1, 0.75, 0.4), 3.2, 2)
	shell.gravity = -22.0
	shell.stretch = 2.2
	shell.fade = false
	ship.fire(i, j)
	if j > 0:
		return
	var mid := (mouths[0] + mouths[-1]) * 0.5
	NavalBlast.gust(fx, mid, dir, k)
	NavalBlast.churn(fx, Vector3(mid.x, 0, mid.z), Vector3(dir.x, 0, dir.z).normalized(), k)
	_glow = [mid + dir * 2.0, GLOW]
	_report(mid, loud)

## 砲聲跟著火光一起響（主人 2026-12-29：「艦炮開火的音效要配合畫面」）。照聲速算，幾百公尺外的砲聲要晚一兩秒，但那時畫面已經是下一艘在開火，聽起來就是對不上。
## 遠近只用大小與低沉程度分；鏡頭拍不到的那一座不出聲，不然會有一聲不知道哪裡來的砲響
func _report(at: Vector3, loud: float) -> void:
	if loud <= 0.0 or not _seen(at):
		return
	if _scene == "turret":
		Sound.i.play("naval", 1.5 * loud)
		jolt = 0.9
	elif loud == BACKDROP:
		Sound.i.play("naval_far", loud)
	else:
		Sound.i.play("naval", 1.15 * loud, 0.92)
		jolt = maxf(jolt, 0.3)

func _seen(at: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var q := cam.global_transform.affine_inverse() * at
	var v := tan(deg_to_rad(cam.fov) * 0.5) * 1.1      # 砲口剛好在畫面邊緣外，火光還是看得到
	return q.z < 0.0 and absf(q.y / q.z) < v and absf(q.x / q.z) < v * 20.0 / 9.0
