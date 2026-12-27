class_name Release
extends RefCounted
## 這份遊戲是第幾版。標題畫面右上角、設定頁、數據報告、更新提示（「第 N 版」）都看這裡，數字一定一致。
## 正本是打包時寫進去的 apk_version.json：Android、Windows 由 .github/workflows 寫，網頁版由 tools/export_web.sh 寫，三個都用 Android 自動打包的編號，不必人工改。
## 以前是寫死在 game.gd 的 "v0.99.0"，要記得每版手動改，結果從 2026-12-21 到第 168 版都沒有人改（主人 2026-12-27 回報）。
## 自動打包從第 101 版開始數，接在 v0.99.0 後面：第 169 版就是 v0.169.0。

const PATH := "res://apk_version.json"

static func code() -> int:
	return code_of(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else 0

static func code_of(json: String) -> int:
	var d: Variant = JSON.parse_string(json) if json != "" else null
	return int((d as Dictionary).get("code", 0)) if d is Dictionary else 0

static func name_of(n: int) -> String:
	return "v0.%d.0" % n if n > 0 else "開發版"          # 沒打包、直接從原始碼跑的時候

static func text() -> String:
	return name_of(code())
