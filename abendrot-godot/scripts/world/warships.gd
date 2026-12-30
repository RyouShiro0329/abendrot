class_name Warships
extends Node3D
## 搶灘過場的戰艦：外海的俾斯麥號、羅德尼號、內華達號側舷對著岸，朝內陸齊射。只在過場時存在，演完就整組拿掉。
## 船是縮小的（tools/blender/ships.py）：251 公尺的俾斯麥縮成 51 公尺，擺在 75～250 公尺外，看起來像在 370～1200 公尺外。
## 船怎麼組、砲塔怎麼轉在 world/battleship.gd，砲口的火長什麼樣子在 fx/naval_blast.gd；這裡只管擺在哪裡、什麼時候開砲、砲聲多大。
## 鏡頭每次換位置，船就跟著重新擺到看得到的地方；同一個鏡頭裡船不動，只隨浪起伏。

const LINE := [["ship_bismarck", 1.5], ["ship_rodney", -1.62], ["ship_nevada", -1.54]]      # 哪一艘、船頭朝哪裡（±1.57 是正側舷對岸）
const CLOSE := Vector3(0, 0, -95)        # 近景：主角在航道外海多遠（從水邊量）
## 近景：鏡頭 → [主角是哪一艘, 後面看得到的是哪一艘（剛打完的上一艘，第一個鏡頭是下一艘）, 它離主角多遠]。
## 三艘輪流下令、齊射，各講各的話（主人 2026-12-30：「這樣開場就能讓他們各說各的」）
const CLOSE_UPS := {"bismarck": [0, 1, Vector3(-66, 0, 3)], "rodney": [1, 0, Vector3(66, 0, 2)], "nevada": [2, 1, Vector3(-62, 0, -8)]}
## 其他鏡頭裡三艘船各擺在哪：[鏡頭正前方偏左（負）或偏右（正）幾度, 離鏡頭幾公尺]，空的＝這個鏡頭沒有它。挑登陸艇和障礙物之間看得到海平面的地方；沒寫的鏡頭朝岸上看，不畫戰艦
const SPOTS := {"guns": [[-13.5, 235.0], [4.5, 205.0], [21.0, 160.0]], "eye": [[-30.0, 230.0], [24.0, 190.0], []], "shore": [[-9.8, 230.0], [10.2, 230.0], [0.5, 262.0]], "bow": [[37.0, 200.0], [53.0, 250.0], []], "walk": [[-25.0, 160.0], [-39.0, 230.0], [-11.0, 245.0]]}
## 什麼時候開砲全部照劇本：鏡頭 → [[第幾秒, 哪艘船, 哪幾座砲塔]…]。沒寫的鏡頭就是在裝填，不開火（主人 2026-12-30：「感覺艦炮裝填開火速度有點太頻繁了」）。
## 第一輪：俾斯麥號前面兩座、後面兩座，羅德尼號全部九門，內華達號前面兩座、後面兩座。第二輪（座機下船時）只有俾斯麥號裝填好了，前面兩座先試（跨射），後面兩座命中。
## 開火都接在槍砲官喊「放」之後（battle/landing_radio.gd）；上一艘的後半輪留到下一艘的近景裡打，畫面後面才有東西
## 開幾門，頭上就飛過幾發（battle/naval_support.gd 照同一份算）
const CUES := {"bismarck": [[1.75, 0, [0, 1]]], "rodney": [[0.25, 0, [2, 3]], [1.25, 1, [0, 1, 2]]], "nevada": [[1.8, 2, [0, 1]]], "guns": [[0.3, 2, [2, 3]]], "walk": [[0.15, 0, [0, 1]], [2.2, 0, [2, 3]]]}
## 同一根砲管最快幾秒再打一次。俾斯麥號每分鐘約 2.4～3 發；羅德尼號的 16 吋砲，英國海軍軍械局長估計最快也要 40 秒；內華達號的 14 吋砲每分鐘 1.25～1.75 發
const RELOAD := [22.0, 40.0, 34.0]
const HOLD := 0.15                       # 近景：砲管抬到定位之後停幾秒才開火
const RIPPLE := 0.2                      # 一次齊射裡，下一座砲塔晚多久：各砲塔依序打，不是同一瞬間
const STAGGER := 0.05                    # 同一座砲塔裡，下一根砲管晚多久
## 砲聲多大：第一座砲塔最響，同一輪後面幾座墊在底下（都一樣大會糊成一片，聽不出層次）
const FIRST := 1.0
const REST := 0.5
const FAR_FIRE := 1.5                    # 遠景的火球放大一點，才看得清楚
const GLOW := 0.45                       # 火光照亮四周幾秒
const BRIGHT := 6.0                      # 剛開火時多亮
const SPEED := 155.0                     # 砲彈（畫面上的）飛多快

var fx: Fx
var ships: Array[Battleship] = []
var lane := 0.0                          # 座機那艘船的航道
var jolt := 0.0                          # 剛開砲，鏡頭要震多大（landing.gd 每幀拿走）
var _scene := ""
var _since := 0.0                        # 這個鏡頭演了幾秒
var _cue := 0
var _queue: Array[Array] = []            # 還沒打的砲管：[幾秒後, 哪艘船, 第幾座砲塔, 第幾根, 砲聲多大]
var _glow: Array = [Vector3.ZERO, 0.0]    # 砲口的火光照亮四周：[在哪裡, 還有幾秒]
var _t := 0.0
var _wash := 0.0                         # 下一道浪拍上船舷還有幾秒

func _init(effects: Fx) -> void:
	fx = effects
	for s: Array in LINE:
		var ship := Battleship.new(s[0])
		ship.rotation.y = s[1]
		add_child(ship)
		ships.append(ship)

## 第 i 艘船的這幾座砲塔，各有幾根砲管（內華達號中間兩座是雙聯裝）
static func barrels(i: int, turrets: Array) -> Array[int]:
	var spec: Dictionary = Battleship.CLASSES[LINE[i][0]]
	var out: Array[int] = []
	for t: int in turrets:
		out.append((spec.twin.bores if spec.has("twin") and spec.twin.at.has(t) else spec.bores).size())
	return out

## 換到這個鏡頭了：擺好船，砲塔對著岸
func sight(scene: String, cam: Camera3D) -> void:
	if scene == _scene:
		return
	var last := hero()
	var was := last.position if last else Vector3.ZERO
	_scene = scene
	_since = 0.0
	_cue = 0
	_place(scene, cam)
	if last and last.visible and visible:
		fx.particles.shift(last.position - was)      # 剛打完那艘移到後面去了，它的硝煙跟著過去，不能留在鏡頭前面

func _place(scene: String, cam: Camera3D) -> void:
	visible = CLOSE_UPS.has(scene) or SPOTS.has(scene)      # 朝岸上看的鏡頭裡沒有它們：留在原地會擋在登陸艇前面
	if CLOSE_UPS.has(scene):
		var who: Array = CLOSE_UPS[scene]
		for i in ships.size():
			ships[i].visible = i == who[0] or i == who[1]
		ships[who[0]].position = Vector3(lane, 0, MapGeo.shore(lane)) + CLOSE
		ships[who[1]].position = ships[who[0]].position + who[2]
		for i: int in [who[0], who[1]]:
			ships[i].lay_on(Vector3(0, 0, 1), true)
		ships[who[0]].lower(CUES[scene][-1][0] - HOLD)      # 近景：看著砲管抬上來，停住，開火
	if not SPOTS.has(scene):
		return
	var ahead := -cam.global_basis.z
	for i in ships.size():
		var spot: Array = SPOTS[scene][i]
		ships[i].visible = not spot.is_empty()
		if spot.is_empty():
			continue
		var a := atan2(ahead.x, -ahead.z) + deg_to_rad(spot[0])
		var far: float = spot[1]
		ships[i].position = Vector3(cam.global_position.x + sin(a) * far, 0, cam.global_position.z - cos(a) * far)
		ships[i].lay_on(Vector3(0, 0, 1), true)

## 近景的主角（不是近景就是 null）
func hero() -> Battleship:
	return ships[CLOSE_UPS[_scene][0]] if CLOSE_UPS.has(_scene) else null

func _process(dt: float) -> void:
	_t += dt
	_since += dt
	for i in ships.size():               # 幾萬噸的船在長浪裡只會很慢、很小地起伏
		ships[i].position.y = sin(_t * 0.55 + i * 2.1) * 0.05
		ships[i].rotation.z = sin(_t * 0.42 + i * 1.3) * 0.007
	if hero():                           # 近看的時候登陸艇離得很遠，聽到的是這艘船自己：主機的低鳴，加上浪一道一道拍過船舷
		Sound.i.engine(hero().get_instance_id(), "diesel", 0.3, 0.45, Vector3.INF, dt)
		_wash -= dt
		if _wash <= 0.0:
			_wash = randf_range(0.7, 1.5)
			Sound.i.play("spray", randf_range(0.2, 0.34), randf_range(0.42, 0.6))
	if CUES.has(_scene):
		var plan: Array = CUES[_scene]
		if _cue < plan.size() and _since >= plan[_cue][0]:
			_salvo(ships[plan[_cue][1]], plan[_cue][2], FIRST, REST)
			_cue += 1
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
		for j in ship.bores(i).size():
			_queue.append([wait + j * STAGGER, ship, i, j, first if wait == 0.0 else rest])
		wait += RIPPLE

## 一根砲管開砲：砲口噴火、砲管後座、往內陸飛的砲彈。罩住整座砲塔的火雲、海面的水霧、照亮船身的光，一座砲塔只算一次（火長什麼樣子見 fx/naval_blast.gd）
func _fire(ship: Battleship, i: int, j: int, loud: float) -> void:
	var dir := ship.aim(i)
	var mouths := ship.muzzles(i)
	var p := mouths[j]
	var k := 1.0 if ship == hero() else FAR_FIRE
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
	_report(mid, loud, ship == hero())

## 砲聲跟著火光一起響（主人 2026-12-29：「艦炮開火的音效要配合畫面」）。照聲速算，幾百公尺外的砲聲要晚一兩秒，但那時畫面已經是下一艘在開火，聽起來就是對不上。
## 遠近只用大小與低沉程度分；鏡頭拍不到的那一座不出聲，不然會有一聲不知道哪裡來的砲響
func _report(at: Vector3, loud: float, near: bool) -> void:
	if loud <= 0.0 or not _seen(at):
		return
	if near:
		Sound.i.play("naval", 1.5 * loud)
		jolt = 0.9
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
