class_name Hud
extends Control
## 戰場介面：搖桿、開火鍵、鎖定與部位鍵、羅盤、小地圖、耐久與速度、目標資訊、準星、戰場文字、橫幅、作戰失敗畫面。
## 按鍵擺哪裡由 ui/hud_layout.gd 算（含按鍵配置的預設組與自訂），自訂配置的編輯模式在 ui/layout_editor.gd。
## 全部自己畫（_draw），按鍵範圍交給 input/touch_controls.gd 判斷，這樣多指同時按不會互相干擾。
## 版面單位 u＝螢幕短邊的 1/30（＝舊版 800×360 畫面的 12 像素，P() 換算舊版像素）。
## 長什麼樣子由介面風格決定（系統設定「介面風格」，預設半透明金黑）：面板、按鍵、儀表的畫法在 ui/skin/，羅盤與任務牌在 battle/gauges.gd，小地圖在 mini_map.gd，戰術地圖右欄在 tac_side.gd；
## 這個檔決定「什麼時候畫哪一個、寫什麼字、亮不亮」。
## **右上角的敵人命中螢幕（_draw_foe_view）不能改，選哪種風格都一樣**：主人指定保留原樣，tests/foe-screen.gd 會拿換介面之前的畫面來比。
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
var font: FontFile                # 明體：只剩右上角的敵人命中螢幕用
var face: Font                    # 其他的字，跟著風格換
var _k: UiSkin                   # 儀表板的畫法
var _mini := MiniMap.new()
var mission: Mission
var support: Support
var theater: Theater
var events: BattleEvents          # 隨機事件（補給箱放在哪）
var order := ""                  # 戰術地圖上選了哪種支援
var order_cell := Vector2i(-1, -1)
var _shown_extras := []          # 上次排版時有哪些臨時的鍵
var kills := 0
var over := false
var asking_evac := false         # 正在問要不要撤離

var _u := 20.0
var _fs := 12
var _notes := BattleNotes.new()
var _pointers := Pointers.new()   # 空投物資與敵機的方位提示
var compass_box := Rect2()        # 羅盤佔的位置
var _banner := ""
var _banner_t := 0.0
var banner_box := Rect2()         # 橫幅現在佔的位置，浮在戰場上的字會避開（battle_notes.gd）
var _banner_hold := 0.0          # 這段時間內，次要的橫幅不能蓋掉現在這一則
var _map_tex: ImageTexture
var blackout := 0.0                  # 過場的開頭：整個畫面有多黑（字幕照樣看得到）
var cine := "":                  # 過場中（字幕）：只畫上下黑邊、字幕與跳過鍵
	set(v):
		cine = v
		if is_inside_tree():
			_layout()
var radio := ""                  # 過場中的無線電對話，寫在下面的黑邊裡
## 編輯完成（存檔或取消），要回設定頁
signal edit_done(saved: bool)
var layout := HudLayout.new()
var editor: LayoutEditor         # 正在編輯自訂按鍵配置時才有
var editing := false:
	set(v):
		if v == editing:
			return
		editing = v
		controls.set_process_unhandled_input(not v)      # 編輯時按鍵不作用
		process_mode = Node.PROCESS_MODE_ALWAYS if v else Node.PROCESS_MODE_INHERIT      # 戰鬥中編輯時遊戲是暫停的，介面要照畫、照收觸控
		if v:
			brief_open = false
			map_open = false
			asking_evac = false
			editor = LayoutEditor.new()
			editor.layout = layout
			var now := int(Game.settings.get("layout", 0))
			if editor.work.is_empty() and now >= 1 and now <= 3:      # 還沒編過的那一組：從現在用的配置開始改，畫面不會突然換成別的樣子
				editor.work = HudLayout.as_custom(get_viewport_rect().size, now)
			editor.changed.connect(_layout)
			editor.done.connect(edit_done.emit)
			add_child(editor)
		else:
			editor.queue_free()
			editor = null
			if _sample_box:
				_sample_box.queue_free()
				_sample_box = null
				_sample = null
		_layout()
var _sample_box: SubViewport     # 編輯時沒有鎖定敵人：拿一台範例給敵人命中螢幕顯示，才看得到它在哪、多大
var _sample: Unit
var map_open := false            # 戰術地圖開著
var _page := ""                  # 現在是哪一組按鍵（戰場、戰術地圖、撤離確認…）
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
var key_text := {}                  # 每顆鍵上一次寫的字 [名稱, 數量]（測試看的）
var _fix_total := 0.0               # 這次大修一共要幾秒（畫進度用）
var _report_t := 0.0                # 按住座機受損圖多久了
var _fade := 1.0                    # 正在畫的這顆鍵的不透明度（自訂配置可以調，layout.fade）

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = UiTheme.serif()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
	_tac.events = events
	_tac.mission = mission
	_tac.rig = rig
	_tac.texture = _tac_tex
	_tac.visible = false
	_tac.cell_picked.connect(func(c: Vector2i): order_cell = c)
	restyle()
	_mini.hud = self
	_mini.texture = _map_tex
	add_child(_mini)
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

## 照系統設定選的介面風格換畫法（進戰場時、在戰場的設定裡換風格時）
func restyle() -> void:
	_k = Skins.of("battle", self)
	_k.unit = P(1)
	face = _k.font
	_tac.font = face
	queue_redraw()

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

## 敵人被擊毀：擊毀數加一、出橫幅（寫什麼由 battle/kill_text.gd 決定）。座機被擊毀：留 1.5 秒看它垮下來，再出失敗畫面（照舊版）
func _on_killed(u: Unit, ammo: bool) -> void:
	if u != combat.player:
		if u.by_ally:
			return
		kills += 1
		banner(KillText.banner(u, ammo), true)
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
	if not MessageFilter.shows(text) or (cine != "" and style != "r"):      # 過場中只留紅色的警告（登陸艇中彈），流彈的「未擊穿」不跳出來破壞畫面
		return
	_notes.add(at, text, STYLES.get(style, TEXT), style == "k")
	if MessageFilter.warns(text):
		banner(text)

## 上方的橫幅。minor＝次要的（擊毀敵人），不會蓋掉剛出現的警告或任務訊息
func banner(text: String, minor := false) -> void:
	if not MessageFilter.shows(text) or (minor and _banner_hold > 0.0):
		return
	_banner = text
	_banner_t = 4.0
	_banner_hold = 0.0 if minor else 2.5

## 只有這一刻才有的鍵（位置在 hud_layout.gd）；和上次排版時不一樣就重排
func _extras() -> Array:
	if editing:
		return ["repair", "smoke", "charge", "reload"]       # 編輯時：能搬的全部擺出來，不能搬的臨時鍵都收起來
	var extra := []
	if not brief_open:             # 展開作戰目標時，那個位置讓給清單
		extra.append("set")
	if support.nearest_flight() != null:
		extra.append("fly")
	if pilot.unit.alive:
		extra.append("smoke")
	if pilot.unit.alive:
		extra.append("repair")
		extra.append("charge")
	if pilot.unit.alive and pilot.has_clip():
		extra.append("reload")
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
	controls.cancel_radius = layout.p(24)
	layout.battle(s, extra, 4 if editing else which, editor.work if editing else Game.custom(which - 4), editing)
	_u = layout.u
	_fs = layout.fs
	_k.unit = P(1)
	var mr: Rect2 = layout.buttons.get("map", Rect2())
	_mini.position = mr.position
	_mini.size = mr.size
	_foe_rect = layout.foe_rect
	_self_rect = layout.self_rect
	controls.stick_radius = P(52)                  # 舊版搖桿 104 像素寬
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
	var page := "map" if map_open else ("evac" if asking_evac else ("cine" if cine != "" else ("over" if over else "")))
	if page != _page:                              # 整組按鍵換掉了：連點的第二下不要落在新的按鍵上
		_page = page
		controls.swapped()
	controls.buttons = layout.buttons
	controls.touch = layout.touch
	_self_disp.modulate.a = 0.65 * layout.fade("self_view")
	_foe_disp.modulate.a = layout.fade("foe_view")
	_over.modulate.a = layout.fade("foe_view")

func _process(dt: float) -> void:
	if get_tree().paused:            # 戰鬥中編輯按鍵：訊息停在原本的樣子
		dt = 0.0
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
	_mini.visible = shown and _mini.size.x > 0.0
	_mini.modulate.a = layout.fade("map")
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
	if who == null and editing:
		who = _sample_foe(player)
	if who == null and DevArgs.has("foeview"):      # 開發用：--foeview 沒鎖定也顯示最近的敵人（拍受損圖用）
		for u in combat.units:
			if u != player and u.alive and (who == null or u.pos.distance_to(player.pos) < who.pos.distance_to(player.pos)):
				who = u
	_foe_view.viewer = player
	_foe_view.show_unit(who)
	if not h.is_empty() and h.unit == who and float(h.at) != _last_hit_at and h.has("pos"):   # 新的一發打中它：命中點閃光
		_last_hit_at = float(h.at)
		_foe_view.flash(h.pos)

## 編輯按鍵配置時給敵人命中螢幕看的範例：放在自己的小世界裡，戰場上看不到、也打不到
func _sample_foe(player: Unit) -> Unit:
	if _sample == null:
		_sample_box = SubViewport.new()
		_sample_box.own_world_3d = true
		_sample_box.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_sample_box.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(_sample_box)
		_sample = UnitCatalog.make("grabwaechter")
		_sample_box.add_child(_sample)
		_sample.pos = player.pos + Vector3(12, 0, 32)
	return _sample

## 舊版 800×360 畫面上的 v 個 CSS 像素
func P(v: float) -> float:
	return v * _u / 12.0

## 照正在畫的這顆鍵的不透明度調淡
func _c(c: Color) -> Color:
	return Color(c, c.a * _fade)

## 一行字（底下壓一層淡淡的陰影，照舊版 text-shadow）
func _text(p: Vector2, t: String, color := TEXT, size := 0, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var fs := size if size > 0 else _fs
	var f: Font = font if _canvas == _over else face      # 敵人命中螢幕維持明體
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

## 一顆鍵：圓的或方的由 HudLayout.ROUND 決定。on＝開著（綠燈色），off＝現在不能用，progress 0～1＝進行到哪
func _button(name: String, icon: String, label: String, count := "", on := false, off := false, progress := -1.0, kind := "") -> void:
	if not controls.buttons.has(name):
		return                         # 自訂配置裡被隱藏的鍵
	key_text[name] = [label, count]
	_k.fade = layout.fade(name)
	var r: Rect2 = controls.buttons[name]
	var state := "on" if on else ("dn" if controls.is_held(name) else "")
	if HudLayout.ROUND.has(name):
		_k.round_key(r, icon, label, count, state, off, progress)
	else:
		_k.plate_key(r, icon, label, state, off, kind, count, progress)
	_k.fade = 1.0

func _screen(world: Vector3) -> Vector2:
	return view.to_screen(world)

func _draw() -> void:
	var s := get_viewport_rect().size
	var player := combat.player
	if player == null:
		return
	if cine != "":
		if blackout > 0.0:
			draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, blackout))
		draw_rect(Rect2(0, 0, s.x, s.y * 0.11), Color.BLACK)
		draw_rect(Rect2(0, s.y * 0.89, s.x, s.y * 0.11), Color.BLACK)
		_text(Vector2(_u * 2.0, s.y * 0.89 - _u * 2.4), cine, YELLOW, _fs * 2)
		if mission and cine != " ":
			_text(Vector2(_u * 2.0, s.y * 0.89 - _u * 0.8), mission.title, TEXT)
		if _banner_t > 0.0:
			_text(Vector2(0, s.y * 0.11 + _fs * 1.8), _banner, YELLOW, _fs, HORIZONTAL_ALIGNMENT_CENTER, s.x)
		_text(Vector2(0, s.y * 0.945 + _fs * 0.4), radio, TEXT, _fs, HORIZONTAL_ALIGNMENT_CENTER, s.x)
		_notes.draw(self)
		if controls.buttons.has("skip"):
			_button("skip", "skip", "跳過")
		return
	_vignette(s)
	_notes.draw(self)
	if over:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.55))
		var saved := mission and mission.completed()
		_k.dialog(layout.dialog(s), "skull", "座機損毀", "作戰目標已經達成，這場算作戰勝利。" if saved else "作戰失敗。擊毀與已完成目標的補給券會保留，拿不到任務獎勵。", _k.bad)
		_button("again", "exit", "返回基地")
		return
	if asking_evac:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.55))
		var all_done := mission != null and mission.completed()
		var blocked := evac_blocked()
		_k.dialog(layout.dialog(s), "evac", "呼叫撤離", "附近還有交戰中的敵人，回收機無法降落。先脫離接觸，60 公尺內不能有交戰中的敵人。" if blocked else ("作戰目標已全部完成，撤離後就是作戰勝利，並獲得任務獎勵。" if all_done else "作戰目標還沒全部完成，現在撤離拿不到任務獎勵。擊毀與已完成目標的補給券會保留。"),
			_k.hot, _k.bad if blocked else _k.main)
		_button("evac_yes", "evac", "現在不能撤離" if blocked else "撤離返回基地", "", false, blocked, -1.0, "" if blocked else "red")
		_button("evac_no", "close", "取消")
		return
	if map_open:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.03, 0.032, 0.033, 0.94))
		_k.plate("map", _tac_rect(s).grow(P(6)))
		TacSide.draw(self, _k)
		return
	if editing:
		pass                           # 編輯按鍵配置：準星、分劃、標記、橫幅都不畫，免得擋住要搬的東西
	elif rig.scope_k > 0.5:            # 推進瞄準鏡過一半才換成鏡框
		_draw_scope(s)
	elif rig.free and _reticle() != 0:      # 自由瞄準：選了歷史分劃就畫在準星上（預設＝只有乾淨的散布圈）
		var small := _sz(8.5)
		ScopeReticle.draw(self, _reticle(), s / 2.0, minf(s.x, s.y) * 0.22, _u, _scope_cfg(s), func(at: Vector2, t: String, fs: int): _text(at, t, TEXT, fs), small)
		if _ranging():
			_text(s / 2.0 + Vector2(minf(s.x, s.y) * 0.16, minf(s.x, s.y) * 0.17), "裝定 %d 公尺" % int(rig.sight_range), YELLOW, _sz(10.5))
	if not editing:
		TagMarks.draw(self, combat, view, _u)
	if rig.watch == null and not editing:              # 看飛機的時候準星沒有意義，不畫
		_draw_aim(s, player)
	# 羅盤：左邊讓開任務牌、右邊讓開敵人命中螢幕
	var cx := s.x / 2.0
	var brief: Rect2 = controls.buttons["brief"]
	var foe_left := _foe_rect.position.x if _foe_rect.end.x > cx and _foe_rect.position.y < P(60) else s.x
	var span := clampf(minf(cx - brief.end.x, foe_left - cx) - P(14), P(46), P(128))
	compass_box = Rect2(cx - span - P(6), P(6), span * 2.0 + P(12), P(52))
	Gauges.compass(_k, cx, span, MapGeo.heading(rig.orbit))
	# 橫幅
	banner_box = Rect2()
	if _banner_t > 0.0 and not editing:
		var bw := minf(s.x * 0.7, _k.width(_banner, 10.6) + P(44))
		var by := layout.goals(s, mission.objectives.size()).end.y + P(3) if brief_open and mission else P(60)
		banner_box = Rect2(cx - bw / 2.0, by, bw, P(24))
		_k.fade = clampf(_banner_t * 2.0, 0.0, 1.0)
		_k.plate("banner", banner_box)
		_k.text(banner_box.get_center() - Vector2(0, P(1)), _banner, 10.6, _k.hot, HORIZONTAL_ALIGNMENT_CENTER, bw - P(20))
		_k.fade = 1.0
	if controls.buttons.has("map"):
		_k.fade = layout.fade("map")
		_k.plate("map", (controls.buttons["map"] as Rect2).grow(P(5)))
		_k.fade = 1.0
	Gauges.brief(_k, brief, mission.title if mission and mission.title != "" else str(map.info.get("sn", "")), mission, kills, brief_open)
	_button("set", "set", "")
	_flight_button()
	_button("evac", "evac", "撤離", "", false, false, -1.0, "red")
	# 兩個圓儀表：車體耐久、行進速度
	var hull := player.hull()
	var hp := maxf(hull.hp, 0.0) / hull.max_hp
	var kmh := player.vel.length() * 3.6
	_k.dial(layout.gauges[0], "車體耐久", str(roundi(hp * 100.0)), "%", hp, true, hp < 0.35)
	_k.dial(layout.gauges[1], "行進速度", str(roundi(kmh)), "km/h", kmh / 40.0)
	_k.stick(_stick_at(s), controls.stick_radius, controls.stick)
	# 按鍵
	_button("free", "exit" if rig.free else "free", "返回" if rig.free else "自由", "", rig.free)
	_button("rng_up", "plus", "距離")
	_button("rng_dn", "minus", "距離")
	_button("scope", "exit" if rig.scope else "scope", "退出" if rig.scope else "瞄準鏡")
	_button("shoulder", "swap", "右肩" if rig.shoulder > 0.0 else "左肩")
	_button("lock", "aim", "解鎖" if pilot.targeting.auto or pilot.targeting.foe != null else "鎖定", "", pilot.targeting.auto)
	_button("part", "part", "部位")
	_button("target", "next", "換目標")
	_fire_keys()
	_repair_button()
	_charge_button()
	_button("shell", {"ap": "ap", "he": "fB", "apds": "fA"}[pilot.shell], str(Arsenal.SHELLS[pilot.shell].name), "", false, not editing and not pilot.slots.any(func(q) -> bool: return q.kind == "can" and q.loader == null))
	_reload_button()
	_back_button()
	if controls.buttons.has("smoke"):
		_button("smoke", "smoke", "煙幕", str(pilot.smoke_left), false, pilot.smoke_left <= 0 and not editing)
	if controls.buttons.has("store"):
		var name := "左手補彈" if pilot.carried == "L" else "右手補彈"
		if pilot.store_charge > 0.0:
			name = "作業中 %.1f" % (3.0 - pilot.store_charge)
		elif pilot.store_target() == null:
			name = "物資待命"
		_button("store", "crate", name, "", false, pilot.store_target() == null, pilot.store_charge / 3.0 if pilot.store_charge > 0.0 else -1.0)
	if rig.watch == null and not editing:      # 看飛機的時候鏡頭朝向別的地方，方位會誤導
		_pointers.draw(self, get_process_delta_time())
	if Game.settings.get("fps", false):
		var fps := Engine.get_frames_per_second()
		_text(Vector2(P(16), s.y - P(6)), "幀數 %d" % roundi(fps), RED if fps < 25.0 else DIM, _sz(9.5))
	if brief_open and mission:         # 展開的作戰目標清單最後畫，蓋在按鍵上面
		Gauges.goals(_k, layout.goals(s, mission.objectives.size()), mission)
	if _report_t > 0.3:
		_draw_report(s)

## 搖桿現在畫在哪：按著時在手指按下的地方，放開回到固定位置
func _stick_at(s: Vector2) -> Vector2:
	return controls.stick_origin if controls.stick.length() > 0.0 else Vector2(s.x - P(84) if controls.stick_right else P(84), s.y - P(81))

func stick_box() -> Rect2:
	var r := Vector2.ONE * controls.stick_radius * 1.1
	return Rect2(_stick_at(get_viewport_rect().size) - r, r * 2.0)

## 兩顆開火鍵：主砲是紅的，機砲與火箭是黑的（兩臂都沒有主砲時，右臂那顆紅）
func _fire_keys() -> void:
	var cannon := pilot.slots.any(func(q) -> bool: return q.kind == "can")
	for sl in pilot.slots:
		var b := pilot.button_of(sl)
		if not controls.buttons.has(b):
			continue
		var dead := sl.part == null or not sl.part.alive
		var label := {"can": "88 長砲" if sl.long else "主砲", "gat": "機砲", "rkt": "火箭", "sct": "霰彈", "flm": "噴火", "pil": "打樁"}.get(sl.kind, sl.kind) as String
		var count := str(int(sl.shells.get(pilot.shell, 0))) if sl.kind == "can" else str(sl.ammo)
		var ready := 1.0 if PlayerControl.holds(sl.kind) else 1.0 - clampf(sl.cooldown / pilot.reload_time(sl), 0.0, 1.0)
		if sl.loader != null:
			label = str(Arsenal.T025[sl.t025].name)
			if sl.loader.is_refilling():
				label = "補彈中"
				count = "%d 秒" % ceili(sl.loader.refill_left())
			else:
				count = "%d／%d" % [sl.loader.clip, maxi(0, sl.ammo - sl.loader.clip)]
		elif sl.kind == "sct":                  # 轉輪裡幾發／還有幾發
			count = "%d／%d" % [sl.drum, sl.ammo - sl.drum]
		elif sl.kind == "flm":
			count = "%d%%" % ceili(sl.ammo * 100.0 / float(pilot.loadout.capacity("flm")))
		var mode := "dn" if controls.is_held(b) else ""
		if controls.is_cancelling(b):
			label = "取消"
		elif controls.is_held(b) and not dead and sl.ammo > 0 and (sl.loader == null or not sl.loader.is_refilling()):
			label = {"gat": "連射", "flm": "噴射"}.get(sl.kind, "放開射擊" if TouchControls.fires_on_release() and not controls.is_keyed(b) else label)
		if dead or sl.ammo <= 0:
			label = "損毀" if dead else "彈盡"
			mode = "off"
		elif sl.loader != null and sl.loader.is_refilling():
			mode = "off"
		elif not editing and pilot.demolition.working and sl.part.works() and not pilot.repair.busy(sl.part):
			label = "裝炸藥中"
			ready = 0.0
		elif not editing and not pilot.usable(sl):
			var fixing := pilot.repair.busy(sl.part)
			label = "修理中" if fixing else "停擺"
			count = "%d 秒" % ceili(pilot.repair.left() if fixing else pilot.repair.patch_left(sl.part))
			mode = "" if fixing else "off"
			ready = 0.0
		_k.fade = layout.fade(b)
		_k.fire_key(controls.buttons[b], sl.kind == "can" or (not cannon and sl.arm == "R"), "右臂" if sl.arm == "R" else "左臂",
			{"can": "shells", "gat": "gun", "rkt": "rkt", "sct": "sct", "flm": "flm", "pil": "pil"}.get(sl.kind, "shells"), label, count, ready, mode)
		_k.fade = 1.0

## 「裝彈」鍵：手臂上有彈夾或轉輪才出現。滿的時候是暗的，補的時候跑進度與倒數
func _reload_button() -> void:
	if not controls.buttons.has("reload"):
		return
	var left := 0.0
	var done := -1.0
	for sl in pilot.slots:
		if sl.loader and sl.loader.is_refilling() and pilot.usable(sl) and sl.loader.refill_left() > left:
			left = sl.loader.refill_left()
			done = 1.0 - left / maxf(0.1, sl.loader.refill_time())
	_button("reload", "reload", "裝彈", "%d 秒" % ceili(left) if left > 0.0 else "", left > 0.0, left <= 0.0 and not editing and not pilot.can_reload(), done)

## 背部掛載（飛彈、曲射砲、維修背包、彈藥背包）
func _back_button() -> void:
	if pilot.back == "":
		return
	var names := {"msl": ["msl", "飛彈"], "how": ["how", "曲射砲"], "mrl": ["mrl", "多管火箭"], "rep": ["tools", "備件"], "amm": ["reserve", "補彈"]}
	var it: Array = names.get(pilot.back, ["more", pilot.back])
	var state := "%.1f 秒" % pilot.back_cooldown if pilot.back_cooldown > 0.0 else str(pilot.back_ammo)
	if pilot.back_charge > 0.0:
		state = "%.1f 秒" % pilot.back_charge
	if pilot.back == "rep":
		state = str(pilot.repair.spares)
	var off := pilot.back_charge <= 0.0 and not (pilot.back_alive() and pilot.back_ammo > 0)
	if not pilot.back_alive():
		var stuck := pilot.back_parts().filter(func(p: Part) -> bool: return p.alive)
		if stuck.any(pilot.repair.busy):
			state = "%d 秒" % ceili(pilot.repair.left())
		else:
			state = "停擺 %d 秒" % ceili(stuck.map(pilot.repair.patch_left).min()) if not stuck.is_empty() else "損毀"
	elif off:
		state = "用完"
	_button("back", it[0], it[1], state, false, off, pilot.back_progress() if not off else -1.0)

## 「維修」鍵：點一下是免費大修，按住才用備件（battle/repair.gd）。備件剩幾份永遠寫在下面那一行；上面那一行寫要修幾秒、還剩幾秒；沒有東西要修是暗的
func _repair_button() -> void:
	if not controls.buttons.has("repair"):
		return
	var fix := pilot.repair
	var have := "備件 %d" % fix.spares
	if fix.holding() > 0.0:
		_button("repair", "tools", "用備件", have, true, false, fix.holding())
	elif fix.working:
		_fix_total = maxf(_fix_total, fix.left())
		_button("repair", "tools", "%s %d 秒" % ["搶修" if fix.quick else "修理", ceili(fix.left())], have, true, false, 1.0 - fix.left() / maxf(0.1, _fix_total))
	else:
		_fix_total = 0.0
		var label := "維修"
		if fix.active() and not editing:
			label = "按住維修" if fix.hull_only() else "維修 %d 秒" % ceili(fix.estimate())
		_button("repair", "tools", label, have, false, not editing and not fix.active())

## 「爆破」鍵（battle/demolition.gd）：站在工事旁邊才出現，寫剩幾份；裝的時候跑進度；裝好之後改成倒數，提醒退開
func _charge_button() -> void:
	if not controls.buttons.has("charge"):
		return
	var d := pilot.demolition
	if d.working:
		_button("charge", "charge", "安裝中", "%d 秒" % ceili(d.left_time()), true, false, 1.0 - d.left_time() / Demolition.TIME)
	elif d.fuse() > 0.0:
		_button("charge", "charge", "快退開", "%d 秒" % ceili(d.fuse()), true, false, d.fuse() / Demolition.FUSE, "red")
	else:
		_button("charge", "charge", "爆破", "剩 %d" % d.left, false, not editing and (d.left <= 0 or d.target() == null or d.in_front(d.target())))

## 按住座機受損圖：每個受損的部位、還剩多少、扣掉哪些性能
func _draw_report(s: Vector2) -> void:
	var rows := pilot.repair.report()
	if rows.is_empty():
		rows = [["手臂、腿、背部沒有損壞", 0]]
	rows.append(["備件　%d／%d 份%s" % [pilot.repair.spares, pilot.repair.room, "　另有一份用到一半" if pilot.repair.opened() else ""], 0])
	var step := P(17)
	var w := P(60)
	for r: Array in rows:
		w = maxf(w, _k.width(str(r[0]), 10.8) + P(34))
	var h := step * rows.size() + P(16)
	var at := Vector2(clampf(_self_rect.get_center().x - w / 2.0, P(6), s.x - w - P(6)), _self_rect.position.y - h - P(6))
	if at.y < P(6):
		at.y = _self_rect.end.y + P(6)
	_k.plate("panel", Rect2(at, Vector2(w, h)))
	for i in rows.size():
		var y := at.y + P(6) + step * (i + 0.5)
		_k.lamp(Vector2(at.x + P(12), y), P(8), ["", "g", "y", "r"][rows[i][1]])
		_k.text(Vector2(at.x + P(22), y), str(rows[i][0]), 10.8, [_k.main, _k.main, _k.hot, _k.bad][rows[i][1]])

## 「按住看」支援機：下緣一條是飛機還剩多少耐久
func _flight_button() -> void:
	var f := support.nearest_flight()
	if f != null:
		_button("fly", "plane", "按住看%s" % str(Support.KINDS[f.kind].plane), "", false, false, clampf(f.hp / f.max_hp, 0.0, 1.0))

## 小地圖上看不看得到這台敵人（規則在 battle/mini_map.gd）
func on_minimap(u: Unit) -> bool:
	return _mini.shows(u)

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
## 圈的顏色＝這一發打得穿嗎（綠：會擊穿、黃：不一定、紅：打不穿、淡金：沒有對到敵人），底下有同樣意思的字；
## 鎖定的目標前面有東西擋著（樹籬、房屋、土坡、殘骸）：圈變灰、字換成「被擋住」，砲彈會撞上的地方畫一個叉，照著它就知道該往哪邊挪；
## 圈外的弧線＝主砲（霰彈砲、打樁機）裝填進度（右臂在右半、左臂在左半），旁邊是還要幾秒。
## 打不穿分成三種（battle/pierce.gd）：會跳彈（擦過去）、角度太斜（打正就穿得過）、無法擊穿（換位置、換彈種或改打弱點）。
const PEN_RED := Color(0.95, 0.33, 0.25)
const PEN_COLOR := [Color(0.91, 0.86, 0.75), Color(0.45, 0.86, 0.42), Color(0.95, 0.78, 0.35), PEN_RED, PEN_RED, PEN_RED]
const PEN_TEXT := ["", "可擊穿", "不一定", "會跳彈", "角度太斜", "無法擊穿"]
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
		var aim := pilot.targeting.aim_point()
		p = _screen(aim)
		if not view.is_in_front(aim):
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
	var use := pilot.slot_in_use()
	if not blocked and use and use.kind == "flm" and pilot.pen_hint > 0:      # 噴火器不看穿深
		word = "燒得到" if pilot.pen_hint == 1 else "燒不動"
	if word != "":                  # 字後面墊一塊深色：字就在目標旁邊，不墊的話和目標、草地混在一起看不清楚
		var half := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x / 2.0 + small * 0.3
		draw_rect(Rect2(p.x - half, p.y + r + small * 0.38, half * 2.0, small * 1.3), Color(dark, 0.6))
		_text(Vector2(p.x - _u * 4.0, p.y + r + small * 1.35), word, col, small, HORIZONTAL_ALIGNMENT_CENTER, _u * 8.0)
	var tip := "" if rig.free or pilot.demolition.fuse() > 0.0 else _bunker_tip()
	if tip != "":
		var y := p.y + r + small * 2.75
		var tw := font.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x / 2.0 + small * 0.3
		draw_rect(Rect2(p.x - tw, y - small * 0.97, tw * 2.0, small * 1.3), Color(dark, 0.6))
		_text(Vector2(p.x - tw, y), tip, TEXT, small, HORIZONTAL_ALIGNMENT_CENTER, tw * 2.0)
	if label != "":                 # 距離與部位：預設在圈的右邊；有分劃時右邊是提前量的記號，改放到圈的右下方
		_text(p + (Vector2(r + _u * 0.9, _fs * 0.4) if _reticle() == 0 or not rig.free else Vector2(r * 0.7 + _u * 0.6, r + _fs * 1.1)), label, TEXT)
	# 主砲裝填：圈外的弧線從上面往下填滿，旁邊寫還要幾秒
	var wait := 0.0
	for sl in pilot.slots:
		if not sl.kind in ["can", "sct", "pil"] or sl.part == null or not sl.part.alive or sl.reload <= 0.0:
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

## 瞄著打不穿的工事，而且從這裡看不到弱點；或是正在打擋在弱點前面的裝甲：告訴玩家怎麼打比較快。不必提醒就回傳空的
func _bunker_tip() -> String:
	var t := pilot.targeting
	var charges := pilot.demolition.left > 0
	if t.no_spot and t.part_key == "hull":
		if pilot.pen_hint == 1:
			return "打得穿但很耗彈　可以貼牆爆破" if charges else "打得穿但很耗彈"
		return "看不到弱點　換位置，或貼牆爆破" if charges else "看不到弱點　換個位置"
	if charges and t.foe != null and is_instance_valid(t.foe) and Spec.role(t.foe, t.part_key) == "door":
		return "裝甲很厚很耗彈　可以貼牆爆破"
	return ""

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

## 畫面四周壓暗：儀表自己有底板，下緣只要淡淡一層；上緣照舊（敵人命中螢幕下面那條字是疊在這層上的，不能動）
func _vignette(s: Vector2) -> void:
	var dark := Color(0.035, 0.035, 0.03)
	var clear := Color(dark, 0.0)
	draw_polygon([Vector2(0, s.y), Vector2(s.x, s.y), Vector2(s.x, s.y * 0.73), Vector2(0, s.y * 0.73)], [Color(dark, _k.gloom), Color(dark, _k.gloom), clear, clear])
	draw_polygon([Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, s.y * 0.28), Vector2(0, s.y * 0.28)], [Color(dark, 0.71), Color(dark, 0.71), clear, clear])

func _tac_rect(s: Vector2) -> Rect2:
	var t := map.terrain_data
	return layout.tac_rect(s, t.ground_size.x / t.ground_size.y)
