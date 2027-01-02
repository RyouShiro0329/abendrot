class_name LoadoutShop
extends RefCounted
## 整備頁每一個選項的狀態與動作：看內容、裝上、購買、升級，全部走這裡（主人 2026-12-26：點一下就直接買下去，有時候只是要看內容）。
## 規則：點選項只是看，什麼都不會改；要按「購買」才扣補給券，要按「裝上」才換上去；買了不會自動裝上。買不起、軍階不夠、還沒解鎖的也看得到內容，按鍵寫出還差什麼。
## 版面在 ui/loadout_page.gd；價格與擁有紀錄在 supply.gd，配備欄位在 battle/loadout.gd。

## 狀態：on 裝備中、own 已經有（或不用錢）、buy 要用補給券買、lock 還不能用
class Item:
	var id := ""
	var name := ""
	var text := ""                 # 說明
	var state := "own"
	var cost := 0                  # state 是 buy 時的價格
	var why := ""                  # state 是 lock 時的原因；buy 但錢不夠時寫還差幾張
	var tag := ""                  # 清單右邊的短標
	var verb := "裝上"
	var more := ""                 # 第二顆鍵（升級、改二型、再兌換一件）的字，空的就不顯示
	var more_cost := 0
	var more_ok := false

const MARKS := ["一", "二", "三"]
## 任務物資：攜帶選項 → 庫存與說明用哪一種
const CARRY_STORE := {"repair": "repair", "L": "ammo", "R": "ammo"}

static var _mods := {}

static func _mod_text(group: String, option: String) -> String:
	if _mods.is_empty():
		_mods = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/mods.json"))
	return str((((_mods.get(group, {}) as Dictionary).get("o", {}) as Dictionary).get(option, {}) as Dictionary).get("d", ""))

static func _rank(i: int) -> String:
	return str(Progress.RANKS[i][0])

## 要花錢的：夠不夠、還差幾張
static func _price(it: Item, cost: int) -> void:
	it.state = "buy"
	it.cost = cost
	it.tag = "%d 張" % cost
	if Supply.available() < cost:
		it.why = "還差 %d 張" % (cost - Supply.available())

static func _lock(it: Item, why: String, tag: String) -> void:
	it.state = "lock"
	it.why = why
	it.tag = tag

## 某一個分類的全部選項（分類代號同 Loadout.mod 的欄位，加上 kit 野戰套件、store 任務物資）
static func items(cat: String) -> Array[Item]:
	var out: Array[Item] = []
	if cat == "kit":
		out = _kits()
	elif cat == "store":
		out = _stores()
	elif cat == "paint":
		out = _paints()
	elif Fittings.SLOTS.has(cat):
		out = _fittings(cat)
	else:
		out = _mains(cat)
	for it in out:
		if it.state == "on":
			it.tag = {"store": "攜帶中", "paint": "使用中"}.get(cat, "裝備中")
	return out

static func item(cat: String, id: String) -> Item:
	for it in items(cat):
		if it.id == id:
			return it
	return null

## 現在裝的是哪一個
static func current(cat: String) -> String:
	if cat == "store":
		var c := str(Supply.stock.selected)
		return c if Supply.can_carry(c) else ""
	return str(Game.loadout.mod.get(cat, ""))

static func _mains(cat: String) -> Array[Item]:
	var out: Array[Item] = []
	for g: Array in Loadout.GROUPS:
		if g[0] != cat:
			continue
		for o: Array in g[2]:
			var it := Item.new()
			it.id = str(o[0])
			it.name = str(o[1])
			it.text = _mod_text(cat, it.id)
			if current(cat) == it.id:
				it.state = "on"
			elif not Progress.unlocked(cat, it.id):
				var need := str(Progress.node(str(Progress.UNLOCKS[cat][it.id])).get("n", ""))
				_lock(it, "要先投入天賦「%s」" % need, "需天賦")
			elif cat == "back" and str(Game.loadout.mod.eng) != "std":
				_lock(it, "大型引擎佔掉背部，不能掛", "不能掛")
			out.append(it)
	return out

static func _fittings(cat: String) -> Array[Item]:
	var out: Array[Item] = []
	for o: Dictionary in Fittings.slot(cat).get("o", []):
		var it := Item.new()
		it.id = str(o.id)
		var two := int(Supply.grades.get(it.id, 1)) == 2
		it.name = str(o.n) + ("　二型" if two else "")
		it.text = str(o.d)
		if current(cat) == it.id:
			it.state = "on"
		elif Progress.rank() < int(o.get("rank", 0)):
			_lock(it, "%s才能買（%d 張補給券）" % [_rank(int(o.rank)), int(o.cost)], _rank(int(o.rank)))
		elif not Supply.owned(cat, it.id):
			_price(it, int(o.cost))
		if it.id.begins_with("field_") and not two:
			it.text += "\n可改造為二型：第一項效果再強 25%。"
			if it.state == "on" or it.state == "own":
				_more(it, "改造為二型", Supply.GRADE_COST, Supply.can_grade(it.id))
		out.append(it)
	return out

static func _kits() -> Array[Item]:
	var none := Item.new()
	none.id = "none"
	none.name = "不裝野戰套件"
	none.text = "不帶野戰套件。"
	none.state = "on" if current("kit") == "none" else "own"
	var out: Array[Item] = [none]
	for k: Dictionary in Fittings.data().kits:
		var it := Item.new()
		it.id = str(k.id)
		var mark := Supply.kit_mark(it.id)
		it.name = str(k.n) + ("　%s型" % MARKS[mark - 1] if mark > 0 else "")
		it.text = str(k.d[maxi(mark, 1) - 1])
		if not it.text.contains("噸"):
			it.text += "\n重 %s 噸。" % str(k.w[maxi(mark, 1) - 1])
		if mark > 0:
			it.state = "on" if current("kit") == it.id else "own"
			it.text += "\n帶著撤離過 %d 場。" % int(Supply.sorties.get(it.id, 0))
			var cost := Supply.upgrade_cost(it.id)
			if cost >= 0:
				var need := int(Fittings.data().mk_rank[mark + 1])
				it.text += "\n%s型：%s" % [MARKS[mark], str(k.d[mark])]
				if int(Supply.sorties.get(it.id, 0)) < int(Fittings.data().mk_sort[mark + 1]):
					it.text += "\n帶著它撤離滿 %d 場，升級半價。" % int(Fittings.data().mk_sort[mark + 1])
				_more(it, "升級到%s型" % MARKS[mark] if Progress.rank() >= need else "%s可升%s型" % [_rank(need), MARKS[mark]], cost, Progress.rank() >= need and Supply.available() >= cost)
		elif Progress.rank() < Fittings.kit_rank():
			_lock(it, "%s才能買（%d 張補給券）" % [_rank(Fittings.kit_rank()), int(k.cost)], _rank(Fittings.kit_rank()))
		else:
			_price(it, int(k.cost))
		out.append(it)
	return out

static func _paints() -> Array[Item]:
	var out: Array[Item] = []
	for p: Dictionary in Paints.all():
		var it := Item.new()
		it.id = str(p.id)
		it.name = str(p.n)
		it.text = str(p.d)
		it.verb = "塗上"
		it.state = "on" if current("paint") == it.id else "own"
		out.append(it)
	return out

static func _stores() -> Array[Item]:
	var out: Array[Item] = []
	for c: Array in Supply.CARRY:
		var it := Item.new()
		it.id = str(c[0])
		it.name = str(c[1])
		it.verb = "這次帶上"
		if it.id == "":
			it.text = "這次出擊不帶任務物資。"
			it.state = "on" if current("store") == "" else "own"
		else:
			var key: String = CARRY_STORE[it.id]
			var st: Dictionary = Supply.STORES[key]
			var left := int(Supply.stock[key])
			it.text = "%s\n庫存 %d 件。每次出擊帶一件，沒用掉的撤離時帶回。" % [str(st.d), left]
			if left > 0:
				it.state = "on" if current("store") == it.id else "own"
				it.tag = "庫存 %d" % left
				_more(it, "再兌換一件", int(st.cost), Supply.available() >= int(st.cost))
			else:
				_price(it, int(st.cost))
		out.append(it)
	return out

static func _more(it: Item, text: String, cost: int, ok: bool) -> void:
	it.more = "%s（%d 張補給券）" % [text, cost]
	it.more_cost = cost
	it.more_ok = ok

## 用補給券買（不會自動裝上）
static func buy(cat: String, id: String) -> bool:
	var it := item(cat, id)
	if it == null or it.state != "buy" or it.why != "":
		return false
	match cat:
		"kit": return Supply.buy_kit(id)
		"store": return Supply.exchange(CARRY_STORE[id])
	return Supply.buy(cat, id)

## 裝上已經有的
static func equip(cat: String, id: String) -> bool:
	var it := item(cat, id)
	if it == null or it.state != "own":
		return false
	if cat == "store":
		Supply.stock.selected = id
		Supply.save()
		return true
	Game.loadout.mod[cat] = id
	if cat == "paint":
		Game.loadout.mod.painted = true
	Game.loadout.fix()
	Game.loadout.save()
	return true

## 第二顆鍵：升級套件、國籍件改二型、任務物資再兌換一件
static func upgrade(cat: String, id: String) -> bool:
	var it := item(cat, id)
	if it == null or it.more == "" or not it.more_ok:
		return false
	match cat:
		"kit": return Supply.upgrade_kit(id)
		"store": return Supply.exchange(CARRY_STORE[id])
	return Supply.grade(id)

## 假如換上這個選項，配備會變成怎樣（只拿來看模型與數值，不會真的換）
static func trial(cat: String, id: String) -> Loadout:
	var l := Loadout.new()
	l.mod = Game.loadout.mod.duplicate()
	if l.mod.has(cat):
		l.mod[cat] = id
		if str(l.mod.eng) != "std":
			l.mod.back = "none"
	return l

## 清單上寫的重量（沒有重量可寫的回傳空字串）
static func weight_text(cat: String, id: String) -> String:
	var w := -1.0
	match cat:
		"armR", "armL": w = Loadout.WEIGHT.w[id]
		"amR", "amL": w = Loadout.WEIGHT.am[id]
		"arm", "ad", "leg", "eng", "back": w = Loadout.WEIGHT[cat][id]
		"kit":
			var k := Fittings.kit(id)
			w = float(k.w[maxi(Supply.kit_mark(id), 1) - 1]) if not k.is_empty() else 0.0
		_:
			if Fittings.SLOTS.has(cat):
				w = float(Fittings.option(cat, id).get("w", 0.0))
	return "" if w < 0.0 else ("不佔重量" if w == 0.0 else "%.1f 噸" % w)

## 武器與手臂配不配：扛不動不能出擊，吃力是散布與裝填變差（規則在 Loadout.weights）。沒問題就回傳空字串
static func arm_warning(cat: String, id: String) -> String:
	if not (cat in ["armR", "armL", "amR", "amL"]):
		return ""
	var arm: Dictionary = trial(cat, id).weights().arms[cat.right(1)]
	var gun := cat.begins_with("arm")
	if arm.no:
		return "要重型臂" if gun else "扛不動"
	return "手臂吃力" if arm.heavy else ""
