class_name KillText
extends RefCounted
## 打掉敵人時寫什麼。要說清楚打掉的是什麼，不可以一律叫「敵機」（主人 2026-12-28）。
## 橫幅＝「種類 名稱　結果」：「反戰車砲 PaK 40　摧毀」「中戰車 Totenmesse　擊毀　彈藥殉爆」「彈著觀測機 Totenvogel　擊落」。
## 戰場上的大字只寫結果。

## 規格表沒有寫種類（sp.cat）的單位：代號，或「代號/子類」→ 種類
const KINDS := {
	"": "四足機甲", "w": "兩足自走砲", "c": "三足指揮機", "n": "機槍爬蟲", "i": "原型機",
	"t": "主力戰車", "t/cas": "驅逐戰車", "u": "浮空戰車", "s": "氣墊偵察艇", "z": "自爆車", "k": "反戰車砲",
	"v": "攻擊直升機", "d": "無人機", "b": "俯衝轟炸機",
	"r/L": "裝甲機關車", "r/G": "列車砲車", "r/M": "列車導彈車", "r/F": "列車防空車",
	"y": "油庫", "y/H": "機庫", "y/L": "指揮所", "o": "導彈井", "j": "雷達站"}
const LIGHT := "武裝輕車"         # 規格表寫「雜魚」的（半履帶機車、兩棲輕車）：那是出場的分量，不是種類

static func kind(u: Unit) -> String:
	var sp: Dictionary = u.data.get("sp") if u.data.get("sp") is Dictionary else {}
	if sp.has("cat"):
		return LIGHT if str(sp.cat) == "雜魚" else str(sp.cat)
	var sub := "cas" if u.data.get("cas", false) else str(u.data.get("sub", ""))      # cas＝固定砲室，沒有會轉的砲塔
	return str(KINDS.get("%s/%s" % [u.kind, sub], KINDS.get(u.kind, "敵人")))

## 名稱：括號裡的補充不寫。名稱本身已經說出種類的（野戰機槍陣地、sFH 18 重榴彈砲），前面就不再加
static func title(u: Unit) -> String:
	var name := str(u.data.get("name", "")).get_slice("（", 0)
	var k := kind(u)
	return name if name.contains(k) else ("%s %s" % [k, name]).strip_edges()

## 飛機是擊落，蓋在地上的是摧毀，其他是擊毀；武器全壞但沒有炸掉的是失去戰力
static func result(u: Unit, ammo: bool) -> String:
	if u.data.get("air", false):
		return "擊落"
	if not ammo:
		return "失去戰力"
	return "摧毀" if _fixed(u) else "擊毀"

static func banner(u: Unit, ammo: bool) -> String:
	return "%s　%s%s" % [title(u), result(u, ammo), "　彈藥殉爆" if ammo and _loaded(u) else ""]

static func big(u: Unit, ammo: bool) -> String:
	var r := result(u, ammo)
	return "喪失戰鬥能力" if r == "失去戰力" else r

static func _fixed(u: Unit) -> bool:
	return (u.is_static or u.kind == "k") and not u.on_rails()

## 有沒有彈藥可以殉爆：油庫、機庫、指揮所、雷達站、觀測所、發電機碉堡都沒有
static func _loaded(u: Unit) -> bool:
	var sp: Dictionary = u.data.get("sp") if u.data.get("sp") is Dictionary else {}
	return u.kind != "y" and u.kind != "j" and str(sp.get("mode", "")) != "obs"
