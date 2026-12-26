class_name DamageSmoke
extends Node
## 看煙就知道哪一台受了什麼傷：引擎被打掉→冒黑煙起火；砲塔被打掉→從座圈冒煙；座機車體剩三成以下→冒煙。
## 沒受傷的單位不冒煙：主人 2026-12-26「那些沒必要的煙霧就不用加了」，所以舊版的怠速排煙、崖坡草火都不搬，不要再加回來。
## 殘骸悶燒在 combat.gd，擊毀的爆炸也在那裡。

const RANGE := 45.0                           # 離座機多遠以內才冒（遠了也看不清楚）
const GAP := 0.16                             # 每台多久冒一口

var combat: Combat
var fx: Fx
var _t := 0.0

func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or combat.player == null:
		return
	_t = GAP
	var me := combat.player
	if me.alive and me.visible and me.hull().hp < me.hull().max_hp * 0.3:
		fx.smoke(me.turret_point(Vector3(0, 1, -1)), 1, 0.6)
	for u: Unit in combat.units:
		if is_instance_valid(u) and u.alive and u.visible and u != me and u.pos.distance_to(me.pos) < RANGE:
			_foe(u)

func _foe(u: Unit) -> void:
	if u.parts.has("eng") and not (u.parts["eng"] as Part).alive:
		var at := u.body_point(u.data.get("fireP", Vector3(0, 1, -2)))
		fx.smoke(at, 1, 1.15, Fx.SMOKE, 2.4)
		fx.fire(at, 0.9)
		if randf() < 0.3:
			fx.fire(at, 0.6)
	if u.parts.has("tur") and not (u.parts["tur"] as Part).alive:
		fx.smoke(u.turret_point(Vector3(0, 1, 0)), 1, 0.6)
