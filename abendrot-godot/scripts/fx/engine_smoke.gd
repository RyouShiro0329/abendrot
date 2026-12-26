class_name EngineSmoke
extends Node
## 引擎的煙：車輛排氣管的淡煙；引擎被打掉後冒黑煙起火；砲塔被打掉後從座圈冒煙；座機車體剩三成以下時冒煙。
## 位置用模型資料裡的排氣管口（exh）與起火點（fireP），沒有引擎的火砲與工事 exh 是空的，不會冒煙。
## 為什麼獨立一個檔：這些是「活著的單位平常就有的煙」。殘骸悶燒在 combat.gd，擊毀的爆炸也在那裡。2026-12-26 發現從舊版（ambient）漏搬。

const RANGE := 45.0                           # 離座機多遠以內才冒（遠了也看不清楚）
const IDLE := 0.16                            # 每台多久冒一口
const PIPES := [Vector3(0.62, 2.5, -2.3), Vector3(-0.62, 2.5, -2.3)]      # 掘墓者系列：模型資料沒有記排氣管口，用舊版的預設位置
const PLAYER_PIPES := [Vector3(0.6, 1.8, -1.56), Vector3(-0.6, 1.8, -1.56)]
const EXHAUST := Color(0.34, 0.32, 0.29)

var combat: Combat
var fx: Fx
var _t := 0.0

func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or combat.player == null:
		return
	_t = IDLE
	var me := combat.player
	if me.alive and me.visible:
		_mine(me)
	for u: Unit in combat.units:
		if is_instance_valid(u) and u.alive and u.visible and u != me and u.pos.distance_to(me.pos) < RANGE:
			foe(u)

func _mine(u: Unit) -> void:
	fx.smoke(u.turret_point(PLAYER_PIPES.pick_random()), 1, 0.26, EXHAUST, 0.8, 1.0, 1.6, 0.7)
	if u.hull().hp < u.hull().max_hp * 0.3:
		fx.smoke(u.turret_point(Vector3(0, 1, -1)), 1, 0.6)

func foe(u: Unit) -> void:
	if engine_dead(u):
		var at := u.body_point(u.data.get("fireP", Vector3(0, 1, -2)))
		fx.smoke(at, 1, 1.15, Fx.SMOKE, 2.4)
		fx.fire(at, 0.9)
		if randf() < 0.3:
			fx.fire(at, 0.6)
	else:
		var pipes: Array = u.data.get("exh", PIPES)
		if not pipes.is_empty():
			fx.smoke(u.body_point(pipes.pick_random()), 1, 0.34, EXHAUST, 0.9, 1.0, 1.6, 0.75)
	if u.parts.has("tur") and not (u.parts["tur"] as Part).alive:
		fx.smoke(u.turret_point(Vector3(0, 1, 0)), 1, 0.6)

static func engine_dead(u: Unit) -> bool:
	return u.parts.has("eng") and not (u.parts["eng"] as Part).alive
