class_name CameraRig
extends Node
## 主鏡頭（照舊版定案的取景，沒有主人交代不准改距離、俯角、注視點）：
## 拖曳畫面的俯角修正可以從 -1.6 到 0.6；低於 -0.74 時鏡頭再往上抬（最多 0.55 弧度），可以抬頭看遠方。
## 注視座機前方約 12 公尺、高 1.1 公尺的點；距離 19＋取景深度 30×0.85＝44.5 公尺（直向 17＋30×0.78），俯角 0.8＋修正。

## 自由瞄準（照舊版 camFree）：鏡頭移到座機肩後，畫面中心就是瞄準方向；可以換左右肩。退出時用 0.6 秒滑回一般鏡頭。

## 瞄準鏡（主人 2026-12-22：參考《戰車世界》的狙擊模式）。進出：手機按自由瞄準時的「瞄準鏡」鍵，或兩指拉近到底再拉一段；
## 電腦用滾輪，拉近到底再滾一格就進去、縮到最小再滾一格就出來。進出與換倍率都是平滑過渡（scope_k、_mag_now），不是跳一下。
## 鏡頭在座機砲塔上方往瞄準方向看，視角縮窄成 3～6 倍放大，自己的機體不畫。不是舊版那種駕駛艙第一人稱（那個主人已經拿掉）：
## 介面照常，只有四周一圈暗角（ui/hud.gd）。代價：視野窄；在瞄準鏡裡走路散布更大（battle/player_control.gd）；中彈時晃得比較大。

const DEPTH := 30.0              # 取景深度
const SCOPE_MIN := 3.0           # 瞄準鏡的放大倍率範圍
const SCOPE_MAX := 6.0
const SCOPE_PUSH := 1.3          # 拉近到底之後，還要再拉多少比例才進瞄準鏡（免得一拉到底就誤觸）

var view: PixelView
var target: Unit
var orbit := 0.0                 # 鏡頭繞座機的角度（0＝從 -Z 往 +Z 看）
var pitch_off := -0.3            # 俯角修正（定案值）
var zoom := 1.0
var sky := SkyTilt.new()         # 鎖定敵機時自動抬高
var shake := 0.0                 # 畫面震動幅度（開砲、中彈時設定，會自己退掉）
var _focus := Vector3.INF
var free := false                # 自由瞄準
var free_pitch := -0.14          # 自由瞄準的俯仰（正的是抬頭）
var shoulder := 1.0              # 1 右肩、-1 左肩
var aim_dir := Vector3.FORWARD   # 自由瞄準時畫面中心的方向
var _shoulder_now := 1.0
var _blend := 0.0                # 退出自由瞄準後的過渡剩餘秒數
var _blend_from := Transform3D()
var scope := false               # 瞄準鏡開著
var scope_mag := SCOPE_MIN       # 現在的放大倍率
var _push := 1.0                 # 拉到底之後累積的手勢比例
var scope_k := 0.0                # 進瞄準鏡的過渡：0＝肩後鏡頭，1＝瞄準鏡（介面看這個決定畫不畫鏡框）
var _mag_now := SCOPE_MIN        # 畫面上現在的倍率（追著 scope_mag 走）
var watch: Node3D                # 按住看支援機：鏡頭移到座機上方 8 公尺，朝那架飛機看（照舊版 watchSupport）
var _watch_k := 0.0              # 0＝平常的鏡頭，1＝看飛機
var _watch_at := Vector3.ZERO
var sight_range := 50.0          # 瞄準鏡裝定的距離（德式、蘇式分劃用；50＝歸零距離）

func _init() -> void:
	process_priority = 50        # 在單位移動之後、畫面同步之前

func _process(dt: float) -> void:
	if target == null:
		return
	var land := view.is_landscape()
	var fw := Vector3(sin(orbit), 0, cos(orbit))
	var lead := (0.5 if land else 0.59) * minf(1.0, 24.0 / DEPTH) * clampf((zoom - 0.42) / 0.5, 0.0, 1.0)
	var mid := target.pos + fw * DEPTH * lead + Vector3(0, 1.1 + clampf(1.0 - zoom, 0.0, 0.5) * 2.0, 0)
	_focus = mid if _focus == Vector3.INF else _focus.lerp(mid, minf(1.0, dt * 3.0))
	var dist := ((19.0 + DEPTH * 0.85) if land else (17.0 + DEPTH * 0.78)) * zoom
	var base_fov := 34.0 if land else 50.0
	var size := view.camera.get_viewport().get_visible_rect().size
	view.camera.global_transform = sky.look(dt, pitch_off, orbit, target, _stand.bind(land, dist), base_fov, size.x / maxf(1.0, size.y))
	scope_k = move_toward(scope_k, 1.0 if scope else 0.0, dt / 0.28)
	_mag_now = lerpf(_mag_now, scope_mag, minf(1.0, dt * 10.0))
	var ks := scope_k * scope_k * (3.0 - 2.0 * scope_k)
	view.camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(base_fov) / 2.0) / lerpf(1.0, _mag_now, ks)))
	if free:
		_free_camera(dt, land)
	elif _blend > 0.0:                 # 剛退出自由瞄準：從當時的鏡頭滑回來
		_blend -= dt
		var k := clampf(_blend / 0.6, 0.0, 1.0)
		k = 1.0 - k * k * (3.0 - 2.0 * k)
		view.camera.global_transform = _blend_from.interpolate_with(view.camera.global_transform, k)
	_watch(dt)
	shake *= exp(-dt * 8.0)
	if Game.settings.get("shk", true):     # 系統設定可以關掉畫面震動
		var sk := shake * (0.35 if scope else 1.0)      # 瞄準鏡放大後同樣的位移看起來大很多，縮小一點（仍比一般視角晃）
		view.camera.position += Vector3(randf_range(-sk, sk), randf_range(-sk, sk), 0.0)

## 平常鏡頭站在哪裡、朝哪裡看。off＝俯角修正
func _stand(off: float, land: bool, dist: float) -> Transform3D:
	var pt := clampf((0.8 if land else 0.9) + off, 0.06, 1.4)
	var low := clampf((0.55 - pt) / 0.45, 0.0, 1.0)   # 俯角很低時把鏡頭往旁邊、往上挪，免得被座機擋住
	var p := _focus + Vector3(-sin(orbit) * cos(pt) * dist - cos(orbit) * low * 5.5 * zoom, sin(pt) * dist + low * 3.0, -cos(orbit) * cos(pt) * dist + sin(orbit) * low * 5.5 * zoom)
	p.y = maxf(p.y, Gfx.height(p.x, p.z) + 1.2)
	var up := clampf((-0.74 - off) * 0.65, 0.0, 0.55)   # 俯角壓到最低後再往上拖：鏡頭抬頭看遠方（照舊版）
	return Transform3D(Basis.looking_at(_focus - p) * Basis(Vector3.RIGHT, up), p)

## 看飛機：0.25 秒轉過去、放開 0.25 秒轉回來。飛機遠的時候把視角縮窄（像拿望遠鏡），看得清楚，要畫的東西也少
func _watch(dt: float) -> void:
	var on := watch != null and is_instance_valid(watch)
	if on:
		_watch_at = watch.global_position
	if not on and _watch_k <= 0.0:
		return
	_watch_k = move_toward(_watch_k, 1.0 if on else 0.0, dt / 0.25)
	var cam := view.camera
	if _watch_k <= 0.0:
		cam.far = PixelView.FAR
		return
	var k := _watch_k * _watch_k * (3.0 - 2.0 * _watch_k)
	var eye := target.pos + Vector3(0, 8.0, 0)
	var away := maxf(eye.distance_to(_watch_at), 1.0)
	cam.global_transform = cam.global_transform.interpolate_with(Transform3D(Basis.IDENTITY, eye).looking_at(_watch_at), k)
	cam.fov = lerpf(cam.fov, clampf(rad_to_deg(2.0 * atan(34.0 / away)), 5.0, cam.fov), k)
	cam.far = maxf(PixelView.FAR, away + 120.0)
	target.visible = true

func _free_camera(dt: float, land: bool) -> void:
	_shoulder_now += (shoulder - _shoulder_now) * minf(1.0, dt * 10.0)
	aim_dir = Vector3(sin(orbit) * cos(free_pitch), sin(free_pitch), cos(orbit) * cos(free_pitch))
	var high := clampf((free_pitch - 0.2) / 0.35, 0.0, 1.0)   # 抬頭時鏡頭放低、往旁邊多讓一點
	var side := _shoulder_now * ((3.2 if land else 2.6) + high * 0.8) * maxf(0.75, zoom)
	var back := (12.0 if land else 14.0) * zoom
	var up := ((7.0 if land else 7.8) - high * 2.2) * zoom
	var p := target.pos - Vector3(sin(orbit), 0, cos(orbit)) * back + Vector3(-cos(orbit), 0, sin(orbit)) * side + Vector3(0, up, 0)
	p.y = maxf(p.y, Gfx.height(p.x, p.z) + 1.2)
	view.camera.look_at_from_position(p, p + aim_dir * 60.0)
	target.visible = free_pitch <= 0.35               # 抬頭看天時不要被自己的機體擋住
	if scope_k > 0.0:                 # 瞄準鏡：從砲塔上方沿瞄準方向看；從肩後鏡頭平滑推過去，推過一半就不畫自己的機體
		var eye := target.pos + Vector3(0, target.body_height() + 2.6, 0) + Vector3(sin(orbit), 0, cos(orbit)) * 1.2
		var ks := scope_k * scope_k * (3.0 - 2.0 * scope_k)
		view.camera.look_at_from_position(p.lerp(eye, ks), p.lerp(eye, ks) + aim_dir * 60.0)
		if scope_k > 0.5:
			target.visible = false

func set_free(on: bool) -> void:
	if on == free:
		return
	free = on
	sight_range = 50.0
	_shoulder_now = shoulder
	if not on:
		set_scope(false)
		scope_k = 0.0
	if not on:
		_blend = 0.6
		_blend_from = view.camera.global_transform
		target.visible = true

func set_scope(on: bool) -> void:
	if on == scope or (on and not free):
		return
	scope = on
	_push = 1.0
	sight_range = 50.0
	scope_mag = SCOPE_MIN
	if on:
		_mag_now = SCOPE_MIN

## 瞄準鏡裡拖曳要慢一點（放大幾倍就慢幾倍），不然準星會飛掉
func _sens() -> float:
	return 1.0 / scope_mag if scope else 1.0

## 按住開火鍵拖曳：自由瞄準時轉鏡頭；一般模式沒鎖定時只能左右轉，有鎖定時鏡頭不動（照舊版）
func aim_drag(delta: Vector2, locked: bool) -> void:
	if free:
		orbit -= delta.x * 0.006 * _sens()
		free_pitch = clampf(free_pitch - delta.y * 0.004 * _sens(), -0.7, 0.5)
	elif not locked:
		orbit -= delta.x * 0.006

## 拖曳畫面：左右轉、上下改俯角（照舊版：往上拖可以一路壓低到貼地，再往上就抬頭）
func look(delta: Vector2) -> void:
	orbit -= delta.x * 0.009 * _sens()
	if free:
		free_pitch = clampf(free_pitch - delta.y * 0.004 * _sens(), -0.7, 1.1)
		return
	sky.drag(delta.y)
	pitch_off = clampf(pitch_off + delta.y * 0.004, -1.6, 0.6)

## 電腦：滑鼠一動就轉視角（input/mouse_look.gd）。左右與上下一樣快；比手指拖曳慢很多，滑鼠走的距離長
const MOUSE_TURN := 0.0022       # 靈敏度「中」，滑鼠走一點轉幾弧度（約 0.13 度）
func mouse_look(delta: Vector2) -> void:
	var turn := delta * MOUSE_TURN * _sens()
	orbit -= turn.x
	if free:
		free_pitch = clampf(free_pitch - turn.y, -0.7, 1.1)
		return
	sky.drag(turn.y / 0.004)
	pitch_off = clampf(pitch_off + turn.y, -1.6, 0.6)

## 電腦的滾輪：一格一格。拉近到底再滾一格進瞄準鏡，鏡裡滾輪換倍率，縮到最小再滾一格退出（不用像兩指那樣多拉一段）
func wheel(ratio: float) -> void:
	if scope:
		if ratio < 1.0 and scope_mag <= SCOPE_MIN + 0.01:
			set_scope(false)
		else:
			scope_mag = clampf(scope_mag * (1.18 if ratio > 1.0 else 1.0 / 1.18), SCOPE_MIN, SCOPE_MAX)
	elif free and zoom <= 0.4201 and ratio > 1.0:
		set_scope(true)
	else:
		zoom = clampf(zoom / ratio, 0.42, 1.5)

## 兩指捏合：拉近拉遠（照舊版 0.42～1.5 倍）
func pinch(ratio: float) -> void:
	if scope:                          # 瞄準鏡裡：調放大倍率；縮到最小再繼續縮就退出
		var m := scope_mag * ratio
		if m < SCOPE_MIN:
			_push /= ratio
			if _push > SCOPE_PUSH:
				set_scope(false)
		else:
			_push = 1.0
		scope_mag = clampf(m, SCOPE_MIN, SCOPE_MAX)
		return
	if free and zoom <= 0.4201 and ratio > 1.0:   # 自由瞄準拉近到底，再繼續拉：進瞄準鏡
		_push *= ratio
		if _push > SCOPE_PUSH:
			set_scope(true)
		return
	_push = 1.0
	zoom = clampf(zoom / ratio, 0.42, 1.5)
