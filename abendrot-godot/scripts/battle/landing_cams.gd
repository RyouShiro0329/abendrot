class_name LandingCams
extends RefCounted
## 搶灘過場的鏡頭。每個鏡頭一個函式，只決定「站哪裡、看哪裡、視角多寬、看多遠」；什麼時候換鏡頭由 battle/landing.gd 決定。
## 開戰前演講：train 沿著戰艦側舷走，主砲轉向岸上、armada 登陸艇船隊、stand 座機站在艙裡、coast 船隊前方的海岸。
## 開打：turret 砲塔特寫、guns 登陸艇掠過而戰艦在後面齊射、over 越過座機肩膀看灘頭、eye 座機開機、battery 岸砲還擊、well 近失彈、
## shore 障礙物後面看船隊、bow 船頭撞上沙灘、gate 從座機背後看跳板倒下、walk 下船（背後的戰艦第二次齊射）、follow 從船艙看岸上的砲廓被炸垮、hand 接回平常的鏡頭。
## 除了 eye（主人 2026-12-29：「那個打開電源的部分我喜歡可以保留」，維持原樣）和接回平常鏡頭的那一段，都帶手持攝影的飄移（_hand_held）。

const NEAR := 0.3
const HAND := 1.6                # 接回平常鏡頭要幾秒
const INLAND := 215.0            # 朝岸上看的鏡頭看多遠：到懸崖為止，後面的不用畫
const ASIDE := 1.9               # 鏡頭離船中線多遠（船舷內側 2.72）
const RISE := 0.07               # 鏡頭抬多高：土柱衝上去要在畫面裡
const SEA := 520.0               # 朝海上看的鏡頭看多遠
const SWAY := {"train": 0.6, "armada": 0.7, "stand": 1.0, "coast": 1.1, "turret": 0.5, "guns": 0.8, "over": 1.2, "battery": 0.7, "well": 1.5, "shore": 1.0, "bow": 1.0, "gate": 1.4, "walk": 1.0, "follow": 0.8}      # 手持飄移多大

var landing: Landing
var cam: Camera3D
var gate_side := 0.0             # 岸上那個鏡頭，前景的門在航道哪一側（1＝+x）；中彈的船要挑另一側的，才看得到
var _t := 0.0                    # 這個鏡頭演了幾秒
var _clock := 0.0
var _mark := Vector3.ZERO        # 這個鏡頭開始時的基準點
var _aim := Vector3.ZERO         # 岸砲那個鏡頭看的地方
var _from := Transform3D()
var _from_fov := 40.0

func cut(scene: String) -> void:
	_t = 0.0
	cam = landing.battle.view.camera
	cam.near = NEAR
	var c := landing.craft.position
	match scene:
		"train", "turret": _mark = Vector3(c.x, 0, MapGeo.shore(c.x)) + Warships.CLOSE
		"guns": _mark = Vector3(c.x, 0, c.z)
		"battery": _under_barrel()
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
		"train":                       # 貼著俾斯麥號的側舷往船頭走，前面兩座主砲塔慢慢轉過來對著岸上（也就是對著鏡頭這邊）
			var on := smoothstep(0.0, 1.0, _t / 11.5)
			_look(_mark + Vector3(lerpf(-9.0, 13.0, on), 2.6 + sin(_t * 1.1) * 0.08, 17.5), _mark + Vector3(lerpf(1.0, 13.5, on), 3.4, 0.0), 44.0, SEA)
		"armada":                      # 跟著船隊一起往前，回頭看：登陸艇一波接一波，戰艦在後面
			_look(c.position + Vector3(18.0, 12.0 - _t * 0.3, 32.0), c.position + Vector3(-1.0, 1.0, -30.0), 40.0, SEA)
		"stand":                       # 從旁邊跟著船走：座機站在艙裡，感測鏡片是暗的，後面是並排的船和海
			_look(c.position + Vector3(-11.5 + _t * 0.25, 3.3, 7.5 - _t * 0.45), p + Vector3(0.6, 3.1, 0.0), 40.0, SEA)
		"coast":                       # 從船隊後面往前看：每一艘都朝同一片海岸開
			_look(c.position + Vector3(7.0, 8.0, -40.0 + _t * 0.5), c.position + Vector3(1.5, 4.6, 60.0), 40.0, 480.0)
		"turret":                      # 貼著水面，仰頭看俾斯麥號前面兩座砲塔：鏡頭跟著砲管一起抬上去，砲口留在畫面中間偏左，齊射的火球才會整團在畫面裡
			var up := smoothstep(0.3, 1.8, _t)
			_look(_mark + Vector3(22.5 - _t * 0.3, 0.9 + sin(_t * 1.3) * 0.06, 9.6), _mark + Vector3(lerpf(9.8, 9.0, up), lerpf(3.6, 6.0, up), lerpf(1.2, 3.4, up)), 54.0, 420.0)
		"guns":                        # 長鏡頭從水面往外海看：座機的登陸艇從鏡頭前面掠過去，戰艦在後面一艘接一艘開火
			_look(_mark + Vector3(9.5, 1.5, 33.0), _mark + Vector3(7.2, 3.4, 0.0), 27.0, SEA)
		"over":                        # 站在船艙後面，越過座機肩膀看灘頭。聽到呼嘯先抬頭，看著砲彈從頭上過去，再跟著低頭看它們落在岸上
			var down := smoothstep(0.95, 1.75, _t)
			var to := landing.navy.first()     # 要打的砲廓在哪一側，就從座機的那一側看出去，才不會被它擋住；低頭時順便轉過去一點
			var off := (to.pos.x - c.position.x) / (to.pos.z - c.position.z) * 30.0 if to else 0.0
			var side := -1.0 if off < 0.0 else 1.0
			_look(c.transform * Vector3(2.5 * side, 5.2, -6.6), c.transform * Vector3(lerpf(-0.4 * side, off * 0.6, down), lerpf(12.0, 6.3, down), 30.0), lerpf(44.0, 34.0, down), 400.0)
		"eye":                         # 座機正面近看，背景是船尾和海：感測鏡片閃兩下亮起來
			_look(c.transform * Vector3(-1.9, 4.6, 8.6 - _t * 0.4), p + Vector3(0, 4.2, 0), 38.0, SEA)
			cam.rotate_object_local(Vector3.BACK, -c.rotation.z * 0.7)
		"battery":                     # 岸砲：貼在砲口旁邊仰頭看，砲管從鏡頭邊上伸過去。一開火整個畫面都是火和煙，下一個畫面就是水柱
			_look(_mark, _aim, 52.0, INLAND)
		"well":                        # 船艙最後面，從座機背後看跳板；船被推歪，鏡頭跟著歪
			_look(c.transform * Vector3(1.9, 3.3, -4.3), c.transform * Vector3(-0.7, 3.5, 6.0), 64.0, INLAND)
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
		"follow":                      # 接手前：從船艙裡看著座機走出去，艦砲從頭上飛過，另一側的砲廓先被夾住、再直接命中
			_ashore(c, p)
	if scene != "hand" and Game.settings.get("shk", true):
		_hand_held(SWAY.get(scene, 0.0))

## 看岸上的砲廓挨打：鏡頭靠到船艙裡目標那一側，座機才不會剛好擋住它；方位往座機那邊收一點，兩個都在畫面裡
func _ashore(c: LandingCraft, p: Vector3) -> void:
	var to := landing.navy.second()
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

## 岸砲那個鏡頭的位置：砲口斜前方、比砲管低一點，回頭仰看砲口和後面黑洞洞的射口
func _under_barrel() -> void:
	var b: EnemyAI.Brain = landing.battle.ai.brain(landing._gun)
	var mouth := b.muzzle.global_position
	var dir := GunLay.bore(b.muzzle)
	dir = Vector3(dir.x, 0, dir.z).normalized()
	var side := Vector3(dir.z, 0, -dir.x)      # 靠海（-z）那一側
	if side.z > 0.0:
		side = -side
	_mark = mouth + dir * 3.6 + side * 1.5
	_mark.y = maxf(mouth.y - 0.55, Gfx.height(_mark.x, _mark.z) + 0.5)
	_aim = mouth - dir * 2.0 - side * 0.5 + Vector3(0, 0.35, 0)

func handed() -> bool:
	return _t >= HAND

func _look(eye: Vector3, at: Vector3, fov: float, far: float) -> void:
	cam.fov = fov
	cam.far = far
	cam.look_at_from_position(eye, at)

## 岸上的機位：躲在一座比利時門後面，門框在畫面一側，海面和船隊從旁邊露出來。沒有門就直接站在沙灘上
func _behind_gate(x: float) -> Vector3:
	var map: GameMap = landing.battle.map
	var z := MapGeo.shore(x) + 22.0
	var best := Vector3.INF
	for i in map.props_near(x, z, 2):
		var info: Dictionary = map.prop_info[i]
		if map.props[i] == null or info.kind != "brick" or absf(info.z - z) > 8.0:
			continue
		if best == Vector3.INF or absf(absf(info.x - x) - 9.0) < absf(absf(best.x - x) - 9.0):
			best = Vector3(info.x, 0, info.z)
	var eye := Vector3(x + 8.0, 0, z + 6.0)
	if best != Vector3.INF:
		var away := Vector3(best.x - x, 0, best.z - landing.berth_z()).normalized()
		var side := Vector3(away.z, 0, -away.x) * (-1.0 if best.x > x else 1.0)      # 往航道那一側挪，門才不會擋住船
		eye = best + away * 6.2 + side * 2.8
		gate_side = signf(best.x - x)
	eye.y = Gfx.height(eye.x, eye.z)
	return eye
