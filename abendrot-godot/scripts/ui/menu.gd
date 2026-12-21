class_name Menu
extends Control
## 基地的各個選單畫面：主選單、出擊（任務與登陸點）、系統設定、戰地百科、任務結算。
## 用 Godot 的版面節點排，螢幕大小改變時整個重排，內容太長可以拖曳捲動。
## 整備分三頁：改裝與配彈（loadout）、細部改裝與野戰套件（fittings，要花補給券）、任務物資（stores）。
## 主選單後面是 3D 機庫（ui/hangar_view.gd）。還沒搬：連線合作。

signal sortie(drop_zone: int)

var page := "home"
var _notice := ""                # 下一次顯示設定頁時要提示的訊息
var _map := {}

func _ready() -> void:
	Game.load_settings()
	_map = JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/l1n/map.json"))
	_book_unit = DevArgs.text("unit") if DevArgs.has("unit") else ""      # 開發用：--menu=unit --unit=代號 --part=部位
	_book_part = DevArgs.text("part") if DevArgs.has("part") else "all"
	get_viewport().size_changed.connect(show_page.bind(""))
	show_page(page)

func show_page(which: String) -> void:
	if which != "":
		page = which
	if page == "title" and which == "":
		return                         # 只是螢幕大小變了：開始畫面會自己重排
	for c in get_children():
		c.queue_free()
	var screen := get_viewport_rect().size
	position = Vector2.ZERO          # 上層不是版面節點，要自己把大小設成整個螢幕
	size = screen
	if page == "title":                # 開始畫面自己畫，不用下面的捲動版面
		if which != "":
			var title := TitleScreen.new()
			add_child(title)
			title.start.connect(show_page.bind("home"))
			title.book.connect(show_page.bind("book"))
		return
	theme = UiTheme.make(screen)
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.055, 0.05)
	var panel := Rect2(Vector2.ZERO, screen)
	if page == "home":                 # 主選單：後面是 3D 機庫，選單靠左、底色半透明
		add_child(HangarView.new())
		bg.color = Color(0.05, 0.045, 0.04, 0.72)
		panel.size = Vector2(screen.x * (1.0 if screen.y > screen.x else 0.4), screen.y * (0.5 if screen.y > screen.x else 1.0))
	add_child(bg)
	bg.position = panel.position
	bg.size = panel.size
	var margin := MarginContainer.new()
	var m := int(minf(screen.x, screen.y) / 18.0)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, m)
	add_child(margin)
	margin.position = panel.position
	margin.size = panel.size
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	match page:
		"home": _home(col)
		"sortie": _sortie(col)
		"settings": _settings(col)
		"book": _book(col)
		"debrief": _debrief(col)
		"loadout": _loadout(col)
		"talents": _talents(col)
		"cloud": _cloud(col)
		"fittings": _fittings(col)
		"stores": _stores(col)
		"unit": _unit(col)

func _title(col: VBoxContainer, text: String, sub := "") -> void:
	col.add_child(UiTheme.label(text, UiTheme.YELLOW, 2 * UiTheme.font_size(get_viewport_rect().size) / 12))
	if sub != "":
		col.add_child(UiTheme.label(sub, UiTheme.DIM))
	col.add_child(HSeparator.new())

func _back(col: VBoxContainer) -> void:
	col.add_child(UiTheme.button("返回基地", show_page.bind("home")))

func _home(col: VBoxContainer) -> void:
	_title(col, "往日餘暉", "ABENDROT　Godot 重建版　　%s　功勳 %d　補給券 %d" % [Progress.rank_name(), Progress.xp, Supply.available()])
	col.add_child(UiTheme.button("出擊作戰", show_page.bind("sortie")))
	col.add_child(UiTheme.button("整備改裝", show_page.bind("loadout")))
	col.add_child(UiTheme.button("天賦", show_page.bind("talents")))
	col.add_child(UiTheme.button("戰地百科", show_page.bind("book")))
	if CloudSave.available():
		col.add_child(UiTheme.button("雲端存檔", show_page.bind("cloud")))
	col.add_child(UiTheme.button("系統設定", show_page.bind("settings")))

func _sortie(col: VBoxContainer) -> void:
	var ms: Dictionary = (_map.get("ms", [{}]) as Array)[0]
	_title(col, str(_map.get("sn", "")), "%s　%s" % [str(_map.get("lv", "")), str(ms.get("n", ""))])
	# 橫拿時分左右兩欄：左邊作戰目標，右邊登陸地點與出擊鍵，出擊鍵不必捲動就看得到
	var screen := get_viewport_rect().size
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	if screen.x > screen.y:
		var row := HBoxContainer.new()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(left)
		row.add_child(right)
		col.add_child(row)
	else:
		col.add_child(right)
		col.add_child(left)
	left.add_child(UiTheme.label("作戰目標", UiTheme.YELLOW))
	var i := 1
	for o: Dictionary in ms.get("op", []):
		left.add_child(UiTheme.label("%d. %s" % [i, str(o.get("n", ""))]))
		i += 1
	var w := Game.loadout.weights()
	var blocked: bool = w.blocked
	var why := "出擊"
	for side in ["R", "L"]:
		if w.arms[side].no:
			why = "%s臂扛不動 %.1f 噸的武器，先到整備換重型臂" % ["右" if side == "R" else "左", float(w.arms[side].w)]
	if w.over:
		why = "超重 %.1f／%.1f 噸，先到整備減重" % [float(w.total), float(w.cap)]
	right.add_child(UiTheme.button(why, func(): sortie.emit(Game.drop_zone), not blocked))
	right.add_child(UiTheme.label("登陸地點（點地圖上的圈或下面的按鈕）", UiTheme.YELLOW))
	var dz: Array = _map.get("dz", [])
	var zmap := ZoneMap.new(str(_map.get("k", "l1n")), dz, Game.drop_zone)
	zmap.custom_minimum_size = Vector2(0, minf(screen.x, screen.y) * 0.5)
	zmap.picked.connect(func(k: int):
		Game.drop_zone = k
		show_page(""))
	right.add_child(zmap)
	for k in dz.size():
		right.add_child(UiTheme.button(("▶ " if k == Game.drop_zone else "　 ") + str(dz[k].n).get_slice("（", 0), func():
			Game.drop_zone = k
			show_page("")))
	right.add_child(UiTheme.button("返回基地", show_page.bind("home")))
	col.add_child(HSeparator.new())
	col.add_child(UiTheme.label("任務說明", UiTheme.YELLOW))
	col.add_child(UiTheme.label(str(ms.get("d", "")), UiTheme.DIM))

## 開或關的設定
func _switch(col: VBoxContainer, name: String, hint: String, key: String) -> void:
	_choice(col, name, hint, [[true, "開"], [false, "關"]], key)

func _choice(col: VBoxContainer, name: String, hint: String, options: Array, key: String) -> void:
	col.add_child(UiTheme.label(name, UiTheme.YELLOW))
	if hint != "":
		col.add_child(_wrap(hint))
	var row := HBoxContainer.new()
	for o: Array in options:
		var on: bool = str(Game.settings[key]) == str(o[0]) if o[0] is String or o[0] is bool else is_equal_approx(float(Game.settings[key]), float(o[0]))
		var b := UiTheme.button(("● " if on else "○ ") + str(o[1]), func():
			Game.settings[key] = o[0]
			Game.save_settings()
			Sound.i.apply_settings()
			if key == "brk":               # 點一下試聽
				Sound.i.tear(Vector3.INF)
			show_page(""))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	col.add_child(row)

func _settings(col: VBoxContainer) -> void:
	_title(col, "系統設定", "變更會立刻儲存，下次出擊生效")
	if _notice != "":
		col.add_child(UiTheme.label(_notice, UiTheme.YELLOW))
		_notice = ""
	if OldSave.available():
		col.add_child(UiTheme.button("匯入舊版進度（經驗、天賦、配備、設定）", func():
			_notice = OldSave.import_all()
			Sound.i.apply_settings()
			show_page("")))
	_choice(col, "像素大小", "畫面切成多大的像素。細＝格子小、比較清楚，也比較吃效能。", Game.PIXEL_SIZES, "px")
	_choice(col, "抖色（網點）", "用交錯的小點模擬漸層、煙霧和火光的淡出。弱＝點比較少；關＝改成平滑色階。", Game.DITHERS, "dith")
	_switch(col, "描邊", "機體和物件外圍的深色輪廓線。", "line")
	_switch(col, "原始 3D", "關掉描邊與顏色分階，看後製之前的 3D 畫面（測試用）。", "raw")
	_switch(col, "畫面震動", "中彈、爆炸、開砲時鏡頭晃動。", "shk")
	_switch(col, "音效", "", "snd")
	_choice(col, "音量", "音效與音樂一起放大或縮小。", Game.VOLUMES, "vol")
	_choice(col, "音樂音量", "標題、基地與戰場的背景音樂。實際大小還會乘上「音量」。", Game.MUSIC_LEVELS, "mus")
	_choice(col, "部位破壞音", "打掉敵機部位時的聲音，點一下可試聽。", Game.BREAK_SOUNDS, "brk")
	_switch(col, "自動鎖定", "開＝一定範圍內的敵人自動鎖定、目標被擊毀自動換下一個；隨時可按「解鎖」關掉，再按「鎖定」打開。關＝出擊時預設不鎖定，要自己按。", "lk")
	_choice(col, "按鍵配置", "戰場按鍵的擺法。三指：左臂鍵移到左上、小地圖下移；四指：再把右臂鍵移到右上；左撇子：左右對調。", HudLayout.LAYOUTS, "layout")
	col.add_child(_wrap("編輯自訂配置：進一個沒有敵人的戰場，拖曳每顆鍵與受損圖、調大小、隱藏不用的，存好後回到這裡。"))
	var edit_row := HBoxContainer.new()
	for slot in 3:
		var eb := UiTheme.button("編輯" + str(HudLayout.LAYOUTS[4 + slot][1]), func():
			Game.edit_slot = slot
			Game.edit_layout = true
			sortie.emit(Game.drop_zone))
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		edit_row.add_child(eb)
	col.add_child(edit_row)
	col.add_child(UiTheme.label("全螢幕", UiTheme.YELLOW))
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	col.add_child(UiTheme.button("離開全螢幕" if full else "進入全螢幕", func():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		show_page.call_deferred("")))
	col.add_child(HSeparator.new())
	col.add_child(UiTheme.button("還原預設", func():
		Game.settings = Game.DEFAULTS.duplicate(true)
		Sound.i.apply_settings()
		Game.save_settings()
		show_page("")))
	_back(col)

## 整備改裝：每個欄位一排選項，上方顯示總重、承載與算出來的數值；超重或手臂扛不動就不能出擊
func _loadout(col: VBoxContainer) -> void:
	var lo := Game.loadout
	var w := lo.weights()
	var d := lo.derive()
	_title(col, "整備改裝", "鐵鷺 二型")
	col.add_child(_preview(PlayerBuilder.build(lo.mod), 0.42))
	var warn := "超重，請減重" if w.over else ("手臂承重不足，無法出擊" if w.no_arm else "")
	col.add_child(UiTheme.label("總重 %.1f／承載 %.1f 噸　功重比 %.1f 匹／噸　速度 %d%%　車體耐久 %d%%" % [w.total, w.cap, w.power, roundi(float(d.speed) * 100.0), roundi(float(d.hull) * 100.0)], UiTheme.RED if w.blocked else UiTheme.TEXT))
	if warn != "":
		col.add_child(UiTheme.label(warn, UiTheme.RED))
	for side in ["R", "L"]:
		if w.arms[side].heavy:
			col.add_child(UiTheme.label("%s臂吃力：武器超過手臂承重，散布 ×1.6、裝填 ×1.15" % ("右" if side == "R" else "左"), UiTheme.YELLOW))
	_back(col)
	col.add_child(UiTheme.button("細部改裝與野戰套件", show_page.bind("fittings")))
	col.add_child(UiTheme.button("任務物資", show_page.bind("stores")))
	for g: Array in Loadout.GROUPS:
		var key: String = g[0]
		col.add_child(UiTheme.label(str(g[1]), UiTheme.YELLOW))
		if key == "back" and lo.mod.eng != "std":
			col.add_child(UiTheme.label("大型引擎佔掉背部，不能掛背部裝備", UiTheme.DIM))
			continue
		var row := HFlowContainer.new()
		for o: Array in g[2]:
			var on: bool = lo.mod[key] == o[0]
			var open: bool = Progress.unlocked(key, str(o[0]))
			row.add_child(UiTheme.button(("● " if on else "○ ") + str(o[1]) + ("" if open else "（需天賦）"), func():
				lo.mod[key] = o[0]
				lo.fix()
				lo.save()
				show_page(""), open))
		col.add_child(row)
	var room := lo.capacity("can")
	col.add_child(UiTheme.label("主砲配彈（一門短砲最多 %d 發；88 長砲管照比例換算成 %d 發）" % [room, lo.capacity("c88")], UiTheme.YELLOW))
	for k in ["ap", "he", "apds"]:
		var row := HBoxContainer.new()
		var name := UiTheme.label("%s　%d 發" % [str(Arsenal.SHELLS[k].name), int(lo.mod[k])])
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name)
		if not Progress.unlocked("shell", k):
			name.text += "（需天賦）"
		for step in [-5, -1, 1, 5]:
			row.add_child(UiTheme.button("%+d" % step, func():
				var total := int(lo.mod.ap) + int(lo.mod.he) + int(lo.mod.apds)
				lo.mod[k] = clampi(int(lo.mod[k]) + step, 0, int(lo.mod[k]) + room - total)
				lo.fix()
				lo.save()
				show_page(""), Progress.unlocked("shell", k)))
		col.add_child(row)
	_back(col)

## 模型檢視的方框。tall＝高度佔螢幕短邊的比例
func _preview(u: Unit, tall: float) -> ModelPreview:
	var screen := get_viewport_rect().size
	var box := ModelPreview.new()
	box.custom_minimum_size = Vector2(0, minf(screen.x, screen.y) * tall)
	box.ready.connect(func(): box.show_unit(u))
	return box

func _wrap(text: String, color := UiTheme.DIM) -> Label:
	var l := UiTheme.label(text, color)
	l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	return l

## 細部改裝（六個欄位）與各國野戰套件：沒買的按下去就是買（軍階與補給券要夠），買了就裝上
func _fittings(col: VBoxContainer) -> void:
	var lo := Game.loadout
	var w := lo.weights()
	_title(col, "細部改裝與野戰套件", "補給券 %d　%s　總重 %.1f／承載 %.1f 噸" % [Supply.available(), Progress.rank_name(), w.total, w.cap])
	if w.blocked:
		col.add_child(UiTheme.label("超重或手臂承重不足，無法出擊", UiTheme.RED))
	col.add_child(UiTheme.button("返回整備", show_page.bind("loadout")))
	for sk in Fittings.SLOTS:
		var slot := Fittings.slot(sk)
		col.add_child(HSeparator.new())
		col.add_child(UiTheme.label(str(slot.n), UiTheme.YELLOW))
		for o: Dictionary in slot.o:
			var id := str(o.id)
			var on: bool = lo.mod[sk] == id
			var why := Supply.blocked(sk, id)
			var can_buy := why.ends_with("補給券") and Supply.available() >= int(o.cost)
			var grade2 := int(Supply.grades.get(id, 1)) == 2
			var text := ("● " if on else "○ ") + str(o.n) + ("　二型" if grade2 else ("　一型" if id.begins_with("field_") else ""))
			if why != "":
				text += "（%s）" % why
			col.add_child(UiTheme.button(text, func():
				if why != "" and can_buy:
					Sound.i.tone(660, 990, 0.12, 0.06, "square")
				if why == "" or Supply.buy(sk, id):
					lo.mod[sk] = id
					lo.fix()
					lo.save()
				show_page(""), why == "" or can_buy))
			col.add_child(_wrap(str(o.d)))
			if on and id.begins_with("field_") and not grade2:
				col.add_child(UiTheme.button("改造為二型（%d 補給券）：第一項效果再強 25%%" % Supply.GRADE_COST, func():
					Supply.grade(id)
					show_page(""), Supply.can_grade(id)))
	col.add_child(HSeparator.new())
	col.add_child(UiTheme.label("野戰套件（%s可買；帶著它撤離夠多場，升級半價）" % str(Progress.RANKS[Fittings.kit_rank()][0]), UiTheme.YELLOW))
	col.add_child(UiTheme.button(("● " if lo.mod.kit == "none" else "○ ") + "不裝野戰套件", func():
		lo.mod.kit = "none"
		lo.save()
		show_page("")))
	for k: Dictionary in Fittings.data().kits:
		var id := str(k.id)
		var mark := Supply.kit_mark(id)
		var on: bool = lo.mod.kit == id
		var text := ("● " if on else "○ ") + str(k.n)
		var ok := true
		if mark > 0:
			text += "　%s型　出擊熟練 %d 場" % [["一", "二", "三"][mark - 1], int(Supply.sorties.get(id, 0))]
		else:
			text += "（%d 補給券）" % int(k.cost)
			ok = Progress.rank() >= Fittings.kit_rank() and Supply.available() >= int(k.cost)
		col.add_child(UiTheme.button(text, func():
			if mark > 0 or Supply.buy_kit(id):
				lo.mod.kit = id
				lo.fix()
				lo.save()
			show_page(""), ok))
		col.add_child(_wrap("%s　重 %s 噸" % [str(k.d[maxi(mark, 1) - 1]), str(k.w[maxi(mark, 1) - 1])]))
		var cost := Supply.upgrade_cost(id)
		if mark > 0 and cost >= 0:
			var need_rank := int(Fittings.data().mk_rank[mark + 1])
			col.add_child(UiTheme.button("升級到%s型（%d 補給券，%s可升）" % [["一", "二", "三"][mark], cost, str(Progress.RANKS[need_rank][0])], func():
				Supply.upgrade_kit(id)
				show_page(""), Progress.rank() >= need_rank and Supply.available() >= cost))
	col.add_child(UiTheme.button("返回整備", show_page.bind("loadout")))

## 任務物資：用補給券兌換放進庫存，每次出擊帶一件
func _stores(col: VBoxContainer) -> void:
	_title(col, "任務物資", "補給券 %d　每次出擊可帶一件。移動會中斷作業；撤離可帶回未使用的物資。" % Supply.available())
	col.add_child(UiTheme.button("返回整備", show_page.bind("loadout")))
	for key: String in Supply.STORES:
		var st: Dictionary = Supply.STORES[key]
		col.add_child(UiTheme.label("%s　庫存 %d" % [str(st.n), int(Supply.stock[key])], UiTheme.YELLOW))
		col.add_child(_wrap(str(st.d)))
		col.add_child(UiTheme.button("兌換一件（%d 補給券）" % int(st.cost), func():
			Supply.exchange(key)
			show_page(""), Supply.available() >= int(st.cost)))
	col.add_child(HSeparator.new())
	col.add_child(UiTheme.label("這次出擊攜帶", UiTheme.YELLOW))
	var row := HFlowContainer.new()
	for c: Array in Supply.CARRY:
		var on: bool = str(Supply.stock.selected) == c[0]
		row.add_child(UiTheme.button(("● " if on else "○ ") + str(c[1]), func():
			Supply.stock.selected = c[0]
			Supply.save()
			show_page(""), Supply.can_carry(str(c[0]))))
	col.add_child(row)
	col.add_child(UiTheme.button("返回整備", show_page.bind("loadout")))

## 天賦：四條路線各一塊，節點照層級由上往下排成格子（同一層並排），點一個節點在下面看說明，再按投入或退還。
## 點數上限看軍階，重置免費。
var _talent_pick := ""

func _talents(col: VBoxContainer) -> void:
	_title(col, "天賦", "%s　已用 %d／%d 點（升軍階可增加上限）" % [Progress.rank_name(), Progress.spent(), Progress.cap()])
	_back(col)
	var screen := get_viewport_rect().size
	var grid := GridContainer.new()
	grid.columns = 4 if screen.x > screen.y else 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for b: Dictionary in Progress.tree():
		var block := VBoxContainer.new()
		block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var spent := 0
		for n: Dictionary in b.nodes:
			if Progress.has(str(n.id)):
				spent += 1
		block.add_child(UiTheme.label("%s　%d／%d" % [str(b.n), spent, (b.nodes as Array).size()], UiTheme.YELLOW))
		var tiers := {}
		for n: Dictionary in b.nodes:
			if not tiers.has(int(n.tier)):
				tiers[int(n.tier)] = []
			(tiers[int(n.tier)] as Array).append(n)
		var keys := tiers.keys()
		keys.sort()
		for t in keys:
			var row := HBoxContainer.new()
			for n: Dictionary in tiers[t]:
				var id := str(n.id)
				var own := Progress.has(id)
				var mark := "✔" if own else ("○" if Progress.can_buy(id) else "・")
				var btn := UiTheme.button("%s %s%s" % [mark, str(n.n), "★" if int(n.get("core", 0)) == 1 else ""], func():
					_talent_pick = id
					show_page(""))
				btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				btn.clip_text = true
				if own:
					btn.add_theme_color_override("font_color", UiTheme.YELLOW)
				if id == _talent_pick:
					btn.add_theme_color_override("font_color", Color.WHITE)
				row.add_child(btn)
			block.add_child(row)
		grid.add_child(block)
	col.add_child(grid)
	col.add_child(HSeparator.new())
	var n := Progress.node(_talent_pick)
	if n.is_empty():
		col.add_child(UiTheme.label("✔ 已投入　○ 可以投入　・ 還不能投入　★ 核心天賦。點一個節點看說明。", UiTheme.DIM))
	else:
		var id := str(n.id)
		var own := Progress.has(id)
		col.add_child(UiTheme.label("%s（%d 點）%s" % [str(n.n), int(n.c), "　核心天賦" if int(n.get("core", 0)) == 1 else ""], UiTheme.YELLOW))
		col.add_child(_wrap(str(n.d), UiTheme.TEXT))
		var need := []
		for r in n.r:
			need.append(str(Progress.node(str(r)).get("n", r)))
		if not need.is_empty():
			col.add_child(UiTheme.label("前置：" + ("擇一 " if int(n.get("any", 0)) == 1 else "") + "、".join(need), UiTheme.DIM))
		if str(n.ex) != "":
			col.add_child(UiTheme.label("二選一：和「%s」只能選一個" % str(Progress.node(str(n.ex)).get("n", n.ex)), UiTheme.DIM))
		if own:
			col.add_child(UiTheme.button("退還（靠它當前置的也會一起退）", func():
				Progress.refund(id)
				Game.loadout.fix()
				Game.loadout.save()
				show_page("")))
		else:
			col.add_child(UiTheme.button("投入 %d 點" % int(n.c), func():
				Progress.buy(id)
				Sound.i.tone(660, 990, 0.12, 0.06, "square")
				show_page(""), Progress.can_buy(id)))
	col.add_child(UiTheme.button("重置全部天賦（免費）", func():
		Progress.reset()
		Game.loadout.fix()
		Game.loadout.save()
		show_page("")))
	_back(col)

## 雲端存檔：登入、上傳、下載。狀態每半秒向瀏覽器問一次，有變化才重排
var _cloud_seen := ""
var _cloud_tick := 0.0

func _process(dt: float) -> void:
	if page != "cloud":
		return
	_cloud_tick -= dt
	if _cloud_tick > 0.0:
		return
	_cloud_tick = 0.5
	var st := CloudSave.state()
	var sig := JSON.stringify(st)
	if sig == _cloud_seen:
		return
	_cloud_seen = sig
	if not st.get("busy", false) and CloudSave.apply_downloaded():
		_notice = "已套用雲端的進度：%s　經驗 %d　天賦 %d 個" % [Progress.rank_name(), Progress.xp, Progress.talents.size()]
	show_page("")

func _cloud(col: VBoxContainer) -> void:
	var st := CloudSave.state()
	var busy: bool = st.get("busy", false)
	var user: Variant = st.get("user")
	_title(col, "雲端存檔", "新版的進度（經驗、天賦、配備）會放進你的雲端存檔，和舊版的進度並存")
	if not st.get("ready", false):
		col.add_child(UiTheme.label("正在確認登入狀態…", UiTheme.DIM))
	elif user == null:
		col.add_child(UiTheme.label("尚未登入", UiTheme.DIM))
		col.add_child(UiTheme.button("用 Google 帳號登入", func(): CloudSave.call_js("google"), not busy))
		col.add_child(UiTheme.button("用幽靈帳號（不必註冊；換裝置就找不回來）", func(): CloudSave.call_js("ghost"), not busy))
	else:
		col.add_child(UiTheme.label("已登入：" + str(st.get("name", ""))))
		col.add_child(UiTheme.button("上傳這台裝置的進度到雲端", func(): CloudSave.upload(), not busy))
		col.add_child(UiTheme.button("下載雲端的進度到這台裝置", func(): CloudSave.call_js("download"), not busy))
		col.add_child(UiTheme.button("登出", func(): CloudSave.call_js("logout"), not busy))
	if str(st.get("msg", "")) != "":
		col.add_child(UiTheme.label(str(st.msg), UiTheme.YELLOW))
	if _notice != "":
		col.add_child(UiTheme.label(_notice, UiTheme.YELLOW))
		_notice = ""
	col.add_child(UiTheme.label("目前這台裝置：%s　經驗 %d　天賦 %d 個" % [Progress.rank_name(), Progress.xp, Progress.talents.size()], UiTheme.DIM))
	_back(col)

## 百科（基本版）：列出每種單位的名稱與各部位的耐久、裝甲。資料直接從單位檔讀
## 戰地百科（資料在 assets/data/book.json，由 tools/bake_book.mjs 從舊版轉出）：
## 清單頁用陣營、世代、類型篩選；點一個單位進詳情頁，上面是可以轉的模型，下面是各部位的說明，點部位只顯示那個部位。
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

func _filter_row(col: VBoxContainer, label: String, options: Array, now: Variant, pick: Callable) -> void:
	var row := HFlowContainer.new()
	var name := UiTheme.label(label, UiTheme.DIM)
	name.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(name)
	for o: Array in options:
		row.add_child(UiTheme.button(("● " if str(o[0]) == str(now) else "") + str(o[1]), func():
			pick.call(o[0])
			show_page("")))
	col.add_child(row)

func _book(col: VBoxContainer) -> void:
	var data := _book_load()
	_title(col, "戰地百科", "友軍與敵軍的機體說明")
	_back(col)
	_filter_row(col, "陣營", [["f", "友軍"], ["x", "敵軍"]], _book_side, func(v): _book_side = v)
	if _book_side == "x":
		_filter_row(col, "世代", [[0, "全部"], [1, "一代"], [2, "二代"], [3, "三代"], [4, "四代"]], _book_gen, func(v): _book_gen = int(v))
		_filter_row(col, "類型", data.types, _book_type, func(v): _book_type = str(v))
	var grid := HFlowContainer.new()
	for e: Dictionary in data.list:
		if e.side != _book_side or (_book_side == "x" and ((_book_gen != 0 and int(e.gen) != _book_gen) or (_book_type != "" and str(e.typ) != _book_type))):
			continue
		grid.add_child(UiTheme.button(str(e.short), func():
			_book_unit = str(e.k)
			_book_part = "all"
			show_page("unit")))
	if grid.get_child_count() == 0:
		col.add_child(UiTheme.label("沒有符合的單位", UiTheme.DIM))
	col.add_child(grid)
	_back(col)

func _unit(col: VBoxContainer) -> void:
	var entry := {}
	for e: Dictionary in _book_load().list:
		if e.k == _book_unit:
			entry = e
	if entry.is_empty():
		show_page("book")
		return
	var part := []
	for p: Array in entry.parts:
		if p[0] == _book_part:
			part = p
	if part.is_empty():
		part = entry.parts[0]
	_title(col, "%s　%s" % [str(entry.full), str(part[1])])
	col.add_child(UiTheme.button("回到清單", show_page.bind("book")))
	var u: Unit = PlayerBuilder.build(Game.loadout.mod) if entry.file == "player" else UnitCatalog.make(str(entry.file))
	var box := _preview(u, 0.5)
	box.ready.connect(func(): box.isolate(str(part[0])), CONNECT_DEFERRED)
	col.add_child(box)
	var row := HFlowContainer.new()
	for p: Array in entry.parts:
		row.add_child(UiTheme.button(("● " if p[0] == part[0] else "") + str(p[1]), func():
			_book_part = str(p[0])
			show_page("")))
	col.add_child(row)
	var head := ""
	if part[0] == "all" and int(entry.gen) > 0:
		head = "【%s・%s】" % [str(_book_load().gens[int(entry.gen)]), str(entry.role)]
	col.add_child(_wrap(head + str(part[2]), UiTheme.TEXT))
	if part[0] != "all":
		var data: Dictionary = u.data.get("parts", {})
		if data.has(part[0]):
			var d: Dictionary = data[part[0]]
			col.add_child(UiTheme.label("耐久 %d　裝甲 %d" % [int(d.get("max", d.get("hp", 0))), int(d.get("ar", 0))], UiTheme.DIM))
	col.add_child(UiTheme.button("回到清單", show_page.bind("book")))

func _debrief(col: VBoxContainer) -> void:
	var r := Game.result
	var won: bool = r.get("won", false)
	_title(col, "作戰勝利" if won else "作戰失敗", "任務：%s　%s" % [str(r.get("mission", "")), str(r.get("reason", ""))])
	for o: Dictionary in r.get("objectives", []):
		col.add_child(UiTheme.label(("✔ " if o.done else "✘ ") + str(o.n), UiTheme.TEXT if o.done else UiTheme.DIM))
	col.add_child(HSeparator.new())
	col.add_child(UiTheme.label("擊毀 %d　作戰時間 %d 分 %02d 秒" % [int(r.get("kills", 0)), int(r.get("time", 0)) / 60, int(r.get("time", 0)) % 60]))
	col.add_child(UiTheme.label("獲得功勳 %d　軍階 %s%s" % [int(r.get("xp", 0)), str(r.get("rank", Progress.rank_name())), "（晉升）" if r.get("promoted", false) else ""], UiTheme.YELLOW))
	var tp: Dictionary = r.get("vouchers", {})
	col.add_child(UiTheme.label("補給券 +%d（作戰目標 %d、擊毀 %d、任務獎勵 %d）　目前可用 %d" % [int(tp.get("goal", 0)) + int(tp.get("kill", 0)) + int(tp.get("mission", 0)), int(tp.get("goal", 0)), int(tp.get("kill", 0)), int(tp.get("mission", 0)), Supply.available()], UiTheme.YELLOW))
	if not won:
		col.add_child(UiTheme.label("沒完成任務：已經拿到的擊毀與目標補給券保留，拿不到任務獎勵。", UiTheme.DIM))
	_back(col)
