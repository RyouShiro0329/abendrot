class_name Menu
extends CssPage
## 基地的各個畫面，版面與外觀照舊版網頁版（tpl.html 的 #hq、#mod、#set、#pan、#deb）：
## 主選單（home）：後面是 3D 機庫，左上 ABENDROT 與標題，左邊一排「— 出擊作戰」選單，右上軍階與補給券，下方據點名與機名。
## 出擊（sortie）：主選單不動，右邊一塊面板：等級分頁、作戰任務、任務說明、登陸地點地圖與出擊鍵。
## 整備（loadout，含細部改裝、野戰套件、任務物資；內容在 ui/loadout_page.gd）與天賦（talents）：左上機名與兩個分頁，左邊分類清單，中間是機庫裡的座機，右邊是選項與說明、完成鍵。
## 系統設定（settings，含雲端存檔）：內容在 ui/settings_page.gd，和戰場裡的「設定」鍵共用。
## 戰地百科（book、unit）：整個畫面是模型檢視，上面篩選列，左邊部位，右邊單位清單。
## 任務結算（debrief）：主選單上面一個置中的小面板，再按「數據報告」看細節。內容在 ui/debrief_page.gd。
## 尺寸都用 UiTheme.px（舊版 800×360 畫面上的 CSS 像素，以畫面高換算），左右位置用畫面寬的比例。
## 內容放不下的地方都可以拖曳捲動。

signal sortie(drop_zone: int)

const NAV := [["sortie", "出擊作戰", "aim"], ["loadout", "整備改裝", "tools"], ["talents", "天賦", "rank"], ["book", "戰地百科", "book"], ["settings", "系統設定", "set"]]
const MECH := "鐵鷲　二型"

var page := "home"
var _map := {}
var _hangar: HangarView
var _settings := SettingsPage.new(self)
var _debrief := DebriefPage.new(self)
var _loadout := LoadoutPage.new(self)
var _talent := TalentPage.new(self)
var _book_unit := ""
var _book_part := "all"

func _ready() -> void:
	Game.load_settings()
	_load_map()
	_book_unit = DevArgs.text("unit") if DevArgs.has("unit") else ""      # 開發用：--menu=unit --unit=代號 --part=部位
	_book_part = DevArgs.text("part") if DevArgs.has("part") else "all"
	get_viewport().size_changed.connect(show_page.bind(""))
	show_page(page)

func show_page(which: String) -> void:
	if which != "":
		page = which
	if page == "fittings":
		page = "loadout"
		_loadout.pick("muz")
	elif page == "stores":
		page = "loadout"
		_loadout.pick("store")
	elif page == "cloud":
		page = "settings"
	if page == "title" and which == "":
		return                         # 只是螢幕大小變了：開始畫面會自己重排
	_s = get_viewport_rect().size
	position = Vector2.ZERO          # 上層不是版面節點，要自己把大小設成整個螢幕
	size = _s
	# 同一頁重排（例如在設定頁點了一個選項）時，清單要停在原本捲到的位置，不要跳回最上面（主人 2026-12-21 回報的老問題）
	var keep := _scroll_state() if which == "" else []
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
			title.start.connect(func(): show_page("debrief" if Settlement.unread else "home"))      # 上一場沒打完：先看補算的結算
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
		_hangar.centered = page == "loadout"
		_hangar.view.rest(page == "talents")      # 天賦頁整面是紙，後面的機庫看不到，停下來省電
		_hangar.show_mod(_loadout.preview() if page == "loadout" else Game.loadout.mod)      # 整備頁看哪個選項，就先把它裝在模型上看樣子
	_ui = Control.new()
	_ui.size = _s
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.theme = UiTheme.make(_s)
	add_child(_ui)
	match page:
		"home": _home()
		"sortie": _home(); _sortie()
		"debrief": _home(); _debrief.build()
		"loadout": _loadout.build()
		"talents": _talent.build()
		"settings": _settings.build()
		"book", "unit": _book()
	if not keep.is_empty():
		_restore_scroll.call_deferred(_ui, keep)
	_let_lists_scroll()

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
	# 右上：軍階、功勳、補給券。開了右邊面板就藏起來（舊版被面板蓋掉）
	if page == "home":
		var purse := TopBar.wallet(self, TopBar.GOLD)
		_hgrad([[0.0, Color(0, 0, 0, 0)], [1.0, Color8(9, 9, 9, 150)]], _s.x - P(40) - float(purse[1]) - X(0.04), 4.0 * h, float(purse[1]) + P(56), 6.5 * h)
		_put(purse[0], X(0.96) - float(purse[1]), 4.0 * h, purse[1], 6.5 * h)
	# 左邊選單：每項前面一個圖示，選中的字變金色、底是往右淡出的金色
	var top := 32.0 * h
	var item_h := (100.0 - 32.0 - 14.0) / 6.0 * h
	var lit := page if page != "home" and page != "debrief" else "sortie"
	for i in NAV.size():
		var key: String = NAV[i][0]
		var on := key == lit
		_nav_item(str(NAV[i][1]), str(NAV[i][2]), on, X(0.05), top + i * item_h, X(0.23), item_h, func(): show_page(key))
	var foot := _txt("前進基地　／　灰鴉", 3.15 * 3.6, Color8(192, 180, 153), 3.15 * 3.6 * 0.15)
	_put(foot, X(0.05), _s.y - 5.0 * h - 4.0 * h, X(0.4), 4.0 * h)
	if page == "home" or page == "debrief":
		var mech := _txt(MECH, 4.0 * 3.6, Color8(238, 232, 218), 4.0 * 3.6 * 0.2)
		mech.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_put(mech, X(0.5), _s.y - 5.0 * h - 5.0 * h, X(0.46) - P(14), 5.0 * h)
		var bar := ColorRect.new()
		bar.color = Color8(201, 172, 107)
		_put(bar, X(0.96) - P(2), _s.y - 10.0 * h, P(2), 5.0 * h)

func _nav_item(text: String, icon: String, on: bool, x: float, y: float, w: float, h: float, go: Callable) -> void:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	var lit := UiTheme.fade_box(Color8(172, 133, 55, 46))
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(s, lit if on and s != "focus" else StyleBoxEmpty.new())
	b.pressed.connect(func(): if Sound.i: Sound.i.click())
	b.pressed.connect(go)
	_put(b, x, y, w, h)
	var fs := 4.25 * 3.6
	_put(Icons.node(icon, P(17), Color8(255, 218, 145) if on else Color8(178, 152, 104)), P(5), h / 2.0 - P(8.5), P(17), P(17), b)
	if on:
		var bar := ColorRect.new()
		bar.color = Color8(198, 162, 99)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_put(bar, 0, 0, maxf(2.0, P(1.6)), h, b)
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
	# 左欄：等級分頁、任務、說明
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", roundi(P(4)))
	for i in 3:
		var b := _box_button(["等級一", "等級二", "等級三"][i], func(): pass, i == 0, i == 0, 10.85)
		if i > 0:
			b.tooltip_text = "施工中"
		b.custom_minimum_size = Vector2((c1w - P(8)) / 3.0, P(40))
		tabs.add_child(b)
	_put(tabs, pad, P(14), c1w, P(40), panel)
	var mb := _box_button("", func(): pass, true, true, 12.06)
	_put(mb, pad, P(60), c1w, P(36), panel)
	_put(_txt(str(ms.get("n", "")), 12.06, UiTheme.SEL_TEXT), P(9), 0, c1w * 0.6, P(36), mb).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var info := _txt("威脅 %s　獎勵 %d 點" % [str(ms.get("th", "")), int(ms.get("tp", 0))], 10.25, UiTheme.DIM)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_put(info, c1w * 0.4, 0, c1w * 0.6 - P(9), P(36), mb)
	var desc := _scroll(pad, P(102), c1w, panel.size.y - P(102) - pad, 4.0, panel)
	_brief(desc, ms)
	# 右欄：登陸地點地圖、地點按鍵、出擊
	_put(_txt("登陸地點", 10.92, UiTheme.HEAD, 0.87), c2x, P(14), c2w, P(15), panel)
	var dz: Array = _map.get("dz", [])
	var zmap := ZoneMap.new(Game.MAP, dz, Game.drop_zone)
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
	var order := range(dz.size())            # 按鍵由左到右照地圖上的位置排（東邊在右，也就是 x 小的在右）
	order.sort_custom(func(a: int, b: int) -> bool: return float(dz[a].p[0]) > float(dz[b].p[0]))
	for k: int in order:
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

const BRIEF_ICON := {"灘頭": "anchor", "內陸": "map", "可以打的設施": "facility"}

## 任務說明：開場一段，七項作戰目標一項一列（圖示、名稱、內容），其餘照「標題：內容」分段。
## 文字正本是地圖資料的任務說明（ms.d），這裡只負責拆段；拆不出來就整段照原樣寫
func _brief(col: VBoxContainer, ms: Dictionary) -> void:
	var goals: Array = ms.get("op", [])
	for para in str(ms.get("d", "")).split("\n", false):
		var head := para.get_slice("：", 0) if para.find("：") in range(1, 9) else ""
		if head == "作戰目標" and not goals.is_empty():
			_section(col, "star", "作戰目標　%d 項" % goals.size())
			var i := 0
			for line in para.substr(5).split("。", false):
				if i < goals.size() and line.find("、") == 1:
					col.add_child(_goal_row(str(goals[i].n), line.substr(2).trim_prefix("摧毀")))
					i += 1
				else:
					col.add_child(_para(line + "。", 11.4, UiTheme.DIM))
			col.add_child(_gap(4))
		elif head != "":
			_section(col, BRIEF_ICON.get(head, "info"), head)
			col.add_child(_para(para.substr(head.length() + 1), 11.6, Color8(211, 207, 195)))
			col.add_child(_gap(4))
		else:
			col.add_child(_para(para, 11.8, Color8(211, 207, 195)))
			col.add_child(_gap(4))

func _goal_row(name: String, what: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(P(7)))
	var ico := Icons.node(Icons.goal(name), P(20), Color8(222, 184, 112))
	ico.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(ico)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	words.add_child(_txt(name, 12.0, UiTheme.SEL_TEXT, 0.0, true))
	words.add_child(_para(what + "。", 10.8, Color8(196, 190, 174), 1.25))
	row.add_child(words)
	return row

## 讀出擊頁要顯示的地圖資料
func _load_map() -> void:
	_map = JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/%s/map.json" % Game.MAP))
	Game.drop_zone = mini(Game.drop_zone, maxi(0, (_map.get("dz", []) as Array).size() - 1))

# ───────────── 整備與天賦共用的外框 ─────────────

func reload() -> void:
	show_page("")

func close_settings() -> void:
	Game.save_settings()
	show_page("home")

func edit_layout(slot: int) -> void:
	Game.edit_slot = slot
	Game.edit_layout = true
	sortie.emit(Game.drop_zone)

func _process(dt: float) -> void:
	super(dt)
	if page == "settings":
		_settings.tick(dt)
	elif (page == "book" or page == "unit") and _book_page:
		_book_page.tick()

# ───────────── 戰地百科 ─────────────
## 資料在 assets/data/book.json（手寫的正本）。整個畫面是可以轉的模型；
## 上面篩選列（陣營、世代、類型），左邊部位，右邊單位清單，下面是說明。
## 戰地百科：整頁在 ui/book/book_page.gd（模型舞台、動作展示、資料各自一個檔）。這裡只負責把它放進畫面。
var _book_page: BookPage

func _book() -> void:
	_book_page = BookPage.new()
	if _book_unit != "":
		BookPage.file = _book_unit
		for e: Dictionary in BookData.entries():
			if e.file == _book_unit:
				BookPage.cat = str(e.cat)
	_book_page.build(self)
	if _book_part != "all" or DevArgs.has("bookmode") or DevArgs.has("bookact") or DevArgs.has("bookyaw"):      # 開發用：--menu=book --unit=檔名 --part=部位 --bookmode=xray --bookact=fire --bookyaw=角度 --bookpitch=俯角
		_book_dev.call_deferred()

func _book_dev() -> void:
	await get_tree().process_frame
	if _book_part != "all":
		_book_page._pick_part(_book_part)
	if DevArgs.has("bookmode"):
		_book_page._pick_mode(DevArgs.text("bookmode"))
	if DevArgs.has("bookact"):
		_book_page._pick_act(DevArgs.text("bookact"))
	if DevArgs.has("bookyaw"):
		_book_page.stage.spin = false
		_book_page.stage.yaw = DevArgs.number("bookyaw", 2.5)
	if DevArgs.has("bookpitch"):
		_book_page.stage.pitch = DevArgs.number("bookpitch", 0.42)
