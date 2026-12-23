class_name BookPage
extends RefCounted
## 戰地百科的頁面（主人 2026-12-23：整個整理好——點項目不能跳回最上面、可以看模型動起來、看特定部位、分類重排、說明排版）。
## 版面（照舊版 800×360 的比例）：整個畫面是模型；上面一排分類；右邊是這個分類的單位清單（照世代分段）；
## 左邊是這台單位的部位；中間下方是說明（名稱與標籤、規格表、簡介／戰法／對策，或部位的耐久、裝甲、作用）；
## 說明上面一排是動作鍵（靜止、行走、瞄準、開火、展示）與檢視鍵（一般、透視、裝甲、單獨、放大縮小）。
## 整頁只在進來時建一次：換單位、換部位、換檢視都是就地更新，清單不重建，所以不會捲回最上面（這個毛病以前是每點一下就整頁重建造成的）。
## 分工：模型舞台 book_stage.gd、動作展示 book_demo.gd、資料與分類 book_data.gd、文字正本 assets/data/book.json。

const PANEL := Color8(14, 15, 13, 226)
const LINE := Color8(84, 74, 56)
const HEAD := Color8(241, 214, 155)
const BODY := Color8(214, 209, 196)
const TAG := Color8(169, 159, 132)

## 記住上次看到哪裡（離開百科再回來還在同一台）
static var cat := "leg"
static var file := ""
static var part := "all"
static var mode := "normal"

var m: Node                      # 選單（借它的排版小工具：P、_put、_panel、_scroll、_box_button、_txt、_para）
var stage := BookStage.new()
var demo := BookDemo.new()
var unit: Unit
var entries: Array = []
var _cat_row: HBoxContainer
var _list: VBoxContainer
var _parts: VBoxContainer
var _info: VBoxContainer
var _acts: HBoxContainer
var _modes: HBoxContainer
var _buttons := {"cat": {}, "unit": {}, "part": {}, "mode": {}, "act": {}}
var _solo: Button
var started := false             # 第一台載入了沒

func build(menu: Node) -> void:
	m = menu
	entries = BookData.entries()
	var s: Vector2 = m._s
	m._put(stage, 0, 0, s.x, s.y)
	stage.add_child(demo)
	demo.stage = stage
	stage.lift = 0.1             # 模型往上挪到面板之間的空位中央，下面留給說明欄
	m._put(m._box_button("設定", func(): m.show_page("settings"), false, true, 12.0), m.P(8), m.P(6), m.P(46), m.P(34))
	m._put(m._box_button("回到基地", func(): m.show_page("home"), false, true, 12.0), s.x - m.P(88), m.P(6), m.P(80), m.P(34))
	# 上：分類
	var bar: Panel = m._panel(m.P(60), m.P(4), s.x - m.P(154), m.P(38), PANEL, LINE)
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	m._put(sc, m.P(4), m.P(3), bar.size.x - m.P(8), m.P(32), bar)
	_cat_row = HBoxContainer.new()
	_cat_row.add_theme_constant_override("separation", roundi(m.P(4)))
	sc.add_child(_cat_row)
	for c: Array in BookData.cats():
		var n := entries.filter(func(e: Dictionary) -> bool: return e.cat == c[0]).size()
		if n == 0:
			continue
		var label := "%s %d" % [str(c[1]), n]
		var b: Button = m._box_button(label, _pick_cat.bind(str(c[0])), false, true, 11.5)
		b.custom_minimum_size = Vector2(m._tw(label, 11.5) + m.P(16), m.P(30))
		b.clip_text = false
		_cat_row.add_child(b)
		_buttons.cat[c[0]] = b
	# 右：單位清單
	var rp: Panel = m._panel(s.x - m.P(166), m.P(46), m.P(162), s.y - m.P(50), PANEL, LINE)
	_list = m._scroll(m.P(5), m.P(5), rp.size.x - m.P(10), rp.size.y - m.P(10), 4.0, rp)
	# 左：部位
	var lp: Panel = m._panel(m.P(4), m.P(46), m.P(128), s.y - m.P(50), PANEL, LINE)
	_parts = m._scroll(m.P(5), m.P(5), lp.size.x - m.P(10), lp.size.y - m.P(10), 4.0, lp)
	# 中下：說明
	var x0: float = m.P(138)
	var w: float = s.x - m.P(172) - x0
	var ip: Panel = m._panel(x0, s.y - m.P(118), w, m.P(114), PANEL, LINE)
	_info = m._scroll(m.P(10), m.P(6), w - m.P(20), m.P(102), 3.0, ip)
	# 說明上面：動作鍵（左）與檢視鍵（右）
	_acts = HBoxContainer.new()
	_acts.add_theme_constant_override("separation", roundi(m.P(4)))
	m._put(_acts, x0, s.y - m.P(152), w * 0.5, m.P(30))
	_modes = HBoxContainer.new()
	_modes.alignment = BoxContainer.ALIGNMENT_END
	_modes.add_theme_constant_override("separation", roundi(m.P(4)))
	m._put(_modes, x0 + w * 0.42, s.y - m.P(152), w * 0.58, m.P(30))
	for o: Array in [["normal", "一般"], ["xray", "透視"], ["armor", "裝甲"]]:
		_buttons.mode[o[0]] = _small(_modes, str(o[1]), _pick_mode.bind(str(o[0])))
	_solo = _small(_modes, "單獨", func():
		stage.solo = not stage.solo
		UiTheme.select(_solo, stage.solo))
	_small(_modes, "＋", func(): stage.zoom_by(0.8))
	_small(_modes, "－", func(): stage.zoom_by(1.25))
	_start.call_deferred()         # 舞台放進畫面的下一刻才準備好，那時再載入第一台

func _start() -> void:
	if not entries.any(func(e: Dictionary) -> bool: return e.file == file):
		file = ""
	_pick_cat(cat if _buttons.cat.has(cat) else str(_buttons.cat.keys()[0]), true)
	_pick_mode(mode)
	started = true

func _small(row: HBoxContainer, text: String, on_press: Callable) -> Button:
	var b: Button = m._box_button(text, on_press, false, true, 11.5)
	b.custom_minimum_size = Vector2(maxf(m.P(30), m._tw(text, 11.5) + m.P(14)), m.P(30))
	b.clip_text = false
	row.add_child(b)
	return b

func _mark(group: String, key: String) -> void:
	for k: String in _buttons[group]:
		UiTheme.select(_buttons[group][k], k == key)

## 換分類：右邊的清單換成這一類（照世代分段），選這一類的第一台（或上次看的那台）
func _pick_cat(key: String, keep_unit := false) -> void:
	cat = key
	_mark("cat", key)
	for c in _list.get_children():
		c.queue_free()
	_buttons.unit = {}
	var gens: Array = BookData.text().gens
	var last_gen := -1
	var first := ""
	for e: Dictionary in entries:
		if e.cat != key:
			continue
		if int(e.gen) != last_gen and int(e.gen) > 0:
			last_gen = int(e.gen)
			var h: Label = m._txt(str(gens[last_gen]), 10.5, TAG)
			h.custom_minimum_size = Vector2(0, m.P(18))
			h.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			_list.add_child(h)
		var b: Button = m._box_button(str(e.name), _pick_unit.bind(str(e.file)), false, true, 11.5)
		b.custom_minimum_size = Vector2(0, m.P(36))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_list.add_child(b)
		_buttons.unit[e.file] = b
		if first == "":
			first = str(e.file)
	_pick_unit(file if keep_unit and _buttons.unit.has(file) else first)

## 換單位：只換模型與左邊、下面的內容；右邊的清單不動（所以不會捲回最上面）
func _pick_unit(f: String) -> void:
	if f == "":
		return
	file = f
	_mark("unit", f)
	unit = PlayerBuilder.build(Game.loadout.mod) if f == "player" else UnitCatalog.make(f)
	stage.show_unit(unit)
	demo.attach(unit)
	stage.zoom = 1.0
	stage.solo = false
	UiTheme.select(_solo, false)
	for c in _parts.get_children():
		c.queue_free()
	_buttons.part = {}
	for p: Array in BookData.parts(unit):
		var b: Button = m._box_button(str(p[1]), _pick_part.bind(str(p[0])), false, true, 11.5)
		b.custom_minimum_size = Vector2(0, m.P(34))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_parts.add_child(b)
		_buttons.part[p[0]] = b
	for c in _acts.get_children():
		c.queue_free()
	_buttons.act = {}
	for a: Array in demo.actions():
		_buttons.act[a[0]] = _small(_acts, str(a[1]), _pick_act.bind(str(a[0])))
	_mark("act", "stop")
	_pick_part("all")

func _pick_part(key: String) -> void:
	if key != "all" and (unit == null or not unit.parts.has(key)):
		key = "all"
	part = key
	_mark("part", key)
	stage.focus(key)
	stage.spin = key == "all"      # 看部位時不要自己轉，才看得清楚
	_write()

func _pick_mode(key: String) -> void:
	mode = key
	stage.mode = key
	_mark("mode", key)
	_write()

func _pick_act(key: String) -> void:
	demo.play(key)
	_mark("act", key)

func _line(text: String, size: float, color: Color) -> void:
	if text != "":
		_info.add_child(m._para(text, size, color))

## 重寫下面的說明欄
func _write() -> void:
	for c in _info.get_children():
		c.queue_free()
	if unit == null:
		return
	var note := BookData.note(file)
	var sp: Dictionary = unit.data.get("sp") if unit.data.get("sp") is Dictionary else {}
	var full := str(note.get("name", sp.get("n", unit.data.get("name", ""))))
	var tags := []
	for c: Array in BookData.cats():
		if c[0] == cat:
			tags.append(str(c[1]))
	if str(sp.get("cat", "")) != "":
		tags.append(str(sp.cat))
	var gen := int(note.get("gen", 0))
	if gen > 0:
		tags.append(str(BookData.text().gens[gen]))
	if str(note.get("role", "")) != "":
		tags.append(str(note.role))
	if part == "all":
		_info.add_child(m._txt(full, 14.5, HEAD, 1.0))
		_line("　".join(tags), 10.5, TAG)
		if mode == "armor":
			_line("裝甲檢視：拿座機的穿甲彈（穿深 %d）來比。越綠越薄、越好打穿，黃色接近打不穿，紅色會跳彈。斜著打等於裝甲變厚。" % int(BookStage.PEN), 11.0, UiTheme.YELLOW)
		elif mode == "xray":
			_line("透視：本體畫成網點，看得到裡面的機構。左邊點任一個部位可以對焦，擋住的地方會自動切開。", 11.0, UiTheme.YELLOW)
		var rows := BookData.specs(unit, stage._armor_of(unit.hull()) if unit.hull() else Vector4.ONE)
		if not rows.is_empty():
			_line("　".join(rows.map(func(r: Array) -> String: return "%s %s" % [r[0], r[1]])), 11.0, BODY)
		for k: Array in [["intro", ""], ["tactic", "戰法　"], ["counter", "對策　"]]:
			if str(note.get(k[0], "")) != "":
				_line(str(k[1]) + str(note[k[0]]), 11.8, BODY)
		if str(note.get("intro", "")) == "":
			_line("（這台還沒有寫說明。）", 11.0, TAG)
		return
	var p: Part = unit.parts.get(part)
	_info.add_child(m._txt("%s　%s" % [full, p.label], 14.5, HEAD, 1.0))
	var armor := stage._armor_of(p)
	var ar := ("裝甲 正面 %d　側面 %d　背面 %d　頂面 %d" % [int(armor.x), int(armor.y), int(armor.z), int(armor.w)]) if not is_equal_approx(armor.x, armor.z) else "裝甲 %d" % int(p.armor)
	_line("耐久 %d　%s" % [int(p.max_hp), ar], 11.0, TAG)
	_line(BookData.part_text(file, part), 11.8, BODY)
	_line(BookData.effect(unit, part), 11.8, BODY)
