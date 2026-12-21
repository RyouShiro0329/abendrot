class_name ApkUpdater
extends Node
## Android APK 啟動更新檢查：比對內建 res://apk_version.json 與 GitHub Releases 的 apk_version.json。
## 只有 Android 執行環境（或加上 --checkupdate 參數測試）會發請求；離線、逾時或格式不對都靜默略過。

signal update_available(remote_code: int, remote_name: String, url: String)

const VERSION_URL := "https://github.com/RyouShiro0329/abendrot/releases/download/apk-latest/apk_version.json"
const APK_URL := "https://github.com/RyouShiro0329/abendrot/releases/download/apk-latest/abendrot.apk"
const LOCAL_VERSION_PATH := "res://apk_version.json"

static var _checked := false
static var _dismissed := false
static var _cached: Dictionary = {}

var _local_code := 0
var _req: HTTPRequest

func check() -> void:
	if _dismissed:
		return
	if not OS.has_feature("android") and not DevArgs.has("checkupdate"):
		return
	if _cached.has("code"):
		update_available.emit(int(_cached["code"]), str(_cached.get("name", "")), APK_URL)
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
	_req.request_completed.connect(_on_done)
	var url := "%s?t=%d" % [VERSION_URL, int(Time.get_unix_time_from_system())]
	var err := _req.request(url, ["Accept-Encoding: identity"])
	if err != OK:
		_req.queue_free()
		_req = null

static func dismiss() -> void:
	_dismissed = true

static func _read_local_code() -> int:
	if not FileAccess.file_exists(LOCAL_VERSION_PATH):
		return 0
	var f := FileAccess.open(LOCAL_VERSION_PATH, FileAccess.READ)
	if f == null:
		return 0
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return 0
	return int((parsed as Dictionary).get("code", 0))

func _on_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if _req != null:
		_req.queue_free()
		_req = null
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data := parsed as Dictionary
	var remote_code := int(data.get("code", 0))
	var remote_name := str(data.get("name", ""))
	if remote_code > _local_code:
		_cached = {"code": remote_code, "name": remote_name}
		update_available.emit(remote_code, remote_name, APK_URL)
