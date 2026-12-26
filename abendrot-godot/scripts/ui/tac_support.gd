class_name TacSupport
extends RefCounted
## 戰術地圖上和友軍支援有關的圖（照舊版 supportOverlay）：敵方防空射程圈、選好格子時預覽進場航線、飛行中的支援機（航線、目標框、機身小圖、剩餘耐久）。

const PLANE := [Vector2(8, 0), Vector2(2, 2), Vector2(-1, 8), Vector2(-3, 8), Vector2(-2, 2), Vector2(-6, 1.5), Vector2(-8, 4), Vector2(-9, 4),
	Vector2(-7.5, 0), Vector2(-9, -4), Vector2(-8, -4), Vector2(-6, -1.5), Vector2(-2, -2), Vector2(-3, -8), Vector2(-1, -8), Vector2(2, -2)]
const SKY := Color(0.71, 0.88, 0.94)

## 還能開火的防空砲才畫圈：武器被打掉、沒電的已經沒有威脅
static func flak(map: TacMap, scale: float) -> void:
	for e: Unit in map.combat.units:
		var eid := str(e.data.get("eid", ""))
		var b := map.combat.ai.brain(e) if map.combat.ai else null
		if not e.alive or not Flak.GUNS.has(eid) or (b and not Spec.armed(e, b.reserve)):
			continue
		var big := eid == "flak88"
		var at := map._at(e.pos.x, e.pos.z)
		var r := float(Flak.GUNS[eid][0]) * scale
		map.draw_circle(at, r, Color(0.88, 0.2, 0.15, 0.07 if big else 0.045))
		map.draw_arc(at, r, 0.0, TAU, 40, Color(1.0, 0.42, 0.33, 0.5 if big else 0.3), 1.0)

## 從南邊外海進場
static func _entry() -> float:
	return -MapGeo.half_z - Support.OUTSIDE

static func flights(map: TacMap, cell: Vector2, u: float) -> void:
	var t := map.map.terrain_data
	var south := t.ground_origin.y
	if map.order_cell.x >= 0:              # 預覽航線
		var to := Support.cell_center(map.order_cell.x, map.order_cell.y)
		var dz: Dictionary = map.map.drop_zone(Game.drop_zone)
		map.draw_dashed_line(map._at(float(dz.x), south), map._at(to.x, to.z), Color(1, 0.95, 0.63, 0.8), 2.0, 7.0)
	for f: Support.Flight in map.support._flights:
		var p := map._at(f.node.position.x, f.node.position.z)
		var from := f.node.position - f.dir * ((f.node.position.z - south) / maxf(0.1, f.dir.z))
		map.draw_dashed_line(map._at(from.x, from.z), p, Color(SKY, 0.5), 1.5, 5.0)
		if not f.done:
			var size := cell * (3.0 if f.kind == "recon" else 1.0)
			map.draw_rect(Rect2(map._at(f.target.x, f.target.z) - size / 2.0, size), Color(0.8, 0.7, 0.51), false, 1.5)
		var k := u * 0.075
		var ahead := MapGeo.arrow(f.dir.x, f.dir.z).angle()
		var shape := PackedVector2Array()
		for q: Vector2 in PLANE:
			shape.append(p + (q * k).rotated(ahead))
		map.draw_colored_polygon(shape, SKY)
		var left := clampf(f.hp / f.max_hp, 0.0, 1.0)
		var bar := Rect2(p + Vector2(-u * 0.8, -u * 1.15), Vector2(u * 1.6, maxf(3.0, u * 0.2)))
		map.draw_rect(bar.grow(1.0), Color(0.11, 0.1, 0.08))
		map.draw_rect(Rect2(bar.position, Vector2(bar.size.x * left, bar.size.y)), Color(0.91, 0.38, 0.29) if left < 0.3 else (Color(0.94, 0.75, 0.3) if left < 0.6 else Color(0.53, 0.82, 0.42)))
