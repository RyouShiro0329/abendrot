extends Node
## 開機的第一步（主場景 scenes/boot.tscn）：有下載好的更新包就先掛上去，再進真正的主場景 scenes/main.tscn。
## 遊戲內更新（主人 2026-12-23：不要每次重新下載 APK）。新版的資料包由 ui/apk_updater.gd 下載到 user://update/game.pck；
## 這裡在載入任何遊戲內容之前把它掛到 res:// 上（ProjectSettings.load_resource_pack，引擎給更新檔用的正式功能），
## 之後載入的場景、程式、資料就都是新版的。
##
## 這支程式本身永遠是 APK 裡的舊版（它在掛更新包之前就載入了），所以要盡量短、不要用到遊戲裡的任何類別，
## 規則改了就要把 SHELL 加一、重新安裝 APK。
##
## 最重要的是不能把 App 弄到開不起來，所以更新包有任何一點不對就丟掉、用 APK 內建的內容：
##   一、沒有說明檔（meta.json），或大小和說明檔寫的不一樣（下載沒完成、檔案壞了）；
##   二、不是給這一代 App 本體用的（shell 不同：換過引擎、外掛或這支開機程式之後，舊的資料包不能用）；
##   三、沒有比 APK 內建的新（後來裝了更新的 APK，舊的更新包不能蓋回去）；
##   四、連續兩次用它開機都沒有開到標題畫面（標題畫面會刪掉 boot_pending；沒刪＝上次開機失敗）；
##   五、掛不上去（引擎說檔案不對）。
## 結果放在 Engine 的 meta 上給遊戲讀（不能用類別互相叫，這支是舊的）：update_shell＝App 本體第幾代、update_builtin＝APK 內建第幾版、
## update_mounted＝這次有沒有用更新包、update_note＝丟掉更新包的原因。

const SHELL := 1                 # App 本體是第幾代。換引擎版本、改外掛或權限、改這支程式的規則時加一，那一次更新就要重新安裝 APK
const MAX_FAILED_BOOTS := 2      # 連續幾次沒開到標題畫面就放棄這個更新包
const MAIN := "res://scenes/main.tscn"

func _ready() -> void:
	var dir := OS.get_user_data_dir().path_join("update")
	var builtin := code_of(FileAccess.get_file_as_string("res://apk_version.json") if FileAccess.file_exists("res://apk_version.json") else "")
	var r := resolve(dir, builtin)
	var mounted := false
	if r.path != "":
		mounted = ProjectSettings.load_resource_pack(r.path, true)
		if not mounted:
			discard(dir, "掛不上去")
			r.note = "掛不上去"
	Engine.set_meta("update_shell", SHELL)
	Engine.set_meta("update_builtin", builtin)
	Engine.set_meta("update_mounted", mounted)
	Engine.set_meta("update_note", r.note)
	get_tree().change_scene_to_file.call_deferred(MAIN)

static func code_of(json: String) -> int:
	var d: Variant = JSON.parse_string(json) if json != "" else null
	return int((d as Dictionary).get("code", 0)) if typeof(d) == TYPE_DICTIONARY else 0

static func discard(dir: String, why: String) -> void:
	for f in ["game.pck", "meta.json", "boot_pending", "game.pck.part"]:
		DirAccess.remove_absolute(dir.path_join(f))
	var e := FileAccess.open(dir.path_join("last_error.txt"), FileAccess.WRITE)
	if e:
		e.store_string(why + "\n")

static func failed_boots(dir: String) -> int:
	var p := dir.path_join("boot_pending")
	if not FileAccess.file_exists(p):
		return 0
	var t := FileAccess.get_file_as_string(p).strip_edges()
	return int(t) if t.is_valid_int() else MAX_FAILED_BOOTS      # 讀不懂就當成失敗過

## 決定這次開機要不要用更新包。回傳 {path: 更新包的路徑（空字串＝用內建的）, note: 丟掉的原因（沒有就空字串）}
static func resolve(dir: String, builtin_code: int) -> Dictionary:
	var pck := dir.path_join("game.pck")
	DirAccess.make_dir_recursive_absolute(dir)
	if not FileAccess.file_exists(pck):
		DirAccess.remove_absolute(dir.path_join("boot_pending"))
		return {"path": "", "note": ""}
	var why := check(dir, builtin_code)
	if why != "":
		discard(dir, why)
		return {"path": "", "note": why}
	var count := failed_boots(dir) + 1                  # 先讀舊的次數再開檔（開成寫入會先清空）
	var mark := FileAccess.open(dir.path_join("boot_pending"), FileAccess.WRITE)
	if mark == null:
		return {"path": "", "note": "寫不進記號"}
	mark.store_string("%d\n" % count)
	mark.close()
	return {"path": pck, "note": ""}

## 更新包有問題就回傳原因，沒問題回傳空字串
static func check(dir: String, builtin_code: int) -> String:
	if not FileAccess.file_exists(dir.path_join("meta.json")):
		return "沒有說明檔"
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("meta.json")))
	if typeof(meta) != TYPE_DICTIONARY:
		return "說明檔壞了"
	var f := FileAccess.open(dir.path_join("game.pck"), FileAccess.READ)
	var size := f.get_length() if f else -1
	if f:
		f.close()
	if int(meta.get("size", 0)) <= 0 or int(meta.get("size", 0)) != size:
		return "大小不對：說明檔 %d，實際 %d" % [int(meta.get("size", 0)), size]
	if int(meta.get("shell", 0)) != SHELL:
		return "不是給這一代 App 本體用的：資料包 %d，App %d" % [int(meta.get("shell", 0)), SHELL]
	if int(meta.get("code", 0)) <= builtin_code:
		return "沒有比 APK 內建的新：資料包第 %d 版，APK 第 %d 版" % [int(meta.get("code", 0)), builtin_code]
	if failed_boots(dir) >= MAX_FAILED_BOOTS:
		return "連續 %d 次開機都沒有開到標題畫面" % MAX_FAILED_BOOTS
	return ""
