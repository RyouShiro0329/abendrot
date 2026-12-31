class_name Warships
extends Node3D
## 搶灘過場的戰艦：外海的俾斯麥號、羅德尼號、內華達號側舷對著岸，朝內陸齊射。只在過場時存在，演完就整組拿掉。
## 船是縮小的（tools/blender/ships.py）：251 公尺的俾斯麥縮成 51 公尺，擺在 75～250 公尺外，看起來像在 370～1200 公尺外。
## 船怎麼組、砲塔怎麼轉在 world/battleship.gd，砲口的火長什麼樣子在 fx/naval_blast.gd；這裡只管擺在哪裡、什麼時候開砲、砲聲多大。
## 鏡頭每次換位置，船就跟著重新擺到看得到的地方；同一個鏡頭裡船不動，只隨浪起伏。

## 看著岸上的時候，由右到左：俾斯麥號、羅德尼號、內華達號（主人 2026-12-31：「俾斯麥就攻擊最右邊的……中間的打中央的　左邊的打左邊」）。三艘排成一列往右開，俾斯麥號帶頭；每個鏡頭都照這個順序擺。
const LINE := [["ship_bismarck", -1.5], ["ship_rodney", -1.62], ["ship_nevada", -1.54]]      # 哪一艘、船頭朝哪裡（±1.57 是正側舷對岸）
const CLOSE := Vector3(0, 0, -95)        # 近景：主角在航道外海多遠（從水邊量）
## 近景：三艘照順序排成一列，鏡頭沿著隊伍一路移過去，中間不切（主人 2026-12-31：「可以適當的把一些鏡頭做成像是一鏡到底一樣」）。這是每一艘離俾斯麥號多遠
const ROW := [Vector3.ZERO, Vector3(66, 0, 3), Vector3(128, 0, 8)]
## 近景的鏡頭 → 這時看的是哪一艘。三艘輪流下令、齊射，各講各的話（主人 2026-12-30：「這樣開場就能讓他們各說各的」）
## nevada 是離開羅德尼號的路上，繞到另一側回頭看它的三號砲塔打第二批；again 是下船前俾斯麥號第二次齊射，從船尾看過去
const CLOSE_UPS := {"bismarck": 0, "rodney": 1, "nevada": 1, "fire": 2, "again": 0}
const RAISED := "bismarck"               # 只有開場第一艘演抬砲管，其他的一出現就瞄好了（主人 2026-12-31：「他們應該已經校準好準備齊射　每次都抬一次看起來很怪」）
## 其他鏡頭裡三艘船各擺在哪：[鏡頭正前方偏左（負）或偏右（正）幾度, 離鏡頭幾公尺]，空的＝這個鏡頭沒有它。挑登陸艇和障礙物之間看得到海平面的地方；沒寫的鏡頭朝岸上看，不畫戰艦；一鏡到底的（LandingCams.TAKES）照那一段第一個鏡頭擺好就不動。eye 裡的羅德尼號被座機擋住，鏡頭升上去才露出來
const SPOTS := {"guns": [[-13.5, 235.0], [4.5, 205.0], [21.0, 160.0]], "eye": [[-30.0, 230.0], [-5.0, 215.0], [24.0, 190.0]], "shore": [[-9.8, 230.0], [0.5, 262.0], [10.2, 230.0]], "bow": [[37.0, 200.0], [53.0, 250.0], []], "walk": [[-33.0, 160.0], [-21.0, 230.0], [-10.0, 245.0]]}
## 每艘船一次齊射分成哪兩批：[[第幾座砲塔, [哪幾根砲管]]…]。三國海軍都不是全砲一起打，是分兩批輪流：一批還在飛，另一批已經裝好，隨時可以修正
## （主人 2026-12-31：「俾斯麥齊射是 2+2 然後又 2+2　那飛過去就應該是先四發然後再四發」、「現實齊射不是真的全部一股腦打完　去參考現實真正的齊射」）。
##   俾斯麥號：前面兩座四門、後面兩座四門（德國海軍用「半齊射」試距離）。
##   羅德尼號：先前面兩座六門、再艦橋前的三號砲塔三門。她 1941 年 5 月 27 日的射擊報告寫的是另一種分法：每座三聯裝的左右兩根和中間那根輪流（5 門＋4 門），三座砲塔兩批都有份，
##     照著演，看起來就是同一座砲塔兩秒內連打兩次（主人 2026-12-31 說了兩次：「第二艘開火的時候像是同一座砲台連續打了兩輪一樣」「是不同砲管打的嗎　為什麼我看起來就像他齊射了兩次同一個砲塔　要符合邏輯」），所以照砲塔分。
##     同一份報告也寫三號砲塔前 25 次齊射只有 6 次轉得到目標，其他時候就是前兩座在打。
##   內華達號：前面兩座五門（三聯裝＋雙聯裝）、後面兩座五門。1944 年 6 月 6 日在猶他灘的照片拍到的就是前面兩座先打。
const HALVES := [
	[[[0, [0, 1]], [1, [0, 1]]], [[2, [0, 1]], [3, [0, 1]]]],
	[[[0, [0, 1, 2]], [1, [0, 1, 2]]], [[2, [0, 1, 2]]]],
	[[[0, [0, 1, 2]], [1, [0, 1]]], [[2, [0, 1]], [3, [0, 1, 2]]]],
]
## 什麼時候開砲全部照劇本：鏡頭 → [[第幾秒, 哪艘船, 第幾批]…]。沒寫的鏡頭就是在裝填，不開火（主人 2026-12-30：「感覺艦炮裝填開火速度有點太頻繁了」）。
## 第一輪：三艘輪流，每艘兩批都打。第二輪（跳板放下之後）只有俾斯麥號裝填好了，第一批先試（跨射），第二批命中。
## 每艘的兩批都是不同的砲塔。羅德尼號打完前面兩座，鏡頭繞到另一側回頭看，緊鄰艦橋的三號砲塔再打，前兩座的煙還留在船頭那邊（試過改從背海那一側看，主人 2026-12-31：「第二艘戰艦運鏡可以維持原本那樣」）。
## 第二輪給俾斯麥號一個近景：以前在下船那個鏡頭的角落開火，火光被燒著的登陸艇和黑煙擋住（同一則：「要登陸的時候俾斯麥開砲沒有特效」）。
## 開火都接在槍砲官喊「放」之後（battle/landing_radio.gd）。頭上飛過幾發、隔多久、落地的先後，都照同一份算（battle/naval_support.gd）
const CUES := {"bismarck": [[1.9, 0, 0], [3.05, 0, 1]], "rodney": [[3.9, 1, 0]], "nevada": [[1.3, 1, 1]], "fire": [[3.7, 2, 0]], "guns": [[0.3, 2, 1]], "again": [[1.1, 0, 0], [2.25, 0, 1]]}
## 同一根砲管最快幾秒再打一次。俾斯麥號每分鐘約 2.4～3 發；羅德尼號的 16 吋砲，英國海軍軍械局長估計最快也要 40 秒；內華達號的 14 吋砲每分鐘 1.25～1.75 發
const RELOAD := [22.0, 40.0, 34.0]
const HOLD := 0.15                       # 開場第一艘：砲管抬到定位之後停幾秒才開火
const RIPPLE := 0.2                      # 一次齊射裡，下一座砲塔晚多久：各砲塔依序打，不是同一瞬間
const STAGGER := 0.05                    # 同一座砲塔裡，下一根砲管晚多久
## 砲聲多大：第一座砲塔最響，同一輪後面幾座墊在底下（都一樣大會糊成一片，聽不出層次）
const FIRST := 1.0
const REST := 0.5
const FAR_FIRE := 1.5                    # 遠景的火球放大一點，才看得清楚
const GLOW := 0.45                       # 火光照亮四周幾秒
const BRIGHT := 6.0                      # 剛開火時多亮
const DRIFT := Vector3(-13, 1.5, 0)       # 換鏡頭時，剛才的硝煙往船頭那邊飄開一點：同一艘的下一批火光才不會被自己的煙擋住
const SPEED := 155.0                     # 砲彈（畫面上的）飛多快

var fx: Fx
var ships: Array[Battleship] = []
var lane := 0.0                          # 座機那艘船的航道
var jolt := 0.0                          # 剛開砲，鏡頭要震多大（landing.gd 每幀拿走）
var _scene := ""
var _since := 0.0                        # 這個鏡頭演了幾秒
var _cue := 0
var _queue: Array[Array] = []            # 還沒打的砲管：[幾秒後, 哪艘船, 第幾座砲塔, 第幾根, 砲聲多大, 是不是這座砲塔的第一根]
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

## 第 i 艘船的第 half 批，每座砲塔各打幾發
static func barrels(i: int, half: int) -> Array[int]:
	var out: Array[int] = []
	for t: Array in HALVES[i][half]:
		out.append(t[1].size())
	return out

## 換到這個鏡頭了：擺好船，砲塔對著岸。同一段一鏡到底的，船留在原地
func sight(scene: String, cam: Camera3D) -> void:
	if scene == _scene:
		return
	var moved := not LandingCams.joined(_scene, scene)
	var last := hero()
	var was := last.position if last else Vector3.ZERO
	_scene = scene
	_since = 0.0
	_cue = 0
	if not moved:
		return
	_place(scene, cam)
	if last and visible:
		fx.particles.shift(last.position - was + DRIFT)      # 剛打完那艘移到旁邊去了，它的硝煙跟著過去，不能留在鏡頭前面

func _place(scene: String, cam: Camera3D) -> void:
	visible = CLOSE_UPS.has(scene) or SPOTS.has(scene)      # 朝岸上看的鏡頭裡沒有它們：留在原地會擋在登陸艇前面
	if CLOSE_UPS.has(scene):
		for i in ships.size():
			ships[i].visible = true
			ships[i].position = Vector3(lane, 0, MapGeo.shore(lane)) + CLOSE + ROW[i]
			ships[i].lay_on(Vector3(0, 0, 1), true)
		if scene == RAISED:              # 看著砲管抬上來，停住，開火
			ships[CLOSE_UPS[scene]].lower(float(CUES[scene][0][0]) - HOLD)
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
	return ships[CLOSE_UPS[_scene]] if CLOSE_UPS.has(_scene) else null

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
			_salvo(ships[plan[_cue][1]], HALVES[plan[_cue][1]][plan[_cue][2]], FIRST, REST)
			_cue += 1
	for q in _queue.duplicate():
		q[0] -= dt
		if q[0] <= 0.0:
			_queue.erase(q)
			_fire(q[1], q[2], q[3], q[4], q[5])
	if _glow[1] > 0.0:                   # 火球燒著的時候一直照著船身與海面，跟著變暗
		_glow[1] -= dt
		fx.light(_glow[0], BRIGHT * maxf(0.0, _glow[1] / GLOW) ** 1.5)

## 一艘船打一批（HALVES），砲塔依序開砲。first、rest：第一座與其他幾座的砲聲多大
func _salvo(ship: Battleship, half: Array, first: float, rest: float) -> void:
	var wait := 0.0
	for t: Array in half:
		for j: int in t[1].size():
			_queue.append([wait + j * STAGGER, ship, t[0], t[1][j], first if wait == 0.0 else rest, j == 0])
		wait += RIPPLE

## 一根砲管開砲：砲口噴火、砲管後座、往內陸飛的砲彈。罩住整座砲塔的火雲、海面的水霧、照亮船身的光，一座砲塔只算一次（火長什麼樣子見 fx/naval_blast.gd）
func _fire(ship: Battleship, i: int, j: int, loud: float, lead: bool) -> void:
	var dir := ship.aim(i)
	var mouths := ship.muzzles(i)
	var p := mouths[j]
	var k := 1.0 if CLOSE_UPS.has(_scene) else FAR_FIRE
	NavalBlast.muzzle(fx, p, dir, k)
	var shell := fx.dot(p, dir * SPEED + Vector3(randf_range(-6, 6), 0, 0), 0.5, Color(1, 0.75, 0.4), 3.2, 2)
	shell.gravity = -22.0
	shell.stretch = 2.2
	shell.fade = false
	ship.fire(i, j)
	if not lead:
		return
	var mid := (mouths[0] + mouths[-1]) * 0.5
	NavalBlast.gust(fx, mid, dir, k)
	NavalBlast.churn(fx, Vector3(mid.x, 0, mid.z), Vector3(dir.x, 0, dir.z).normalized(), k)
	_glow = [mid + dir * 2.0, GLOW]
	_report(mid, loud, CLOSE_UPS.has(_scene))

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
