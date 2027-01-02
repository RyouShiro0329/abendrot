class_name SettingsPage
extends RefCounted
## 系統設定的內容（照舊版 #set）：一列一列的選項，改了立刻存檔。選單的「系統設定」與戰場裡的「設定」鍵共用這一份。
##   選單（ui/menu.gd）：整頁面板，左邊畫面預覽，下面儲存、還原預設、關閉。
##   戰場（ui/battle_settings.gd）：遊戲暫停，面板只佔右邊，左邊直接看得到戰場的變化；要回基地才能做的項目不列；編輯按鍵配置就在當下的戰場上改。
## m＝借排版小工具的頁面（CssPage），另外要有 reload()（重排並停在原本捲到的位置）與 close_settings()。

var m: CssPage
var in_battle := false
var keys := KeymapPage.new(self)      # 電腦的自訂按鍵，開著時蓋掉整頁（ui/keymap_page.gd）
var notice := ""                 # 下一次重排時標題旁邊要提示的訊息

func _init(host: CssPage, battle := false) -> void:
	m = host
	in_battle = battle

## 整頁（選單）
func build() -> void:
	if keys.open:
		keys.build()
		return
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	m._put(dim, 0, 0, m._s.x, m._s.y)
	var gap := m.P(9)
	var w := m._s.x - gap * 2
	var frame := m._panel(gap, gap, w, m._s.y - gap * 2, "deep")
	var head := _title(frame, w)
	var edit := m._box_button("編輯按鍵配置", m.edit_layout.bind(edit_slot()), true, true, 12.48, 1.25)
	m._put(edit, w - m.P(120), m.P(8), m.P(108), m.P(38), head)
	# 左：畫面預覽
	var pv_w := (w - m.P(24)) * 0.42
	var pv := SettingsPreview.new()
	m._put(pv, m.P(12), m.P(96), pv_w, pv_w * 0.46)
	pv.position += frame.position
	_tag("預覽：切換畫面選項會即時改變", m.P(16) + gap, m.P(97) + gap)
	# 右：一列一列的設定
	_rows(m._scroll(pv_w + m.P(24), m.P(62), w - pv_w - m.P(36), m._s.y - gap * 2 - m.P(62) - m.P(62), 0.0, frame))
	# 下：儲存、還原預設、關閉
	var foot := m._panel(0, frame.size.y - m.P(62), w, m.P(62), "deep", frame)
	var fw := w - m.P(24)
	m._put(m._box_button("儲存", m.close_settings, true, true, 13.2), m.P(12), m.P(10), fw * 0.4, m.P(44), foot)
	m._put(m._box_button("還原預設", _reset, false, true, 13.2), m.P(12) + fw * 0.4 + m.P(8), m.P(10), fw * 0.3 - m.P(8), m.P(44), foot)
	m._put(m._box_button("關閉", m.close_settings, false, true, 13.2), m.P(12) + fw * 0.7 + m.P(8), m.P(10), fw * 0.3 - m.P(8), m.P(44), foot)

## 只佔右邊的面板（戰場）
func build_side() -> void:
	if keys.open:
		keys.build()
		return
	var gap := m.P(9)
	var x := m._s.x * 0.42
	var w := m._s.x - x - gap
	var frame := m._panel(x, gap, w, m._s.y - gap * 2, "deep")
	_title(frame, w)
	_rows(m._scroll(m.P(12), m.P(62), w - m.P(24), frame.size.y - m.P(62) - m.P(62), 0.0, frame))
	var foot := m._panel(0, frame.size.y - m.P(62), w, m.P(62), "deep", frame)
	var fw := w - m.P(24)
	m._put(m._box_button("繼續作戰", m.close_settings, true, true, 13.2), m.P(12), m.P(10), fw * 0.4, m.P(44), foot)
	m._put(m._box_button("編輯按鍵", m.edit_layout.bind(edit_slot()), false, true, 13.2), m.P(12) + fw * 0.4 + m.P(8), m.P(10), fw * 0.3 - m.P(8), m.P(44), foot)
	m._put(m._box_button("還原預設", _reset, false, true, 13.2), m.P(12) + fw * 0.7 + m.P(8), m.P(10), fw * 0.3 - m.P(8), m.P(44), foot)
	_tag("遊戲暫停中　畫面選項會直接套用在這裡", gap, gap)

## 「編輯按鍵配置」要編哪一組：正在用自訂的就編那一組，否則找還沒編過的（從現在用的配置開始改），都編過了就編第一組
static func edit_slot() -> int:
	var now := int(Game.settings.get("layout", 0))
	if now >= 4:
		return now - 4
	for i in 3:
		if Game.custom(i).is_empty():
			return i
	return 0

func _title(frame: Control, w: float) -> Control:
	var head := m._panel(0, 0, w, m.P(54), "deep", frame)
	m._put(m._txt("設定", 15.84, m.k.accent, 2.53), m.P(12), m.P(15), m.P(60), m.P(24), head)
	var note := notice if notice != "" else "變更會立刻儲存　　版本 %s" % Release.text()
	notice = ""
	m._put(m._txt(note, 13.2, m.k.soft), m.P(62), m.P(17), w * 0.6, m.P(20), head)
	return head

func _tag(text: String, x: float, y: float) -> void:
	var tag := m._txt(text, 13.2, m.k.soft)
	m._fill(m._veil(217), x, y, m._tw(text, 13.2) + m.P(8), m.P(22))
	m._put(tag, x + m.P(4), y + m.P(1), m._tw(text, 13.2) + m.P(8), m.P(20))

func _reset() -> void:
	Game.settings = Game.defaults()
	Keymap.apply()
	Sound.i.apply_settings()
	Game.save_settings()
	notice = "已還原預設"
	m.reload()

func _rows(col: VBoxContainer) -> void:
	if not in_battle:
		_set_head(col, "cloud", "雲端存檔與帳號")
		_cloud_rows(col)
	_set_head(col, "screen", "畫面")
	_set_choice(col, "像素大小", "畫面切成多大的像素。細＝格子小、比較清楚，也比較吃效能。", Game.PIXEL_SIZES, "px")
	_set_choice(col, "抖色（網點）", "用交錯的小點模擬漸層、煙霧和火光的淡出。弱＝點比較少、比較淡；關＝改成平滑色階。", Game.DITHERS, "dith")
	_set_choice(col, "描邊", "機體和物件外圍的深色輪廓線。", [[true, "開"], [false, "關"]], "line")
	_set_choice(col, "原始 3D", "關掉所有像素後製，看原本的 3D 畫面（測試用）。", [[false, "關"], [true, "開"]], "raw")
	_set_choice(col, "畫面震動", "中彈、爆炸、開砲時鏡頭晃動。", [[true, "開"], [false, "關"]], "shk")
	_set_choice(col, "顯示幀數", "戰場左下角顯示每秒畫幾格畫面。關著也會記錄，打完可以在結算頁的「數據報告」看。", [[false, "關"], [true, "開"]], "fps")
	_set_choice(col, "瞄準分劃", "自由瞄準時準星的樣子。預設：乾淨的圓圈。美式：下方有各距離的線，把對應距離的線壓在目標上。德式與蘇式照真品要先裝定距離：用「距離＋／－」調，瞄準記號會跟著移動。彈道都一樣。", ScopeReticle.STYLES, "scope")
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	_set_row(col, "全螢幕", "", [[full, "離開全螢幕" if full else "進入全螢幕", func():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		m.reload.call_deferred()]], false)
	_set_head(col, "map", "介面風格")
	_skin_rows(col)
	_set_head(col, "sound", "聲音")
	_set_choice(col, "音效", "", [[true, "開"], [false, "關"]], "snd")
	_set_choice(col, "音量", "音效與音樂一起放大或縮小。", Game.VOLUMES, "vol")
	_set_choice(col, "音樂音量", "標題、基地與戰場的背景音樂。實際大小還會乘上「音量」。", Game.MUSIC_LEVELS, "mus")
	_set_head(col, "hand", "操作")
	_set_choice(col, "自動鎖定", "開＝一定範圍內的敵人自動鎖定、目標被擊毀自動換下一個；隨時可按「解鎖」關掉。關＝出擊時預設不鎖定，要自己按或點敵人。", [[true, "開"], [false, "關"]], "lk")
	if not TouchControls.touch_device():
		_set_row(col, "自訂按鍵", "鍵盤與滑鼠的哪一顆鍵做什麼，在按鍵地圖上自己綁。", [[false, "打開按鍵地圖", keys.show]])
		_set_choice(col, "滑鼠視角", "直接轉＝滑鼠一動就轉視角，左鍵左臂、右鍵右臂；要點畫面上的東西時，按住「叫出游標」的鍵（預設是 Esc 下面那顆 `）。按住拖曳＝照舊，按著左鍵拖才轉。", [[true, "直接轉"], [false, "按住拖曳"]], "mlook")
		_set_choice(col, "滑鼠靈敏度", "直接轉視角時轉得多快。瞄準鏡裡會照倍率自動變慢。", [[0.5, "很慢"], [0.75, "慢"], [1.0, "中"], [1.5, "快"], [2.0, "很快"]], "msens")
	_set_choice(col, "按鈕滑動轉鏡頭", "開＝按住開火鍵以外的按鍵拖曳時，也能轉動畫面視角。關＝不轉。開火鍵看下一項。", [[false, "關"], [true, "開"]], "btn_look")
	if TouchControls.touch_device():
		_set_choice(col, "開火方式", "按下就打：點一下打一發，按住就裝好接著打。放開才打：按住拖曳瞄準，放開才打，拖回原位放開＝取消；兩指玩、想邊走邊瞄準選這個。", [[false, "按下就打"], [true, "放開才打"]], "fire_up")
	_set_choice(col, "開火鍵轉視角", "自由瞄準與瞄準鏡裡，按住開火鍵拖曳能不能轉視角。開＝一邊開火一邊轉。關＝按住時準星不動，要用另一根手指轉。", [[true, "開"], [false, "關"]], "fire_look")
	_set_choice(col, "按鍵配置", "戰場按鍵的擺法。三指：左臂鍵移到左上、小地圖下移；四指：再把右臂鍵移到右上；左撇子：左右對調；自訂：自己拖曳。", HudLayout.LAYOUTS, "layout")
	var edits := []
	for slot in 3:
		edits.append([false, "編輯" + str(HudLayout.LAYOUTS[4 + slot][1]), m.edit_layout.bind(slot)])
	_set_row(col, "自訂配置", ("就在現在這個戰場上改，遊戲暫停著；" if in_battle else "進一個沒有敵人的戰場，") + "拖曳每顆鍵、敵人命中螢幕與座機受損圖，調外觀大小、觸控範圍、不透明度，隱藏不用的；可以從三指、四指、左撇子開始改。存好後回到這裡。", edits, false)
	if in_battle:                      # 百科、匯入進度要回基地才能做
		return
	_set_head(col, "more", "其他")
	_set_row(col, "百科", "查看友軍與敵軍的機體說明。", [[false, "打開百科", func(): m.show_page("book")]], false)
	if OldSave.available():
		_set_row(col, "舊版進度", "把舊網頁版的經驗、天賦、配備、設定搬過來。", [[false, "匯入舊版進度", func():
			notice = OldSave.import_all()
			Sound.i.apply_settings()
			m.reload()]], false)

func _set_head(col: VBoxContainer, icon: String, text: String) -> void:
	col.add_child(m._gap(10))
	m._section(col, icon, text)
	col.add_child(m._gap(4))

## 一列設定：左邊名稱與說明，右邊一排按鍵。buttons＝[[是否選中, 字, 按下去做什麼], …]
func _set_row(col: VBoxContainer, name: String, hint: String, buttons: Array, dashed := true) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(m.P(10)))
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 0)
	left.custom_minimum_size = Vector2(m.P(158), 0)
	left.size_flags_horizontal = Control.SIZE_FILL
	left.add_child(m._txt(name, 13.2, m.k.main))
	if hint != "":
		var h := m._para(hint, 12.0, m.k.soft, 1.3)
		h.custom_minimum_size = Vector2(m.P(158), 0)
		left.add_child(h)
	row.add_child(left)
	var right := HFlowContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("h_separation", roundi(m.P(6)))
	right.add_theme_constant_override("v_separation", roundi(m.P(6)))
	for b: Array in buttons:
		var btn := m._box_button(str(b[1]), b[2], bool(b[0]), true, 13.2)
		btn.custom_minimum_size = Vector2(m.P(80), m.P(44))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right.add_child(btn)
	row.add_child(right)
	col.add_child(row)
	col.add_child(m._gap(6))
	var u := ColorRect.new()
	u.color = Color(m.k.line, m.k.line.a * (0.75 if dashed else 0.45))
	u.custom_minimum_size = Vector2(0, 1)
	col.add_child(u)
	col.add_child(m._gap(6))

func _set_choice(col: VBoxContainer, name: String, hint: String, options: Array, key: String) -> void:
	var list := []
	for o: Array in options:
		var on: bool = str(Game.settings[key]) == str(o[0]) if o[0] is String or o[0] is bool else is_equal_approx(float(Game.settings[key]), float(o[0]))
		list.append([on, o[1], func():
			Game.settings[key] = o[0]
			Game.save_settings()
			Sound.i.apply_settings()
			m.reload()])
	_set_row(col, name, hint, list)

## 介面風格：第一列一次換全部，下面每一頁各自選。只換外觀，按鍵位置與功能都一樣（ui/skin/skins.gd）
func _skin_rows(col: VBoxContainer) -> void:
	var all := []
	for s: Array in Skins.LIST:
		all.append([Skins.PAGES.all(func(q: Array) -> bool: return Skins.chosen(q[0]) == s[0]), s[1], func():
			for q: Array in Skins.PAGES:
				Skins.choose(q[0], s[0])
			_skinned()])
	_set_row(col, "全部頁面", "一次換成同一種。只換外觀，按鍵位置與功能都一樣，可以隨時換回來。", all)
	for q: Array in Skins.PAGES:
		var list := []
		for s: Array in Skins.LIST:
			list.append([Skins.chosen(q[0]) == s[0], s[1], func():
				Skins.choose(q[0], s[0])
				_skinned()])
		_set_row(col, q[1], q[2], list)

func _skinned() -> void:
	Game.save_settings()
	m.reload()

## 雲端存檔：登入後自動同步（cloud_sync.gd），這裡看狀態、登入登出。狀態每半秒問一次，有變化才重排
var _cloud_seen := ""
var _cloud_tick := 0.0

func _cloud_rows(col: VBoxContainer) -> void:
	if not CloudSave.available():
		_set_row(col, "雲端存檔", "Windows 版還不能登入，進度只存在這台電腦。要和手機同步，請用網頁版。", [], false)
		return
	var st := CloudSave.state()
	var busy: bool = st.get("busy", false)
	var user: Variant = st.get("user")
	var msg := str(st.get("msg", ""))
	if not st.get("ready", false):
		_set_row(col, "正在確認登入狀態…", msg, [], false)
	elif user == null:
		_set_row(col, "尚未登入", "登入後進度會自動同步，不用自己上傳。Google 帳號可以跨裝置；「幽靈帳號」不用註冊，但換裝置就找不回來。" + ("\n" + msg if msg != "" else ""), [[false, "建立幽靈帳號", func(): if not busy: CloudSave.call_js("ghost")], [false, "Google 登入", func(): if not busy: CloudSave.call_js("google")]], false)
	else:
		var ghost: bool = st.get("ghost", false)
		var keys := [[false, "立即同步" if CloudSync.clash.is_empty() else "選擇進度", m.sync_now], [false, "登出", func(): if not busy: CloudSave.call_js("logout")]]
		if ghost:
			keys.push_front([false, "綁定 Google", func(): if not busy: CloudSave.call_js("google")])
		var say := msg if busy or msg.begins_with("失敗") else CloudSync.note
		_set_row(col, str(st.get("name", "")) + "　還沒綁定 Google" if ghost else "已綁定 Google：" + str(st.get("name", "")), "目前這台裝置：%s　經驗 %d　天賦 %d 個" % [Progress.rank_name(), Progress.xp, Progress.talents.size()] + ("\n" + say if say != "" else ""), keys, false)

## 選單每幀呼叫：每半秒問一次雲端狀態，有變化就重排
func tick(dt: float) -> void:
	if not CloudSave.available():
		return
	_cloud_tick -= dt
	if _cloud_tick > 0.0:
		return
	_cloud_tick = 0.5
	var sig := JSON.stringify([CloudSave.state(), CloudSync.note])
	if sig == _cloud_seen:
		return
	var first := _cloud_seen == ""
	_cloud_seen = sig
	if not first:
		m.reload()
