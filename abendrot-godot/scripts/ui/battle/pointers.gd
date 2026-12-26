class_name Pointers
extends RefCounted
## 戰場畫面上的方位提示（主人 2026-12-26：空投物資要看得到在哪、敵人飛機或直升機靠近要有紅色箭頭）。
## 空投物資（綠）：箱子上方一個圖示與距離；不在畫面裡就貼在那個方位的畫面邊上，外側一個箭頭。領走就消失。
## 敵方飛機、直升機（紅）：聽得到引擎聲的距離內（AirAI.hear_range），不在畫面裡就用箭頭指方位；正在俯衝、掃射、火箭鎖定時箭頭閃爍。
##   在畫面裡時只在機身上方放一個小三角。
## 箭頭放在「從畫面中央往那個方位走，最遠又不會壓到按鍵、儀表、兩張受損圖、橫幅」的地方，靠近準星的範圍永遠空著。
## 地圖上的標記在 map_marks.gd。

const FRIEND := Color8(128, 226, 138)
const FOE := Color8(255, 66, 46)
const DARK := Color(0.06, 0.05, 0.04, 0.85)
const NAMES := {"drop": "彈藥箱", "fix": "維修箱", "gift": "補給箱"}
const ICONS := {"drop": "crate", "fix": "tools", "gift": "crate"}
const HALF := 29.0               # 一組提示（圖示、箭頭、距離）佔的半徑，CSS 像素
const TAKEN := 8.0               # 這麼近就是站在旁邊了，不用再指

var _at := {}                    # 哪一個提示 → 現在畫在哪（換位置時滑過去，不要用跳的）

static func supplies(support: Support, events: BattleEvents) -> Array:
	return (support.supplies() if support else []) + (events.supplies() if events else [])

## 聽得到引擎聲的敵機：[{unit, d 水平距離, heli, attack}]，近的在前
static func aircraft(combat: Combat) -> Array:
	var out := []
	for u in combat.units:
		if not u.alive or not u.mobile or not u.data.get("air", false):
			continue
		var d := Vector2(u.pos.x - combat.player.pos.x, u.pos.z - combat.player.pos.z).length()
		if d <= AirAI.hear_range(u):
			out.append({"unit": u, "d": d, "heli": AirAI.is_heli(u), "attack": AirAI.attacking(combat.ai.brain(u) if combat.ai else null)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.d < b.d)
	return out

## 世界裡某一點在畫面的哪個方向：正前方＝往上、右邊＝往右、背後＝往下
static func toward(orbit: float, from: Vector3, to: Vector3) -> Vector2:
	var ahead := MapGeo.arrow(sin(orbit), cos(orbit))
	return Vector2(0, -1).rotated(ahead.angle_to(MapGeo.arrow(to.x - from.x, to.z - from.z)))

## 從畫面中央往 dir 走，最遠而且不壓到 blocks 的一點。half＝這組提示的半徑，keep＝準星周圍要空出來的半徑。
## 正後方是座機受損圖與儀表，整條路都被佔滿：往旁邊偏幾度找空位（箭頭本身照樣指著真正的方向）
static func spot(s: Vector2, dir: Vector2, half: float, keep: float, blocks: Array[Rect2]) -> Vector2:
	var c := s / 2.0
	var inner := Rect2(Vector2(half, half), s - Vector2(half, half) * 2.0)
	var step := maxf(2.0, half * 0.2)
	var lean := 1.0 if dir.cross(Vector2.DOWN) >= 0.0 else -1.0      # 先往離正後方比較遠的那一邊偏
	for i in 27:
		var a := deg_to_rad(6.0 * ceilf(i / 2.0)) * (-lean if i % 2 == 1 else lean)
		var way := dir.rotated(a)
		var t := s.length() / 2.0
		while t > keep:
			var p := c + way * t
			if inner.has_point(p):
				var box := Rect2(p - Vector2(half, half), Vector2(half, half) * 2.0)
				if not blocks.any(func(b: Rect2) -> bool: return b.intersects(box)):
					return p
			t -= step
	return c + dir * keep

## 現在畫面上不能壓到的東西
static func blocks(hud: Hud) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for n: String in hud.controls.buttons:
		out.append((hud.controls.buttons[n] as Rect2).grow(hud.P(3)))
	out.append_array(hud.layout.gauges)
	var foe := hud._foe_rect
	foe.size.y += hud.P(22)
	out.append(foe)
	out.append(hud._self_rect)
	out.append(hud.stick_box())
	out.append(hud.compass_box)
	if hud.banner_box.size.x > 0.0:
		out.append(hud.banner_box)
	return out

func draw(hud: Hud, dt: float) -> void:
	var s := hud.get_viewport_rect().size
	var me := hud.combat.player.pos
	var taken := blocks(hud)
	var seen := {}
	for a: Dictionary in aircraft(hud.combat):
		var u: Unit = a.unit
		var body := u.pos + Vector3(0, u.fly_height + 2.5, 0)
		var pulse := 0.5 + 0.5 * sin(hud.combat.clock * 16.0) if a.attack else 1.0
		if _visible(hud, s, body):
			var p := hud._screen(body) - Vector2(0, hud.P(9))
			_arrow(hud, p, Vector2(0, 1), hud.P(7), Color(FOE, 0.55 + 0.45 * pulse))
			continue
		seen[u] = true
		_edge(hud, s, u, toward(hud.rig.orbit, me, u.pos), "heli" if a.heli else "plane", "%d m" % roundi(a.d), FOE, pulse, taken, dt)
	for c: Dictionary in supplies(hud.support, hud.events):
		var d := Vector2(c.at.x - me.x, c.at.z - me.z).length()
		if d < TAKEN:
			continue
		var top: Vector3 = c.at + Vector3(0, 3.0, 0)
		var words := "%s %d m" % [NAMES[c.kind], roundi(d)]
		if _visible(hud, s, top):
			var p := hud._screen(top) - Vector2(0, hud.P(16))
			if hud.compass_box.grow(hud.P(24)).has_point(p):      # 不要和羅盤的字疊在一起
				p.y = hud.compass_box.end.y + hud.P(24)
			hud._k.icon(ICONS[c.kind], p, hud.P(17), FRIEND)
			_arrow(hud, p + Vector2(0, hud.P(14)), Vector2(0, 1), hud.P(6), FRIEND)
			hud._k.text(p - Vector2(0, hud.P(15)), words, 9.6, FRIEND, HORIZONTAL_ALIGNMENT_CENTER)
			continue
		var key := "%s%.0f,%.0f" % [c.kind, c.at.x, c.at.z]
		seen[key] = true
		_edge(hud, s, key, toward(hud.rig.orbit, me, c.at), ICONS[c.kind], "%d m" % roundi(d), FRIEND, 1.0, taken, dt)
	for k in _at.keys():
		if not seen.has(k):
			_at.erase(k)

func _visible(hud: Hud, s: Vector2, at: Vector3) -> bool:
	return hud.view.is_in_front(at) and Rect2(Vector2.ZERO, s).grow(-hud.P(14)).has_point(hud._screen(at))

## 貼在畫面邊上的一組：圖示、外側的箭頭、距離
func _edge(hud: Hud, s: Vector2, key: Variant, dir: Vector2, icon: String, words: String, color: Color, pulse: float, taken: Array[Rect2], dt: float) -> void:
	var half := hud.P(HALF)
	var want := spot(s, dir, half, minf(s.x, s.y) * 0.27, taken)
	taken.append(Rect2(want - Vector2(half, half), Vector2(half, half) * 2.0))      # 下一個提示不要疊在它上面
	var p: Vector2 = (_at[key] as Vector2).lerp(want, minf(1.0, dt * 12.0)) if _at.has(key) else want
	_at[key] = p
	var tip := p + dir * hud.P(18.5)
	hud.draw_circle(p, hud.P(11), Color(DARK, 0.6))
	_arrow(hud, tip, dir, hud.P(10.5) * (1.0 + 0.18 * (1.0 - pulse)), Color(color, 0.45 + 0.55 * pulse))
	hud._k.icon(icon, p, hud.P(15), color)
	hud._k.text(p + Vector2(0, hud.P(17) if dir.y < 0.45 else -hud.P(17)), words, 9.6, color, HORIZONTAL_ALIGNMENT_CENTER)

## 箭頭：尖端朝 dir、尾巴往內凹，外面一圈深色
func _arrow(hud: Hud, at: Vector2, dir: Vector2, size: float, color: Color) -> void:
	var side := Vector2(-dir.y, dir.x)
	for q: Array in [[size + hud.P(1.8), Color(DARK, DARK.a * color.a)], [size, color]]:
		var k: float = q[0]
		var foot := at - dir * k * 0.55
		for e: float in [-1.0, 1.0]:                  # 左右兩半各一塊：尾巴往內凹，尖端才分得出來
			hud.draw_colored_polygon([at + dir * k * 1.05, foot + side * k * 0.72 * e - dir * k * 0.2, foot + dir * k * 0.12], q[1])
