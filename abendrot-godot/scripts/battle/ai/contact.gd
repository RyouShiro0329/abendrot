class_name Contact
extends RefCounted
## 敵方全體知不知道座機在哪裡，以及「發現座機」的電報。這就是「普通通報」：任何敵人發現座機，所有砲兵都拿到座標（準不準見 spotting.gd）。
## 主人 2026-12-29：「被敵人發現時通報 然後如果已經被發現了就不用重複通報 應該是失蹤了 然後又被發現他們才會再通報一次」。
## 所以是整個敵方共用一個狀態，不是每一隊各報各的：從沒人知道變成有人發現，才發一段；之後別隊看到、被打中、觀測車標定都不再發。
## 跟丟＝沒有會追的隊伍還在追，而且 LOST 秒內沒有任何敵人看得到座機。

const REPORT_AFTER := 1.0         # 發現之後隔幾秒才發報：先聽清楚命中聲，敵人也要先判斷是誰、在哪一格（主人 2026-12-29）
const RELAY := 6.0               # 指揮中樞沒了，後方砲兵晚幾秒才收到座標
const LIVE := 1.0                 # 這麼久以內有敵人看到座機，就算「現在有人看著」（各單位半秒看一次，遠的慢一點）
const LOST := 10.0                 # 砲兵手上的座標也是過這麼久作廢

var ai: EnemyAI
var known := false                # 敵方現在知道座機在哪裡
var at := Vector3.ZERO            # 最近一次通報時座機在哪裡
var time := -1e9                  # 最近一次有敵人看到座機（或被座機打中）
var relay := true                 # 指揮中樞還在（theater.gd 設定）：通報馬上轉到後方砲兵
var _trail: Array[Vector4] = []   # 最近幾秒的通報：座標（xyz）與時間（w），每 0.25 秒一筆

## by 看到座機，或被座機打中
func seen(by: Unit) -> void:
	mark()
	if known:
		return
	var squad := ai.brain(by).squad
	known = Morse.report(Morse.CONTACT, Morse.who(by), ai.combat.player.pos, squad.name, REPORT_AFTER, 1, func() -> bool:
			known = not squad.alive_members().is_empty()      # 還沒發出去就整隊被打光：別隊不知道，下一隊發現時再報
			return known)

## 只更新座標，不發電報
func mark() -> void:
	time = ai.now()
	at = ai.combat.player.pos
	if _trail.is_empty() or time - _trail[-1].w >= 0.25:
		_trail.append(Vector4(at.x, at.y, at.z, time))
		while _trail.size() > 1 and _trail[1].w <= time - RELAY:
			_trail.pop_front()

func forget() -> void:
	time = -1e9
	_trail.clear()

## 砲兵手上的座標還能不能用。rear＝後方砲兵（重榴彈砲、固定的火箭陣地、列車砲）：座標由指揮中樞轉過來，中樞沒了就晚 RELAY 秒才到
func fresh(rear := false) -> bool:
	var late := _late(rear)
	return ai.now() - late - (time if late <= 0.0 else _told().w) < LOST

## 現在有沒有敵人看著座機
func live() -> bool:
	return ai.now() - time < LIVE

## 砲兵手上的座標是哪裡
func where(rear := false) -> Vector3:
	if _late(rear) <= 0.0:
		return at
	var q := _told()
	return Vector3(q.x, q.y, q.z)

func _late(rear: bool) -> float:
	return RELAY if rear and not relay else 0.0

## 後方現在收到的最新一筆
func _told() -> Vector4:
	var got := Vector4(at.x, at.y, at.z, -1e9)
	for q in _trail:
		if q.w <= ai.now() - RELAY:
			got = q
	return got

func tick() -> void:
	if known and not fresh() and not ai.squads.any(_chasing):
		known = false

## 還在追的隊伍。工事不會走、砲兵只等座標、空襲是派來的，都不算追；一般隊伍離座機夠遠、過一陣子就會放棄（enemy_ai.gd 的 _squads）
func _chasing(sq: Squad) -> bool:
	if not sq.fighting or sq.info.get("raid", false):
		return false
	var alive := sq.alive_members()
	return not alive.is_empty() and not ai.rooted(alive[0]) and alive[0].kind != "a"
