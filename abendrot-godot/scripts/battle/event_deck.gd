class_name EventDeck
extends RefCounted
## 隨機事件的抽籤（主人 2026-12-27：每一局的隨機事件改成一段時間就抽一次）：多久抽一次、下一件輪到誰。事件本身怎麼發生、現在成不成立在 battle/events.gd。
## 抽法像洗牌：六種洗好排成一列，一次抽一種，抽完一輪才重洗，所以不會老是同一種。
## 輪到的那一種現在不成立（例如霧還沒散）就先留著，改抽下一種。這一輪剩下的全都不成立就提早重洗：
## 打掉油料堆棧之後增援永遠不會來，等它的話整局都不會再有事件。剛發生過的（最近 REST 次）不管有沒有重洗都不會再抽到。

const KINDS := ["reinf", "strafe", "weather", "supply", "spotter", "train"]
const FIRST := [50.0, 95.0]      # 離開海灘後第一次隔多久（秒）
const GAP := [90.0, 140.0]       # 之後每次隔多久：一件事大約一分鐘解決得掉，留一點空檔
const REST := 2                  # 不然場上有敵人沒解決時會一直是濃霧、補給輪流來，補給多到用不完

var _bag: Array = []
var _recent: Array = []          # 最近幾次抽到什麼（這次沒事的記空字串）
var _left := randf_range(FIRST[0], FIRST[1])
var _only := ""                  # 開發用：--event=代號，只發生這一種、只有一次

## 時間過了 dt 秒。回傳現在是不是該抽了
func tick(dt: float) -> bool:
	_left -= dt
	if _left > 0.0:
		return false
	_left = INF if _only != "" else randf_range(GAP[0], GAP[1])
	return true

## 開發用：after 秒後固定發生 kind，之後不再抽
func only(kind: String, after: float) -> void:
	_only = kind
	_left = after

## 抽下一種。can(代號) 回傳現在成不成立；全都不成立就回傳空字串（這次沒事，等下一次）
func draw(can: Callable) -> String:
	if _only != "":
		return _only if can.call(_only) else ""
	var got := _pick(can)
	if got == "":
		_shuffle()
		got = _pick(can)
	_bag.erase(got)
	_recent.append(got)
	if _recent.size() > REST:
		_recent.pop_front()
	return got

func _pick(can: Callable) -> String:
	for kind: String in _bag:
		if not _recent.has(kind) and can.call(kind):
			return kind
	return ""

## 重洗；上一輪一直沒輪到的排在最前面
func _shuffle() -> void:
	var rest := KINDS.filter(func(k: String) -> bool: return not _bag.has(k))
	rest.shuffle()
	_bag.append_array(rest)
