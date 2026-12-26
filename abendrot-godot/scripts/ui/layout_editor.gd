class_name LayoutEditor
extends Control
## 自訂按鍵配置的編輯模式：從選單的系統設定進來是沒有敵人的戰場；戰鬥中從「設定」進來就在當下的戰場上改，遊戲暫停。拖曳按鍵與兩個受損圖來搬動；選一項之後可以調外觀大小、觸控範圍、不透明度，或隱藏。
## 可以從現成配置（三指、四指、左撇子…）開始改；每一步都能復原、重做；觸控範圍疊在一起會用紅框標出來。
## 「儲存並套用」把結果存成自訂配置（有三組，系統設定選要編輯哪一組）。編輯時戰場的按鍵不作用，觸控都由這裡接。
## 面板先找擋到最少東西的地方擺，拖曳按鍵時自動讓開，也可以收合，或拖著面板空白的地方搬到別處。版面怎麼照這份內容排，見 ui/hud_layout.gd 的 battle()。

## 內容變了，介面要重排
signal changed
## 編輯結束。saved＝有沒有存檔
signal done(saved: bool)

## 可以加減的項目：內容裡的名稱 → 顯示名稱、最小、最大、沒調過時的值
const DIALS := {"k": ["外觀大小", 0.5, 2.0], "h": ["觸控範圍", 0.6, 2.0], "a": ["不透明度", 0.2, 1.0]}
const STEP := 0.1
const VIEWS := ["foe_view", "self_view"]      # 受損圖只是看的，沒有觸控範圍
const HISTORY := 80

var layout: HudLayout            # 介面目前的版面（查每一項現在在哪）
var _k: UiSkin                  # 面板與按鍵的畫法和戰場同一套
var work := {}                   # 名稱 → {x, y, k, h, a, hide}（中心在螢幕的比例位置、大小倍率、觸控範圍是外觀的幾倍、不透明度、隱藏）；"stick" → {right}
var _past: Array[Dictionary] = []
var _future: Array[Dictionary] = []
var _picked := ""
var _finger := -1                # 正在拖曳的手指
var _grab := Vector2.ZERO        # 手指離那一項的中心多遠
var _moved := false
var _folded := false
var _preset := 0                 # 上次載入的現成配置
var _bar := {}                   # 面板上的鍵：名稱 → 範圍
var _home := Vector2.INF         # 面板左上角（以 u 為單位）；INF＝還沒決定
var _home_for := []              # 替哪個版面、哪種畫面大小決定的
var _pulling := -1               # 正在搬面板的手指

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	work = Game.custom(Game.edit_slot).duplicate(true)
	_k = Skins.of("battle", self)

## 某一項現在的設定（只看，不會加進內容）
func _look(name: String) -> Dictionary:
	if work.has(name):
		return work[name]
	var c := layout.rect_of(name).get_center() / size
	return {"x": c.x, "y": c.y, "k": 1.0}

## 要改某一項：先記下現在的樣子（給復原用），再把這一項加進內容
func _edit(name: String) -> Dictionary:
	_record()
	work[name] = _look(name).duplicate()
	return work[name]

func _record() -> void:
	_past.append(work.duplicate(true))
	if _past.size() > HISTORY:
		_past.pop_front()
	_future.clear()

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch and ev.pressed:
		if _finger >= 0:
			return
		for b: String in _bar:
			if (_bar[b] as Rect2).has_point(ev.position):
				_action(b)
				return
		if not _folded and _panel().has_point(ev.position):
			_pulling = ev.index
			return
		_picked = _at(ev.position)
		if _picked != "":
			_finger = ev.index
			_grab = ev.position - layout.rect_of(_picked).get_center()
			_moved = false
	elif ev is InputEventScreenTouch and not ev.pressed:
		if ev.index == _finger:
			_finger = -1
		if ev.index == _pulling:
			_pulling = -1
	elif ev is InputEventScreenDrag and ev.index == _pulling:
		var free := size / layout.u - PANEL
		_home = (_home + ev.relative / layout.u).clamp(Vector2.ZERO, free.max(Vector2.ZERO))
	elif ev is InputEventScreenDrag and ev.index == _finger:
		if not _moved:
			_edit(_picked)
			_moved = true
		var half := layout.rect_of(_picked).size / size / 2.0
		var e: Dictionary = work[_picked]
		var to: Vector2 = (ev.position - _grab) / size
		e.x = clampf(snappedf(to.x, 0.0125), minf(half.x, 0.5), maxf(1.0 - half.x, 0.5))     # 吸附到格線，不超出畫面
		e.y = clampf(snappedf(to.y, 0.025), minf(half.y, 0.5), maxf(1.0 - half.y, 0.5))
		changed.emit()

## 手指按到哪一項（疊在一起時算中心最近的）
func _at(p: Vector2) -> String:
	var best := ""
	var near := INF
	for name: String in HudLayout.EDITABLE:
		var r := layout.rect_of(name)
		if r.size.x > 0.0 and r.has_point(p) and r.get_center().distance_to(p) < near:
			near = r.get_center().distance_to(p)
			best = name
	return best

func _action(what: String) -> void:
	match what:
		"fold":
			_folded = not _folded
		"hide":
			if _picked != "":
				var e := _edit(_picked)
				e.hide = not e.get("hide", false)
		"undo":
			if not _past.is_empty():
				_future.append(work)
				work = _past.pop_back()
		"redo":
			if not _future.is_empty():
				_past.append(work)
				work = _future.pop_back()
		"preset":                          # 每按一次換下一組：三指 → 四指 → 左撇子 → 雙指
			_record()
			_preset = (_preset + 1) % 4
			work = HudLayout.as_custom(size, _preset)
		"save":
			Game.settings.customs[Game.edit_slot] = work
			Game.settings.layout = 4 + Game.edit_slot
			Game.save_settings()
			done.emit(true)
		"cancel":
			done.emit(false)
		_:                                 # 加減鍵：「k+」「a-」…
			var key := what.left(1)
			if _picked != "" and DIALS.has(key) and not (key == "h" and VIEWS.has(_picked)):
				var e := _edit(_picked)
				e[key] = clampf(snappedf(float(e.get(key, 1.0)) + (STEP if what.ends_with("+") else -STEP), 0.05), DIALS[key][1], DIALS[key][2])
	changed.emit()

## 觸控範圍和別顆鍵疊在一起的鍵
func overlaps() -> Array[String]:
	var out: Array[String] = []
	for a: String in HudLayout.EDITABLE:
		for b: String in HudLayout.EDITABLE:
			if a == b or VIEWS.has(a) or VIEWS.has(b) or _look(a).get("hide", false) or _look(b).get("hide", false):
				continue
			var both := layout.touch_of(a).intersection(layout.touch_of(b))
			if both.size.x > 2.0 and both.size.y > 2.0 and not out.has(a):
				out.append(a)
	return out

func _process(_dt: float) -> void:
	queue_redraw()

const PANEL := Vector2(31.6, 14.4)      # 面板多大（以 u 為單位）

## 面板的範圍。第一次（或畫面大小變了）先決定擺哪裡：整個畫面找壓到最少東西的位置，一樣少就選靠近正中間偏上的
func _panel() -> Rect2:
	var u := layout.u
	if _home_for != [layout, size]:
		_home_for = [layout, size]
		var free := (size / u - PANEL).max(Vector2.ZERO)
		var best := Vector2(free.x / 2.0, minf(7.6, free.y))
		var least := _covered(best)
		_home = best
		for i in ceili(free.x) + 1:
			for j in ceili(free.y) + 1:
				var at := Vector2(i, j).min(free)
				var cost := _covered(at) + at.distance_to(best) * 0.05
				if cost < least - 0.01:
					least = cost
					_home = at
	return Rect2(_home * u, PANEL * u)

## 面板擺在 at 會壓到多少東西（面積，以 u 為單位）
func _covered(at: Vector2) -> float:
	var sum := 0.0
	for name: String in HudLayout.EDITABLE:
		sum += Rect2(at * layout.u, PANEL * layout.u).intersection(layout.rect_of(name)).get_area()
	return sum / (layout.u * layout.u)

func _draw() -> void:
	var u := layout.u
	_k.unit = u / 12.0
	var bad := overlaps()
	for name: String in HudLayout.EDITABLE:
		var r := layout.rect_of(name)
		if r.size.x <= 0.0:
			continue
		var hot := name == _picked
		var col := Hud.RED if bad.has(name) else (Hud.YELLOW if hot else Color(Hud.LINE, 0.5))
		draw_rect(r, col, false, maxf(2.0, u * 0.12) if hot or bad.has(name) else 1.0)
		if layout.touch.has(name):                    # 觸控範圍和外觀不一樣大：虛線
			var t := layout.touch_of(name)
			for side: Array in [[t.position, Vector2(t.end.x, t.position.y)], [Vector2(t.end.x, t.position.y), t.end], [t.end, Vector2(t.position.x, t.end.y)], [Vector2(t.position.x, t.end.y), t.position]]:
				draw_dashed_line(side[0], side[1], col, maxf(1.0, u * 0.08), u * 0.5)
		if _look(name).get("hide", false):            # 隱藏的項目：打叉
			draw_rect(r, Color(0, 0, 0, 0.55))
			draw_line(r.position, r.end, Hud.RED, 2.0)
			draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), Hud.RED, 2.0)
	_bar.clear()
	if _moved and _finger >= 0:                       # 拖曳中：面板讓開
		return
	var box := _panel()
	if _folded:
		_key("fold", Rect2(box.get_center().x - u * 3.0, box.position.y, u * 6.0, u * 2.6), "展開", "hand")
		return
	_k.plate("panel", box.grow(u * 0.35))
	var x := box.position.x + u * 0.6
	var y := box.position.y + u * 0.5
	var w := box.size.x - u * 1.2
	var slot := str(HudLayout.LAYOUTS[4 + Game.edit_slot][1])
	_line(Vector2(x, y), w, "編輯%s　%s" % [slot, "選取：" + str(HudLayout.EDITABLE[_picked]) if _picked != "" else "點一項來選取，拖曳來搬動"], _k.hot)
	y += u * 1.6
	var note := "觸控重疊：" + "、".join(bad.map(func(n: String) -> String: return HudLayout.EDITABLE[n])) if not bad.is_empty() else "紅框＝觸控重疊　虛線＝觸控範圍　面板空白處可以拖著搬"
	_line(Vector2(x, y), w, note, _k.bad if not bad.is_empty() else _k.soft)
	y += u * 1.6
	var half := (w - u * 0.6) / 2.0
	var i := 0
	for key: String in DIALS:
		_dial(key, Rect2(x + (i % 2) * (half + u * 0.6), y + floorf(i / 2.0) * u * 2.7, half, u * 2.4))
		i += 1
	var hidden: bool = _picked != "" and _look(_picked).get("hide", false)
	_key("hide", Rect2(x + half + u * 0.6, y + u * 2.7, half, u * 2.4), "取消隱藏" if hidden else "隱藏這一項", "eye", _picked != "")
	y += u * 5.4
	var row := [["undo", "復原", "left", not _past.is_empty()], ["redo", "重做", "right", not _future.is_empty()], ["preset", "載入" + str(HudLayout.LAYOUTS[(_preset + 1) % 4][1]), "hand", true], ["fold", "收合", "minus", true]]
	var bw := (w - u * 1.8) / 4.0
	for k in row.size():
		_key(row[k][0], Rect2(x + k * (bw + u * 0.6), y, bw, u * 2.4), row[k][1], row[k][2], row[k][3])
	y += u * 2.7
	_key("cancel", Rect2(x, y, half, u * 2.4), "取消", "close")
	_key("save", Rect2(x + half + u * 0.6, y, half, u * 2.4), "儲存並套用", "check")

## 一組加減鍵：名稱、－、現在的百分比、＋
func _dial(key: String, r: Rect2) -> void:
	var u := layout.u
	var on := _picked != "" and not (key == "h" and VIEWS.has(_picked))
	var v := clampf(float(_look(_picked).get(key, 1.0)), DIALS[key][1], DIALS[key][2]) if on else 1.0
	_line(r.position + Vector2(0, u * 0.45), u * 5.0, DIALS[key][0], _k.main if on else _k.soft)
	_key(key + "-", Rect2(r.position.x + u * 5.0, r.position.y, u * 2.9, r.size.y), "", "minus", on and v > float(DIALS[key][1]) + 0.01)
	_k.digits(Rect2(r.position.x + u * 8.1, r.position.y + u * 0.3, r.size.x - u * 11.2, r.size.y - u * 0.7), "%d%%" % roundi(v * 100.0) if on else "—", 12.0, _k.hot if on else _k.soft)
	_key(key + "+", Rect2(r.end.x - u * 2.9, r.position.y, u * 2.9, r.size.y), "", "plus", on and v < float(DIALS[key][2]) - 0.01)

## 面板上的一顆鍵。on＝false 是現在不能按（變暗、也不收觸控）
func _key(name: String, r: Rect2, text: String, icon: String, on := true) -> void:
	if on:
		_bar[name] = r
	_k.plate_key(r, icon, text, "", not on)

## 一行字：p 是這一行的左上角（行高 1.5 u），放不下就縮小
func _line(p: Vector2, width: float, text: String, col: Color) -> void:
	_k.text(p + Vector2(0, layout.u * 0.75), text, 12.0, col, HORIZONTAL_ALIGNMENT_LEFT, width)
