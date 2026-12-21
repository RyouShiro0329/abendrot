# 手指在選單清單上拖動捲動時，放開不能按到手指下的按鍵（主人 2026-12-21 回報：滑動設定頁被「編輯自訂」送進戰場）；單純點一下仍要有效。
# 用法：godot --headless --path abendrot-godot -s tests/menu-drag.gd -- --menu=settings --norotate [--back|--tap]
# 印出「結果 戰場」或「結果 選單」。run_all.sh 跑兩次：拖上去再拖回原處（要留在選單）、點一下（要進戰場）。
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
		print("結果 ", "戰場" if Game.edit_layout else "選單")
		quit()
	return false

func _touch(p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p
	e.pressed = down
	Input.parse_input_event(e)

func _button() -> Button:
	var out := []
	_find(root, out)
	return out[0]

func _find(n: Node, out: Array) -> void:
	if n is Button and (n as Button).is_visible_in_tree() and str((n as Button).text) == "編輯自訂一":
		out.append(n)
	for c in n.get_children():
		_find(c, out)
