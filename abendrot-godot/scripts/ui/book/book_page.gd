class_name BookPage
extends RefCounted
## 戰地百科的頁面，版面是攤開的一本手冊（主人 2026-12-26 看樣張選的乙），外觀照系統設定選的介面風格（m.k）。
## 版面（舊版 800×360 的比例）：最左邊一排分類索引籤；左頁是這個分類的單位清單（照世代分段，線描縮圖、名稱、定位）；
## 右頁上面是插圖——真正的模型即時算繪（可以切成線描、透視、裝甲），手指拖著轉，部位標註跟著模型走（book_tags.gd）；右邊一欄是規格與全部部位；
## 插圖下面是簡介、戰法、對策（或部位的說明），最下面一排是動作鍵。
## 整頁只在進來時建一次：換單位、換部位、換檢視都是就地更新，清單不重建，所以不會捲回最上面（這個毛病以前是每點一下就整頁重建造成的）。
## 分工：模型舞台 book_stage.gd、部位標註 book_tags.gd、動作展示 book_demo.gd、資料與分類 book_data.gd、文字正本 assets/data/book.json。

const CAT_ICON := {"me": "mech", "ally": "shield", "leg": "leg", "veh": "tank", "rail": "train", "air": "plane", "gun": "battery", "fort": "bunker", "site": "facility"}
const TOP := 40.0                # 書的上緣（CSS 像素）
const TAB_W := 56.0
const LIST_W := 176.0
const TABLE_W := 142.0
const ROW := 42.0

## 記住上次看到哪裡（離開百科再回來還在同一台）
static var cat := "leg"
static var file := ""
static var part := "all"
static var mode := ""             # 空的＝照介面風格的預設（紙本看線描，其他看原色）

var m: CssPage                   # 選單（借它的排版小工具：P、_put、_scroll、_txt、_para）
var stage := BookStage.new()
var tags: BookTags
var demo := BookDemo.new()
var unit: Unit
var entries: Array = []
var _list: VBoxContainer
var _head: Control               # 左頁標題
var _name: Control               # 右頁標題
var _caption: Label
var _table: VBoxContainer
var _info: VBoxContainer
var _acts: Control
var _buttons := {"cat": {}, "unit": {}, "row": {}, "part": {}, "mode": {}, "act": {}}
var _solo: Button
var started := false             # 第一台載入了沒

func build(menu: CssPage) -> void:
	m = menu
	entries = BookData.entries()
	var s: Vector2 = m._s
	# 桌面與上面一排
	m._box("desk", 0, 0, s.x, s.y)
	var light := m.k.on_desk
	m._put(Icons.node("book", m.P(17), light), m.P(12), m.P(9), m.P(17), m.P(17))
	m._put(m._txt("戰地百科", 14.0, light, 1.6, true), m.P(34), m.P(7), m.P(120), m.P(21))
	m._button("返回基地", m.show_page.bind("home"), false, true, 11.0, s.x - m.P(78), m.P(6), m.P(70), m.P(26)).name = "Home"
	m._button("設定", m.show_page.bind("settings"), false, true, 11.0, s.x - m.P(128), m.P(6), m.P(44), m.P(26)).name = "Settings"
	var y := m.P(TOP)
	var h := s.y - y - m.P(7)
	_index(y, h)
	# 兩頁紙，中間是書脊的陰影
	var lx := m.P(TAB_W + 5)
	var lw := m.P(LIST_W)
	var rx := lx + lw
	var rw := s.x - rx - m.P(8)
	m._box("shadow", lx + m.P(2), y + m.P(3), lw + rw, h)
	m._panel(lx, y, lw, h, "sheet")
	m._panel(rx, y, rw, h, "sheet")
	m._box("spine", rx - m.P(9), y, m.P(18), h)
	# 左頁：清單
	_head = Control.new()
	m._put(_head, lx + m.P(8), y + m.P(5), lw - m.P(16), m.P(22))
	m._rule(lx + m.P(8), y + m.P(27), lw - m.P(16))
	_list = m._scroll(lx + m.P(6), y + m.P(32), lw - m.P(13), h - m.P(37), 0.0)
	# 右頁：標題、插圖、規格表、說明、動作鍵
	var x := rx + m.P(11)
	var w := rw - m.P(20)
	_name = Control.new()
	m._put(_name, x, y + m.P(4), w, m.P(23))
	m._rule(x, y + m.P(27), w)
	var fw := w - m.P(TABLE_W + 8)
	var fy := y + m.P(33)
	var fh := (h - m.P(33 + 34)) * 0.7
	_figure(x, fy, fw, fh)
	_table = m._scroll(x + fw + m.P(8), fy, m.P(TABLE_W), h - m.P(33 + 7), 0.0)
	_info = m._scroll(x, fy + fh + m.P(5), fw, h - m.P(33 + 34 + 5) - fh, 2.0)
	_acts = Control.new()
	m._put(_acts, x, y + h - m.P(31), fw, m.P(25))
	_start.call_deferred()         # 舞台放進畫面的下一刻才準備好，那時再載入第一台

## 最左邊：分類索引籤（圖示＋名稱）
func _index(y: float, h: float) -> void:
	var shown := BookData.cats().filter(func(c: Array) -> bool: return entries.any(func(e: Dictionary) -> bool: return e.cat == c[0]))
	var each := (h - m.P(8)) / shown.size()
	for i in shown.size():
		var c: Array = shown[i]
		var b := m._hot(_pick_cat.bind(str(c[0])), m.P(6), y + m.P(4) + i * each, m.P(TAB_W + 1), each - m.P(3))
		b.name = "Cat_" + str(c[0])
		var under := m._box("tab", 0, 0, b.size.x, b.size.y, b)
		var icon := Icons.node(CAT_ICON.get(c[0], "book"), m.P(16), Color.WHITE)
		m._put(icon, (b.size.x - m.P(16)) / 2.0, b.size.y / 2.0 - m.P(15), m.P(16), m.P(16), b)
		var l := m._txt(str(c[1]), 9.0, m.k.main, 0.0, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		m._put(l, 0, b.size.y / 2.0 + m.P(1), b.size.x, m.P(13), b)
		_buttons.cat[c[0]] = [b, under, "tab", [l, icon]]

func _figure(x: float, y: float, w: float, h: float) -> void:
	m._box("open", x, y, w, h)
	var grid := Grid.new()
	grid.cell = m.P(12)
	grid.color = Color(m.k.accent, 0.2)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m._put(grid, x + m.P(1), y + m.P(1), w - m.P(2), h - m.P(2))
	stage.grain = roundf(m.P(0.55))
	stage.dress(m.k)
	m._put(stage, x + m.P(1), y + m.P(1), w - m.P(2), h - m.P(2))
	stage.add_child(demo)
	demo.stage = stage
	tags = BookTags.new(m, stage)
	tags.picked.connect(func(key: String): _pick_part("all" if key == part else key))      # 再點一次同一個標註＝回到整台
	m._put(tags, x + m.P(1), y + m.P(1), w - m.P(2), h - m.P(2))
	_caption = m._txt("", 8.8, m.k.main)
	m._put(_caption, x + m.P(7), y + h - m.P(16), w * 0.6, m.P(13))
	# 左上：檢視；右上：單獨顯示；右下：放大縮小
	var bx := x + m.P(4)
	for o: Array in [["normal", "線描"], ["color", "原色"], ["xray", "透視"], ["armor", "裝甲"]]:
		_buttons.mode[o[0]] = _chip(str(o[1]), _pick_mode.bind(str(o[0])), bx, y + m.P(4), m.P(30))
		bx += m.P(32)
	var solo := _chip("單獨看", func():
		stage.solo = not stage.solo
		_look(_buttons.solo, stage.solo), x + w - m.P(42), y + m.P(4), m.P(38))
	_buttons.solo = solo
	_solo = solo[0]
	_chip("＋", func(): stage.zoom_by(0.8), x + w - m.P(44), y + h - m.P(19), m.P(19))
	_chip("－", func(): stage.zoom_by(1.25), x + w - m.P(23), y + h - m.P(19), m.P(19))

func _chip(text: String, go: Callable, x: float, y: float, w: float, parent: Control = null, h := 15.0, size := 9.2) -> Array:
	var b := m._hot(go, x, y, w, m.P(h), parent)
	var under := m._box("open", 0, 0, w, m.P(h), b)
	var l := m._txt(text, size, m.k.main, 0.0, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	m._put(l, 0, 0, w, m.P(h), b)
	return [b, under, "open", [l]]

func _start() -> void:
	if not entries.any(func(e: Dictionary) -> bool: return e.file == file):
		file = ""
	_pick_cat(cat if _buttons.cat.has(cat) else str(_buttons.cat.keys()[0]), true)
	_pick_mode(mode)
	started = true

## 一顆鍵選中與沒選中的樣子。c＝[按鍵, 底框, 平常的樣式, 要換色的字與圖示]
func _look(c: Array, on: bool, picked := "ink") -> void:
	var under: SkinBox = c[1]
	under.look = picked if on else str(c[2])
	under.queue_redraw()
	for n: Control in c[3]:
		var tint := m.k.tone(under.look)
		if n is Label:
			n.add_theme_color_override("font_color", tint)
		else:
			n.modulate = tint

func _mark(group: String, key: String) -> void:
	for k: String in _buttons[group]:
		_look(_buttons[group][k], k == key, {"cat": "open", "unit": "pick", "part": "pick"}.get(group, "ink"))

## 換分類：左頁的清單換成這一類（照世代分段），選這一類的第一台（或上次看的那台）
func _pick_cat(key: String, keep_unit := false) -> void:
	cat = key
	_mark("cat", key)
	for c in _list.get_children():
		c.queue_free()
	for c in _head.get_children():
		c.queue_free()
	_buttons.unit = {}
	_buttons.row = {}
	var gens: Array = BookData.text().gens
	var last := ""
	var first := ""
	var n := 0
	for e: Dictionary in entries:
		if e.cat != key:
			continue
		n += 1
		var section := str(e.group) if e.group != "" else str(gens[int(e.gen)])      # 敵方照世代分段，友軍照軍艦、戰車、飛機分
		if section != last:
			last = section
			var h := m._txt(section, 9.4, m.k.soft, 0.0, true)
			h.custom_minimum_size = Vector2(0, m.P(17))
			h.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			_list.add_child(h)
		_list.add_child(_unit_row(e))
		if first == "":
			first = str(e.file)
	m._put(m._txt(_cat_name(), 14.0, m.k.strong, 1.4, true), 0, 0, _head.size.x * 0.75, m.P(21), _head)
	var count := m._txt("%d 種" % n, 9.6, m.k.soft)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	m._put(count, _head.size.x * 0.7, m.P(6), _head.size.x * 0.3, m.P(14), _head)
	(_list.get_parent() as ScrollContainer).scroll_vertical = 0
	_pick_unit(file if keep_unit and _buttons.unit.has(file) else first)

func _cat_name() -> String:
	for c: Array in BookData.cats():
		if c[0] == cat:
			return str(c[1])
	return ""

## 清單的一列：線描縮圖、名稱（太長會跑馬燈）、定位
func _unit_row(e: Dictionary) -> Button:
	var w := m.P(LIST_W - 13 - UiTheme.BAR_W)
	var h := m.P(ROW)
	var b := m._bare(_pick_unit.bind(str(e.file)))
	b.custom_minimum_size = Vector2(0, h)
	var under := m._box("none", m.P(1.5), m.P(1.5), w - m.P(3), h - m.P(3), b)
	m._fill(m.k.line, 0, h - 1.0, w, 1.0, b)
	var tx := m.P(6)
	if Thumbs.has("book", str(e.file)):
		m._put(Thumbs.node("book", str(e.file), m.k.main), m.P(4), m.P(3), m.P(66), h - m.P(6), b)
	tx = m.P(74)
	# 同系列只差型號（Totengräber Ausf.A～D）：型號搬到第二行，不然一排名稱看起來都一樣
	var name := str(e.name)
	var sub := str(e.role)
	var cut := name.find(" Ausf.")
	if cut > 0:
		sub = name.substr(cut + 1) + ("　" + sub if sub != "" else "")
		name = name.left(cut)
	var tw := w - tx - m.P(4)
	if sub == "" and m._tw(name, 11.2, 0.0, true) > tw:      # 沒有第二行的長名稱：直接排兩行
		var two := m._txt(name, 10.4, m.k.main, 0.0, true)
		two.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		two.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		two.clip_text = true
		two.add_theme_constant_override("line_spacing", roundi(-m.P(2)))
		m._put(two, tx, m.P(3), tw, h - m.P(6), b)
	else:
		m._put(m._roll(name, 11.2, m.k.main), tx, m.P(5 if sub != "" else 12), tw, m.P(17), b)
	if sub != "":
		m._put(m._roll(sub, 9.0, m.k.soft, 0.0, false), tx, m.P(22), tw, m.P(13), b)
	_buttons.unit[e.file] = b
	_buttons.row[e.file] = [b, under, "none", []]
	return b

## 換單位：只換模型與右頁的內容；左頁的清單不動（所以不會捲回最上面）
func _pick_unit(f: String) -> void:
	if f == "":
		return
	file = f
	for k: String in _buttons.unit:
		_look(_buttons.row[k], k == f, "pick")
	unit = PlayerBuilder.build(Game.loadout.mod) if f == "player" else UnitCatalog.make(f)
	stage.show_unit(unit)
	demo.attach(unit)
	stage.zoom = 1.0
	stage.solo = false
	_look(_buttons.solo, false)
	(_buttons.mode.armor[0] as Control).visible = not AllyRoster.is_ally(unit)      # 裝甲檢視是「座機打不打得穿」，友軍用不到
	part = "all"
	_pick_mode(mode)
	var parts := BookData.parts(unit)
	tags.show_parts(parts)
	_title()
	_fill_table(parts)
	for c in _acts.get_children():
		c.queue_free()
	_buttons.act = {}
	var list: Array = demo.actions()
	var w := minf(m.P(58), (_acts.size.x + m.P(5)) / list.size() - m.P(5))
	for i in list.size():
		_buttons.act[list[i][0]] = _chip(str(list[i][1]), _pick_act.bind(str(list[i][0])), i * (w + m.P(5)), 0, w, _acts, 25.0, 11.4)
	_mark("act", "stop")
	_pick_part("all")

## 右頁標題：名稱、定位、世代
func _title() -> void:
	for c in _name.get_children():
		c.queue_free()
	var note := BookData.note(file)
	var bits := []
	if str(note.get("role", "")) != "":
		bits.append(str(note.role))
	if int(note.get("gen", 0)) > 0:
		bits.append(str(BookData.text().gens[int(note.gen)]))
	var sub := "　".join(bits)
	var sw := m._tw(sub, 10.0) + m.P(2)
	var full := _full_name()
	var nw := minf(m._tw(full, 16.0, 0.6, true) + m.P(3), _name.size.x - sw - m.P(12))
	m._put(m._roll(full, 16.0, m.k.strong, 0.6), 0, 0, nw, m.P(22), _name)
	m._put(m._txt(sub, 10.0, m.k.soft), nw + m.P(12), m.P(6), sw, m.P(14), _name)

func _full_name() -> String:
	for e: Dictionary in entries:
		if e.file == file:
			return str(e.name)
	return str(unit.data.get("name", ""))

## 右邊的表：上半是規格，下半是全部部位（點了就看那個部位）
func _fill_table(parts: Array) -> void:
	for c in _table.get_children():
		c.queue_free()
	_buttons.part = {}
	var w := m.P(TABLE_W - 5)
	for r: Array in BookData.specs(unit, stage._armor_of(unit.hull()) if unit.hull() else Vector4.ONE):
		var words := str(r[1]).replace("　背面", "\n背面")
		var tall := m.k.face().get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, w - m.P(44), roundi(m.P(9.6))).y      # 照字型實際的行高
		var box := Control.new()
		box.custom_minimum_size = Vector2(0, tall + m.P(6))
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_table.add_child(box)
		var short := {"穿深／傷害": "穿深", "發現距離": "發現"}
		m._put(m._txt(str(short.get(r[0], r[0])), 9.8, m.k.main, 0.0, true), 0, m.P(2), m.P(42), m.P(13), box)
		var v := m._para(words, 9.6, m.k.main, 1.2)
		m._put(v, m.P(44), m.P(2), w - m.P(44), box.custom_minimum_size.y - m.P(3), box)
		m._fill(m.k.line, 0, box.custom_minimum_size.y - 1.0, w, 1.0, box)
	var h := m._txt("部位（點了看位置）", 9.0, m.k.soft)
	h.custom_minimum_size = Vector2(0, m.P(18))
	h.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_table.add_child(h)
	for p: Array in parts:
		var b := m._bare(_pick_part.bind(str(p[0])))
		b.custom_minimum_size = Vector2(0, m.P(24))
		var under := m._box("none", m.P(1), m.P(1), w - m.P(2), m.P(22), b)
		m._fill(m.k.line, 0, m.P(24) - 1.0, w, 1.0, b)
		var hp := "" if p[0] == "all" or AllyRoster.is_ally(unit) else "%d" % int((unit.parts[p[0]] as Part).max_hp)
		var hw := m._tw(hp, 9.6) + m.P(3)
		m._put(m._roll(str(p[1]), 10.0, m.k.main), m.P(5), m.P(4), w - m.P(12) - hw, m.P(16), b)
		m._put(m._txt(hp, 9.6, m.k.main), w - hw - m.P(4), m.P(5), hw, m.P(14), b)
		_table.add_child(b)
		_buttons.part[p[0]] = [b, under, "none", []]

func _pick_part(key: String) -> void:
	if key != "all" and (unit == null or not unit.parts.has(key)):
		key = "all"
	part = key
	_mark("part", key)
	tags.mark(key)
	stage.focus(key)
	_write()

func _pick_mode(key: String) -> void:
	if key == "":                      # 還沒選過：照介面風格的預設
		key = m.k.figure
	mode = key if _buttons.mode.has(key) else "normal"
	stage.mode = "normal" if mode == "armor" and unit and AllyRoster.is_ally(unit) else mode      # 看完友軍再看敵人，還是原本選的檢視
	_mark("mode", stage.mode)
	_write()

func _pick_act(key: String) -> void:
	demo.play(key)
	_mark("act", key)

func _line(text: String, size: float, color: Color) -> void:
	if text != "":
		_info.add_child(m._para(text, size, color))

## 插圖下面的圖說：第幾圖、從哪一邊看（每一幀看角度有沒有變）
func tick() -> void:
	if unit == null or _caption == null or not is_instance_valid(_caption):
		return
	var at := 0
	for i in entries.size():
		if entries[i].file == file:
			at = i + 1
	var text := "圖 %d　%s" % [at, stage.side()]
	if part != "all" and unit.parts.has(part):
		text += "　" + (unit.parts[part] as Part).label
	if _caption.text != text:
		_caption.text = text

## 重寫插圖下面的說明
func _write() -> void:
	for c in _info.get_children():
		c.queue_free()
	if unit == null:
		return
	(_info.get_parent() as ScrollContainer).scroll_vertical = 0
	var note := BookData.note(file)
	if stage.mode == "armor":
		_line("拿座機的穿甲彈（穿深 %d）來比：越綠越好打穿，黃色接近打不穿，紅色打不穿。斜著打等於裝甲變厚，擦到就跳彈。" % int(BookStage.PEN), 10.6, m.k.hot)
	elif stage.mode == "xray":
		_line("本體畫成網點，看得到裡面的機構。點標註可以對焦，擋住的地方會自動切開。", 10.6, m.k.hot)
	if part == "all":
		for k: Array in [["intro", ""], ["tactic", "戰法　"], ["counter", "對策　"]]:
			if str(note.get(k[0], "")) != "":
				_line(str(k[1]) + str(note[k[0]]), 11.0, m.k.main)
		if str(note.get("intro", "")) == "":
			_line("這台還沒有寫說明。", 10.6, m.k.soft)
		return
	var p: Part = unit.parts.get(part)
	if AllyRoster.is_ally(unit):
		_line(p.label, 10.8, m.k.hot)
		_line(BookData.part_text(file, part), 11.0, m.k.main)
		return
	var armor := stage._armor_of(p)
	var ar := ("裝甲 正面 %d　側面 %d　背面 %d　頂面 %d" % [int(armor.x), int(armor.y), int(armor.z), int(armor.w)]) if not is_equal_approx(armor.x, armor.z) else "裝甲 %d" % int(p.armor)
	_line("%s　耐久 %d　%s" % [p.label, int(p.max_hp), ar], 10.8, m.k.hot)
	_line(BookData.part_text(file, part), 11.0, m.k.main)
	_line(BookData.effect(unit, part), 11.0, m.k.main)

## 插圖底下的方格
class Grid extends Control:
	var cell := 12.0
	var color := Color.WHITE

	func _draw() -> void:
		var c := color
		var x := cell
		while x < size.x:
			draw_line(Vector2(x, 0), Vector2(x, size.y), c, 1.0)
			x += cell
		var y := cell
		while y < size.y:
			draw_line(Vector2(0, y), Vector2(size.x, y), c, 1.0)
			y += cell
