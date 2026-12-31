class_name BookData
extends RefCounted
## 戰地百科的資料（主人 2026-12-23：分類全部整理好；未來新增的都可以比照進百科）。
## 百科列出的是「座機＋單位目錄（assets/units/catalog.json）裡的每一台」，所以新單位只要進了目錄就會出現在百科，不用另外登記。
## 每一台的資料有兩個來源：
##   一、遊戲自己的單位資料（耐久、裝甲、武器規格、部位與作用）：規格表與「打掉之後會怎樣」都從這裡算，所以一定和實際玩起來一致，改了數值也不用回頭改字。
##   二、手寫的文字 assets/data/book.json（這個檔是正本，直接改）：分類、世代、職能、簡介、戰法、對策、各部位的說明。
##      沒寫到的單位照它的資料自動猜分類，文字留空——仍然看得到模型、規格與部位。
## 友軍（主人 2026-12-31：「百科也要多一個友軍的分類」）不在單位目錄裡，名單與組法在 world/ally_roster.gd；規格寫史實（book.json 的 facts，出處見 docs/HISTORY_SOURCES.md），
## 只有戰場上真的會被打的才寫耐久。友軍不寫「打掉之後會怎樣」。
## 分類（cats）：座機、友軍、步行機甲、戰車與車輛、列車、飛行器、火砲、碉堡工事、設施。

const TEXT_PATH := "res://assets/data/book.json"

static var _text := {}

static func text() -> Dictionary:
	if _text.is_empty():
		_text = JSON.parse_string(FileAccess.get_file_as_string(TEXT_PATH))
	return _text

static func cats() -> Array:
	return text().cats

## 一台單位的手寫資料（沒有就回傳空的）
static func note(file: String) -> Dictionary:
	return (text().units as Dictionary).get(file, {})

## 百科的全部項目：[{file, name, cat, gen, role, group}, …]，照分類、世代、名稱排好（友軍照名單的順序，group＝清單上的小標：軍艦、戰車、飛機…）
static func entries() -> Array:
	var list := [_entry("player", "鐵鷲 二型", {"player": true})]
	for e: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://assets/units/catalog.json")):
		list.append(_entry(str(e.file), str(e.name), {"kind": e.get("kind", "")}))
	for f in AllyRoster.LIST:
		list.append(_entry(f, f, {}))
	var order := {}
	var i := 0
	for c: Array in cats():
		order[c[0]] = i
		i += 1
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.cat != b.cat:
			return int(order.get(a.cat, 99)) < int(order.get(b.cat, 99))
		if a.gen != b.gen:
			return int(a.gen) < int(b.gen)
		if AllyRoster.has(a.file):
			return AllyRoster.LIST.find(a.file) < AllyRoster.LIST.find(b.file)
		return str(a.file) < str(b.file))
	return list

static func _entry(file: String, name: String, hint: Dictionary) -> Dictionary:
	var n := note(file)
	return {"file": file, "name": str(n.get("name", name)), "cat": str(n.get("cat", "me" if hint.get("player", false) else "")), "gen": int(n.get("gen", 0)), "role": str(n.get("role", "")), "group": str(n.get("group", ""))}

## 手寫資料沒有分類的單位：照它自己的資料猜（進百科時才知道，因為要先把單位載進來）
static func guess_cat(u: Unit) -> String:
	if u.is_player:
		return "me"
	var mv := BookDemo.move_kind(u)
	if mv == "fly":
		return "air"
	if mv == "rail":
		return "rail"
	if mv == "legs":
		return "leg"
	if mv == "drive":
		return "veh"
	var sp: Dictionary = u.data.get("sp") if u.data.get("sp") is Dictionary else {}
	if sp.is_empty() or str(sp.get("mode", "")) == "obs":
		return "site"
	return "fort" if float(sp.get("hhp", 0.0)) >= 2000.0 else "gun"

## 某個部位的手寫說明。可以寫給一整組共用：鑰匙寫 leg 就會套到 legL、legRB…每一條腿（trk、pod、fan 同理），個別的鑰匙優先
static func part_text(file: String, key: String) -> String:
	var texts: Dictionary = note(file).get("parts", {})
	if texts.has(key):
		return str(texts[key])
	var best := ""
	for k: String in texts:
		if covers(k, key) and k.length() > best.length():
			best = k
	return str(texts[best]) if best != "" else ""

## 文字的鑰匙 k 管不管得到部位 key：開頭相同就算。軍艦的部位中間有編號（main0g1＝第一座砲塔的第二根砲管），拿掉數字再比一次
static func covers(k: String, key: String) -> bool:
	var bare := ""
	for c in key:
		if not c.is_valid_int():
			bare += c
	return key.begins_with(k) or bare.begins_with(k)

## 這台單位的部位清單：[[鑰匙, 名稱], …]，第一個一定是「整台」。先車體本體，再照規格表的順序，其餘照資料順序
static func parts(u: Unit) -> Array:
	var afloat: bool = u is Warship or u.data.has("ramp")
	var out := [["all", "整艘" if afloat else ("整座" if u.is_static else "整台")]]
	var seen := {}
	for k: String in u.parts:
		if (u.parts[k] as Part).main:
			out.append([k, (u.parts[k] as Part).label])
			seen[k] = true
	var sp: Dictionary = u.data.get("sp") if u.data.get("sp") is Dictionary else {}
	for x: Array in sp.get("P", []):
		if u.parts.has(x[0]) and not seen.has(x[0]):
			out.append([str(x[0]), (u.parts[x[0]] as Part).label])
			seen[x[0]] = true
	for k: String in u.parts:
		if not seen.has(k):
			out.append([k, (u.parts[k] as Part).label])
	return out

## 這個部位在規格表裡擔任什麼作用（tur、gun、brain、eye、pow、feed、key、deco、eng、trk…；沒有就空字串）
static func role_of(u: Unit, key: String) -> String:
	var sp: Dictionary = u.data.get("sp") if u.data.get("sp") is Dictionary else {}
	for x: Array in sp.get("P", []):
		if str(x[0]) == key:
			return str(x[4])
	return ""

const EFFECT := {
	"tur": "方向機構。打掉後不能轉向，只能打原本對著的方向。",
	"gun": "武器本體。打掉後這件武器不能再開火。",
	"brain": "控制櫃，整座的大腦。打掉後整座停擺。",
	"eye": "觀測與測距。打掉後打不準，散布變成大約三倍。",
	"pow": "動力來源。打掉後只剩蓄壓器裡的存量，再打幾發就停。",
	"feed": "供彈機構。打掉後裝填變慢，大約要兩倍半的時間。",
	"key": "關鍵機構。打掉後失去戰鬥能力。",
	"door": "擋在弱點前面的裝甲。打掉之後才打得到裡面。",
	"deco": "附屬物。會擋子彈，打掉沒有其他影響。",
	"eng": "引擎。打掉後動彈不得。",
	"trk": "行走機構。打斷就趴窩，原地變成固定砲台。",
}

## 飛機的同一種部位，結果和地面車輛不一樣（battle/ai/enemy_ai.gd、battle/ai/air.gd）
const AIR := {
	"gun": "武器。打掉後這一具不能再開火；全部的武器都沒了就墜毀。",
	"eng": "引擎。打掉後失去動力，墜毀。",
	"key": "它唯一的眼睛。打掉就看不見路，不能再觀測彈著，墜毀。",
}

## 「打掉之後會怎樣」：從遊戲規則算出來的一句話
static func effect(u: Unit, key: String) -> String:
	var p: Part = u.parts.get(key)
	if p == null or AllyRoster.is_ally(u):
		return ""
	if p.main:
		return "本體。耐久歸零就是擊毀。" + ("裝甲分正面、側面、背面、頂面，繞到側後方比較好打穿。" if _faced(u, p) else "")
	if Hanging.lifts(p):
		return "升力來源。打掉就失去升力，墜毀。"
	var role := role_of(u, key)
	if u.data.get("air", false) and AIR.has(role):
		return AIR[role]
	if EFFECT.has(role):
		return EFFECT[role]
	if p.kind == "fan":
		return "升力來源。打掉就失去升力，墜毀。" if p.info.get("crash", false) or u.data.get("air", false) else "浮升風扇。打掉後行動變慢。"
	if p.kind == "track":
		return EFFECT.trk
	if p.kind == "plate":
		return "外掛裝甲板。先替車體擋彈，打掉後露出後面的車體。"
	if p.kind == "leg" or p.leg != null:
		if u.is_player:
			return "腿。座機的腿不會斷：受損會變慢，打壞就停擺、速度少將近一半，約 8 秒後自動應急。"
		return "腿。打斷後機身歪向那一邊；" + ("雙足機甲斷一條就倒下。" if u.data.get("biped", false) else "斷兩條就失去行動能力。")
	# 以下照 battle/combat.gd 的 break_part()，一條一條對
	if p.flag("ammo"):
		return "彈藥。打掉會殉爆，整台直接擊毀。"
	if p.flag("core"):
		return "反應爐。打掉後起火，一秒半後整台殉爆。"
	if p.flag("cap"):
		return "電容。打掉會放電，車體再損失 80 耐久。"
	if p.flag("pod"):
		return "火箭莢艙。打掉後有一半多的機會殉爆，車體再損失 70 耐久。"
	if u.is_player and (key == "cannon" or key == "gat"):
		return "手臂武器。受損會讓裝填、射速或散布變差，打壞就停擺、不能開火，十幾秒後自動應急。"
	if key == "tur":
		return "砲塔，裡面是戰鬥室與待發彈。" + ("打穿後有七成五的機會彈藥殉爆，沒殉爆也會癱瘓起火。" if not u.is_player and "utm".contains(u.kind if u.kind != "" else "u") else "打穿後癱瘓起火。")
	if key == "eng":
		return "引擎。打掉後起火。" + ("" if u.is_player else "車輛會停下來，而且將近一半的機會在幾秒後油料起火、整台殉爆。")
	if not u.is_player:
		return "可以單獨打掉。打掉之後，再打中這個位置的砲彈會直接算在本體上。"
	return "可以單獨打掉。"

static func _faced(u: Unit, p: Part) -> bool:
	return p.main and not u.is_player and not (u.kind != "" and Combat.STATIC_ARMOR.contains(u.kind))

const MODE := {"gun": "直射砲", "mg": "機槍", "auto": "機砲（彈夾連發）", "mort": "迫擊砲（曲射）", "how": "榴彈砲（曲射，由觀測所指揮）", "rock": "火箭齊射（曲射）",
	"coast": "海岸砲（打灘頭）", "flame": "噴火", "obs": "不開火，負責觀測回報", "dive": "俯衝掃射", "heli": "盤旋掃射"}

## 規格表：[[項目, 內容], …]。只列資料裡真的有的。armor＝這個部位四個方向的裝甲（BookStage._armor_of 算好傳進來）
static func specs(u: Unit, armor: Vector4) -> Array:
	var rows := []
	if AllyRoster.is_ally(u):
		rows.append_array(note(u.data.ally).get("facts", []))
		if u.data.has("hp"):
			rows.append(["耐久", "%d（戰場上）" % int(u.data.hp)])
		return rows
	var hull := u.hull()
	if hull:
		rows.append(["耐久", "%d" % int(hull.max_hp)])
		rows.append(["裝甲", "正面 %d　側面 %d　背面 %d　頂面 %d" % [int(armor.x), int(armor.y), int(armor.z), int(armor.w)] if _faced(u, hull) else "%d" % int(hull.armor)])
	var sp: Dictionary = u.data.get("sp") if u.data.get("sp") is Dictionary else {}
	if sp.has("mode"):
		rows.append(["武器", "不開火" if str(sp.mode) == "obs" and float(sp.get("see", 0.0)) <= 0.0 else str(MODE.get(str(sp.mode), str(sp.mode)))])
	if float(sp.get("rng", 0.0)) > 0.0:
		rows.append(["射程", ("%d～%d 公尺" % [int(sp.min), int(sp.rng)]) if float(sp.get("min", 0.0)) > 0.0 else "%d 公尺" % int(sp.rng)])
	if float(sp.get("pen", 0.0)) > 0.0:
		rows.append(["穿深／傷害", "%d／%d" % [int(sp.pen), int(sp.get("dmg", 0))]])
	if sp.get("he") is Array:
		rows.append(["爆風", "半徑 %.1f 公尺，傷害 %d" % [float(sp.he[0]), int(sp.he[1])]])
	if float(sp.get("cd", 0.0)) > 0.0:
		rows.append(["裝填", "%.1f 秒%s" % [float(sp.cd), "（一夾 %d 發）" % int(sp.clip) if sp.has("clip") else ""]])
	if float(sp.get("see", 0.0)) > 0.0:
		rows.append(["發現距離", "%d 公尺" % int(sp.see)])
	if float(sp.get("v", 0.0)) > 0.0:
		rows.append(["速度", "每秒 %.1f 公尺" % float(sp.v)])
	return rows
