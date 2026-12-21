class_name Menu
extends Control
## 基地的各個選單畫面：主選單、出擊（任務與登陸點）、系統設定、戰地百科、任務結算。
## 用 Godot 的版面節點排，螢幕大小改變時整個重排，內容太長可以拖曳捲動。
## 還沒搬：細部改裝與各國套件、補給券與商店、連線合作、基地的 3D 機庫背景、百科的模型檢視與說明文字。

signal sortie(drop_zone: int)

var page := "home"
var _notice := ""                # 下一次顯示設定頁時要提示的訊息
var _map := {}

func _ready() -> void:
	Game.load_settings()
	_map = JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/l1n/map.json"))
	get_viewport().size_changed.connect(show_page.bind(""))
	show_page(page)

func show_page(which: String) -> void:
	if which != "":
		page = which
	for c in get_children():
		c.queue_free()
	var screen := get_viewport_rect().size
	position = Vector2.ZERO          # 上層不是版面節點，要自己把大小設成整個螢幕
	size = screen
	theme = UiTheme.make(screen)
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.055, 0.05)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := int(minf(screen.x, screen.y) / 18.0)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, m)
	add_child(margin)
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

func _title(col: VBoxContainer, text: String, sub := "") -> void:
	col.add_child(UiTheme.label(text, UiTheme.YELLOW, 2 * UiTheme.font_size(get_viewport_rect().size) / 12))
	if sub != "":
		col.add_child(UiTheme.label(sub, UiTheme.DIM))
	col.add_child(HSeparator.new())

func _back(col: VBoxContainer) -> void:
	col.add_child(UiTheme.button("返回基地", show_page.bind("home")))

func _home(col: VBoxContainer) -> void:
	_title(col, "往日餘暉", "ABENDROT　Godot 重建版　　%s　經驗 %d" % [Progress.rank_name(), Progress.xp])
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
	right.add_child(UiTheme.label("登陸地點", UiTheme.YELLOW))
	var dz: Array = _map.get("dz", [])
	for k in dz.size():
		right.add_child(UiTheme.button(("▶ " if k == Game.drop_zone else "　 ") + str(dz[k].n), func():
			Game.drop_zone = k
			show_page("")))
	var blocked: bool = Game.loadout.weights().blocked
	right.add_child(UiTheme.button("超重或手臂扛不動，請先整備" if blocked else "出擊", func(): sortie.emit(Game.drop_zone), not blocked))
	right.add_child(UiTheme.button("返回基地", show_page.bind("home")))
	col.add_child(HSeparator.new())
	col.add_child(UiTheme.label("任務說明", UiTheme.YELLOW))
	col.add_child(UiTheme.label(str(ms.get("d", "")), UiTheme.DIM))

func _choice(col: VBoxContainer, name: String, hint: String, options: Array, key: String) -> void:
	col.add_child(UiTheme.label(name, UiTheme.YELLOW))
	col.add_child(UiTheme.label(hint, UiTheme.DIM))
	var row := HBoxContainer.new()
	for o: Array in options:
		var on: bool = is_equal_approx(float(Game.settings[key]), float(o[0]))
		var b := UiTheme.button(("● " if on else "○ ") + str(o[1]), func():
			Game.settings[key] = o[0]
			Game.save_settings()
			Sound.i.apply_settings()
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
	col.add_child(UiTheme.label("描邊", UiTheme.YELLOW))
	var row := HBoxContainer.new()
	for o in [[true, "開"], [false, "關"]]:
		var b := UiTheme.button(("● " if Game.settings.line == o[0] else "○ ") + str(o[1]), func():
			Game.settings.line = o[0]
			Game.save_settings()
			show_page(""))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	col.add_child(row)
	_choice(col, "音量", "全部聲音的大小。", Game.VOLUMES, "vol")
	_choice(col, "音樂", "背景音樂的大小。", Game.MUSIC_LEVELS, "mus")
	col.add_child(UiTheme.label("音效", UiTheme.YELLOW))
	var row2 := HBoxContainer.new()
	for o in [[true, "開"], [false, "關"]]:
		var b2 := UiTheme.button(("● " if Game.settings.snd == o[0] else "○ ") + str(o[1]), func():
			Game.settings.snd = o[0]
			Game.save_settings()
			Sound.i.apply_settings()
			show_page(""))
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row2.add_child(b2)
	col.add_child(row2)
	col.add_child(HSeparator.new())
	col.add_child(UiTheme.button("還原預設", func():
		Game.settings = {"px": 320, "dith": 0.0, "line": true, "vol": 1.0, "mus": 1.0, "snd": true}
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
	var warn := "超重，請減重" if w.over else ("手臂承重不足，無法出擊" if w.no_arm else "")
	col.add_child(UiTheme.label("總重 %.1f／承載 %.1f 噸　功重比 %.1f 匹／噸　速度 %d%%　車體耐久 %d%%" % [w.total, w.cap, w.power, roundi(float(d.speed) * 100.0), roundi(float(d.hull) * 100.0)], UiTheme.RED if w.blocked else UiTheme.TEXT))
	if warn != "":
		col.add_child(UiTheme.label(warn, UiTheme.RED))
	for side in ["R", "L"]:
		if w.arms[side].heavy:
			col.add_child(UiTheme.label("%s臂吃力：武器超過手臂承重，散布 ×1.6、裝填 ×1.15" % ("右" if side == "R" else "左"), UiTheme.YELLOW))
	_back(col)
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
	col.add_child(UiTheme.label("主砲配彈（合計最多 60 發）", UiTheme.YELLOW))
	for k in ["ap", "he", "apds"]:
		var row := HBoxContainer.new()
		var name := UiTheme.label("%s　%d 發" % [str(Arsenal.SHELLS[k].name), int(lo.mod[k])])
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name)
		if not Progress.unlocked("shell", k):
			name.text += "（需天賦）"
		for step in [-10, 10]:
			row.add_child(UiTheme.button("%+d" % step, func():
				var total := int(lo.mod.ap) + int(lo.mod.he) + int(lo.mod.apds)
				var v := clampi(int(lo.mod[k]) + step, 0, 60)
				if step > 0:
					v = mini(v, int(lo.mod[k]) + 60 - total)
				lo.mod[k] = v
				lo.fix()
				lo.save()
				show_page(""), Progress.unlocked("shell", k)))
		col.add_child(row)
	_back(col)

## 天賦：四條路線，每個節點顯示花費與說明；點數上限看軍階，重置免費
func _talents(col: VBoxContainer) -> void:
	_title(col, "天賦", "%s　已用 %d／%d 點（升軍階可增加上限）" % [Progress.rank_name(), Progress.spent(), Progress.cap()])
	_back(col)
	col.add_child(UiTheme.button("重置全部天賦（免費）", func():
		Progress.reset()
		Game.loadout.fix()
		Game.loadout.save()
		show_page("")))
	for b: Dictionary in Progress.tree():
		col.add_child(HSeparator.new())
		col.add_child(UiTheme.label("%s　%s" % [str(b.n), str(b.d)], UiTheme.YELLOW))
		for n: Dictionary in b.nodes:
			var id := str(n.id)
			var own := Progress.has(id)
			var can := Progress.can_buy(id)
			var need := []
			for r in n.r:
				need.append(str(Progress.node(str(r)).get("n", r)))
			var text := "%s %s（%d 點）　%s" % ["✔" if own else "○", str(n.n), int(n.c), str(n.d)]
			if not own and not need.is_empty():
				text += "　前置：" + "、".join(need)
			var btn := UiTheme.button(text, func():
				Progress.buy(id)
				show_page(""), can)
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
			if own:
				btn.add_theme_color_override("font_disabled_color", UiTheme.YELLOW)
			col.add_child(btn)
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
func _book(col: VBoxContainer) -> void:
	_title(col, "戰地百科", "單位與部位資料（說明文字與模型檢視尚未搬到新版）")
	_back(col)
	for e: Dictionary in UnitCatalog.all():
		var u: Unit = UnitCatalog.make(int(e.id))
		var parts := []
		for k: String in u.data.get("parts", {}):
			var p: Dictionary = u.data.parts[k]
			parts.append("%s %d／%d" % [str(p.get("label", k)), int(p.get("max", p.get("hp", 0))), int(p.get("ar", 0))])
		col.add_child(UiTheme.label(str(u.data.get("name", e.name)), UiTheme.YELLOW))
		col.add_child(UiTheme.label("部位（耐久／裝甲）：" + "、".join(parts), UiTheme.DIM))
		u.free()
	_back(col)

func _debrief(col: VBoxContainer) -> void:
	var r := Game.result
	var won: bool = r.get("won", false)
	_title(col, "作戰勝利" if won else "作戰失敗", str(r.get("reason", "")))
	for o: Dictionary in r.get("objectives", []):
		col.add_child(UiTheme.label(("✔ " if o.done else "✘ ") + str(o.n), UiTheme.TEXT if o.done else UiTheme.DIM))
	col.add_child(HSeparator.new())
	col.add_child(UiTheme.label("擊毀 %d　作戰時間 %d 分 %02d 秒" % [int(r.get("kills", 0)), int(r.get("time", 0)) / 60, int(r.get("time", 0)) % 60]))
	col.add_child(UiTheme.label("獲得經驗 %d　軍階 %s%s" % [int(r.get("xp", 0)), str(r.get("rank", Progress.rank_name())), "（晉升）" if r.get("promoted", false) else ""], UiTheme.YELLOW))
	_back(col)
