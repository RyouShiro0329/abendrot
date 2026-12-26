class_name Gauges
extends RefCounted
## 儀表板上的儀表：羅盤帶、圓儀表（車體耐久、行進速度）、左上角的任務牌。材質與字的畫法在 cockpit.gd。

const NAMES := {0: "北", 45: "東北", 90: "東", 135: "東南", 180: "南", 225: "西南", 270: "西", 315: "西北"}

## 上方中央的羅盤帶：黑色視窗裡每 15 度一個數字（正方位寫北、東北…），每 5 度一根短刻度，下面的小視窗是現在朝哪個方位
static func compass(k: Cockpit, cx: float, half: float, deg: float) -> void:
	k.fade = 0.86
	k.plate("window", Rect2(cx - half - k.P(6), k.P(10), half * 2.0 + k.P(12), k.P(27)))
	k.fade = 1.0
	var per := k.P(2.4)
	for a in range(0, 360, 5):
		var off := fposmod(a - deg + 180.0, 360.0) - 180.0
		if absf(off * per) > half:
			continue
		var x := cx + off * per
		k.fade = clampf((half - absf(off * per)) / k.P(26), 0.0, 1.0)
		var major := a % 15 == 0
		k.on.draw_line(Vector2(x, k.P(29) if major else k.P(31)), Vector2(x, k.P(34)), k.ink(Cockpit.INK if major else Cockpit.DIM), maxf(1.0, k.P(1.0 if major else 0.7)))
		if major:
			k.text(Vector2(x, k.P(20.5)), str(NAMES.get(a, a)), 10.5, Cockpit.AMBER if NAMES.has(a) else Cockpit.INK, HORIZONTAL_ALIGNMENT_CENTER)
	k.fade = 1.0
	var m := Vector2(cx, k.P(36))
	k.on.draw_colored_polygon([m + Vector2(0, -k.P(5.5)), m + Vector2(k.P(4.5), k.P(2)), m + Vector2(-k.P(4.5), k.P(2))], Cockpit.RED)
	k.digits(Rect2(cx - k.P(23), k.P(37), k.P(46), k.P(18)), "%03d°" % (roundi(deg) % 360), 12)

## 圓儀表：指針 0～1 轉 240 度，下半部小視窗寫數字。warn＝低於警戒（數字變紅）
static func dial(k: Cockpit, r: Rect2, title: String, value: String, small: String, frac: float, red_zone := false, warn := false) -> void:
	k.image("dial_hp" if red_zone else "dial", r)
	var c := r.get_center()
	var rad := r.size.x / 2.0
	var s := rad / k.P(38)                # 字跟著儀表大小
	k.text(c - Vector2(0, rad * 0.33), title, 8.0 * s, Cockpit.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	k.digits(Rect2(c + Vector2(-rad * 0.52, rad * 0.36), Vector2(rad * 1.04, rad * 0.42)), value, 11.5 * s, Cockpit.RED if warn else Cockpit.AMBER, small)
	var a := deg_to_rad(-120.0 + 240.0 * clampf(frac, 0.0, 1.0))
	var size := Vector2(rad * 0.15, rad * 0.92)
	for pass_: Array in [[Vector2(0, k.P(1.5)), Color(0, 0, 0, 0.55)], [Vector2.ZERO, Color.WHITE]]:
		k.on.draw_set_transform(c + pass_[0], a)
		k.image("needle", Rect2(Vector2(-size.x / 2.0, -size.y * 5.0 / 6.0), size), pass_[1])
	k.on.draw_set_transform(Vector2.ZERO)
	k.on.draw_circle(c, rad * 0.12, Color8(12, 14, 15))
	k.on.draw_circle(c, rad * 0.09, Color8(92, 99, 104))

## 左上角的任務牌：任務名稱、每個作戰目標一盞燈（完成亮綠）、擊毀數。點一下展開清單
static func brief(k: Cockpit, r: Rect2, title: String, mission: Mission, kills: int, open: bool) -> void:
	k.plate("plate_dn" if open else "plate", r)
	k.text(r.position + Vector2(k.P(10), k.P(16)), title, 12.5, Cockpit.INK, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - k.P(30))
	k.icon("minus" if open else "list", Vector2(r.end.x - k.P(14), r.position.y + k.P(16)), k.P(11), Cockpit.DIM)
	var y := r.position.y + k.P(35.5)
	k.icon("skull", Vector2(r.end.x - k.P(36), y), k.P(12), Cockpit.INK)
	k.text(Vector2(r.end.x - k.P(27), y), str(kills), 11.5, Cockpit.AMBER)
	if mission == null or mission.objectives.is_empty():
		return
	if mission.completed():
		k.text(Vector2(r.position.x + k.P(10), y), "目標達成，按撤離", 10.0, Cockpit.GREEN, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - k.P(54))
		return
	var step := minf(k.P(12.5), (r.size.x - k.P(58)) / mission.objectives.size())
	for i in mission.objectives.size():
		k.lamp(Vector2(r.position.x + k.P(14) + i * step, y), step * 0.72, "g" if mission.objectives[i].done() else "")

## 展開的作戰目標清單：圖示、名稱、還剩幾個。排兩欄，才不會往下蓋到「換目標」「鎖定」（主人：介面不要被其他的按鈕擋住）
static func goals(k: Cockpit, r: Rect2, mission: Mission) -> void:
	k.plate("panel", r)
	var rows := ceili(mission.objectives.size() / 2.0)
	var half := r.size.x / 2.0
	for i in 2:
		goal_rows(k, r.position + Vector2(k.P(7) + i * (half - k.P(2)), k.P(4.5)), half - k.P(15), (r.size.y - k.P(11)) / rows, mission, i * rows, rows)

static func goal_rows(k: Cockpit, at: Vector2, w: float, row: float, mission: Mission, from := 0, count := 99) -> void:
	for i in range(from, mini(from + count, mission.objectives.size())):
		var ob := mission.objectives[i]
		var y := at.y + row * (i - from + 0.5)
		var done := ob.done()
		k.lamp(Vector2(at.x + k.P(6), y), k.P(9), "g" if done else "")
		k.icon(Icons.goal(ob.name), Vector2(at.x + k.P(22), y), k.P(14), Cockpit.DIM if done else Cockpit.INK)
		k.text(Vector2(at.x + k.P(34), y), ob.name, 10.8, Cockpit.DIM if done else Cockpit.INK, HORIZONTAL_ALIGNMENT_LEFT, w - k.P(76))
		k.text(Vector2(at.x + w, y), "完成" if done else "剩 %d" % ob.left, 10.8, Cockpit.GREEN if done else Cockpit.AMBER, HORIZONTAL_ALIGNMENT_RIGHT)
