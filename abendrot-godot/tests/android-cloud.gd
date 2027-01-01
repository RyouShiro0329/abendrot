# Android 版雲端存檔實測（CloudAndroid，Firebase REST）：在桌面上用一個匿名測試帳號對正式的 Firebase 專案讀寫，測完把測試文件與帳號刪掉。
# 檢查項目和 web-cloud.mjs 相同：上傳只改 abendrot-godot 這一項，舊版的項目與欄位原樣保留；雲端內容無法辨識時不會蓋掉它；下載拿得回來。
# Google 登入要實機的 Google Play 服務，這裡測不到，只測幽靈帳號。
# 用法：godot --headless --path abendrot-godot -s tests/android-cloud.gd -- --cloud-android
# 會讀寫正式的 Firebase 專案，不在 run_all.sh 裡，只在主人同意時另外跑。
extends SceneTree

var _fail := 0

func ok(name: String, cond: bool, extra := "") -> void:
	print(("通過 " if cond else "失敗 ") + name + ("：" + extra if extra != "" else ""))
	if not cond:
		_fail += 1

func _initialize() -> void:
	_run.call_deferred()

func _idle(c: CloudAndroid) -> void:
	for i in 1200:
		await process_frame
		if not c.S.busy:
			return
	await create_timer(0.05).timeout

func _run() -> void:
	ok("加 --cloud-android 時桌面版也走 Android 那一套", CloudSave.available() and CloudSave._android())
	var c := CloudAndroid.get_instance()
	await process_frame
	await process_frame
	ok("登入狀態查好了", bool(CloudSave.state().get("ready", false)))
	if c.S.user != null:            # 上次測試沒清乾淨的登入狀態
		c._clear()
	CloudSave.call_js("ghost")
	await _idle(c)
	var s := CloudSave.state()
	ok("匿名帳號登入", s.user != null and str(s.user) != "" and bool(s.ghost), str(s.msg))
	ok("幽靈帳號名稱", str(s.name).begins_with("幽靈帳號 #"), str(s.name))
	var uid := str(s.user)
	if uid == "" or uid == "<null>":
		print("有 %d 項失敗" % (_fail + 1))
		quit(1)
		return
	var wiped := false
	# 模擬舊版已經上傳過的存檔
	await c._raw({"uid": {"stringValue": uid}, "displayName": {"stringValue": "測試"}, "updatedAt": {"integerValue": "1000"},
		"version": {"stringValue": "0.89.0"}, "xp": {"integerValue": "5"}, "total": {"integerValue": "3"},
		"payload": {"stringValue": JSON.stringify({"abendrot-xp": "5", "abendrot-tree": "[\"f1\"]"})}})
	# 權杖過期時要能用 refresh token 換新的
	c._id_token = ""
	c._id_until = 0.0
	var r: Dictionary = await c._push("{\"v\":1,\"xp\":77}", "")
	ok("權杖過期也能上傳（自動換新）", r.has("text"), str(r))
	r = await c._push("{\"v\":1,\"xp\":78}", "")
	ok("雲端和剛才看到的不一樣就不寫", r.get("moved", false), str(r))
	var doc: Dictionary = await c._raw()
	var map: Variant = JSON.parse_string(str(CloudAndroid._from_fs(doc.get("payload", {}))))
	map = map if map is Dictionary else {}
	ok("上傳後舊版的項目還在", map.get("abendrot-xp") == "5" and map.get("abendrot-tree") == "[\"f1\"]")
	ok("上傳後新版的項目寫進去了", map.get("abendrot-godot") == "{\"v\":1,\"xp\":77}")
	ok("其他欄位原樣保留", CloudAndroid._from_fs(doc.version) == "0.89.0" and CloudAndroid._from_fs(doc.xp) == 5 and CloudAndroid._from_fs(doc.total) == 3
		and CloudAndroid._from_fs(doc.displayName) == "測試" and CloudAndroid._from_fs(doc.uid) == uid and int(CloudAndroid._from_fs(doc.updatedAt)) > 1000)
	await c.peek()
	ok("下載拿得回來", CloudSave.take().get("text") == "{\"v\":1,\"xp\":77}")
	ok("下載內容只給一次", CloudSave.take().is_empty())
	# 重開遊戲：登入狀態要從 user:// 讀回來
	var c2 := CloudAndroid.new()
	root.add_child(c2)
	ok("重開遊戲後仍是登入狀態", str(c2.S.user) == uid and bool(c2.S.ghost) and str(c2.S.name) == str(s.name))
	c2.queue_free()
	# 雲端內容壞掉時不能蓋掉它
	await c._raw({"uid": {"stringValue": uid}, "updatedAt": {"integerValue": "2000"}, "payload": {"stringValue": "這不是 JSON"}})
	r = await c._push("{\"v\":1,\"xp\":88}", "")
	doc = await c._raw()
	ok("雲端內容無法辨識時不上傳", CloudAndroid._from_fs(doc.get("payload", {})) == "這不是 JSON" and str(r.get("stop", "")).contains("無法辨識"), str(r))
	wiped = await c._wipe()
	ok("測試文件與測試帳號已刪除", wiped)
	ok("刪除後回到未登入", c.S.user == null and not FileAccess.file_exists(CloudAndroid.SESSION))
	print("全部通過" if _fail == 0 else "有 %d 項失敗" % _fail)
	quit(1 if _fail else 0)
