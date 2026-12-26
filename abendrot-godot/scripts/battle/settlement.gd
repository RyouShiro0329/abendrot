class_name Settlement
extends RefCounted
## 一場作戰的結算。主人 2026-12-26 定案：一場作戰要一口氣打完，沒有中途存檔（日後連線時戰場在隊長的手機上算，也不必處理存檔對不起來）。
## 撤離、座機被擊毀、打到一半被關掉都走同一條路：draft() 抄下這一刻的戰果，apply() 發任務獎勵、扣維修費、寫進 Game.result。
## 作戰中每隔 EVERY 秒，以及完成目標、切到背景、座機被擊毀時，用 keep() 把 draft 寫進 PATH；正常結束就刪掉。
## 開遊戲時這個檔還在，就是上一場打到一半被關掉（滑掉、沒電、被系統收走）：settle() 照最後寫下的那一份補結算，等於當場撤離。
## 擊毀與作戰目標的功勳、補給券是當下就存檔的（ledger.gd），這裡不會重複發。

const PATH := "user://battle.json"
const FORMAT := 1
const EVERY := 10.0

static var unread := false       # 補結算的結果還沒給玩家看過（標題畫面進基地時先顯示結算頁）

static func draft(battle: Node, won: bool, reason: String) -> Dictionary:
	var ms: Dictionary = (battle.map.info.get("ms", [{}]) as Array)[0]
	var tp: Dictionary = battle.ledger.tp.duplicate()
	tp.mission = int(ms.get("tp", 0)) if won else 0
	var obs: Array = battle.mission.objectives.map(func(ob: Mission.Objective) -> Dictionary: return {"n": ob.name, "done": ob.done()})
	return {"v": FORMAT, "mission": battle.mission.title, "won": won, "reason": reason, "kills": battle.hud.kills, "time": battle._clock, "objectives": obs,
		"xp": battle.ledger.xp, "prize_xp": int(ms.get("xp", 0)) if won else 0, "vouchers": tp, "rank0": battle.ledger.rank0,
		"bill": RepairBill.make(battle.pilot.repair, int(tp.kill) + int(tp.goal) + int(tp.mission)),
		"alive": battle.player.alive, "item": battle.pilot.repair.unused_item(), "kit": str(Game.loadout.mod.kit), "evac": true,
		"stats": battle.combat.stats.report(battle)}

## 發獎勵、扣維修費、整理成結算頁要的資料
static func apply(d: Dictionary) -> void:
	drop()                             # 先刪再算：中間當掉也不會扣兩次
	Supply.load_all()
	Progress.load_all()
	var tp: Dictionary = d.vouchers
	if int(tp.mission) > 0:
		Supply.earn(int(tp.mission))
	if int(d.prize_xp) > 0:
		Progress.add_xp(int(d.prize_xp))
	Supply.pay_repair(int(d.bill.paid))
	if d.alive:                        # 座機回得來：沒用掉的任務物資帶回去，被打掉的英系套件修好；真的撤離才讓套件多一場熟練
		Supply.give_back(str(d.item))
		if d.evac and str(d.kit) != "none":
			Supply.sorties[d.kit] = int(Supply.sorties.get(d.kit, 0)) + 1
		Supply.kit_on = true
		Supply.save()
	Game.result = {mission = d.mission, won = d.won, cut = not d.evac and d.alive, reason = d.reason, kills = int(d.kills), time = float(d.time), objectives = d.objectives, xp = int(d.xp) + int(d.prize_xp),
		vouchers = tp, bill = d.bill, rank = Progress.rank_name(), promoted = Progress.rank_name() != str(d.rank0), stats = d.stats}

## 作戰中把目前的戰果寫下來
static func keep(battle: Node) -> void:
	if Supply.frozen:
		return
	var done: bool = battle.mission.completed()
	var d := draft(battle, done, battle.lost_text() if not battle.player.alive else ("作戰目標已完成，中途離開" if done else "作戰中途離開"))
	d.evac = false
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))

static func drop() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)

## 開遊戲時呼叫：上一場沒打完就補結算。回傳有沒有補
static func settle() -> bool:
	if not FileAccess.file_exists(PATH):
		return false
	var json := JSON.new()
	var d: Variant = json.data if json.parse(FileAccess.get_file_as_string(PATH)) == OK else null
	if not (d is Dictionary and int(d.get("v", 0)) == FORMAT and d.has_all(["vouchers", "bill", "stats", "objectives"])):
		drop()                         # 寫到一半沒電、檔案壞掉：不罰也不發
		return false
	apply(d)
	unread = true
	return true
