class_name LandingCams
extends RefCounted
## 搶灘過場的鏡頭。每個鏡頭一個函式，只決定「站哪裡、看哪裡、視角多寬、看多遠」；什麼時候換鏡頭由 battle/landing.gd 決定。
## guns 俾斯麥近景、shells 跟拍砲彈、eye 座機開機、well 艙內、battery 岸砲還擊、shore 岸上、bow 擱淺、walk 下船、hand 接回平常的鏡頭。

const NEAR := 0.3
const HAND := 1.6                # 接回平常鏡頭要幾秒
const INLAND := 215.0            # 朝岸上看的鏡頭看多遠：到懸崖為止，後面的不用畫

var landing: Landing
var cam: Camera3D
var gate_side := 0.0             # 岸上那個鏡頭，前景的門在航道哪一側（1＝+x）；中彈的船要挑另一側的，才看得到
var _t := 0.0                    # 這個鏡頭演了幾秒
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
		"guns": _mark = Vector3(c.x, 0, MapGeo.shore(c.x)) + Warships.CLOSE
		"battery": _bore()
		"shore": _mark = _behind_gate(c.x)
		"hand":
			_from = cam.global_transform
			_from_fov = cam.fov

func frame(scene: String, dt: float) -> void:
	_t += dt
	var c := landing.craft
	var p := landing.player.pos
	match scene:
		"guns":                        # 貼著浪，從俾斯麥號前面兩座砲塔底下往外退，慢慢看到整條船
			var s := smoothstep(0.0, 1.0, _t / 5.0)
			var eye := _mark + Vector3(0, 0, 14.0).lerp(Vector3(5.0, 0, 37.0), s) * Vector3(1, 0, 1) + Vector3(lerpf(17.0, 0.0, s), 0.75 + sin(_t * 1.3) * 0.12, 0)
			_look(eye, _mark + Vector3(lerpf(10.5, 1.0, s), lerpf(3.4, 4.6, s), 0), 44.0, 420.0)
			cam.rotate_object_local(Vector3.BACK, sin(_t * 0.9) * 0.018)
		"shells":                      # 追在砲彈後面飛過船隊，到岸上慢下來，看它們砸下去
			var v := landing._shells.view()
			_look(v[0], v[1], 54.0, INLAND)
		"eye":                         # 座機正面近看，背景是船尾和海：感測鏡片閃兩下亮起來
			_look(c.transform * Vector3(-1.9, 4.6, 8.6 - _t * 0.4), p + Vector3(0, 4.2, 0), 38.0, 520.0)
			cam.rotate_object_local(Vector3.BACK, -c.rotation.z * 0.7)
		"battery":                     # 岸砲正前方偏一點，回頭看著砲口
			_look(_mark, _aim + Vector3(0, 0.5, 0), 48.0, INLAND)
		"well":                        # 船艙最後面，從座機背後看跳板
			_look(c.transform * Vector3(1.9, 3.3, -4.3), c.transform * Vector3(-0.3, 3.35, 6.0), 64.0, INLAND)
			cam.rotate_object_local(Vector3.BACK, -c.rotation.z * 0.7)
		"shore":                       # 沙灘上、障礙物後方往海上看
			_look(_mark + Vector3(0, 1.45, 0), Vector3(lerpf(c.position.x, _mark.x, 0.12), 2.4, c.position.z), 33.0, 520.0)
		"bow":                         # 船頭側面，看著它撞上沙灘、跳板砸下來
			var b := landing.berth_z() + LandingCraft.BOW
			_look(Vector3(c.position.x + 8.8, 1.55 + maxf(0.0, Gfx.height(c.position.x + 8.8, b + 6.5)), b + 6.5), Vector3(c.position.x + 0.6, 2.2, b - 2.6), 46.0, 520.0)
		"walk":                        # 低角度，面對走下跳板的座機往後退
			var z := maxf(p.z + 9.5, landing.berth_z() + LandingCraft.BOW + 7.0)
			_look(Vector3(p.x - 5.2, maxf(0.0, Gfx.height(p.x - 5.2, z)) + 1.0, z), p + Vector3(0.4, 2.9, 0), 46.0, 520.0)
		"hand":                        # 從艙內往外看座機踏上沙灘，再滑到平常的位置
			landing.battle.rig._process(dt)
			var s := clampf(_t / HAND, 0.0, 1.0)
			s = s * s * (3.0 - 2.0 * s)
			var goal := cam.fov
			cam.global_transform = _from.interpolate_with(cam.global_transform, s)
			cam.fov = lerpf(_from_fov, goal, s)
			cam.near = lerpf(NEAR, 2.0, s)
			cam.far = lerpf(INLAND, PixelView.FAR, s)
		"follow":                      # 接手前：從船艙裡看著座機走出去
			_look(c.position + Vector3(0.9, 3.9, 0.5), p + Vector3(0, 2.6, 5.0), 48.0, INLAND)
	if scene != "hand" and Game.settings.get("shk", true):      # 這時平常的鏡頭停著，震動在這裡處理
		var k: float = landing.battle.rig.shake
		cam.position += Vector3(randf_range(-k, k), randf_range(-k, k), 0.0) * 0.6

## 岸砲那個鏡頭的位置：在砲口前方偏海的那一側，回頭看砲口、射口和整座掩體
func _bore() -> void:
	var b: EnemyAI.Brain = landing.battle.ai.brain(landing._gun)
	_aim = b.muzzle.global_position
	var dir := GunLay.bore(b.muzzle)
	dir = Vector3(dir.x, 0, dir.z).normalized()
	var side := Vector3(dir.z, 0, -dir.x)      # 靠海（-z）那一側
	if side.z > 0.0:
		side = -side
	_mark = _aim + dir * 10.5 + side * 5.5
	_mark.y = maxf(_aim.y + 0.4, Gfx.height(_mark.x, _mark.z) + 0.9)
	_aim -= dir * 2.0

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
