class_name CloudSync
extends Node
## 雲端自動同步（主人 2027-01-01：「綁定了雲端但是每次都要上傳進度沒辦法自動更新的嗎像真的遊戲一樣」）。
## 登入過就自己跑，不必按上傳、下載。掛在選單（ui/menu.gd）底下，所以只在基地裡同步；作戰中進度先存在裝置上，回基地就上傳。
## 什麼時候看雲端：一開遊戲、剛登入、從背景切回來、每隔 EVERY 秒；這台裝置的進度一有變動（買東西、點天賦、換配備、打完一場），停 CALM 秒就傳。
## 誰蓋誰（decide）：記著上次同步完兩邊各長什麼樣子（MEMO），只有一邊變過就用變過的那一邊；兩邊都變過才問玩家（ui/cloud_ask.gd），沒選之前兩邊都不動。
## 第一次在這台裝置同步沒有紀錄可比：全新的就下載；經驗、補給券這些只會增加的數字有一邊全部不少於另一邊，就是它比較新；分不出來也問。
## 換掉的那一份都留一份在 BACKUP。

signal changed(pulled: bool)     # 同步狀態變了；pulled＝這台裝置的進度換成雲端的了

const MEMO := "user://cloud_sync.json"
const BACKUP := "user://cloud_backup.json"
const EVERY := 120.0
const CALM := 2.0
const RETRY := [5.0, 15.0, 60.0, 180.0]      # 連不上時隔多久再試
const LIMIT := 75.0              # 送出去這麼久沒回音就當作失敗（一次同步最多四個請求，正常幾秒內回來）

static var note := ""            # 給設定頁看的狀態
static var clash := {}           # 兩邊都有新進度：{uid, here, there, text}，等玩家選
static var _memo := {}           # {uid, here, there}：上次同步完兩邊內容的指紋；sent＝正在上傳、還不知道有沒有成功的那一份

var _wait := 0.0                 # 幾秒後再看雲端
var _op := ""                    # 正在等 peek 或 push
var _sent := ""                  # 正在上傳的內容
var _age := 0.0
var _fails := 0
var _tick := 0.0
var _last := ""                  # 這台裝置上次看到的指紋，用來等它停下來
var _uid := ""
var _halt := ""                  # 不能自己解決的問題（雲端內容壞掉、遊戲太舊），等玩家按「立即同步」

func _ready() -> void:
	if not CloudSave.available():
		set_process(false)
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(MEMO)) if FileAccess.file_exists(MEMO) else null
	_memo = d if d is Dictionary else {}
	clash = {}                       # 剛打完一場回來：重新比一次

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_wait = minf(_wait, 1.0) if _fails == 0 else 0.0

## 立即同步（設定頁的按鍵）
func now() -> void:
	_halt = ""
	_fails = 0
	_wait = 0.0
	clash = {}

func _process(dt: float) -> void:
	_wait -= dt
	_age += dt
	_tick -= dt
	if _tick > 0.0:
		return
	_tick = 0.5
	var st := CloudSave.state()
	var user: Variant = st.get("user")
	if user == null or str(user) == "":
		_uid = ""
		clash = {}
		return
	if str(user) != _uid:            # 剛登入、換了帳號
		_uid = str(user)
		_op = ""
		now()
		CloudSave.take()
	if _op != "":
		var r := CloudSave.take()
		if not r.is_empty() and str(r.get("uid", "")) == _uid and r.get("op") == _op:
			_op = ""
			_got(r)
		elif _age > LIMIT:
			_op = ""
			_got({"fail": "沒有回應"})
		return
	if _halt != "" or not clash.is_empty():
		return
	var mark := mark_of(CloudSave.snapshot())
	var calm := mark == _last
	_last = mark
	if not calm:
		_wait = minf(_wait, CALM) if _fails == 0 else _wait
		return
	if _wait <= 0.0:
		_start("peek")
		CloudSave.peek()

func _start(op: String) -> void:
	_op = op
	_age = 0.0
	if note == "" or op == "push":
		_say("正在同步…")

func _say(text: String, pulled := false) -> void:
	if note == text and not pulled:
		return
	note = text
	changed.emit(pulled)

func _got(r: Dictionary) -> void:
	if r.has("stop"):
		_halt = str(r.stop)
		_say(_halt)
	elif r.has("fail"):
		_wait = RETRY[mini(_fails, RETRY.size() - 1)]
		_fails += 1
		_say("還沒同步（%s），連上後會自動再試" % str(r.fail).trim_prefix("失敗："))
	elif r.has("moved"):             # 別台裝置剛寫過：馬上重看一次
		_wait = 0.0
	elif r.get("op") == "push":
		_synced(mark_of(_read(_sent)), mark_of(_read(_sent)))
		CloudSave.mirror(_sent)
	else:
		_compare(str(r.get("text", "")))

func _compare(text: String) -> void:
	var here := CloudSave.snapshot()
	var there := _read(text)
	if text != "" and (there.is_empty() or int(there.get("v", 1)) > CloudSave.FORMAT):
		_got({"stop": "雲端的進度是比較新的版本存的，請先更新遊戲" if not there.is_empty() else "雲端存檔格式無法辨識，為了不蓋掉它，沒有同步"})
		return
	match decide(here, there, _memo, _uid):
		"same":
			_synced(mark_of(here), mark_of(there))
		"push":
			_push(here, there, text)
		"pull":
			_pull(here, there, text)
		"ask":
			clash = {"uid": _uid, "here": here, "there": there, "text": text}
			_say("兩邊都有新進度，請選要用哪一份")

func _push(here: Dictionary, there: Dictionary, text: String) -> void:
	if not there.is_empty() and mark_of(there) != _memo.get("there", ""):
		_back_up("雲端", there)
	_sent = JSON.stringify(here)
	# 先記下要傳什麼：傳到一半進了戰場或被關掉，下次才認得雲端那份就是自己傳的，不會誤以為別台裝置玩過
	if _memo.get("uid", "") != _uid:
		_memo = {"uid": _uid, "here": "", "there": mark_of(there)}
	_memo.sent = mark_of(here)
	_write(MEMO, _memo)
	_start("push")
	CloudSave.push(_sent, text)

func _pull(here: Dictionary, there: Dictionary, text: String) -> void:
	if not fresh(here):
		_back_up("這台裝置", here)
	CloudSave.apply(there)
	CloudSave.mirror(text)
	_synced(mark_of(CloudSave.snapshot()), mark_of(there), true)

## 玩家選好了：cloud＝用雲端那一份
func choose(cloud: bool) -> void:
	var c := clash
	clash = {}
	if c.is_empty() or str(c.uid) != _uid:
		return
	if cloud:
		_pull(CloudSave.snapshot(), c.there, str(c.text))
	else:
		_back_up("雲端", c.there)
		_push(CloudSave.snapshot(), c.there, str(c.text))

func _synced(here: String, there: String, pulled := false) -> void:
	_fails = 0
	_wait = EVERY
	_memo = {"uid": _uid, "here": here, "there": there}
	_write(MEMO, _memo)
	_last = mark_of(CloudSave.snapshot())
	if _last != here:                # 上傳的這幾秒裡又有變動
		_wait = CALM
	var t := Time.get_time_dict_from_system()
	_say("自動同步中　上次 %02d:%02d" % [t.hour, t.minute], pulled)

static func _back_up(whose: String, d: Dictionary) -> void:
	_write(BACKUP, {"whose": whose, "at": Time.get_unix_time_from_system(), "data": d})

static func _write(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))

static func _read(text: String) -> Dictionary:
	var j := JSON.new()
	return j.data if text != "" and j.parse(text) == OK and j.data is Dictionary else {}

# ───────────── 誰比較新 ─────────────

## 進度內容的指紋：時間不算；先轉一次 JSON，整數和小數、剛讀回來的和正在用的才會一樣
static func mark_of(d: Dictionary) -> String:
	if d.is_empty():
		return ""
	var c: Dictionary = JSON.parse_string(JSON.stringify(d))
	c.erase("at")
	c.erase("v")
	return JSON.stringify(c).md5_text()

## 只會增加的數字：功勳、得到的補給券、花掉的補給券
static func _counts(d: Dictionary) -> Array:
	var s: Dictionary = d.get("supply", {}) if d.get("supply") is Dictionary else {}
	var k: Dictionary = s.get("stock", {}) if s.get("stock") is Dictionary else {}
	return [int(d.get("xp", 0)), int(s.get("earned", 0)), int(s.get("spent", 0)) + int(k.get("spent", 0))]

static func fresh(d: Dictionary) -> bool:
	return _counts(d).max() == 0 and (d.get("talents", []) as Array).is_empty()

## same 一樣、push 上傳、pull 下載、ask 問玩家
static func decide(here: Dictionary, there: Dictionary, memo: Dictionary, uid: String) -> String:
	var a := mark_of(here)
	var b := mark_of(there)
	if a == b:
		return "same"
	if there.is_empty():
		return "push"
	if fresh(here):
		return "pull"
	if memo.get("uid", "") == uid:
		var moved_here: bool = a != memo.here
		var moved_there: bool = b != memo.there and b != memo.get("sent", "")
		if moved_here and moved_there:
			return "ask"
		return "push" if moved_here else ("pull" if moved_there else "same")
	if memo.has("uid"):              # 這台裝置的進度原本是另一個帳號的：不能自己蓋過去
		return "ask"
	var x := _counts(here)
	var y := _counts(there)
	if range(3).all(func(i: int) -> bool: return x[i] >= y[i]):
		return "push"
	return "pull" if range(3).all(func(i: int) -> bool: return y[i] >= x[i]) else "ask"
