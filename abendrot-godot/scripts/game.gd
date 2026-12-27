class_name Game
extends RefCounted
## 整個遊戲共用的狀態：畫面設定、這次出擊選的登陸點、上一場的結果。設定存在裝置上（user://settings.json）。

## 版本號（主人 2026-12-21：Godot 版也要 v 開頭的版本號，接續舊網頁版 v0.96.1）。每次發布改這裡，並在 docs/VERSIONS.md 記一筆
const VERSION := "v0.99.0"
const SETTINGS_PATH := "user://settings.json"
## 畫面設定的選項（數值照舊版）。預設是主人 2026-12-20 指定的：細像素、抖色關、描邊開
const PIXEL_SIZES := [[320, "細"], [230, "中"], [150, "粗"]]
const DITHERS := [[1.0, "原本"], [0.4, "弱"], [0.0, "關"]]

## fps 戰場左下角顯示幀數、shk 畫面震動、lk 出擊時預設自動鎖定、btn_look 按住按鍵滑動時可轉鏡頭、brk 部位破壞音（pd_6～pd_9，主人還沒挑定，見 HANDOFF 的 D-001）
const DEFAULTS := {"px": 320, "dith": 0.0, "line": true, "vol": 1.0, "mus": 1.0, "snd": true, "shk": true, "lk": true, "btn_look": false, "brk": "pd_6", "layout": 0, "customs": [{}, {}, {}], "raw": false, "scope": 0, "fps": false, "skins": {}}
static var settings := DEFAULTS.duplicate(true)
const VOLUMES := [[0.25, "25%"], [0.5, "50%"], [0.75, "75%"], [1.0, "100%"]]
const MUSIC_LEVELS := [[0.0, "關"], [0.25, "25%"], [0.5, "50%"], [0.75, "75%"], [1.0, "100%"]]
const BREAK_SOUNDS := [["pd_6", "6"], ["pd_7", "7"], ["pd_8", "8"], ["pd_9", "9"]]
static var loadout: Loadout      # 座機配備（整備畫面改的就是它）
static var drop_zone := 0
const MAP := "brv"                   # 出擊的地圖（assets/maps/ 底下的代號）。舊版戰區 l1n 已於 2026-12-25 依主人指示刪除
static var edit_slot := 0            # 正在編輯第幾組自訂配置（0～2）
static var edit_layout := false   # 這次進戰場是為了編輯按鍵配置（沒有敵人、不演過場，存好就回設定頁）
static var result := {}          # 上一場的結算（battle/settlement.gd 寫的）：{won, reason, kills, time, objectives: [{n, done}], bill, stats…}
static var _loaded := false

static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	Progress.load_all()
	loadout = Loadout.saved()
	if FileAccess.file_exists(SETTINGS_PATH):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
		if d is Dictionary:
			for k in settings:
				if d.has(k) and typeof(d[k]) == typeof(settings[k]) or d.has(k) and (d[k] is float or d[k] is int):     # 型別不對的舊資料不要（數字例外：存檔讀回來都是小數）
					settings[k] = d[k]
			if d.get("custom") is Dictionary and not (d.custom as Dictionary).is_empty():   # 舊存檔只有一組自訂：放進第一組
				settings.customs[0] = d.custom

## 第 slot 組自訂按鍵配置（0～2）
static func custom(slot: int) -> Dictionary:
	var list: Array = settings.get("customs", [])
	return list[slot] if slot >= 0 and slot < list.size() and list[slot] is Dictionary else {}

static func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings))

## 把設定套到一個像素畫面上
static func apply(view: PixelView) -> void:
	load_settings()
	view.pixel_size = float(settings.px)
	view.set_dither(float(settings.dith))
	view.set_outline(bool(settings.line))
	view.set_raw(bool(settings.get("raw", false)))
	view.resize()
