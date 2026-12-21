class_name LayoutEditor
extends Control
## 自訂按鍵配置的編輯模式（從系統設定進來，戰場上沒有敵人）：拖曳按鍵與兩個受損圖來搬動，選一項再按縮小、放大；
## 「儲存並套用」把結果存成自訂配置。編輯時戰場的按鍵不作用，觸控都由這裡接。
## 自訂配置有三組（系統設定選要編輯哪一組）；選一項可以隱藏（不畫、也按不到），再按一次顯示。
## 和舊版的差別：沒有透明度、沒有復原重做、觸控範圍不能和外觀分開調。

## 內容變了，介面要重排
signal changed
## 編輯結束（存檔或取消）
signal done

var layout: HudLayout            # 介面目前的版面（查每一項現在在哪）
var font: FontFile
var work := {}                   # 名稱 → {x, y, k}（中心在螢幕的比例位置、大小倍率）
var _picked := ""
var _bar := {}                   # 工具列：名稱 → 範圍

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	work = Game.custom(Game.edit_slot).duplicate(true)

## 某一項現在的設定；還沒搬過的，用它目前的位置當起點
func _entry(name: String) -> Dictionary:
	if not work.has(name):
		var c := layout.rect_of(name).get_center() / size
		work[name] = {"x": c.x, "y": c.y, "k": 1.0}
	return work[name]

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch and ev.pressed:
		for b: String in _bar:
			if (_bar[b] as Rect2).has_point(ev.position):
				_action(b)
				return
		_picked = ""
		for name: String in HudLayout.EDITABLE:
			if layout.rect_of(name).has_point(ev.position):
				_picked = name
				_entry(name)
		queue_redraw()
	elif ev is InputEventScreenDrag and _picked != "":
		var e := _entry(_picked)
		e.x = snappedf(clampf(ev.position.x / size.x, 0.03, 0.97), 0.0125)     # 吸附到格線
		e.y = snappedf(clampf(ev.position.y / size.y, 0.05, 0.95), 0.025)
		changed.emit()

func _action(what: String) -> void:
	match what:
		"smaller", "bigger":
			if _picked != "":
				var e := _entry(_picked)
				e.k = clampf(float(e.k) + (0.1 if what == "bigger" else -0.1), 0.5, 2.0)
		"hide":
			if _picked != "":
				var e := _entry(_picked)
				e.hide = not e.get("hide", false)
		"reset":
			work.clear()
			_picked = ""
		"save":
			Game.settings.customs[Game.edit_slot] = work
			Game.settings.layout = 4 + Game.edit_slot
			Game.save_settings()
			done.emit()
		"cancel":
			done.emit()
	changed.emit()

func _process(_dt: float) -> void:
	queue_redraw()

func _draw() -> void:
	var u := layout.u
	var fs := layout.fs
	for name: String in HudLayout.EDITABLE:
		var r := layout.rect_of(name)
		if r.size.x > 0.0:
			draw_rect(r, Hud.YELLOW if name == _picked else Color(Hud.LINE, 0.5), false, maxf(2.0, u * 0.12) if name == _picked else 1.0)
			if (work.get(name, {}) as Dictionary).get("hide", false):          # 隱藏的項目：打叉
				draw_rect(r, Color(0, 0, 0, 0.55))
				draw_line(r.position, r.end, Hud.RED, 2.0)
				draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), Hud.RED, 2.0)
	var w := u * 6.0
	var x := size.x / 2.0 - w * 3.0 - u * 0.75
	var names := [["smaller", "縮小"], ["bigger", "放大"], ["hide", "隱藏／顯示"], ["reset", "重設"], ["save", "儲存並套用"], ["cancel", "取消"]]
	_bar.clear()
	for i in names.size():
		var r := Rect2(x + i * (w + u * 0.3), size.y * 0.3, w, u * 2.6)
		_bar[names[i][0]] = r
		draw_rect(r, Hud.BG)
		draw_rect(r, Hud.LINE, false, maxf(1.0, u * 0.08))
		draw_string(font, r.position + Vector2(0, r.size.y * 0.5 + fs * 0.4), str(names[i][1]), HORIZONTAL_ALIGNMENT_CENTER, w, fs, Hud.TEXT)
	var tip := "拖曳按鍵來搬動；選一顆再按縮小、放大" if _picked == "" else "選取：%s　大小 %d%%" % [str(HudLayout.EDITABLE[_picked]), roundi(float(_entry(_picked).k) * 100.0)]
	draw_string_outline(font, Vector2(0, size.y * 0.3 - fs * 0.8), "編輯%s　" % str(HudLayout.LAYOUTS[4 + Game.edit_slot][1]) + tip, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, maxi(2, fs / 6), Color(0.05, 0.04, 0.03, 0.85))
	draw_string(font, Vector2(0, size.y * 0.3 - fs * 0.8), "編輯%s　" % str(HudLayout.LAYOUTS[4 + Game.edit_slot][1]) + tip, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Hud.YELLOW)
