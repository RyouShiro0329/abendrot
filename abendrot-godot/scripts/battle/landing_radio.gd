class_name LandingRadio
extends RefCounted
## 搶灘過場聽到的無線電，聯軍各講各的話，字幕是中文：俾斯麥號的艦隊司令與槍砲官講德文，羅德尼號是英國腔英文，觀測員是美國腔英文
## （主人 2026-12-30：「語音不要中文　可以是德文」、「可以增加英國腔跟美國腔的英文　這樣聽起來就更有聯軍的感覺了　讓另一艘軍艦可以用英文」）。
## 一個位置一個人，聲音都不一樣（同一天：「不同位置我覺得聲音要不一樣」）。
## 只有戰艦這邊講話，登陸艇上的人不出聲（同一天：「全部都以戰艦那的為主」）。
## 照真的射擊程序：備便 → 請求開火許可 → 齊射 → 彈著 → 修正 → 裝填 → 再射。
## 「請求開火許可？」「准許開火」是俾斯麥號 1941 年在丹麥海峽開第一砲之前真的講過的（Frage Feuererlaubnis?／Feuererlaubnis!）。
## 觀測員報什麼，畫面就炸成什麼樣子（同一天：「畫面效果也要符合台詞　例如說是跨射之類的」），見 battle/naval_support.gd。
## 台詞的錄音在 assets/voice/landing/，一句一個檔，檔名就是這裡的代號；怎麼做出來的見 workbench/cand/voice/。

const LINES := {                 # 代號 → [誰, 字幕]
	"ready": ["槍砲官", "主砲全部備便，請求開火許可。"],
	"permit": ["艦隊司令", "准許開火。"],
	"fire_1": ["槍砲官", "全砲門齊射，放！"],
	"rodney": ["羅德尼號", "九門齊射，放！"],
	"splash": ["觀測員", "注意，彈著！"],
	"spot_1": ["觀測員", "一號目標命中。二號目標，遠彈五十。"],
	"correct": ["槍砲官", "減五十，裝填。"],
	"battery": ["觀測員", "砲口火光！岸砲在打登陸艇！"],
	"boat_hit": ["觀測員", "一艘登陸艇中彈，其餘繼續前進！"],
	"how_long": ["艦隊司令", "下一輪還要多久？"],
	"ten": ["槍砲官", "十秒！"],
	"loading": ["羅德尼號", "羅德尼號還在裝填，三十秒！"],
	"fire_2": ["槍砲官", "裝填完畢，放！"],
	"straddle": ["觀測員", "跨射！"],
	"spot_2": ["觀測員", "命中，二號目標摧毀！"],
}
## 哪個鏡頭的第幾秒講哪一句。跟著砲彈走的（splash、spot_1、battery、boat_hit、fire_2、straddle、spot_2）由 landing.gd 在那一刻呼叫 say
const CUES := {
	"turret": [[0.15, "ready"], [2.9, "permit"], [4.0, "fire_1"]],
	"guns": [[0.15, "rodney"]],
	"eye": [[1.75, "correct"]],
	"well": [[3.1, "how_long"]],
	"shore": [[0.05, "ten"], [1.4, "loading"]],
}
const FOLDER := "res://assets/voice/landing/%s.ogg"
const HOLD := 0.5                # 講完之後，字幕再留幾秒
const MUTE := 1.6                # 沒有錄音的時候，字幕留幾秒
const BREATH := 0.12             # 上一句還沒講完，下一句等它講完再隔多久：無線電上一次只有一個人講話

var words := ""                  # 現在的字幕（landing.gd 交給介面畫）
var said: Array[String] = []     # 講過哪幾句
var _next := 0
var _left := 0.0                 # 字幕還留幾秒
var _busy := 0.0                 # 這一句還要講幾秒
var _queue: Array[String] = []   # 等著講的

func cut() -> void:
	_next = 0

## t＝這個鏡頭演了幾秒
func step(scene: String, t: float, dt: float) -> void:
	_left -= dt
	_busy -= dt
	if _left <= 0.0:
		words = ""
	var list: Array = CUES.get(scene, [])
	if _next < list.size() and t >= list[_next][0]:
		say(list[_next][1])
		_next += 1
	if _busy <= 0.0 and not _queue.is_empty():
		_talk(_queue.pop_front())

func say(key: String) -> void:
	_queue.append(key)
	if _busy <= 0.0 and _queue.size() == 1:
		_talk(_queue.pop_front())

func _talk(key: String) -> void:
	var file := FOLDER % key
	var voice: AudioStream = load(file) if ResourceLoader.exists(file) else null
	words = "%s：%s" % LINES[key]
	_left = MUTE
	_busy = 0.0
	if voice:
		_left = voice.get_length() + HOLD
		_busy = voice.get_length() + BREATH
		Sound.i.speak(voice)
	said.append(key)

## 過場結束或跳過：字幕收掉。cut_off＝講到一半的也停
func stop(cut_off: bool) -> void:
	words = ""
	_queue.clear()
	if cut_off:
		Sound.i.speak(null)
