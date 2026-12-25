class_name ApkUpdater
extends Node
## Android 版的更新（主人 2026-12-23：不要每次重新下載 APK，要像一般遊戲點更新就更新）。
## 啟動時比對這份遊戲的版本（res://apk_version.json）與 GitHub 發行版 apk-latest 的 update.json，有新版就通知標題畫面。
## 兩種更新方式（kind）：
##   "pack"：遊戲內更新。把新版的資料包下載到 user://update/game.pck，重新啟動後開機的第一步把它掛上去（boot/boot.gd）。
##           平常的更新都走這個：約 45 MB、不用離開遊戲、不用按安裝。
##   "apk" ：要重新安裝 APK。App 本體換代（shell 不同：換引擎、改外掛或權限）或這個 APK 太舊不支援遊戲內更新時才走，開瀏覽器下載。
## 下載流程不能把 App 弄壞：先寫到 .part，大小與 SHA-256 都對了才改名成 game.pck 並寫說明檔 meta.json；任何一步不對就刪掉、回報失敗。
## 就算這樣還是壞了，開機時連續兩次沒開到標題畫面會自己丟掉更新包（開機成功由 confirm_boot() 回報）。
## 只有 Android（或加 --checkupdate 測試）會發請求；離線、逾時、格式不對都靜默略過。

signal update_available(code: int, name: String, kind: String)
signal progress(done_bytes: int, total_bytes: int)
signal finished(ok: bool, message: String)

const BASE_URL := "https://github.com/RyouShiro0329/abendrot/releases/download/apk-latest/"
const APK_URL := BASE_URL + "abendrot.apk"
const LOCAL_VERSION_PATH := "res://apk_version.json"
const DIR := "user://update"

static var _checked := false
static var _dismissed := false
static var _cached: Dictionary = {}

var busy := false
var _local_code := 0
var _req: HTTPRequest
var _down: HTTPRequest
var _info: Dictionary = {}

static func base_url() -> String:
	return DevArgs.text("updateurl") if DevArgs.has("updateurl") else BASE_URL

## 遊戲開到標題畫面了：刪掉「還沒確認開機成功」的記號，App 下次啟動才會繼續用這個更新包
static func confirm_boot() -> void:
	if FileAccess.file_exists(DIR + "/boot_pending"):
		DirAccess.remove_absolute(DIR + "/boot_pending")

## App 本體是第幾代（開機時由 boot/boot.gd 放在 Engine 的 meta 上）。0＝這個 APK 不支援遊戲內更新
static func shell() -> int:
	if DevArgs.has("updateshell"):
		return int(DevArgs.number("updateshell", 1.0))
	return int(Engine.get_meta("update_shell", 0))

func check() -> void:
	if _dismissed:
		return
	if not OS.has_feature("android") and not DevArgs.has("checkupdate"):
		return
	if _cached.has("code"):
		_announce(_cached)
		return
	if _checked:
		return
	_local_code = _read_local_code()
	if _local_code <= 0:
		return
	_checked = true
	_req = HTTPRequest.new()
	_req.timeout = 8.0
	_req.max_redirects = 8
	add_child(_req)
	_req.request_completed.connect(_on_checked)
	if _req.request("%supdate.json?t=%d" % [base_url(), int(Time.get_unix_time_from_system())], ["Accept-Encoding: identity"]) != OK:
		_req.queue_free()
		_req = null

static func dismiss() -> void:
	_dismissed = true

static func _read_local_code() -> int:
	if DevArgs.has("updatelocal"):
		return int(DevArgs.number("updatelocal", 1.0))
	if not FileAccess.file_exists(LOCAL_VERSION_PATH):
		return 0
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LOCAL_VERSION_PATH))
	return int((parsed as Dictionary).get("code", 0)) if typeof(parsed) == TYPE_DICTIONARY else 0

func _on_checked(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if _req != null:
		_req.queue_free()
		_req = null
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data := parsed as Dictionary
	if int(data.get("code", 0)) > _local_code:
		_cached = data
		_announce(data)

func _announce(data: Dictionary) -> void:
	_info = data
	var pack: Dictionary = data.get("pack", {})
	var can_pack := shell() > 0 and int(data.get("shell", 0)) == shell() and int(pack.get("size", 0)) > 0 and str(pack.get("sha256", "")) != ""
	update_available.emit(int(data.get("code", 0)), str(data.get("name", "")), "pack" if can_pack else "apk")

## 開始下載資料包（kind 是 "pack" 時才叫）。進度由 progress 回報，結束由 finished 回報
func download() -> void:
	if busy or _info.is_empty():
		return
	busy = true
	DirAccess.make_dir_recursive_absolute(DIR)
	DirAccess.remove_absolute(DIR + "/game.pck.part")
	_down = HTTPRequest.new()
	_down.max_redirects = 8
	_down.use_threads = true
	_down.download_file = DIR + "/game.pck.part"
	_down.download_chunk_size = 262144
	add_child(_down)
	_down.request_completed.connect(_on_downloaded)
	if _down.request(base_url() + "game.pck", ["Accept-Encoding: identity"]) != OK:
		_fail("連不上伺服器")

func _process(_dt: float) -> void:
	if busy and _down:
		progress.emit(_down.get_downloaded_bytes(), int((_info.get("pack", {}) as Dictionary).get("size", 0)))

func _fail(why: String) -> void:
	busy = false
	if _down:
		_down.queue_free()
		_down = null
	DirAccess.remove_absolute(DIR + "/game.pck.part")
	print("［更新］失敗：", why)
	finished.emit(false, why)

func _on_downloaded(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail("下載中斷（%d／%d）" % [result, code])
		return
	_down.queue_free()
	_down = null
	var pack: Dictionary = _info.get("pack", {})
	var part := DIR + "/game.pck.part"
	var f := FileAccess.open(part, FileAccess.READ)
	var size := f.get_length() if f else -1
	if f:
		f.close()
	if size != int(pack.get("size", 0)):
		_fail("檔案大小不對（%d，應該是 %d）" % [size, int(pack.get("size", 0))])
		return
	if FileAccess.get_sha256(part) != str(pack.get("sha256", "")).to_lower():
		_fail("檔案內容不對（檢查碼不符）")
		return
	# 都對了才換上去：先拿掉舊的說明檔（這一刻斷電的話，沒有說明檔的資料包啟動時會被丟掉，不會用到換到一半的東西）
	DirAccess.remove_absolute(DIR + "/meta.json")
	DirAccess.remove_absolute(DIR + "/boot_pending")
	if DirAccess.rename_absolute(part, DIR + "/game.pck") != OK:
		_fail("存不進去（空間不夠？）")
		return
	var meta := FileAccess.open(DIR + "/meta.json", FileAccess.WRITE)
	if meta == null:
		DirAccess.remove_absolute(DIR + "/game.pck")
		_fail("存不進去（空間不夠？）")
		return
	meta.store_string(JSON.stringify({"code": int(_info.get("code", 0)), "name": str(_info.get("name", "")), "shell": int(_info.get("shell", 0)), "size": size, "sha256": str(pack.get("sha256", ""))}))
	meta.close()
	busy = false
	print("［更新］下載完成：第 %d 版　%d 位元組　檢查碼相符" % [int(_info.get("code", 0)), size])
	finished.emit(true, "")

## 重新啟動，換上剛下載的版本
func restart() -> void:
	OS.set_restart_on_exit(true)
	get_tree().quit()
