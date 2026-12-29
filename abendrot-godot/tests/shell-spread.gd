extends "res://tests/battle_case.gd"
# 曲射砲的落點散布（主人 2026-12-29：重榴彈砲「好 照你說的橢圓散布改」、「好 其他砲兵也照你說的改」）：真的打幾十發，量每一發落在哪裡。
# 重榴彈砲、海岸砲、列車砲：沿著砲擊方向的細長橢圓；迫擊砲：胖一點的橢圓；火箭砲：維持圓的（真的火箭本來就左右也飛得很散）。每一種都有遠有近，不會永遠偏同一邊。
# 座標報錯、射擊指揮所被打掉、觀測鏡壞掉：左右也散開。
# 用法：…-s tests/shell-spread.gd -- --norotate --battle --seed=3 --nocine --at=-330,60 --grace=0 --calm --part=how｜mort｜coast,rail｜rock      加 --table 印出每一發

const SHELLS := 60

var _need := SHELLS                       # 這一種要打幾發

func cases() -> void:
	bt._ended = true
	bt.ai.grace = 0.0
	bt.events._raid = INF
	bt.events._deck._left = INF
	Supply.frozen = true
	await seconds(0.5)
	var all: Array = bt.combat.units.duplicate()
	var rail: RailGun = bt.ai.rail_gun
	var idle := RailGun.new()                  # 量別種砲的時候列車砲不要插手：現在它收到普通通報就會打
	idle.ai = bt.ai
	for part in DevArgs.text("part").split(","):
		bt.ai.rail_gun = rail if part == "rail" else idle
		match part:
			"how": await _heavy()
			"mort":
				await _light("emp_tbmo", 45.0, 1.5, 4.0, all)
				await _light("emp_gw34", 150.0, 1.5, 4.0, all)
			"coast": await _light("emp_m272", 200.0, 4.5, 14.0, all)
			"rail":
				_need = 36                         # 抬砲身要十秒，一發一發等很久
				await _light("mob_ms", 600.0, 4.5, 14.0, all)
				_need = SHELLS
			"rock":
				_need = 36                         # 一輪六發，兩輪之間要裝填
				await _light("emp_nw41", 200.0, 0.0, 2.6, all)
				_need = SHELLS

## 重榴彈砲由戰區連動下令：四門在 200 公尺外。用乙陣地：甲陣地靠變電所供電，清場時變電所一起清掉，它就斷電停擺、一發都不打
func _heavy() -> void:
	bt.combat.units.clear()
	var me: Vector3 = bt.player.pos
	var squad: Squad = bt.ai.new_squad("乙砲兵陣地", {"r": [[me.x, me.z + 200]]})
	for i in 4:
		var u: Unit = bt.spawn("emp_sfh", me.x + (i - 1.5) * 14.0, me.z + 200.0, PI)
		bt.combat.units.append(u)
		bt.ai.join(u, squad)
	var order := func() -> void: bt.theater._arty = minf(bt.theater._arty, 7.0)
	bt.theater._next = ""
	bt.theater._arty = 7.0
	var seen := await _shoot(me, true, order)
	bt.theater._next = ""
	bt.theater._arty = 7.0
	var told := await _shoot(me, false, order)
	var a := _shape(seen)
	var b := _shape(told)
	say(seen.size() >= SHELLS and a.long > a.wide * 3.5 and a.wide < 5.0, "重榴彈砲（彈著觀測）：落點是沿著砲擊方向的細長橢圓", _text(seen, a))
	_even("重榴彈砲", a, 5.0)
	say(b.wide > a.wide * 1.8, "重榴彈砲只有普通通報：座標報錯，左右散得更開", _text(told, b))

## 其他曲射砲：地圖上那一座（沒有就叫一輛出來），座機站在 far 公尺外。low～high＝前後要是左右的幾倍
func _light(id: String, far: float, low: float, high: float, all: Array) -> void:
	var u: Unit = null
	for v: Variant in all:
		if is_instance_valid(v) and (v as Unit).scene_file_path.get_file().get_basename() == id:
			u = v
	var name := str(Spec.of(u).n) if u else id
	var at := Vector3(-330, 0, 60)
	if u:
		at = u.pos + Vector3(sin(u.yaw), 0, cos(u.yaw)) * far
	else:
		u = bt.spawn(id, at.x, at.z + far, PI)
		bt.ai.join(u, bt.ai.new_squad("試射", {"r": [[at.x, at.z + far]]}))
		name = str(Spec.of(u).n)
	bt.combat.units.clear()
	bt.combat.units.append(u)
	var fcp: Array = all.filter(func(v: Variant) -> bool: return is_instance_valid(v) and str((v as Unit).data.get("eid", "")) == "fcp")
	if str(Spec.of(u).mode) == "coast":          # 射擊指揮所還在才打得準
		bt.combat.units.append_array(fcp)
	var rail: RailGun = bt.ai.rail_gun if bt.ai.rail_gun.owns(u) else null
	if rail:
		rail.skip_ride()
	var b: Object = bt.ai.brain(u)
	b.squad.fighting = true
	bt.player.place(at.x, at.z, 0.0)
	at = bt.player.pos
	var order := func() -> void:                  # 裝填縮短，才打得完
		b.cooldown = minf(b.cooldown, 1.6)
		b.reserve = 99
		if rail:
			rail.reload = minf(rail.reload, (RailGun.LAY - RailGun.REST) / RailGun.RAISE + 0.2)
	var good := await _shoot(at, true, order)
	var a := _shape(good)
	say(good.size() >= _need and a.long > a.wide * low and a.long < a.wide * high, "%s：落點%s" % [name, "接近圓的" if low <= 0.0 else ("是沿著砲擊方向的細長橢圓" if low > 3.0 else "是前後比左右長的橢圓")], _text(good, a))
	_even(name, a, a.long * 0.8 + 0.5)
	if str(Spec.of(u).mode) == "coast":
		bt.combat.units.clear()
		bt.combat.units.append(u)
		var worse := await _shoot(at, true, order)
		var c := _shape(worse)
		say(c.wide > a.wide * 1.8, "%s 沒有射擊指揮所：左右也散開" % name, _text(worse, c))

func _even(name: String, a: Dictionary, most: float) -> void:
	say(absf(a.mid) < most and a.over > 0.25 and a.over < 0.75, "%s 有遠有近，不會永遠偏同一邊" % name, "打遠的占 %d%%，平均偏 %.1f 公尺" % [roundi(a.over * 100.0), a.mid])

static func _text(at: Array[Vector2], s: Dictionary) -> String:
	return "%d 發　一半落在前後 ±%.1f、左右 ±%.1f 公尺內" % [at.size(), s.long, s.wide]

## 打 _need 發（order＝每一幀怎麼催它開火），回傳每一發落在座機的哪裡：x 左右、y 遠近（打遠是正的）
func _shoot(me: Vector3, seen: bool, order: Callable) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var flying := {}
	bt.rockets._shells.clear()
	for f in 500 * 30:
		bt.ai.force_report()
		if seen:
			bt.ai.spotting._last = bt.ai.now()
		for k in bt.player.parts:
			(bt.player.parts[k] as Part).hp = (bt.player.parts[k] as Part).max_hp
		bt.player.pos = Vector3(me.x, bt.player.pos.y, me.z)
		order.call()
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
		if out.size() >= _need:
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
