class_name LandingRadio
extends RefCounted
## 搶灘過場聽到的無線電：旗艦的廣播和射控頻道，人聲講德文、字幕是中文（主人 2026-12-30：「語音不要中文　可以是德文」）。
## 只有戰艦這邊講話，登陸艇上的人不出聲（同一天：「全部都以戰艦那的為主」）。
## 前半段是開戰前演講；後半段照真的射擊程序：備便 → 請求開火許可 → 齊射 → 彈著 → 修正 → 裝填 → 再射。
## 「請求開火許可？」「准許開火」是俾斯麥號 1941 年在丹麥海峽開第一砲之前真的講過的（Frage Feuererlaubnis?／Feuererlaubnis!）。
## 觀測員報什麼，畫面就炸成什麼樣子（同一天：「畫面效果也要符合台詞　例如說是跨射之類的」），見 battle/naval_support.gd。
## 台詞的錄音在 assets/voice/landing/，一句一個檔，檔名就是這裡的代號；怎麼做出來的見 workbench/cand/voice/。

const LINES := {                 # 代號 → [誰, 字幕]
	"speech_1": ["艦隊司令", "全體艦艇注意，這裡是艦隊司令部。"],
	"speech_2": ["艦隊司令", "一年又一年，機器把我們逼到了海邊。"],
	"speech_3": ["艦隊司令", "各國剩下的兵力，今天全在這片海上。"],
	"speech_4": ["艦隊司令", "沒有第二支艦隊，也沒有第二次機會。"],
	"speech_5": ["艦隊司令", "機器不懂什麼是怕。我們懂，但我們還是來了。"],
	"speech_6": ["艦隊司令", "拿下這片灘頭，再也別讓出去。"],
	"speech_7": ["艦隊司令", "進攻開始，祝各位好運。"],
	"ready": ["槍砲官", "主砲全部備便，請求開火許可。"],
	"permit": ["艦隊司令", "准許開火。"],
	"fire_1": ["槍砲官", "全砲門齊射，放！"],
	"rodney": ["羅德尼號", "九門齊射，放！"],
	"splash": ["觀測員", "注意，彈著！"],
	"spot_1": ["觀測員", "一號目標命中。二號目標，遠彈五十。"],
	"correct": ["槍砲官", "減五十，裝填。"],
	"battery": ["觀測員", "砲口火光！岸砲在打登陸艇！"],
	"boat_hit": ["觀測員", "一艘登陸艇中彈，其餘繼續前進。"],
	"how_long": ["艦隊司令", "下一輪還要多久？"],
	"ten": ["槍砲官", "十秒！"],
	"fire_2": ["槍砲官", "裝填完畢，放！"],
	"straddle": ["觀測員", "跨射！"],
	"spot_2": ["觀測員", "命中，二號目標摧毀！"],
	"clear": ["艦隊司令", "通道打開了，全體登陸艇前進。"],
}
## 哪個鏡頭的第幾秒講哪一句。跟著砲彈落地走的（splash、spot_1、straddle、spot_2、clear）由 landing.gd 在那一刻呼叫 say
const CUES := {
	"train": [[0.7, "speech_1"], [6.2, "speech_2"]],
	"armada": [[0.4, "speech_3"], [4.5, "speech_4"]],
	"stand": [[0.7, "speech_5"]],
	"coast": [[0.5, "speech_6"], [4.0, "speech_7"]],
	"turret": [[0.4, "ready"], [3.2, "permit"], [4.6, "fire_1"]],
	"guns": [[0.5, "rodney"]],
	"eye": [[0.3, "correct"]],
	"battery": [[1.1, "battery"]],
	"shore": [[0.2, "boat_hit"], [3.25, "how_long"], [4.65, "ten"]],
}
const FOLDER := "res://assets/voice/landing/%s.ogg"
const HOLD := 0.5                # 講完之後，字幕再留幾秒
const MUTE := 2.6                # 沒有錄音的時候，字幕留幾秒

var words := ""                  # 現在的字幕（landing.gd 交給介面畫）
var said: Array[String] = []     # 講過哪幾句
var _next := 0
var _left := 0.0                 # 字幕還留幾秒

func cut() -> void:
	_next = 0

## t＝這個鏡頭演了幾秒
func step(scene: String, t: float, dt: float) -> void:
	_left -= dt
	if _left <= 0.0:
		words = ""
	var list: Array = CUES.get(scene, [])
	if _next < list.size() and t >= list[_next][0]:
		say(list[_next][1])
		_next += 1

func say(key: String) -> void:
	var file := FOLDER % key
	var voice: AudioStream = load(file) if ResourceLoader.exists(file) else null
	words = "%s：%s" % LINES[key]
	_left = MUTE
	if voice:
		_left = voice.get_length() + HOLD
		Sound.i.speak(voice)
	said.append(key)

## 過場結束或跳過：字幕收掉。cut_off＝講到一半的也停
func stop(cut_off: bool) -> void:
	words = ""
	if cut_off:
		Sound.i.speak(null)
