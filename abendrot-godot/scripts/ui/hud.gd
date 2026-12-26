class_name Hud
extends Control
## 戰場介面：搖桿、開火鍵、鎖定與部位鍵、羅盤、小地圖、耐久與速度、目標資訊、準星、戰場文字、橫幅、作戰失敗畫面。
## 按鍵擺哪裡由 ui/hud_layout.gd 算（含按鍵配置的預設組與自訂），自訂配置的編輯模式在 ui/layout_editor.gd。
## 全部自己畫（_draw），按鍵範圍交給 input/touch_controls.gd 判斷，這樣多指同時按不會互相干擾。
## 版面單位 u＝螢幕短邊的 1/30（＝舊版 800×360 畫面的 12 像素，P() 換算舊版像素）。字型、配色、按鍵外觀照舊版：明體、
## 方形鍵是深色漸層加底線（按著或開著變金色）、開火鍵是雙圈圓鍵（金色圈＝裝填進度）、搖桿有刻度、羅盤每 15 度一個數字。
## 右上角是敵機受損圖（剛打中的那台顯示 2.5 秒，否則是鎖定的目標），下方中央是座機受損圖，兩個都是 ui/damage_view.gd 的小畫面，
## 用 TextureRect（_foe_disp、_self_disp）套描邊後製顯示，敵機受損圖上的字畫在更上層的 _over。
## 點小地圖或按 M 開戰術地圖（點任何地方關閉）；點左上的任務名稱展開、收起作戰目標。
## 戰術地圖的本體是另一個節點（ui/tac_map.gd，可以縮放拖曳），這裡只畫旁邊的資訊欄與按鍵。
## 按住下方的座機受損圖會列出每個部位的損壞與扣掉多少性能（_draw_report，內容來自 battle/repair.gd）。
## 戰術地圖上可以呼叫友軍支援：先選空投／維修箱／偵察／轟炸，點一個格子，再按確認派機（battle/support.gd）。


const BG := Color(0.08, 0.07, 0.055, 0.78)
const LINE := Color(0.73, 0.63, 0.44)
const TEXT := Color(0.91, 0.86, 0.75)
const DIM := Color(0.62, 0.57, 0.48)
const RED := Color(0.88, 0.29, 0.23)
const YELLOW := Color(0.95, 0.78, 0.35)
const STYLES := {"k": RED, "r": RED, "y": YELLOW, "g": Color(0.72, 0.72, 0.7), "w": Color(1, 1, 1), "o": Color(0.95, 0.6, 0.3)}

var view: PixelView
var controls: TouchControls
var pilot: PlayerControl
var combat: Combat
var rig: CameraRig
var map: GameMap
var font: FontFile
var mission: Mission
var support: Support
var theater: Theater
var order := ""                  # 戰術地圖上選了哪種支援
var order_cell := Vector2i(-1, -1)
var _shown_extras := []          # 上次排版時有哪些臨時的鍵
var kills := 0
var over := false
var asking_evac := false         # 正在問要不要撤離

var _u := 20.0
var _fs := 12
var _notes := BattleNotes.new()
var _banner := ""
var _banner_t := 0.0
var banner_box := Rect2()         # 橫幅現在佔的位置，浮在戰場上的字會避開（battle_notes.gd）
var _banner_hold := 0.0          # 這段時間內，次要的橫幅不能蓋掉現在這一則
var _map_tex: ImageTexture
var cine := "":                  # 過場中（字幕）：只畫上下黑邊、字幕與跳過鍵
	set(v):
		cine = v
		if is_inside_tree():
			_layout()
## 編輯完成（存檔或取消），要回設定頁
signal edit_done
var layout := HudLayout.new()
var editor: LayoutEditor         # 正在編輯自訂按鍵配置時才有
var editing := false:
	set(v):
		editing = v
		if v and editor == null:
			editor = LayoutEditor.new()
			editor.layout = layout
			editor.font = font
			editor.changed.connect(_layout)
			editor.done.connect(func(): edit_done.emit())
			add_child(editor)
			controls.set_process_unhandled_input(false)      # 編輯時按鍵不作用
			_layout()
var map_open := false            # 戰術地圖開著
var brief_open := false          # 作戰目標展開
var _tac := TacMap.new()
var _tac_tex: ImageTexture
var _foe_view := DamageView.new()
var _self_view := DamageView.new()
var _foe_rect := Rect2()
var _self_rect := Rect2()
var _foe_disp: TextureRect          # 受損圖的顯示（套了描邊後製），見 ui/damage_view.gd
var _self_disp: TextureRect
var _over := Control.new()          # 疊在受損圖上面的文字（機名、距離、剛才那一發）
var _canvas: CanvasItem = self      # _text 畫在哪個節點上
var _last_hit_at := -1.0
var _report_t := 0.0                # 按住座機受損圖多久了
var _fade := 1.0                    # 正在畫的這顆鍵的不透明度（自訂配置可以調，layout.fade）

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = UiTheme.serif()
	if map and map.terrain_data.ground:
		_map_tex = MapArt.texture(map.key, map.terrain_data)
		_tac_tex = MapArt.ground(map.terrain_data)            # 戰術地圖照舊版只畫地表（tacImg）
	combat.noted.connect(note)
	combat.announced.connect(banner)
	combat.killed.connect(_on_killed)
	_self_view.self_view = true
	_tac.map = map
	_tac.combat = combat
	_tac.support = support
	_tac.mission = mission
	_tac.rig = rig
	_tac.font = font
	_tac.texture = _tac_tex
	_tac.visible = false
	_tac.cell_picked.connect(func(c: Vector2i): order_cell = c)
	add_child(_tac)
	add_child(_foe_view)
	add_child(_self_view)
	_foe_disp = _foe_view.display()
	_self_disp = _self_view.display()
	add_child(_foe_disp)
	add_child(_self_disp)
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(func():
		_canvas = _over
		if _foe_disp.visible:
			_draw_foe_view(combat.player)
		_canvas = self)
	add_child(_over)
	controls.button_up.connect(_on_button)
	get_viewport().size_changed.connect(_layout)
	_layout()

func _on_button(name: String, inside: bool) -> void:
	if not inside:
		return
	match name:
		"map":
			map_open = not map_open
			_tac.open()
		"tac_in": _tac.zoom_by(1.4)
		"tac_out": _tac.zoom_by(1.0 / 1.4)
		"map_close":
			map_open = false
			order = ""
			order_cell = Vector2i(-1, -1)
		"sup_drop", "sup_recon", "sup_bomb", "sup_fix":
			order = name.substr(4)
		"sup_go":
			if order != "" and order_cell.x >= 0 and support.send(order, order_cell.x, order_cell.y):
				order = ""
				order_cell = Vector2i(-1, -1)
				map_open = false       # 派出去就關圖，才看得到「前往」「遭擊落」的橫幅
		"brief": brief_open = not brief_open

## 敵機被擊毀：擊毀數加一、出橫幅。座機被擊毀：留 1.5 秒看它垮下來，再出失敗畫面（照舊版）
func _on_killed(u: Unit, ammo: bool) -> void:
	if u != combat.player:
		kills += 1
		banner("敵機擊毀　彈藥殉爆" if ammo else "敵機失去戰力", true)
		return
	get_tree().create_timer(1.5, false).timeout.connect(func(): over = true)

## 過場結束：介面花 1.2 秒淡入
func fade_in() -> void:
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 1.2)

## 60 公尺內還有交戰中的敵人就不能撤離（照舊版）
func evac_blocked() -> bool:
	for u in combat.units:
		var b := combat.ai.brain(u) if combat.ai else null
		if u.alive and b and b.squad.fighting and u.pos.distance_to(combat.player.pos) < 60.0:
			return true
	return false

## 在戰場某一點跳出一段文字（該不該顯示由 message_filter.gd 決定）。style "k"＝擊毀類的大字
func note(at: Vector3, text: String, style: String) -> void:
	if not MessageFilter.shows(text):
		return
	_notes.add(at, text, STYLES.get(style, TEXT), style == "k")
	if MessageFilter.warns(text):
		banner(text)

## 上方的橫幅。minor＝次要的（擊毀敵機），不會蓋掉剛出現的警告或任務訊息
func banner(text: String, minor := false) -> void:
	if not MessageFilter.shows(text) or (minor and _banner_hold > 0.0):
		return
	_banner = text
	_banner_t = 4.0
	_banner_hold = 0.0 if minor else 2.5

## 只有這一刻才有的鍵（位置在 hud_layout.gd）；和上次排版時不一樣就重排
func _extras() -> Array:
	var extra := []
	if not editing and not brief_open:             # 展開作戰目標時，那個位置讓給清單
		extra.append("set")
	if support.nearest_flight() != null:
		extra.append("fly")
	if pilot.smoke_left > 0 or combat.clock < combat.player_smoke_until:
		extra.append("smoke")
	if editing or pilot.repair.shown():
		extra.append("repair")
	if pilot.carried == "L" or pilot.carried == "R":
		extra.append("store")
	if rig.free and not rig.scope:
		extra.append("shoulder")
	if _scope_key():
		extra.append("scope")
	if _ranging():
		extra.append("rng_up")
	return extra

func _layout() -> void:
	var s := get_viewport_rect().size
	var extra := _extras()
	_shown_extras = extra
	if editor:
		editor.position = Vector2.ZERO
		editor.size = s
	var which := int(Game.settings.get("layout", 0))
	layout.battle(s, extra, 4 if editing else which, editor.work if editing else Game.custom(which - 4), editing)
	_u = layout.u
	_fs = layout.fs
	_foe_rect = layout.foe_rect
	_self_rect = layout.self_rect
	controls.stick_radius = P(52)                  # 舊版搖桿 104 像素寬
	controls.cancel_radius = _u * 2.0
	controls.stick_right = layout.stick_right
	# 受損圖的小畫面：用和戰場一樣粗細的像素畫，再放大貼上去
	var k := 2.0 / maxf(2.0, view.pixel_scale())      # 像素比戰場細一倍：受損圖很小，照戰場的粗細畫會糊掉細節（主人 2026-12-22）
	_foe_view.grid_cell(9.0 * k * maxf(1.0, view.pixel_scale()))
	_foe_view.size = Vector2i(maxi(8, roundi(_foe_rect.size.x * k)), maxi(8, roundi(_foe_rect.size.y * k)))
	_foe_disp.position = _foe_rect.position
	_foe_disp.size = _foe_rect.size
	_self_disp.position = _self_rect.position
	_self_disp.size = _self_rect.size
	_self_view.size = Vector2i(maxi(8, roundi(_self_rect.size.x * k)), maxi(8, roundi(_self_rect.size.y * k)))
	if map_open:
		var tr := _tac_rect(s)
		_tac.position = tr.position
		_tac.size = tr.size
		layout.tac(s, tr.size.x / tr.size.y)
	if asking_evac:
		layout.evac(s)
	if cine != "":
		layout.cine(s)
	if over:
		layout.over(s)
	controls.buttons = layout.buttons
	controls.touch = layout.touch
	_self_disp.modulate.a = 0.65 * layout.fade("self_view")
	_foe_disp.modulate.a = layout.fade("foe_view")
	_over.modulate.a = layout.fade("foe_view")

func _process(dt: float) -> void:
	_notes.step(dt)
	_banner_t -= dt
	_banner_hold -= dt
	if (cine != "") != controls.buttons.has("skip"):
		_layout()
	var plain := not over and not asking_evac and cine == ""
	if (over and not controls.buttons.has("again")) or (asking_evac != controls.buttons.has("evac_yes") and not over) \
			or (plain and (map_open != controls.buttons.has("tac_in") or (not map_open and _extras() != _shown_extras))):
		_layout()
	_tac.visible = map_open and plain
	_tac.order_cell = order_cell
	_tac.mission = mission
	_pick_foe_view()
	var shown := plain and not map_open and combat.player != null
	_foe_disp.visible = shown and _foe_rect.size.x > 0.0 and _foe_view.subject != null and is_instance_valid(_foe_view.subject)
	_self_disp.visible = shown and _self_rect.size.x > 0.0
	_report_t = _report_t + dt if _self_disp.visible and not editing and controls.resting(_self_rect) else 0.0
	queue_redraw()
	_over.queue_redraw()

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
	if who == null and DevArgs.has("foeview"):      # 開發用：--foeview 沒鎖定也顯示最近的敵人（拍受損圖用）
		for u in combat.units:
			if u != player and u.alive and (who == null or u.pos.distance_to(player.pos) < who.pos.distance_to(player.pos)):
				who = u
	_foe_view.viewer = player
	_foe_view.show_unit(who)
	if not h.is_empty() and h.unit == who and float(h.at) != _last_hit_at and h.has("pos"):   # 新的一發打中它：命中點閃光
		_last_hit_at = float(h.at)
		_foe_view.flash(h.pos)

## 舊版 800×360 畫面上的 v 個 CSS 像素
func P(v: float) -> float:
	return v * _u / 12.0

## 照正在畫的這顆鍵的不透明度調淡
func _c(c: Color) -> Color:
	return Color(c, c.a * _fade)

## 一行字（明體，底下壓一層淡淡的陰影，照舊版 text-shadow）。spacing＝字距（舊版像素）
func _text(p: Vector2, t: String, color := TEXT, size := 0, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, spacing := 0.0) -> void:
	var fs := size if size > 0 else _fs
	var f: Font = font if spacing <= 0.0 else UiTheme.spaced(P(spacing))
	_canvas.draw_string(f, p + Vector2(0, maxf(1.0, fs / 16.0)), t, align, width, fs, _c(Color(0, 0, 0, 0.7 * color.a)))
	_canvas.draw_string(f, p, t, align, width, fs, _c(color))

## 限寬的一行字：放得下就照 align 畫；放不下就跑馬燈（主人 2026-12-22：名字常常超出框，要看得到被藏住的部分）。
## 一個字一個字畫，只畫落在範圍裡的字，靠近兩端的字淡出；開頭停 1.2 秒，整行跑完接著從右邊再進來。p 是這一行的基線左端，width 是可用的寬度。
func _marquee(p: Vector2, t: String, color: Color, fs: int, width: float, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if tw <= width:
		_text(p, t, color, fs, align, width)
		return
	var gap := fs * 2.5
	var span := tw + gap
	var shift := fposmod(maxf(0.0, fposmod(Time.get_ticks_msec() / 1000.0, span / (fs * 2.2) + 1.2) - 1.2) * fs * 2.2, span)
	var fade := fs * 0.9
	for rep in 2:                      # 畫兩份：第一份跑出去時，第二份從右邊接進來
		var x := -shift + rep * span
		for i in t.length():
			var ch := t[i]
			var cw := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			if x >= -0.5 and x + cw <= width + 0.5:
				var a := clampf(minf(x, width - x - cw) / fade + 0.25, 0.0, 1.0) if shift > 0.0 or rep > 0 or x + cw > width - fade else 1.0
				_text(p + Vector2(x, 0), ch, Color(color, color.a * a), fs)
			x += cw

## 舊版像素字級換成這個畫面的字級
func _sz(css: float) -> int:
	return maxi(10, roundi(P(css)))

## 方形鍵的底：由下往上變淡的深色，底下一條細線；lit＝按著或開著（金褐色、底線變粗變亮）
func _panel(r: Rect2, lit := false) -> void:
	var top := Color8(22, 20, 17, 150) if lit else Color8(22, 20, 17, 136)
	var bot := Color8(83, 62, 31, 207) if lit else Color8(17, 16, 13, 217)
	draw_polygon([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], [_c(top), _c(top), _c(bot), _c(bot)])
	var lw := maxf(2.0, P(2)) if lit else maxf(1.0, P(1))
	draw_rect(Rect2(r.position.x, r.end.y - lw, r.size.x, lw), _c(Color8(255, 220, 140) if lit else Color8(255, 229, 177, 140)))

## 方形鍵：icon 有的話畫在字上面（鍵夠高才畫）；top 是上面的小字（例如「副武器」）
func _button(name: String, top: String, main: String, bottom := "", icon := "", on := false) -> void:
	if not controls.buttons.has(name):
		return                         # 自訂配置裡被隱藏的鍵
	_fade = layout.fade(name)
	_face(name, top, main, bottom, icon, on)
	_fade = 1.0

func _face(name: String, top: String, main: String, bottom: String, icon: String, on: bool) -> void:
	var r: Rect2 = controls.buttons[name]
	var lit := on or controls.is_held(name)
	_panel(r, lit)
	var w := r.size.x
	var col := Color8(255, 223, 162) if lit else Color8(255, 244, 221)
	var fs := _sz(12.0 * clampf(r.size.y / P(44), 0.8, 1.5))
	if icon != "" and r.size.y > P(38):
		var ik := minf(P(19), r.size.y * 0.36)
		_icon(icon, Vector2(r.get_center().x, r.position.y + r.size.y * 0.33), ik, _c(Color8(255, 223, 162)))
		_text(Vector2(r.position.x, r.position.y + r.size.y * 0.8), main, col, fs, HORIZONTAL_ALIGNMENT_CENTER, w)
		return
	if top != "":
		_text(Vector2(r.position.x, r.position.y + r.size.y * 0.42), top, Color8(247, 207, 139), _sz(10.56), HORIZONTAL_ALIGNMENT_CENTER, w, 0.7)
		_text(Vector2(r.position.x, r.position.y + r.size.y * 0.78), main, col, _sz(12.24), HORIZONTAL_ALIGNMENT_CENTER, w, 0.7)
		return
	_text(Vector2(r.position.x, r.position.y + r.size.y * 0.5 + fs * 0.36), main, col, fs, HORIZONTAL_ALIGNMENT_CENTER, w)
	if bottom != "":
		_text(Vector2(r.position.x, r.position.y + r.size.y - fs * 0.3), bottom, col, fs, HORIZONTAL_ALIGNMENT_CENTER, w)

## 鍵上的線條圖示（舊版 --icon）：lock 四角框中間菱形、part 左右箭頭、free 準星、target 循環箭頭
func _icon(kind: String, c: Vector2, k: float, col: Color) -> void:
	var w := maxf(1.0, k * 0.09)
	var h := k / 2.0
	match kind:
		"lock":
			for d: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var o := c + d * h
				draw_polyline([o - Vector2(d.x * h * 0.45, 0), o, o - Vector2(0, d.y * h * 0.45)], col, w)
			draw_polyline([c + Vector2(0, -h * 0.42), c + Vector2(h * 0.42, 0), c + Vector2(0, h * 0.42), c + Vector2(-h * 0.42, 0), c + Vector2(0, -h * 0.42)], col, w, true)
		"part":
			for row: float in [-0.3, 0.3]:
				var y := c.y + row * k
				var dir := 1.0 if row < 0.0 else -1.0
				draw_line(Vector2(c.x - h, y), Vector2(c.x + h, y), col, w, true)
				var tip := Vector2(c.x + h * dir, y)
				draw_polyline([tip + Vector2(-dir * h * 0.4, -h * 0.35), tip, tip + Vector2(-dir * h * 0.4, h * 0.35)], col, w, true)
		"free":
			draw_arc(c, h * 0.72, 0, TAU, 24, col, w, true)
			for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(c + d * h * 0.38, c + d * h, col, w, true)
			draw_circle(c, w * 0.9, col)
		"target":
			draw_arc(c, h * 0.8, -PI * 0.15, PI * 1.25, 24, col, w, true)
			var tip := c + Vector2(cos(-PI * 0.15), sin(-PI * 0.15)) * h * 0.8
			draw_polyline([tip + Vector2(-h * 0.45, -h * 0.05), tip, tip + Vector2(-h * 0.05, h * 0.45)], col, w, true)
			draw_circle(c, w * 1.1, col)

## 圓形開火鍵（舊版雙圈）：外圈深色陰影、細亮邊，裡面一圈金色是裝填進度（滿圈＝裝填好）
func _round_button(name: String, top: String, main: String, count: String, reload: float, dead: bool) -> void:
	if not controls.buttons.has(name):
		return
	_fade = layout.fade(name)
	var r: Rect2 = controls.buttons[name]
	var c := r.get_center()
	var rad := r.size.x / 2.0
	var held := controls.is_held(name)
	draw_circle(c, rad + P(3), _c(Color8(15, 12, 8, 107)))
	draw_circle(c, rad, _c(Color8(13, 11, 9, 170)))
	draw_circle(c, rad * 0.8, _c(Color8(23, 19, 14, 150) if not held else Color8(70, 54, 28, 190)))
	draw_arc(c, rad - maxf(0.5, P(0.5)), 0, TAU, 64, _c(Color8(255, 240, 203, 178)), maxf(1.0, P(1)), true)
	var ring := rad - P(7)
	var rw := maxf(2.0, P(2.6))
	draw_arc(c, ring, 0, TAU, 64, _c(Color(1, 1, 1, 0.125)), rw, true)
	var ready := 1.0 - clampf(reload, 0.0, 1.0)
	if dead:
		draw_arc(c, ring, 0, TAU, 64, _c(RED), rw, true)
	elif ready > 0.0:
		draw_arc(c, ring, -PI / 2.0, -PI / 2.0 + TAU * ready, 64, _c(Color8(235, 205, 145)), rw, true)
	var w := r.size.x
	var k := rad / P(42)
	_text(Vector2(r.position.x, c.y - P(19) * k + _sz(11.4 * k) * 0.36), top, Color8(239, 203, 139), _sz(11.4 * k), HORIZONTAL_ALIGNMENT_CENTER, w, 2.5 * k)
	_text(Vector2(r.position.x, c.y - P(3) * k + _sz(14.76 * k) * 0.36), main, RED if dead else Color8(255, 245, 220), _sz(14.76 * k), HORIZONTAL_ALIGNMENT_CENTER, w, 1.18 * k)
	_text(Vector2(r.position.x, c.y + P(16) * k + _sz(16.8 * k) * 0.36), count, Color8(255, 245, 220), _sz(16.8 * k), HORIZONTAL_ALIGNMENT_CENTER, w)
	_fade = 1.0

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
		_notes.draw(self)
		if controls.buttons.has("skip"):
			_button("skip", "", "跳過")
		return
	_vignette(s)
	_notes.draw(self)
	if over:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.45))
		_text(Vector2(0, s.y / 2.0 - _u), "座機損毀　作戰目標已經達成" if mission and mission.completed() else "座機損毀　作戰失敗", RED, _fs * 2, HORIZONTAL_ALIGNMENT_CENTER, s.x)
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
	if rig.scope_k > 0.5:              # 推進瞄準鏡過一半才換成鏡框
		_draw_scope(s)
	elif rig.free and _reticle() != 0:      # 自由瞄準：選了歷史分劃就畫在準星上（預設＝只有乾淨的散布圈）
		var small := _sz(8.5)
		ScopeReticle.draw(self, _reticle(), s / 2.0, minf(s.x, s.y) * 0.22, _u, _scope_cfg(s), func(at: Vector2, t: String, fs: int): _text(at, t, TEXT, fs), small)
		if _ranging():
			_text(s / 2.0 + Vector2(minf(s.x, s.y) * 0.16, minf(s.x, s.y) * 0.17), "裝定 %d 公尺" % int(rig.sight_range), YELLOW, _sz(10.5))
	TagMarks.draw(self, combat, view, _u)
	if rig.watch == null:              # 看飛機的時候準星沒有意義，不畫
		_draw_aim(s, player)
	_draw_compass(s)
	# 橫幅
	var cx := s.x / 2.0
	banner_box = Rect2()
	if _banner_t > 0.0:
		var bfs := _sz(10.2)
		var bw := minf(s.x * 0.7, font.get_string_size(_banner, HORIZONTAL_ALIGNMENT_LEFT, -1, bfs).x + P(60))
		var br := Rect2(cx - bw / 2.0, P(62), bw, P(21))
		banner_box = br
		var dk := Color8(17, 15, 10, 222)
		var cl := Color(dk, 0.0)
		draw_polygon([br.position, Vector2(cx, br.position.y), Vector2(cx, br.end.y), Vector2(br.position.x, br.end.y)], [cl, dk, dk, cl])
		draw_polygon([Vector2(cx, br.position.y), Vector2(br.end.x, br.position.y), br.end, Vector2(cx, br.end.y)], [dk, cl, cl, dk])
		_text(Vector2(br.position.x, br.position.y + P(14.5)), _banner, Color8(255, 242, 204), bfs, HORIZONTAL_ALIGNMENT_CENTER, bw, 1.2)
	if controls.buttons.has("map"):
		_draw_minimap(controls.buttons["map"])
	# 左上：任務名稱、作戰目標、擊毀數
	var brief: Rect2 = controls.buttons["brief"]
	var bx := brief.position.x
	_text(Vector2(bx, brief.position.y + P(19)), mission.title if mission and mission.title != "" else str(map.info.get("sn", "")), Color8(255, 244, 220), _sz(15), HORIZONTAL_ALIGNMENT_LEFT, -1, 1.65)
	if mission:
		_text(Vector2(bx, brief.position.y + P(41)), "目標達成　按「撤離」返回基地" if mission.completed() else "作戰目標　%d / %d %s" % [mission.done_count(), mission.objectives.size(), "︿" if brief_open else "﹀"], Color8(241, 206, 142), _sz(11.52), HORIZONTAL_ALIGNMENT_LEFT, -1, 0.8)
	if not brief_open:
		var kx := bx
		_text(Vector2(kx, brief.position.y + P(70)), "擊毀", Color8(255, 242, 215), _sz(11.4), HORIZONTAL_ALIGNMENT_LEFT, -1, 0.46)
		_text(Vector2(kx + P(28), brief.position.y + P(70)), str(kills), Color8(221, 191, 131), _sz(11.4))
	_button("set", "", "設定")
	_flight_button()
	_evac_button()
	# 耐久與速度（舊版：小字標題、大數字加單位、底下一條進度）
	var hull := player.hull()
	var hp := maxf(hull.hp, 0.0) / hull.max_hp
	var kmh := player.vel.length() * 3.6
	_stat(Vector2(cx - P(128), s.y - P(74)), "車體耐久", str(roundi(hp * 100.0)), "%", hp, RED if hp < 0.35 else Color8(255, 244, 220))
	_stat(Vector2(cx + P(44), s.y - P(74)), "行進速度", str(roundi(kmh)), "km/h", clampf(kmh / 40.0, 0.0, 1.0), Color8(255, 244, 220))
	_draw_stick(s)
	# 按鍵
	_button("free", "", "返回" if rig.free else "自由", "", "free", rig.free)
	if controls.buttons.has("rng_up"):
		_button("rng_up", "", "距離 ＋")
		_button("rng_dn", "", "距離 －")
	if controls.buttons.has("scope"):
		_button("scope", "", "退出" if rig.scope else "瞄準鏡")
	if controls.buttons.has("shoulder"):
		_button("shoulder", "", "右肩 ⇄" if rig.shoulder > 0.0 else "左肩 ⇄")
	_button("lock", "", "解鎖" if pilot.targeting.auto or pilot.targeting.foe != null else "鎖定", "", "lock", pilot.targeting.auto)
	_button("part", "", "部位", "", "part")
	_button("target", "", "換目標", "", "target")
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
		if not dead and not editing and not pilot.usable(sl):
			var fixing := pilot.repair.busy(sl.part)
			dead = not fixing
			label = "修理中" if fixing else "停擺"
			count = "%d s" % ceili(pilot.repair.left() if fixing else pilot.repair.patch_left(sl.part))
			_round_button(b, arm, label, count, 1.0, dead)
			continue
		_round_button(b, arm, "損毀" if dead else ("彈盡" if sl.ammo <= 0 else label), count, reload, dead)
	_repair_button()
	_button("shell", "", str(Arsenal.SHELLS[pilot.shell].name))
	var back_names := {"msl": "飛彈", "how": "曲射砲", "rep": "維修背包", "amm": "彈藥背包"}
	if pilot.back != "":
		var state := "%.1f s" % pilot.back_cooldown if pilot.back_cooldown > 0.0 else str(pilot.back_ammo)
		if pilot.back_charge > 0.0:
			state = "進行中 %.1f" % pilot.back_charge
		var usable := pilot.back_alive() and pilot.back_ammo > 0
		if pilot.back == "rep":
			state = "備件 %d" % pilot.repair.spares
		if not pilot.back_alive():
			state = "損毀"
		elif pilot.back_ammo <= 0 and pilot.back_charge <= 0.0:
			state = "用完"
		_button("back", "副武器", "%s　%s" % [back_names.get(pilot.back, pilot.back), state])
		if controls.buttons.has("back"):
			var bk: Rect2 = controls.buttons["back"]
			if not usable and pilot.back_charge <= 0.0:
				draw_rect(bk, Color(0.05, 0.045, 0.04, 0.55 * layout.fade("back")))
			elif pilot.back_progress() < 1.0:
				draw_rect(Rect2(bk.position.x, bk.end.y - P(2), bk.size.x * pilot.back_progress(), P(2)), Color(YELLOW, layout.fade("back")))
	if controls.buttons.has("smoke"):
		_button("smoke", "", "煙幕 %d" % pilot.smoke_left)
	if controls.buttons.has("store"):
		var name := "左手補彈" if pilot.carried == "L" else "右手補彈"
		if pilot.store_charge > 0.0:
			name = "作業中 %.1f" % (3.0 - pilot.store_charge)
		elif pilot.store_target() == null:
			name = "物資待命"
		_button("store", "", name)
	if Game.settings.get("fps", false):
		var fps := Engine.get_frames_per_second()
		_text(Vector2(P(16), s.y - P(6)), "幀數 %d" % roundi(fps), RED if fps < 25.0 else DIM, _sz(9.5))
	_draw_brief()
	if _report_t > 0.3:
		_draw_report(s)

## 「維修」鍵：上面寫備件數、下面寫免費大修要幾秒；修理中寫還要幾秒，再按一次就用備件（battle/repair.gd）
func _repair_button() -> void:
	if not controls.buttons.has("repair"):
		return
	var fix := pilot.repair
	if not fix.working:
		_button("repair", "備件 %d" % fix.spares, "維修" if editing else "維修 %ds" % ceili(fix.estimate()))
		return
	var sec := ceili(fix.left())
	if fix.quick:
		_button("repair", "搶修中", "%d s" % sec, "", "", true)
	elif fix.spares > 0:
		_button("repair", "修理中 %d" % sec, "用備件 %d" % fix.spares, "", "", true)
	else:
		_button("repair", "修理中", "%d s" % sec, "", "", true)

## 按住座機受損圖：每個受損的部位、還剩多少、扣掉哪些性能
func _draw_report(s: Vector2) -> void:
	var rows := pilot.repair.report()
	if rows.is_empty():
		rows = [["手臂與腿沒有損壞", 0]]
	rows.append(["備件　%d／%d 份" % [pilot.repair.spares, pilot.repair.room], 0])
	var size := _sz(11.4)
	var step := size * 1.45
	var w := P(60)
	for r: Array in rows:
		w = maxf(w, font.get_string_size(str(r[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + P(20))
	var h := step * rows.size() + P(10)
	var at := Vector2(clampf(_self_rect.get_center().x - w / 2.0, P(6), s.x - w - P(6)), _self_rect.position.y - h - P(6))
	if at.y < P(6):
		at.y = _self_rect.end.y + P(6)
	var box := Rect2(at, Vector2(w, h))
	draw_rect(box, Color(BG, 0.92))
	draw_rect(box, Color(LINE, 0.6), false, maxf(1.0, P(1)))
	for i in rows.size():
		_text(at + Vector2(P(10), P(5) + step * (i + 0.76)), str(rows[i][0]), [TEXT, TEXT, YELLOW, RED][rows[i][1]], size)

## 上方中央的羅盤（舊版）：每 15 度一個數字（正方位寫北、東北…），每 5 度一根短刻度，中間一個小三角與「000°」
func _draw_compass(s: Vector2) -> void:
	var deg := fposmod(rad_to_deg(rig.orbit), 360.0)
	var cx := s.x / 2.0
	var per := P(2.4)                  # 每度幾像素（舊版每 15 度 36 像素）
	var half := P(162)
	var names := {0: "北", 45: "東北", 90: "東", 135: "東南", 180: "南", 225: "西南", 270: "西", 315: "西北"}
	var tick := Color8(235, 214, 173)
	var lw := maxf(1.0, P(1))
	for a in range(0, 360, 5):
		var off := fposmod(a - deg + 180.0, 360.0) - 180.0
		var x := cx + off * per
		if absf(x - cx) > half:
			continue
		var fade := clampf((half - absf(x - cx)) / P(40), 0.0, 1.0)
		var major := a % 15 == 0
		draw_line(Vector2(x, P(28) if major else P(30)), Vector2(x, P(33)), Color(tick, fade * (0.95 if major else 0.6)), lw)
		if major:
			_text(Vector2(x - P(18), P(23)), str(names.get(a, a)), Color(Color8(255, 244, 220), fade), _sz(12), HORIZONTAL_ALIGNMENT_CENTER, P(36))
	var mk := Vector2(cx, P(34))
	draw_colored_polygon([mk, mk + Vector2(P(4), P(5)), mk + Vector2(-P(4), P(5))], Color8(255, 228, 171))
	var box := Rect2(cx - P(28), P(39), P(56), P(20))
	var dk := Color8(9, 9, 5, 173)
	var cl := Color(dk, 0.0)
	draw_polygon([box.position, Vector2(cx, box.position.y), Vector2(cx, box.end.y), Vector2(box.position.x, box.end.y)], [cl, dk, dk, cl])
	draw_polygon([Vector2(cx, box.position.y), Vector2(box.end.x, box.position.y), box.end, Vector2(cx, box.end.y)], [dk, cl, cl, dk])
	_text(Vector2(box.position.x, box.position.y + P(15)), "%03d°" % (roundi(deg) % 360), Color8(255, 228, 171), _sz(13.92), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 1.1)

## 下方的數值（車體耐久、行進速度）：小字標題、大數字加單位、底下一條 84×3 的進度
func _stat(p: Vector2, title: String, value: String, unit: String, frac: float, col: Color) -> void:
	var w := P(84)
	_text(Vector2(p.x, p.y + P(13)), title, Color8(241, 206, 142), _sz(12), HORIZONTAL_ALIGNMENT_CENTER, w, 1.2)
	var big := _sz(24)
	var small := _sz(12)
	var vw := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var uw := font.get_string_size(unit, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x + P(3)
	var x0 := p.x + (w - vw - uw) / 2.0
	_text(Vector2(x0, p.y + P(43)), value, col, big)
	_text(Vector2(x0 + vw + P(3), p.y + P(43)), unit, Color8(241, 206, 142), small)
	var bar := Rect2(p.x, p.y + P(53), w, maxf(2.0, P(3)))
	draw_rect(bar, Color(1, 1, 1, 0.19))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(frac, 0.0, 1.0), bar.size.y)), Color8(218, 196, 149) if col != RED else RED)

## 撤離鍵（舊版）：左右淡出的深色帶，上下各一條淡金線
func _evac_button() -> void:
	if not controls.buttons.has("evac"):
		return
	_fade = layout.fade("evac")
	var r: Rect2 = controls.buttons["evac"]
	var held := controls.is_held("evac")
	var dk := Color8(60, 48, 26, 200) if held else Color8(24, 21, 16, 170)
	dk = _c(dk)
	var cl := Color(dk, 0.0)
	var cx := r.get_center().x
	draw_polygon([r.position, Vector2(cx, r.position.y), Vector2(cx, r.end.y), Vector2(r.position.x, r.end.y)], [cl, dk, dk, cl])
	draw_polygon([Vector2(cx, r.position.y), Vector2(r.end.x, r.position.y), r.end, Vector2(cx, r.end.y)], [dk, cl, cl, dk])
	var line := _c(Color8(247, 222, 171, 114))
	draw_rect(Rect2(r.position, Vector2(r.size.x, maxf(1.0, P(1)))), line)
	draw_rect(Rect2(Vector2(r.position.x, r.end.y - maxf(1.0, P(1))), Vector2(r.size.x, maxf(1.0, P(1)))), line)
	var fs := _sz(12.6 * clampf(r.size.y / P(36), 0.8, 1.5))
	_text(Vector2(r.position.x + P(2), r.get_center().y + fs * 0.36), "撤離", Color8(255, 244, 220), fs, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 4.0)
	_fade = 1.0

## 「按住看」支援機：字的顏色照飛機還剩多少耐久變（照舊版）
func _flight_button() -> void:
	var f := support.nearest_flight()
	if f == null or not controls.buttons.has("fly"):
		return
	var r: Rect2 = controls.buttons["fly"]
	var left := clampf(f.hp / f.max_hp, 0.0, 1.0)
	_panel(r, controls.is_held("fly"))
	var fs := _sz(12.0)
	_text(Vector2(r.position.x, r.get_center().y + fs * 0.36), "按住看 %s　%d / %d" % [str(Support.KINDS[f.kind].plane), ceili(maxf(f.hp, 0.0)), int(f.max_hp)],
		Color8(255, 123, 102) if left < 0.3 else (Color8(240, 192, 76) if left < 0.6 else Color8(240, 223, 186)), fs, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)

## 搖桿（舊版）：外圈深色環帶加 12 根金色刻度、虛線內圈，中間的握把有小金點；沒按的時候停在左下角
func _draw_stick(s: Vector2) -> void:
	var held := controls.stick.length() > 0.0
	var R := controls.stick_radius
	var rest := Vector2(s.x - P(84) if controls.stick_right else P(84), s.y - P(81))
	var sc := controls.stick_origin if held else rest
	draw_arc(sc, R + P(1), 0, TAU, 64, Color(0, 0, 0, 0.27), maxf(1.0, P(1)), true)
	draw_arc(sc, R * 0.745, 0, TAU, 64, Color8(17, 16, 14, 102), R * 0.51, true)
	draw_circle(sc, R * 0.49, Color8(9, 8, 7, 18))
	draw_arc(sc, R, 0, TAU, 64, Color8(255, 230, 185, 145), maxf(1.0, P(1)), true)
	var gold := Color8(240, 205, 140, 215)
	for i in 12:
		var a := -PI / 2.0 + i * TAU / 12.0
		var d := Vector2(cos(a), sin(a))
		draw_line(sc + d * R * (0.78 if i % 3 == 0 else 0.81), sc + d * R * 0.9, gold, maxf(1.0, P(1.6)), true)
	for i in 36:                         # 虛線內圈
		var a0 := i * TAU / 36.0
		draw_arc(sc, R * 0.6, a0, a0 + TAU / 72.0, 3, Color8(255, 230, 185, 110), maxf(1.0, P(0.8)), true)
	var n := R * 0.44
	var np := sc + controls.stick * R
	draw_circle(np, n + P(3), Color8(30, 24, 18, 119))
	draw_circle(np, n, Color8(19, 18, 14, 189))
	draw_circle(np, n * 0.86, Color8(40, 35, 25, 150))
	draw_arc(np, n * 0.9, 0, TAU, 48, Color8(16, 15, 11, 102), maxf(1.0, P(3)), true)
	draw_arc(np, n, 0, TAU, 48, Color8(255, 231, 175, 201), maxf(1.0, P(1)), true)
	draw_circle(np, maxf(2.0, n * 0.12), Color8(243, 213, 158))

## 展開的作戰目標清單（最後畫，蓋在按鍵上面）
func _draw_brief() -> void:
	if not (brief_open and mission):
		return
	var todo := mission.objectives.filter(func(ob: Mission.Objective): return not ob.done())
	var box := Rect2((controls.buttons["brief"] as Rect2).position.x, (controls.buttons["brief"] as Rect2).position.y + P(48), _u * 16.0, _fs * (1.4 * todo.size() + 2.0))
	draw_rect(box, Color(0.05, 0.045, 0.035, 0.92))
	draw_rect(Rect2(box.position, Vector2(maxf(2.0, _u * 0.12), box.size.y)), YELLOW)
	_text(box.position + Vector2(_u * 0.6, _fs * 1.3), "擊毀 %d" % kills, DIM)
	for i in todo.size():
		_text(box.position + Vector2(_u * 0.6, _fs * (2.7 + i * 1.4)), "・%s　剩 %d" % [todo[i].name, todo[i].left], TEXT)

## 小地圖：整張戰區，白色箭頭是座機，紅點是附近還活著的敵人，灰點是殘骸，金色菱形是還沒完成的作戰目標
## 小地圖上看不看得到這台敵人：46 公尺內，交戰中的小隊放寬到 75 公尺（照舊版），光學觀測與紅外線探照燈再放大；曳光指示標記中的不管多遠都看得到
func on_minimap(u: Unit) -> bool:
	var b := combat.ai.brain(u) if combat.ai else null
	return u.alive and (combat.tagged(u) or u.pos.distance_to(combat.player.pos) < (75.0 if b and b.squad.fighting else 46.0) * pilot.scan)

func _draw_minimap(r: Rect2) -> void:
	_fade = layout.fade("map")
	draw_rect(r.grow(P(3)), _c(Color8(18, 15, 10, 119)))
	draw_rect(r, _c(Color8(12, 11, 9)))
	if _map_tex:
		draw_texture_rect(_map_tex, r, false, _c(Color.WHITE))
	var t := map.terrain_data
	var to_map := func(x: float, z: float) -> Vector2:
		return r.position + Vector2((x - t.ground_origin.x) / t.ground_size.x, 1.0 - (z - t.ground_origin.y) / t.ground_size.y) * r.size
	var player := combat.player
	for u in combat.units:
		if on_minimap(u):
			draw_circle(to_map.call(u.pos.x, u.pos.z), maxf(1.5, _u * 0.12), _c(RED))
			if combat.tagged(u):
				draw_arc(to_map.call(u.pos.x, u.pos.z), maxf(2.5, _u * 0.24), 0, TAU, 16, _c(YELLOW), maxf(1.0, _u * 0.07))
	for w in combat.wrecks:
		if is_instance_valid(w):
			draw_circle(to_map.call(w.pos.x, w.pos.z), maxf(1.2, _u * 0.09), _c(Color(0.55, 0.52, 0.47)))
	if mission:
		for ob in mission.objectives:
			var at := ob.at
			if at != Vector3.INF:
				var q: Vector2 = to_map.call(at.x, at.z)
				var m := maxf(2.5, _u * 0.24)
				draw_colored_polygon([q + Vector2(0, -m), q + Vector2(m, 0), q + Vector2(0, m), q + Vector2(-m, 0)], _c(Color(0.94, 0.75, 0.3)))
	var p: Vector2 = to_map.call(player.pos.x, player.pos.z)
	var a := rig.orbit
	var f := Vector2(sin(a), -cos(a))
	var side := Vector2(-f.y, f.x)
	var k := _u * 0.45
	draw_colored_polygon([p + f * k, p - f * k * 0.7 + side * k * 0.6, p - f * k * 0.7 - side * k * 0.6], _c(Color.WHITE))
	draw_rect(r, _c(Color8(228, 200, 144, 170)), false, maxf(1.0, P(1)))
	_fade = 1.0

## 瞄準鏡的框：中間一個圓是看得到的範圍，圓外壓暗（不是全黑，還看得到介面與周圍的動靜）；十字線留中間一段空白給散布圈；下面寫放大倍率。
## 分劃線有幾種樣式可以換（ui/scope_reticle.gd，系統設定「瞄準鏡分劃」）。
func _draw_scope(s: Vector2) -> void:
	var c := s / 2.0
	var r := minf(s.x, s.y) * 0.46
	var far := s.length()
	var dark := Color(0.02, 0.02, 0.018, 0.82)
	var n := 48
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		draw_polygon([c + d0 * r, c + d1 * r, c + d1 * far, c + d0 * far], [dark, dark, dark, dark])
		draw_polygon([c + d0 * r * 0.9, c + d1 * r * 0.9, c + d1 * r, c + d0 * r], [Color(dark, 0.0), Color(dark, 0.0), dark, dark])
	draw_arc(c, r, 0, TAU, 64, Color(0.05, 0.045, 0.04), maxf(2.0, _u * 0.18))
	var small := _sz(8.5)
	ScopeReticle.draw(self, _reticle(), c, r, _u, _scope_cfg(s), func(at: Vector2, t: String, fs: int): _text(at, t, TEXT, fs), small)
	_text(c + Vector2(r * 0.42, r * 0.5), "%.1f×" % rig.scope_mag, TEXT, _sz(10.5))
	if _ranging():
		_text(c + Vector2(r * 0.42, r * 0.5 + _sz(10.5) * 1.3), "裝定 %d 公尺" % int(rig.sight_range), YELLOW, _sz(10.5))

## 要不要有「瞄準鏡」鍵：在瞄準鏡裡一定有（退出用）；手機、平板在自由瞄準時也有（進去用），電腦用滾輪所以不放（主人 2026-12-22）
func _scope_key() -> bool:
	return rig.scope or (rig.free and TouchControls.touch_device())

## 現在用哪一種瞄準鏡分劃（ui/scope_reticle.gd）
func _reticle() -> int:
	return DevArgs.number("reticle", float(Game.settings.get("scope", 0))) as int

## 自由瞄準（或瞄準鏡）開著、而且選的是要裝定距離的分劃（德式、蘇式）：要顯示「距離＋／－」兩顆鍵
func _ranging() -> bool:
	return rig.free and ScopeReticle.ADJUSTABLE.has(_reticle())

## 給分劃用的數值：每單位正切值幾個像素、裝定的距離、現在這種彈的初速與射程、各彈種（蘇式的各排刻度）
func _scope_cfg(s: Vector2) -> Dictionary:
	var shells := []
	for k: String in ["apds", "ap", "he"]:
		var v := float(Arsenal.SHELLS[k].v)
		shells.append([{"apds": "БП", "ap": "БР", "he": "ОФ"}[k], v, v * Arsenal.SHELL_LIFE])
	shells.append(["ДТ", Arsenal.GATLING_SPEED, Arsenal.GATLING_SPEED * 1.6])
	return {"min_mil": 0.0 if rig.scope else minf(s.x, s.y) * 0.0075, "px": s.y / 2.0 / tan(deg_to_rad(view.camera.fov) / 2.0), "set": minf(rig.sight_range, maxf(Arsenal.ZERO, pilot.reach())), "speed": pilot.muzzle_speed(), "reach": pilot.reach(), "shells": shells}

## 準星（主人 2026-12-22：參考《戰車世界》）。兩種模式都有散布圈：鎖定時畫在鎖定的部位上（外面保留四角框，跑出畫面就貼在邊緣、變紅縮小），
## 自由瞄準時畫在畫面中心。圈的大小＝這一發可能落在多大的範圍（走路、轉砲塔、開火會變大，站穩慢慢縮小）；
## 圈的顏色＝這一發打得穿嗎（綠：會擊穿、黃：不一定、紅：會跳彈、淡金：沒有對到敵人），底下有同樣意思的字；
## 鎖定的目標前面有東西擋著（樹籬、房屋、土坡、殘骸）：圈變灰、字換成「被擋住」，砲彈會撞上的地方畫一個叉，照著它就知道該往哪邊挪；
## 圈外的弧線＝主砲裝填進度（右臂在右半、左臂在左半），旁邊是還要幾秒。
const PEN_COLOR := [Color(0.91, 0.86, 0.75), Color(0.45, 0.86, 0.42), Color(0.95, 0.78, 0.35), Color(0.95, 0.33, 0.25)]
const PEN_TEXT := ["", "可擊穿", "不一定", "會跳彈"]
const BLOCK_COLOR := Color(0.86, 0.86, 0.88)
func _draw_aim(s: Vector2, player: Unit) -> void:
	var c := s / 2.0
	var p := c
	var off := false
	var part := pilot.targeting.part()
	var label := ""
	if rig.free:
		if true:                       # 裝定距離的分劃：瞄準記號往下移了，散布圈跟著（彈著在那裡）
			p.y += ScopeReticle.mark_offset(_reticle(), _scope_cfg(s))
		label = "%d 公尺" % roundi(player.pos.distance_to(pilot.free_point))
		if pilot.free_part:
			label += "　" + pilot.free_part.label
	else:
		if pilot.targeting.foe == null or part == null:
			return
		p = _screen(part.aim_point())
		if not view.is_in_front(part.aim_point()):
			p = c - (p - c).normalized() * s.length()
		var lim := Vector2(s.x * 0.46, s.y * 0.44)
		off = absf(p.x - c.x) > lim.x or absf(p.y - c.y) > lim.y
		p = c + (p - c).clamp(-lim, lim)
		var k := _u * 0.9 * (0.7 if off else 1.0)
		for d: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			draw_polyline([p + d * k + Vector2(-d.x * k * 0.5, 0), p + d * k, p + d * k + Vector2(0, -d.y * k * 0.5)], Color(1, 0.35, 0.25) if off else TEXT, maxf(1.0, _u * 0.1))
		if off:
			return
	var depth := maxf(1.0, view.camera.global_position.distance_to(pilot.aim_now))
	var r := clampf(pilot.spread_radius() * s.y / tan(deg_to_rad(view.camera.fov) / 2.0) / (2.0 * depth), maxf(5.0, _u * 0.55), s.y * 0.3)
	var blocked := not rig.free and pilot.blocked_at.is_finite()
	var col: Color = BLOCK_COLOR if blocked else PEN_COLOR[pilot.pen_hint]
	var dark := Color(0.09, 0.07, 0.06, 0.85)
	if blocked and view.is_in_front(pilot.blocked_at):
		var x := _screen(pilot.blocked_at)
		var h := maxf(4.0, _u * 0.42)
		for pass_: Array in [[dark, maxf(4.0, _u * 0.3)], [Color(0.95, 0.33, 0.25), maxf(1.5, _u * 0.14)]]:
			draw_line(x - Vector2(h, h), x + Vector2(h, h), pass_[0], pass_[1])
			draw_line(x + Vector2(-h, h), x + Vector2(h, -h), pass_[0], pass_[1])
	draw_arc(p, r, 0, TAU, 48, dark, maxf(3.0, _u * 0.22))
	draw_arc(p, r, 0, TAU, 48, col, maxf(1.0, _u * 0.1))
	draw_circle(p, maxf(1.5, _u * 0.09), col)
	var small := _sz(9.5)
	var word := "被擋住" if blocked else str(PEN_TEXT[pilot.pen_hint])
	if word != "":                  # 字後面墊一塊深色：字就在目標旁邊，不墊的話和目標、草地混在一起看不清楚
		var half := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x / 2.0 + small * 0.3
		draw_rect(Rect2(p.x - half, p.y + r + small * 0.38, half * 2.0, small * 1.3), Color(dark, 0.6))
		_text(Vector2(p.x - _u * 4.0, p.y + r + small * 1.35), word, col, small, HORIZONTAL_ALIGNMENT_CENTER, _u * 8.0)
	if label != "":                 # 距離與部位：預設在圈的右邊；有分劃時右邊是提前量的記號，改放到圈的右下方
		_text(p + (Vector2(r + _u * 0.9, _fs * 0.4) if _reticle() == 0 or not rig.free else Vector2(r * 0.7 + _u * 0.6, r + _fs * 1.1)), label, TEXT)
	# 主砲裝填：圈外的弧線從上面往下填滿，旁邊寫還要幾秒
	var wait := 0.0
	for sl in pilot.slots:
		if sl.kind != "can" or sl.part == null or not sl.part.alive or sl.reload <= 0.0:
			continue
		var f := clampf(1.0 - sl.cooldown / sl.reload, 0.0, 1.0)
		if f >= 1.0:
			continue
		wait = maxf(wait, sl.cooldown) if wait <= 0.0 else minf(wait, sl.cooldown)
		var rr := r + maxf(4.0, _u * 0.45)
		var a0 := -PI / 2.0
		var sweep := PI * 0.9 * (1.0 if sl.side < 0.0 else -1.0)      # 右臂（side −1）畫右半邊
		draw_arc(p, rr, a0, a0 + sweep, 24, dark, maxf(3.0, _u * 0.2))
		draw_arc(p, rr, a0, a0 + sweep * f, 24, Color8(255, 210, 74), maxf(1.5, _u * 0.12))
	if wait > 0.0:
		_text(Vector2(p.x - _u * 4.0, p.y - r - _u * 1.0), "裝填 %.1f" % wait, Color8(255, 210, 74), small, HORIZONTAL_ALIGNMENT_CENTER, _u * 8.0)

## 右上角敵機受損圖上面的字（受損圖本身是 _foe_disp）：機名與距離、剛才那一發的結果、瞄準的部位。畫在 _over 上，才會蓋在受損圖上面
func _draw_foe_view(player: Unit) -> void:
	var foe := _foe_view.subject
	if foe == null or not is_instance_valid(foe) or player == null:
		return
	var r := _foe_rect
	var line := maxf(1.0, _u * 0.06)
	_canvas.draw_rect(r, Color(0.84, 0.72, 0.48, 0.6), false, line)
	var title := "%s　%d m" % [str(foe.data.get("name", "")), roundi(foe.pos.distance_to(player.pos))]
	var fs := _sz(11.4)
	var hh := P(20)
	# 機名與距離：距離固定靠右（一直看得到），機名用剩下的寬度，放不下就跑馬燈
	var dist := "%d m" % roundi(foe.pos.distance_to(player.pos))
	var dw := font.get_string_size(dist, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var foe_name := str(foe.data.get("name", ""))
	var nw := minf(font.get_string_size(foe_name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, r.size.x - dw - P(22))
	_canvas.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(minf(r.size.x - 2, nw + dw + P(22)), hh)), Color8(16, 13, 9, 189))
	_marquee(r.position + Vector2(P(5), hh * 0.5 + fs * 0.4), foe_name, Color8(255, 229, 174), fs, nw + 0.5)
	_text(r.position + Vector2(P(5) + nw + P(12), hh * 0.5 + fs * 0.4), dist, Color8(255, 229, 174), fs)
	var h := combat.last_hit
	if not h.is_empty() and h.unit == foe and combat.clock - float(h.at) < 2.5:
		var t := str(h.text)
		var hw := minf(font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, r.size.x - P(12))
		_canvas.draw_rect(Rect2(Vector2(r.position.x + 1, r.end.y - hh - 1), Vector2(hw + P(10), hh)), Color8(16, 13, 9, 189))
		_marquee(Vector2(r.position.x + P(5), r.end.y - hh * 0.5 + fs * 0.4), t, STYLES.get(h.style, TEXT), fs, hw + 0.5)
	var part := pilot.targeting.part() if foe == pilot.targeting.foe else foe.hull()
	if part:
		var pc := roundi(100.0 * maxf(part.hp, 0.0) / part.max_hp)
		var col := Color8(255, 229, 174) if pc > 60 else (YELLOW if pc > 30 else RED)   # 照舊版：滿的時候是淡金色，受損變黃、變紅
		# 瞄準的部位：百分比固定靠右（一直看得到），部位名稱用剩下的寬度，放不下就跑馬燈
		var pct := " %d%%" % pc
		var pw := font.get_string_size(pct, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var t := "%s%s" % ["瞄準 " if foe == pilot.targeting.foe else "", part.label]
		var lw := minf(font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, r.size.x - pw - P(14))
		var tw := lw + pw + P(10)
		var band := Rect2(r.end.x - tw - P(24), r.end.y - P(1), tw + P(24), hh)
		var dk := Color8(12, 10, 7, 218)
		_canvas.draw_polygon([band.position, Vector2(band.end.x, band.position.y), band.end, Vector2(band.position.x, band.end.y)], [Color(dk, 0.0), dk, dk, Color(dk, 0.0)])
		var by := band.position.y + hh * 0.5 + fs * 0.4
		_marquee(Vector2(r.end.x - P(4) - pw - lw, by), t, col, fs, lw + 0.5)
		_text(Vector2(r.end.x - P(4) - pw, by), pct, col, fs)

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
	return layout.tac_rect(s, t.ground_size.x / t.ground_size.y)

## 戰術地圖：整張戰區放大，每 100 公尺一格；紅點是還活著的敵人，金色菱形是還沒完成的作戰目標，黃色箭頭是座機
func _draw_tac_map(s: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.04, 0.04, 0.035, 0.95))
	var r := _tac_rect(s)
	var small := _sz(9.5)
	var px := r.end.x + _u * 2.0
	var line := 0
	if mission:
		_text(Vector2(px, r.position.y + _fs * 1.2), mission.title, YELLOW, _fs * 2)
		_text(Vector2(px, r.position.y + _fs * 3.2), "作戰目標 %d／%d　擊毀 %d" % [mission.done_count(), mission.objectives.size(), kills], TEXT)
		for ob in mission.objectives:
			_text(Vector2(px, r.position.y + _fs * (4.8 + line * 1.2)), "%s %s" % ["◆" if not ob.done() else "－", ob.name] + ("　已完成" if ob.done() else "　剩 %d" % ob.left), DIM if ob.done() else TEXT)
			line += 1
	var y := r.position.y + _fs * 4.8             # 敵情在目標清單右邊，不壓到下面的派機鍵
	if theater:
		for l: Array in TacIntel.lines(combat, theater):
			_text(Vector2(px + _u * 14.0, y), l[0], DIM if l[1] else Color(0.86, 0.72, 0.55), small)
			y += _fs * 1.2
	_text(Vector2(px, r.end.y - _u * 11.8), "友軍支援：選一種、點地圖上的格子、確認派機", DIM, small)
	for key in ["drop", "recon", "bomb", "fix"]:
		var kd: Dictionary = Support.KINDS[key]
		_button("sup_" + key, "", "%s%s %d/%d" % ["● " if order == key else "", str(kd.n), int(support.left[key]), int(kd.quota)])
	var ready := order != "" and order_cell.x >= 0
	_button("sup_go", "", "確認派機　%s → %s" % [str(Support.KINDS[order].n), Support.cell_name(order_cell.x, order_cell.y)] if ready else "確認派機（先選支援與格子）")
	_text(Vector2(px, r.end.y - _u * 4.2), "紅點 敵方　橘點 偵察到的敵方　◆ 作戰目標　▲ 座機　可拖曳、兩指縮放", DIM, small)
	_button("map_close", "", "關閉地圖")
	_button("tac_in", "", "＋")
	_button("tac_out", "", "－")
