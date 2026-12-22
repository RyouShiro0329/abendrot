class_name Menu
extends Control
## 基地的各個畫面，版面與外觀照舊版網頁版（tpl.html 的 #hq、#mod、#set、#pan、#deb）：
## 主選單（home）：後面是 3D 機庫，左上 ABENDROT 與標題，左邊一排「— 出擊作戰」選單，右上軍階與補給券，下方據點名與機名。
## 出擊（sortie）：主選單不動，右邊一塊面板：等級分頁、作戰任務、任務說明、登陸地點地圖與出擊鍵。
## 整備（loadout，含細部改裝、野戰套件、任務物資）與天賦（talents）：左上機名與兩個分頁，左邊分類清單，中間是機庫裡的座機，右邊是選項與說明、完成鍵。
## 系統設定（settings，含雲端存檔）：整頁面板，左邊畫面預覽，右邊一列一列的設定，下面儲存、還原預設、關閉。
## 戰地百科（book、unit）：整個畫面是模型檢視，上面篩選列，左邊部位，右邊單位清單。
## 任務結算（debrief）：主選單上面一個置中的小面板。
## 尺寸都用 UiTheme.px（舊版 800×360 畫面上的 CSS 像素，以畫面高換算），左右位置用畫面寬的比例。
## 內容放不下的地方都可以拖曳捲動。

signal sortie(drop_zone: int)

const NAV := [["sortie", "出擊作戰"], ["loadout", "整備改裝"], ["talents", "天賦"], ["book", "戰地百科"], ["settings", "系統設定"]]
const MECH := "鐵鷲　二型"

var page := "home"
var _notice := ""                # 下一次顯示設定頁時要提示的訊息
var _map := {}
var _s := Vector2.ONE            # 畫面大小
var _hangar: HangarView
var _ui: Control                 # 每次換頁整個重建的介面層（機庫不重建）
var _cat := "armR"               # 整備頁選中的分類
var _path := 0                   # 天賦頁選中的路線
var _talent_pick := ""
var _mods := {}

## 手指拖動捲動清單時，不能在放開時按到手指下的按鍵（主人 2026-12-21 回報：在設定頁滑動，結果被「編輯自訂」送進戰場）。
## 清單跟著手指走，所以放開時手指常常還停在同一顆鍵上；按下後移動超過這個距離就取消那一下。
var _press_at := Vector2.INF

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_press_at = (e as InputEventMouseButton).position if e.pressed else Vector2.INF
	elif e is InputEventMouseMotion and _press_at != Vector2.INF:
		if (e as InputEventMouseMotion).position.distance_to(_press_at) > P(8):
			_press_at = Vector2.INF
			var c := get_viewport().gui_get_hovered_control()
			while c != null and not (c is BaseButton):
				c = c.get_parent() as Control
			if c is BaseButton and not (c as BaseButton).disabled:
				(c as BaseButton).disabled = true          # 停用會清掉「按住中」的狀態，放開就不算按下
				(c as BaseButton).set_deferred("disabled", false)

func _ready() -> void:
	Game.load_settings()
	_load_map()
	_mods = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/mods.json"))
	_book_unit = DevArgs.text("unit") if DevArgs.has("unit") else ""      # 開發用：--menu=unit --unit=代號 --part=部位
	_book_part = DevArgs.text("part") if DevArgs.has("part") else "all"
	if DevArgs.has("cat"):                                                 # 開發用：--menu=loadout --cat=分類
		_cat = DevArgs.text("cat")
	get_viewport().size_changed.connect(show_page.bind(""))
	show_page(page)

func show_page(which: String) -> void:
	if which != "":
		page = which
	if page == "fittings":
		page = "loadout"
		_cat = "muz"
	elif page == "stores":
		page = "loadout"
		_cat = "store"
	elif page == "cloud":
		page = "settings"
	if page == "title" and which == "":
		return                         # 只是螢幕大小變了：開始畫面會自己重排
	_s = get_viewport_rect().size
	position = Vector2.ZERO          # 上層不是版面節點，要自己把大小設成整個螢幕
	size = _s
	# 同一頁重排（例如在設定頁點了一個選項）時，清單要停在原本捲到的位置，不要跳回最上面（主人 2026-12-21 回報的老問題）
	var keep: Array = []
	if _ui and which == "":
		for sc: ScrollContainer in _ui.find_children("*", "ScrollContainer", true, false):
			keep.append(sc.scroll_vertical)
	if _ui:
		_ui.queue_free()
		_ui = null
	if page == "title":
		if _hangar:
			_hangar.queue_free()
			_hangar = null
		if which != "":
			for c in get_children():
				c.queue_free()
			var title := TitleScreen.new()
			add_child(title)
			title.start.connect(show_page.bind("home"))
			title.book.connect(show_page.bind("book"))
		return
	for c in get_children():
		if c is TitleScreen:
			c.queue_free()
	var want_hangar := page != "book" and page != "unit"
	if want_hangar and _hangar == null:
		_hangar = HangarView.new()
		add_child(_hangar)
		move_child(_hangar, 0)
	elif not want_hangar and _hangar:
		_hangar.queue_free()
		_hangar = null
	if _hangar:
		_hangar.centered = page == "loadout" or page == "talents"
	_ui = Control.new()
	_ui.size = _s
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.theme = UiTheme.make(_s)
	add_child(_ui)
	match page:
		"home": _home()
		"sortie": _home(); _sortie()
		"debrief": _home(); _debrief()
		"loadout": _mod_frame(); _loadout()
		"talents": _mod_frame(); _talents()
		"settings": _settings()
		"book": _book()
		"unit": _unit()
	if not keep.is_empty():
		_restore_scroll.call_deferred(_ui, keep)
	_let_lists_scroll()

## 清單裡的按鍵要把觸控繼續往上傳，手指從按鍵上開始拖才捲得動清單（主人 2026-12-22：檢查所有螢幕滑動）。
## 按鍵預設會把事件吃掉，外層的清單收不到拖曳：戰地百科、整備、天賦的清單整片都是按鍵，等於完全捲不動。
## 改成「收到後繼續往上傳」；拖動後放開不會誤按，是上面 _input 那一段在管。清單的內容會局部重排，所以 _process 每隔一下再掃一次。
func _let_lists_scroll() -> void:
	if not is_instance_valid(_ui):
		return
	for sc: ScrollContainer in _ui.find_children("*", "ScrollContainer", true, false):
		for c: Control in sc.find_children("*", "Control", true, false):
			if c.mouse_filter == Control.MOUSE_FILTER_STOP and not (c is ScrollBar):
				c.mouse_filter = Control.MOUSE_FILTER_PASS

## 把各個清單捲回重排前的位置（內容要排好一幀才知道高度，所以延後做）
func _restore_scroll(ui: Control, keep: Array) -> void:
	if not is_instance_valid(ui):
		return
	var list := ui.find_children("*", "ScrollContainer", true, false)
	for i in mini(list.size(), keep.size()):
		(list[i] as ScrollContainer).scroll_vertical = int(keep[i])

# ───────────── 共用的小工具 ─────────────

func P(v: float) -> float:
	return UiTheme.px(_s, v)

func X(f: float) -> float:
	return f * _s.x

## 把一個節點放到 _ui（或指定的父節點）的某個位置
func _put(c: Control, x: float, y: float, w: float, h: float, parent: Control = null) -> Control:
	(parent if parent else _ui).add_child(c)
	c.position = Vector2(x, y)
	c.size = Vector2(w, h)
	return c

## 一段字：size＝舊版的 CSS 像素字級，spacing＝字距（CSS 像素）
func _txt(text: String, size: float, color: Color, spacing := 0.0, semibold := false) -> Label:
	var l := UiTheme.label(text, color, roundi(P(size)))
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	if spacing > 0.0 or semibold:
		l.add_theme_font_override("font", UiTheme.spaced(P(spacing), semibold))
	return l

## 字串在畫面上的寬度（標籤還沒放進畫面前量不準，直接用字型量）
func _tw(text: String, size: float, spacing := 0.0, semibold := false) -> float:
	var f: Font = UiTheme.spaced(P(spacing), semibold) if spacing > 0.0 or semibold else UiTheme.serif()
	return f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(P(size))).x

func _para(text: String, size: float, color: Color, line := 1.4) -> Label:
	var l := UiTheme.label(text, color, roundi(P(size)))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", roundi(P(size) * (line - 1.15)))
	return l

func _panel(x: float, y: float, w: float, h: float, bg := UiTheme.BG, line := UiTheme.PANEL_LINE, parent: Control = null) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UiTheme.box(bg, line))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	_put(p, x, y, w, h, parent)
	return p

## 可以拖曳捲動的一欄
func _scroll(x: float, y: float, w: float, h: float, gap := 4.0, parent: Control = null) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = roundi(P(6.0))
	_put(sc, x, y, w, h, parent)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", roundi(P(gap)))
	sc.add_child(col)
	return col

func _box_button(text: String, on_press: Callable, on := false, enabled := true, size := 12.0, spacing := 0.0) -> Button:
	var b := UiTheme.button(text, on_press, enabled, on)
	b.add_theme_font_size_override("font_size", roundi(P(size)))
	if spacing > 0.0:
		b.add_theme_font_override("font", UiTheme.spaced(P(spacing)))
	b.clip_text = true
	return b

func _vgrad(stops: Array, x: float, y: float, w: float, h: float) -> void:
	_put(UiTheme.gradient(stops, true), x, y, w, h)

func _hgrad(stops: Array, x: float, y: float, w: float, h: float) -> void:
	_put(UiTheme.gradient(stops), x, y, w, h)

# ───────────── 主選單 ─────────────

func _home() -> void:
	# 舊版 #hq 的兩層暗角：左邊往右淡出、上下兩邊往中間淡出
	_hgrad([[0.0, Color8(9, 9, 8, 247)], [0.18 / 0.48, Color8(16, 15, 12, 230)], [1.0, Color8(16, 15, 12, 0)]], 0, 0, X(0.48), _s.y)
	_vgrad([[0.0, Color8(9, 9, 7, 232)], [0.24, Color8(9, 9, 7, 0)], [0.75, Color8(8, 8, 6, 0)], [1.0, Color8(8, 8, 6, 150)]], 0, 0, _s.x, _s.y)
	var h := _s.y / 100.0
	var roman := _txt("ABENDROT", 3.0 * 3.6, UiTheme.GOLD, 3.0 * 3.6 * 0.53)
	_put(roman, X(0.05), 10.0 * h, X(0.4), 4.0 * h)
	var title := _txt("往日餘暉", 7.6 * 3.6, Color8(241, 233, 215), 7.6 * 3.6 * 0.18, true)
	_put(title, X(0.05), 15.5 * h, X(0.45), 10.0 * h)
	# 右上：軍階、功勳、補給券
	var next := Progress.RANKS[mini(Progress.rank() + 1, Progress.RANKS.size() - 1)][1] as int
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", roundi(P(6)))
	for part: Array in [["軍階", Color8(238, 232, 218)], [Progress.rank_name(), Color8(255, 223, 159)], ["功勳 %d／%d" % [Progress.xp, next], Color8(238, 232, 218)], ["｜", Color8(173, 152, 108)], ["補給券", Color8(238, 232, 218)], [str(Supply.available()), Color8(255, 223, 159)]]:
		row.add_child(_txt(str(part[0]), 3.35 * 3.6, part[1]))
	if page == "home":          # 開了右邊面板就藏起來（舊版被面板蓋掉）
		_hgrad([[0.0, Color(0, 0, 0, 0)], [1.0, Color8(9, 9, 9, 136)]], X(0.5), 4.0 * h, X(0.47), 6.5 * h)
		_put(row, X(0.5), 4.6 * h, X(0.46), 5.5 * h)
	else:
		row.free()
	# 左邊選單：每項前面一條短橫線，選中的字變金色、底是往右淡出的金色
	var top := 32.0 * h
	var item_h := (100.0 - 32.0 - 14.0) / 6.0 * h
	var lit := page if page != "home" and page != "debrief" else "sortie"
	for i in NAV.size():
		var key: String = NAV[i][0]
		var on := key == lit
		_nav_item(str(NAV[i][1]), on, X(0.05), top + i * item_h, X(0.23), item_h, func(): show_page(key))
	var foot := _txt("前進基地　／　灰鴉", 3.15 * 3.6, Color8(192, 180, 153), 3.15 * 3.6 * 0.15)
	_put(foot, X(0.05), _s.y - 5.0 * h - 4.0 * h, X(0.4), 4.0 * h)
	if page == "home" or page == "debrief":
		var mech := _txt(MECH, 4.0 * 3.6, Color8(238, 232, 218), 4.0 * 3.6 * 0.2)
		mech.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_put(mech, X(0.5), _s.y - 5.0 * h - 5.0 * h, X(0.46) - P(14), 5.0 * h)
		var bar := ColorRect.new()
		bar.color = Color8(201, 172, 107)
		_put(bar, X(0.96) - P(2), _s.y - 10.0 * h, P(2), 5.0 * h)

func _nav_item(text: String, on: bool, x: float, y: float, w: float, h: float, go: Callable) -> void:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	var lit := UiTheme.fade_box(Color8(172, 133, 55, 46))
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(s, lit if on and s != "focus" else StyleBoxEmpty.new())
	b.pressed.connect(func(): if Sound.i: Sound.i.click())
	b.pressed.connect(go)
	_put(b, x, y, w, h)
	var dash := ColorRect.new()
	dash.color = Color8(255, 218, 145) if on else Color8(152, 133, 98)
	dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fs := 4.25 * 3.6
	_put(dash, 0, h / 2.0, P(fs * 1.3), maxf(1.0, P(0.8)), b)
	var l := _txt(text, fs, Color8(255, 218, 145) if on else Color8(222, 217, 202), fs * 0.22)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_put(l, P(fs * 2.3), 0, w - P(fs * 2.3), h, b)

# ───────────── 出擊 ─────────────

func _sortie() -> void:
	var px0 := X(0.29)
	var pw := X(0.98) - px0
	var panel := _panel(px0, P(14), pw, _s.y - P(28))
	var pad := P(12)
	var c1w := (pw - pad * 2 - P(20)) * 0.535
	var c2x := pad + c1w + P(20)
	var c2w := pw - c2x - pad
	var ms: Dictionary = (_map.get("ms", [{}]) as Array)[0]
	# 左欄：等級分頁、作戰地圖、任務、說明
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", roundi(P(4)))
	for i in 3:
		var b := _box_button(["等級一", "等級二", "等級三"][i], func(): pass, i == 0, i == 0, 10.85)
		if i > 0:
			b.tooltip_text = "施工中"
		b.custom_minimum_size = Vector2((c1w - P(8)) / 3.0, P(40))
		tabs.add_child(b)
	_put(tabs, pad, P(14), c1w, P(40), panel)
	# 作戰地圖：新版與舊版並存，選了哪張會記住
	var maps := HBoxContainer.new()
	maps.add_theme_constant_override("separation", roundi(P(4)))
	for m: Array in Game.MAPS:
		var on := str(Game.settings.get("map", "brv")) == str(m[0])
		var mbtn := _box_button(str(m[1]), func():
			Game.settings.map = str(m[0])
			Game.save_settings()
			Game.drop_zone = 0
			_load_map()
			show_page(""), on, true, 9.6)
		mbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		maps.add_child(mbtn)
	_put(_txt("作戰地圖", 10.4, UiTheme.HEAD), pad, P(60), P(64), P(22), panel).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_put(maps, pad + P(66), P(58), c1w - P(66), P(24), panel)
	var mb := _box_button("", func(): pass, true, true, 12.06)
	_put(mb, pad, P(86), c1w, P(36), panel)
	_put(_txt(str(ms.get("n", "")), 12.06, UiTheme.SEL_TEXT), P(9), 0, c1w * 0.6, P(36), mb).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var info := _txt("威脅 %s　獎勵 %d 點" % [str(ms.get("th", "")), int(ms.get("tp", 0))], 10.25, UiTheme.DIM)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_put(info, c1w * 0.4, 0, c1w * 0.6 - P(9), P(36), mb)
	var desc := _scroll(pad, P(128), c1w, panel.size.y - P(128) - pad, 4.0, panel)
	desc.add_child(_para(str(ms.get("d", "")), 12.24, Color8(211, 207, 195)))
	# 右欄：登陸地點地圖、地點按鍵、出擊
	_put(_txt("登陸地點", 10.92, UiTheme.HEAD, 0.87), c2x, P(14), c2w, P(15), panel)
	var dz: Array = _map.get("dz", [])
	var zmap := ZoneMap.new(str(_map.get("k", "l1n")), dz, Game.drop_zone)
	zmap.picked.connect(func(k: int):
		Game.drop_zone = k
		show_page(""))
	var map_h := panel.size.y - P(14 + 15 + 6 + 36 + 6 + 44 + 6) - pad
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", UiTheme.box(Color(0, 0, 0, 0), Color8(87, 80, 63)))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(frame, c2x + P(12), P(35), c2w - P(24), map_h, panel)
	_put(zmap, c2x + P(12), P(35), c2w - P(24), map_h, panel)
	var zr := HBoxContainer.new()
	zr.add_theme_constant_override("separation", roundi(P(4)))
	for k in dz.size():
		var b := _box_button(str(dz[k].n).get_slice("（", 0), func():
			Game.drop_zone = k
			show_page(""), k == Game.drop_zone, true, 9.23)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		zr.add_child(b)
	_put(zr, c2x, P(35) + map_h + P(6), c2w, P(36), panel)
	var w := Game.loadout.weights()
	var why := "出　擊"
	for side in ["R", "L"]:
		if w.arms[side].no:
			why = "%s臂扛不動 %.1f 噸的武器，先到整備換重型臂" % ["右" if side == "R" else "左", float(w.arms[side].w)]
	if w.over:
		why = "超重 %.1f／%.1f 噸，先到整備減重" % [float(w.total), float(w.cap)]
	var go := _box_button(why, func(): sortie.emit(Game.drop_zone), true, not w.blocked, 13.23 if not w.blocked else 10.0, 4.63 if not w.blocked else 0.0)
	_put(go, c2x, panel.size.y - pad - P(44), c2w, P(44), panel)

## 讀出擊頁要顯示的地圖資料（出擊頁選的那一張）
func _load_map() -> void:
	var key := str(Game.settings.get("map", "brv"))
	if not FileAccess.file_exists("res://assets/maps/%s/map.json" % key):
		key = "l1n"
		Game.settings.map = key
	_map = JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/%s/map.json" % key))
	Game.drop_zone = mini(Game.drop_zone, maxi(0, (_map.get("dz", []) as Array).size() - 1))

# ───────────── 整備與天賦共用的外框 ─────────────

func _mod_frame() -> void:
	# 兩邊壓暗：左邊清單、右邊說明欄下面，中間留給機庫裡的座機
	_hgrad([[0.0, Color8(9, 8, 6, 245)], [0.62, Color8(9, 8, 6, 215)], [1.0, Color8(9, 8, 6, 0)]], 0, 0, X(0.36), _s.y)
	_hgrad([[0.0, Color8(9, 8, 6, 0)], [0.3, Color8(9, 8, 6, 215)], [1.0, Color8(9, 8, 6, 245)]], X(0.66), 0, X(0.34), _s.y)
	_put(_txt("ABENDROT", 8.5, UiTheme.GOLD, 4.5), P(32), P(18), X(0.3), P(12))
	_put(_txt(MECH, 20.16, Color8(243, 235, 217), 4.23), P(32), P(30), X(0.3), P(34))
	var rule := ColorRect.new()
	rule.color = Color8(120, 104, 72, 150)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(rule, P(32), P(115), P(176), 1)
	var tabs := [["loadout", "改裝與配彈"], ["talents", "天賦"]]
	var x := P(32)
	for t: Array in tabs:
		var on: bool = page == t[0]
		var l := _txt(str(t[1]), 13.14, UiTheme.YELLOW if on else Color8(222, 216, 202), 1.18)
		var w := _tw(str(t[1]), 13.14, 1.18) + P(4)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		b.pressed.connect(func(): if Sound.i: Sound.i.click())
		b.pressed.connect(show_page.bind(str(t[0])))
		_put(b, x, P(76), w, P(40))
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_put(l, 0, 0, w, P(40), b)
		if on:
			var u := ColorRect.new()
			u.color = UiTheme.YELLOW
			u.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_put(u, 0, P(39), w, 1, b)
		x += w + P(12)
	# 右下：完成　→
	var done := Button.new()
	done.focus_mode = Control.FOCUS_NONE
	var st := UiTheme.fade_box(Color8(198, 157, 71, 38), 0.0, true)
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		done.add_theme_stylebox_override(s, st)
	done.text = "完　成　　→"
	done.add_theme_font_size_override("font_size", roundi(P(14.4)))
	done.add_theme_font_override("font", UiTheme.spaced(P(4.32)))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		done.add_theme_color_override(k, Color8(244, 212, 149))
	done.pressed.connect(func(): if Sound.i: Sound.i.click())
	done.pressed.connect(func():
		if _hangar:
			_hangar.refresh()
		show_page("home"))
	_put(done, X(0.72), _s.y - P(58), X(0.24), P(40))
	for yy in [_s.y - P(58), _s.y - P(19)]:
		var line := ColorRect.new()
		line.color = Color8(189, 159, 96, 92)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_put(line, X(0.72), yy, X(0.24), 1)

## 右欄標題：小方塊圖示＋名稱＋底線
func _right_head(text: String, y := 29.0) -> void:
	var ico := Panel.new()
	ico.add_theme_stylebox_override("panel", UiTheme.box(Color8(42, 36, 24), Color8(198, 162, 99)))
	_put(ico, X(0.72), P(y + 2), P(17), P(17))
	_put(_txt(text, 18.0, Color8(243, 235, 217), 3.06), X(0.72) + P(25), P(y - 3), X(0.24) - P(25), P(26))
	var u := ColorRect.new()
	u.color = Color8(84, 74, 56)
	_put(u, X(0.72), P(y + 26), X(0.24), 1)

## 右欄的一個選項：短橫線＋小方塊＋名稱，選中時金色
func _option(col: VBoxContainer, text: String, on: bool, go: Callable, enabled := true) -> Button:
	var b := UiTheme.item("", go, on, 0, 0.0, enabled)
	b.custom_minimum_size = Vector2(0, P(29))
	b.clip_text = true
	col.add_child(b)
	var dash := ColorRect.new()
	dash.color = UiTheme.YELLOW if on else Color8(120, 108, 84)
	dash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(dash, 0, P(14.5), P(14), 1, b)
	var ico := Panel.new()
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ico.add_theme_stylebox_override("panel", UiTheme.box(Color8(42, 36, 24), Color8(198, 162, 99)))
	_put(ico, P(24), P(8.5), P(12), P(12), b)
	var l := _txt(text, 11.16, UiTheme.YELLOW if on else (Color8(222, 216, 202) if enabled else UiTheme.OFF_TEXT), 1.0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(l, P(44), 0, X(0.24) - P(46), P(29), b)
	return b

# ───────────── 整備改裝 ─────────────

## 左邊分類清單（照舊版順序）：主要配備、主砲配彈、細部改裝六欄、野戰套件、任務物資
func _categories() -> Array:
	var list := []
	for g: Array in Loadout.GROUPS:
		list.append([g[0], g[1]])
		if g[0] == "back":
			list.append(["ammo", "主砲配彈"])
	for sk in Fittings.SLOTS:
		list.append([sk, str(Fittings.slot(sk).n)])
	list.append(["kit", "野戰套件"])
	list.append(["store", "任務物資"])
	return list

func _loadout() -> void:
	var lo := Game.loadout
	var cats := _categories()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	var cw := X(0.12)
	for c: Array in cats:
		var key: String = c[0]
		var b := UiTheme.item(str(c[1]), func():
			_cat = key
			show_page(""), key == _cat, roundi(P(12.6)), P(1.13))
		b.custom_minimum_size = Vector2(cw, P(36))
		b.clip_text = true
		var st := b.get_theme_stylebox("normal").duplicate() if key == _cat else StyleBoxEmpty.new()
		st.content_margin_left = P(8)
		for s in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			b.add_theme_stylebox_override(s, st)
		grid.add_child(b)
		if key == _cat:          # 選中的分類左邊一條金線
			var bar := ColorRect.new()
			bar.color = Color8(198, 162, 99)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_put(bar, 0, 0, maxf(2.0, P(1.5)), P(36), b)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = roundi(P(6))
	_put(sc, P(24), P(126), cw * 2.0 + P(4), _s.y - P(134))
	sc.add_child(grid)
	_loadout_stats()
	# 右欄
	var head := ""
	for c: Array in cats:
		if c[0] == _cat:
			head = c[1]
	_right_head(head)
	var col := _scroll(X(0.72), P(64), X(0.24), _s.y - P(64) - P(66), 0.0)
	match _cat:
		"ammo": _ammo_options(col)
		"kit": _kit_options(col)
		"store": _store_options(col)
		_:
			if Fittings.SLOTS.has(_cat):
				_fitting_options(col)
			else:
				_main_options(col)

## 下方中間的數值列：載重、功重比、速度、車體耐久、補給券
func _loadout_stats() -> void:
	var lo := Game.loadout
	var w := lo.weights()
	var d := lo.derive()
	var x0 := X(0.26)
	var ww := X(0.46)
	_hgrad([[0.0, Color8(9, 8, 6, 0)], [0.13, Color8(9, 8, 6, 199)], [0.87, Color8(9, 8, 6, 199)], [1.0, Color8(9, 8, 6, 0)]], x0, _s.y - P(58), ww, P(47))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", roundi(P(24)))
	var items := [["載重", "%.1f / %.0f 噸" % [w.total, w.cap], w.over], ["功重比", "%.1f 匹/噸" % w.power, false], ["速度", "%d%%" % roundi(float(d.speed) * 100.0), false], ["車體耐久", "%d%%" % roundi(float(d.hull) * 100.0), false], ["補給券", str(Supply.available()), false]]
	for it: Array in items:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		var a := _txt(str(it[0]), 10.08, Color8(207, 187, 148))
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var b := _txt(str(it[1]), 11.16, UiTheme.RED if it[2] else Color8(255, 245, 221))
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(a)
		v.add_child(b)
		row.add_child(v)
	_put(row, x0, _s.y - P(52), ww, P(36))
	var warn := ""
	if w.over:
		warn = "超重，無法出擊"
	elif w.no_arm:
		warn = "手臂承重不足，無法出擊"
	else:
		for side in ["R", "L"]:
			if w.arms[side].heavy:
				warn = "%s臂吃力：散布 ×1.6、裝填 ×1.15" % ("右" if side == "R" else "左")
	if warn != "":
		var l := _txt(warn, 10.5, UiTheme.RED if w.blocked else UiTheme.YELLOW)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_put(l, x0, _s.y - P(74), ww, P(16))

func _mod_desc(group: String, option: String) -> String:
	var g: Dictionary = _mods.get(group, {})
	var o: Dictionary = (g.get("o", {}) as Dictionary).get(option, {})
	return str(o.get("d", ""))

func _main_options(col: VBoxContainer) -> void:
	var lo := Game.loadout
	var group: Array = []
	for g: Array in Loadout.GROUPS:
		if g[0] == _cat:
			group = g
	if group.is_empty():
		return
	if _cat == "back" and lo.mod.eng != "std":
		col.add_child(_para("大型引擎佔掉背部，不能掛背部裝備。", 11.84, Color8(188, 183, 169)))
		return
	var desc := ""
	for o: Array in group[2]:
		var on: bool = lo.mod[_cat] == o[0]
		var open: bool = Progress.unlocked(_cat, str(o[0]))
		_option(col, str(o[1]) + ("" if open else "（需天賦）"), on, func():
			lo.mod[_cat] = o[0]
			lo.fix()
			lo.save()
			if _hangar:
				_hangar.refresh()
			show_page(""), open)
		if on:
			desc = _mod_desc(_cat if _mods.has(_cat) else ("arm" + _cat.substr(2) if _cat.begins_with("am") else _cat), str(o[0]))
	col.add_child(_gap(6))
	col.add_child(_para(desc, 11.84, Color8(188, 183, 169)))

func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, P(h))
	return c

func _ammo_options(col: VBoxContainer) -> void:
	var lo := Game.loadout
	var room := lo.capacity("can")
	col.add_child(_para("一門短砲最多 %d 發；88 長砲管照比例換算成 %d 發。戰場上按「彈種」切換。" % [room, lo.capacity("c88")], 11.0, Color8(188, 183, 169)))
	for k in ["ap", "he", "apds"]:
		var open := Progress.unlocked("shell", k)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", roundi(P(3)))
		var name := _txt("%s　%d 發%s" % [str(Arsenal.SHELLS[k].name), int(lo.mod[k]), "" if open else "（需天賦）"], 11.16, Color8(222, 216, 202) if open else UiTheme.OFF_TEXT)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.custom_minimum_size = Vector2(0, P(29))
		name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(name)
		for step in [-5, 5]:
			var b := _box_button("%+d" % step, func():
				var total := int(lo.mod.ap) + int(lo.mod.he) + int(lo.mod.apds)
				lo.mod[k] = clampi(int(lo.mod[k]) + step, 0, int(lo.mod[k]) + room - total)
				lo.fix()
				lo.save()
				show_page(""), false, open, 10.5)
			b.custom_minimum_size = Vector2(P(30), P(26))
			row.add_child(b)
		col.add_child(row)
		col.add_child(_para(_mod_desc("ammo", k), 10.5, Color8(168, 160, 144)))

func _fitting_options(col: VBoxContainer) -> void:
	var lo := Game.loadout
	var slot := Fittings.slot(_cat)
	var desc := ""
	for o: Dictionary in slot.o:
		var id := str(o.id)
		var on: bool = lo.mod[_cat] == id
		var why := Supply.blocked(_cat, id)
		var can_buy := why.ends_with("補給券") and Supply.available() >= int(o.cost)
		var grade2 := int(Supply.grades.get(id, 1)) == 2
		var text := str(o.n) + ("　二型" if grade2 else "")
		if why != "":
			text += "（%s）" % why
		_option(col, text, on, func():
			if why != "" and can_buy:
				Sound.i.tone(660, 990, 0.12, 0.06, "square")
			if why == "" or Supply.buy(_cat, id):
				lo.mod[_cat] = id
				lo.fix()
				lo.save()
				if _hangar:
					_hangar.refresh()
			show_page(""), why == "" or can_buy)
		if on:
			desc = str(o.d)
			if id.begins_with("field_") and not grade2:
				desc += "\n可改造為二型（%d 補給券）：第一項效果再強 25%%。" % Supply.GRADE_COST
	col.add_child(_gap(6))
	col.add_child(_para(desc, 11.84, Color8(188, 183, 169)))
	var cur := str(lo.mod[_cat])
	if cur.begins_with("field_") and int(Supply.grades.get(cur, 1)) != 2:
		col.add_child(_box_button("改造為二型（%d 補給券）" % Supply.GRADE_COST, func():
			Supply.grade(cur)
			show_page(""), false, Supply.can_grade(cur), 11.0))

func _kit_options(col: VBoxContainer) -> void:
	var lo := Game.loadout
	var desc := "不帶野戰套件。"
	_option(col, "不裝野戰套件", lo.mod.kit == "none", func():
		lo.mod.kit = "none"
		lo.save()
		if _hangar:
			_hangar.refresh()
		show_page(""))
	for k: Dictionary in Fittings.data().kits:
		var id := str(k.id)
		var mark := Supply.kit_mark(id)
		var on: bool = lo.mod.kit == id
		var text := str(k.n)
		var ok := true
		if mark > 0:
			text += "　%s型" % ["一", "二", "三"][mark - 1]
		else:
			text += "（%d 補給券）" % int(k.cost)
			ok = Progress.rank() >= Fittings.kit_rank() and Supply.available() >= int(k.cost)
		_option(col, text, on, func():
			if mark > 0 or Supply.buy_kit(id):
				lo.mod.kit = id
				lo.fix()
				lo.save()
				if _hangar:
					_hangar.refresh()
			show_page(""), ok)
		if on:
			desc = "%s\n重 %s 噸。出擊熟練 %d 場。" % [str(k.d[maxi(mark, 1) - 1]), str(k.w[maxi(mark, 1) - 1]), int(Supply.sorties.get(id, 0))]
	col.add_child(_gap(6))
	col.add_child(_para("%s可買；帶著它撤離夠多場，升級半價。" % str(Progress.RANKS[Fittings.kit_rank()][0]), 10.5, Color8(168, 160, 144)))
	col.add_child(_para(desc, 11.84, Color8(188, 183, 169)))
	var cur := str(lo.mod.kit)
	if cur != "none":
		var mark := Supply.kit_mark(cur)
		var cost := Supply.upgrade_cost(cur)
		if mark > 0 and cost >= 0:
			var need_rank := int(Fittings.data().mk_rank[mark + 1])
			col.add_child(_box_button("升級到%s型（%d 補給券，%s可升）" % [["一", "二", "三"][mark], cost, str(Progress.RANKS[need_rank][0])], func():
				Supply.upgrade_kit(cur)
				show_page(""), false, Progress.rank() >= need_rank and Supply.available() >= cost, 10.5))

func _store_options(col: VBoxContainer) -> void:
	col.add_child(_para("用補給券兌換放進庫存，每次出擊帶一件。移動會中斷作業；撤離可帶回未使用的物資。", 11.0, Color8(188, 183, 169)))
	for key: String in Supply.STORES:
		var st: Dictionary = Supply.STORES[key]
		col.add_child(_txt("%s　庫存 %d" % [str(st.n), int(Supply.stock[key])], 12.0, UiTheme.HEAD))
		col.add_child(_para(str(st.d), 10.5, Color8(168, 160, 144)))
		col.add_child(_box_button("兌換一件（%d 補給券）" % int(st.cost), func():
			Supply.exchange(key)
			show_page(""), false, Supply.available() >= int(st.cost), 11.0))
	col.add_child(_gap(6))
	col.add_child(_txt("這次出擊攜帶", 12.0, UiTheme.HEAD))
	for c: Array in Supply.CARRY:
		_option(col, str(c[1]), str(Supply.stock.selected) == c[0], func():
			Supply.stock.selected = c[0]
			Supply.save()
			show_page(""), Supply.can_carry(str(c[0])))

# ───────────── 天賦 ─────────────

const PATH_ICON := [Color8(230, 153, 89), Color8(230, 153, 89), Color8(138, 106, 58), Color8(91, 124, 153)]

func _talents() -> void:
	var tree := Progress.tree()
	_path = clampi(_path, 0, tree.size() - 1)
	# 左：四條路線
	for i in tree.size():
		var b: Dictionary = tree[i]
		var spent := 0
		for n: Dictionary in b.nodes:
			if Progress.has(str(n.id)):
				spent += 1
		var on := i == _path
		var btn := UiTheme.item("", func():
			_path = i
			_talent_pick = ""
			show_page(""), on)
		_put(btn, P(32), P(130) + i * P(44), P(160), P(40))
		if on:
			var bar := ColorRect.new()
			bar.color = Color8(198, 162, 99)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_put(bar, 0, 0, maxf(2.0, P(1.5)), P(40), btn)
		var ico := _icon(i % 4, PATH_ICON[i % 4], P(16 if i % 4 == 3 else 14))
		_put(ico, P(8), P(20) - ico.custom_minimum_size.y / 2.0, ico.custom_minimum_size.x, ico.custom_minimum_size.y, btn)
		var nm := str(b.n)
		if nm.length() > 4 and nm.find("與") > 0:      # 舊版太長的路線名斷在「與」前面，兩行置中
			nm = nm.replace("與", "\n與")
		var name := _txt(nm, 14.04, UiTheme.YELLOW if on else Color8(222, 216, 202), 1.26)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name.add_theme_constant_override("line_spacing", roundi(-P(2)))
		name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_put(name, P(28), 0, P(88), P(40), btn)
		var cnt := _txt("%d/%d" % [spent, (b.nodes as Array).size()], 12.96, Color8(181, 154, 113))
		cnt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_put(cnt, P(118), 0, P(36), P(40), btn)
	# 中：這條路線的節點（照層級由上往下）
	var nodes: Array = (tree[_path].nodes as Array).duplicate()
	nodes.sort_custom(func(a: Dictionary, b: Dictionary): return int(a.tier) < int(b.tier))
	if _talent_pick == "" and not nodes.is_empty():
		_talent_pick = str(nodes[0].id)
	var col := _scroll(X(0.28), P(29), X(0.4), _s.y - P(37), 6.0)
	for n: Dictionary in nodes:
		col.add_child(_talent_row(n))
	# 右：點數與說明
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", roundi(P(4)))
	for part: Array in [["投入", Color8(227, 222, 211)], [str(Progress.spent()), Color8(221, 191, 131)], ["／", Color8(227, 222, 211)], [str(Progress.cap()), Color8(221, 191, 131)], ["　剩", Color8(227, 222, 211)], [str(Progress.cap() - Progress.spent()), Color8(221, 191, 131)]]:
		head.add_child(_txt(str(part[0]), 12.96, part[1]))
	head.add_child(_txt("　%s　可重置" % Progress.rank_name(), 10.37, Color8(190, 178, 154)))
	_put(head, X(0.72), P(27), X(0.26), P(20))
	var line := ColorRect.new()
	line.color = Color8(84, 74, 56)
	_put(line, X(0.72), P(58), X(0.24), 1)
	var n := Progress.node(_talent_pick)
	var det := _scroll(X(0.72), P(66), X(0.24), _s.y - P(66) - P(66), 6.0)
	if not n.is_empty():
		var id := str(n.id)
		var own := Progress.has(id)
		var hr := HBoxContainer.new()
		hr.add_theme_constant_override("separation", roundi(P(7)))
		hr.add_child(_icon(0, PATH_ICON[_path % 4], P(22)))
		var t := _txt(str(n.n), 18.36, Color8(244, 233, 212), 2.2)
		t.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hr.add_child(t)
		det.add_child(hr)
		det.add_child(_para(str(n.d), 12.96, Color8(201, 192, 162)))
		var extra := "花費 %d 點" % int(n.c)
		var need := []
		for r in n.r:
			need.append(str(Progress.node(str(r)).get("n", r)))
		if not need.is_empty():
			extra += "\n前置：" + ("擇一 " if int(n.get("any", 0)) == 1 else "") + "、".join(need)
		if str(n.ex) != "":
			extra += "\n和「%s」二選一" % str(Progress.node(str(n.ex)).get("n", n.ex))
		if int(n.get("core", 0)) == 1:
			extra += "\n核心天賦"
		det.add_child(_para(extra, 12.0, Color8(168, 159, 132)))
		if own:
			det.add_child(_line_button("退還（靠它當前置的也會一起退）", func():
				Progress.refund(id)
				Game.loadout.fix()
				Game.loadout.save()
				show_page("")))
		else:
			det.add_child(_line_button("投入（%d 點）" % int(n.c), func():
				Progress.buy(id)
				Sound.i.tone(660, 990, 0.12, 0.06, "square")
				show_page(""), Progress.can_buy(id)))
	det.add_child(_line_button("全部重置", func():
		Progress.reset()
		Game.loadout.fix()
		Game.loadout.save()
		show_page(""), Progress.spent() > 0, true))

## 天賦頁的細框按鍵（投入、全部重置）
func _line_button(text: String, go: Callable, enabled := true, dim := false) -> Button:
	var b := _box_button(text, go, false, enabled, 12.96, 1.17)
	var st := UiTheme.box(Color(0, 0, 0, 0), Color8(105, 86, 55), P(4))
	for s in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(s, st)
	b.add_theme_stylebox_override("disabled", UiTheme.box(Color(0, 0, 0, 0), Color8(60, 52, 38), P(4)))
	if dim:
		b.add_theme_color_override("font_color", Color8(145, 139, 125))
	b.custom_minimum_size = Vector2(0, P(36))
	return b

## 一個天賦節點：可以投入的是金色底，已投入的圖示填滿，二選一、核心在右邊標出
func _talent_row(n: Dictionary) -> Button:
	var id := str(n.id)
	var own := Progress.has(id)
	var can := Progress.can_buy(id)
	var pick := id == _talent_pick
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, P(32))
	var bg := Color8(52, 43, 25) if can or own else Color8(19, 18, 15, 250)
	var st := UiTheme.box(bg, Color8(147, 129, 93, 217))
	if pick:                   # 選中的節點：框線加粗變金色，上面再一條細線（舊版的雙線）
		st = UiTheme.box(Color8(74, 62, 34) if can or own else Color8(40, 35, 24), Color8(194, 165, 105), 0.0, maxi(1, roundi(P(1))))
		st.expand_margin_top = P(4)
		st.border_width_top = maxi(1, roundi(P(0.6)))
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(s, st)
	b.pressed.connect(func(): if Sound.i: Sound.i.click())
	b.pressed.connect(func():
		_talent_pick = id
		show_page(""))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", roundi(P(6)))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_right = -P(70)
	row.add_child(_icon(0, PATH_ICON[_path % 4] if own or can else Color8(120, 92, 52), P(11)))
	var ab := _txt(str(n.get("ab", "")), 12.24, UiTheme.YELLOW if pick or can else Color8(222, 216, 202), 1.1)
	ab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ab)
	var name := _txt(str(n.n), 11.16, Color8(222, 215, 197), 0.67)
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var em := StyleBoxFlat.new()
	em.bg_color = Color8(21, 19, 15, 245)
	em.content_margin_left = P(3)
	em.content_margin_right = P(3)
	name.add_theme_stylebox_override("normal", em)
	row.add_child(name)
	var tag := "%d 點" % int(n.c)
	if str(n.ex) != "":
		tag += "　二選一"
	if int(n.get("core", 0)) == 1:
		tag += "　核心"
	if own:
		tag = "已投入　" + tag
	var t := _txt(tag, 10.77, Color8(138, 130, 112), 1.1)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(t)
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.offset_right = -P(9)
	return b

## 舊版的小圖示：0 方塊（金框、深底、裡面填色）、1 圓（圈裡一個點）、2 五角、3 菱形
func _draw_icon(c: Control, kind: int, fill: Color, size: float) -> void:
	var line := Color8(198, 162, 99)
	var r := Rect2(Vector2.ZERO, c.size)
	var m := r.size / 2.0
	var w := maxf(1.0, size / 12.0)
	match kind:
		0:
			c.draw_rect(r, Color8(26, 22, 16))
			c.draw_rect(r.grow(-w * 2.2), fill)
			c.draw_rect(r.grow(-w * 0.5), line, false, w)
		1:
			c.draw_circle(m, m.x, Color8(26, 22, 16))
			c.draw_circle(m, m.x * 0.42, fill)
			c.draw_arc(m, m.x - w * 0.5, 0, TAU, 32, line, w, true)
		2:
			var pts := PackedVector2Array()
			for i in 5:
				var a := -PI / 2 + i * TAU / 5
				pts.append(m + Vector2(cos(a), sin(a)) * m.x * 1.05)
			c.draw_colored_polygon(pts, fill)
		3:
			var pts := PackedVector2Array([Vector2(m.x, 0), Vector2(r.size.x, m.y), Vector2(m.x, r.size.y), Vector2(0, m.y)])
			c.draw_colored_polygon(pts, fill)
			pts.append(pts[0])
			c.draw_polyline(pts, line, w, true)

func _icon(kind: int, fill: Color, size: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(size, size)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(_draw_icon.bind(c, kind, fill, size))
	return c

# ───────────── 系統設定 ─────────────

func _settings() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	_put(dim, 0, 0, _s.x, _s.y)
	var m := P(9)
	var w := _s.x - m * 2
	var frame := _panel(m, m, w, _s.y - m * 2, Color8(16, 17, 15), Color8(84, 74, 56))
	# 上：標題列
	var head := _panel(0, 0, w, P(54), Color8(16, 17, 15), Color8(84, 74, 56), frame)
	_put(_txt("設定", 15.84, Color8(223, 194, 141), 2.53), P(12), P(15), P(60), P(24), head)
	var note := _notice if _notice != "" else "變更會立刻儲存　　版本 %s" % Game.VERSION
	_notice = ""
	_put(_txt(note, 13.2, Color8(201, 192, 162)), P(62), P(17), w * 0.6, P(20), head)
	var edit := _box_button("編輯按鍵配置", _edit_layout.bind(maxi(0, int(Game.settings.get("layout", 0)) - 4)), true, true, 12.48, 1.25)
	_put(edit, w - P(120), P(8), P(108), P(38), head)
	# 左：畫面預覽
	var pv_w := (w - P(24)) * 0.42
	var pv := SettingsPreview.new()
	_put(pv, P(12), P(96), pv_w, pv_w * 0.46)
	pv.position += frame.position
	var tag := _txt("預覽：切換畫面選項會即時改變", 13.2, Color8(201, 192, 162))
	var tagbg := ColorRect.new()
	tagbg.color = Color8(22, 19, 15, 217)
	_put(tagbg, P(16) + m, P(97) + m, _tw(tag.text, 13.2) + P(8), P(22))
	_put(tag, P(20) + m, P(98) + m, pv_w, P(20))
	# 右：一列一列的設定
	var col := _scroll(pv_w + P(24), P(62), w - pv_w - P(36), _s.y - m * 2 - P(62) - P(62), 0.0, frame)
	_set_head(col, "雲端存檔與帳號")
	_cloud_rows(col)
	_set_head(col, "畫面")
	_set_choice(col, "像素大小", "畫面切成多大的像素。細＝格子小、比較清楚，也比較吃效能。", Game.PIXEL_SIZES, "px")
	_set_choice(col, "抖色（網點）", "用交錯的小點模擬漸層、煙霧和火光的淡出。弱＝點比較少、比較淡；關＝改成平滑色階。", Game.DITHERS, "dith")
	_set_choice(col, "描邊", "機體和物件外圍的深色輪廓線。", [[true, "開"], [false, "關"]], "line")
	_set_choice(col, "原始 3D", "關掉所有像素後製，看原本的 3D 畫面（測試用）。", [[false, "關"], [true, "開"]], "raw")
	_set_choice(col, "畫面震動", "中彈、爆炸、開砲時鏡頭晃動。", [[true, "開"], [false, "關"]], "shk")
	_set_choice(col, "瞄準分劃", "自由瞄準時準星的樣子。預設：乾淨的圓圈。美式：下方有各距離的線，把對應距離的線壓在目標上。德式與蘇式照真品要先裝定距離：用「距離＋／－」調，瞄準記號會跟著移動。彈道都一樣。", ScopeReticle.STYLES, "scope")
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	_set_row(col, "全螢幕", "", [[full, "離開全螢幕" if full else "進入全螢幕", func():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		show_page.call_deferred("")]], false)
	_set_head(col, "聲音")
	_set_choice(col, "音效", "", [[true, "開"], [false, "關"]], "snd")
	_set_choice(col, "音量", "音效與音樂一起放大或縮小。", Game.VOLUMES, "vol")
	_set_choice(col, "音樂音量", "標題、基地與戰場的背景音樂。實際大小還會乘上「音量」。", Game.MUSIC_LEVELS, "mus")
	_set_choice(col, "部位破壞音", "打掉敵機部位時的聲音，點一下可試聽。", Game.BREAK_SOUNDS, "brk")
	_set_head(col, "操作")
	_set_choice(col, "自動鎖定", "開＝一定範圍內的敵人自動鎖定、目標被擊毀自動換下一個；隨時可按「解鎖」關掉。關＝出擊時預設不鎖定，要自己按或點敵人。", [[true, "開"], [false, "關"]], "lk")
	_set_choice(col, "按鍵配置", "戰場按鍵的擺法。三指：左臂鍵移到左上、小地圖下移；四指：再把右臂鍵移到右上；左撇子：左右對調；自訂：自己拖曳。", HudLayout.LAYOUTS, "layout")
	var edits := []
	for slot in 3:
		edits.append([false, "編輯" + str(HudLayout.LAYOUTS[4 + slot][1]), _edit_layout.bind(slot)])
	_set_row(col, "自訂配置", "進一個沒有敵人的戰場，拖曳每顆鍵與受損圖、調大小、隱藏不用的，存好後回到這裡。", edits, false)
	_set_head(col, "其他")
	_set_row(col, "百科", "查看友軍與敵軍的機體說明。", [[false, "打開百科", func(): show_page("book")]], false)
	if OldSave.available():
		_set_row(col, "舊版進度", "把舊網頁版的經驗、天賦、配備、設定搬過來。", [[false, "匯入舊版進度", func():
			_notice = OldSave.import_all()
			Sound.i.apply_settings()
			show_page("")]], false)
	# 下：儲存、還原預設、關閉
	var foot := _panel(0, frame.size.y - P(62), w, P(62), Color8(16, 17, 15), Color8(84, 74, 56), frame)
	var fw := w - P(24)
	_put(_box_button("儲存", func():
		Game.save_settings()
		show_page("home"), true, true, 13.2), P(12), P(10), fw * 0.4, P(44), foot)
	_put(_box_button("還原預設", func():
		Game.settings = Game.DEFAULTS.duplicate(true)
		Sound.i.apply_settings()
		Game.save_settings()
		_notice = "已還原預設"
		show_page(""), false, true, 13.2), P(12) + fw * 0.4 + P(8), P(10), fw * 0.3 - P(8), P(44), foot)
	_put(_box_button("關閉", func(): show_page("home"), false, true, 13.2), P(12) + fw * 0.7 + P(8), P(10), fw * 0.3 - P(8), P(44), foot)

func _edit_layout(slot: int) -> void:
	Game.edit_slot = slot
	Game.edit_layout = true
	sortie.emit(Game.drop_zone)

func _set_head(col: VBoxContainer, text: String) -> void:
	col.add_child(_gap(10))
	col.add_child(_txt(text, 12.0, Color8(221, 191, 131)))
	var u := ColorRect.new()
	u.color = Color8(87, 80, 63)
	u.custom_minimum_size = Vector2(0, 1)
	col.add_child(u)
	col.add_child(_gap(4))

## 一列設定：左邊名稱與說明，右邊一排按鍵。buttons＝[[是否選中, 字, 按下去做什麼], …]
func _set_row(col: VBoxContainer, name: String, hint: String, buttons: Array, dashed := true) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(P(10)))
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 0)
	left.custom_minimum_size = Vector2(P(158), 0)
	left.size_flags_horizontal = Control.SIZE_FILL
	left.add_child(_txt(name, 13.2, Color8(227, 222, 211)))
	if hint != "":
		var h := _para(hint, 12.0, Color8(168, 159, 132), 1.3)
		h.custom_minimum_size = Vector2(P(158), 0)
		left.add_child(h)
	row.add_child(left)
	var right := HFlowContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("h_separation", roundi(P(6)))
	right.add_theme_constant_override("v_separation", roundi(P(6)))
	for b: Array in buttons:
		var btn := _box_button(str(b[1]), b[2], bool(b[0]), true, 13.2)
		btn.custom_minimum_size = Vector2(P(80), P(44))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right.add_child(btn)
	row.add_child(right)
	col.add_child(row)
	col.add_child(_gap(6))
	var u := ColorRect.new()
	u.color = Color8(70, 64, 50, 160) if dashed else Color8(70, 64, 50, 90)
	u.custom_minimum_size = Vector2(0, 1)
	col.add_child(u)
	col.add_child(_gap(6))

func _set_choice(col: VBoxContainer, name: String, hint: String, options: Array, key: String) -> void:
	var list := []
	for o: Array in options:
		var on: bool = str(Game.settings[key]) == str(o[0]) if o[0] is String or o[0] is bool else is_equal_approx(float(Game.settings[key]), float(o[0]))
		list.append([on, o[1], func():
			Game.settings[key] = o[0]
			Game.save_settings()
			Sound.i.apply_settings()
			if key == "brk":               # 點一下試聽
				Sound.i.tear(Vector3.INF)
			show_page("")])
	_set_row(col, name, hint, list)

## 雲端存檔（只有網頁版）：狀態每半秒向瀏覽器問一次，有變化才重排
var _cloud_seen := ""
var _cloud_tick := 0.0

func _cloud_rows(col: VBoxContainer) -> void:
	if not CloudSave.available():
		_set_row(col, "雲端存檔", "只有網頁版能用。進度先存在這台裝置上。", [], false)
		return
	var st := CloudSave.state()
	var busy: bool = st.get("busy", false)
	var user: Variant = st.get("user")
	var msg := str(st.get("msg", ""))
	if not st.get("ready", false):
		_set_row(col, "正在確認登入狀態…", msg, [], false)
	elif user == null:
		_set_row(col, "尚未登入", "可先建立「幽靈帳號」立即同步進度，或直接登入 Google 帳號跨裝置遊玩。" + ("\n" + msg if msg != "" else ""), [[false, "建立幽靈帳號", func(): if not busy: CloudSave.call_js("ghost")], [false, "Google 登入", func(): if not busy: CloudSave.call_js("google")]], false)
	else:
		_set_row(col, "已登入：" + str(st.get("name", "")), "目前這台裝置：%s　經驗 %d　天賦 %d 個" % [Progress.rank_name(), Progress.xp, Progress.talents.size()] + ("\n" + msg if msg != "" else ""), [[false, "上傳進度", func(): if not busy: CloudSave.upload()], [false, "下載進度", func(): if not busy: CloudSave.call_js("download")], [false, "登出", func(): if not busy: CloudSave.call_js("logout")]], false)

var _scan := 0.0

func _process(dt: float) -> void:
	_scan -= dt
	if _scan <= 0.0:                  # 清單內容局部重排後，新出現的按鍵也要能讓清單捲動
		_scan = 0.3
		_let_lists_scroll()
	if page != "settings" or not CloudSave.available():
		return
	_cloud_tick -= dt
	if _cloud_tick > 0.0:
		return
	_cloud_tick = 0.5
	var st := CloudSave.state()
	var sig := JSON.stringify(st)
	if sig == _cloud_seen:
		return
	var first := _cloud_seen == ""
	_cloud_seen = sig
	if not st.get("busy", false) and CloudSave.apply_downloaded():
		_notice = "已套用雲端的進度：%s　經驗 %d　天賦 %d 個" % [Progress.rank_name(), Progress.xp, Progress.talents.size()]
	if not first:
		show_page("")

# ───────────── 戰地百科 ─────────────
## 資料在 assets/data/book.json（由 tools/bake_book.mjs 從舊版轉出）。整個畫面是可以轉的模型；
## 上面篩選列（陣營、世代、類型），左邊部位，右邊單位清單，下面是說明。
var _book_data := {}
var _book_side := "x"
var _book_gen := 0
var _book_type := ""
var _book_unit := ""
var _book_part := "all"

func _book_load() -> Dictionary:
	if _book_data.is_empty():
		_book_data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/book.json"))
	return _book_data

func _book_list() -> Array:
	var out := []
	for e: Dictionary in _book_load().list:
		if e.side != _book_side or (_book_side == "x" and ((_book_gen != 0 and int(e.gen) != _book_gen) or (_book_type != "" and str(e.typ) != _book_type))):
			continue
		out.append(e)
	return out

func _book() -> void:
	var list := _book_list()
	if list.is_empty():
		_book_unit = ""
	elif _book_unit == "" or not list.any(func(e): return e.k == _book_unit):
		_book_unit = str(list[0].k)
	_unit()

func _filter(row: HBoxContainer, options: Array, now: Variant, pick: Callable) -> void:
	for o: Array in options:
		var b := _box_button(str(o[1]), func():
			pick.call(o[0])
			_book_part = "all"
			show_page("book"), str(o[0]) == str(now), true, 12.0)
		b.custom_minimum_size = Vector2(maxf(P(42), _tw(str(o[1]), 12.0) + P(18)), P(36))
		b.clip_text = false
		row.add_child(b)

func _unit() -> void:
	var data := _book_load()
	var entry := {}
	for e: Dictionary in data.list:
		if e.k == _book_unit:
			entry = e
	# 整個畫面：模型
	var box := ModelPreview.new()
	var u: Unit = null
	if not entry.is_empty():          # 要在放進畫面前接上：放進去的當下就 ready 了
		u = PlayerBuilder.build(Game.loadout.mod) if entry.file == "player" else UnitCatalog.make(str(entry.file))
		box.ready.connect(func():
			box.show_unit(u)
			box.isolate(_book_part)
			box.zoom = 1.7, CONNECT_DEFERRED)
	_put(box, 0, 0, _s.x, _s.y)
	# 左上：設定；右上：回到基地
	_put(_box_button("設定", func(): show_page("settings"), false, true, 12.0), P(8), P(8), P(46), P(34))
	_put(_box_button("回到基地", func(): show_page("home"), false, true, 12.0), _s.x - P(90), P(8), P(80), P(40))
	# 上：篩選列
	var bar := _panel(X(0.235), P(4), X(0.46), P(86), Color8(14, 15, 13, 230), Color8(84, 74, 56))
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", roundi(P(4)))
	_filter(r1, [["f", "友軍"], ["x", "敵軍"]], _book_side, func(v): _book_side = v)
	if _book_side == "x":
		r1.add_child(_txt("世代", 12.0, Color8(169, 159, 132)))
		_filter(r1, [[0, "全部"], [1, "一代"], [2, "二代"], [3, "三代"], [4, "四代"]], _book_gen, func(v): _book_gen = int(v))
	_put(r1, P(4), P(4), bar.size.x - P(8), P(36), bar)
	if _book_side == "x":
		var r2 := HBoxContainer.new()
		r2.add_theme_constant_override("separation", roundi(P(4)))
		r2.add_child(_txt("類型", 12.0, Color8(169, 159, 132)))
		_filter(r2, data.types as Array, _book_type, func(v): _book_type = str(v))
		_put(r2, P(4), P(44), bar.size.x - P(8), P(36), bar)
	else:
		bar.size.y = P(44)
	# 右：單位清單
	var rp := _panel(_s.x - P(175), P(60), P(175), _s.y - P(60), Color8(14, 15, 13, 230), Color8(84, 74, 56))
	var lc := _scroll(P(6), P(6), rp.size.x - P(12), rp.size.y - P(12), 6.0, rp)
	for e: Dictionary in _book_list():
		var b := _box_button(str(e.short), func():
			_book_unit = str(e.k)
			_book_part = "all"
			show_page("unit"), e.k == _book_unit, true, 12.0)
		b.custom_minimum_size = Vector2(0, P(42))
		lc.add_child(b)
	if entry.is_empty():
		var none := _txt("沒有符合的單位", 13.0, UiTheme.DIM)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_put(none, 0, _s.y / 2.0, _s.x, P(20))
		return
	# 左：部位
	var lp := _panel(P(1), P(60), P(110), _s.y - P(60), Color8(14, 15, 13, 230), Color8(84, 74, 56))
	var part := []
	for p: Array in entry.parts:
		if p[0] == _book_part:
			part = p
	if part.is_empty():
		part = entry.parts[0]
	var i := 0
	for p: Array in entry.parts:
		var b := _box_button(str(p[1]), func():
			_book_part = str(p[0])
			show_page("unit"), p[0] == part[0], true, 12.0)
		_put(b, P(5), P(7) + i * P(46), P(98), P(40), lp)
		i += 1
	# 下：名稱與說明
	var dw := _s.x - P(176) - P(120) - P(16)
	var dp := _panel(P(120), _s.y - P(104), dw, P(100), Color8(14, 15, 13, 225), Color8(84, 74, 56))
	var dc := _scroll(P(10), P(6), dw - P(20), P(88), 2.0, dp)
	var head := "%s　%s" % [str(entry.full), str(part[1])]
	dc.add_child(_txt(head, 14.0, Color8(241, 214, 155), 1.0))
	var text := ""
	if part[0] == "all" and int(entry.gen) > 0:
		text = "【%s・%s】" % [str(data.gens[int(entry.gen)]), str(entry.role)]
	text += str(part[2])
	if part[0] != "all" and u:
		var pd: Dictionary = u.data.get("parts", {})
		if pd.has(part[0]):
			var d: Dictionary = pd[part[0]]
			text += "\n耐久 %d　裝甲 %d" % [int(d.get("max", d.get("hp", 0))), int(d.get("ar", 0))]
	dc.add_child(_para(text, 12.24, Color8(211, 207, 195)))

# ───────────── 任務結算 ─────────────

func _debrief() -> void:
	var r := Game.result
	var won: bool = r.get("won", false)
	var w := maxf(P(300), X(0.42))
	var h := P(250)
	var p := _panel((_s.x - w) / 2.0, (_s.y - h) / 2.0, w, h, Color8(14, 15, 14, 245), Color8(139, 121, 86))
	var col := _scroll(P(14), P(10), w - P(28), h - P(70), 4.0, p)
	col.add_child(_txt("作戰勝利" if won else "作戰失敗", 17.0, UiTheme.SEL_TEXT, 2.0))
	var tp: Dictionary = r.get("vouchers", {})
	var lines := "任務：%s　%s\n擊毀：%d　作戰時間 %d 分 %02d 秒\n補給券：+%d（作戰目標 %d、擊毀 %d、任務獎勵 %d）\n目前可用：%d\n功勳：+%d　軍階 %s%s" % [
		str(r.get("mission", "")), str(r.get("reason", "")), int(r.get("kills", 0)), int(r.get("time", 0)) / 60, int(r.get("time", 0)) % 60,
		int(tp.get("goal", 0)) + int(tp.get("kill", 0)) + int(tp.get("mission", 0)), int(tp.get("goal", 0)), int(tp.get("kill", 0)), int(tp.get("mission", 0)),
		Supply.available(), int(r.get("xp", 0)), str(r.get("rank", Progress.rank_name())), "（晉升）" if r.get("promoted", false) else ""]
	col.add_child(_para(lines, 12.5, Color8(227, 222, 211), 1.6))
	for o: Dictionary in r.get("objectives", []):
		col.add_child(_txt(("◆ " if o.done else "◇ ") + str(o.n) + ("　完成" if o.done else "　未完成"), 12.0, Color8(227, 222, 211) if o.done else UiTheme.DIM))
	if not won:
		col.add_child(_para("沒完成任務：已經拿到的擊毀與目標補給券保留，拿不到任務獎勵。", 11.5, UiTheme.DIM))
	_put(_box_button("確認", func(): show_page("home"), true, true, 13.2), P(14), h - P(56), w - P(28), P(44), p)
