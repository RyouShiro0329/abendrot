# 雲端自動同步（scripts/cloud_sync.gd，主人 2027-01-01：「綁定了雲端但是每次都要上傳進度沒辦法自動更新的嗎」）。
# 不碰正式的 Firebase：把 CloudAndroid 的連線換成記憶體裡的假伺服器，兩台裝置輪流跑，看誰蓋誰對不對、不會弄丟進度。
# 用法：godot --headless --path abendrot-godot -s tests/cloud-sync.gd -- --norotate --menu=home --cloud-android      印出「同步 通過／失敗 …」，最後一行「同步檢查 全部通過」
# 會改這台機器的存檔，請在臨時的 XDG_DATA_HOME 底下跑（run_all.sh 會處理）
extends SceneTree

class Fake extends CloudAndroid:
	var doc := {}                # 假的雲端文件（Firestore 格式）
	var offline := false
	var gets := 0
	var puts := 0
	func _token() -> String:
		return "tok"
	func _http(_url: String, method := HTTPClient.METHOD_GET, body: Variant = null, _auth := "") -> Dictionary:
		await get_tree().process_frame
		if offline:
			return {"code": 0, "body": {}}
		if method == HTTPClient.METHOD_GET:
			gets += 1
			return {"code": 404, "body": {}} if doc.is_empty() else {"code": 200, "body": {"fields": doc.duplicate(true)}}
		puts += 1
		doc = body.fields.duplicate(true)
		return {"code": 200, "body": {}}
	func item() -> Dictionary:
		if doc.is_empty():
			return {}
		var m: Dictionary = JSON.parse_string(doc.payload.stringValue)
		return JSON.parse_string(m[CloudSave.ITEM]) if m.has(CloudSave.ITEM) else {}
	func put_item(d: Dictionary) -> void:
		doc = {"uid": {"stringValue": "u1"}, "version": {"stringValue": "0.89.0"}, "payload": {"stringValue": JSON.stringify({"abendrot-xp": "5", CloudSave.ITEM: JSON.stringify(d)})}}

var fails := 0
var fake := Fake.new()
var menu: Menu
var sync: CloudSync

func _initialize() -> void:
	fake.S.ready = true
	CloudAndroid._me = fake
	root.add_child(fake)
	root.add_child((load("res://scenes/main.tscn") as PackedScene).instantiate())
	_run()

func say(ok: bool, what: String, extra := "") -> void:
	if not ok:
		fails += 1
	print("同步 %s　%s%s" % ["通過" if ok else "失敗", what, "：" + extra if extra != "" else ""])

func save(xp: int, earned := 0, spent := 0, talents := []) -> Dictionary:
	return {"v": 1, "at": 1767225600.0 + xp, "xp": xp, "talents": talents, "loadout": {}, "supply": {"earned": earned, "spent": spent}}

func here(xp: int, earned := 0, spent := 0) -> void:
	Progress.xp = xp
	Progress.talents = []
	Supply.restore({"earned": earned, "spent": spent})

## 等到同步停下來（沒有在等回音，也沒有馬上要再看一次）
func settle(sec := 12.0) -> void:
	var until := Time.get_ticks_msec() + int(sec * 1000)
	await create_timer(0.7).timeout
	while Time.get_ticks_msec() < until:
		await create_timer(0.1).timeout
		if sync._op == "" and (sync._wait > 10.0 or sync._halt != "" or not CloudSync.clash.is_empty()):
			return

## 換一台裝置：清掉紀錄，重新登入
func device(memo := {}, uid := "u1") -> void:
	CloudSync._memo = memo
	sync._uid = ""
	sync._op = ""
	fake.gets = 0
	fake.puts = 0
	fake.S.user = uid

func _rules() -> void:
	var a := save(100, 30)
	var b := save(200, 50)
	var ma := CloudSync.mark_of(a)
	var mb := CloudSync.mark_of(b)
	var memo := {"uid": "u1", "here": ma, "there": ma}
	var later := a.duplicate(true)
	later.at = 9e9
	for c: Array in [
		["內容一樣、只有時間不同", a, later, {}, "same"], ["雲端是空的", a, {}, {}, "push"], ["這台是全新的", save(0), b, {}, "pull"],
		["只有這台變過", b, a, memo, "push"], ["只有雲端變過", a, b, memo, "pull"], ["兩邊都變過", b, save(150, 90), memo, "ask"],
		["第一次同步，這台進度全部不少於雲端", b, a, {}, "push"], ["第一次同步，雲端全部不少於這台", a, b, {}, "pull"], ["第一次同步，各有多的", save(300, 10), b, {}, "ask"],
		["換了帳號，不能自己蓋過去", b, a, {"uid": "u9", "here": mb, "there": mb}, "ask"],
		["雲端那份是自己上次傳到一半的", save(300, 60), b, {"uid": "u1", "here": ma, "there": ma, "sent": mb}, "push"],
		["重置天賦（數字沒變）也算有變動", save(100, 30), save(100, 30, 0, ["f1"]), {"uid": "u1", "here": CloudSync.mark_of(save(100, 30, 0, ["f1"])), "there": CloudSync.mark_of(save(100, 30, 0, ["f1"]))}, "push"]]:
		var got := CloudSync.decide(c[1], c[2], c[3], "u1")
		say(got == c[4], "規則：" + str(c[0]), got)

func _run() -> void:
	for i in 5:
		await process_frame
	menu = root.find_children("*", "Menu", true, false)[0]
	sync = menu._sync
	_rules()
	# 一、剛登入，雲端沒有東西：自己上傳
	here(120, 40)
	device()
	await settle()
	say(int(fake.item().get("xp", 0)) == 120 and fake.puts == 1, "登入後自己上傳", CloudSync.note)
	var puts := fake.puts
	await create_timer(3.0).timeout
	say(fake.puts == puts, "沒有變動就不重複上傳")
	# 二、買東西、得到功勳：停下來就傳
	Progress.add_xp(30)
	Supply.earn(7)
	sync._wait = CloudSync.EVERY
	await create_timer(1.1).timeout
	await settle()
	say(int(fake.item().xp) == 150 and int(fake.item().supply.earned) == 47, "進度有變動就自己上傳", str(fake.item().xp))
	# 三、別台裝置玩過：這台自己換成新的，舊版網頁的項目還在
	fake.put_item(save(500, 90))
	sync.now()
	await settle()
	say(Progress.xp == 500 and Supply.earned == 90 and CloudSync.clash.is_empty(), "別台裝置玩過，這台自己下載", "功勳 %d" % Progress.xp)
	Progress.add_xp(1)
	await create_timer(0.6).timeout
	sync.now()
	await settle()
	var all: Dictionary = JSON.parse_string(fake.doc.payload.stringValue)
	say(all.get("abendrot-xp") == "5" and fake.doc.version.stringValue == "0.89.0" and int(fake.item().xp) == 501, "上傳只改自己那一項，舊版的資料原樣保留")
	# 四、兩邊都有新進度：先問，沒選之前都不動
	fake.put_item(save(900, 91))
	Progress.add_xp(10)
	sync.now()
	await settle()
	var words: Array = menu.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	say(not CloudSync.clash.is_empty() and Progress.xp == 511 and int(fake.item().xp) == 900 and words.has("兩邊都有新進度") and words.has("900"), "兩邊都有新進度會問，兩份都沒動")
	var inside: bool = menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text in ["用這台裝置的", "用雲端的", "先不選，晚點再決定"]).all(func(b: Button) -> bool: return Rect2(Vector2.ZERO, menu._s).encloses(b.get_global_rect()))
	say(inside, "選擇的按鍵都在畫面裡")
	(menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "用這台裝置的")[0] as Button).pressed.emit()
	await settle()
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CloudSync.BACKUP))
	say(int(fake.item().xp) == 511 and int(kept.data.xp) == 900, "選這台的：上傳，被換掉的雲端那份有留底")
	fake.put_item(save(950, 91))
	Progress.add_xp(10)
	sync.now()
	await settle()
	(menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "用雲端的")[0] as Button).pressed.emit()
	await settle()
	kept = JSON.parse_string(FileAccess.get_file_as_string(CloudSync.BACKUP))
	say(Progress.xp == 950 and int(kept.data.xp) == 521 and CloudSync.clash.is_empty(), "選雲端的：換過來，這台原本的有留底")
	# 五、上傳的那一瞬間別台剛好也寫了：不會蓋掉
	device(CloudSync._memo.duplicate())
	Progress.add_xp(5)
	var old_item := fake.item()
	var moved: Dictionary = await fake._push(JSON.stringify(save(1)), "{\"xp\":0}")
	say(moved.get("moved", false) and fake.item() == old_item, "雲端和剛才看到的不一樣就不寫")
	# 六、連不上網路：說清楚，連上後自己補傳
	sync.now()
	await settle()
	fake.offline = true
	Progress.add_xp(5)
	await create_timer(0.6).timeout
	sync.now()
	await create_timer(2.5).timeout
	say(CloudSync.note.contains("連不上網路") and Progress.xp == 960, "斷線時進度還在，狀態講得清楚", CloudSync.note)
	fake.offline = false
	await create_timer(1.0).timeout
	for i in 120:
		await create_timer(0.1).timeout
		if int(fake.item().xp) == 960:
			break
	say(int(fake.item().xp) == 960, "連上後自己補傳", str(fake.item().xp))
	# 七、雲端內容壞掉、或是比較新的遊戲存的：不動它
	await settle()
	fake.doc.payload = {"stringValue": "這不是 JSON"}
	Progress.add_xp(1)
	await create_timer(0.6).timeout
	sync.now()
	await settle()
	say(fake.doc.payload.stringValue == "這不是 JSON" and CloudSync.note.contains("無法辨識"), "雲端內容無法辨識時不蓋掉它", CloudSync.note)
	var newer := save(5000)
	newer.v = CloudSave.FORMAT + 1
	fake.put_item(newer)
	sync.now()
	await settle()
	say(int(fake.item().xp) == 5000 and Progress.xp == 961 and CloudSync.note.contains("更新遊戲"), "雲端是新版遊戲存的就請玩家更新", CloudSync.note)
	# 八、全新的裝置登入：直接拿到進度；設定頁看得到狀態
	fake.put_item(save(700, 60))
	here(0)
	device()
	await settle()
	say(Progress.xp == 700 and Supply.earned == 60, "新裝置登入就拿到進度")
	menu.show_page("settings")
	await create_timer(1.2).timeout
	words = menu.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	say(words.any(func(w: String) -> bool: return w.contains("自動同步中　上次")), "設定頁寫著上次同步的時間")
	print("同步檢查 全部通過" if fails == 0 else "同步檢查 有 %d 項失敗" % fails)
	quit(1 if fails else 0)
