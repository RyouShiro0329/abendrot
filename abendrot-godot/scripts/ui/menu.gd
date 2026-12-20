class_name Menu
extends Control
## 基地的各個選單畫面：主選單、出擊（任務與登陸點）、系統設定、戰地百科、任務結算。
## 用 Godot 的版面節點排，螢幕大小改變時整個重排，內容太長可以拖曳捲動。
## 還沒搬：整備改裝、天賦、連線合作、基地的 3D 機庫背景、百科的模型檢視與說明文字。

signal sortie(drop_zone: int)

var page := "home"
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

func _title(col: VBoxContainer, text: String, sub := "") -> void:
	col.add_child(UiTheme.label(text, UiTheme.YELLOW, 2 * UiTheme.font_size(get_viewport_rect().size) / 12))
	if sub != "":
		col.add_child(UiTheme.label(sub, UiTheme.DIM))
	col.add_child(HSeparator.new())

func _back(col: VBoxContainer) -> void:
	col.add_child(UiTheme.button("返回基地", show_page.bind("home")))

func _home(col: VBoxContainer) -> void:
	_title(col, "往日餘暉", "ABENDROT　Godot 重建版")
	col.add_child(UiTheme.button("出擊作戰", show_page.bind("sortie")))
	col.add_child(UiTheme.button("整備改裝（尚未搬到新版）", func(): pass, false))
	col.add_child(UiTheme.button("天賦（尚未搬到新版）", func(): pass, false))
	col.add_child(UiTheme.button("戰地百科", show_page.bind("book")))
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
	right.add_child(UiTheme.button("出擊", func(): sortie.emit(Game.drop_zone)))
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
			show_page(""))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	col.add_child(row)

func _settings(col: VBoxContainer) -> void:
	_title(col, "系統設定", "變更會立刻儲存，下次出擊生效")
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
	col.add_child(HSeparator.new())
	col.add_child(UiTheme.button("還原預設", func():
		Game.settings = {"px": 320, "dith": 0.0, "line": true}
		Game.save_settings()
		show_page("")))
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
	_back(col)
