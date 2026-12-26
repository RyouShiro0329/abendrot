class_name LoadoutPage
extends RefCounted
## 整備頁（選單的 loadout）：左邊分類清單，中間機庫裡的座機，下方中間數值列，右邊是這一類的選項、說明與按鍵。
## 點選項只是看：右邊換成它的說明，模型先裝上看樣子，數值列寫出換上後會變多少；按「購買」才扣補給券、按「裝上」才換（規則在 loadout_shop.gd）。
## m＝借排版小工具的選單頁（CssPage）。外框（機名、分頁、完成鍵）在 menu.gd 的 _mod_frame，和天賦頁共用。

const NOTE := Color8(188, 183, 169)
const NAME := Color8(222, 216, 202)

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

## 左邊分類清單（照舊版順序）：主要配備、主砲配彈、細部改裝六欄、野戰套件、任務物資
static func categories() -> Array:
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

func build() -> void:
	var cats := categories()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	var cw := m.X(0.12)
	for c: Array in cats:
		var key: String = c[0]
		var b := UiTheme.item(str(c[1]), func():
			pick(key)
			m.show_page(""), key == cat, roundi(m.P(12.6)), m.P(1.13))
		b.custom_minimum_size = Vector2(cw, m.P(36))
		b.clip_text = true
		var st := b.get_theme_stylebox("normal").duplicate() if key == cat else StyleBoxEmpty.new()
		st.content_margin_left = m.P(8)
		for s in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			b.add_theme_stylebox_override(s, st)
		grid.add_child(b)
		if key == cat:          # 選中的分類左邊一條金線
			var bar := ColorRect.new()
			bar.color = Color8(198, 162, 99)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			m._put(bar, 0, 0, maxf(2.0, m.P(1.5)), m.P(36), b)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = roundi(m.P(6))
	m._put(sc, m.P(24), m.P(126), cw * 2.0 + m.P(4), m._s.y - m.P(134))
	sc.add_child(grid)
	_stats()
	for c: Array in cats:
		if c[0] == cat:
			m._right_head(c[1])
	if cat == "ammo":
		_ammo(m._scroll(m.X(0.72), m.P(64), m.X(0.24), m._s.y - m.P(130), 0.0))
	else:
		_options()

# ───────────── 右欄：選項、說明、按鍵 ─────────────

func _options() -> void:
	var list := LoadoutShop.items(cat)
	var id := _id()
	var now: LoadoutShop.Item = null
	for it in list:
		if it.id == id:
			now = it
	if now == null:
		now = list[0]
	var x := m.X(0.72)
	var w := m.X(0.24)
	var top := m.P(62)
	var bottom := m._s.y - m.P(64)
	# 由下往上排：動作鍵固定在最下面，不會被說明擠掉
	bottom -= m.P(28)
	var act := _action(now)
	act.name = "Action"
	m._put(act, x, bottom, w, m.P(27))
	if now.more != "":
		bottom -= m.P(30)
		var more := m._box_button(now.more, func():
			if LoadoutShop.upgrade(cat, now.id):
				_paid()
			m.show_page(""), false, now.more_ok, 10.5)
		more.name = "More"
		m._put(more, x, bottom, w, m.P(27))
	bottom -= m.P(5)
	# 說明至少留 96（約六行），清單放不下的用捲的
	var row := m.P(27)
	var room := bottom - top
	var h := minf(row * list.size(), maxf(row * 3.0, room - m.P(96)))
	var col := m._scroll(x, top, w, h, 0.0)
	col.name = "Options"
	for it in list:
		col.add_child(_row(it, it == now, w, row))
	var line := ColorRect.new()
	line.color = Color8(84, 74, 56)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m._put(line, x, top + h + m.P(3), w, 1)
	var det := m._scroll(x, top + h + m.P(7), w, bottom - top - h - m.P(7), 2.0)
	det.add_child(m._para(now.name, 12.6, UiTheme.SEL_TEXT))
	det.add_child(m._para(now.text, 11.4, NOTE))
	if now.state == "lock":
		det.add_child(m._para(now.why, 11.4, UiTheme.RED))
	if list.size() * row > h:             # 清單比較長：讓正在看的那一列留在看得到的地方
		_show_row.call_deferred(col.get_parent(), list.find(now) * row, row)

func _show_row(sc: ScrollContainer, y: float, h: float) -> void:
	if is_instance_valid(sc) and (y < sc.scroll_vertical or y + h > sc.scroll_vertical + sc.size.y):
		sc.scroll_vertical = roundi(y + h - sc.size.y) if y + h > sc.scroll_vertical + sc.size.y else roundi(y)

## 一個選項：名稱在左，右邊短標寫狀態（裝備中、幾張補給券、要什麼軍階）。正在看的整列亮起來
func _row(it: LoadoutShop.Item, seen: bool, w: float, h: float) -> Button:
	var b := UiTheme.item("", func():
		view(it.id)
		m.show_page(""), seen)
	b.custom_minimum_size = Vector2(0, h)
	b.clip_text = true
	var on := it.state == "on"
	var ico := Panel.new()
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ico.add_theme_stylebox_override("panel", UiTheme.box(Color8(198, 162, 99) if on else Color8(42, 36, 24), Color8(198, 162, 99) if it.state != "lock" else Color8(110, 94, 62)))
	m._put(ico, m.P(8), h / 2.0 - m.P(4.5), m.P(9), m.P(9), b)
	var tw := m._tw(it.tag, 9.6) + m.P(4) if it.tag != "" else 0.0
	var l := RollLabel.new(it.name, UiTheme.spaced(m.P(0.8)), roundi(m.P(11.16)), UiTheme.YELLOW if seen or on else (NAME if it.state != "lock" else Color8(160, 154, 140)))
	m._put(l, m.P(24), 0, w - m.P(28) - tw, h, b)
	if it.tag != "":
		var t := m._txt(it.tag, 9.6, UiTheme.YELLOW if on else (Color8(222, 190, 120) if it.state == "buy" else Color8(150, 144, 130)))
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		t.clip_text = true                    # 還沒放進畫面的標籤會用預設字級量最小寬度，小畫面會被撐寬、字擠出框外
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m._put(t, w - tw - m.P(2), 0, tw, h, b)
	return b

## 最下面那顆鍵：購買、裝上，或寫出現在為什麼不能按
func _action(it: LoadoutShop.Item) -> Button:
	match it.state:
		"buy":
			var word := "兌換一件" if cat == "store" else "購買"
			return m._box_button("%s（%d 張補給券）" % [word, it.cost] if it.why == "" else "要 %d 張補給券，%s" % [it.cost, it.why], func():
				if LoadoutShop.buy(cat, it.id):
					_paid()
				view(it.id)
				m.show_page(""), true, it.why == "", 12.0)
		"own":
			return m._box_button("卸下" if it.id == "none" and Fittings.option(cat, "none").get("n", "不裝") == "不裝" else it.verb, func():
				LoadoutShop.equip(cat, it.id)
				view(it.id)
				m.show_page(""), true, true, 12.0)
		"lock":
			return m._box_button("還不能用", Callable(), false, false, 12.0)
	return m._box_button("攜帶中" if cat == "store" and it.id != "" else ("裝備中" if cat != "store" else "不攜帶"), Callable(), false, false, 12.0)

func _paid() -> void:
	if Sound.i:
		Sound.i.tone(660, 990, 0.12, 0.06, "square")

# ───────────── 下方中間的數值列 ─────────────

## 載重、功重比、速度、車體耐久、補給券。正在看還沒裝上的選項時，寫「現在→換上後」
func _stats() -> void:
	var a := Game.loadout
	var b := LoadoutShop.trial(cat, _id())
	var wa := a.weights()
	var wb := b.weights()
	var x0 := m.X(0.26)
	var ww := m.X(0.46)
	m._hgrad([[0.0, Color8(9, 8, 6, 0)], [0.13, Color8(9, 8, 6, 199)], [0.87, Color8(9, 8, 6, 199)], [1.0, Color8(9, 8, 6, 0)]], x0, m._s.y - m.P(58), ww, m.P(47))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", roundi(m.P(18 if ww > m.P(345) else 10)))      # 16:9 的螢幕比較窄
	var both := func(form: String, from: float, to: float) -> String: return form % to if form % from == form % to else "%s→%s" % [form % from, form % to]
	var worse := Color8(226, 160, 120)
	var better := Color8(170, 206, 140)
	var tint := func(from: float, to: float, less_is_good := false) -> Color:
		return Color8(255, 245, 221) if absf(from - to) < 0.005 else (better if (to < from) == less_is_good else worse)
	var weight: String = both.call("%.1f", wa.total, wb.total) + "／%s 噸" % both.call("%.0f", wa.cap, wb.cap)
	var sa: float = a.derive().speed * 100.0
	var sb: float = b.derive().speed * 100.0
	var ha: float = a.derive().hull * 100.0
	var hb: float = b.derive().hull * 100.0
	for it: Array in [["載重", weight, UiTheme.RED if wb.over else tint.call(wa.total, wb.total, true)], ["功重比", both.call("%.1f", wa.power, wb.power) + (" 匹/噸" if a.mod == b.mod else ""), tint.call(wa.power, wb.power)],
			["速度", both.call("%.0f", sa, sb) + "%", tint.call(sa, sb)], ["車體耐久", both.call("%.0f", ha, hb) + "%", tint.call(ha, hb)], ["補給券", str(Supply.available()), Color8(255, 245, 221)]]:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		for i in 2:
			var l := m._txt(str(it[i]), 10.08 if i == 0 else 11.16, Color8(207, 187, 148) if i == 0 else it[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
		row.add_child(v)
	m._put(row, x0, m._s.y - m.P(52), ww, m.P(36))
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
		var l := m._txt(head + warn, 10.5, UiTheme.RED if wb.blocked else UiTheme.YELLOW)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		m._put(l, x0, m._s.y - m.P(74), ww, m.P(16))

# ───────────── 主砲配彈（不用錢，直接加減） ─────────────

func _ammo(col: VBoxContainer) -> void:
	var lo := Game.loadout
	var room := lo.capacity("can")
	col.add_child(m._para("一門短砲最多 %d 發；88 長砲管照比例換算成 %d 發。載滿時加別種彈，會自動換掉穿甲彈。戰場上按「彈種」切換。" % [room, lo.capacity("c88")], 11.0, NOTE))
	for k in ["ap", "he", "apds"]:
		var open := Progress.unlocked("shell", k)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", roundi(m.P(3)))
		var name := m._txt("%s　%s" % [str(Arsenal.SHELLS[k].name), "%d 發" % int(lo.mod[k]) if open else "未解鎖"], 11.16, NAME if open else UiTheme.OFF_TEXT)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.custom_minimum_size = Vector2(0, m.P(29))
		name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(name)
		for step: int in [-5, -1, 1, 5]:
			var b := m._box_button("%+d" % step, func():
				lo.shift_shell(k, step)
				lo.save()
				m.show_page(""), false, open, 10.5)
			b.custom_minimum_size = Vector2(m.P(26) if m.X(0.24) > m.P(225) else m.P(20.5), m.P(26))      # 16:9 的螢幕這一欄比較窄
			row.add_child(b)
		col.add_child(row)
		col.add_child(m._para(LoadoutShop._mod_text("ammo", k), 10.5, Color8(168, 160, 144)))
