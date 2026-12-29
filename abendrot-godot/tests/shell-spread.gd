extends "res://tests/battle_case.gd"
# 重榴彈砲的落點散布（主人 2026-12-29：「好 照你說的橢圓散布改」）：四門砲在 200 公尺外真的打幾十發，量每一發落在哪裡。
# 觀測所指揮：沿著砲擊方向的細長橢圓，中心就在目標上，有遠有近。只有小隊回報：座標會報錯，散得更開。
# 用法：…-s tests/shell-spread.gd -- --norotate --battle --seed=3 --nocine --nofoes --at=-330,60 --grace=0      加 --table 印出每一發

const SHELLS := 60

func cases() -> void:
	bt._ended = true
	bt.ai.grace = 0.0
	bt.events._raid = INF
	bt.events._deck._left = INF
	Supply.frozen = true
	await seconds(0.5)
	var me: Vector3 = bt.player.pos
	var squad: Squad = bt.ai.new_squad("甲砲兵陣地", {"r": [[me.x, me.z + 200]]})
	for i in 4:
		var u: Unit = bt.spawn("emp_sfh", me.x + (i - 1.5) * 14.0, me.z + 200.0, PI)
		bt.combat.units.append(u)
		bt.ai.join(u, squad)
	var seen := await _shoot(me, true)
	var told := await _shoot(me, false)
	var a := _shape(seen)
	var b := _shape(told)
	say(seen.size() >= SHELLS and a.long > a.wide * 3.5 and a.wide < 5.0, "觀測所指揮：落點是沿著砲擊方向的細長橢圓", _text(seen, a))
	say(absf(a.mid) < 5.0 and a.over > 0.25 and a.over < 0.75, "有遠有近，不會永遠偏同一邊", "打遠的占 %d%%，平均偏 %.1f 公尺" % [roundi(a.over * 100.0), a.mid])
	say(b.wide > a.wide * 1.8, "只有小隊回報：座標報錯，左右散得更開", _text(told, b))

static func _text(at: Array[Vector2], s: Dictionary) -> String:
	return "%d 發　一半落在前後 ±%.1f、左右 ±%.1f 公尺內" % [at.size(), s.long, s.wide]

## 打 SHELLS 發，回傳每一發落在座機的哪裡：x 左右、y 遠近（打遠是正的）
func _shoot(me: Vector3, seen: bool) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var flying := {}
	bt.theater._next = ""
	bt.theater._arty = 7.0
	for f in 500 * 30:
		bt.ai.force_report()
		if seen:
			bt.ai.spotter_time = bt.ai._time
		for k in bt.player.parts:
			(bt.player.parts[k] as Part).hp = (bt.player.parts[k] as Part).max_hp
		bt.player.pos = Vector3(me.x, bt.player.pos.y, me.z)
		bt.theater._arty = minf(bt.theater._arty, 7.0)
		await process_frame
		for r: Object in bt.rockets._shells:
			if not flying.has(r):                       # 落點由初速推：不管它半路打到什麼
				var from: Vector3 = r.p
				var time: float = (r.v.y + sqrt(r.v.y * r.v.y + 2.0 * r.fall * maxf(0.0, r.p.y - me.y))) / float(r.fall)
				var to := Vector2(from.x + r.v.x * time - me.x, from.z + r.v.z * time - me.z)
				var line := Vector2(r.v.x, r.v.z).normalized()
				flying[r] = true
				out.append(Vector2(line.cross(to), line.dot(to)))
				if DevArgs.has("table"):
					print("　左右 %.1f　遠近 %.1f" % [out[-1].x, out[-1].y])
		if out.size() >= SHELLS:
			break
	bt.rockets._shells.clear()
	return out

## 一半的砲彈落在中心多少公尺以內（左右、遠近分開算）、平均偏多少、打遠的占幾成
static func _shape(at: Array[Vector2]) -> Dictionary:
	var x := at.map(func(q: Vector2) -> float: return absf(q.x))
	var y := at.map(func(q: Vector2) -> float: return absf(q.y))
	x.sort()
	y.sort()
	var sum := 0.0
	var over := 0
	for q in at:
		sum += q.y
		over += int(q.y > 0.0)
	return {"wide": x[x.size() / 2] if at else 0.0, "long": y[y.size() / 2] if at else 0.0, "mid": sum / maxi(at.size(), 1), "over": float(over) / maxi(at.size(), 1)}
