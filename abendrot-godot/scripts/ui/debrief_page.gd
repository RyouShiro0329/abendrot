class_name DebriefPage
extends RefCounted
## 任務結算頁（選單的 debrief）：第一頁是結果、補給券、維修費、功勳、作戰目標；按「數據報告」看第二頁：幀數、各武器命中率、受到的傷害來源、目標完成時間。
## 第二頁排成三欄，一張截圖就看得完（主人 2026-12-26）。資料來自 Game.result（battle/settlement.gd 寫的），數據在 result.stats（battle/battle_stats.gd、frame_log.gd）。
## m＝借排版小工具的選單頁（CssPage）。

const TOP := 8                   # 傷害來源最多列幾種，其餘合成一列

var m: CssPage
var full := DevArgs.has("report")      # 正在看數據報告（開發用：--menu=debrief --report 直接打開）

func _init(host: CssPage) -> void:
	m = host

func build() -> void:
	Settlement.unread = false
	if full:
		_report(Game.result, Game.result.get("stats", {}))
	else:
		_result(Game.result)

func _turn(on: bool) -> void:
	full = on
	m.show_page("")

func _leave() -> void:
	full = false
	m.show_page("home")

# ───────────── 第一頁：結果 ─────────────

func _result(r: Dictionary) -> void:
	var won: bool = r.get("won", false)
	var w := maxf(m.P(404), m.X(0.46))
	var h := minf(m.P(334), m._s.y - m.P(16))
	var p := m._panel((m._s.x - w) / 2.0, (m._s.y - h) / 2.0, w, h)
	p.theme = m.k.theme(m._s)
	m._put(Icons.node("star" if won else "skull", m.P(20), m.k.accent if won else m.k.warn), m.P(14), m.P(11), m.P(20), m.P(20), p)
	m._put(m._txt("作戰勝利" if won else "作戰失敗", 17.0, m.k.strong, 2.0, true), m.P(41), m.P(8), m.P(120), m.P(26), p)
	var why := m._txt(str(r.get("reason", "")), 10.8, m.k.soft)
	why.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	why.clip_text = true
	m._put(why, m.P(150), m.P(14), w - m.P(164), m.P(18), p)
	m._rule(m.P(14), m.P(37), w - m.P(28), p)
	var col := m._scroll(m.P(14), m.P(42), w - m.P(28), h - m.P(98), 3.0, p)
	var tp: Dictionary = r.get("vouchers", {})
	var got := int(tp.get("goal", 0)) + int(tp.get("kill", 0)) + int(tp.get("mission", 0))
	_fact(col, "aim", "擊毀", "%d" % int(r.get("kills", 0)), "%s　作戰時間 %s" % [str(r.get("mission", "")), _clock(int(r.get("time", 0)))])
	_fact(col, "ticket", "補給券", "+%d" % got, "作戰目標 %d、擊毀 %d、任務獎勵 %d。現有 %d 張" % [int(tp.get("goal", 0)), int(tp.get("kill", 0)), int(tp.get("mission", 0)), Supply.available()])
	var bill: Dictionary = r.get("bill", {})               # 維修帳單（battle/repair_bill.gd）
	if int(bill.get("total", 0)) > 0:
		var parts := "、".join((bill.lines as Array).map(func(l: Array) -> String: return "%s %d" % l))
		var cut := "（原價 %d，最多收這場的一半）" % int(bill.total) if int(bill.paid) < int(bill.total) else ""
		_fact(col, "tools", "維修費", "-%d" % int(bill.paid), parts + cut, "warn")
	elif not bill.is_empty():
		_fact(col, "tools", "維修費", "0", "座機沒有損壞")
	_fact(col, "medal", "功勳", "+%d" % int(r.get("xp", 0)), "軍階 %s%s" % [str(r.get("rank", Progress.rank_name())), "（晉升）" if r.get("promoted", false) else ""])
	var goals: Array = r.get("objectives", [])
	if not goals.is_empty():
		col.add_child(m._gap(2))
		m._section(col, "star", "作戰目標　%d／%d" % [goals.filter(func(o: Dictionary) -> bool: return o.done).size(), goals.size()])
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", roundi(m.P(12)))
		grid.add_theme_constant_override("v_separation", roundi(m.P(3)))
		col.add_child(grid)
		for o: Dictionary in goals:
			var row := HBoxContainer.new()
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_theme_constant_override("separation", roundi(m.P(5)))
			row.add_child(Icons.node(Icons.goal(str(o.n)), m.P(15), m.k.accent if o.done else m.k.soft))
			var l := m._txt(str(o.n), 11.6, m.k.main if o.done else m.k.soft)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
			if o.done:
				row.add_child(Icons.node("check", m.P(13), m.k.good))
			grid.add_child(row)
	if r.get("cut", false):
		col.add_child(m._para("一場作戰要一口氣打完：中途關掉遊戲，就照當時的戰果結算。", 11.5, m.k.soft))
	if not won:
		col.add_child(m._para("沒完成任務：已經拿到的擊毀與目標補給券保留，拿不到任務獎勵。", 11.5, m.k.soft))
	var bw := w - m.P(28)
	m._put(m._box_button("確認", _leave, true, true, 13.2), m.P(14), h - m.P(50), bw * 0.6 - m.P(4), m.P(40), p)
	m._put(m._box_button("數據報告", _turn.bind(true), false, not (r.get("stats", {}) as Dictionary).is_empty(), 13.2), m.P(14) + bw * 0.6 + m.P(4), h - m.P(50), bw * 0.4 - m.P(4), m.P(40), p)

## 結算的一行：圖示、項目、大字數值、右邊說明
func _fact(col: VBoxContainer, icon: String, name: String, value: String, note: String, role := "main") -> void:
	var tint: Color = m.k.get(role)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(m.P(6)))
	row.add_child(Icons.node(icon, m.P(15), m.k.accent))
	for q: Array in [[name, 11.6, m.k.soft, 52.0, false], [value, 13.4, tint, 44.0, true]]:
		var l := m._txt(str(q[0]), q[1], q[2], 0.0, q[4])
		l.custom_minimum_size = Vector2(m.P(q[3]), 0)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(l)
	var n := m._para(note, 11.0, m.k.soft if role == "main" else tint, 1.25)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(n)
	col.add_child(row)

# ───────────── 第二頁：數據報告 ─────────────

func _report(r: Dictionary, s: Dictionary) -> void:
	var gap := m.P(9)
	var w := m._s.x - gap * 2.0
	var h := m._s.y - gap * 2.0
	var p := m._panel(gap, gap, w, h, "deep")
	p.theme = m.k.theme(m._s)
	m._put(m._txt("數據報告", 15.0, m.k.strong, 2.0, true), m.P(14), m.P(8), m.P(110), m.P(24), p)
	var head := "%s　%s　%s　擊毀 %d" % [str(r.get("mission", "")), "勝利" if r.get("won", false) else str(r.get("reason", "失敗")), _clock(int(r.get("time", 0))), int(r.get("kills", 0))]
	m._put(m._txt(head, 11.5, m.k.main), m.P(120), m.P(11), w - m.P(134), m.P(20), p)
	var inner := w - m.P(28)
	var space := m.P(18)
	var cw := (inner - space * 2.0) / 3.0
	var top := m.P(38)
	var ch := h - top - m.P(52)
	var cols: Array[VBoxContainer] = []
	for i in 3:
		cols.append(m._scroll(m.P(14) + i * (cw + space), top, cw, ch, 2.0, p))
	_frames(cols[0], s.get("fps", {}))
	_shape(cols[0], s)
	_guns(cols[1], s.get("guns", []))
	_goals(cols[1], r, s.get("goals", []))
	_taken(cols[2], s)
	m._put(m._box_button("返回結算", _turn.bind(false), false, true, 12.5), m.P(14), h - m.P(46), m.P(130), m.P(38), p)
	m._put(m._box_button("確認", _leave, true, true, 12.5), w - m.P(144), h - m.P(46), m.P(130), m.P(38), p)
	m._put(m._txt(_machine(), 9.0, m.k.soft), m.P(156), h - m.P(34), w - m.P(312), m.P(16), p)

func _frames(col: VBoxContainer, f: Dictionary) -> void:
	_head(col, "screen", "幀數（每秒幾格畫面）")
	if float(f.get("avg", 0.0)) <= 0.0:
		_row(col, "時間太短，沒有量到", "")
		return
	_row(col, "平均", "%d" % roundi(f.avg), _tint(float(f.avg)))
	_row(col, "最差的 1%", "%d" % roundi(f.low), _tint(float(f.low)))
	var slow: Array = f.get("slow", [])
	if slow.size() == 4:
		_row(col, "最慢的 10 秒", "%d" % roundi(slow[0]), _tint(float(slow[0])))
		_row(col, "　%s、%s 格、附近 %d 台" % [_clock(int(slow[1])), str(slow[2]), int(slow[3])], "", "soft")
	_row(col, "卡頓（超過 0.1 秒）", "%d 次" % int(f.hitch))
	_row(col, "最久的一次", "%.2f 秒" % (int(f.worst) / 1000.0))

func _shape(col: VBoxContainer, s: Dictionary) -> void:
	_head(col, "mech", "座機")
	_row(col, "車體耐久最低", "%d%%" % roundi(float(s.get("hull_low", 1.0)) * 100.0))
	_row(col, "手臂、腿停擺", "%d 次" % int(s.get("stalls", 0)))
	_row(col, "停車大修", "%d 次" % int(s.get("repairs", 0)))
	_row(col, "用掉備件", "%d 份" % int(s.get("spares", 0)))
	var calls: Array = s.get("support", [])
	_row(col, "友軍支援", "、".join(calls.map(func(c: Array) -> String: return "%s %d" % [c[0], int(c[1])])) if not calls.is_empty() else "沒有用")

func _guns(col: VBoxContainer, guns: Array) -> void:
	_head(col, "aim", "武器命中率")
	if guns.is_empty():
		_row(col, "沒有開火", "")
	for g: Array in guns:
		var shots := int(g[1])
		if shots == 0:                 # 友軍轟炸：不是座機打的，只有傷害
			_row(col, str(g[0]), "傷害 %d" % int(g[4]))
			continue
		if str(g[0]) == Demolition.NAME:
			_row(col, "貼牆爆破", "炸毀 %d 座" % int(g[2]))
			_row(col, "　裝了 %d 份炸藥" % shots, "", "soft")
			continue
		_row(col, str(g[0]), "%d%%" % roundi(100.0 * int(g[2]) / shots))
		var stopped := int(g[5]) if g.size() > 5 else 0      # 第 158 版以前的報告沒有這一項
		_row(col, "　%d 發中 %d%s%s、傷害 %d" % [shots, int(g[2]), "、跳彈 %d" % int(g[3]) if int(g[3]) > 0 else "", "、沒打穿 %d" % stopped if stopped > 0 else "", int(g[4])], "", "soft")

func _goals(col: VBoxContainer, r: Dictionary, goals: Array) -> void:
	_head(col, "clock", "作戰目標完成時間")
	var when := {}
	for g: Array in goals:
		when[str(g[0])] = int(g[1])
	var grid := GridContainer.new()      # 一列兩項，七項目標才排得進一個畫面
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", roundi(m.P(16)))
	grid.add_theme_constant_override("v_separation", roundi(m.P(2)))
	col.add_child(grid)
	for o: Dictionary in r.get("objectives", []):
		var sec: int = when.get(str(o.n), -1)
		_row(grid, str(o.n), "%d:%02d" % [sec / 60, sec % 60] if sec >= 0 else "—", "main" if sec >= 0 else "soft")

func _taken(col: VBoxContainer, s: Dictionary) -> void:
	var list: Array = s.get("taken", [])
	var sum := 0
	for t: Array in list:
		sum += int(t[2])
	_head(col, "warn", "受到的傷害　合計 %d" % sum)
	if str(s.get("killer", "")) != "":
		_row(col, "致命一擊", str(s.killer), "warn")
	if sum == 0:
		_row(col, "沒有受傷", "")
		return
	for i in mini(TOP, list.size()):
		var t: Array = list[i]
		_row(col, str(t[0]), "%d（%d%%）" % [int(t[2]), roundi(100.0 * int(t[2]) / sum)])
		_bar(col, float(t[2]) / maxf(1.0, float(list[0][2])))
	if list.size() > TOP:
		var rest := 0
		for t: Array in list.slice(TOP):
			rest += int(t[2])
		_row(col, "其他 %d 種" % (list.size() - TOP), "%d" % rest, "soft")

# ───────────── 小工具 ─────────────

static func _clock(sec: int) -> String:
	return "%d 分 %02d 秒" % [sec / 60, sec % 60]

func _tint(fps: float) -> String:
	return "good" if fps >= 45.0 else ("warn" if fps >= 25.0 else "bad")

func _head(col: VBoxContainer, icon: String, text: String) -> void:
	if col.get_child_count() > 0:
		col.add_child(m._gap(6))
	m._section(col, icon, text, 11.5)

## 一列：左邊名稱（放不下就換行）、右邊數字
func _row(col: Container, left: String, right: String, role := "main") -> void:
	var tint: Color = m.k.get(role)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(m.P(6)))
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var a := m._para(left, 11.0, tint, 1.2)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(a)
	if right != "":
		var b := m._txt(right, 11.0, tint)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(b)
	col.add_child(row)

func _bar(col: VBoxContainer, share: float) -> void:
	var bg := ColorRect.new()
	bg.color = Color(m.k.line, 0.35)
	bg.custom_minimum_size = Vector2(0, maxf(2.0, m.P(2.5)))
	var fg := ColorRect.new()
	fg.color = Color(m.k.bad, 0.8)
	fg.anchor_right = share
	fg.anchor_bottom = 1.0
	bg.add_child(fg)
	col.add_child(bg)

## 頁尾：版本、螢幕、像素大小、顯示晶片。幀數要對照這些才有意義；只顯示在這裡，不會上傳
func _machine() -> String:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://apk_version.json")) if FileAccess.file_exists("res://apk_version.json") else null
	var ver := str((v as Dictionary).get("name", Game.VERSION)) if v is Dictionary else Game.VERSION
	return "版本 %s　螢幕 %d×%d　像素 %d　%s" % [ver, roundi(m._s.x), roundi(m._s.y), int(Game.settings.px), RenderingServer.get_video_adapter_name()]

## 開發用（--menu=debrief）：一份欄位都有值的範例
static func sample() -> Dictionary:
	return {mission = "布雷瓦勒戰役", won = false, reason = "作戰目標沒有全部完成就撤離", kills = 27, time = 754.0, objectives = [{n = "灘頭砲廓", done = true}, {n = "海岸砲台", done = true}, {n = "近砲兵陣地", done = false}, {n = "中砲兵陣地", done = false}, {n = "遠砲兵陣地", done = false}, {n = "勒弗雷機場", done = false}, {n = "指揮中樞", done = false}],
		vouchers = {kill = 8, goal = 20, mission = 0}, bill = {lines = [["車體", 5], ["右臂主砲", 4], ["左臂旋轉機砲", 3], ["左側裝甲", 1], ["右腿", 3]], total = 16, paid = 14}, xp = 420,
		stats = {guns = [["旋轉機砲", 846, 412, 61, 1630], ["主砲", 58, 41, 9, 3120], ["飛彈", 8, 6, 0, 410], ["友軍轟炸", 0, 0, 0, 380]], killer = "M272 海岸砲廓（15 公分）",
			taken = [["M272 海岸砲廓（15 公分）", 6, 214], ["托布魯克坑（雙聯 MG 42）", 131, 156], ["近砲兵陣地", 4, 97], ["灘頭落彈", 3, 61], ["3.7 公分 FlaK 36（Opel 卡車）", 17, 52], ["Totengräber Ausf.A", 9, 44], ["地雷", 1, 38], ["PaK 43/41 側射砲廓", 1, 36], ["Leichenbitter", 12, 20], ["Nebelwerfer 41 六管火箭砲", 2, 14], ["禿鷲", 1, 8]],
			stalls = 4, hull_low = 0.31, goals = [["灘頭砲廓", 268], ["海岸砲台", 611]], repairs = 2, spares = 1, support = [["空投", 1], ["維修箱", 1], ["轟炸", 1]],
			fps = {avg = 52.4, low = 23.1, slow = [31.2, 422, "G12", 34], hitch = 7, worst = 412}}}
