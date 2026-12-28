class_name TacSide
extends RefCounted
## 戰術地圖右邊的面板：任務與作戰目標、敵情、友軍支援（選一種 → 點地圖上的格子 → 確認派機）、圖例。
## 每顆鍵與每一塊的位置在 ui/hud_layout.gd 的 tac()，這裡只畫。

const PLANES := {"drop": "drop", "recon": "recon", "bomb": "bomb", "fix": "fix"}

static func draw(h: Hud, k: UiSkin) -> void:
	var b := h.layout.buttons
	var side := h.layout.tac_side
	var at := side.position
	var w := side.size.x
	k.plate("panel", side.grow(k.P(8)))
	# 標題列
	k.text(at + Vector2(k.P(4), k.P(12)), h.mission.title if h.mission else "戰術地圖", 15.5, k.main, HORIZONTAL_ALIGNMENT_LEFT, w * 0.5)
	k.icon("skull", at + Vector2(w - k.P(46), k.P(12)), k.P(14))
	k.text(at + Vector2(w - k.P(34), k.P(12)), str(h.kills), 13, k.hot)
	if h.mission:
		k.icon("star", at + Vector2(w - k.P(106), k.P(12)), k.P(14))
		k.text(at + Vector2(w - k.P(95), k.P(12)), "%d／%d" % [h.mission.done_count(), h.mission.objectives.size()], 13, k.hot)
	k.rule(at + Vector2(0, k.P(26)), w)
	# 左半：作戰目標；右半：敵情
	var half := w * 0.5
	if h.mission:
		Gauges.goal_rows(k, at + Vector2(0, k.P(32)), half - k.P(14), k.P(17.5), h.mission)
	if h.theater:
		k.tag(at + Vector2(half + k.P(22), k.P(40)), "敵情", 8.5)
		var y := at.y + k.P(57)
		for l: Array in TacIntel.lines(h.combat, h.theater):
			k.lamp(Vector2(at.x + half + k.P(8), y), k.P(8), "" if l[1] else "r")
			k.text(Vector2(at.x + half + k.P(18), y), l[0], 9.8, k.soft if l[1] else k.main, HORIZONTAL_ALIGNMENT_LEFT, half - k.P(20))
			y += k.P(17)
	# 友軍支援
	var top: Rect2 = b["sup_drop"]
	k.rule(Vector2(at.x, top.position.y - k.P(23)), w)
	k.tag(Vector2(at.x + k.P(26), top.position.y - k.P(10.5)), "友軍支援", 8.5)
	k.text(Vector2(at.x + k.P(54), top.position.y - k.P(10.5)), "選一種，再點地圖上的格子", 9.5, k.soft)
	for kind: String in PLANES:
		var kd: Dictionary = Support.KINDS[kind]
		var left := int(h.support.left[kind])
		var name := "sup_" + kind
		var r: Rect2 = b[name]
		var on := h.order == kind
		k.plate("plate_on" if on else ("plate_dn" if h.controls.is_held(name) else "plate"), r, Color.WHITE if left > 0 else Color(0.62, 0.62, 0.62))
		var col := k.good if on else (k.main if left > 0 else k.soft)
		k.icon(PLANES[kind], r.position + Vector2(k.P(18), r.size.y * 0.46), k.P(22), col)
		k.text(r.position + Vector2(k.P(32), r.size.y * 0.32), str(kd.n), 10.8, col, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - k.P(37))
		k.text(r.position + Vector2(k.P(32), r.size.y * 0.64), "剩 %d 次" % left, 9.0, k.hot if left > 0 else k.soft, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - k.P(37))
	var ready := h.order != "" and h.order_cell.x >= 0
	var say := "確認派機"
	if ready:
		say = "確認派機：%s → %s" % [str(Support.KINDS[h.order].n), Support.cell_name(h.order_cell.x, h.order_cell.y)]
	elif h.order != "":
		say = "點地圖選格子"
	k.plate_key(b["sup_go"], "plane", say, "dn" if h.controls.is_held("sup_go") and ready else "", not ready, "red" if ready else "")
	k.plate_key(b["map_close"], "close", "關閉", "dn" if h.controls.is_held("map_close") else "")
	for q: Array in [["tac_in", "plus"], ["tac_out", "minus"]]:
		k.plate_key(b[q[0]], q[1], "", "dn" if h.controls.is_held(q[0]) else "")
	# 圖例：照地圖上實際的記號畫
	var y := (b["map_close"] as Rect2).position.y - k.P(11)
	var x := at.x + k.P(6)
	for q: Array in [["dot", Color(1, 0.35, 0.27), "敵方"], ["dot", Color(1, 0.62, 0.2), "偵察到的"], ["dia", Color(0.94, 0.75, 0.3), "作戰目標"], ["me", Color(1, 0.88, 0.41), "座機"], ["air", Pointers.FOE, "敵機"], ["box", Pointers.FRIEND, "空投物資"], ["rail", Color.WHITE, "鐵路"]]:
		var c := Vector2(x, y)
		var n := k.P(4)
		match q[0]:
			"dot": k.on.draw_rect(Rect2(c - Vector2(n, n) * 0.6, Vector2(n, n) * 1.2), q[1])
			"air": MapMarks.aircraft(k.on, c, Vector2(0, -1), n * 0.13, false)
			"box": MapMarks.supply(k.on, c, n * 0.8, false)
			"rail":
				k.on.draw_line(c + Vector2(-n * 1.3, 0), c + Vector2(n * 1.1, 0), Color(0.93, 0.9, 0.82), n * 0.8)      # 圖例底下可能是深色：白底黑段
				k.on.draw_line(c + Vector2(-n * 0.45, 0), c + Vector2(n * 0.35, 0), Color(0.1, 0.085, 0.07), n * 0.45)
			"dia": _mark(k, [c + Vector2(0, -n), c + Vector2(n, 0), c + Vector2(0, n), c + Vector2(-n, 0)], q[1])
			"me": _mark(k, [c + Vector2(0, -n * 1.1), c + Vector2(n * 0.8, n), c + Vector2(-n * 0.8, n)], q[1])
		k.text(c + Vector2(k.P(8), 0), q[2], 8.8, k.soft)
		x += k.P(18) + k.width(q[2], 8.8)
	k.text(Vector2(at.x + w - k.P(2), y), "拖曳移動，兩指縮放", 8.8, k.soft, HORIZONTAL_ALIGNMENT_RIGHT, at.x + w - x - k.P(6))

## 圖例的記號：描一圈黑邊，底是紙的時候淡黃色也看得到
static func _mark(k: UiSkin, pts: PackedVector2Array, color: Color) -> void:
	k.on.draw_colored_polygon(pts, color)
	pts.append(pts[0])
	k.on.draw_polyline(pts, Color(0.05, 0.05, 0.04, 0.9), maxf(1.0, k.P(0.7)), true)
