extends "res://tests/battle_case.gd"
# 敵人活著離開戰場（返航的飛機、開走的列車車廂）以後，先前射出來、還在半空的東西怎麼算（2026-12-28 整套測試抓到：
# 砲彈命中時還去讀已經刪掉的開火單位，出錯而且那一發沒有傷害）。
# 每一種各做兩次：照遊戲的做法收掉（EnemyAI.withdraw），以及更嚴的：射完馬上從記憶體刪掉。
# 參數：--nocine --calm --at=-400,400 --grace=9999。測試執行器另外會查有沒有 SCRIPT ERROR。

func cases() -> void:
	bt._ended = true
	for file: String in ["geier", "mob_th", "flakwagen"]:
		for now: bool in [false, true]:
			await _one(file, now)

func _sum() -> float:
	var out := 0.0
	for k: String in bt.player.parts:
		out += (bt.player.parts[k] as Part).hp
	return out

## 離座機 60 公尺、從 8 公尺高看過來沒有樹、牆或別的敵人擋住的地方
func _clear_side() -> Vector3:
	var space: PhysicsDirectSpaceState3D = bt.view.world.get_world_3d().direct_space_state
	for i in 16:
		var at: Vector3 = bt.player.pos + Vector3(0, 0, 60).rotated(Vector3.UP, TAU * i / 16.0)
		bt.combat.map.ensure_line(at + Vector3(0, 8, 0), bt.player.hull().center())      # 遠處的樹與牆要先建出外形才擋得到
		await wait(3)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 8, 0), bt.player.hull().center(), Gfx.HIT_PROP | Gfx.HIT_UNIT))
		if not hit.is_empty() and hit.collider.has_meta("part") and (hit.collider.get_meta("part") as Part).unit == bt.player:
			return at
	return bt.player.pos + Vector3(0, 0, 60)

func _one(file: String, now: bool) -> void:
	var me: Unit = bt.player
	for k: String in me.parts:
		(me.parts[k] as Part).hp = 1e5
	var from: Vector3 = await _clear_side()
	var u: Unit = bt.spawn(file, from.x, from.z, PI)
	if u == null:
		say(false, "叫得出 " + file, "")
		return
	await wait(2)
	var muzzle := from + Vector3(0, 8, 0)
	var goal: Vector3 = me.hull().center()
	bt.pilot.targeting.pick(u, "hull")
	await wait(2)
	var before := _sum()
	# 三種投射物都已經離開它
	for i in 6:
		bt.shots.fire(u, muzzle, goal, 0.0, 90.0, 200.0, 50.0)
	bt.shots.fire(u, muzzle, goal, 0.0, 90.0, 200.0, 50.0, true, 10.0, 0.0, 8.0)
	bt.rockets.launch(me, goal + Vector3(0, 3, 0), u.pos, 0.6, false, 0.0, 0.0, u.hull(), "飛彈架")      # 座機的飛彈正追著它
	if now:
		bt.combat.units.erase(u)
		bt.ai.leave(u)
		u.free()
	else:
		bt.ai.withdraw(u)
	await seconds(2.0)
	var direct := before - _sum()
	var lock: Unit = bt.pilot.targeting.foe if is_instance_valid(bt.pilot.targeting.foe) else null
	var what := "%s（%s）" % [file, "射完馬上刪掉" if now else "照遊戲的做法收掉"]
	say(direct >= 200.0, what + "：先射出的砲彈照樣打得到、會爆炸", "座機掉 %.0f" % direct)
	say(lock == null or lock.alive, what + "：不再鎖著它", lock.data.get("name", "") if lock else "沒有目標")
	await seconds(12.0)
	say(not is_instance_valid(u) and bt.rockets._shells.is_empty(), what + "：最後真的刪掉，追它的飛彈也落地了", "還在飛 %d" % bt.rockets._shells.size())
