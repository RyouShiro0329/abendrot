class_name RollLabel
extends Control
## 限寬的一行字：放得下就照常畫；放不下就跑馬燈，看得到被藏住的部分（主人 2026-12-22）。
## 節奏和戰場上的名稱一樣（hud.gd 的 _marquee）：開頭停 1.2 秒，一個字一個字往左走，整行跑完接著從右邊再進來，靠近兩端的字淡出。
## 一定畫在自己的框裡，不會把版面撐寬。

const HOLD := 1.2                # 開頭停幾秒
const PACE := 2.2                # 每秒走幾個字寬
const GAP := 2.5                 # 前後兩份隔幾個字寬

var text := ""
var font: Font
var fs := 12
var color := Color.WHITE
var _t := 0.0

func _init(what: String, with: Font, size_px: int, tint: Color) -> void:
	text = what
	font = with
	fs = size_px
	color = tint
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

func _ready() -> void:
	set_process(true)
	resized.connect(queue_redraw)

func span() -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

## 放不下、要跑
func rolling() -> bool:
	return span() > size.x + 0.5

func _process(dt: float) -> void:
	if rolling():
		_t += dt
		queue_redraw()

## 現在往左走了多少
func shift() -> float:
	var all := span() + fs * GAP
	return maxf(0.0, fposmod(_t, all / (fs * PACE) + HOLD) - HOLD) * fs * PACE

func _draw() -> void:
	var y := (size.y - font.get_height(fs)) / 2.0 + font.get_ascent(fs)
	if not rolling():
		draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)
		return
	var go := shift()
	var fade := fs * 0.9
	for rep in 2:                    # 畫兩份：第一份跑出去時，第二份從右邊接進來
		var from := -go + rep * (span() + fs * GAP)
		for i in text.length():
			var cw := font.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var x := from + font.get_string_size(text.left(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x - cw      # 照整行量，字距才和不滾動時一樣
			if x + cw > 0.0 and x < size.x:
				var a := clampf(minf(x + cw * 0.5, size.x - x - cw * 0.5) / fade, 0.0, 1.0) if go > 0.0 or rep > 0 or x + cw > size.x - fade else 1.0
				draw_string(font, Vector2(x, y), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(color, color.a * a))
