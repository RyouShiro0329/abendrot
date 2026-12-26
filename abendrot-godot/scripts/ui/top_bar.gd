class_name TopBar
extends RefCounted
## 基地各頁最上面那一排：左邊分頁（整備、天賦、任務物資，各有圖示），中間機名，右邊軍階、功勳、補給券。
## 顏色與分頁有沒有框，照這一頁的介面風格（m.k）。

const TABS := [["loadout", "整備", "tools"], ["talents", "天賦", "rank"], ["store", "任務物資", "crate"]]
const HEIGHT := 34.0             # CSS 像素

## active＝現在是哪一個分頁；go＝按分頁要做什麼（收到分頁代號）
static func build(m: CssPage, active: String, go: Callable, title := "鐵鷲　二型", sub := "步行戰車　灰鴉") -> void:
	var x := m.P(16)
	for t: Array in TABS:
		var on: bool = active == t[0]
		var w: float = m._tw(str(t[1]), 12.6, 0.8) + m.P(33)
		var b := m._hot(go.bind(str(t[0])), x, m.P(4), w, m.P(30))
		b.name = "Tab_" + str(t[0])
		if m.k.boxed:                  # 儀表板、手冊：分頁一格一格框起來
			m._box("ink" if on else "open", 0, 0, w, m.P(30), b)
		var c := (m.k.tone("ink") if m.k.boxed else m.k.hot) if on else m.k.main
		m._put(Icons.node(t[2], m.P(14), c if on or m.k.boxed else m.k.accent), m.P(5), m.P(7), m.P(15), m.P(15), b)
		var l: Label = m._txt(str(t[1]), 12.6, c, 0.8, on)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		m._put(l, m.P(25), 0, w - m.P(25), m.P(29), b)
		if on and not m.k.boxed:
			m._fill(m.k.accent, 0, m.P(28.5), w, maxf(1.0, m.P(1)), b)
		x += w + m.P(8)
	if m.k.boxed:
		m._rule(0, m.P(34), m._s.x)
	var purse := wallet(m)
	var need: float = purse[1]
	m._put(purse[0], m._s.x - m.P(16) - need, m.P(7), need, m.P(22))
	# 中間：機名（左右兩邊讓出來的空間不夠就不寫）
	var from := x
	var to := m._s.x - m.P(24) - need
	var c := m._s.x / 2.0
	var half := minf(c - from, to - c)
	if half < m._tw(title, 14.0, 1.6, true) / 2.0:      # 正中央放不下：改放在剩下那一段的中間
		c = (from + to) / 2.0
		half = (to - from) / 2.0
	if title != "" and half >= m._tw(title, 14.0, 1.6, true) / 2.0:
		var n: Label = m._txt(title, 14.0, m.k.strong, 1.6, true)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		m._put(n, c - half, m.P(2), half * 2.0, m.P(20))
		var d: Label = m._txt(sub, 7.6, m.k.soft, 1.0)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		m._put(d, c - half, m.P(21), half * 2.0, m.P(11))

## 右上角那一排：軍階、功勳、補給券。回傳［節點, 總寬］
static func wallet(m: CssPage) -> Array:
	var right := HBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_END
	right.add_theme_constant_override("separation", roundi(m.P(4)))
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var next := Progress.RANKS[mini(Progress.rank() + 1, Progress.RANKS.size() - 1)][1] as int
	var need := 0.0
	for it: Array in [["rank", Progress.rank_name()], ["medal", "功勳 %d／%d" % [Progress.xp, next]], ["ticket", "補給券 %d" % Supply.available()]]:
		if right.get_child_count() > 0:
			right.add_child(_space(m.P(5)))
			need += m.P(13)
		right.add_child(Icons.node(it[0], m.P(13), m.k.accent))
		right.add_child(m._txt(str(it[1]), 11.2, m.k.main))
		need += m.P(17) + m._tw(str(it[1]), 11.2)
	return [right, need]

static func _space(w: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, 0)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c
