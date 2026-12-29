class_name Contact
extends RefCounted
## 敵方全體知不知道座機在哪裡，以及「發現座機」的電報。
## 主人 2026-12-29：「被敵人發現時通報 然後如果已經被發現了就不用重複通報 應該是失蹤了 然後又被發現他們才會再通報一次」。
## 所以是整個敵方共用一個狀態，不是每一隊各報各的：從沒人知道變成有人發現，才發一段；之後別隊看到、被打中、觀測車標定都不再發。
## 跟丟＝沒有會追的隊伍還在追，而且 LOST 秒內沒有任何敵人看得到座機。

const REPORT_AFTER := 1.0         # 發現之後隔幾秒才發報：先聽清楚命中聲，敵人也要先判斷是誰、在哪一格（主人 2026-12-29）
const LOST := 10.0                 # 和砲兵手上的座標過期一樣久（enemy_ai.gd 的 reported）

var ai: EnemyAI
var known := false                # 敵方現在知道座機在哪裡
var _seen := -1e9                 # 最近一次有敵人看到座機（或被座機打中）

## by 看到座機，或被座機打中
func seen(by: Unit) -> void:
	_seen = ai.now()
	if known:
		return
	var squad := ai.brain(by).squad
	known = Morse.report(Morse.CONTACT, Morse.who(by), ai.combat.player.pos, squad.name, REPORT_AFTER, 1, func() -> bool:
			known = not squad.alive_members().is_empty()      # 還沒發出去就整隊被打光：別隊不知道，下一隊發現時再報
			return known)

func tick() -> void:
	if known and ai.now() - _seen > LOST and not ai.squads.any(_chasing):
		known = false

## 還在追的隊伍。工事不會走、砲兵只等座標、空襲是派來的，都不算追；一般隊伍離座機夠遠、過一陣子就會放棄（enemy_ai.gd 的 _squads）
func _chasing(sq: Squad) -> bool:
	if not sq.fighting or sq.info.get("raid", false):
		return false
	var alive := sq.alive_members()
	return not alive.is_empty() and not ai.rooted(alive[0]) and alive[0].kind != "a"
