class_name Hud
extends Control
## 戰場介面：搖桿、開火鍵、鎖定與部位鍵、羅盤、小地圖、耐久與速度、目標資訊、準星、戰場文字、橫幅、作戰失敗畫面。
## 全部自己畫（_draw），按鍵範圍交給 input/touch_controls.gd 判斷，這樣多指同時按不會互相干擾。
## 版面單位 u＝螢幕短邊的 1/30；字級是 12 的整數倍（像素字型放大才不會糊）。
## 還沒搬：按鍵配置編輯、右上角的命中特寫畫面、機體受損圖、戰術大地圖。

const BG := Color(0.08, 0.07, 0.055, 0.78)
const LINE := Color(0.73, 0.63, 0.44)
const TEXT := Color(0.91, 0.86, 0.75)
const DIM := Color(0.62, 0.57, 0.48)
const RED := Color(0.88, 0.29, 0.23)
const YELLOW := Color(0.95, 0.78, 0.35)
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
var kills := 0
var over := false
var asking_evac := false         # 正在問要不要撤離

var _u := 20.0
var _fs := 12
var _notes: Array[Note] = []
var _banner := ""
var _banner_t := 0.0
var _map_tex: ImageTexture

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
	get_viewport().size_changed.connect(_layout)
	_layout()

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
	controls.buttons = {
		"armR": Rect2(s.x - r * 2.4, s.y - r * 2.5, r * 2.0, r * 2.0),
		"armL": Rect2(s.x - r * 4.7, s.y - r * 2.2, r * 2.0, r * 2.0),
		"back": Rect2(s.x - _u * 14.0, s.y - r * 2.5 - _u * 3.6, _u * 8.0, _u * 2.8),
		"shell": Rect2(s.x - _u * 19.5, s.y - r * 2.5 - _u * 3.6, _u * 5.0, _u * 2.8),
		"lock": Rect2(_u * 9.5, s.y - _u * 12.0, _u * 3.4, _u * 3.0),
		"part": Rect2(_u * 9.5, s.y - _u * 8.6, _u * 3.4, _u * 3.0),
		"target": Rect2(_u * 9.5, s.y - _u * 5.2, _u * 3.4, _u * 3.0),
		"evac": Rect2(_u, _u * 9.2, _u * 5.0, _u * 2.4),
	}
	if asking_evac:
		controls.buttons = {
			"evac_yes": Rect2(s.x / 2.0 - _u * 10.5, s.y / 2.0 + _u * 1.5, _u * 10.0, _u * 3.2),
			"evac_no": Rect2(s.x / 2.0 + _u * 0.5, s.y / 2.0 + _u * 1.5, _u * 10.0, _u * 3.2),
		}
	if over:
		controls.buttons = {"again": Rect2(s.x / 2.0 - _u * 5.0, s.y / 2.0 + _u * 1.5, _u * 10.0, _u * 3.2)}

func _process(dt: float) -> void:
	for n in _notes:
		n.age += dt
	_notes = _notes.filter(func(n: Note): return n.age < 1.6)
	_banner_t -= dt
	if (over and not controls.buttons.has("again")) or (asking_evac != controls.buttons.has("evac_yes") and not over):
		_layout()
	queue_redraw()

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
		_text(Vector2(0, s.y / 2.0), "作戰目標已全部完成，撤離後就是作戰勝利。" if all_done else "作戰目標還沒全部完成，現在撤離會算作戰失敗。", TEXT, _fs, HORIZONTAL_ALIGNMENT_CENTER, s.x)
		_button("evac_yes", "", "撤離返回基地")
		_button("evac_no", "", "取消")
		return
	# 準星與目標資訊
	var foe := pilot.targeting.foe
	var part := pilot.targeting.part()
	if foe and part and view.is_in_front(part.center()):
		var p := _screen(part.center())
		var k := _u * 0.9
		for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			draw_polyline([p + d * k + Vector2(-d.x * k * 0.5, 0), p + d * k, p + d * k + Vector2(0, -d.y * k * 0.5)], TEXT, maxf(1.0, _u * 0.1))
		var w := maxf(_u * 14.0, _fs * 14.0)
		var r := Rect2(s.x - w - _u, _u, w, _fs * 3.6)
		_panel(r)
		_text(r.position + Vector2(_u * 0.4, _fs * 1.2), "%s　%d m" % [str(foe.data.get("name", "")), roundi(foe.pos.distance_to(player.pos))], TEXT, _fs, HORIZONTAL_ALIGNMENT_LEFT, w - _u * 0.8)
		_text(r.position + Vector2(_u * 0.4, _fs * 2.5), "瞄準 %s %d%%" % [part.label, roundi(100.0 * maxf(part.hp, 0.0) / part.max_hp)], YELLOW, _fs, HORIZONTAL_ALIGNMENT_LEFT, w - _u * 0.8)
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
	_draw_minimap(Rect2(_u, _u, _u * 5.0, _u * 7.5))
	_text(Vector2(_u * 6.6, _u * 1.9), str(map.info.get("sn", "")), TEXT)
	_text(Vector2(_u * 6.6, _u * 1.9 + _fs * 1.4), "擊毀 %d" % kills, DIM)
	if mission:
		_text(Vector2(_u * 6.6, _u * 1.9 + _fs * 2.8), "作戰目標 %d／%d" % [mission.done_count(), mission.objectives.size()], DIM)
		var line := 0
		for ob in mission.objectives:
			if not ob.done() and line < 3:
				_text(Vector2(_u * 6.6, _u * 1.9 + _fs * (4.2 + line * 1.3)), "・%s（剩 %d）" % [ob.name, ob.left], DIM)
				line += 1
	_button("evac", "", "撤離")
	# 耐久與速度
	var hull := player.hull()
	var hp := maxf(hull.hp, 0.0) / hull.max_hp
	_text(Vector2(cx - _u * 9.0, s.y - _u * 3.4), "車體耐久", DIM, _fs, HORIZONTAL_ALIGNMENT_CENTER, _u * 8.0)
	_text(Vector2(cx - _u * 9.0, s.y - _u * 1.4), "%d %%" % roundi(hp * 100.0), RED if hp < 0.35 else TEXT, _fs * 2, HORIZONTAL_ALIGNMENT_CENTER, _u * 8.0)
	draw_rect(Rect2(cx - _u * 8.0, s.y - _u * 1.0, _u * 6.0 * hp, _u * 0.22), RED if hp < 0.35 else LINE)
	_text(Vector2(cx + _u * 1.0, s.y - _u * 3.4), "行進速度", DIM, _fs, HORIZONTAL_ALIGNMENT_CENTER, _u * 8.0)
	_text(Vector2(cx + _u * 1.0, s.y - _u * 1.4), "%d km/h" % roundi(player.vel.length() * 3.6), TEXT, _fs * 2, HORIZONTAL_ALIGNMENT_CENTER, _u * 8.0)
	# 搖桿
	var held := controls.stick.length() > 0.0
	var sc := controls.stick_origin if held else Vector2(_u * 5.2, s.y - _u * 6.2)
	draw_circle(sc, controls.stick_radius, Color(BG, 0.5))
	draw_arc(sc, controls.stick_radius, 0, TAU, 48, LINE, maxf(1.0, _u * 0.1))
	draw_circle(sc + controls.stick * controls.stick_radius, controls.stick_radius * 0.42, Color(LINE, 0.85))
	# 按鍵
	_button("lock", "", "解鎖" if pilot.targeting.auto else "鎖定")
	_button("part", "", "部位")
	_button("target", "", "換目標")
	for sl in pilot.slots:
		var dead := sl.part == null or not sl.part.alive
		var arm := "右臂" if sl.arm == "R" else "左臂"
		var label := {"can": "88 長砲" if sl.long else "主砲", "gat": "機砲", "rkt": "火箭"}.get(sl.kind, sl.kind) as String
		var count := str(int(sl.shells.get(pilot.shell, 0))) if sl.kind == "can" else str(sl.ammo)
		var reload := 0.0 if sl.kind == "gat" else sl.cooldown / pilot.reload_time(sl)
		_round_button(pilot.button_of(sl), arm, "損毀" if dead else ("彈盡" if sl.ammo <= 0 else label), count, reload, dead)
	_button("shell", "", str(Arsenal.SHELLS[pilot.shell].name))
	var back_names := {"msl": "飛彈", "how": "曲射砲", "rep": "維修背包", "amm": "彈藥背包"}
	if pilot.back != "":
		var state := "%.1f s" % pilot.back_cooldown if pilot.back_cooldown > 0.0 else str(pilot.back_ammo)
		if pilot.back_charge > 0.0:
			state = "進行中 %.1f" % pilot.back_charge
		_button("back", "", "%s　%s" % [back_names.get(pilot.back, pilot.back), state])

func _draw_notes() -> void:
	for n in _notes:
		if not view.is_in_front(n.at):
			continue
		var p := _screen(n.at) - Vector2(0, n.age * _u * 1.6)
		var c := Color(n.color, clampf(1.6 - n.age, 0.0, 1.0) * 1.6)
		_text(p - Vector2(_u * 6.0, 0), n.text, c, _fs, HORIZONTAL_ALIGNMENT_CENTER, _u * 12.0)

## 小地圖：整張戰區，白色箭頭是座機，紅點是 140 公尺內還活著的敵人
func _draw_minimap(r: Rect2) -> void:
	_panel(r.grow(_u * 0.15))
	if _map_tex:
		draw_texture_rect(_map_tex, r, false)
	var t := map.terrain_data
	var to_map := func(x: float, z: float) -> Vector2:
		return r.position + Vector2((x - t.ground_origin.x) / t.ground_size.x, 1.0 - (z - t.ground_origin.y) / t.ground_size.y) * r.size
	var player := combat.player
	for u in combat.units:
		if u.pos.distance_to(player.pos) < 140.0:
			draw_circle(to_map.call(u.pos.x, u.pos.z), maxf(1.5, _u * 0.12), RED)
	var p: Vector2 = to_map.call(player.pos.x, player.pos.z)
	var a := rig.orbit
	var f := Vector2(sin(a), -cos(a))
	var side := Vector2(-f.y, f.x)
	var k := _u * 0.45
	draw_colored_polygon([p + f * k, p - f * k * 0.7 + side * k * 0.6, p - f * k * 0.7 - side * k * 0.6], Color.WHITE)
