# 手指在選單清單上拖動捲動時，放開不能按到手指下的按鍵（主人 2026-12-21 回報：滑動設定頁被「編輯自訂」送進戰場）；單純點一下仍要有效。
# 用法：godot --headless --path abendrot-godot -s tests/menu-drag.gd -- --menu=settings --norotate [--back|--tap]
# 印出「結果 戰場」或「結果 選單」。run_all.sh 跑兩次：拖上去再拖回原處（要留在選單）、點一下（要進戰場）。
# --keep：把清單捲到「編輯自訂一」那裡，點一下同一畫面的「音效 關」選項，印出點之前與重排之後的捲動位置（要一樣，不能跳回最上面）。
extends SceneTree

var app: Node
var f := 0
var pts := []

func _initialize() -> void:
	app = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)

func _process(_d: float) -> bool:
	f += 1
	var tap := OS.get_cmdline_user_args().has("--tap")
	if f == 20:                         # 把「編輯自訂一」捲到畫面中間
		var b := _button()
		var sc: Node = b.get_parent()
		while not (sc is ScrollContainer):
			sc = sc.get_parent()
		sc.scroll_vertical = int(b.get_global_rect().position.y - 180)
	elif f == 25 and OS.get_cmdline_user_args().has("--keep"):    # 再捲一點，讓「自動鎖定」那一列的「開」在畫面中間
		var out := []
		_find(root, out, "開")
		_sc().scroll_vertical += int((out[-1] as Button).get_global_rect().position.y - 150)
	elif f == 30 and OS.get_cmdline_user_args().has("--keep"):
		_before = _sc().scroll_vertical
		var p := _choice().get_global_rect().get_center()
		pts = [p]
		_touch(p, true)
	elif f == 30:
		var p := _button().get_global_rect().get_center()
		pts = [p]
		if not tap:
			for i in 12: pts.append(p + Vector2(0, -12.0 * (i + 1)))
			for i in 12: pts.append(p + Vector2(0, -12.0 * (11 - i)))
		_touch(p, true)
	elif f > 30 and f <= 30 + pts.size() - 1:
		var q: Vector2 = pts[f - 30]
		var e := InputEventScreenDrag.new()
		e.position = q
		e.relative = q - pts[f - 31]
		Input.parse_input_event(e)
	elif f == 31 + pts.size():
		_touch(pts[-1], false)
	elif f == 60 + pts.size():
		if OS.get_cmdline_user_args().has("--keep"):
			print("捲動 ", _before, " → ", _sc().scroll_vertical)
		print("結果 ", "戰場" if Game.edit_layout else "選單")
		quit()
	return false

func _touch(p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p
	e.pressed = down
	Input.parse_input_event(e)

var _before := -1

func _sc() -> ScrollContainer:
	var n: Node = _button()
	while not (n is ScrollContainer):
		n = n.get_parent()
	return n

## 清單裡看得到、點了只會改設定的選項鍵（開／關、配置名稱等）
func _choice() -> Button:
	var r := _sc().get_global_rect()
	var out := []
	for t in ["開", "關", "雙指", "三指", "四指", "左撇子", "25%", "50%", "75%"]:
		_find(root, out, t)
	for b: Button in out:
		var g := b.get_global_rect()
		if g.position.y > r.position.y + 10 and g.end.y < r.end.y - 10 and not (b as Button).disabled:
			print("點選項 ", b.text)
			return b
	return null

## 找畫面上看得到的按鍵
func _button(text := "編輯自訂一") -> Button:
	var out := []
	_find(root, out, text)
	if text == "編輯自訂一":
		return out[0]
	out = out.filter(func(b: Button) -> bool: return b.get_global_rect().position.y > 60 and b.get_global_rect().end.y < 300)
	return out[0]

func _find(n: Node, out: Array, text: String) -> void:
	if n is Button and (n as Button).is_visible_in_tree() and str((n as Button).text) == text:
		out.append(n)
	for c in n.get_children():
		_find(c, out, text)
