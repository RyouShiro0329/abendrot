class_name MessageFilter
extends RefCounted
## 哪些戰場訊息要顯示（主人 2026-12-18、12-19 定案，docs/DESIGN.md「戰場提示」，照舊版 game.js 的 QUIET 與 WARN）：
## 敵人的一般動靜（發現、瞄準、裝填、落點、支援、包抄…）不顯示，免得滿畫面都是字；
## 衝著座機來、沒注意到就會吃大虧的（空中攻擊、被直升機鎖定、火箭齊射與空襲、被人觀測彈著、頭目大招、中埋伏、灘頭火網）一定顯示，而且同時出橫幅，敵人在畫面外也看得到。

const QUIET := "發現|伏擊|後撤|包抄|支援|瞄準|裝填|落點|升出坑口|換位置|換陣地|來襲|標定|收到座標|俯衝|三聯砲|井開啟|豎起|充能|引信|返航|指揮鏈接|準備發射|中了埋伏|砲擊　還有|門砲$|升起雲梯$|^炸彈$|^噴火$|正在打登陸艇"
const WARN := "俯衝|低空掃射|火箭鎖定|空襲機隊來襲|火箭齊射來襲|彈著觀測中|觀測彈著|彈著觀測機在頭上|把你的座標|軌道砲充能|光束砲充能|準備發射|導彈井開啟|陵寢列車砲開火|中了埋伏|潮間帶"
const OWN := "^裝填中$"           # 座機自己的動作，字剛好和敵人的一樣

static var _quiet := RegEx.create_from_string(QUIET)
static var _warn := RegEx.create_from_string(WARN)
static var _own := RegEx.create_from_string(OWN)

static func warns(text: String) -> bool:
	return _warn.search(text) != null

static func shows(text: String) -> bool:
	return _quiet.search(text) == null or warns(text) or _own.search(text) != null
