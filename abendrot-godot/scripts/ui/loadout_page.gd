class_name LoadoutPage
extends RefCounted
## 整備頁（選單的 loadout），外觀是金線明體（主人 2026-12-26 看樣張選的丁）：
## 左邊分組清單（武裝、機體、細部改裝、攜帶），每一列有縮圖、類別、現在裝的是什麼；中間機庫裡的座機；
## 下方中間四格數值（現在→換上後，細條上的白線是現在的值）；右邊是這一類的選項、說明與按鍵。最上面一排在 top_bar.gd，縮圖在 thumbs.gd。
## 點選項只是看：右邊換成它的說明，模型先裝上看樣子，數值列寫出換上後會變多少；按「購買」才扣補給券、按「裝上」才換（規則在 loadout_shop.gd）。
## m＝借排版小工具的選單頁（CssPage）。

const NOTE := Color8(188, 183, 169)
const NAME := Color8(222, 216, 202)
const EDGE := Color8(198, 162, 99)
const RULE := Color8(198, 162, 99, 62)
const LABEL := Color8(168, 159, 134)
const GOOD := Color8(170, 206, 140)
const BAD := Color8(240, 128, 96)

## 左邊清單的分組。沒列在這裡的新分類會自動排在最後一組
const SECTIONS := [["武裝", ["armR", "armL", "back", "ammo", "gat"]], ["機體", ["amR", "amL", "arm", "ad", "leg", "eng"]], ["細部改裝", ["muz", "breech", "skirt", "hyd", "sup", "fc"]], ["攜帶", ["kit", "store"]]]
const LEFT := 16.0               # 左欄的左緣與寬、右欄的寬（CSS 像素）
const LEFT_W := 166.0
const RIGHT_W := 188.0
const TOP := 44.0

var m: Menu
var cat := "armR"                # 選中的分類
var look := ""                   # 正在看的選項；空的＝看現在裝的那一個（任務物資的「不攜帶」也是空字串，所以另外用 _looking 記）
var _looking := false

func _init(host: Menu) -> void:
	m = host
	if DevArgs.has("cat"):                    # 開發用：--menu=loadout --cat=分類 --look=選項
		pick(DevArgs.text("cat"))
	if DevArgs.has("look"):
		view(DevArgs.text("look"))

## 換分類：從現在裝的那一個看起
func pick(key: String) -> void:
	cat = key
	look = ""
	_looking = false

func view(id: String) -> void:
	look = id
	_looking = true

func _id() -> String:
	return look if _looking else LoadoutShop.current(cat)

## 模型與數值要照哪一組配備顯示：看著哪個選項，就先當作換上了
func preview() -> Dictionary:
	return LoadoutShop.trial(cat, _id()).mod

## 全部分類（代號、名稱），照左邊清單的順序
static func categories() -> Array:
	var names := {"ammo": "主砲配彈", "kit": "野戰套件", "store": "任務物資"}
	for g: Array in Loadout.GROUPS:
		names[g[0]] = g[1]
	for sk in Fittings.SLOTS:
		names[sk] = str(Fittings.slot(sk).n)
	var list := []
	for s: Array in SECTIONS:
		for key: String in s[1]:
			list.append([key, names[key]])
			names.erase(key)
	for key: String in names:
		list.append([key, names[key]])
	return list

func build() -> void:
	# 兩邊與上下壓暗，中間留給機庫裡的座機
	m._hgrad([[0.0, Color8(9, 8, 6, 247)], [0.62, Color8(9, 8, 6, 214)], [1.0, Color8(9, 8, 6, 0)]], 0, 0, m.P(300), m._s.y)
	m._hgrad([[0.0, Color8(9, 8, 6, 0)], [0.34, Color8(9, 8, 6, 214)], [1.0, Color8(9, 8, 6, 247)]], m._s.x - m.P(310), 0, m.P(310), m._s.y)
	m._vgrad([[0.0, Color8(9, 8, 6, 0)], [1.0, Color8(9, 8, 6, 220)]], 0, 0, m._s.x, m.P(52))
	TopBar.build(m, "store" if cat == "store" else "loadout", _tab, TopBar.GOLD)
	_categories()
	_stats()
	_done()
	_head()
	if cat == "ammo":
		_ammo(m._scroll(_rx(), m.P(TOP + 28), m.P(RIGHT_W), m._s.y - m.P(TOP + 28 + 52), 0.0))
	else:
		_options()

func _rx() -> float:
	return m._s.x - m.P(16.0 + RIGHT_W)

func _tab(key: String) -> void:
	if key == "talents":
		m.show_page("talents")
		return
	if key == "store":
		pick("store")
	elif cat == "store":
		pick("armR")
	_seek = true
	m.show_page("loadout")

# ───────────── 左欄：分類 ─────────────

var _seek := true                # 剛進這一頁：把選中的那一列捲到看得見的地方

func _categories() -> void:
	var col := m._scroll(m.P(LEFT), m.P(TOP - 2), m.P(LEFT_W + 6), m._s.y - m.P(TOP + 6), 0.0)
	col.name = "Categories"
	var y := 0.0
	var at := 0.0
	var names := {}
	var rest := []
	for c: Array in categories():
		names[c[0]] = c[1]
		rest.append(c[0])
	var sections := SECTIONS.duplicate(true)
	for s: Array in sections:
		for key: String in s[1]:
			rest.erase(key)
	(sections[-1][1] as Array).append_array(rest)
	for s: Array in sections:
		var h := m._txt(str(s[0]), 9.4, Color8(214, 189, 135), 2.0, true)
		h.custom_minimum_size = Vector2(0, m.P(18))
		h.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		col.add_child(h)
		y += m.P(18)
		for key: String in s[1]:
			if key == cat:
				at = y
			col.add_child(_category(key, str(names[key])))
			y += m.P(31)
	if _seek:
		_seek = false
		_show_row.call_deferred(col.get_parent(), at, m.P(31))

func _category(key: String, title: String) -> Button:
	var on := key == cat
	var b := _line_item(on, m.P(31), func():
		pick(key)
		m.show_page(""))
	b.name = "Cat_" + key
	var id := LoadoutShop.current(key) if key != "ammo" else ""
	_thumb(key, id, b, m.P(5), m.P(3), m.P(43), m.P(25), false)
	var w := m.P(LEFT_W - 56)
	var l := m._txt(title, 8.4, LABEL, 0.4)
	l.clip_text = true
	m._put(l, m.P(54), m.P(3), w, m.P(11), b)
	m._put(RollLabel.new(_now(key), UiTheme.spaced(m.P(0.4), true), roundi(m.P(11.4)), UiTheme.YELLOW if on else NAME), m.P(54), m.P(13), w, m.P(16), b)
	return b

## 這一類現在裝的是什麼
static func _now(key: String) -> String:
	if key == "ammo":
		var out := []
		for q: Array in [["ap", "穿甲"], ["he", "高爆"], ["apds", "脫殼"]]:
			if int(Game.loadout.mod[q[0]]) > 0:
				out.append("%s %d" % [q[1], int(Game.loadout.mod[q[0]])])
		return "　".join(out)
	var it := LoadoutShop.item(key, LoadoutShop.current(key))
	return it.name if it else ""

## 沒有框的一列：選中時底是往右淡出的金色，左邊一條金線；每列下面一條細線
func _line_item(on: bool, h: float, go: Callable) -> Button:
	var b := UiTheme.item("", go, on)
	b.custom_minimum_size = Vector2(0, h)
	b.clip_text = true
	var u := ColorRect.new()
	u.color = RULE
	u.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(u)
	u.anchor_top = 1.0
	u.anchor_right = 1.0
	u.anchor_bottom = 1.0
	u.offset_top = -1.0
	if on:
		var bar := ColorRect.new()
		bar.color = EDGE
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m._put(bar, 0, 0, maxf(2.0, m.P(1.6)), h, b)
	return b

## 縮圖格：有外型的放模型縮圖，沒有的放圖示。dim＝還不能用
func _thumb(key: String, id: String, parent: Control, x: float, y: float, w: float, h: float, dim: bool) -> void:
	var box := Panel.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", UiTheme.box(Color8(20, 18, 13, 235), Color(EDGE, 0.42)))
	m._put(box, x, y, w, h, parent)
	var pic := Thumbs.gear(key, id)
	if pic != "":
		m._put(Thumbs.node("gear", pic, Color(1, 1, 1, 0.45) if dim else Color.WHITE), w * 0.04, h * 0.04, w * 0.92, h * 0.92, box)
	else:
		var d := h * 0.72
		m._put(Icons.node(Thumbs.gear_icon(key, id), d, Color(Color8(222, 184, 112), 0.45 if dim else 1.0)), (w - d) / 2.0, (h - d) / 2.0, d, d, box)

# ───────────── 右欄：選項、說明、按鍵 ─────────────

func _head() -> void:
	var title := ""
	for c: Array in categories():
		if c[0] == cat:
			title = c[1]
	var w := m.P(RIGHT_W)
	m._put(m._txt(title, 15.0, Color8(243, 235, 217), 1.6, true), _rx(), m.P(TOP - 2), w * 0.75, m.P(22))
	var n := m._txt("%d 種" % (3 if cat == "ammo" else LoadoutShop.items(cat).size()), 9.4, LABEL)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	m._put(n, _rx() + w * 0.75, m.P(TOP + 5), w * 0.25, m.P(13))
	_rule(_rx(), m.P(TOP + 21), w, EDGE)

func _rule(x: float, y: float, w: float, c := RULE) -> void:
	var u := ColorRect.new()
	u.color = c
	u.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m._put(u, x, y, w, 1)

## 右下角：回到基地
func _done() -> void:
	var b := m._box_button("完成", m.show_page.bind("home"), false, true, 12.6, 1.6)
	b.name = "Done"
	var st := UiTheme.box(Color(0, 0, 0, 0.25), EDGE)
	st.border_width_left = 0
	st.border_width_right = 0
	for s in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(s, st)
	b.add_theme_color_override("font_color", Color8(244, 212, 149))
	m._put(b, m._s.x - m.P(16 + 54), m._s.y - m.P(42), m.P(54), m.P(28))

func _options() -> void:
	var list := LoadoutShop.items(cat)
	var id := _id()
	var now: LoadoutShop.Item = null
	for it in list:
		if it.id == id:
			now = it
	if now == null:
		now = list[0]
	var x := _rx()
	var w := m.P(RIGHT_W)
	var top := m.P(TOP + 24)
	var bottom := m._s.y - m.P(42)
	# 由下往上排：動作鍵固定在最下面，不會被說明擠掉
	var act := _action(now)
	act.name = "Action"
	m._put(act, x, bottom, w - m.P(60), m.P(28))
	if now.more != "":
		bottom -= m.P(30)
		var more := _fit_button(now.more, func():
			if LoadoutShop.upgrade(cat, now.id):
				_paid()
			m.show_page(""), false, now.more_ok, 10.5, w)
		more.name = "More"
		m._put(more, x, bottom, w, m.P(26))
	bottom -= m.P(6)
	# 說明至少留 84（約五行），清單放不下的用捲的
	var row := m.P(37)
	var room := bottom - top
	var h := minf(row * list.size(), maxf(row * 2.5, room - m.P(84)))
	var col := m._scroll(x, top, w, h, 0.0)
	col.name = "Options"
	var rows := 0
	for it in list:
		col.add_child(_row(it, it == now, w - m.P(UiTheme.BAR_W), row))
		rows += 1
	var det := m._scroll(x + m.P(2), top + h + m.P(7), w - m.P(2), bottom - top - h - m.P(7), 2.0)
	det.name = "Detail"
	det.add_child(m._para(now.name, 12.0, UiTheme.SEL_TEXT))
	det.add_child(m._para(now.text, 10.8, NOTE))
	if now.state == "lock":
		det.add_child(m._para(now.why, 10.8, BAD))
	if rows * row > h:             # 清單比較長：讓正在看的那一列留在看得到的地方
		_show_row.call_deferred(col.get_parent(), list.find(now) * row, row)

func _show_row(sc: ScrollContainer, y: float, h: float) -> void:
	if is_instance_valid(sc) and (y < sc.scroll_vertical or y + h > sc.scroll_vertical + sc.size.y):
		sc.scroll_vertical = roundi(y + h - sc.size.y) if y + h > sc.scroll_vertical + sc.size.y else roundi(y)

## 一個選項：縮圖、名稱、重量或價格，右邊短標寫狀態（裝備中、要什麼軍階、手臂扛不動）。正在看的整列亮起來
func _row(it: LoadoutShop.Item, seen: bool, w: float, h: float) -> Button:
	var b := _line_item(seen, h, func():
		view(it.id)
		m.show_page(""))
	var on := it.state == "on"
	_thumb(cat, it.id, b, m.P(6), m.P(3.5), m.P(56), h - m.P(7), it.state == "lock")
	var warn := LoadoutShop.arm_warning(cat, it.id) if it.state != "lock" else ""
	var tag: String = warn if warn != "" and not on else it.tag
	var tw := m._tw(tag, 9.6, 0.0, true) + m.P(4) if tag != "" else 0.0
	var x := m.P(68)
	m._put(RollLabel.new(it.name, UiTheme.spaced(m.P(0.5), true), roundi(m.P(11.6)), UiTheme.YELLOW if seen or on else (NAME if it.state != "lock" else Color8(160, 154, 140))), x, m.P(4), w - x - tw - m.P(6), m.P(17), b)
	var sub := m._txt(LoadoutShop.weight_text(cat, it.id), 9.0, LABEL)
	sub.clip_text = true
	m._put(sub, x, m.P(21), w - x - tw - m.P(6), m.P(12), b)
	if tag != "":
		var t := m._txt(tag, 9.6, BAD if tag == warn else (UiTheme.YELLOW if on else (Color8(222, 190, 120) if it.state == "buy" else Color8(150, 144, 130))), 0.0, true)
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		t.clip_text = true                    # 還沒放進畫面的標籤會用預設字級量最小寬度，小畫面會被撐寬、字擠出框外
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m._put(t, w - tw - m.P(4), 0, tw, h, b)
	return b

## 字太長就縮小到放得下的按鍵
func _fit_button(text: String, go: Callable, on: bool, enabled: bool, size: float, w: float, spacing := 0.0) -> Button:
	var need := m._tw(text, size, spacing, false) + m.P(12)
	return m._box_button(text, go, on, enabled, size * minf(1.0, w / need), spacing if need <= w else 0.0)

## 最下面那顆鍵：購買、裝上，或寫出現在為什麼不能按
func _action(it: LoadoutShop.Item) -> Button:
	var w := m.P(RIGHT_W - 60)
	match it.state:
		"buy":
			var word := "兌換一件" if cat == "store" else "購買"
			return _fit_button("%s（%d 張補給券）" % [word, it.cost] if it.why == "" else "要 %d 張補給券，%s" % [it.cost, it.why], func():
				if LoadoutShop.buy(cat, it.id):
					_paid()
				view(it.id)
				m.show_page(""), true, it.why == "", 12.0, w)
		"own":
			return _fit_button("卸下" if it.id == "none" and Fittings.option(cat, "none").get("n", "不裝") == "不裝" else it.verb, func():
				LoadoutShop.equip(cat, it.id)
				view(it.id)
				m.show_page(""), true, true, 13.4, w, 4.0)
		"lock":
			return _fit_button("還不能用", func(): pass, false, false, 12.0, w)
	return _fit_button("攜帶中" if cat == "store" and it.id != "" else ("裝備中" if cat != "store" else "不攜帶"), func(): pass, false, false, 12.0, w)

func _paid() -> void:
	if Sound.i:
		Sound.i.tone(660, 990, 0.12, 0.06, "square")

# ───────────── 下方中間的數值列 ─────────────

## 載重、功重比、速度、車體耐久。正在看還沒裝上的選項時寫「現在→換上後」，變好的綠色、變差的紅色；細條是換上後的值，白線是現在的值
func _stats() -> void:
	var a := Game.loadout
	var b := LoadoutShop.trial(cat, _id())
	var wa := a.weights()
	var wb := b.weights()
	var da := a.derive()
	var db := b.derive()
	var x0 := m.P(LEFT + LEFT_W + 16)
	var ww := _rx() - m.P(16) - x0
	var y := m._s.y - m.P(48)
	m._hgrad([[0.0, Color8(9, 8, 6, 0)], [0.08, Color8(9, 8, 6, 214)], [0.92, Color8(9, 8, 6, 214)], [1.0, Color8(9, 8, 6, 0)]], x0 - m.P(10), y, ww + m.P(20), m.P(39))
	# 名稱、圖示、現在、換上後、寫法、單位、滿格是多少、越少越好
	var cells := [["載重", "weight", wa.total, wb.total, "%.1f", "／%.0f 噸" % wb.cap, wb.cap, true], ["功重比", "engine", wa.power, wb.power, "%.1f", " 匹/噸", 22.0, false],
		["速度", "speed", float(da.speed) * 100.0, float(db.speed) * 100.0, "%.0f", "%", 130.0, false], ["車體耐久", "shield", float(da.hull) * 100.0, float(db.hull) * 100.0, "%.0f", "%", 240.0, false]]
	var cw := ww / cells.size()
	for i in cells.size():
		var c: Array = cells[i]
		var x := x0 + i * cw + m.P(3)
		var w := cw - m.P(9)
		var from: String = c[4] % c[2]
		var to: String = c[4] % c[3]
		var col := Color8(255, 245, 221)
		if from != to:
			col = GOOD if (float(c[3]) < float(c[2])) == bool(c[7]) else BAD
		if i == 0 and wb.over:
			col = UiTheme.RED
		m._put(Icons.node(c[1], m.P(14), Color8(222, 184, 112)), x, y + m.P(9), m.P(15), m.P(15))
		var tx := x + m.P(19)
		m._put(m._txt(str(c[0]), 8.4, Color8(207, 187, 148)), tx, y + m.P(4), w, m.P(11))
		var value := to if from == to else "%s→%s" % [from, to]
		var unit := str(c[5])
		var room := w - m.P(19)
		var fs := minf(11.6, 11.6 * room / (m._tw(value, 11.6) + m._tw(unit, 8.0)))
		var vw := m._tw(value, fs) + m.P(0.5)
		m._put(m._txt(value, fs, col), tx, y + m.P(14), vw, m.P(16))
		m._put(m._txt(unit, 8.0 * fs / 11.6, LABEL), tx + vw, y + m.P(17.4), room - vw, m.P(12))
		var bar := y + m.P(32)
		_fill(tx, bar, room, m.P(1.6), Color8(70, 60, 40, 200))
		_fill(tx, bar, room * clampf(float(c[3]) / float(c[6]), 0.0, 1.0), m.P(1.6), UiTheme.RED if i == 0 and wb.over else Color8(222, 184, 112))
		_fill(tx + room * clampf(float(c[2]) / float(c[6]), 0.0, 1.0) - m.P(0.6), bar - m.P(1.4), maxf(1.0, m.P(1.2)), m.P(4.4), Color8(250, 246, 232))
	var head := "換上後：" if a.mod != b.mod else ""
	var warn := ""
	if wb.over:
		warn = "超重，無法出擊"
	elif wb.no_arm:
		warn = "手臂承重不足，無法出擊"
	else:
		for side in ["R", "L"]:
			if wb.arms[side].heavy:
				warn = "%s臂吃力：散布 ×1.6、裝填 ×1.15" % ("右" if side == "R" else "左")
	if warn != "":
		var l := m._txt(head + warn, 10.5, UiTheme.RED if wb.blocked else UiTheme.YELLOW, 0.0, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var lw := m._tw(head + warn, 10.5, 0.0, true) + m.P(60)       # 後面是機庫地板，墊一條深色底才看得清楚
		m._hgrad([[0.0, Color8(9, 8, 6, 0)], [0.25, Color8(9, 8, 6, 225)], [0.75, Color8(9, 8, 6, 225)], [1.0, Color8(9, 8, 6, 0)]], x0 + (ww - lw) / 2.0, y - m.P(21), lw, m.P(18))
		m._put(l, x0, y - m.P(21), ww, m.P(18))

func _fill(x: float, y: float, w: float, h: float, c: Color) -> void:
	var r := ColorRect.new()
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m._put(r, x, y, w, h)

# ───────────── 主砲配彈（不用錢，直接加減） ─────────────

func _ammo(col: VBoxContainer) -> void:
	var lo := Game.loadout
	var w := m.P(RIGHT_W)
	for q: Array in [["ap", "ap"], ["he", "fB"], ["apds", "fA"]]:
		var k: String = q[0]
		var open := Progress.unlocked("shell", k)
		var box := Control.new()
		box.custom_minimum_size = Vector2(0, m.P(58))
		col.add_child(box)
		var frame := Panel.new()
		frame.add_theme_stylebox_override("panel", UiTheme.box(Color8(20, 18, 13, 235), Color(EDGE, 0.42)))
		m._put(frame, 0, m.P(4), m.P(26), m.P(26), box)
		m._put(Icons.node(q[1], m.P(18), Color(Color8(222, 184, 112), 1.0 if open else 0.45)), m.P(4), m.P(4), m.P(18), m.P(18), frame)
		m._put(m._txt(str(Arsenal.SHELLS[k].name), 10.8, NAME if open else UiTheme.OFF_TEXT, 0.0, true), m.P(31), m.P(3), m.P(60), m.P(14), box)
		m._put(m._txt("%d 發" % int(lo.mod[k]) if open else "未解鎖", 9.6, UiTheme.YELLOW if open and int(lo.mod[k]) > 0 else LABEL), m.P(31), m.P(17), m.P(60), m.P(13), box)
		var bw := m.P(25)
		for i in 4:
			var step: int = [-5, -1, 1, 5][i]
			m._put(m._box_button("%+d" % step, func():
				lo.shift_shell(k, step)
				lo.save()
				m.show_page(""), false, open, 10.5), w - (4 - i) * m.P(26.5), m.P(4), bw, m.P(26), box)
		var note := m._para(LoadoutShop._mod_text("ammo", k), 9.4, LABEL, 1.25)
		m._put(note, 0, m.P(32), w, m.P(24), box)
		box.custom_minimum_size.y = m.P(36) + _lines(LoadoutShop._mod_text("ammo", k), 9.4, w) * m.P(12.4)
	col.add_child(m._para("一門短砲最多 %d 發；88 長砲管照比例換算成 %d 發。載滿時加別種彈，會自動換掉穿甲彈。戰場上按「彈種」切換。" % [lo.capacity("can"), lo.capacity("c88")], 10.4, NOTE))

## 這段字在這個寬度要排幾行（估算，寧可多不可少）
func _lines(text: String, size: float, w: float) -> int:
	var n := 0
	for part in text.split("\n"):
		n += maxi(1, ceili(m._tw(part, size) * 1.04 / w))
	return n
