class_name RepairBill
extends RefCounted
## 回基地的維修帳單（主人 2026-12-26 定案）：照各部位的損壞算補給券，從這場賺到的扣，最多扣一半，下一場一定是完好的。
## 沒賺到就不用付，所以不會因為修不起而不能出擊。

## 整個壞掉要幾張。手臂看裝的武器，背部掛載一件 1 張
const COST := {"hull": 8.0, "can": 4.0, "gat": 3.0, "rkt": 3.0, "sct": 3.0, "flm": 3.0, "pil": 3.0, "leg": 3.0, "plate": 1.0, "back": 1.0}

## income＝這場賺到的補給券。回傳 {lines: [[部位, 張數]…], total 合計, paid 實際要付}
static func make(repair: Repair, income: int) -> Dictionary:
	var lines := []
	var total := 0
	var unit := repair.unit
	for key: String in unit.parts:
		var p: Part = unit.parts[key]
		var gone := 1.0 - (0.0 if p.down or not p.alive else p.ratio())
		var kind := "hull" if p.main else ("leg" if p.kind == "leg" else ("plate" if p.kind == "plate" else repair.weapon(p)))
		var n := roundi(float(COST[kind if kind != "" else "back"]) * gone)
		if n > 0:
			lines.append([p.label, n])
			total += n
	return {"lines": lines, "total": total, "paid": mini(total, maxi(0, income) / 2)}
