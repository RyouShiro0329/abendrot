class_name CloudAndroid
extends Node
## Android APK 版的雲端存檔（主人 2026-12-21 登記好 Android 的 Firebase 與 Google 登入設定後接上）。
## 和網頁版用同一份 Firestore 文件、同一個存檔項目（CloudSave.ITEM），規則照網頁版：
## 上傳先讀回雲端最新內容，只改這一項，其餘欄位與項目原樣寫回。
## 網頁版靠 Firebase 的 JS 程式庫；APK 沒有，所以直接打 Firebase 的 REST API：
## - Google 登入：外掛 GoogleSignIn（android-plugin/，走 Android 的 Credential Manager）拿到 Google 的 ID token，
##   再交給 Firebase Auth 的 signInWithIdp 換成 Firebase 帳號。
## - 幽靈帳號：accounts:signUp（匿名帳號）。
## - 登入狀態（refresh token）存在 user://cloud_session.json，下次開遊戲自動接著用。
## 這個節點只在 Android 上由 CloudSave 建立，掛在場景樹根節點下，換場景不會被刪掉。

const SESSION := "user://cloud_session.json"
const PACKAGE := "org.abendrot.game"
const CERT := "4036243EC49F91A0908E40E9C6D1856317AC4BA0"     # 簽章 SHA-1，API 金鑰如果設了 Android 限制要靠它
const WEB_CLIENT := "223701537133-7teaqsn8lktrd8hnptgj7un18142545t.apps.googleusercontent.com"
const AUTH := "https://identitytoolkit.googleapis.com/v1/accounts:"
const TOKEN := "https://securetoken.googleapis.com/v1/token?key="

static var _me: CloudAndroid

var S := {"ready": false, "user": null, "ghost": false, "name": "", "busy": false, "msg": ""}
var _done := {}                  # peek／push 的結果，take() 拿走
var _refresh := ""
var _id_token := ""
var _id_until := 0.0
var _plugin: Object
var _google_wait := false

static func get_instance() -> CloudAndroid:
	if _me == null:
		_me = CloudAndroid.new()
		_me.name = "CloudAndroid"
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_me)
	return _me

func _init() -> void:
	if Engine.has_singleton("GoogleSignIn"):
		_plugin = Engine.get_singleton("GoogleSignIn")
		_plugin.connect("signed_in", _on_google)
		_plugin.connect("sign_in_failed", _on_google_fail)
	# 登入狀態一建立就讀好，設定頁第一次問就有答案
	var f := FileAccess.open(SESSION, FileAccess.READ)
	if f:
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary and str(d.get("refresh", "")) != "":
			_refresh = str(d.refresh)
			S.user = str(d.get("uid", ""))
			S.ghost = bool(d.get("ghost", false))
			S.name = str(d.get("name", ""))
	S.ready = true

func state() -> Dictionary:
	return S.duplicate()

## 取走 peek／push 的結果（只給一次），格式見 CloudSave.take()
func take() -> Dictionary:
	var g := _done
	_done = {}
	return g

func act(action: String) -> void:
	match action:
		"google": google()
		"ghost": _run("正在建立幽靈帳號…", _ghost)
		"logout": _run("正在登出…", _logout)

# 自動同步用：安靜地做，不佔 busy、不改 msg
func peek() -> void:
	var uid := str(S.user)
	var r: Dictionary = await _peek()
	_done = {"op": "peek", "uid": uid}.merged(r)

func push(text: String, expect: String) -> void:
	var uid := str(S.user)
	var r: Dictionary = await _push(text, expect)
	_done = {"op": "push", "uid": uid}.merged(r)

# ---------- 共用 ----------

func _run(label: String, f: Callable) -> void:
	if S.busy:
		return
	S.busy = true
	S.msg = label
	var r: Variant = await f.call()
	S.msg = str(r)
	S.busy = false

## 發一個 HTTP 請求，回傳 {code, body}；code 0 代表連不上
func _http(url: String, method := HTTPClient.METHOD_GET, body: Variant = null, auth := "") -> Dictionary:
	var h := HTTPRequest.new()
	h.timeout = 20.0
	add_child(h)
	var headers := PackedStringArray(["Content-Type: application/json", "X-Android-Package: " + PACKAGE, "X-Android-Cert: " + CERT])
	if auth != "":
		headers.append("Authorization: Bearer " + auth)
	var err := h.request(url, headers, method, JSON.stringify(body) if body != null else "")
	if err != OK:
		h.queue_free()
		return {"code": 0, "body": {}}
	var res: Array = await h.request_completed
	h.queue_free()
	var parsed: Variant = _json((res[3] as PackedByteArray).get_string_from_utf8())
	return {"code": int(res[1]) if int(res[0]) == HTTPRequest.RESULT_SUCCESS else 0, "body": parsed if parsed is Dictionary else {}}

## 解析 JSON；格式不對回傳 null，不在記錄裡噴錯誤（雲端內容壞掉是預期中會處理的情況）
static func _json(text: String) -> Variant:
	var j := JSON.new()
	return j.data if j.parse(text) == OK else null

func _key() -> String:
	return str(CloudSave.CONFIG.apiKey)

static func _err(r: Dictionary) -> String:
	if int(r.code) == 0:
		return "失敗：連不上網路"
	var e: Variant = r.body.get("error")
	if e is Dictionary:
		return "失敗：%s" % str(e.get("message", e.get("status", r.code)))
	return "失敗：伺服器回應 %d" % int(r.code)

## 登入後存下帳號資料
func _signed(body: Dictionary, ghost: bool, name: String) -> void:
	_refresh = str(body.get("refreshToken", ""))
	_id_token = str(body.get("idToken", ""))
	_id_until = Time.get_unix_time_from_system() + float(str(body.get("expiresIn", "3600"))) - 120.0
	S.user = str(body.get("localId", ""))
	S.ghost = ghost
	S.name = name
	var f := FileAccess.open(SESSION, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"refresh": _refresh, "uid": S.user, "ghost": ghost, "name": name}))

func _clear() -> void:
	_refresh = ""
	_id_token = ""
	_id_until = 0.0
	S.user = null
	S.ghost = false
	S.name = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SESSION))

## 拿一張有效的 ID token（過期就用 refresh token 換新的）；拿不到回傳空字串
func _token() -> String:
	if _id_token != "" and Time.get_unix_time_from_system() < _id_until:
		return _id_token
	if _refresh == "":
		return ""
	var r := await _http(TOKEN + _key(), HTTPClient.METHOD_POST, {"grant_type": "refresh_token", "refresh_token": _refresh})
	if int(r.code) != 200:
		if int(r.code) == 400:      # 帳號被刪掉或權杖失效：當作登出
			_clear()
		return ""
	_id_token = str(r.body.get("id_token", ""))
	_id_until = Time.get_unix_time_from_system() + float(str(r.body.get("expires_in", "3600"))) - 120.0
	var nr := str(r.body.get("refresh_token", ""))
	if nr != "" and nr != _refresh:
		_refresh = nr
		var f := FileAccess.open(SESSION, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify({"refresh": _refresh, "uid": S.user, "ghost": S.ghost, "name": S.name}))
	return _id_token

func _doc_url() -> String:
	return "https://firestore.googleapis.com/v1/projects/%s/databases/%s/documents/users/%s" % [CloudSave.CONFIG.projectId, CloudSave.DATABASE, str(S.user)]

# ---------- 登入 ----------

func google() -> void:
	if S.busy:
		return
	if _plugin == null:
		S.msg = "失敗：這個版本沒有 Google 登入元件"
		return
	S.busy = true
	S.msg = "正在登入…"
	_google_wait = true
	_plugin.call("signIn", WEB_CLIENT)

func _on_google(id_token: String, display_name: String) -> void:
	if not _google_wait:
		return
	_google_wait = false
	var r := await _http(AUTH + "signInWithIdp?key=" + _key(), HTTPClient.METHOD_POST, {
		"postBody": "id_token=%s&providerId=google.com" % id_token.uri_encode(),
		"requestUri": "http://localhost", "returnSecureToken": true, "returnIdpCredential": true})
	if int(r.code) == 200:
		var n := str(r.body.get("displayName", display_name))
		_signed(r.body, false, n if n != "" else "指揮官")
		S.msg = "已登入"
	else:
		S.msg = _err(r)
	S.busy = false

func _on_google_fail(message: String) -> void:
	if not _google_wait:
		return
	_google_wait = false
	S.msg = "失敗：" + message
	S.busy = false

func _ghost() -> String:
	if S.user != null:                 # 已經有帳號就不建新的，不然會把綁好的 Google 換掉
		return "已經登入了"
	var r := await _http(AUTH + "signUp?key=" + _key(), HTTPClient.METHOD_POST, {"returnSecureToken": true})
	if int(r.code) != 200:
		return _err(r)
	var uid := str(r.body.get("localId", ""))
	_signed(r.body, true, "幽靈帳號 #" + uid.substr(0, 4).to_upper())
	return "已用幽靈帳號登入（解除安裝遊戲或清除資料就找不回來）"

func _logout() -> String:
	_clear()
	if _plugin != null:
		_plugin.call("signOut")
	return "已登出"

# ---------- 存檔 ----------

## 把 Firestore 的欄位格式轉成一般值（只處理文件裡會出現的型別）
static func _from_fs(v: Dictionary) -> Variant:
	if v.has("stringValue"): return str(v.stringValue)
	if v.has("integerValue"): return int(str(v.integerValue))
	if v.has("doubleValue"): return float(v.doubleValue)
	if v.has("booleanValue"): return bool(v.booleanValue)
	if v.has("nullValue"): return null
	return v

## 讀回雲端文件：{ok, fields（原始 Firestore 格式）}；文件不存在時 fields 是空的
func _get_doc(url: String, tok: String) -> Dictionary:
	var r := await _http(url, HTTPClient.METHOD_GET, null, tok)
	if int(r.code) == 404:
		return {"ok": true, "fields": {}}
	if int(r.code) != 200:
		return {"ok": false, "msg": _err(r)}
	var f: Variant = r.body.get("fields", {})
	return {"ok": true, "fields": f if f is Dictionary else {}}

## 讀回雲端文件，拆出裡面的存檔項目：{fields, map}，或 {fail}／{stop}
func _open(url: String, tok: String) -> Dictionary:
	if tok == "":
		return {"fail": "登入已過期，請重新登入" if S.user == null else "連不上網路"}
	var doc := await _get_doc(url, tok)
	if not doc.ok:
		return {"fail": doc.msg}
	var map: Variant = _json(str(_from_fs(doc.fields.payload))) if doc.fields.has("payload") else {}
	if not (map is Dictionary):
		return {"stop": "雲端存檔格式無法辨識，為了不蓋掉它，沒有同步"}
	return {"fields": doc.fields, "map": map}

static func _item(map: Dictionary) -> String:
	return str(map[CloudSave.ITEM]) if map.get(CloudSave.ITEM) is String else ""

func _peek() -> Dictionary:
	var url := _doc_url()
	var tok: String = await _token()
	var d: Dictionary = await _open(url, tok)
	return {"text": _item(d.map)} if d.has("map") else d

## 上傳：先讀回雲端最新內容，只改這一項；和剛才看到的不一樣就不寫（別台裝置剛寫過）
func _push(text: String, expect: String) -> Dictionary:
	var url := _doc_url()
	var uid := str(S.user)
	var tok: String = await _token()
	var d: Dictionary = await _open(url, tok)
	if not d.has("map"):
		return d
	if _item(d.map) != expect:
		return {"moved": true}
	d.map[CloudSave.ITEM] = text
	var payload := JSON.stringify(d.map)
	if payload.length() > 200000:
		return {"stop": "存檔資料過大（超過 200KB），沒有同步"}
	var rec := {"uid": {"stringValue": uid}, "updatedAt": {"integerValue": str(int(Time.get_unix_time_from_system() * 1000.0))}, "payload": {"stringValue": payload}}
	for k in ["displayName", "version", "total", "xp", "tp", "clearCount"]:      # 舊版的欄位原樣保留
		if d.fields.has(k):
			rec[k] = d.fields[k]
	if not rec.has("displayName"):
		rec.displayName = {"stringValue": str(S.name).substr(0, 100)}
	# PATCH 不帶 updateMask＝整份取代，和網頁版的 setDoc 相同
	var r := await _http(url, HTTPClient.METHOD_PATCH, {"fields": rec}, tok)
	return {"text": text} if int(r.code) == 200 else {"fail": _err(r)}

# ---------- 測試用（tests/android-cloud.gd） ----------

## 直接寫入整份文件（fields 為 Firestore 格式；空的就不寫），回傳讀回的 fields
func _raw(fields := {}) -> Dictionary:
	var tok: String = await _token()
	if not fields.is_empty():
		await _http(_doc_url(), HTTPClient.METHOD_PATCH, {"fields": fields}, tok)
	var doc := await _get_doc(_doc_url(), tok)
	return doc.get("fields", {})

## 刪掉目前帳號的雲端文件與帳號本身，不在專案裡留下測試資料
func _wipe() -> bool:
	var tok: String = await _token()
	if tok == "":
		return false
	var a := await _http(_doc_url(), HTTPClient.METHOD_DELETE, null, tok)
	var b := await _http(AUTH + "delete?key=" + _key(), HTTPClient.METHOD_POST, {"idToken": tok})
	_clear()
	return int(a.code) == 200 and int(b.code) == 200
