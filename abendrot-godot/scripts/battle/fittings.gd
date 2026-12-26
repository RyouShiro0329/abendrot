class_name Fittings
extends RefCounted
## 細部改裝（砲口、裝填機構、防護配件、液壓、戰場支援模組、觀測與火控六個欄位）、國籍件、各國野戰套件的資料與效果（照舊版 prog.js）。
## 資料檔 assets/data/fittings.json 由 tools/bake_data.mjs 從舊版轉出來。
## factors() 把國籍件與套件的效果合成一組倍率（舊版的 kf），配備數值（battle/loadout.gd）與主砲數值（battle/player_control.gd）都拿它去乘。
## 細部改裝裡不是倍率的效果（消焰器、濕式彈架、煙霧彈…）由用到的地方各自看 mod 的欄位。

const SLOTS := ["muz", "breech", "skirt", "hyd", "sup", "fc"]
## 倍率的預設值。pen、ar、cap、kitHp 是加的，lock 是有沒有（預設 0），其餘是乘的（預設 1）
const BASE := {"sp": 1.0, "cd": 1.0, "pen": 0.0, "dmg": 1.0, "heD": 1.0, "heR": 1.0, "mvSp": 1.0, "rcl": 1.0, "hp": 1.0, "spd": 1.0, "turn": 1.0, "lame": 1.0,
	"loud": 1.0, "plate": 1.0, "ar": 0.0, "leg": 1.0, "gatCd": 1.0, "ammo": 1.0, "gat": 1.0, "cap": 0.0, "rel": 1.0, "rg": 1.0, "mine": 1.0, "rkt": 1.0, "kitHp": 0.0, "slope": 1.0, "lock": 0.0}

static var _data := {}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/fittings.json"))
	return _data

static func slot(k: String) -> Dictionary:
	for s: Dictionary in data().slots:
		if s.k == k:
			return s
	return {}

static func option(slot_key: String, id: String) -> Dictionary:
	for o: Dictionary in slot(slot_key).get("o", []):
		if o.id == id:
			return o
	return {}

static func kit(id: String) -> Dictionary:
	for k: Dictionary in data().kits:
		if k.id == id:
			return k
	return {}

static func kit_rank() -> int:
	return int(data().kit_rank)

## 細部改裝與套件加起來的重量
static func weight(mod: Dictionary) -> float:
	var w := 0.0
	for s in SLOTS:
		w += float(option(s, str(mod.get(s, "none"))).get("w", 0.0))
	var k := kit(str(mod.get("kit", "none")))
	if not k.is_empty():
		w += float(k.w[clampi(Supply.kit_mark(k.id), 1, 3) - 1])
	return w

## 國籍件與套件合起來的倍率。kit_alive＝英系套件還在不在（被打掉後只剩速度懲罰）
static func factors(mod: Dictionary, kit_alive := true) -> Dictionary:
	var out := BASE.duplicate()
	var k := kit(str(mod.get("kit", "none")))
	out.su = false
	if not k.is_empty():
		var fx: Dictionary = k.mk[clampi(Supply.kit_mark(k.id), 1, 3) - 1]
		out.su = k.id == "su"
		for stat: String in fx:
			if k.id == "uk" and not kit_alive and stat != "spd":
				continue
			out[stat] = float(fx[stat])
	for s in SLOTS:
		var o := option(s, str(mod.get(s, "none")))
		if o.get("fx") == null:
			continue
		var first := true
		for e: Array in o.fx:              # 二型只把第一項效果放大 1.25 倍
			var f := float(e[1])
			if first and int(Supply.grades.get(o.id, 1)) == 2:
				f = 1.0 + (f - 1.0) * 1.25
			out[e[0]] = float(out.get(e[0], 1.0)) * f
			first = false
	return out
