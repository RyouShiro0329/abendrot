class_name LandingCams
extends RefCounted
## 搶灘過場的鏡頭。每個鏡頭一個函式，只決定「站哪裡、看哪裡、視角多寬、看多遠」；什麼時候換鏡頭由 battle/landing.gd 決定。
## bismarck、rodney、nevada、fire（內華達號開火）三艘戰艦輪流的砲塔近景、guns 載著戰車的登陸艇從三艘戰艦前面開過去、over 從座機頭上看砲彈落在灘頭、eye 座機開機、raid 敵機迎面掃射、chase 跟拍噴火把牠打下來、battery 從海上看遠處的岸砲打過來、well 艙裡看著砲彈落在船邊、
## shore 障礙物後面看船隊、bow 船頭撞上沙灘、gate 從座機背後看跳板倒下、again 俾斯麥號第二次齊射的近景、walk 下船、follow 從船艙看岸上的砲廓被炸垮、hand 接回平常的鏡頭。
## 除了 eye（主人 2026-12-29：「那個打開電源的部分我喜歡可以保留」，維持原樣）和接回平常鏡頭的那一段，都帶手持攝影的飄移（_hand_held）。

const NEAR := 0.3
const HAND := 1.6                # 接回平常鏡頭要幾秒
const INLAND := 215.0            # 朝岸上看的鏡頭看多遠：到懸崖為止，後面的不用畫
const ASIDE := 1.9               # 鏡頭離船中線多遠（船舷內側 2.72）
const RISE := 0.07               # 鏡頭抬多高：土柱衝上去要在畫面裡
const SEA := 520.0               # 朝海上看的鏡頭看多遠
const FAR := 640.0               # 看得到岬角上岸砲的鏡頭看多遠
const BACK := 48.0               # 看岸砲的鏡頭，在隔壁那艘船後面多遠
const BESIDE := 13.0             # 往座機那艘船挪多遠
## 戰艦近景（相對那艘船的船中央；+z 往岸上）：[鏡頭開始的位置, 每秒往哪裡移, 先看哪裡, 砲管抬起來之後看哪裡, 視角]。
## 都貼著水面仰頭看，鏡頭跟著砲管一起抬上去，砲口留在畫面中間偏一側，齊射的火球才會整團在畫面裡；另一側空出來，看得到隊伍裡的另一艘
const CLOSE := {
	"bismarck": [Vector3(-23.6, 0.8, 10.4), Vector3(1.0, 0.1, -0.35), Vector3(-9.8, 3.6, 1.2), Vector3(-9.0, 6.0, 3.4), 54.0],      # 從船頭斜前方看前面兩座雙聯裝，後面兩座的砲口在艦橋後面露出來；砲口朝畫面右邊
	"rodney": [Vector3(-17.4, 1.8, 11.2), Vector3(1.0, 0.15, -0.25), Vector3(-5.2, 3.4, 1.0), Vector3(-4.0, 5.2, 3.0), 50.0],      # 三座三聯裝一字排開，砲口朝畫面右邊
	"fire": [Vector3(-20.5, 1.2, 9.2), Vector3(0.9, 0.1, -0.2), Vector3(-7.4, 3.4, 1.4), Vector3(-7.0, 5.6, 3.8), 52.0],      # 船頭前方：砲管抬起來，前面兩座五門一起對著鏡頭這一側噴火
	"again": [Vector3(20.5, 1.5, 10.8), Vector3(-1.1, 0.1, -0.2), Vector3(5.0, 3.6, 2.0), Vector3(3.4, 6.2, 3.8), 58.0],      # 第二次齊射換到船尾斜後方：前面四門先打，跟著是鏡頭面前的後面四門
	"nevada": [Vector3(1.2, 2.2, 9.4), Vector3(-0.9, 0.2, -0.3), Vector3(-9.0, 2.8, 1.6), Vector3(-8.6, 4.9, 3.0), 50.0],      # 從船舯往船頭看：前面三聯裝、後面雙聯裝，上一艘在船頭前方
}
const SWAY := {"bismarck": 0.5, "rodney": 0.5, "nevada": 0.6, "fire": 0.6, "again": 0.7, "raid": 1.3, "chase": 1.1, "guns": 0.8, "over": 1.2, "battery": 0.7, "well": 1.5, "shore": 1.0, "bow": 1.0, "gate": 1.4, "walk": 1.0, "follow": 0.8}      # 手持飄移多大

var landing: Landing
var cam: Camera3D
var _t := 0.0                    # 這個鏡頭演了幾秒
var _clock := 0.0
var _mark := Vector3.ZERO        # 這個鏡頭開始時的基準點
var _way := 0.0                  # 岸砲那個鏡頭朝哪個方位看
var _aim := Vector3.ZERO         # 跟著飛機搖的鏡頭看哪裡
var _from := Transform3D()
var _from_fov := 40.0

func cut(scene: String) -> void:
	_t = 0.0
	cam = landing.battle.view.camera
	cam.near = NEAR
	var c := landing.craft.position
	if Warships.CLOSE_UPS.has(scene):
		_mark = Vector3(c.x, 0, MapGeo.shore(c.x)) + Warships.CLOSE
	match scene:
		"guns": _mark = Vector3(c.x, 0, c.z)
		"battery": _from_the_sea()
		"shore": _mark = _behind_gate(c.x)
		"hand":
			_from = cam.global_transform
			_from_fov = cam.fov

func frame(scene: String, dt: float) -> void:
	_t += dt
	_clock += dt
	var c := landing.craft
	var p := landing.player.pos
	match scene:
		"bismarck", "rodney", "nevada", "fire", "again":
			var up := smoothstep(0.1, 1.2, _t)
			var shot: Array = CLOSE[scene]
			_look(_mark + shot[0] + shot[1] * _t + Vector3(0, sin(_t * 1.3) * 0.06, 0), _mark + (shot[2] as Vector3).lerp(shot[3], up), shot[4], SEA)
		"guns":                        # 長鏡頭從水面往外海看：座機的登陸艇從鏡頭前面掠過去，戰艦在後面一艘接一艘開火
			_look(_mark + Vector3(-15.5, 8.6, 36.0), _mark + Vector3(-17.5, 4.4, 0.0), 30.0, SEA)
		"over":                        # 站在船艙後面的高處，從座機頭上看整片灘頭：三艘戰艦各打的那一座都在畫面裡。聽到呼嘯先抬頭，看著砲彈從頭上過去，再跟著低頭看它們一艘接一艘落在岸上
			var down := smoothstep(0.95, 1.75, _t)
			_look(c.transform * Vector3(0.0, 5.9, -7.6), c.transform * Vector3(0.0, lerpf(15.0, 7.2, down), 30.0), lerpf(42.0, 28.0, down), 620.0)
		"raid":                        # 船尾後面低低地往岸上看：兩架敵機從懸崖後面冒出來，一路衝到頭上，彈著在水面上跟著走過來
			var foe := landing.raid.ravens[0].node.global_position
			var eye := c.position * Vector3(1, 0, 1) + Vector3(-5.4, 3.4, -15.5 + _t * 0.5)
			var way := (foe - eye).normalized()
			way.y = minf(way.y, 0.36)
			_look(eye, eye + way.lerp(Vector3(0.05, 0.1, 1.0), 0.4) * 100.0, 48.0, FAR)
		"chase":                       # 船頭前面回頭往海上看，跟著敵機搖過去：噴火從右邊切進來咬住它，打到它掉進海裡
			var spot := landing.raid.focus()
			_aim = spot if _t <= dt else _aim.lerp(spot, 1.0 - exp(-dt * 7.0))
			_look(c.position * Vector3(1, 0, 1) + Vector3(-5.0, 3.6, 12.0), _aim, lerpf(42.0, 26.0, smoothstep(3.9, 4.8, landing.raid.clock)), FAR)
		"eye":                         # 座機正面近看，背景是船尾和海：感測鏡片閃兩下亮起來
			_look(c.transform * Vector3(-1.9, 4.6, 8.6 - _t * 0.4), p + Vector3(0, 4.2, 0), 38.0, SEA)
			cam.rotate_object_local(Vector3.BACK, -c.rotation.z * 0.7)
		"battery":                     # 從後面一艘船上往前看：座機的船、隔壁的船、遠處岬角上的岸砲都在同一個畫面裡，砲彈從砲口一路飛到面前。鏡頭跟著船隊走，整段不切
			var eye := c.position * Vector3(1, 0, 1) + _mark + Vector3(0, sin(_t * 1.1) * 0.12, -_t * 0.35)
			_look(eye, eye + Vector3(sin(_way), 0.045, cos(_way)) * 100.0, 26.0, FAR)
		"well":                        # 船艙最後面，從座機背後看跳板；船被推歪，鏡頭跟著歪
			var s := landing.fire.side()           # 站到岸砲的另一側，座機才不會擋住飛過來的砲彈
			_look(c.transform * Vector3(-1.9 * s, 3.3, -4.3), c.transform * Vector3(2.2 * s, 4.2, 6.0), 64.0, FAR)
			cam.rotate_object_local(Vector3.BACK, -c.rotation.z * 0.4)
		"shore":                       # 沙灘上、障礙物後方往海上看
			_look(_mark + Vector3(0, 1.45, 0), Vector3(lerpf(c.position.x, _mark.x, 0.12), 2.4, c.position.z), 33.0, SEA)
		"bow":                         # 船頭側面，看著它撞上沙灘
			var b := landing.berth_z() + LandingCraft.BOW
			_look(Vector3(c.position.x + 8.8, 1.55 + maxf(0.0, Gfx.height(c.position.x + 8.8, b + 6.5)), b + 6.5), Vector3(c.position.x + 0.6, 2.2, b - 2.6), 46.0, SEA)
		"gate":                        # 蹲在座機後面，從兩條腿中間看跳板倒下去：灘頭這時候才整個露出來
			_look(c.transform * Vector3(0.25, 1.35, -1.9 + _t * 0.25), c.transform * Vector3(0.0, 2.3, 9.0), 60.0, INLAND)
		"walk":                        # 低角度，面對走下跳板的座機往後退；左邊讓出一片海，看得到戰艦第二次齊射
			var z := maxf(p.z + 9.5, landing.berth_z() + LandingCraft.BOW + 7.0)
			_look(Vector3(p.x - 5.2, maxf(0.0, Gfx.height(p.x - 5.2, z)) + 1.0, z), p + Vector3(-2.2, 3.1, 0), 46.0, SEA)
		"hand":                        # 從艙內往外看座機踏上沙灘，再滑到平常的位置
			landing.battle.rig._process(dt)
			var s := clampf(_t / HAND, 0.0, 1.0)
			s = s * s * (3.0 - 2.0 * s)
			var goal := cam.fov
			cam.global_transform = _from.interpolate_with(cam.global_transform, s)
			cam.fov = lerpf(_from_fov, goal, s)
			cam.near = lerpf(NEAR, 2.0, s)
			cam.far = lerpf(INLAND, PixelView.FAR, s)
		"follow":                      # 接手前：從船艙裡看著座機走出去，艦砲從頭上飛過，剛才打遠的那座砲廓先被夾住、再直接命中
			_ashore(c, p)
	if scene != "hand" and Game.settings.get("shk", true):
		_hand_held(SWAY.get(scene, 0.0))

## 看岸上的砲廓挨打：鏡頭靠到船艙裡目標那一側，座機才不會剛好擋住它；方位往座機那邊收一點，兩個都在畫面裡
func _ashore(c: LandingCraft, p: Vector3) -> void:
	var to := landing.navy.last()
	var eye := c.position + Vector3(ASIDE, 3.9, 0.5)
	var at := p + Vector3(0, 2.6, 5.0)
	if to:
		eye.x = c.position.x + ASIDE * signf(to.pos.x - c.position.x)
		var way := atan2(to.pos.x - eye.x, to.pos.z - eye.z) * 0.62
		at = eye + Vector3(sin(way), RISE, cos(way)) * 100.0
	_look(eye, at, 38.0, INLAND + 60.0)

## 手持攝影：平常慢慢飄（幾個不成倍數的頻率疊起來，看不出規律），爆炸、砲聲傳到的時候抖一下。系統設定關掉震動就完全不晃
func _hand_held(sway: float) -> void:
	var w := sway * 0.0055
	var k: float = landing.battle.rig.shake      # 這時平常的鏡頭停著，震動在這裡處理
	cam.rotate_object_local(Vector3.RIGHT, w * (sin(_clock * 1.7) + 0.6 * sin(_clock * 2.9 + 1.0) + 0.3 * sin(_clock * 7.3)) + randf_range(-k, k) * 0.03)
	cam.rotate_object_local(Vector3.UP, w * (sin(_clock * 1.3 + 2.0) + 0.6 * sin(_clock * 3.1) + 0.3 * sin(_clock * 6.1 + 0.5)) + randf_range(-k, k) * 0.03)
	cam.rotate_object_local(Vector3.BACK, w * 0.8 * sin(_clock * 1.1 + 0.7) + randf_range(-k, k) * 0.02)
	cam.position += Vector3(randf_range(-k, k), randf_range(-k, k), 0.0) * 0.2

## 岸砲那個鏡頭的位置：從岸砲往隔壁那艘船拉一條線，站在線的後面、往座機那艘船挪一點。這樣岸砲會落在兩艘船中間，誰都不擋誰
func _from_the_sea() -> void:
	var c := landing.craft.position
	var other: Vector3 = landing.fire.victim.craft.position if landing.fire.victim else c + Vector3(27.0 * landing.fire.side(), 0, -7.0)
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

func _look(eye: Vector3, at: Vector3, fov: float, far: float) -> void:
	cam.fov = fov
	cam.far = far
	cam.look_at_from_position(eye, at)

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
	if best != Vector3.INF:
		var away := Vector3(best.x - x, 0, best.z - landing.berth_z()).normalized()
		var side := Vector3(away.z, 0, -away.x) * (-1.0 if best.x > x else 1.0)      # 往航道那一側挪，門才不會擋住船
		eye = best + away * 6.2 + side * 2.8
	eye.y = Gfx.height(eye.x, eye.z)
	return eye
