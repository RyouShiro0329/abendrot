extends "res://tests/battle_case.gd"
# 平常一直在冒的煙有沒有來源：崖坡草火要有火苗、有一整片焦地（不是從一個點冒白煙）；車輛從排氣管冒煙；引擎被打掉的車冒黑煙起火；火砲工事不冒。
# 為什麼要查：2026-12-26 主人問「為什麼煙會從土裡面冒出來」，才發現草火搬漏了火苗，車輛的引擎煙整段漏搬，之前的檢查都沒抓到。
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/idle-smoke.gd -- --norotate --battle --nocine --at=-200,-640 --grace=99 --calm --seed=3

func cases() -> void:
	bt._ended = true
	var gf: GrassFires = null
	for c in bt.view.world.get_children():
		if c is GrassFires:
			gf = c
	say(gf != null and gf.spots.size() >= 4, "崖坡上有草火", "%d 處" % (gf.spots.size() if gf else 0))
	if gf == null:
		return
	var bad := 0
	for s in gf.spots:
		if not Gfx.terrain.data.surface(s.x, s.z) in [0, 1, 11]:
			bad += 1
		for u: Unit in bt.combat.units:
			if Vector2(u.pos.x - s.x, u.pos.z - s.z).length() < 15.0 and u.is_static:
				bad += 1
	say(bad == 0, "草火燒在草地上，不貼著工事", "%d 處不對" % bad)

	var me: Unit = bt.player
	var at := gf.spots[0]
	me.place(at.x, at.z - 20.0, 0.0)
	var got := await _watch(at, 9.0, 90)
	say(got.fire >= 60, "草火看得到火苗", "3 秒 %d 個" % got.fire)
	say(got.smoke >= 8 and got.wide > 5.0, "煙從一整條火線升起，不是一個點", "3 秒 %d 口，散在 %.1f 公尺寬" % [got.smoke, got.wide])
	say(got.under == 0, "煙和火都在地面上", "%d 顆在土裡" % got.under)

	# 車輛：把其他單位藏起來，一次看一台
	for u: Unit in bt.combat.units:
		u.visible = false
	me.place(-400, 400, 0.0)
	var spot := Vector3(-392, 0, 418)
	for id: String in ["m_tm", "m_gs"]:
		var u := nearest(id)
		u.visible = true
		u.vel = Vector3.ZERO
		u.place(spot.x, spot.z, 0.0)
		await wait(4)
		var a := await _watch(Vector3.ZERO, 2.0, 60, func() -> Vector3: return u.body_point((u.data.exh as Array)[0]))
		say(a.smoke >= 6 and a.fire == 0, id + " 從排氣管冒淡煙", "2 秒 %d 口，火 %d" % [a.smoke, a.fire])
		bt.combat.break_part(u.parts["eng"], Vector3(0, 0, 1))
		await wait(6)
		var b := await _watch(Vector3.ZERO, 1.5, 40, func() -> Vector3: return u.body_point(u.data.fireP))
		say(b.smoke >= 5 and b.fire >= 5, id + " 引擎打掉後冒煙起火", "1.3 秒煙 %d、火 %d" % [b.smoke, b.fire])
		u.visible = false
	var gun := nearest("h669")
	gun.visible = true
	me.place(gun.pos.x - 25.0, gun.pos.z, 0.0)
	await wait(10)
	var n := await _watch(gun.pos, 7.0, 60)
	say(n.smoke == 0, "砲廓平常不冒煙", "2 秒 %d 口" % n.smoke)

## 看 frames 幀，數這附近新產生的煙和火（粒子在下一幀才寫進池子，先從 _fresh 讀）。車會自己開走，所以 follow 每幀給位置
func _watch(at: Vector3, radius: float, frames: int, follow := Callable()) -> Dictionary:
	var r := {"smoke": 0, "fire": 0, "wide": 0.0, "under": 0}
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for i in frames:
		await process_frame
		if follow.is_valid():
			at = follow.call()
		for d: Particles.Dot in bt.fx.particles._fresh:
			if Vector2(d.pos.x - at.x, d.pos.z - at.z).length() > radius:
				continue
			if d.pos.y < Gfx.height(d.pos.x, d.pos.z):
				r.under += 1
			if d.kind == 3:
				r.fire += 1
			elif d.kind == 0:
				r.smoke += 1
				lo = lo.min(Vector2(d.pos.x, d.pos.z))
				hi = hi.max(Vector2(d.pos.x, d.pos.z))
	r.wide = (hi - lo).length() if r.smoke > 0 else 0.0
	return r
