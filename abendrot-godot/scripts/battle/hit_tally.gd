class_name HitTally
extends RefCounted
## 座機被機槍、機砲打中時的傷害字：一發一發跳會糊成一片，所以每 0.28 秒把這段時間打穿的傷害加起來跳一次「部位 -傷害」（照舊版；
## 15 以上紅字、以下橘字）。沒打穿的（跳彈、未擊穿）也照這個節奏，不會每一發都跳。大口徑（單發）的字在 combat.gd，不經過這裡。

const GAP := 0.28

var _sum := 0.0
var _part: Part
var _at := Vector3.ZERO
var _wait := 0.0

func add(part: Part, damage: float, at: Vector3) -> void:
	_sum += damage
	_part = part
	_at = at

## 小口徑沒打穿。word＝結果（battle/pierce.gd 的 WORD）。回傳要顯示的字；太密就回傳空字串
func held(word: String, damage: float) -> String:
	if _wait > 0.0:
		return ""
	_wait = GAP
	return "%s -%d" % [word, roundi(damage)] if roundi(damage) > 0 else word

func step(dt: float, combat: Combat) -> void:
	_wait -= dt
	if _wait > 0.0 or _sum < 1.0 or _part == null:
		return
	combat.noted.emit(_at + Vector3(0, 1.35, 0), "%s -%d" % [_part.label, roundi(_sum)], "r" if _sum >= 15.0 else "o")
	_sum = 0.0
	_part = null
	_wait = GAP
