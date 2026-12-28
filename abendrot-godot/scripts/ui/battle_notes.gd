class_name BattleNotes
extends RefCounted
## 浮在戰場上的字（傷害、跳彈、部位受損、座機自己的動作）：往上飄、淡出；同一個地方同時跳好幾段時，舊的往上推，不會疊在一起看不清楚。
## 「擊毀」「擊落」「摧毀」「喪失戰鬥能力」是大字加紅框、留得比較久（主人 2026-12-17）。

const LIMIT := 10
const LIFE := 1.6
const BIG_LIFE := 2.4

class Note:
	var at: Vector3
	var text: String
	var color: Color
	var big := false
	var age := 0.0
	var lift := 0.0            # 被後來的字往上推了幾列

	func life() -> float:
		return BIG_LIFE if big else LIFE

var list: Array[Note] = []

func add(at: Vector3, text: String, color: Color, big := false) -> void:
	for n in list:
		if n.at.distance_squared_to(at) < 3.0:
			n.lift += 1.5 if big else 1.0
	var n := Note.new()
	n.at = at
	n.text = text
	n.color = color
	n.big = big
	list.append(n)
	if list.size() > LIMIT:
		list.pop_front()

func step(dt: float) -> void:
	for n in list:
		n.age += dt
	list = list.filter(func(n: Note): return n.age < n.life())

## 大字不要疊在羅盤與橫幅上：碰到就移到它下面（由上往下排，移完可能又碰到下一個，所以依序檢查）
static func clear_of(box: Rect2, tops: Array, gap: float) -> Rect2:
	for t: Rect2 in tops:
		if t.size.x > 0.0 and t.intersects(box):
			box.position.y = t.end.y + gap
	return box

## hud：拿來畫的介面（換算螢幕位置、字型大小、寫字都用它的）
func draw(hud: Hud) -> void:
	var width := hud.get_viewport_rect().size.x
	for n in list:
		if not hud.view.is_in_front(n.at):
			continue
		var fs := roundi(hud._fs * 1.4) if n.big else hud._fs
		var p := hud._screen(n.at) - Vector2(0, n.age * hud._u * 1.6 + n.lift * hud._fs * 1.3)
		p.x = clampf(p.x, hud._u * 4.0, width - hud._u * 4.0)
		var fade := clampf((n.life() - n.age) * 1.6, 0.0, 1.0)
		if n.big:
			var w := hud.face.get_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + fs
			var box := clear_of(Rect2(p.x - w / 2.0, p.y - fs * 1.15, w, fs * 1.6), [hud.compass_box, hud.banner_box], fs * 0.35)
			p.y = box.position.y + fs * 1.15
			hud.draw_rect(box, Color(0.09, 0.03, 0.02, 0.72 * fade))
			hud.draw_rect(box, Color(n.color, fade), false, maxf(1.0, hud._u * 0.1))
		hud._text(p - Vector2(hud._u * 8.0, 0), n.text, Color(n.color, fade), fs, HORIZONTAL_ALIGNMENT_CENTER, hud._u * 16.0)
