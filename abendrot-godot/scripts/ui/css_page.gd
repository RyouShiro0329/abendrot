class_name CssPage
extends Control
## 照舊版網頁版比例排版的整頁介面共用的底：選單（ui/menu.gd）與戰場裡的設定（ui/battle_settings.gd）都從這裡長出來。
## 提供排版小工具（P 換算 CSS 像素、放節點、寫字、面板、捲動欄、按鍵），以及清單捲動要處理的兩件事（拖曳捲得動、拖完不誤按）。
## 尺寸都用舊版 800×360 畫面上的 CSS 像素，以畫面高換算（UiTheme.px）。

var _s := Vector2.ONE            # 畫面大小
var _ui: Control                 # 整頁的介面層，換頁或重排時整個重建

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

## 重排現在這一頁（清單停在原處）、離開設定、去編輯按鍵配置、換頁：由各頁自己實作，設定頁（settings_page.gd）會叫
func reload() -> void:
	pass

func close_settings() -> void:
	pass

func edit_layout(_slot: int) -> void:
	pass

func show_page(_which: String) -> void:
	pass

## 記下各個清單現在捲到哪裡，重排之後交給 _restore_scroll
func _scroll_state() -> Array:
	var keep := []
	if _ui:
		for sc: ScrollContainer in _ui.find_children("*", "ScrollContainer", true, false):
			keep.append(sc.scroll_vertical)
	return keep

var _scan := 0.0

func _process(dt: float) -> void:
	_scan -= dt
	if _scan <= 0.0:                  # 清單內容局部重排後，新出現的按鍵也要能讓清單捲動
		_scan = 0.3
		_let_lists_scroll()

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

## 清單裡的小標題：圖示、金色字、下面一條細線
func _section(col: Container, icon: String, text: String, size := 12.0) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(P(5)))
	if icon != "":
		row.add_child(Icons.node(icon, P(size * 1.15), Color8(221, 191, 131)))
	row.add_child(_txt(text, size, Color8(221, 191, 131), 0.0, true))
	col.add_child(row)
	var u := ColorRect.new()
	u.color = Color8(87, 80, 63)
	u.custom_minimum_size = Vector2(0, 1)
	col.add_child(u)

func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, P(h))
	return c
