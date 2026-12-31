class_name MiniMap
extends Control
## 小地圖：整張戰區，白色箭頭是座機，紅點是附近還活著的敵人，灰點是殘骸，金色菱形是還沒打掉的作戰目標（每一座各一個），
## 綠色箱子是還沒領的空投物資，紅色機形是聽得到引擎聲的敵機（map_marks.gd）。外框由 hud.gd 畫。

var hud: Hud
var texture: Texture2D

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true

func _process(_dt: float) -> void:
	if visible:
		queue_redraw()

## 看不看得到這台敵人：46 公尺內，交戰中的小隊放寬到 75 公尺（照舊版），光學觀測與紅外線探照燈再放大；曳光指示標記中的不管多遠都看得到
func shows(u: Unit) -> bool:
	var combat := hud.combat
	var b := combat.ai.brain(u) if combat.ai else null
	if u.kind == "r" and u.alive and u.pos.distance_to(combat.player.pos) < RailTraffic.HEAR:
		return true                    # 武裝列車：很遠就聽得到它在鐵軌上跑
	return u.alive and (combat.tagged(u) or u.pos.distance_to(combat.player.pos) < (75.0 if b and b.squad.fighting else 46.0) * hud.pilot.scan)

func _draw() -> void:
	var combat := hud.combat
	var player := combat.player
	if player == null:
		return
	var u := size.y / 7.3
	draw_rect(Rect2(Vector2.ZERO, size), Color8(12, 11, 9))
	if texture:
		draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false, Color(0.92, 0.92, 0.92))
	var at := func(x: float, z: float) -> Vector2: return MapGeo.on_map(x, z) * size
	MapArt.railway(self, hud.map.key, at, maxf(2.0, u * 0.13))
	for w in combat.wrecks:
		if is_instance_valid(w):
			draw_circle(at.call(w.pos.x, w.pos.z), maxf(1.2, u * 0.09), Color(0.55, 0.52, 0.47))
	var planes := Pointers.aircraft(combat)
	for e in combat.units:
		if shows(e) and not planes.any(func(a: Dictionary) -> bool: return a.unit == e):
			if e.kind == "r":
				MapMarks.railcar(self, at.call(e.pos.x, e.pos.z), MapGeo.arrow(sin(e.yaw), cos(e.yaw)), maxf(1.2, u * 0.11), RailTraffic.is_loco(e))
			else:
				draw_circle(at.call(e.pos.x, e.pos.z), maxf(1.5, u * 0.14), Color(0.96, 0.27, 0.2))
			if combat.tagged(e):
				draw_arc(at.call(e.pos.x, e.pos.z), maxf(2.5, u * 0.24), 0, TAU, 16, Color(0.95, 0.78, 0.35), maxf(1.0, u * 0.07))
	if combat.ai and combat.ai.armour:           # 友軍戰車：綠點
		for t: AlliedTank in combat.ai.armour.tanks:
			if t.ashore():
				draw_circle(at.call(t.position.x, t.position.z), maxf(1.5, u * 0.16), Pointers.FRIEND)
	if hud.mission:
		for ob in hud.mission.objectives:
			for spot in ob.spots:
				var q: Vector2 = at.call(spot.x, spot.z)
				for pass_: Array in [[u * 0.27, Color(0.08, 0.06, 0.03, 0.85)], [u * 0.18, Color(0.98, 0.78, 0.3)]]:
					var m := maxf(2.0, pass_[0])
					draw_colored_polygon([q + Vector2(0, -m), q + Vector2(m, 0), q + Vector2(0, m), q + Vector2(-m, 0)], pass_[1])
	for a: Dictionary in planes:
		var foe: Unit = a.unit
		MapMarks.aircraft(self, at.call(foe.pos.x, foe.pos.z), MapGeo.arrow(sin(foe.yaw), cos(foe.yaw)), maxf(0.35, u * 0.036), a.heli)
	for c: Dictionary in Pointers.supplies(hud.support, hud.events):
		MapMarks.supply(self, at.call(c.at.x, c.at.z), maxf(2.5, u * 0.2), c.falling)
	var p: Vector2 = at.call(player.pos.x, player.pos.z)
	var f := MapGeo.arrow(sin(hud.rig.orbit), cos(hud.rig.orbit))
	var side := Vector2(-f.y, f.x)
	for pass_: Array in [[u * 0.62, Color(0.05, 0.05, 0.05, 0.85)], [u * 0.45, Color.WHITE]]:
		var k: float = pass_[0]
		draw_colored_polygon([p + f * k, p - f * k * 0.7 + side * k * 0.6, p - f * k * 0.7 - side * k * 0.6], pass_[1])
