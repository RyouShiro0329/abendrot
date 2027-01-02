class_name Game
extends RefCounted
## 整個遊戲共用的狀態：畫面設定、這次出擊選的登陸點、上一場的結果。設定存在裝置上（user://settings.json）。

const SETTINGS_PATH := "user://settings.json"
## 畫面設定的選項（數值照舊版）。預設是主人 2026-12-20 指定的：細像素、抖色關、描邊開
const PIXEL_SIZES := [[320, "細"], [230, "中"], [150, "粗"]]
const DITHERS := [[1.0, "原本"], [0.4, "弱"], [0.0, "關"]]

## keys 電腦改過的按鍵（input/keymap.gd）、mlook 滑鼠一動就轉視角、msens 滑鼠靈敏度
## fps 戰場左下角顯示幀數、shk 畫面震動、lk 出擊時預設自動鎖定、btn_look 按住按鍵滑動時可轉鏡頭、fire_up 開火鍵放開才開火、fire_look 自由瞄準時按住開火鍵拖曳可轉視角
const DEFAULTS := {"px": 320, "dith": 0.0, "line": true, "vol": 1.0, "mus": 1.0, "snd": true, "shk": true, "lk": true, "btn_look": false, "fire_look": true, "fire_up": false, "layout": 0, "customs": [{}, {}, {}], "raw": false, "scope": 0, "fps": false, "skins": {}, "keys": {}, "mlook": true, "msens": 1.0}
static var settings := DEFAULTS.duplicate(true)
const PC_VOLUME := 0.5               # 電腦第一次開遊戲的音量（主人 2027-01-01：朋友說電腦版一開始太大聲）。耳機和喇叭比手機響得多，手機照舊 100%
const VOLUMES := [[0.25, "25%"], [0.5, "50%"], [0.75, "75%"], [1.0, "100%"]]
const MUSIC_LEVELS := [[0.0, "關"], [0.25, "25%"], [0.5, "50%"], [0.75, "75%"], [1.0, "100%"]]
static var loadout: Loadout      # 座機配備（整備畫面改的就是它）
static var drop_zone := 0
const MAP := "brv"                   # 出擊的地圖（assets/maps/ 底下的代號）。舊版戰區 l1n 已於 2026-12-25 依主人指示刪除
static var edit_slot := 0            # 正在編輯第幾組自訂配置（0～2）
static var edit_layout := false   # 這次進戰場是為了編輯按鍵配置（沒有敵人、不演過場，存好就回設定頁）
static var result := {}          # 上一場的結算（battle/settlement.gd 寫的）：{won, reason, kills, time, objectives: [{n, done}], bill, stats…}
static var _loaded := false

## 沒調過時的設定：電腦的音量比較小。--vol=1 開發用，錄音量音量時指定
static func defaults() -> Dictionary:
	var d := DEFAULTS.duplicate(true)
	d.vol = DevArgs.number("vol", 1.0 if TouchControls.touch_device() else PC_VOLUME)
	return d

static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	settings = defaults()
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
