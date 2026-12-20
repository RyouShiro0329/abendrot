class_name CameraRig
extends Node
## 主鏡頭（照舊版定案的取景，沒有主人交代不准改距離、俯角、注視點）：
## 注視座機前方約 12 公尺、高 1.1 公尺的點；距離 19＋取景深度 30×0.85＝44.5 公尺（直向 17＋30×0.78），俯角 0.8＋修正。

const DEPTH := 30.0              # 取景深度

var view: PixelView
var target: Unit
var orbit := 0.0                 # 鏡頭繞座機的角度（0＝從 -Z 往 +Z 看）
var pitch_off := -0.3            # 俯角修正（定案值）
var zoom := 1.0
var shake := 0.0                 # 畫面震動幅度（開砲、中彈時設定，會自己退掉）
var _focus := Vector3.INF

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
	shake *= exp(-dt * 8.0)
	view.camera.position += Vector3(randf_range(-shake, shake), randf_range(-shake, shake), 0.0)

## 拖曳畫面：左右轉、上下改俯角
func look(delta: Vector2) -> void:
	orbit -= delta.x * 0.006
	pitch_off = clampf(pitch_off + delta.y * 0.004, -0.6, 0.5)
