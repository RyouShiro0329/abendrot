class_name Spec
extends RefCounted
## 接管火砲、工事、機動載具的規格判斷。規格表在單位資料的 sp 裡（照舊版 emplace.js、mobile.js）：
## mode 射擊方式、see 發現距離、rng 射程、min 最小射程、arc 射界、tr 轉速、cd 裝填、pen 穿深、dmg 傷害、spd 彈速、sp 散布、
## he［爆風半徑, 爆風傷害］、sc 落彈散布、P 零件表［鑰匙, 名稱, 耐久, 裝甲, 作用］。
## 零件的作用：tur 方向機構、gun 武器、brain 控制櫃、eye 觀測鏡、pow 動力、feed 供彈、key 關鍵機構、deco 附屬物。

static func of(u: Unit) -> Dictionary:
	var s: Variant = u.data.get("sp")
	return s if s is Dictionary else {}

## 擔任某個作用的零件是不是都還在（沒有那種零件也算在）
static func role_ok(u: Unit, role: String) -> bool:
	for x: Array in of(u).get("P", []):
		if str(x[4]) == role and u.parts.has(x[0]) and not (u.parts[x[0]] as Part).alive:
			return false
	return true

static func _alive(u: Unit, key: String) -> bool:
	return u.parts.has(key) and (u.parts[key] as Part).alive

static func _all_alive(u: Unit, role: String) -> bool:
	for x: Array in of(u).get("P", []):
		if str(x[4]) == role and not _alive(u, str(x[0])):
			return false
	return true

## 還能不能打：有關鍵機構就看它；否則武器、控制櫃、底座都要在，動力壞了還有幾發存量（res）
static func armed(u: Unit, reserve: int) -> bool:
	var s := of(u)
	var has_key := false
	for x: Array in s.get("P", []):
		if str(x[4]) == "key":
			has_key = true
	if has_key:
		return _all_alive(u, "key")
	var ctl := not u.parts.has("ctl") or _alive(u, "ctl")
	if str(s.get("mode", "")) == "how":
		return _all_alive(u, "gun") and ctl
	var base := not u.parts.has("base") or _alive(u, "base")
	var power_key := "pow" if u.parts.has("pow") else ("gen" if u.parts.has("gen") else "")
	var power := power_key == "" or _alive(u, power_key) or reserve > 0
	return _all_alive(u, "gun") and ctl and base and power
