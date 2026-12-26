class_name TagMarks
extends RefCounted
## 曳光指示（天賦 s4）的標記：被座機機砲打中的敵人頭上畫一個向下的小三角，標記快到期時閃爍。
## 被擋住也看得到——知道它躲在哪裡正是這個天賦的用處。小地圖上的標記在 ui/hud.gd。

const COLOR := Color(1.0, 0.82, 0.29)
const DARK := Color(0.09, 0.07, 0.06, 0.85)
const LAST := 2.0                # 剩幾秒開始閃

static func draw(on: Control, combat: Combat, view: PixelView, u: float) -> void:
	for foe in combat.units:
		if not combat.tagged(foe):
			continue
		var left := foe.tagged_until - combat.clock
		if left < LAST and fmod(left, 0.4) < 0.15:
			continue
		var top := foe.hull().center() + Vector3(0, 2.6, 0)
		if not view.is_in_front(top):
			continue
		var p := view.to_screen(top)
		var k := maxf(4.0, u * 0.5)
		on.draw_colored_polygon(_shape(p, k * 1.4), DARK)
		on.draw_colored_polygon(_shape(p, k), COLOR)

static func _shape(p: Vector2, k: float) -> PackedVector2Array:
	return PackedVector2Array([p + Vector2(-k * 0.7, -k * 0.5), p + Vector2(k * 0.7, -k * 0.5), p + Vector2(0, k * 0.6)])
