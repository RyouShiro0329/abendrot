class_name Spec
extends RefCounted
## 接管火砲、工事、機動載具的規格判斷。規格表在單位資料的 sp 裡（照舊版 emplace.js、mobile.js）：
## mode 射擊方式、see 發現距離、rng 射程、min 最小射程、arc 射界、tr 轉速、cd 裝填、pen 穿深、dmg 傷害、spd 彈速、sp 散布、
## he［爆風半徑, 爆風傷害］、sc 落彈散布、P 零件表［鑰匙, 名稱, 耐久, 裝甲, 作用］。
## arc 有兩種意思：混凝土砲廓的射口（CASEMATES）打不出這個範圍；露天的砲位只是砲架本身轉得到的範圍，超出就整門轉過去（gunnery.gd 的 _lay）。
## 零件的作用：tur 方向機構、gun 武器、brain 控制櫃、eye 觀測鏡、pow 動力、feed 供彈、key 關鍵機構、door 擋在關鍵機構前面的裝甲、deco 附屬物。

## 從射口往外打的混凝土砲廓：站到射口側面或背後就打不到（資料的 eid）
const CASEMATES := ["c677", "h669", "r667", "m272"]
## 榴彈砲近距離平射（主人 2026-12-26：圓形砲坑裡的重砲很空曠卻不會轉過來打）。戰區連動的曲射打不到 160 公尺內（規格表的 min），走到跟前時改成放平直接打。
## 依據：德軍榴彈砲配有錐形裝藥反戰車彈（15 cm Gr 39 Hl/A，彈重約 25 公斤、初速約 460 公尺、500 公尺穿深資料寫 160～185 公釐），射速每分鐘 4 發。
## 換算照 docs/DESIGN.md「換算規則」；射程、傷害（錐形裝藥穿過去之後破壞力比同重的實心彈小，取和 8.8 公分相近）與轉速是判斷值。
## 打到什麼都會爆炸（burst［爆風半徑, 爆風傷害］，判斷值：查不到裝藥量的可靠來源）；貫穿 65 加爆風，打中一發合計約 120；原本單純貫穿 130，但每五發有一發從座機胯下穿過去，整體壓力差不多。
const DIRECT := {
	"sfh": {"rng": 120.0, "see": 70.0, "tr": 0.3, "cd": 12.0, "pen": 160.0, "dmg": 65.0, "burst": [8.0, 10.0], "spd": 42.0, "sp": 0.012, "big": 1, "har": 40.0},
}

static func casemate(u: Unit) -> bool:
	return CASEMATES.has(str(u.data.get("eid", "")))

## 近距離平射的數值，不會平射的回傳空的
static func direct(u: Unit) -> Dictionary:
	return DIRECT.get(str(u.data.get("eid", "")), {})

## 發現距離
static func see(u: Unit) -> float:
	return float(direct(u).get("see", of(u).get("see", 0)))

static func of(u: Unit) -> Dictionary:
	var s: Variant = u.data.get("sp")
	return s if s is Dictionary else {}

## 這個零件的作用，不在零件表裡的（本體）是空的
static func role(u: Unit, key: String) -> String:
	for x: Array in of(u).get("P", []):
		if str(x[0]) == key:
			return str(x[4])
	return ""

## 擔任某個作用的零件是不是都還在（沒有那種零件也算在）
static func role_ok(u: Unit, role: String) -> bool:
	for x: Array in of(u).get("P", []):
		if str(x[4]) == role and u.parts.has(x[0]) and not (u.parts[x[0]] as Part).alive:
			return false
	return true

## 曲射打不打得到離砲位 d 公尺的地方：min 是安全距離（砲彈信管來不及解除保險、爆風也會波及自己），rng 是最大射程。
## 每種砲的數字與依據見 docs/DESIGN.md〈砲兵射程與安全距離〉
static func in_reach(s: Dictionary, d: float) -> bool:
	return d >= float(s.get("min", 0.0)) and d <= float(s.get("rng", INF))

static func _alive(u: Unit, key: String) -> bool:
	return u.parts.has(key) and (u.parts[key] as Part).alive

static func _all_alive(u: Unit, role: String) -> bool:
	for x: Array in of(u).get("P", []):
		if str(x[4]) == role and not _alive(u, str(x[0])):
			return false
	return true

static func _any_alive(u: Unit, role: String) -> bool:
	for x: Array in of(u).get("P", []):
		if str(x[4]) == role and _alive(u, str(x[0])):
			return true
	return false

## 還能不能打：有關鍵機構就看它；否則武器、控制櫃、底座都要在，動力壞了還有幾發存量（res）
static func armed(u: Unit, reserve: int) -> bool:
	var s := of(u)
	var has_key := false
	for x: Array in s.get("P", []):
		if str(x[4]) == "key":
			has_key = true
	if has_key:
		return _all_alive(u, "key")
	if u.data.get("air", false):          # 飛機：還有一具武器能用、或還掛著炸彈就還能打
		return int(s.get("bomb", 0)) > 0 or _any_alive(u, "gun")
	var ctl := not u.parts.has("ctl") or _alive(u, "ctl")
	if str(s.get("mode", "")) == "how":
		return _all_alive(u, "gun") and ctl
	var base := not u.parts.has("base") or _alive(u, "base")
	var power_key := "pow" if u.parts.has("pow") else ("gen" if u.parts.has("gen") else "")
	var power := power_key == "" or _alive(u, power_key) or reserve > 0
	if u.parts.has("lamp") and _alive(u, "lamp") and (power_key == "" or _alive(u, power_key)):      # 哨站：機槍壞了，探照燈還亮著就還會替砲兵報座標
		return ctl and base
	return _all_alive(u, "gun") and ctl and base and power
