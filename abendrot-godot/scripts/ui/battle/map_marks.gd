class_name MapMarks
extends RefCounted
## 小地圖與戰術地圖共用的標記畫法：空投物資（綠色箱子，還在空中時上面有降落傘、會閃）、敵方飛機與直升機（紅色機形，機頭朝著飛行方向）、
## 武裝列車（順著鐵軌排的一節節紅色長方形，車頭是尖的）。
## 用線條畫、不用圖示圖集，因為兩張地圖是「最近點」取樣，縮小的圖示會變成鋸齒。

const DARK := Color(0.05, 0.05, 0.04, 0.9)

## k＝箱子半邊長
static func supply(on: CanvasItem, at: Vector2, k: float, falling: bool) -> void:
	var c := Pointers.FRIEND
	if falling and fmod(Time.get_ticks_msec() / 1000.0, 0.7) > 0.45:
		c = Color(1, 1, 1)
	on.draw_rect(Rect2(at - Vector2(k, k) * 1.35, Vector2(k, k) * 2.7), DARK)
	on.draw_rect(Rect2(at - Vector2(k, k), Vector2(k, k) * 2.0), c)
	var w := maxf(1.0, k * 0.28)
	on.draw_line(at - Vector2(k, 0), at + Vector2(k, 0), DARK, w)
	on.draw_line(at - Vector2(0, k), at + Vector2(0, k), DARK, w)
	if falling:
		var top := at - Vector2(0, k * 2.2)
		on.draw_arc(top, k * 1.5, PI, TAU, 12, DARK, w * 3.0)
		on.draw_arc(top, k * 1.5, PI, TAU, 12, c, w * 1.6)

## k＝機身小圖的縮放（TacSupport.PLANE 約 17 單位長）
static func aircraft(on: CanvasItem, at: Vector2, dir: Vector2, k: float, heli: bool) -> void:
	for q: Array in [[k * 1.35, DARK], [k, Pointers.FOE]]:
		if heli:                       # 直升機：旋翼圈、機身、尾桁
			var s: float = q[0]
			on.draw_line(at, at - dir * s * 10.0, q[1], s * 2.4)
			on.draw_circle(at, s * 3.6, q[1])
			on.draw_arc(at, s * 7.0, 0.0, TAU, 20, q[1], maxf(1.0, s * 1.5))
		else:
			var shape := PackedVector2Array()
			for v: Vector2 in TacSupport.PLANE:
				shape.append(at + (v * float(q[0])).rotated(dir.angle()))
			on.draw_colored_polygon(shape, q[1])

## 列車的一節：k＝半寬，dir＝車頭朝哪裡，lead＝是不是車頭
static func railcar(on: CanvasItem, at: Vector2, dir: Vector2, k: float, lead: bool) -> void:
	var side := Vector2(-dir.y, dir.x)
	for q: Array in [[k * 1.45, DARK], [k, Pointers.FOE]]:
		var w: float = q[0]
		var l := k * 1.7 + (w - k)
		var tip := l + (k * 1.6 if lead else 0.0)
		on.draw_colored_polygon(PackedVector2Array([at - dir * l - side * w, at + dir * l - side * w, at + dir * (tip + 0.01), at + dir * l + side * w, at - dir * l + side * w]), q[1])
