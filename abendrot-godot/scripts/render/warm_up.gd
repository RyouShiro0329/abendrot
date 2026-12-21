class_name WarmUp
extends Node
## 開戰前的暖機：先把整張地圖與各種特效實際畫過一次，再把畫面交給玩家。
## 原因：網頁版（WebGL）與手機的顯示卡，每種著色器組合、每個模型都要在「第一次被畫到」時才編譯、建立，一次卡 0.5 秒以上。
## 不先畫過，玩家第一次把鏡頭轉向某個方向、第一次開砲、第一次看到爆炸時就會卡住（主人 2026-12-21 回報轉動畫面超級卡頓）。
## 做法：畫面先遮住，第 1～2 幀用正投影從正上方把整張地圖畫進來，接著 8 幀讓鏡頭繞座機轉一圈（陰影與近處的組合），
## 這段期間粒子池至少畫一顆；做完把鏡頭放回原位、打開畫面，然後自己刪掉。

signal done

const TOP_FRAMES := 2
const SPIN_FRAMES := 8

var view: PixelView
var pivot := Vector3.ZERO        # 繞著轉的點（座機位置）
var bounds := Rect2()            # 地圖範圍（x, z）
var fields: Array[ParticleField] = []

var _frame := 0
var _start := Transform3D()
var _far := PixelView.FAR

func _init() -> void:
	process_priority = 75        # 在鏡頭（50）之後、像素畫面同步編號鏡頭（100）之前

func _ready() -> void:
	_far = view.camera.far
	view.set_covered(true)
	for f in fields:
		f.warm(true)

func _process(_dt: float) -> void:
	var cam := view.camera
	if _frame == 0:
		_start = cam.global_transform   # 鏡頭（或登陸過場）這一幀已經擺好的位置
	if _frame < TOP_FRAMES:
		var c := bounds.get_center()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = maxf(bounds.size.x, bounds.size.y) * 1.05
		cam.far = 1200.0
		cam.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(c.x, 500.0, c.y))
	elif _frame < TOP_FRAMES + SPIN_FRAMES:
		_restore_lens()
		var turn := Transform3D(Basis(Vector3.UP, TAU * float(_frame - TOP_FRAMES + 1) / float(SPIN_FRAMES)), Vector3.ZERO)
		cam.global_transform = Transform3D.IDENTITY.translated(pivot) * turn * Transform3D.IDENTITY.translated(-pivot) * _start
	else:
		_restore_lens()
		cam.global_transform = _start
		view.set_covered(false)
		for f in fields:
			f.warm(false)
		done.emit()
		queue_free()
	_frame += 1

func _restore_lens() -> void:
	view.camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	view.camera.far = _far
