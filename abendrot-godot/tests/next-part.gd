extends "res://tests/battle_case.gd"
# 打壞某個部位以後，準星要換到還打得到的部位（主人 2026-12-27：打壞之後鎖定瞄準不會自動切換，還會繼續攻擊那個壞掉的方向）：
# 每一種地面敵人的每一個部位都做一次：鎖著它、打壞它，0.6 秒後準星瞄著哪裡；再從砲口照瞄準點打過去，先碰到的必須是準星寫的那個、還活著的部位。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。--half=0／1／2 分三份同時跑。

const FAR := 42.0                # 站在正面這麼遠

func cases() -> void:
	bt._ended = true
	bt.pilot.set_process(false)
	for u: Unit in bt.combat.units.duplicate():
		bt.combat.units.erase(u)
	var third := int(DevArgs.number("half"))
	var files := []
	for f in DirAccess.get_files_at("res://assets/units/"):
		if f.ends_with(".scn") and not f.begins_with("player") and not f.begins_with("pm_"):
			files.append(f.get_basename())
	var tried := 0
	var kinds := 0
	var out := 0
	var bad := []
	for i in files.size():
		if i % 3 != third:
			continue
		var keys := await _parts(files[i])
		kinds += int(not keys.is_empty())
		for key: String in keys:
			var r: Array = await _break(files[i], key)
			if r.is_empty():                       # 打壞這個部位就整台癱瘓：準星會換別台，由 foe-down.gd 檢查
				out += 1
				continue
			tried += 1
			if r[0] != "":
				bad.append(r[0])
	say(tried >= 70 and bad.is_empty(), "打壞部位後準星換到還打得到的部位", "%d 種敵人、%d 種情況，%d 種有問題（另外 %d 種打壞就失去戰力）%s" % [kinds, tried, bad.size(), out, "" if bad.is_empty() else "：" + "　".join(bad.slice(0, 12))])

## 這種單位有哪些部位（座機的零件、飛機不算）
func _parts(file: String) -> Array:
	var u: Unit = bt.spawn(file, -400.0, 330.0, PI)
	await wait(2)
	var keys := [] if u.is_player or u.data.get("air", false) else u.parts.keys().filter(func(k: String) -> bool: return k != "hull")
	u.queue_free()
	return keys

func _break(file: String, key: String) -> Array:
	var u: Unit = bt.spawn(file, -400.0, 330.0, PI)
	if u is Warship:                               # 半條船就有 55 公尺：船頭朝著座機的話，座機會站在船裡面。改成側面對著座機，離船舷 34 公尺；放在地上，水線以下埋著
		u.place(-400.0, 330.0, PI / 2.0)
		u.floor_at = func(_x: float, _z: float) -> float: return Gfx.height(-400.0, 330.0)
		u.pos.y = Gfx.height(-400.0, 330.0)
		u._pose(0.0)
	await wait(2)
	bt.combat.units.assign([u])
	bt.player.place(-400.0, 330.0 - FAR, 0.0)
	var t: Targeting = bt.pilot.targeting
	t.pick(u, key)
	var p: Part = u.parts[key]
	p.hp = 0.0
	bt.combat.break_part(p, Vector3.FORWARD, true)
	for k in 18:
		t.update(bt.player, 0.0)
		bt.pilot._scout()
		await wait(1)
	var out := []
	if t.foe == u and u.in_fight():
		var eye: Vector3 = bt.pilot.slot_in_use().muzzle.global_position
		var to := t.aim_point()
		var got: Dictionary = bt.player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + (to - eye).normalized() * 90.0, Gfx.HIT_UNIT, bt.player.hit_rids))
		var hit: Part = got.collider.get_meta("part", null) if not got.is_empty() else null
		out = ["" if hit and hit.alive and hit.key == t.part_key else "%s 打壞 %s 後瞄 %s，先碰到 %s" % [file, key, t.part_key, "空的" if hit == null else hit.key + ("" if hit.alive else "（已壞）")]]
	t.foe = null
	bt.combat.units.clear()
	bt.combat.wrecks.clear()
	u.queue_free()
	await wait(1)
	return out
