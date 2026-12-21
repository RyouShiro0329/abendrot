class_name Game
extends RefCounted
## 整個遊戲共用的狀態：畫面設定、這次出擊選的登陸點、上一場的結果。設定存在裝置上（user://settings.json）。

const SETTINGS_PATH := "user://settings.json"
## 畫面設定的選項（數值照舊版）。預設是主人 2026-12-20 指定的：細像素、抖色關、描邊開
const PIXEL_SIZES := [[320, "細"], [230, "中"], [150, "粗"]]
const DITHERS := [[1.0, "原本"], [0.4, "弱"], [0.0, "關"]]

static var settings := {"px": 320, "dith": 0.0, "line": true, "vol": 1.0, "mus": 1.0, "snd": true}
const VOLUMES := [[1.0, "大"], [0.6, "中"], [0.3, "小"], [0.0, "靜音"]]
const MUSIC_LEVELS := [[1.0, "原本"], [0.5, "小聲"], [0.0, "關"]]
static var loadout: Loadout      # 座機配備（整備畫面改的就是它）
static var drop_zone := 0
static var result := {}          # 上一場：{won, reason, kills, time, objectives: [{n, done}]}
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
				if d.has(k):
					settings[k] = d[k]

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
	view.resize()
