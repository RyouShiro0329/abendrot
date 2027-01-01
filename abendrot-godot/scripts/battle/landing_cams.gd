class_name LandingCams
extends RefCounted
## 搶灘過場的鏡頭。每一段一個機位（_shot），只決定「站哪裡、看哪裡、視角多寬、看多遠」；什麼時候演到下一段由 battle/landing.gd 決定。
## 幾段連成一鏡到底（主人 2026-12-31：「可以適當的把一些鏡頭做成像是一鏡到底一樣」）：見 TAKES。同一組裡鏡頭從上一個機位一路移到下一個，不切；換組才切。
##   沿著戰艦隊伍：dawn 從隊伍旁邊的外海看三艘戰艦和船團，貼著水面滑過去 → bismarck 俾斯麥號船頭前方 → rodney 貼著船舷衝到羅德尼號前面 → nevada 方向不變，順著滑過羅德尼號的船舷，一路到內華達號前面（主人 2026-12-31：「第二艘鏡頭就不用再轉一次就順著下去就好」）。
##   海上：eye 座機開機 → inbound 聽到警報，鏡頭從座機正面繞到它背後、升起來往岸上看：敵機編隊從懸崖後面飛過來、噴火從頭上過去迎戰 → raid 兩邊散開，在沙灘上空打成一團 → chase 帶頭的轟炸機俯衝，跟著它橫過船隊前面，看它被打掉、掉進海裡 → battery 順勢轉到遠處的岸砲 → well 砲彈打中隔壁的船，鏡頭飛進座機的船艙，近失彈落在旁邊。
##   沙灘：shore 障礙物後面看船隊 → bow 往前滑到水邊，船頭撞上來。
##   下船：walk 座機迎面走下跳板 → follow 從鏡頭旁邊走過去，鏡頭跟著轉向岸上，看砲廓被炸垮 → hand 升起來接回平常的鏡頭。
## 單獨的：guns 載著戰車的登陸艇從三艘戰艦前面開過去、over 從座機頭上看砲彈落在灘頭、gate 從座機背後看跳板倒下、again 俾斯麥號第二次齊射。
## 除了 eye（主人 2026-12-29：「那個打開電源的部分我喜歡可以保留」，維持原樣）和接回平常鏡頭的那一段，都帶手持攝影的飄移（_hand_held）。

const TAKES := [["dawn", "bismarck", "rodney", "nevada"], ["eye", "inbound", "raid", "chase", "battery", "well"], ["shore", "bow"], ["walk", "follow", "hand"]]
## 從上一段的機位移過來要幾秒。沒寫的（raid、chase、follow）和上一段是同一個機位函式，本來就連著；hand 看 HAND
const MOVE := {"rodney": 2.3, "nevada": 4.6, "inbound": 0.8, "battery": 1.5, "well": 2.3, "bow": 1.8}

const NEAR := 0.3
const HAND := 1.6                # 接回平常鏡頭要幾秒
const INLAND := 215.0            # 朝岸上看的鏡頭看多遠：到懸崖為止，後面的不用畫
const RISE := 0.07               # 鏡頭抬多高：土柱衝上去要在畫面裡
const SEA := 520.0               # 朝海上看的鏡頭看多遠
const FAR := 640.0               # 看得到岬角上岸砲的鏡頭看多遠
const BACK := 48.0               # 看岸砲的鏡頭，在隔壁那艘船後面多遠
const BESIDE := 13.0             # 往座機那艘船挪多遠
## 沿著戰艦隊伍（相對俾斯麥號的船中央；+z 往岸上）：[這一段開始的位置, 每秒往哪裡移, 看哪裡, 視角]。都貼著水面仰頭看，砲口留在畫面中間偏一側，齊射的火球才會整團在畫面裡
const CLOSE := {
	"bismarck": [Vector3(-23.6, 0.8, 10.4), Vector3(1.0, 0.1, -0.35), Vector3(-9.0, 6.0, 3.4), 54.0],      # 從船頭斜前方看前面兩座雙聯裝，後面兩座的砲口在艦橋後面露出來；砲口朝畫面右邊
	"rodney": [Vector3(48.6, 1.8, 14.2), Vector3(1.0, 0.15, -0.25), Vector3(62.0, 5.2, 6.0), 50.0],      # 三座三聯裝一字排開，砲口朝畫面右邊
	"nevada": [Vector3(107.5, 1.2, 17.2), Vector3(0.9, 0.1, -0.2), Vector3(121.0, 5.6, 11.8), 52.0],      # 船頭前方：前面兩座五門一起對著鏡頭這一側噴火
	"again": [Vector3(20.5, 1.5, 10.8), Vector3(-1.1, 0.1, -0.2), Vector3(3.4, 6.2, 3.8), 58.0],      # 第二次齊射換到船尾斜後方：前面四門先打，跟著是鏡頭面前的後面四門
}
const LOWERED := Vector3(-9.8, 3.6, 1.2)      # 開場第一艘：砲管還放著的時候先看這裡，跟著砲管一起抬上去
## 開頭從哪裡滑過來：[站在哪裡, 看哪裡, 視角]。三艘戰艦一艘接一艘排到遠處，後面是船團
const DAWN := [Vector3(-66.0, 4.2, 21.0), Vector3(24.0, 6.0, -31.0), 40.0]      # 朝海上偏一點：飛過來的噴火一開始在畫面外，快滑到的時候才從右邊進來，不會黏在天上同一個地方
const SLIDE := 4.0               # 開頭最後幾秒在滑；之前黑著，停在起點
const VIA := {"nevada": Vector3(80.0, 3.4, 25.0)}      # 滑過去的路上往外拉多遠，不從砲口正前方的火雲裡穿過去
## 看空戰：[第幾秒, 離座機那艘船的中心多遠]。從座機正面（eye 停的地方）繞過它左邊、邊繞邊升，到背後往岸上看；船往前開，鏡頭留在後面；最後停在看岸砲的機位
const CRANE := [[-5.6, Vector3(-1.9, 4.6, 6.8)], [-4.9, Vector3(3.2, 5.0, 6.6)], [-4.2, Vector3(7.2, 6.0, 1.6)], [-3.5, Vector3(5.8, 7.8, -5.6)], [-2.7, Vector3(2.6, 9.4, -9.0)], [-1.3, Vector3(1.6, 10.9, -9.6)], [3.2, Vector3(1.6, 11.5, -10.0)], [5.2, Vector3(3.0, 9.0, -15.0)]]
const TURN := [-4.3, -3.0]       # 繞的時候先看著座機，從這一秒到那一秒，視線抬起來轉到敵機編隊
const DIVE := Vector3(6.8, 8.4, -9.0)         # 飛進船艙的路上經過哪裡（岸砲在 −x 那一側）：從船舷外面翻進去，不穿過後面的駕駛臺
const PAN := 2.4                 # 跟著飛機搖，每秒最多轉幾弧度：從頭上掠過的那一瞬間轉太快，手機上看會暈
const SWAY := {"dawn": 0.5, "bismarck": 0.5, "rodney": 0.5, "nevada": 0.6, "again": 0.7, "inbound": 0.7, "raid": 0.9, "chase": 1.1, "guns": 0.8, "over": 1.2, "battery": 0.7, "well": 1.5, "shore": 1.0, "bow": 1.0, "gate": 1.4, "walk": 1.0, "follow": 0.8}      # 手持飄移多大

var landing: Landing
var cam: Camera3D
var _t := 0.0                    # 這一段演了幾秒
var _clock := 0.0
var _scene := ""
var _before := ""                # 同一鏡的上一段（這一段是切過來的就是空的）
var _long := 0.0                 # 上一段演了幾秒
var _mark := Vector3.ZERO        # 這一鏡開始時的基準點
var _around := Vector3.INF       # 從障礙物後面滑到水邊，要從哪裡繞過去
var _way := 0.0                  # 岸砲那個鏡頭朝哪個方位看
var _crane: Array = []
var _aim := Vector3.ZERO         # 跟著飛機搖的鏡頭看哪裡
var _faced := Vector3.ZERO       # 上一幀朝哪個方向看
var _sway := 0.0
var _from := Transform3D()
var _from_fov := 40.0

## 這兩段是不是同一鏡
static func joined(a: String, b: String) -> bool:
	return TAKES.any(func(t: Array) -> bool: return a in t and b in t)

## 這幾段加起來幾秒
static func seconds(scenes: Array) -> float:
	var sum := 0.0
	for s: Array in Landing.SCENES:
		sum += s[1] if s[0] in scenes else 0.0
	return sum

func cut(scene: String) -> void:
	_before = _scene if LandingCams.joined(_scene, scene) else ""
	_long = _t
	_scene = scene
	_t = 0.0
	cam = landing.battle.view.camera
	cam.near = NEAR
	if scene == "hand":
		_from = cam.global_transform
		_from_fov = cam.fov
	if _before != "":
		return
	var c := landing.craft.position
	_sway = SWAY.get(scene, 0.0)
	if Warships.CLOSE_UPS.has(scene):
		_mark = Vector3(c.x, 0, MapGeo.shore(c.x)) + Warships.CLOSE
	match scene:
		"guns": _mark = Vector3(c.x, 0, c.z)
		"eye":
			_from_the_sea()
			var done: float = LandingCams.seconds(["raid", "chase"]) + MOVE.battery      # 敵機一落海就開始轉向岸砲，轉到的時候剛好停在這裡
			_crane = CRANE + [[done, _mark], [done + 1.0, _mark]]
		"shore": _mark = _behind_gate(c.x)

func frame(scene: String, dt: float) -> void:
	_t += dt
	_clock += dt
	_sway = move_toward(_sway, SWAY.get(scene, 0.0), dt)
	if scene == "hand":                # 滑到平常的位置
		landing.battle.rig._process(dt)
		var k := LandingCams._ease(_t / HAND)
		var goal := cam.fov
		cam.global_transform = _from.interpolate_with(cam.global_transform, k)
		cam.fov = lerpf(_from_fov, goal, k)
		cam.near = lerpf(NEAR, 2.0, k)
		cam.far = lerpf(INLAND, PixelView.FAR, k)
		return
	var to := _shot(scene, _t, dt)
	var long: float = MOVE.get(scene, 0.0)
	if _before != "" and _t < long:
		var from := _shot(_before, _long + _t, dt)
		var s := LandingCams._ease(_t / long)
		var a: Transform3D = from[0]
		var b: Transform3D = to[0]
		var at := a.origin.lerp(b.origin, s)
		var via := _by_way_of(scene)
		if via != Vector3.INF:
			at = a.origin.lerp(via, s).lerp(via.lerp(b.origin, s), s)
		var was := a.basis.get_euler()      # 上下、左右、歪多少分開轉：混在一起轉，海平面會斜
		var goal := b.basis.get_euler()
		to = [Transform3D(Basis.from_euler(Vector3(lerpf(was.x, goal.x, s), lerp_angle(was.y, goal.y, s), lerp_angle(was.z, goal.z, s))), at), lerpf(from[1], to[1], s), maxf(from[2], to[2])]
	cam.global_transform = to[0]
	cam.fov = to[1]
	cam.far = to[2]
	if Game.settings.get("shk", true):
		_hand_held(_sway)

static func _ease(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * k * (k * (k * 6.0 - 15.0) + 10.0)

func _by_way_of(scene: String) -> Vector3:
	if scene == "well":
		return landing.craft.position + DIVE * Vector3(-landing.fire.side(), 1, 1)
	if scene == "bow":
		return _around
	return _mark + VIA[scene] if VIA.has(scene) else Vector3.INF

## 這一段第 t 秒的機位：[位置與方向, 視角, 看多遠]
func _shot(scene: String, t: float, dt: float) -> Array:
	var c := landing.craft
	var p := landing.player.pos
	var level := c.position * Vector3(1, 0, 1)
	match scene:
		"bismarck", "rodney", "nevada", "again":
			var shot: Array = CLOSE[scene]
			var at: Vector3 = shot[2]
			if scene == Warships.RAISED:
				at = LOWERED.lerp(at, smoothstep(0.1, 1.2, t))
			return _look(_mark + shot[0] + shot[1] * t + Vector3(0, sin(t * 1.3) * 0.06, 0), _mark + at, shot[3], SEA)
		"dawn":                        # 滑到俾斯麥號船頭斜前方，最後的位置、快慢剛好接上下一段
			var near: Array = CLOSE.bismarck
			var late := t - LandingCams.seconds(["dawn"])
			var s := smoothstep(0.0, 1.0, clampf(1.0 + late / SLIDE, 0.0, 1.0))
			return _look(_mark + (DAWN[0] as Vector3).lerp(near[0], s) + near[1] * late + Vector3(0, sin(late * 1.3) * 0.06, 0), _mark + (DAWN[1] as Vector3).lerp(LOWERED, s), lerpf(DAWN[2], near[3], s), SEA)
		"guns":                        # 長鏡頭從水面往外海看：座機的登陸艇從鏡頭前面掠過去，戰艦在後面一艘接一艘開火
			return _look(_mark + Vector3(-15.5, 8.6, 36.0), _mark + Vector3(-17.5, 4.4, 0.0), 30.0, SEA)
		"over":                        # 站在船艙後面的高處，從座機頭上看整片灘頭：三艘戰艦各打的那一座都在畫面裡。聽到呼嘯先抬頭，看著砲彈從頭上過去，再跟著低頭看它們一艘接一艘落在岸上
			var down := smoothstep(0.95, 1.75, t)
			return _look(c.transform * Vector3(0.0, 5.9, -7.6), c.transform * Vector3(0.0, lerpf(15.0, 7.2, down), 30.0), lerpf(42.0, 28.0, down), 620.0)
		"eye":                         # 座機正面近看，背景是船尾和海：感測鏡片閃兩下亮起來
			return _tilt(_look(c.transform * Vector3(-1.9, 4.6, 8.6 - t * 0.4), p + Vector3(0, 4.2, 0), 38.0, FAR), -c.rotation.z * 0.7)
		"inbound", "raid", "chase":    # 繞到座機背後，先用長鏡頭看遠遠飛過來的編隊，噴火迎上去時放寬看整片空戰，再咬住俯衝下來的那一架：橫過船隊前面，跟到它掉進海裡
			var now := landing.raid.clock
			var eye := level + LandingFlight.along(now, _crane)
			var spot := landing.raid.focus()
			if now < TURN[1]:
				var head := (p + Vector3(0, 4.2, 0) - eye).normalized()
				_faced = head.slerp((spot - eye).normalized(), LandingCams._ease((now - TURN[0]) / (TURN[1] - TURN[0])))
				_aim = eye + _faced * eye.distance_to(spot)
				return _look(eye, _aim, lerpf(lerpf(38.0, 46.0, smoothstep(-5.6, -4.6, now)), 32.0, smoothstep(-4.2, TURN[1], now)), FAR)
			var was := _faced
			var to := _aim.lerp(spot, 1.0 - exp(-dt * 16.0)) - eye
			var turn := was.angle_to(to)
			_aim = eye + (to if turn <= PAN * dt else was.slerp(to.normalized(), PAN * dt / turn) * to.length())
			_faced = (_aim - eye).normalized()
			var wide := lerpf(lerpf(lerpf(32.0, 52.0, smoothstep(-2.7, -1.0, now)), 63.0, smoothstep(1.0, 2.1, now)), 44.0, smoothstep(2.8, 4.2, now))
			return _look(eye, _aim, lerpf(wide, 27.0, smoothstep(5.0, 6.2, now)), FAR)
		"battery":                     # 從後面一艘船上往前看：座機的船、隔壁的船、遠處岬角上的岸砲都在同一個畫面裡，砲彈從砲口一路飛到面前。鏡頭跟著船隊走
			var eye := level + _mark + Vector3(0, sin(t * 1.1) * 0.12, -t * 0.35)
			return _look(eye, eye + Vector3(sin(_way), 0.045, cos(_way)) * 100.0, 26.0, FAR)
		"well":                        # 船艙最後面，從座機背後看跳板；船被推歪，鏡頭跟著歪。站到岸砲的另一側，座機才不會擋住飛過來的砲彈
			var s := landing.fire.side()
			return _tilt(_look(c.transform * Vector3(-1.9 * s, 3.3, -4.3), c.transform * Vector3(2.2 * s, 4.2, 6.0), 64.0, FAR), -c.rotation.z * 0.4)
		"shore":                       # 沙灘上、障礙物後方往海上看
			return _look(_mark + Vector3(0, 1.45, 0), Vector3(lerpf(c.position.x, _mark.x, 0.12), 2.4, c.position.z), 33.0, SEA)
		"bow":                         # 船頭側面，看著它撞上沙灘
			var b := landing.berth_z() + LandingCraft.BOW
			return _look(Vector3(c.position.x + 8.8, 1.55 + maxf(0.0, Gfx.height(c.position.x + 8.8, b + 6.5)), b + 6.5), Vector3(c.position.x + 0.6, 2.2, b - 2.6), 46.0, SEA)
		"gate":                        # 蹲在座機後面，從兩條腿中間看跳板倒下去：灘頭這時候才整個露出來
			return _look(c.transform * Vector3(0.25, 1.35, -1.9 + t * 0.25), c.transform * Vector3(0.0, 2.3, 9.0), 60.0, INLAND)
		_:
			return _ashore(c, p, t if scene == "walk" else _long + t)

## 下船，t＝走下來幾秒：鏡頭低低地站在跳板旁邊，座機迎面走來、從旁邊走過去；鏡頭跟著轉，邊退邊抬高，看前面那座砲廓先被夾住、再直接命中
func _ashore(c: LandingCraft, p: Vector3, t: float) -> Array:
	var to := landing.navy.last()
	var side := signf(to.pos.x - c.position.x) if to else -1.0      # 站在目標那一側，座機才不會剛好擋住它
	var past := smoothstep(0.7, 3.8, t)
	var b := landing.berth_z() + LandingCraft.BOW
	var eye := Vector3(c.position.x + 5.2 * side, 0, b + lerpf(6.5, -3.0, past))
	eye.y = maxf(0.0, Gfx.height(eye.x, eye.z)) + lerpf(1.0, 3.0, past)
	var at := p + Vector3(0, 3.1, 0) - eye
	var way := atan2(at.x, at.z)
	var up := at.y / Vector2(at.x, at.z).length()
	if to:                             # 走過去之後，往砲廓那邊帶；往座機那邊收一點，兩個都在畫面裡
		var turn := smoothstep(1.6, 3.7, t)
		way = lerp_angle(way, atan2(to.pos.x - eye.x, to.pos.z - eye.z) * 0.62, turn)
		up = lerpf(up, RISE, turn)
	return _look(eye, eye + Vector3(sin(way), up, cos(way)) * 100.0, lerpf(46.0, 42.0, past), lerpf(SEA, INLAND + 60.0, past))

## 手持攝影：平常慢慢飄（幾個不成倍數的頻率疊起來，看不出規律），爆炸、砲聲傳到的時候抖一下。系統設定關掉震動就完全不晃
func _hand_held(sway: float) -> void:
	var w := sway * 0.0055
	var k: float = landing.battle.rig.shake      # 這時平常的鏡頭停著，震動在這裡處理
	cam.rotate_object_local(Vector3.RIGHT, w * (sin(_clock * 1.7) + 0.6 * sin(_clock * 2.9 + 1.0) + 0.3 * sin(_clock * 7.3)) + randf_range(-k, k) * 0.03)
	cam.rotate_object_local(Vector3.UP, w * (sin(_clock * 1.3 + 2.0) + 0.6 * sin(_clock * 3.1) + 0.3 * sin(_clock * 6.1 + 0.5)) + randf_range(-k, k) * 0.03)
	cam.rotate_object_local(Vector3.BACK, w * 0.8 * sin(_clock * 1.1 + 0.7) + randf_range(-k, k) * 0.02)
	cam.position += Vector3(randf_range(-k, k), randf_range(-k, k), 0.0) * 0.2

## 岸砲那個鏡頭的位置：從岸砲往隔壁那艘船拉一條線，站在線的後面、往座機那艘船挪一點。這樣岸砲會落在兩艘船中間，誰都不擋誰。
## 鏡頭轉過去之前就要知道停在哪裡，所以照那時候船會開到的地方算
func _from_the_sea() -> void:
	var c := landing.craft.position
	var ahead := Vector3(0, 0, CraftRun.CRUISE * LandingCams.seconds(["eye", "inbound", "raid", "chase"]))
	c += ahead
	var other: Vector3 = landing.fire.victim.craft.position + ahead if landing.fire.victim else c + Vector3(27.0 * landing.fire.side(), 0, -7.0)
	var gun: Vector3 = landing.fire.guns[0].pos if not landing.fire.guns.is_empty() else c + Vector3(140.0 * landing.fire.side(), 0, 210.0)
	var line := Vector3(other.x - gun.x, 0, other.z - gun.z).normalized()
	var aside := Vector3(line.z, 0, -line.x)
	aside *= signf(aside.dot(c - other))
	var eye := other + line * BACK + aside * BESIDE
	_mark = Vector3(eye.x - c.x, 4.6, eye.z - c.z)
	var own := atan2(c.x - eye.x, c.z - eye.z)
	_way = own + angle_difference(own, atan2(other.x - eye.x, other.z - eye.z)) * 0.5

func handed() -> bool:
	return _t >= HAND

func _look(eye: Vector3, at: Vector3, fov: float, far: float) -> Array:
	return [Transform3D(Basis(), eye).looking_at(at), fov, far]

func _tilt(shot: Array, by: float) -> Array:
	shot[0] = (shot[0] as Transform3D).rotated_local(Vector3.BACK, by)
	return shot

## 這座門離航道的距離合不合用（越小越好）。擋在中彈那艘船那一側的先不要：燒起來的船要看得到
func _off(dx: float) -> float:
	return absf(absf(dx) - 9.0) + (6.0 if signf(dx) == landing.fire.side() else 0.0)

## 岸上的機位：躲在一座比利時門後面，門框在畫面一側，海面和船隊從旁邊露出來。沒有門就直接站在沙灘上
func _behind_gate(x: float) -> Vector3:
	var map: GameMap = landing.battle.map
	var z := MapGeo.shore(x) + 22.0
	var best := Vector3.INF
	for i in map.props_near(x, z, 2):
		var info: Dictionary = map.prop_info[i]
		if map.props[i] == null or info.kind != "brick" or absf(info.z - z) > 8.0:
			continue
		if best == Vector3.INF or _off(info.x - x) < _off(best.x - x):
			best = Vector3(info.x, 0, info.z)
	var eye := Vector3(x + 8.0, 0, z + 6.0)
	_around = Vector3.INF
	if best != Vector3.INF:
		var away := Vector3(best.x - x, 0, best.z - landing.berth_z()).normalized()
		var side := Vector3(away.z, 0, -away.x) * (-1.0 if best.x > x else 1.0)      # 往航道那一側挪，門才不會擋住船
		eye = best + away * 6.2 + side * 2.8
		_around = best + side * 8.5 + away * 1.5
		_around.y = Gfx.height(_around.x, _around.z) + 1.5
	eye.y = Gfx.height(eye.x, eye.z)
	return eye
