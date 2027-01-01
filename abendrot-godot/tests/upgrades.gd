extends "res://tests/battle_case.gd"
# 天賦與改裝的效果是不是和說明寫的一樣（只看以前查出沒作用或作用相反的那幾項，其餘在 checks.gd）：
# 曳光指示（標記）、光學觀測與紅外線探照燈（小地圖揭露範圍）、德系套件（換目標後收圈）、瑞系套件（坡地散布）、側裙鐵絲網（只擋側面）、側裙鐵絲網與英系套件被打掉時外觀跟著不見。
# 用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。

func cases() -> void:
	bt._ended = true
	Supply.frozen = true
	var pilot: PlayerControl = bt.pilot
	var me: Unit = bt.player
	var foe: Unit = bt.combat.units[0]
	var keep := Progress.talents.duplicate()

	# 小地圖揭露範圍
	_use([], {})
	var plain := pilot.scan
	_use(["m1", "m3"], {})
	var optic := pilot.scan
	_use([], {"fc": "ir"})
	var ir := pilot.scan
	_use(["m1", "m3"], {"fc": "ir"})
	say(is_equal_approx(plain, 1.0) and is_equal_approx(optic, 1.4) and is_equal_approx(ir, 1.2) and is_equal_approx(pilot.scan, 1.68), "光學觀測 +40%、紅外線探照燈 +20%：小地圖看得更遠", "%.2f、%.2f、%.2f、一起 %.2f" % [plain, optic, ir, pilot.scan])
	_use([], {})
	me.place(foe.pos.x + 55.0, foe.pos.z, 0.0)
	_calm()
	var before: bool = bt.hud.on_minimap(foe)
	_use(["m1", "m3"], {})
	say(not before and bt.hud.on_minimap(foe), "55 公尺外的敵人：沒有光學觀測看不到，有的話小地圖上看得到", "")

	# 曳光指示
	me.place(foe.pos.x + 90.0, foe.pos.z, 0.0)
	_use([], {})
	_calm()
	_hit(foe, false)
	var none: bool = bt.combat.tagged(foe)
	_use(["s1", "s2", "s4"], {})
	_hit(foe, true)
	var big: bool = bt.combat.tagged(foe)
	_hit(foe, false)
	_calm()
	say(not none and not big and bt.combat.tagged(foe) and bt.hud.on_minimap(foe), "曳光指示：機砲打中的敵人有標記，90 公尺外小地圖也看得到", "沒點天賦 %s、主砲 %s" % [none, big])
	bt.combat.clock += 20.0
	say(not bt.combat.tagged(foe), "標記過一陣子會消失", "")

	# 德系套件：換目標後收圈比較快
	var slow := await _settle({})
	var fast := await _settle({"kit": "de"})
	say(slow > 0.5 and fast < slow * 0.85, "德系套件：換目標後準圈比較快收好", "%.2f 秒對 %.2f 秒" % [fast, slow])

	# 瑞系套件：坡地散布要比沒裝的小
	var spot := _slope()
	me.place(spot.x, spot.y, 0.0)
	me.vel = Vector3.ZERO
	var gun: PlayerControl.Slot = pilot.slots.filter(func(s: PlayerControl.Slot) -> bool: return s.kind == "can")[0]
	_use([], {})
	var hill := float(pilot.cannon_stat(gun).sp)
	_use([], {"kit": "se"})
	var se := float(pilot.cannon_stat(gun).sp)
	me.place(-400, 400, 0.0)
	_use([], {})
	var flat := float(pilot.cannon_stat(gun).sp)
	say(hill > flat and se < hill and se > flat * 0.99, "瑞系套件：站在坡上散布比沒裝的小", "平地 %.4f、坡上 %.4f、坡上裝瑞系 %.4f" % [flat, hill, se])

	# 側裙鐵絲網
	var hurt := {}
	for mesh: bool in [false, true]:
		for side: String in ["側面", "正面"]:
			hurt["%s%s" % [side, mesh]] = _blast(me, side == "側面", mesh)
	var left: float = hurt["側面true"] / hurt["側面false"]
	var front: float = hurt["正面true"] / hurt["正面false"]
	say(absf(left - 0.7) < 0.03 and absf(front - 1.0) < 0.03, "側裙鐵絲網：側面來的爆風傷害 -30%，正面沒有", "側面 ×%.2f、正面 ×%.2f" % [left, front])

	# 英系套件、側裙鐵絲網被打掉：外觀跟著不見，別的配件還在；套件沒修好之前重新組裝也不會出現
	for c: Array in [["kit", "uk", "英系套件"], ["skirt", "mesh", "側裙鐵絲網"]]:
		_use([], {c[0]: c[1]})
		Supply.kit_on = true
		PlayerBuilder.dress(me, Loadout.DEFAULT.merged({c[0]: c[1], "sup": "radio"}, true))
		var worn := _looks(me, c[0])
		var other := _looks(me, "sup")
		if c[0] == "kit":
			bt.combat.player_kit_hp = 1.0
			for i in 40:
				if bt.combat.player_kit_hp > 0.0:
					bt.combat.hurt(me.hull(), 30.0, 0.5, Vector3.BACK, Vector3.FORWARD, me.hull().center(), true, false)
		else:
			bt.combat.fitting_lost.emit("mesh")
		var left_on: Array = me.parts.values().filter(func(p: Part) -> bool: return p.meshes.any(func(m: Variant) -> bool: return not is_instance_valid(m) or not me.is_ancestor_of(m)))
		say(worn > 0 and _looks(me, c[0]) == 0 and _looks(me, "sup") == other and left_on.is_empty() and (c[0] != "kit" or not Supply.kit_on), "%s被打掉：外觀跟著不見，別的配件還在" % c[2], "原本 %d 件，剩 %d 件；其他配件 %d 件" % [worn, _looks(me, c[0]), _looks(me, "sup")])
	Supply.kit_on = false
	var again := PlayerBuilder.build(Loadout.DEFAULT.merged({"kit": "uk"}, true))
	var off := _looks(again, "kit")
	Supply.kit_on = true
	var fixed := PlayerBuilder.build(Loadout.DEFAULT.merged({"kit": "uk"}, true))
	say(off == 0 and _looks(fixed, "kit") > 0, "英系套件沒修好之前不裝，修好才裝回去", "沒修好 %d 件、修好 %d 件" % [off, _looks(fixed, "kit")])
	again.free()
	fixed.free()
	Progress.talents = keep

## 座機身上某個欄位的配件有幾件
func _looks(u: Unit, slot: String) -> int:
	return u.find_children("look_*", "MeshInstance3D", true, false).filter(func(m: Node) -> bool: return str(m.get_meta("look", "")) == slot).size()

## 換上這些天賦與改裝，重新算座機的數值
func _use(talents: Array, fit: Dictionary) -> void:
	Progress.talents = talents
	Supply.kits = {"de": 1, "se": 1}
	for k in Fittings.SLOTS + ["kit"]:
		bt.pilot.loadout.mod[k] = fit.get(k, "none")
	bt.pilot.slots.clear()
	var c: Object = bt.controls            # setup() 會再接一次訊號，先拆掉舊的
	for sig: Signal in [bt.combat.fitting_lost, c.button_up, c.button_down, c.aimed, c.tapped, c.pinched, c.wheeled]:
		for link: Dictionary in sig.get_connections():
			if (link.callable as Callable).get_object() in [bt.pilot, bt.rig]:
				sig.disconnect(link.callable)
	bt.pilot.setup()

func _calm() -> void:
	for u: Unit in bt.combat.units:
		if bt.ai.brain(u):
			bt.ai.brain(u).squad.fighting = false

func _hit(u: Unit, big: bool) -> void:
	bt.combat.hurt(u.hull(), 999.0, 0.01, Vector3.BACK, Vector3.FORWARD, u.hull().center(), big, true)

## 從鎖定 A 換到 B，準圈從放大收到 1.2 倍以下要幾秒
func _settle(fit: Dictionary) -> float:
	var me: Unit = bt.player
	var list: Array = bt.combat.units.filter(func(u: Unit) -> bool: return u.alive and not u.data.get("air", false))
	var u: Unit = list[0]
	me.place(u.pos.x + 40.0, u.pos.z, -PI / 2.0)
	me.aim_yaw = -PI / 2.0
	_use([], fit)
	bt.pilot.targeting.foe = u
	await seconds(6.0)
	bt.pilot._prev_foe = null              # 當成剛剛才換到這一台（方向不變，只看換目標本身撐大多少）
	await wait(1)
	var t := 0.0
	while bt.pilot.bloom > 1.2 and t < 6.0:
		await wait(1)
		t += 1.0 / 30.0
	return t

## 找一塊站得住的斜坡
func _slope() -> Vector2:
	for i in 4000:
		var x := randf_range(-500, 500)
		var z := randf_range(-500, 700)
		var tilt := absf(Gfx.height(x + 2.0, z) - Gfx.height(x - 2.0, z)) + absf(Gfx.height(x, z + 2.0) - Gfx.height(x, z - 2.0))
		if tilt > 0.9 and tilt < 1.2 and not bt.map.terrain_data.steep(x, z):
			return Vector2(x, z)
	return Vector2.ZERO

## 在座機側面或正面 2.5 公尺外爆一發，取很多次的平均傷害（爆風有亂數）
func _blast(me: Unit, side: bool, mesh: bool) -> float:
	var sum := 0.0
	var dir := Vector3(cos(me.aim_yaw), 0, -sin(me.aim_yaw)) if side else Vector3(sin(me.aim_yaw), 0, cos(me.aim_yaw))
	for i in 60:
		for k: String in me.parts:
			(me.parts[k] as Part).hp = 1e6
		bt.combat.player_mesh = 40.0 if mesh else 0.0
		bt.combat.splash(me, me.hull().center() + dir * 2.5, 8.0, 40.0)
		for k: String in me.parts:
			sum += 1e6 - (me.parts[k] as Part).hp
	bt.combat.player_mesh = 0.0
	return sum
