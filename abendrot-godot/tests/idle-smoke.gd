extends "res://tests/battle_case.gd"
# 煙只能有原因：沒受傷的車、火砲工事、地面都不會自己冒煙（主人 2026-12-26：「那些沒必要的煙霧就不用加了」）；引擎被打掉的車才冒黑煙起火，座機快不行時才冒煙。
# 為什麼要查：2026-12-26 主人問「為什麼煙會從土裡面冒出來」。
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/idle-smoke.gd -- --norotate --battle --nocine --at=-200,-640 --grace=99 --calm --seed=3

func cases() -> void:
	bt._ended = true
	var me: Unit = bt.player
	for u: Unit in bt.combat.units:
		u.visible = false
	# 崖坡上：以前草火冒煙的地方
	for x: float in [-250.0, -120.0, 60.0, 200.0]:
		me.place(x, MapGeo.cliff(x) + 40.0, 0.0)
		await seconds(1.0)               # 等座機的腳站穩，落腳的塵土不算
		var g := await _watch(me.pos, 120.0, 45)
		say(g.smoke == 0 and g.fire == 0, "崖坡 x=%d 沒有從土裡冒出來的煙" % int(x), "1.5 秒煙 %d、火 %d" % [g.smoke, g.fire])
	# 車輛：一次看一台
	me.place(-400, 400, 0.0)
	var side := 0.0
	for id: String in ["m_tm", "m_gs"]:
		side -= 22.0
		var u := nearest(id)
		u.visible = true
		u.vel = Vector3.ZERO
		u.place(-385 + side, 418, 0.0)     # 錯開，免得量到前一台殘骸的煙
		await wait(4)
		var a := await _watch(Vector3.ZERO, 6.0, 60, func() -> Vector3: return u.pos)
		say(a.high == 0 and a.fire == 0, id + " 沒受傷不冒煙", "2 秒車身上煙 %d、火 %d" % [a.high, a.fire])
		var hull := u.hull()
		var hp := hull.hp
		bt.combat.break_part(u.parts["eng"], Vector3(0, 0, 1))
		await wait(6)
		var b := await _watch(Vector3.ZERO, 1.5, 40, func() -> Vector3: return u.body_point(u.data.fireP))
		say(b.smoke >= 5 and b.fire >= 5, id + " 引擎打掉後冒煙起火", "1.3 秒煙 %d、火 %d" % [b.smoke, b.fire])
		say(hp - hull.hp > 2.0, id + " 燒著的時候車體一直掉耐久", "掉了 %.1f" % (hp - hull.hp))
		hull.hp = 1.0
		await seconds(1.0)
		say(not u.alive, id + " 燒完就報廢", "")
		await seconds(1.6)
		u.visible = false
	me.place(-300, 480, 0.0)
	await wait(6)
	var h := me.hull()
	h.hp = h.max_hp * 0.2
	var low := await _watch(Vector3.ZERO, 4.0, 45, func() -> Vector3: return me.pos)
	say(low.high >= 4, "座機車體剩兩成會冒煙", "1.5 秒 %d 口" % low.high)

## 看 frames 幀，數這附近新產生的煙和火（粒子在下一幀才寫進池子，先從 _fresh 讀）。high＝離地 0.8 公尺以上的煙（腳邊的塵土不算）。車會自己開走，所以 follow 每幀給位置
func _watch(at: Vector3, radius: float, frames: int, follow := Callable()) -> Dictionary:
	var r := {"smoke": 0, "fire": 0, "high": 0}
	for i in frames:
		await process_frame
		if follow.is_valid():
			at = follow.call()
		for d: Particles.Dot in bt.fx.particles._fresh:
			if Vector2(d.pos.x - at.x, d.pos.z - at.z).length() > radius:
				continue
			if d.kind == 3:
				r.fire += 1
			elif d.kind == 0:
				r.smoke += 1
				if d.pos.y > Gfx.height(d.pos.x, d.pos.z) + 0.8:
					r.high += 1
	return r
