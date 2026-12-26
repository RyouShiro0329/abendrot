class_name EngineFire
extends Node
## 引擎被打掉的敵方車輛會一直燒：車體每秒掉 3 點耐久，燒完就報廢（照舊版）。所以打掉引擎之後可以先去對付別台。

const RATE := 3.0

var combat: Combat

func _process(dt: float) -> void:
	for u: Unit in combat.units.duplicate():
		if not is_instance_valid(u) or not u.alive:
			continue
		var engine: Part = u.parts.get("eng")
		if engine == null or engine.alive:
			continue
		var hull := u.hull()
		hull.hp -= RATE * dt
		if hull.hp <= 0.0:
			combat.break_part(hull, Vector3.UP)
