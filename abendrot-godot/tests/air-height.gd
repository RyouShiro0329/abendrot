extends "res://tests/battle_case.gd"
# 敵方飛行單位飛多高（主人 2026-12-29：「現在的飛行單位感覺有點太多貼地面了 我覺得可以合理的調整一下」）。
#   每一種實際打 60 秒：平常在屋頂上方、攻擊時最低也在樹頂上方，座機的砲管抬得到，炸彈是自己掉下去的（不是往下射），站著不動會被炸到
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/air-height.gd -- --norotate --battle --seed=3 --nocine --at=-400,-100 --grace=0 --calm

const DT := 1.0 / 30.0
const TREE := 10.8               # 地圖上最高的樹（白楊）
const ROOF := 10.3               # 最高的民房
const LIFT := 0.95               # 座機砲管最多抬幾弧度（units/unit.gd 的 aim_at）

func cases() -> void:
	bt._ended = true
	bt.events._deck._left = INF
	bt.events._raid = INF
	await seconds(1.0)
	for file: String in ["mob_tv", "mob_rb", "mob_th", "geier", "hornisse"]:
		await _one(file)

func _one(file: String) -> void:
	var raid: AirRaid = bt.events.raid
	var me := bt.player as Unit
	raid.send([file], bt.events.theater.where("機場設施"), 170.0)
	var u: Unit = raid.squad.members[0]
	var name_ := str(BattleStats.name_of(u))
	var all: Array[float] = []
	var steep := 0
	var near := 0
	var hurt := 0.0
	var bombs := {}
	var flat := 0.0               # 炸彈離開飛機時和飛機的水平速度差多少
	var hung := FallingBomb.carried(u)
	var same := true              # 掉下去的是不是就是掛著的那一顆：從掛架出來、一樣大，掛架上跟著就空了
	for i in roundi(60.0 / DT):
		for k in me.parts:
			var p: Part = me.parts[k]
			hurt += maxf(0.0, p.max_hp - p.hp)
			p.hp = p.max_hp
		await process_frame
		if i * DT < 6.0:           # 剛進場，還在調整高度
			continue
		all.append(u.fly_height)
		var d := Vector2(u.pos.x - me.pos.x, u.pos.z - me.pos.z).length()
		if d < 110.0:
			near += 1
			if atan2(u.pos.y + u.fly_height - me.pos.y - 3.0, d) > LIFT:
				steep += 1
		for r: Object in bt.rockets._shells:
			if r.by == u and r.bomb and not bombs.has(r):
				bombs[r] = true
				flat = maxf(flat, absf(Vector2(r.v.x, r.v.z).length() - u.vel.length()))
				var one := r.bomb.get_child(0) as MeshInstance3D
				var from := (hung.global_transform * hung.get_aabb()).grow(1.5)      # 看到的時候已經飛了一兩幀
				var size := one.global_basis.get_scale().x / hung.global_basis.get_scale().x
				same = same and from.has_point(r.bomb.global_position) and absf(size - 1.0) < 0.01 and absf(one.get_aabb().size.z - hung.get_aabb().size.z) < 0.01
			elif bombs.has(r) and r.t > 0.05 and r.t < 0.3:
				same = same and not hung.visible
	all.sort()
	var mid := all[all.size() / 2]
	var low := all[0]
	var under := all.filter(func(h: float) -> bool: return h < TREE).size() * DT
	var line := "平常 %.1f、最低 %.1f、最高 %.0f 公尺；低於樹頂 %.0f 秒；一百一十公尺內有 %.0f%% 的時間砲管抬不到；挨了 %.0f" % [mid, low, all[-1], under, 100.0 * steep / maxi(1, near), hurt]
	say(mid > ROOF + 3.0 and low > TREE + 0.5, "%s 不貼著地面" % name_, line)
	say(steep < near * 0.35, "%s 大半時間打得到" % name_, "")
	if u.data.get("bombQ") is Array:
		say(bombs.size() >= 2 and flat < 9.0, "%s 的炸彈帶著飛機的速度掉下去" % name_, "%d 枚，離機時和飛機差 %.1f 公尺／秒" % [bombs.size(), flat])
		say(same and bombs.size() >= 2, "%s 掉下去的就是掛著的那一顆" % name_, "")
		bombs.clear()
	raid.squad.members.duplicate().map(func(x: Unit) -> void: bt.ai.withdraw(x))
	await wait(3)
