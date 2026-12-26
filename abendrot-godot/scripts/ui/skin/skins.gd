class_name Skins
extends RefCounted
## 介面風格的登記表（主人 2026-12-26：設定裡每一頁自己選風格，預設是最一開始的半透明金黑）。
## 外觀和版面是分開的：按鍵擺哪裡、有哪些功能，每種風格都一樣；風格只管顏色、字型、格子與按鍵怎麼畫（skin.gd）。
## 要加一種新風格：寫一個 extends UiSkin 的檔，在 LIST 與 make() 各加一行，七頁就都能選，設定頁會自己多一顆鍵。
## 右上角的敵人命中螢幕不歸風格管，選哪一種都一樣（tests/foe-screen.gd）。

const LIST := [["gold", "半透明金黑"], ["cockpit", "儀表板"], ["paper", "技術手冊"]]
const PAGES := [["battle", "戰場畫面", "儀表、按鍵、戰術地圖、撤離與損毀。右上角的敵人命中螢幕不受影響。"], ["home", "基地與出擊", ""], ["loadout", "整備改裝", ""], ["talents", "天賦", ""],
	["book", "戰地百科", ""], ["settings", "系統設定", "選單與戰場裡的設定。"], ["debrief", "任務結算", ""]]
const DEFAULT := "gold"

## 這一頁選的是哪一種。沒選過、或存檔裡是已經不存在的風格，就用預設的
static func chosen(page: String) -> String:
	var id := DevArgs.text("skin") if DevArgs.has("skin") else str(_saved().get(page, DEFAULT))      # 開發用：--skin=paper 全部頁面都用這一種
	return id if LIST.any(func(s: Array) -> bool: return s[0] == id) else DEFAULT

static func choose(page: String, id: String) -> void:
	var all := _saved().duplicate()
	all[page] = id
	Game.settings.skins = all

static func _saved() -> Dictionary:
	var d: Variant = Game.settings.get("skins")
	return d if d is Dictionary else {}

## 做出這一頁的風格，畫在 canvas 上（只查顏色、字型的話可以不給）
static func of(page: String, canvas: CanvasItem = null) -> UiSkin:
	return make(chosen(page), canvas)

static func make(id: String, canvas: CanvasItem = null) -> UiSkin:
	var k: UiSkin
	match id:
		"cockpit": k = CockpitSkin.new()
		"paper": k = PaperSkin.new()
		_: k = GoldSkin.new()
	k.id = id
	k.on = canvas
	return k
