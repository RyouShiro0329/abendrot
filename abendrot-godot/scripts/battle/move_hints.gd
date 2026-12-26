class_name MoveHints
extends RefCounted
## 走路時的提示：踏進會變慢的地形說明原因；硬擠樹籬時掉枝葉碎屑，並提醒主砲轟開比較快（每 6 秒最多一次）。照舊版。

const GAP := 6.0

var _was_slow := false
var _wait := 0.0

func step(u: Unit, combat: Combat, dt: float) -> void:
	_wait -= dt
	var t := combat.map.terrain_data
	var slow := t.slow(u.pos.x, u.pos.z) > 0.5
	var why := t.slow_reason(u.pos.x, u.pos.z) if slow else ""
	if slow and not _was_slow and why != "":
		combat.noted.emit(u.pos + Vector3(0, 3.5, 0), why + "：移動變慢", "y")
	_was_slow = slow

## 正頂著可以磨壞的障礙物（Mover.pushed 是它的物件序號）
func push(u: Unit, combat: Combat, i: int, dt: float) -> void:
	var p: Dictionary = combat.map.prop_info[i]
	if randf() < dt * 4.0:
		var ahead := u.pos + u.vel.normalized() * 1.6
		combat.fx.splinter(Vector3(ahead.x, Gfx.height(ahead.x, ahead.z) + 1.4, ahead.z), 2, Color(0.3, 0.38, 0.2), 2.0, 0.1)
	if p.kind == "hedge" and _wait <= 0.0:
		_wait = GAP
		combat.noted.emit(u.pos + Vector3(0, 3.5, 0), "硬擠樹籬中（主砲轟開比較快）", "y")
