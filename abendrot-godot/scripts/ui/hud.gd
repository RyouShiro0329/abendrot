class_name Hud
extends Control
## 戰場介面：搖桿、開火鍵、鎖定與部位鍵、羅盤、小地圖、耐久與速度、目標資訊、準星、戰場文字、橫幅、作戰失敗畫面。
## 全部自己畫（_draw），按鍵範圍交給 input/touch_controls.gd 判斷，這樣多指同時按不會互相干擾。
## 版面單位 u＝螢幕短邊的 1/30；字級是 12 的整數倍（像素字型放大才不會糊）。
## 右上角是敵機受損圖（剛打中的那台顯示 2.5 秒，否則是鎖定的目標），下方中央是座機受損圖，兩個都是 ui/damage_view.gd 的小畫面。
## 點小地圖或按 M 開戰術地圖（點任何地方關閉）；點左上的任務名稱展開、收起作戰目標。
## 戰術地圖上可以呼叫友軍支援：先選空投／偵察／轟炸，點一個格子，再按確認派機（battle/support.gd）。
## 還沒搬：按鍵配置編輯、戰術地圖的縮放與拖曳。

const BG := Color(0.08, 0.07, 0.055, 0.78)
const LINE := Color(0.73, 0.63, 0.44)
const TEXT := Color(0.91, 0.86, 0.75)
const DIM := Color(0.62, 0.57, 0.48)
const RED := Color(0.88, 0.29, 0.23)
const YELLOW := Color(0.95, 0.78, 0.35)
## 戰術地圖上的五個分區（舊版 L1.REG）：［西, 南, 東, 北, 顏色］
const ZONES := [[-250, -750, 250, -250, Color(0.85, 0.76, 0.29)], [-500, -250, 0, 250, Color(0.62, 0.75, 0.42)], [0, -250, 500, 250, Color(0.5, 0.69, 0.75)],
	[-500, 250, 0, 750, Color(0.78, 0.72, 0.63)], [0, 250, 500, 750, Color(0.88, 0.54, 0.42)]]
## 按鍵配置的預設組（照舊版 layouts.js）：三指把左臂鍵移到左上、小地圖與撤離鍵下移；四指再把右臂鍵移到右上、敵機受損圖縮小左移；左撇子左右對調
const LAYOUTS := [[0, "雙指"], [1, "三指"], [2, "四指"], [3, "左撇子"], [4, "自訂"]]
## 自訂配置可以搬動的項目（搖桿是按哪裡就出現在哪裡，不用搬）
const EDITABLE := {"armR": "右臂", "armL": "左臂", "back": "背部", "shell": "彈種", "free": "自由瞄準", "lock": "鎖定", "part": "部位", "target": "換目標", "evac": "撤離", "map": "小地圖",
	"foe_view": "敵機受損圖", "self_view": "座機受損圖"}
## 編輯完成（存檔或取消），要回設定頁
signal edit_done
const STYLES := {"r": RED, "y": YELLOW, "g": Color(0.72, 0.72, 0.7), "w": Color(1, 1, 1), "o": Color(0.95, 0.6, 0.3)}

## 一段浮在戰場上的文字
class Note:
	var at: Vector3
	var text: String
	var color: Color
	var age := 0.0

var view: PixelView
var controls: TouchControls
var pilot: PlayerControl
var combat: Combat
var rig: CameraRig
var map: GameMap
var font: FontFile
var mission: Mission
var support: Support
var order := ""                  # 戰術地圖上選了哪種支援
var order_cell := Vector2i(-1, -1)
var kills := 0
var over := false
var asking_evac := false         # 正在問要不要撤離

var _u := 20.0
var _fs := 12
var _notes: Array[Note] = []
var _banner := ""
var _banner_t := 0.0
var _map_tex: ImageTexture
var cine := "":                  # 過場中（字幕）：只畫上下黑邊、字幕與跳過鍵
	set(v):
		cine = v
		if is_inside_tree():
			_layout()
var editing := false:            # 正在編輯自訂按鍵配置
	set(v):
		editing = v
		if v:
			_work = (Game.settings.get("custom", {}) as Dictionary).duplicate(true)
			controls.set_process_unhandled_input(false)      # 編輯時按鍵不作用，觸控由這裡接
			_layout()
var _work := {}                  # 編輯中的配置：名稱 → {x, y, k}（中心在螢幕的比例位置、大小倍率）
var _picked := ""
var _bar := {}                   # 編輯工具列：名稱 → 範圍
var map_open := false            # 戰術地圖開著
var brief_open := false          # 作戰目標展開
var _foe_view := DamageView.new()
var _self_view := DamageView.new()
var _foe_rect := Rect2()
var _self_rect := Rect2()

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = (load("res://assets/fonts/px.woff2") as FontFile).duplicate()
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	if map and map.terrain_data.ground:
		var img: Image = map.terrain_data.ground.duplicate()
		img.convert(Image.FORMAT_RGB8)             # 底圖的透明度是地表種類，畫小地圖時不要
		img.flip_y()                               # 底圖第一列是南邊；小地圖北邊朝上
		_map_tex = ImageTexture.create_from_image(img)
	combat.noted.connect(note)
	combat.announced.connect(banner)
	combat.killed.connect(func(u: Unit, _ammo: bool):
		if u == combat.player:
			over = true
		else:
			kills += 1)
	_self_view.self_view = true
	add_child(_foe_view)
	add_child(_self_view)
	controls.button_up.connect(_on_button)
	get_viewport().size_changed.connect(_layout)
	_layout()

func _on_button(name: String, inside: bool) -> void:
	if not inside:
		return
	match name:
		"map": map_open = not map_open
		"map_close":
			map_open = false
			order = ""
			order_cell = Vector2i(-1, -1)
		"sup_drop", "sup_recon", "sup_bomb":
			order = name.substr(4)
		"map_cell":
			var r := _tac_rect(get_viewport_rect().size)
			var q := (controls.last_pos - r.position) / r.size
			order_cell = Vector2i(clampi(int(q.x * 10.0), 0, 9), clampi(int(q.y * 15.0), 0, 14))
		"sup_go":
			if order != "" and order_cell.x >= 0 and support.send(order, order_cell.x, order_cell.y):
				order = ""
				order_cell = Vector2i(-1, -1)
		"brief": brief_open = not brief_open

## 過場結束：介面花 1.2 秒淡入
func fade_in() -> void:
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 1.2)

# ---- 編輯自訂按鍵配置 ----

func _edit_rect(name: String) -> Rect2:
	return _foe_rect if name == "foe_view" else (_self_rect if name == "self_view" else controls.buttons.get(name, Rect2()))

## 某一項現在的設定；還沒搬過的，用它目前的位置當起點
func _entry(name: String) -> Dictionary:
	if not _work.has(name):
		var s := get_viewport_rect().size
		var c := _edit_rect(name).get_center() / s
		_work[name] = {"x": c.x, "y": c.y, "k": 1.0}
	return _work[name]

func _unhandled_input(ev: InputEvent) -> void:
	if not editing:
		return
	var s := get_viewport_rect().size
	if ev is InputEventScreenTouch and ev.pressed:
		for b: String in _bar:
			if (_bar[b] as Rect2).has_point(ev.position):
				_edit_action(b)
				return
		_picked = ""
		for name: String in EDITABLE:
			if _edit_rect(name).has_point(ev.position):
				_picked = name
				_entry(name)
	elif ev is InputEventScreenDrag and _picked != "":
		var e := _entry(_picked)
		e.x = snappedf(clampf(ev.position.x / s.x, 0.03, 0.97), 0.0125)     # 吸附到格線
		e.y = snappedf(clampf(ev.position.y / s.y, 0.05, 0.95), 0.025)
		_layout()

func _edit_action(what: String) -> void:
	match what:
		"smaller", "bigger":
			if _picked != "":
				var e := _entry(_picked)
				e.k = clampf(float(e.k) + (0.1 if what == "bigger" else -0.1), 0.5, 2.0)
		"reset":
			_work.clear()
			_picked = ""
		"save":
			Game.settings.custom = _work
			Game.settings.layout = 4
			Game.save_settings()
			edit_done.emit()
		"cancel":
			edit_done.emit()
	_layout()

func _draw_editor(s: Vector2) -> void:
	for name: String in EDITABLE:
		var r := _edit_rect(name)
		if r.size.x > 0.0:
			draw_rect(r, YELLOW if name == _picked else Color(LINE, 0.5), false, maxf(2.0, _u * 0.12) if name == _picked else 1.0)
	var w := _u * 6.4
	var x := s.x / 2.0 - w * 2.5 - _u * 0.6
	var names := [["smaller", "縮小"], ["bigger", "放大"], ["reset", "重設"], ["save", "儲存並套用"], ["cancel", "取消"]]
	_bar.clear()
	for i in names.size():
		var r := Rect2(x + i * (w + _u * 0.3), s.y * 0.3, w, _u * 2.6)
		_bar[names[i][0]] = r
		_panel(r)
		_text(r.position + Vector2(0, r.size.y * 0.5 + _fs * 0.4), str(names[i][1]), TEXT, _fs, HORIZONTAL_ALIGNMENT_CENTER, w)
	var tip := "拖曳按鍵來搬動；選一顆再按縮小、放大" if _picked == "" else "選取：%s　大小 %d%%" % [str(EDITABLE[_picked]), roundi(float(_entry(_picked).k) * 100.0)]
	_text(Vector2(0, s.y * 0.3 - _fs * 0.8), "編輯自訂按鍵配置　" + tip, YELLOW, _fs, HORIZONTAL_ALIGNMENT_CENTER, s.x)

## 60 公尺內還有交戰中的敵人就不能撤離（照舊版）
func evac_blocked() -> bool:
	for u in combat.units:
		var b := combat.ai.brain(u) if combat.ai else null
		if u.alive and b and b.squad.fighting and u.pos.distance_to(combat.player.pos) < 60.0:
			return true
	return false

## 在戰場某一點跳出一段文字
func note(at: Vector3, text: String, style: String) -> void:
	var n := Note.new()
	n.at = at
	n.text = text
	n.color = STYLES.get(style, TEXT)
	_notes.append(n)
	if _notes.size() > 10:
		_notes.pop_front()

func banner(text: String) -> void:
	_banner = text
	_banner_t = 4.0

func _layout() -> void:
	var s := get_viewport_rect().size
	var short := minf(s.x, s.y)
	_u = short / 30.0
	_fs = 12 * maxi(1, roundi(short / 400.0))
	var r := _u * 3.6                              # 圓形開火鍵的半徑
	controls.stick_radius = _u * 3.2
	controls.cancel_radius = _u * 2.0
	# 受損圖的小畫面：用和戰場一樣粗細的像素畫，再放大貼上去
	var k := float(view.pixel_size) / short
	var z := minf(s.x * 0.23, s.y * 0.405)
	_foe_rect = Rect2(s.x - z - s.x * 0.012, s.y * 0.035, z, roundf(z * 0.62))
	_foe_view.size = Vector2i(maxi(8, roundi(z * k)), maxi(8, roundi(z * 0.62 * k)))
	z = roundf(minf(s.x * 0.135, s.y * 0.255))
	_self_rect = Rect2(s.x / 2.0 - z / 2.0, s.y - z - s.y * 0.01, z, z)
	_self_view.size = Vector2i(maxi(8, roundi(z * k)), maxi(8, roundi(z * k)))
	controls.buttons = {
		"armR": Rect2(s.x - r * 2.4, s.y - r * 2.5, r * 2.0, r * 2.0),
		"armL": Rect2(s.x - r * 4.7, s.y - r * 2.2, r * 2.0, r * 2.0),
		"back": Rect2(s.x - _u * 14.0, s.y - r * 2.5 - _u * 3.6, _u * 8.0, _u * 2.8),
		"shell": Rect2(s.x - _u * 19.5, s.y - r * 2.5 - _u * 3.6, _u * 5.0, _u * 2.8),
		"free": Rect2(_u * 9.5, s.y - _u * 15.4, _u * 3.4, _u * 3.0),
		"lock": Rect2(_u * 9.5, s.y - _u * 12.0, _u * 3.4, _u * 3.0),
		"part": Rect2(_u * 9.5, s.y - _u * 8.6, _u * 3.4, _u * 3.0),
		"target": Rect2(_u * 9.5, s.y - _u * 5.2, _u * 3.4, _u * 3.0),
		"evac": Rect2(_u, _u * 9.2, _u * 5.0, _u * 2.4),
		"map": Rect2(_u, _u, _u * 5.0, _u * 7.5),
		"brief": Rect2(_u * 6.4, _u * 0.6, _u * 14.0, _fs * 3.2),
	}
	_apply_layout(s)
	if pilot.smoke_left > 0 or combat.clock < combat.player_smoke_until:
		controls.buttons["smoke"] = Rect2(s.x - _u * 25.0, s.y - r * 2.5 - _u * 3.6, _u * 5.0, _u * 2.8)
	if pilot.carried != "":
		controls.buttons["store"] = Rect2(_u, s.y * 0.44, _u * 7.6, _u * 2.6)
	if rig.free:
		controls.buttons["shoulder"] = Rect2(s.x / 2.0 - _u * 3.5, _u * 7.4, _u * 7.0, _u * 2.4)
	if map_open:
		var tr := _tac_rect(s)
		var px := tr.end.x + _u * 2.0
		var bw := _u * 7.0
		controls.buttons = {"map_cell": tr,
			"sup_drop": Rect2(px, tr.end.y - _u * 11.4, bw, _u * 2.6), "sup_recon": Rect2(px + bw + _u * 0.5, tr.end.y - _u * 11.4, bw, _u * 2.6), "sup_bomb": Rect2(px + (bw + _u * 0.5) * 2.0, tr.end.y - _u * 11.4, bw, _u * 2.6),
			"sup_go": Rect2(px, tr.end.y - _u * 8.2, bw * 2.0 + _u * 0.5, _u * 2.8), "map_close": Rect2(px, tr.end.y - _u * 2.8, bw * 2.0 + _u * 0.5, _u * 2.8)}
	if asking_evac:
		controls.buttons = {
			"evac_yes": Rect2(s.x / 2.0 - _u * 10.5, s.y / 2.0 + _u * 1.5, _u * 10.0, _u * 3.2),
			"evac_no": Rect2(s.x / 2.0 + _u * 0.5, s.y / 2.0 + _u * 1.5, _u * 10.0, _u * 3.2),
		}
	if cine != "":
		controls.buttons = {"skip": Rect2(s.x - _u * 8.0, s.y * 0.89 - _u * 3.2, _u * 7.0, _u * 2.6)}
	if over:
		controls.buttons = {"again": Rect2(s.x / 2.0 - _u * 5.0, s.y / 2.0 + _u * 1.5, _u * 10.0, _u * 3.2)}

## 把某顆鍵的中心移到螢幕比例 (x, y)，大小乘 scale
func _move(name: String, s: Vector2, x: float, y: float, scale := 1.0) -> void:
	var r: Rect2 = controls.buttons[name]
	var size := r.size * scale
	controls.buttons[name] = Rect2(Vector2(x, y) * s - size / 2.0, size)

func _apply_layout(s: Vector2) -> void:
	var which := int(Game.settings.get("layout", 0))
	controls.stick_right = which == 3
	if which == 1 or which == 2:
		_move("armL", s, 0.075, 0.145)
		_move("map", s, 0.074, 0.46, 0.85)
		_move("evac", s, 0.225, 0.305)
	if which == 2:
		_move("armR", s, 0.922, 0.145)
		var size := _foe_rect.size * 0.8
		_foe_rect = Rect2(Vector2(0.718, 0.19) * s - size / 2.0, size)
	if which == 4 or editing:
		var custom: Dictionary = _work if editing else Game.settings.get("custom", {})
		for name: String in custom:
			var c: Dictionary = custom[name]
			if name == "foe_view" or name == "self_view":
				var r: Rect2 = _foe_rect if name == "foe_view" else _self_rect
				var size := r.size * float(c.k)
				r = Rect2(Vector2(float(c.x), float(c.y)) * s - size / 2.0, size)
				if name == "foe_view":
					_foe_rect = r
				else:
					_self_rect = r
			elif controls.buttons.has(name):
				_move(name, s, float(c.x), float(c.y), float(c.k))
	if which == 3 and not editing:
		for name in ["armR", "armL", "back", "shell", "free", "lock", "part", "target"]:
			var r: Rect2 = controls.buttons[name]
			controls.buttons[name] = Rect2(Vector2(s.x - r.end.x, r.position.y), r.size)

func _process(dt: float) -> void:
	for n in _notes:
		n.age += dt
	_notes = _notes.filter(func(n: Note): return n.age < 1.6)
	_banner_t -= dt
	if (cine != "") != controls.buttons.has("skip"):
		_layout()
	var plain := not over and not asking_evac and cine == ""
	if (over and not controls.buttons.has("again")) or (asking_evac != controls.buttons.has("evac_yes") and not over) \
			or (plain and (map_open != controls.buttons.has("map_cell") or (rig.free and not map_open) != controls.buttons.has("shoulder")
			or (pilot.carried != "" and not map_open) != controls.buttons.has("store") or (pilot.smoke_left > 0 or combat.clock < combat.player_smoke_until) and not map_open != controls.buttons.has("smoke"))):
		_layout()
	_pick_foe_view()
	queue_redraw()

## 右上角受損圖要畫誰：剛打中的那台（2.5 秒內），否則是 170 公尺內的鎖定目標
func _pick_foe_view() -> void:
	var player := combat.player
	if player == null:
		return
	_self_view.show_unit(player)
	var who: Unit = null
	var h := combat.last_hit
	if not h.is_empty() and combat.clock - float(h.at) < 2.5 and is_instance_valid(h.unit) and (h.unit as Unit).alive:
		who = h.unit
	elif pilot.targeting.foe and pilot.targeting.foe.pos.distance_to(player.pos) < 170.0:
		who = pilot.targeting.foe
	_foe_view.viewer = player
	_foe_view.show_unit(who)

func _text(p: Vector2, t: String, color := TEXT, size := 0, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var fs := size if size > 0 else _fs
	draw_string_outline(font, p, t, align, width, fs, maxi(1, fs / 12) * 2, Color(0.05, 0.04, 0.03, 0.85))
	draw_string(font, p, t, align, width, fs, color)

func _panel(r: Rect2, lit := false) -> void:
	draw_rect(r, BG)
	draw_rect(r, YELLOW if lit else LINE, false, maxf(1.0, _u * 0.08))

func _button(name: String, top: String, main: String, bottom := "") -> void:
	var r: Rect2 = controls.buttons[name]
	_panel(r, controls.is_held(name))
	var w := r.size.x
	if top != "":
		_text(r.position + Vector2(0, _fs * 1.1), top, DIM, _fs, HORIZONTAL_ALIGNMENT_CENTER, w)
	_text(r.position + Vector2(0, r.size.y * 0.5 + _fs * 0.4), main, TEXT, _fs, HORIZONTAL_ALIGNMENT_CENTER, w)
	if bottom != "":
		_text(r.position + Vector2(0, r.size.y - _fs * 0.3), bottom, TEXT, _fs, HORIZONTAL_ALIGNMENT_CENTER, w)

## 圓形開火鍵：外圈是裝填進度（0＝裝填好）
func _round_button(name: String, top: String, main: String, count: String, reload: float, dead: bool) -> void:
	var r: Rect2 = controls.buttons[name]
	var c := r.get_center()
	var rad := r.size.x / 2.0
	draw_circle(c, rad, BG)
	draw_arc(c, rad, 0, TAU, 48, RED if dead else (YELLOW if controls.is_held(name) else LINE), maxf(2.0, _u * 0.16))
	if reload > 0.0:
		draw_arc(c, rad * 0.86, -PI / 2.0, -PI / 2.0 + TAU * clampf(reload, 0.0, 1.0), 48, YELLOW, maxf(2.0, _u * 0.2))
	_text(Vector2(r.position.x, c.y - _fs * 0.9), top, DIM, _fs, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_text(Vector2(r.position.x, c.y + _fs * 0.5), main, RED if dead else TEXT, _fs, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	_text(Vector2(r.position.x, c.y + _fs * 1.8), count, TEXT, _fs, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)

func _screen(world: Vector3) -> Vector2:
	return view.to_screen(world)

func _draw() -> void:
	var s := get_viewport_rect().size
	var player := combat.player
	if player == null:
		return
	if cine != "":
		draw_rect(Rect2(0, 0, s.x, s.y * 0.11), Color.BLACK)
		draw_rect(Rect2(0, s.y * 0.89, s.x, s.y * 0.11), Color.BLACK)
		_text(Vector2(_u * 2.0, s.y * 0.89 - _u * 2.4), cine, YELLOW, _fs * 2)
		if mission:
			_text(Vector2(_u * 2.0, s.y * 0.89 - _u * 0.8), mission.title, TEXT)
		if _banner_t > 0.0:
			_text(Vector2(0, s.y * 0.11 + _fs * 1.8), _banner, YELLOW, _fs, HORIZONTAL_ALIGNMENT_CENTER, s.x)
		_draw_notes()
		if controls.buttons.has("skip"):
			_button("skip", "", "跳過")
		return
	_vignette(s)
	_draw_notes()
	if over:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.45))
		_text(Vector2(0, s.y / 2.0 - _u), "座機損毀　作戰失敗", RED, _fs * 2, HORIZONTAL_ALIGNMENT_CENTER, s.x)
		_button("again", "", "返回基地")
		return
	if asking_evac:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.45))
		var all_done := mission != null and mission.completed()
		_text(Vector2(0, s.y / 2.0 - _u * 2.0), "呼叫撤離", YELLOW, _fs * 2, HORIZONTAL_ALIGNMENT_CENTER, s.x)
		var blocked := evac_blocked()
		var why := "附近還有交戰中的敵人，回收機無法降落。先脫離接觸（60 公尺內沒有交戰中的敵人）。" if blocked else ("作戰目標已全部完成，撤離後就是作戰勝利，並獲得任務獎勵。" if all_done else "作戰目標還沒全部完成，現在撤離拿不到任務獎勵；擊毀與目標取得的補給券會保留。")
		_text(Vector2(0, s.y / 2.0), why, RED if blocked else TEXT, _fs, HORIZONTAL_ALIGNMENT_CENTER, s.x)
		_button("evac_yes", "", "無法撤離" if blocked else "撤離返回基地")
		_button("evac_no", "", "取消")
		return
	if map_open:
		_draw_tac_map(s)
		return
	_draw_aim(s, player)
	_draw_foe_view(player)
	draw_texture_rect(_self_view.get_texture(), _self_rect, false, Color(1, 1, 1, 0.65))
	# 羅盤
	var deg := fposmod(rad_to_deg(rig.orbit), 360.0)
	var cx := s.x / 2.0
	var names := {0: "北", 90: "東", 180: "南", 270: "西"}
	for a in range(0, 360, 15):
		var off := fposmod(a - deg + 180.0, 360.0) - 180.0
		if absf(off) > 40.0:
			continue
		var x := cx + off * _u * 0.14
		draw_line(Vector2(x, _u * 2.0), Vector2(x, _u * (2.5 if a % 45 else 2.9)), DIM, maxf(1.0, _u * 0.06))
		if a % 45 == 0:
			_text(Vector2(x - _u * 2.0, _u * 1.7), names.get(a, str(a)), TEXT if names.has(a) else DIM, _fs, HORIZONTAL_ALIGNMENT_CENTER, _u * 4.0)
	_text(Vector2(cx - _u * 3.0, _u * 4.2), "%03d°" % roundi(deg), TEXT, _fs, HORIZONTAL_ALIGNMENT_CENTER, _u * 6.0)
	# 橫幅
	if _banner_t > 0.0:
		var bw := minf(s.x * 0.7, _u * 30.0)
		var br := Rect2(cx - bw / 2.0, _u * 5.2, bw, _fs * 1.9)
		_panel(br)
		_text(br.position + Vector2(0, _fs * 1.35), _banner, YELLOW, _fs, HORIZONTAL_ALIGNMENT_CENTER, bw)
	_draw_minimap(controls.buttons["map"])
	var bx: float = (controls.buttons["brief"] as Rect2).position.x + _u * 0.2
	_text(Vector2(bx, _u * 1.9), mission.title if mission and mission.title != "" else str(map.info.get("sn", "")), TEXT)
	if mission:
		_text(Vector2(bx, _u * 1.9 + _fs * 1.4), "作戰目標 %d／%d　%s" % [mission.done_count(), mission.objectives.size(), "︿" if brief_open else "﹀"], YELLOW)
	_button("evac", "", "撤離")
	# 耐久與速度
	var hull := player.hull()
	var hp := maxf(hull.hp, 0.0) / hull.max_hp
	var gap := _self_rect.size.x / 2.0 + _u * 0.6      # 讓開中間的座機受損圖
	_text(Vector2(cx - gap - _u * 8.0, s.y - _u * 3.4), "車體耐久", DIM, _fs, HORIZONTAL_ALIGNMENT_CENTER, _u * 8.0)
	_text(Vector2(cx - gap - _u * 8.0, s.y - _u * 1.4), "%d %%" % roundi(hp * 100.0), RED if hp < 0.35 else TEXT, _fs * 2, HORIZONTAL_ALIGNMENT_CENTER, _u * 8.0)
	draw_rect(Rect2(cx - gap - _u * 7.0, s.y - _u * 1.0, _u * 6.0 * hp, _u * 0.22), RED if hp < 0.35 else LINE)
	_text(Vector2(cx + gap, s.y - _u * 3.4), "行進速度", DIM, _fs, HORIZONTAL_ALIGNMENT_CENTER, _u * 8.0)
	_text(Vector2(cx + gap, s.y - _u * 1.4), "%d km/h" % roundi(player.vel.length() * 3.6), TEXT, _fs * 2, HORIZONTAL_ALIGNMENT_CENTER, _u * 8.0)
	# 搖桿
	var held := controls.stick.length() > 0.0
	var sc := controls.stick_origin if held else Vector2(s.x - _u * 5.2 if controls.stick_right else _u * 5.2, s.y - _u * 6.2)
	draw_circle(sc, controls.stick_radius, Color(BG, 0.5))
	draw_arc(sc, controls.stick_radius, 0, TAU, 48, LINE, maxf(1.0, _u * 0.1))
	draw_circle(sc + controls.stick * controls.stick_radius, controls.stick_radius * 0.42, Color(LINE, 0.85))
	# 按鍵
	_button("free", "", "返回" if rig.free else "自由")
	if controls.buttons.has("shoulder"):
		_button("shoulder", "", "右肩 ⇄" if rig.shoulder > 0.0 else "左肩 ⇄")
	_button("lock", "", "解鎖" if pilot.targeting.auto else "鎖定")
	_button("part", "", "部位")
	_button("target", "", "換目標")
	for sl in pilot.slots:
		var dead := sl.part == null or not sl.part.alive
		var arm := "右臂" if sl.arm == "R" else "左臂"
		var label := {"can": "88 長砲" if sl.long else "主砲", "gat": "機砲", "rkt": "火箭"}.get(sl.kind, sl.kind) as String
		var count := str(int(sl.shells.get(pilot.shell, 0))) if sl.kind == "can" else str(sl.ammo)
		var reload := 0.0 if sl.kind == "gat" else sl.cooldown / pilot.reload_time(sl)
		var b := pilot.button_of(sl)
		if controls.is_cancelling(b):
			label = "取消"
		elif controls.is_held(b) and not dead and sl.ammo > 0:
			label = "連射" if sl.kind == "gat" else "放開射擊"
		_round_button(b, arm, "損毀" if dead else ("彈盡" if sl.ammo <= 0 else label), count, reload, dead)
	_button("shell", "", str(Arsenal.SHELLS[pilot.shell].name))
	var back_names := {"msl": "飛彈", "how": "曲射砲", "rep": "維修背包", "amm": "彈藥背包"}
	if pilot.back != "":
		var state := "%.1f s" % pilot.back_cooldown if pilot.back_cooldown > 0.0 else str(pilot.back_ammo)
		if pilot.back_charge > 0.0:
			state = "進行中 %.1f" % pilot.back_charge
		_button("back", "", "%s　%s" % [back_names.get(pilot.back, pilot.back), state])
	if controls.buttons.has("smoke"):
		_button("smoke", "", "煙幕 %d" % pilot.smoke_left)
	if controls.buttons.has("store"):
		var name := "搶修腿部" if pilot.carried == "repair" else ("左手補彈" if pilot.carried == "L" else "右手補彈")
		if pilot.store_charge > 0.0:
			name = "作業中 %.1f" % (3.0 - pilot.store_charge)
		elif pilot.store_target() == null:
			name = "物資待命"
		_button("store", "", name)
	_draw_brief()
	if editing:
		_draw_editor(s)

## 展開的作戰目標清單（最後畫，蓋在按鍵上面）
func _draw_brief() -> void:
	if not (brief_open and mission):
		return
	var todo := mission.objectives.filter(func(ob: Mission.Objective): return not ob.done())
	var box := Rect2((controls.buttons["brief"] as Rect2).position.x, _u * 1.9 + _fs * 2.2, _u * 16.0, _fs * (1.4 * todo.size() + 2.0))
	draw_rect(box, Color(0.05, 0.045, 0.035, 0.92))
	draw_rect(Rect2(box.position, Vector2(maxf(2.0, _u * 0.12), box.size.y)), YELLOW)
	_text(box.position + Vector2(_u * 0.6, _fs * 1.3), "擊毀 %d" % kills, DIM)
	for i in todo.size():
		_text(box.position + Vector2(_u * 0.6, _fs * (2.7 + i * 1.4)), "・%s　剩 %d" % [todo[i].name, todo[i].left], TEXT)

func _draw_notes() -> void:
	for n in _notes:
		if not view.is_in_front(n.at):
			continue
		var p := _screen(n.at) - Vector2(0, n.age * _u * 1.6)
		var c := Color(n.color, clampf(1.6 - n.age, 0.0, 1.0) * 1.6)
		_text(p - Vector2(_u * 6.0, 0), n.text, c, _fs, HORIZONTAL_ALIGNMENT_CENTER, _u * 12.0)

## 小地圖：整張戰區，白色箭頭是座機，紅點是附近還活著的敵人
func _draw_minimap(r: Rect2) -> void:
	_panel(r.grow(_u * 0.15))
	if _map_tex:
		draw_texture_rect(_map_tex, r, false)
	var t := map.terrain_data
	var to_map := func(x: float, z: float) -> Vector2:
		return r.position + Vector2((x - t.ground_origin.x) / t.ground_size.x, 1.0 - (z - t.ground_origin.y) / t.ground_size.y) * r.size
	var player := combat.player
	for u in combat.units:
		var b := combat.ai.brain(u) if combat.ai else null
		if u.alive and u.pos.distance_to(player.pos) < (75.0 if b and b.squad.fighting else 46.0):   # 照舊版：46 公尺內，交戰中的小隊放寬到 75
			draw_circle(to_map.call(u.pos.x, u.pos.z), maxf(1.5, _u * 0.12), RED)
	var p: Vector2 = to_map.call(player.pos.x, player.pos.z)
	var a := rig.orbit
	var f := Vector2(sin(a), -cos(a))
	var side := Vector2(-f.y, f.x)
	var k := _u * 0.45
	draw_colored_polygon([p + f * k, p - f * k * 0.7 + side * k * 0.6, p - f * k * 0.7 - side * k * 0.6], Color.WHITE)

## 準星：一般模式是鎖定部位上的四角框（跑出畫面就貼在邊緣、變紅縮小）；自由瞄準是畫面中心的散布圈與距離
func _draw_aim(s: Vector2, player: Unit) -> void:
	if rig.free:
		var c := s / 2.0
		var depth := maxf(1.0, view.camera.global_position.distance_to(pilot.free_point))
		var r := maxf(3.0, pilot.spread_radius() * s.y / tan(deg_to_rad(view.camera.fov) / 2.0) / (2.0 * depth))
		draw_arc(c, r, 0, TAU, 48, Color(0.09, 0.07, 0.06), maxf(3.0, _u * 0.22))
		draw_arc(c, r, 0, TAU, 48, Color(1, 0.35, 0.27), maxf(1.0, _u * 0.1))
		var label := "%d 公尺" % roundi(player.pos.distance_to(pilot.free_point))
		if pilot.free_part:
			label += "　" + pilot.free_part.label
		_text(c + Vector2(r + _u * 0.8, _fs * 0.4), label, TEXT)
		return
	var part := pilot.targeting.part()
	if pilot.targeting.foe == null or part == null:
		return
	var c := s / 2.0
	var p := _screen(part.center())
	if not view.is_in_front(part.center()):
		p = c - (p - c).normalized() * s.length()
	var lim := Vector2(s.x * 0.46, s.y * 0.44)
	var off := absf(p.x - c.x) > lim.x or absf(p.y - c.y) > lim.y
	p = c + (p - c).clamp(-lim, lim)
	var k := _u * 0.9 * (0.7 if off else 1.0)
	for d: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		draw_polyline([p + d * k + Vector2(-d.x * k * 0.5, 0), p + d * k, p + d * k + Vector2(0, -d.y * k * 0.5)], Color(1, 0.35, 0.25) if off else TEXT, maxf(1.0, _u * 0.1))

## 右上角敵機受損圖：深色格線底、受損圖、機名與距離、剛才那一發的結果、瞄準的部位
func _draw_foe_view(player: Unit) -> void:
	var foe := _foe_view.subject
	if foe == null or not is_instance_valid(foe):
		return
	var r := _foe_rect
	draw_rect(r, Color(0.11, 0.14, 0.15))
	var g := r.size.x / 14.0
	for i in range(1, 14):
		draw_line(r.position + Vector2(i * g, 0), r.position + Vector2(i * g, r.size.y), Color(0.15, 0.18, 0.19), 1.0)
		if i * g < r.size.y:
			draw_line(r.position + Vector2(0, i * g), r.position + Vector2(r.size.x, i * g), Color(0.15, 0.18, 0.19), 1.0)
	draw_texture_rect(_foe_view.get_texture(), r, false)
	draw_rect(r, Color(0.84, 0.72, 0.48, 0.6), false, maxf(1.0, _u * 0.06))
	_text(r.position + Vector2(_u * 0.3, _fs * 1.1), "%s　%d m" % [str(foe.data.get("name", "")), roundi(foe.pos.distance_to(player.pos))], Color(1, 0.9, 0.68), _fs, HORIZONTAL_ALIGNMENT_LEFT, r.size.x)
	var h := combat.last_hit
	if not h.is_empty() and h.unit == foe and combat.clock - float(h.at) < 2.5:
		_text(r.position + Vector2(_u * 0.3, r.size.y - _fs * 0.4), str(h.text), STYLES.get(h.style, TEXT))
	var part := pilot.targeting.part() if foe == pilot.targeting.foe else foe.hull()
	if part:
		_text(Vector2(r.position.x, r.end.y + _fs * 1.2), "瞄準 %s %d%%" % [part.label, roundi(100.0 * maxf(part.hp, 0.0) / part.max_hp)], Color(1, 0.9, 0.68), _fs, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x)

## 畫面四周壓暗（照舊版橫向版面）：下緣最深、上緣次之，左上角再多一塊
func _vignette(s: Vector2) -> void:
	var dark := Color(0.035, 0.035, 0.03)
	var clear := Color(dark, 0.0)
	draw_polygon([Vector2(0, s.y), Vector2(s.x, s.y), Vector2(s.x, s.y * 0.73), Vector2(0, s.y * 0.73)], [Color(dark, 0.91), Color(dark, 0.91), clear, clear])
	draw_polygon([Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, s.y * 0.28), Vector2(0, s.y * 0.28)], [Color(dark, 0.71), Color(dark, 0.71), clear, clear])
	var pts := PackedVector2Array([Vector2.ZERO])
	var cols := PackedColorArray([Color(dark, 0.8)])
	for i in 9:
		var a := PI / 2.0 * i / 8.0
		pts.append(Vector2(cos(a) * s.x * 0.46, sin(a) * s.y * 0.55))
		cols.append(clear)
	draw_polygon(pts, cols)

func _tac_rect(s: Vector2) -> Rect2:
	var t := map.terrain_data
	var h := s.y * 0.86
	return Rect2(s.x * 0.08, s.y * 0.07, h * t.ground_size.x / t.ground_size.y, h)

## 戰術地圖：整張戰區放大，每 100 公尺一格；紅點是還活著的敵人，金色菱形是還沒完成的作戰目標，黃色箭頭是座機
func _draw_tac_map(s: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.04, 0.04, 0.035, 0.95))
	var t := map.terrain_data
	var r := _tac_rect(s)
	if _map_tex:
		draw_texture_rect(_map_tex, r, false, Color(0.8, 0.8, 0.8))
	var to_map := func(x: float, z: float) -> Vector2:
		return r.position + Vector2((x - t.ground_origin.x) / t.ground_size.x, 1.0 - (z - t.ground_origin.y) / t.ground_size.y) * r.size
	var grid := Color(0.94, 0.9, 0.8, 0.18)
	var small := maxi(12, _fs / 2)
	for i in int(t.ground_size.x / 100.0) + 1:
		var x := r.position.x + i * 100.0 / t.ground_size.x * r.size.x
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), grid, 1.0)
		if i * 100.0 < t.ground_size.x:
			_text(Vector2(x, r.position.y - small * 0.3), Support.COLUMNS[i], DIM, small, HORIZONTAL_ALIGNMENT_CENTER, 100.0 / t.ground_size.x * r.size.x)
	for i in int(t.ground_size.y / 100.0) + 1:
		var y := r.position.y + i * 100.0 / t.ground_size.y * r.size.y
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), grid, 1.0)
		if i * 100.0 < t.ground_size.y:
			_text(Vector2(r.position.x - small * 2.2, y + small * 1.2), str(i + 1), DIM, small, HORIZONTAL_ALIGNMENT_RIGHT, small * 2.0)
	draw_rect(r, LINE, false, maxf(1.0, _u * 0.08))
	var here := combat.player.pos
	for z: Array in ZONES:                 # 分區框：座機所在的那一區加粗、淡淡填色
		var a: Vector2 = to_map.call(float(z[0]), float(z[3]))
		var b: Vector2 = to_map.call(float(z[2]), float(z[1]))
		var zr := Rect2(a, b - a).intersection(r)
		var inside := here.x >= float(z[0]) and here.x < float(z[2]) and here.z >= float(z[1]) and here.z < float(z[3])
		if inside:
			draw_rect(zr, Color(z[4], 0.12))
		draw_rect(zr, Color(z[4], 0.9 if inside else 0.55), false, maxf(2.0, _u * 0.12) if inside else 1.0)
	for u in combat.units:                 # 敵方防空的射程圈：支援機飛進去會被打
		var eid := str(u.data.get("eid", ""))
		if u.alive and Support.FLAK.has(eid):
			var c: Vector2 = to_map.call(u.pos.x, u.pos.z)
			var rad := float(Support.FLAK[eid][0]) / t.ground_size.x * r.size.x
			draw_circle(c, rad, Color(0.88, 0.2, 0.15, 0.07 if eid == "flak88" else 0.045))
	for l: Array in map.info.get("labels", []):
		var lp: Vector2 = to_map.call(float(l[1]), float(l[2]))
		_text(lp - Vector2(_u * 5.0, 0), str(l[0]), Color(0.94, 0.9, 0.8, 0.8), small, HORIZONTAL_ALIGNMENT_CENTER, _u * 10.0)
	for u in combat.units:
		if u.alive:
			var q: Vector2 = to_map.call(u.pos.x, u.pos.z)
			draw_rect(Rect2(q - Vector2.ONE * _u * 0.12, Vector2.ONE * _u * 0.24), Color(1, 0.62, 0.2) if support.marked.has(u) else Color(1, 0.35, 0.27))
	var cell := r.size / Vector2(10, 15)
	for c: Vector3 in support.recon_cells:     # 偵察過的範圍：3×3 格
		draw_rect(Rect2(to_map.call(c.x - 150.0, c.z + 150.0), cell * 3.0), Color(1, 0.62, 0.2, 0.8), false, maxf(1.0, _u * 0.08))
	if order_cell.x >= 0:
		draw_rect(Rect2(r.position + Vector2(order_cell) * cell, cell), YELLOW, false, maxf(2.0, _u * 0.14))
	var px := r.end.x + _u * 2.0
	var line := 0
	if mission:
		_text(Vector2(px, r.position.y + _fs * 1.2), mission.title, YELLOW, _fs * 2)
		_text(Vector2(px, r.position.y + _fs * 3.2), "作戰目標 %d／%d　擊毀 %d" % [mission.done_count(), mission.objectives.size(), kills], TEXT)
		for ob in mission.objectives:
			_text(Vector2(px, r.position.y + _fs * (4.8 + line * 1.2)), "%s %s" % ["◆" if not ob.done() else "－", ob.name] + ("　已完成" if ob.done() else "　剩 %d" % ob.left), DIM if ob.done() else TEXT)
			line += 1
			var w := mission.where(ob, combat.units, combat.ai)
			if w != Vector3.INF:
				var q: Vector2 = to_map.call(w.x, w.z)
				var k := _u * 0.5
				draw_colored_polygon([q + Vector2(0, -k), q + Vector2(k, 0), q + Vector2(0, k), q + Vector2(-k, 0)], Color(0.94, 0.75, 0.3))
				draw_circle(q, k * 0.3, Color(1, 0.96, 0.76))
	var player := combat.player
	var p: Vector2 = to_map.call(player.pos.x, player.pos.z)
	var f := Vector2(sin(rig.orbit), -cos(rig.orbit))
	var side := Vector2(-f.y, f.x)
	var k2 := _u * 0.7
	draw_colored_polygon([p + f * k2, p - f * k2 * 0.7 + side * k2 * 0.6, p - f * k2 * 0.7 - side * k2 * 0.6], Color(1, 0.88, 0.41))
	_text(Vector2(px, r.end.y - _u * 11.8), "友軍支援：選一種、點地圖上的格子、確認派機", DIM, small)
	for key in ["drop", "recon", "bomb"]:
		var kd: Dictionary = Support.KINDS[key]
		_button("sup_" + key, "", "%s%s %d/%d" % ["● " if order == key else "", str(kd.n), int(support.left[key]), int(kd.quota)])
	var ready := order != "" and order_cell.x >= 0
	_button("sup_go", "", "確認派機　%s → %s" % [str(Support.KINDS[order].n), Support.cell_name(order_cell.x, order_cell.y)] if ready else "確認派機（先選支援與格子）")
	_text(Vector2(px, r.end.y - _u * 4.2), "紅點 敵方　橘點 偵察到的敵方　◆ 作戰目標　▲ 座機", DIM, small)
	_button("map_close", "", "關閉地圖")
