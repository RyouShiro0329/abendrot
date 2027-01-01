class_name CloudAsk
extends RefCounted
## 兩台裝置都有新進度時，蓋在選單上面問玩家要用哪一份（同步規則見 cloud_sync.gd）。
## 兩份並排：軍階、功勳、天賦、可用補給券、存檔時間。可以先不選，兩邊都不會動。
## m＝借排版小工具的選單頁（CssPage）。

static func build(m: CssPage, c: Dictionary, choose: Callable, later: Callable) -> void:
	m._fill(Color(0, 0, 0, 0.6), 0, 0, m._s.x, m._s.y).mouse_filter = Control.MOUSE_FILTER_STOP      # 後面的東西變暗，也點不到
	var w := minf(m.P(470), m._s.x - m.P(24))
	var h := minf(m.P(268), m._s.y - m.P(20))
	var p := m._panel((m._s.x - w) / 2.0, (m._s.y - h) / 2.0, w, h)
	p.theme = m.k.theme(m._s)
	m._put(m._txt("兩邊都有新進度", 16.0, m.k.strong, 1.5, true), m.P(14), m.P(9), w - m.P(28), m.P(24), p)
	m._put(m._para("這台裝置和雲端各自玩過，只能留一份。另一份會被換掉。", 11.4, m.k.soft), m.P(14), m.P(35), w - m.P(28), m.P(18), p)
	var cw := (w - m.P(28) - m.P(10)) / 2.0
	var ch := h - m.P(62) - m.P(46)
	for i in 2:
		var d: Dictionary = c.here if i == 0 else c.there
		var box := m._box("cell", m.P(14) + i * (cw + m.P(10)), m.P(60), cw, ch, p)
		m._put(m._txt(["這台裝置", "雲端"][i], 13.0, m.k.accent, 0.0, true), m.P(10), m.P(6), cw - m.P(20), m.P(20), box)
		var y := m.P(28)
		for line: Array in facts(d, i == 0):
			m._put(m._txt(line[0], 11.4, m.k.soft), m.P(10), y, m.P(56), m.P(17), box)
			m._put(m._txt(line[1], 12.0, m.k.main), m.P(66), y, cw - m.P(72), m.P(17), box)
			y += m.P(17)
		m._put(m._box_button(["用這台裝置的", "用雲端的"][i], choose.bind(i == 1), true, true, 12.6), m.P(8), ch - m.P(40), cw - m.P(16), m.P(34), box)
	m._put(m._box_button("先不選，晚點再決定", later, false, true, 11.6), m.P(14), h - m.P(41), w - m.P(28), m.P(33), p)

static func facts(d: Dictionary, here: bool) -> Array:
	var s: Dictionary = d.get("supply", {}) if d.get("supply") is Dictionary else {}
	var k: Dictionary = s.get("stock", {}) if s.get("stock") is Dictionary else {}
	var xp := int(d.get("xp", 0))
	var rank := ""
	for r: Array in Progress.RANKS:
		if xp >= int(r[1]):
			rank = str(r[0])
	var at := Time.get_datetime_dict_from_unix_time(int(d.get("at", 0)) + int(Time.get_time_zone_from_system().bias) * 60)
	return [["軍階", rank], ["功勳", str(xp)], ["天賦", "%d 個" % (d.get("talents", []) as Array).size()],
		["補給券", "%d 張可用" % maxi(0, int(s.get("earned", 0)) - int(s.get("spent", 0)) - int(k.get("spent", 0)))],
		["時間", "現在" if here else "%d 月 %d 日 %02d:%02d" % [at.month, at.day, at.hour, at.minute]]]
