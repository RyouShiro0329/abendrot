class_name Pierce
extends RefCounted
## 一發直射彈打在部位上的結果。combat.gd 算傷害、player_control.gd 的穿深指示都用這一份規則，不會準星說一套、打出去是另一套。
## 打不穿有三種，分開顯示（主人 2026-12-26：「沒擊穿跟跳彈是兩回事」）：
##   跳彈      斜著擦到金屬面，彈頭滑開、飛走（和面的法線夾 60 度以上）
##   無法擊穿  裝甲本身就比這種彈的穿深厚，正對著打也沒用；或者打在鋼筋混凝土、沙包上——要換位置、換彈種或改打弱點
##   未擊穿    正對著打是穿得過的，這一發斜了一點，等於裝甲變厚而擋下來——把角度打正就行
## 高爆彈碰到就炸，不會彈開；混凝土與沙包會被啃出一個坑，彈頭也不會滑走，所以這兩種都沒有跳彈。

enum { THROUGH, GLANCE, STUCK, SOLID }

const WORD := ["擊穿", "跳彈", "未擊穿", "無法擊穿"]
const GLANCE_COS := 0.5              # 入射角餘弦小於這個（和法線夾 60 度以上）就滑開
const MIN_COS := 0.3                 # 再怎麼斜，等效裝甲最多算到 3.3 倍

## 本體是混凝土或沙包的接管火砲工事（單位資料的 eid）
const BUNKERS := ["c677", "h669", "r667", "m272", "fcp", "ost", "tbmg", "tbmo", "tbr35", "gw34", "battgen", "fmg", "mgb"]
## 本體是建築的種類：碉堡 g、燃料庫與機庫與指揮所 y、導彈井 o、雷達塔 j
const BUILDINGS := "gyoj"
## 本體以外也是混凝土或沙包的部位
const WALLS := ["annex", "aroof", "wall"]

## 斜著打等於裝甲變厚
static func thickness(armor: float, ca: float) -> float:
	return armor / maxf(ca, MIN_COS)

## 這個部位是不是牆（混凝土、沙包、建築），不是裝甲鋼板
static func masonry(p: Part) -> bool:
	var u := p.unit
	if u.kind == "e":
		return (p.main and BUNKERS.has(str(u.data.get("eid", "")))) or WALLS.has(p.key)
	return p.main and u.kind != "" and BUILDINGS.contains(u.kind)

## pen 穿深、armor 這個方向的裝甲、ca 入射角餘弦（1＝正對著打）、wall 打在牆上、blunt 高爆彈
static func judge(pen: float, armor: float, ca: float, wall := false, blunt := false) -> int:
	if pen >= thickness(armor, ca):
		return THROUGH
	if ca < GLANCE_COS and not wall and not blunt:
		return GLANCE
	return SOLID if wall or pen < armor else STUCK
