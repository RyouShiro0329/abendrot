class_name Supply
extends RefCounted
## 補給券與買來的東西（照舊版）。存在裝置上（user://supply.json）。
## 補給券怎麼來：擊毀敵方單位（每場作戰任務最多 8 張）、每完成一項作戰目標 10 張、任務完成並撤離的任務獎勵。
## 補給券怎麼花：回基地的維修費（battle/repair_bill.gd）、細部改裝與國籍件、國籍件改二型、各國野戰套件與升級、任務物資。主要配備與天賦不用補給券。
## 細部改裝與套件的資料表在 battle/fittings.gd。

const PATH := "user://supply.json"
## 擊毀各種單位得到的補給券（沒列的是 1；無人機與自走蜘蛛每 3 台 1 張，自爆車每 4 台 1 張）
const KILL := {"t": 2, "h": 3, "a": 2, "k": 2, "w": 3, "b": 2, "r": 3, "y": 2, "o": 4, "j": 3, "i": 20}
const KILL_CAP := 8              # 一場作戰任務的擊毀券上限
const OBJECTIVE := 10            # 每完成一項作戰目標
const GRADE_COST := 10           # 國籍件改二型
const STORES := {"repair": {"n": "搶修備件", "cost": 10, "d": "這次出擊多帶 2 份備件（基本 2 份）。停車後按住「維修」用一份備件，時間縮短到三成五，並修回車體 25%。用剩 2 份以上就算沒用到，會帶回庫存。"},
	"ammo": {"n": "預備彈箱", "cost": 12, "d": "停下來作業 3 秒，把指定那隻手臂的武器補回出擊時的彈量。"}}
## 出擊攜帶的選項：repair 搶修備件、L 左手彈箱、R 右手彈箱（兩種彈箱都用預備彈箱的庫存）、空字串＝不帶
const CARRY := [["", "不攜帶"], ["repair", "搶修備件"], ["L", "左手彈箱"], ["R", "右手彈箱"]]

static var earned := 0           # 累計得到的補給券
static var spent := 0            # 花在購買與升級上的
static var own := {}             # "欄位:選項" → 1（買過的細部改裝與國籍件）
static var kits := {}            # 套件代號 → 型號（1～3）
static var sorties := {}         # 套件代號 → 帶著它撤離過幾場（熟練了升級半價）
static var grades := {}          # 國籍件代號 → 2（改成二型）
static var stock := {"repair": 0, "ammo": 0, "spent": 0, "selected": ""}
static var kit_on := true        # 英系套件這次還在不在（被打掉後要撤離回基地才修好）
static var frozen := false       # 開發測試用：不存檔
static var _loaded := false

static func load_all() -> void:
	if _loaded:
		return
	_loaded = true
	if FileAccess.file_exists(PATH):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary:
			restore(d)

## 存檔與雲端存檔用的整份資料
static func snapshot() -> Dictionary:
	load_all()
	return {"earned": earned, "spent": spent, "own": own, "kits": kits, "sorties": sorties, "grades": grades, "stock": stock, "kit_on": kit_on}

static func restore(d: Dictionary) -> void:
	_loaded = true
	earned = int(d.get("earned", 0))
	spent = int(d.get("spent", 0))
	own = d.get("own", {})
	kits = d.get("kits", {})
	sorties = d.get("sorties", {})
	grades = d.get("grades", {})
	kit_on = bool(d.get("kit_on", true))
	var s: Dictionary = d.get("stock", {})
	stock = {"repair": int(s.get("repair", 0)), "ammo": int(s.get("ammo", 0)), "spent": int(s.get("spent", 0)), "selected": str(s.get("selected", ""))}

static func save() -> void:
	if frozen:
		return
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(snapshot()))

## 現在可以花的補給券
static func available() -> int:
	load_all()
	return maxi(0, earned - spent - int(stock.spent))

static func earn(n: int) -> void:
	load_all()
	earned += n
	save()

## 細部改裝的某個選項能不能用：免費的不用買
static func owned(slot: String, option: String) -> bool:
	load_all()
	return int(Fittings.option(slot, option).get("cost", 0)) <= 0 or own.has(slot + ":" + option)

## 還不能選的原因（空字串＝可以選）
static func blocked(slot: String, option: String) -> String:
	var o := Fittings.option(slot, option)
	if Progress.rank() < int(o.get("rank", 0)):
		return "%s可買" % str(Progress.RANKS[int(o.rank)][0])
	if not owned(slot, option):
		return "%d 補給券" % int(o.cost)
	return ""

static func _pay(cost: int) -> bool:
	if available() < cost:
		return false
	spent += cost
	return true

## 買一個細部改裝或國籍件
static func buy(slot: String, option: String) -> bool:
	var o := Fittings.option(slot, option)
	if o.is_empty() or owned(slot, option) or Progress.rank() < int(o.get("rank", 0)) or not _pay(int(o.cost)):
		return false
	own[slot + ":" + option] = 1
	save()
	return true

## 國籍件改二型
static func can_grade(part: String) -> bool:
	return part.begins_with("field_") and int(grades.get(part, 1)) < 2 and available() >= GRADE_COST

static func grade(part: String) -> bool:
	if not can_grade(part) or not _pay(GRADE_COST):
		return false
	grades[part] = 2
	save()
	return true

static func kit_mark(id: String) -> int:
	load_all()
	return int(kits.get(id, 0))

static func buy_kit(id: String) -> bool:
	var k := Fittings.kit(id)
	if k.is_empty() or kit_mark(id) > 0 or Progress.rank() < Fittings.kit_rank() or not _pay(int(k.cost)):
		return false
	kits[id] = 1
	sorties[id] = 0
	save()
	return true

## 套件升到下一型要多少補給券（帶著它撤離夠多場就半價）；不能再升回傳 -1
static func upgrade_cost(id: String) -> int:
	var next := kit_mark(id) + 1
	if next < 2 or next > 3:
		return -1
	var cost := int(Fittings.data().mk_cost[next])
	return cost / 2 if int(sorties.get(id, 0)) >= int(Fittings.data().mk_sort[next]) else cost

static func upgrade_kit(id: String) -> bool:
	var next := kit_mark(id) + 1
	var cost := upgrade_cost(id)
	if cost < 0 or Progress.rank() < int(Fittings.data().mk_rank[next]) or not _pay(cost):
		return false
	kits[id] = next
	save()
	return true

## 付維修費（金額由 battle/repair_bill.gd 算，不會超過這場賺到的一半）
static func pay_repair(n: int) -> void:
	load_all()
	if n > 0:
		spent += n
		save()

## 兌換一件任務物資放進庫存
static func exchange(store: String) -> bool:
	var cost := int(STORES[store].cost)
	if available() < cost:
		return false
	stock.spent = int(stock.spent) + cost
	stock[store] = int(stock[store]) + 1
	save()
	return true

static func _stock_key(carry: String) -> String:
	return "repair" if carry == "repair" else ("ammo" if carry == "L" or carry == "R" else "")

static func can_carry(carry: String) -> bool:
	load_all()
	return carry == "" or int(stock[_stock_key(carry)]) > 0

## 出擊：從庫存拿出選好的那一件，回傳帶了什麼（空字串＝沒帶）
static func issue() -> String:
	load_all()
	var c := str(stock.selected)
	if c == "" or not can_carry(c):
		return ""
	stock[_stock_key(c)] = int(stock[_stock_key(c)]) - 1
	save()
	return c

## 回基地：沒用掉的那一件放回庫存
static func give_back(carry: String) -> void:
	if carry != "":
		stock[_stock_key(carry)] = int(stock[_stock_key(carry)]) + 1
		save()
