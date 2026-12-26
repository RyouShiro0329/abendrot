class_name TalentPage
extends RefCounted
## 天賦頁（選單的 talents），外觀是紙本技術手冊（主人 2026-12-26 選的乙，共用工具在 paper.gd）。
## 左邊四條路線的索引籤，中間是這條路線的天賦：由上往下排，線連的是前置關係，中間寫「或」的兩個只能選一個；
## 右邊是正在看的那個天賦的說明、前置條件與按鍵。點天賦只是看內容，要按「投入」才會花點數。

## 每個天賦擺在哪裡：[第幾欄（0～3，可以是一半）, 第幾排]。前置一定在上面一排以上。沒列的（以後新增的）自動排在最下面
const AT := {
	"f1": [1.5, 0], "f2": [0.5, 1], "f3": [2, 1], "f4": [3, 1], "fB": [0, 2], "fA": [1, 2], "f5": [2, 2], "fY": [0, 3], "f6": [2, 3], "fX": [1.5, 4],
	"s1": [1.5, 0], "sA": [0, 1], "sB": [1, 1], "s2": [2, 1], "s3": [3, 1], "sX": [0, 2], "sY": [1, 2], "s4": [2.5, 2],
	"a1": [1.5, 0], "aA": [0, 1], "aB": [1, 1], "a2": [2, 1], "a3": [3, 1], "aX": [0, 2], "a4": [2, 2], "a5": [3, 2], "aY": [3, 3],
	"m1": [1.5, 0], "m2": [0, 1], "mB": [1, 1], "mA": [2, 1], "m3": [3, 1], "mX": [0.5, 2], "m4": [2, 2], "m5": [3, 2], "mY": [3, 3],
}
const PATHS := ["p_fire", "p_sup", "p_arm", "p_move"]
const TOP := 44.0                # CSS 像素
const LEFT_W := 98.0
const RIGHT_W := 186.0
const NODE_H := 38.0
const COLS := 4

var m: CssPage
var path := 0
var pick := ""
var _reset_ask := false          # 「全部重置」按過一次，等第二次確認

func _init(page: CssPage) -> void:
	m = page

func build() -> void:
	Paper.sheet(m, 0, 0, m._s.x, m._s.y)
	TopBar.build(m, "talents", func(key: String): m.show_page("loadout" if key == "loadout" else ("stores" if key == "store" else "talents")), TopBar.PAPER)
	var tree := Progress.tree()
	path = clampi(path, 0, tree.size() - 1)
	_index(tree)
	_tree(tree[path])
	_detail()

# ───────────── 左：路線索引籤 ─────────────

func _index(tree: Array) -> void:
	var h := minf(m.P(62), (m._s.y - m.P(TOP + 16)) / tree.size() - m.P(6))
	for i in tree.size():
		var b: Dictionary = tree[i]
		var on := i == path
		var w := m.P(LEFT_W)
		var btn := Paper.hot(m, func():
			path = i
			pick = ""
			m.show_page(""), m.P(16), m.P(TOP) + i * (h + m.P(6)), w, h)
		btn.name = "Path_%d" % i
		Paper.box(m, "ink" if on else "open", 0, 0, w, h, btn)
		var c := Paper.SHEET if on else Paper.INK
		m._put(Icons.node(PATHS[i % PATHS.size()], m.P(20), c), m.P(6), h / 2.0 - m.P(10), m.P(20), m.P(20), btn)
		var name := str(b.n)
		if name.length() > 5 and name.find("與") > 0:      # 太長的路線名斷在「與」前面，排兩行
			name = name.replace("與", "\n與")
		var l := m._txt(name, 10.8, c, 0.4, true)
		l.add_theme_constant_override("line_spacing", roundi(-m.P(1.5)))
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		m._put(l, m.P(31), m.P(4), w - m.P(34), h - m.P(19), btn)
		var got := 0
		for n: Dictionary in b.nodes:
			if Progress.has(str(n.id)):
				got += 1
		var cnt := m._txt("已投入 %d／%d" % [got, (b.nodes as Array).size()], 8.0, Color(c, 0.8))
		m._put(cnt, m.P(31), h - m.P(16), w - m.P(34), m.P(11), btn)

# ───────────── 中：天賦與前置關係 ─────────────

## 這條路線每個天賦的位置（欄、排）
static func places(b: Dictionary) -> Dictionary:
	var out := {}
	var last := 0
	for n: Dictionary in b.nodes:
		if AT.has(str(n.id)):
			out[str(n.id)] = AT[str(n.id)]
			last = maxi(last, int(AT[str(n.id)][1]))
	var extra := 0
	for n: Dictionary in b.nodes:
		if not out.has(str(n.id)):
			out[str(n.id)] = [extra % COLS, last + 1 + extra / COLS]
			extra += 1
	return out

func _tree(b: Dictionary) -> void:
	var x := m.P(16 + LEFT_W + 14)
	var w := m._s.x - m.P(16 + RIGHT_W + 14) - x
	m._put(m._txt(str(b.n), 15.0, Paper.INK, 1.6, true), x, m.P(TOP - 3), w * 0.6, m.P(22))
	var used := m._txt("已投入 %d 點　可用 %d 點" % [Progress.spent(), Progress.cap() - Progress.spent()], 10.0, Paper.INK)
	used.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	m._put(used, x + w * 0.5, m.P(TOP + 4), w * 0.5, m.P(14))
	Paper.rule(m, x, m.P(TOP + 21), w)
	var top := m.P(TOP + 27)
	var room := m._s.y - top - m.P(6)
	var sc: ScrollContainer = Paper.scroll(m, x - m.P(3), top, w + m.P(6), room, 0.0).get_parent()
	sc.name = "Tree"
	sc.get_child(0).free()                           # 樹要自己排位置，不用直排的欄
	var at := places(b)
	var rows := 1
	for id: String in at:
		rows = maxi(rows, int(at[id][1]) + 1)
	var step := clampf((room - 2.0 - m.P(NODE_H + 8)) / maxf(1.0, rows - 1), m.P(NODE_H + 16), m.P(76))
	var board := Board.new()
	board.unit = m.P(1)
	board.custom_minimum_size = Vector2(w, step * (rows - 1) + m.P(NODE_H + 8))
	board.mouse_filter = Control.MOUSE_FILTER_PASS
	sc.add_child(board)
	var cw := (w + m.P(12)) / COLS
	if pick == "" and not (b.nodes as Array).is_empty():
		pick = str(b.nodes[0].id)
	for n: Dictionary in b.nodes:
		var p: Array = at[str(n.id)]
		board.spots[str(n.id)] = Rect2(m.P(3) + float(p[0]) * cw, m.P(4) + int(p[1]) * step, cw - m.P(12), m.P(NODE_H))
	board.nodes = b.nodes
	for n: Dictionary in b.nodes:
		_node(board, n, board.spots[str(n.id)])

## 現在的狀態：[格子樣式, 寫什麼, 字的顏色]
static func state(n: Dictionary) -> Array:
	var id := str(n.id)
	var core := "核心・" if int(n.get("core", 0)) == 1 else ""
	if Progress.has(id):
		return ["ink", core + "已投入", Color(Paper.SHEET, 0.85)]
	if Progress.can_buy(id):
		return ["open", core + "可投入・%d 點" % int(n.c), Paper.RED]
	if str(n.ex) != "" and Progress.has(str(n.ex)):
		return ["off", core + "已選另一項", Paper.SOFT]
	if not Progress._req_ok(n, Progress.talents):
		return ["off", core + "還差前置", Paper.SOFT]
	return ["off", core + "點數不夠・%d 點" % int(n.c), Paper.SOFT]

func _node(board: Control, n: Dictionary, r: Rect2) -> void:
	var id := str(n.id)
	var st := state(n)
	var seen := id == pick
	var look: String = st[0]
	if seen:
		look = "inkpick" if look == "ink" else "pick"
	var b := Paper.hot(m, func():
		pick = id
		m.show_page(""), r.position.x, r.position.y, r.size.x, r.size.y, board)
	b.name = "T_" + id
	Paper.box(m, look, 0, 0, r.size.x, r.size.y, b)
	var c := Paper.SHEET if look.begins_with("ink") else (Paper.INK if st[0] != "off" or seen else Paper.SOFT)
	m._put(Icons.node(id if Icons.has(id) else PATHS[path % PATHS.size()], m.P(18), c), m.P(4.5), m.P(NODE_H / 2.0 - 9), m.P(18), m.P(18), b)
	var tx := m.P(26)
	var tw := r.size.x - tx - m.P(3)
	m._put(RollLabel.new(str(n.n), UiTheme.spaced(0.0, true), roundi(m.P(10.6)), c), tx, m.P(4), tw, m.P(16), b)
	var sub := m._txt(str(st[1]), 8.6, st[2] if not seen or st[0] != "off" else Paper.INK)
	sub.clip_text = true
	m._put(sub, tx, m.P(21), tw, m.P(12), b)

## 連線：前置在上、後續在下。兩邊都投入＝粗實線，前置已投入＝細實線，還沒＝虛線
class Board extends Control:
	var unit := 1.0
	var nodes: Array = []
	var spots := {}

	func _draw() -> void:
		var font := UiTheme.serif(true)
		for n: Dictionary in nodes:
			var to: Rect2 = spots[str(n.id)]
			var many := (n.r as Array).size() > 1
			for q in n.r:
				if not spots.has(str(q)):
					continue
				var from: Rect2 = spots[str(q)]
				var a := Vector2(from.get_center().x, from.end.y)
				var b := Vector2(to.get_center().x, to.position.y)
				# 橫線的高度：一個前置分給好幾個時靠上，好幾個前置合成一個時靠下，才不會看成同一條
				var bend := b.y - unit * (5.0 if many else 9.0)
				var mine := Progress.has(str(q))
				var both := mine and Progress.has(str(n.id))
				for e: Array in [[a, Vector2(a.x, bend)], [Vector2(a.x, bend), Vector2(b.x, bend)], [Vector2(b.x, bend), b]]:
					if (e[0] as Vector2).is_equal_approx(e[1]):
						continue
					if mine:
						draw_line(e[0], e[1], INK, unit * (2.0 if both else 1.0))
					else:
						draw_dashed_line(e[0], e[1], SOFT, maxf(1.0, unit * 0.8), unit * 2.4)
			var other: Variant = spots.get(str(n.ex))
			if other is Rect2 and (other as Rect2).position.x > to.position.x:      # 二選一的兩個中間寫「或」
				var fs := roundi(unit * 9.0)
				draw_string(font, Vector2(to.end.x, to.get_center().y + fs * 0.36), "或", HORIZONTAL_ALIGNMENT_CENTER, (other as Rect2).position.x - to.end.x, fs, RED)

	const INK := Paper.INK
	const SOFT := Paper.SOFT
	const RED := Paper.RED

# ───────────── 右：說明與按鍵 ─────────────

func _detail() -> void:
	var w := m.P(RIGHT_W)
	var x := m._s.x - m.P(16) - w
	var y := m.P(TOP - 2)
	var h := m._s.y - y - m.P(8)
	Paper.box(m, "frame", x, y, w, h)
	var sure := _reset_ask
	_reset_ask = false                       # 按了別的地方就不算
	var ix := x + m.P(9)
	var iw := w - m.P(18)
	var low := y + h - m.P(37)
	var n := Progress.node(pick)
	var id := str(n.get("id", ""))
	var own := Progress.has(id)
	var act := Paper.button(m, "退還" if own else "投入（%d 點）" % int(n.get("c", 0)), func():
		if own:
			Progress.refund(id)
			Game.loadout.fix()
			Game.loadout.save()
		else:
			Progress.buy(id)
			if Sound.i: Sound.i.tone(660, 990, 0.12, 0.06, "square")
		m.show_page(""), "open" if own else "ink", own or Progress.can_buy(id), 12.0, ix, low, iw - m.P(56), m.P(28), 1.0)
	act.name = "Action"
	var done := Paper.button(m, "完成", m.show_page.bind("home"), "open", true, 12.0, ix + iw - m.P(50), low, m.P(50), m.P(28), 1.0)
	done.name = "Done"
	Paper.button(m, "再按一次，退還全部天賦" if sure else "全部重置（免費）", func():
		if sure:
			Progress.reset()
			Game.loadout.fix()
			Game.loadout.save()
		else:
			_reset_ask = true
		m.show_page(""), "ink" if sure else "open", Progress.spent() > 0, 9.6, ix, low - m.P(27), iw, m.P(21)).name = "Reset"
	if n.is_empty():
		return
	m._put(Icons.node(id if Icons.has(id) else PATHS[path % PATHS.size()], m.P(20), Paper.INK), ix, y + m.P(9), m.P(20), m.P(20))
	m._put(RollLabel.new(str(n.n), UiTheme.spaced(m.P(0.8), true), roundi(m.P(14.0)), Paper.INK), ix + m.P(26), y + m.P(8), iw - m.P(26), m.P(22))
	Paper.rule(m, ix, y + m.P(34), iw)
	var det := Paper.scroll(m, ix, y + m.P(42), iw, low - m.P(32) - y - m.P(42), 5.0)
	det.name = "Detail"
	det.add_child(m._para(str(n.d), 11.2, Paper.INK))
	var st := state(n)
	det.add_child(m._para("花費 %d 點　%s" % [int(n.c), str(st[1]).get_slice("・%d" % int(n.c), 0)], 10.2, Paper.RED if st[0] == "open" else Paper.SOFT))
	if not (n.r as Array).is_empty():
		var any := int(n.get("any", 0)) == 1
		det.add_child(m._para("前置（有一個就行）" if any else "前置", 10.2, Paper.INK))
		for r in n.r:
			var have := Progress.has(str(r))
			det.add_child(m._para("　%s　%s" % [str(Progress.node(str(r)).get("n", r)), "已投入" if have else "還沒投入"], 10.2, Paper.GREEN if have else Paper.RED))
	if str(n.ex) != "":
		det.add_child(m._para("和「%s」只能選一個。" % str(Progress.node(str(n.ex)).get("n", n.ex)), 10.2, Paper.SOFT))
	if int(n.get("core", 0)) == 1:
		det.add_child(m._para("核心天賦：這條路線的最後一項。", 10.2, Paper.SOFT))
	if own:
		det.add_child(m._para("退還時，靠它當前置的也會一起退，點數全數拿回。", 10.2, Paper.SOFT))
