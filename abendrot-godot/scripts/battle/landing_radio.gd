class_name LandingRadio
extends RefCounted
## 搶灘過場聽到的無線電，三艘戰艦各講各的話，字幕是中文：俾斯麥號講德文、羅德尼號英國腔英文、內華達號美國腔英文
## （主人 2026-12-30：「語音不要中文　可以是德文」、「可以增加英國腔跟美國腔的英文　這樣聽起來就更有聯軍的感覺了」、「湊齊英 美 德的戰艦 這樣開場就能讓他們各說各的」）。
## 一個位置一個人，聲音都不一樣，不要女聲（同一天：「不同位置我覺得聲音要不一樣」）。
## 只有戰艦這邊講話，登陸艇上的人不出聲（同一天：「全部都以戰艦那的為主」）；空戰那一段是羅德尼號的瞭望先發現敵機，噴火長機接著喊看到了，都是英國腔。
## 節奏（主人 2026-12-31：「台詞好像有點快 還沒看到彈著點就說台詞了」）：照原本的語速講，兩句之間隔 BREATH 秒，砲彈落下那一刻才喊「注意，彈著」，看得到土柱才報遠近。
## 口令照各國海軍的程序，一字不改；俚語接在口令後面（同一天：「英國可以講俚語 或是口語化例如Let's get this show on the road. 其他兩國也是」），出處在 docs/terms/。
## 「請求開火許可？」「准許開火」是俾斯麥號 1941 年在丹麥海峽開第一砲之前真的講過的（Frage Feuererlaubnis?／Feuererlaubnis!）。
## 觀測員報什麼，畫面就炸成什麼樣子（同一天：「畫面效果也要符合台詞　例如說是跨射之類的」），見 battle/naval_support.gd。
## 台詞的錄音在 assets/voice/landing/，一句一個檔，檔名就是這裡的代號；怎麼做出來的見 workbench/cand/voice/。

const LINES := {                 # 代號 → [誰, 字幕]；從 workbench/lines.json 的 open 那一組挑的，主人 2026-12-30 點過頭
	"boats": ["羅德尼號艦長", "登陸艇出發了。各艦，準備開火！"],      # 主人 2027-01-01 要的：黑畫面時就有人講話
	"loaded": ["俾斯麥號計算室", "全部砲塔裝填完畢！"],
	"ready": ["俾斯麥號槍砲官", "主砲備便，請求開火許可？"],
	"permit": ["俾斯麥號艦長", "准許開火！"],
	"fire_1": ["俾斯麥號槍砲官", "首輪齊射，放！"],
	"rod_ready": ["羅德尼號砲術軍官", "報告，備便，可以開火。"],
	"rod_open": ["羅德尼號艦長", "很好，動手吧！"],
	"rod_fire": ["羅德尼號砲術軍官", "全砲齊射，放！"],
	"nev_ready": ["內華達號砲塔", "全部砲塔就位備便。開工啦！"],
	"nev_plot": ["內華達號計算室", "諸元完成，瞄得分毫不差。"],
	"nev_fire": ["內華達號槍砲官", "開始射擊！給他們好看！"],
	"splash": ["俾斯麥號計算室", "注意，彈著！"],
	"nev_hit": ["內華達號校射機", "首輪直接命中！劃掉一門砲！"],
	"rod_straddle": ["羅德尼號觀測官", "跨射，漂亮！正中！"],
	"over": ["俾斯麥號觀測員", "遠彈！該死！"],
	"correct": ["俾斯麥號槍砲官", "減一百！馬上就中！"],
	"alarm": ["羅德尼號瞭望", "左舷警報！俯衝轟炸機，還有戰鬥機護航！"],
	"tally": ["噴火長機", "目視敵機！就在右邊！"],
	"battery": ["內華達號瞭望", "砲口火光！他們還手了！"],
	"boat_hit": ["羅德尼號瞭望", "一艘登陸艇挨了一發！其他的繼續往前衝！"],
	"fire_2": ["俾斯麥號槍砲官", "齊射，放！"],
	"straddle": ["俾斯麥號觀測員", "跨射！這就對了！"],
	"rapid": ["俾斯麥號槍砲官", "好，急速射！給我狠狠地打！"],
	"hit": ["俾斯麥號觀測員", "命中！打得正著！"],
}
## 哪個鏡頭的第幾秒講哪一句。跟著砲彈走的（splash、nev_hit、rod_straddle、over、battery、boat_hit、fire_2、straddle、rapid、hit）由 landing.gd 在那一刻叫 say()。
## 第一輪：開頭俾斯麥號的計算室報告裝填完畢，接著就喊「放」；羅德尼號、內華達號照各自海軍的程序講完整（報告備便 → 准許 → 放；砲塔備便 → 諸元完成 → 放，主人 2026-12-31：「其他船台詞可以完整」）。
## 下一艘的報告在這一艘還在打的時候就先進來，畫面才換過去（電影常用的聲音先行），所以多講了四句，全長只多幾秒。俾斯麥號那一整套（請求開火許可、准許開火）留到第二輪之前，那時自己的船快靠岸，剛好先靜一下。
const CUES := {
	"dawn": [[0.3, "boats"], [4.3, "loaded"]],
	"bismarck": [[0.05, "fire_1"], [2.5, "rod_ready"]],
	"rodney": [[0.15, "rod_open"], [2.1, "rod_fire"], [4.15, "nev_ready"]],
	"nevada": [[2.4, "nev_plot"], [4.5, "nev_fire"]],
	"eye": [[1.0, "correct"], [2.8, "alarm"]],
	"inbound": [[2.7, "tally"]],
	"shore": [[0.05, "ready"]],
	"bow": [[0.7, "permit"]],
}
const FOLDER := "res://assets/voice/landing/%s.ogg"
const HOLD := 0.5                # 講完之後，字幕再留幾秒
const MUTE := 1.6                # 沒有錄音的時候，字幕留幾秒
const BREATH := 0.25             # 上一句還沒講完，下一句等它講完再隔多久：無線電上一次只有一個人講話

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

## 過場結束或跳過。cut_off＝講到一半的也停，後面排隊的不講了
func stop(cut_off: bool) -> void:
	if cut_off:
		words = ""
		_queue.clear()
		Sound.i.speak(null)

## 還有話沒講完、字幕還沒收
func live() -> bool:
	return words != "" or not _queue.is_empty()
