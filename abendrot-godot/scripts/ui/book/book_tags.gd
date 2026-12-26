class_name BookTags
extends Control
## 戰地百科插圖上的部位標註：左右兩邊各一排小框，引線指到模型上那個部位（主人 2026-12-26 選的乙）。
## 每一幀照部位在畫面上的位置重排：模型轉到哪裡，標註就跟到哪裡。點標註就是看那個部位。放不下的看右邊的表，那裡列的是全部。

signal picked(key: String)

const ROW := 19.0                # 一個標註佔多高（CSS 像素）
const TALL := 15.0
const EDGE := 8.0
const STILL := 6.0              # 部位在畫面上移動超過這麼多，標註才跟著重排

var m: CssPage
var stage: BookStage
var focus := "all"
var _tags: Array = []            # [鑰匙, 按鍵, 底框, 在右邊嗎, 現在的高度, 指到哪裡, 排隊用的高度]

func _init(page: CssPage, on: BookStage) -> void:
	m = page
	stage = on
	process_priority = 20
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## 換單位：重建標註。list＝BookData.parts() 的順序（重要的在前）
func show_parts(list: Array) -> void:
	for t: Array in _tags:
		(t[1] as Node).queue_free()
	_tags.clear()
	for p: Array in list:
		if p[0] == "all":
			continue
		var w: float = m._tw(str(p[1]), 9.2, 0.0, true) + m.P(9)
		var b := Paper.hot(m, picked.emit.bind(str(p[0])), 0, 0, w, m.P(TALL), self)
		var under := Paper.box(m, "open", 0, 0, w, m.P(TALL), b)
		var l := m._txt(str(p[1]), 9.2, Paper.INK, 0.0, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.clip_text = true
		m._put(l, 0, 0, w, m.P(TALL), b)
		_tags.append([str(p[0]), b, under, false, -1.0, Vector2.ZERO, -999.0])

func mark(key: String) -> void:
	focus = key
	for t: Array in _tags:
		(t[2] as Paper.Box).look = "pick" if t[0] == key else "open"
		(t[2] as Control).queue_redraw()

func _process(dt: float) -> void:
	var u := stage.unit
	if u == null or not is_instance_valid(u) or _tags.is_empty():
		return
	var mid := size.x / 2.0
	var sides := [[], []]
	var room := int((size.y - m.P(18.0 + 20.0)) / m.P(ROW))
	for t: Array in _tags:
		var p: Part = u.parts.get(t[0])
		var show := p != null and p.alive and stage.view.is_in_front(p.center()) and p.meshes.any(func(mi: MeshInstance3D) -> bool: return mi.is_visible_in_tree())
		if show:
			t[5] = stage.view.to_screen(p.center())
			show = Rect2(Vector2.ZERO, size).has_point(t[5])      # 放大後跑到框外的不標，引線才不會畫出框
		if show:
			if absf((t[5] as Vector2).y - float(t[6])) > m.P(STILL):      # 待機的輕晃不算移動，不然高度接近的兩個標註會一直對調
				t[6] = (t[5] as Vector2).y
			var off: float = (t[5] as Vector2).x - mid
			if absf(off) > size.x * 0.02:          # 靠近中線時留在原來那一邊，才不會左右跳
				t[3] = off > 0.0
			var side: Array = sides[1 if t[3] else 0]
			if side.size() >= room:                # 這一邊滿了：放到另一邊，兩邊都滿就不畫（右邊的表裡有）
				side = sides[0 if t[3] else 1]
			show = side.size() < room or t[0] == focus
			if show:
				side.append(t)
		(t[1] as Control).visible = show
	for i in 2:
		var list: Array = sides[i]
		list.sort_custom(func(a: Array, b: Array) -> bool: return float(a[6]) < float(b[6]))
		var low := size.y - m.P(20.0) - m.P(TALL)
		var y := m.P(20.0)
		var at := []
		for t: Array in list:                      # 由上往下排，不夠位置就往下擠；擠過頭再整排往上推
			y = maxf(y, float(t[6]) - m.P(TALL / 2.0))
			at.append(y)
			y += m.P(ROW)
		for k in range(at.size() - 1, -1, -1):
			at[k] = minf(at[k], low - (at.size() - 1 - k) * m.P(ROW))
		for k in list.size():
			var t: Array = list[k]
			t[4] = at[k] if float(t[4]) < 0.0 else lerpf(t[4], at[k], minf(1.0, dt * 14.0))
			var b: Control = t[1]
			b.position = Vector2(size.x - m.P(EDGE) - b.size.x if i == 1 else m.P(EDGE), t[4])
	queue_redraw()

func _draw() -> void:
	for t: Array in _tags:
		var b: Control = t[1]
		if not b.visible:
			continue
		var right := b.position.x > size.x / 2.0
		var a := Vector2(b.position.x if right else b.position.x + b.size.x, b.position.y + b.size.y / 2.0)
		var to: Vector2 = t[5]
		var knee := Vector2(clampf(to.x + (1.0 if right else -1.0) * absf(to.y - a.y) * 0.6, minf(a.x, size.x / 2.0), maxf(a.x, size.x / 2.0)), a.y)
		var c := Paper.RED if t[0] == focus else Color(Paper.INK, 0.8)
		var w := maxf(1.0, m.P(1.1 if t[0] == focus else 0.6))
		draw_line(a, knee, c, w, true)
		draw_line(knee, to, c, w, true)
		draw_circle(to, m.P(1.4), c)
