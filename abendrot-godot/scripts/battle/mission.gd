class_name Mission
extends RefCounted
## 作戰目標（照舊版）：一張地圖的任務就是一開始定好的幾項目標，全部完成才是勝利；
## 沒完成就撤離，或座機被擊毀，都是失敗。每項目標是「摧毀某個小隊（可指定其中某種工事）」。

class Objective:
	var name := ""
	var squad := ""              # 小隊名
	var eid := ""                # 只算這種工事（空的＝整個小隊）
	var total := 0
	var left := 0
	func done() -> bool:
		return total > 0 and left <= 0       # 開場時一台都沒有的目標不算完成（例如測試時不放敵人）

var title := ""
var brief := ""
var objectives: Array[Objective] = []

## info＝地圖資料的 ms[0]
func setup(info: Dictionary) -> void:
	title = str(info.get("n", ""))
	brief = str(info.get("d", ""))
	for o: Dictionary in info.get("op", []):
		var ob := Objective.new()
		ob.name = str(o.get("n", ""))
		ob.squad = str(o.get("g", ""))
		ob.eid = str(o.get("e", ""))
		objectives.append(ob)

func _counts(u: Unit, ob: Objective, ai: EnemyAI) -> bool:
	var b := ai.brain(u)
	return b != null and b.squad.name == ob.squad and (ob.eid == "" or str(u.data.get("eid", "")) == ob.eid)

## 每隔一陣子重算各目標還剩幾台
func refresh(units: Array[Unit], ai: EnemyAI, first := false) -> void:
	for ob in objectives:
		var n := 0
		for u in units:
			if u.alive and _counts(u, ob, ai):
				n += 1
		ob.left = n
		if first:
			ob.total = n

## 某項目標剩下的單位的平均位置（戰術地圖上的標記）；沒有剩下的回傳 INF
func where(ob: Objective, units: Array[Unit], ai: EnemyAI) -> Vector3:
	var sum := Vector3.ZERO
	var n := 0
	for u in units:
		if u.alive and _counts(u, ob, ai):
			sum += u.pos
			n += 1
	return sum / n if n > 0 else Vector3.INF

func completed() -> bool:
	for ob in objectives:
		if not ob.done():
			return false
	return not objectives.is_empty()

func done_count() -> int:
	var n := 0
	for ob in objectives:
		if ob.done():
			n += 1
	return n
