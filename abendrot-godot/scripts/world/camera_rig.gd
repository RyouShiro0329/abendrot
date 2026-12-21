class_name CameraRig
extends Node
## 主鏡頭（照舊版定案的取景，沒有主人交代不准改距離、俯角、注視點）：
## 拖曳畫面的俯角修正可以從 -1.6 到 0.6；低於 -0.74 時鏡頭再往上抬（最多 0.55 弧度），可以抬頭看遠方。
## 注視座機前方約 12 公尺、高 1.1 公尺的點；距離 19＋取景深度 30×0.85＝44.5 公尺（直向 17＋30×0.78），俯角 0.8＋修正。

## 自由瞄準（照舊版 camFree）：鏡頭移到座機肩後，畫面中心就是瞄準方向；可以換左右肩。退出時用 0.6 秒滑回一般鏡頭。

const DEPTH := 30.0              # 取景深度

var view: PixelView
var target: Unit
var orbit := 0.0                 # 鏡頭繞座機的角度（0＝從 -Z 往 +Z 看）
var pitch_off := -0.3            # 俯角修正（定案值）
var zoom := 1.0
var shake := 0.0                 # 畫面震動幅度（開砲、中彈時設定，會自己退掉）
var _focus := Vector3.INF
var free := false                # 自由瞄準
var free_pitch := -0.14          # 自由瞄準的俯仰（正的是抬頭）
var shoulder := 1.0              # 1 右肩、-1 左肩
var aim_dir := Vector3.FORWARD   # 自由瞄準時畫面中心的方向
var _shoulder_now := 1.0
var _blend := 0.0                # 退出自由瞄準後的過渡剩餘秒數
var _blend_from := Transform3D()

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
	var pt := clampf((0.8 if land else 0.9) + pitch_off, 0.06, 1.4)
	var low := clampf((0.55 - pt) / 0.45, 0.0, 1.0)   # 俯角很低時把鏡頭往旁邊、往上挪，免得被座機擋住
	var p := _focus + Vector3(-sin(orbit) * cos(pt) * dist - cos(orbit) * low * 5.5 * zoom, sin(pt) * dist + low * 3.0, -cos(orbit) * cos(pt) * dist + sin(orbit) * low * 5.5 * zoom)
	p.y = maxf(p.y, Gfx.height(p.x, p.z) + 1.2)
	view.camera.look_at_from_position(p, _focus)
	var up := clampf((-0.74 - pitch_off) * 0.65, 0.0, 0.55)   # 俯角壓到最低後再往上拖：鏡頭抬頭看遠方（照舊版）
	if up > 0.0:
		view.camera.rotate_object_local(Vector3.RIGHT, up)
	if free:
		_free_camera(dt, land)
	elif _blend > 0.0:                 # 剛退出自由瞄準：從當時的鏡頭滑回來
		_blend -= dt
		var k := clampf(_blend / 0.6, 0.0, 1.0)
		k = 1.0 - k * k * (3.0 - 2.0 * k)
		view.camera.global_transform = _blend_from.interpolate_with(view.camera.global_transform, k)
	shake *= exp(-dt * 8.0)
	if Game.settings.get("shk", true):     # 系統設定可以關掉畫面震動
		view.camera.position += Vector3(randf_range(-shake, shake), randf_range(-shake, shake), 0.0)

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

func set_free(on: bool) -> void:
	if on == free:
		return
	free = on
	_shoulder_now = shoulder
	if not on:
		_blend = 0.6
		_blend_from = view.camera.global_transform
		target.visible = true

## 按住開火鍵拖曳：自由瞄準時轉鏡頭；一般模式沒鎖定時只能左右轉，有鎖定時鏡頭不動（照舊版）
func aim_drag(delta: Vector2, locked: bool) -> void:
	if free:
		orbit -= delta.x * 0.006
		free_pitch = clampf(free_pitch - delta.y * 0.004, -0.7, 0.5)
	elif not locked:
		orbit -= delta.x * 0.006

## 拖曳畫面：左右轉、上下改俯角（照舊版：往上拖可以一路壓低到貼地，再往上就抬頭）
func look(delta: Vector2) -> void:
	orbit -= delta.x * 0.009
	if free:
		free_pitch = clampf(free_pitch - delta.y * 0.004, -0.7, 1.1)
		return
	pitch_off = clampf(pitch_off + delta.y * 0.004, -1.6, 0.6)

## 兩指捏合或滾輪：拉近拉遠（照舊版 0.42～1.5 倍）
func pinch(ratio: float) -> void:
	zoom = clampf(zoom / ratio, 0.42, 1.5)
