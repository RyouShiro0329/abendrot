extends "res://tests/battle_case.gd"
# 近距離重火力組（主人 2027-01-02 挑的第一批新武器）：霰彈砲、噴火器、打樁機、背部多管火箭，真的開火打一台重型戰車和一座碉堡。
# 數值在 battle/arsenal.gd 的 CLOSE、RACK，開火在 battle/close_arms.gd。用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。
# --part=near 右臂霰彈砲、左臂噴火器、背部多管火箭（--mod=armR:sct,armL:flm,back:mrl）；--part=pile 打樁機（--mod=armR:pil）。

var me: Unit
var pilot: PlayerControl
var foe: Unit                    # 三號突擊砲 Grabstein：正面 115、側面 69、背面 40
var bunker: Unit
var fort: Unit                   # PaK 43/41 側射砲廓

func cases() -> void:
	bt._ended = true
	Progress.talents = []
	me = bt.player
	pilot = bt.pilot
	foe = nearest("gs")
	bunker = nearest("tbmg")
	fort = nearest("c677")
	if foe == null or bunker == null or fort == null:
		say(false, "找得到要打的目標", "")
		return
	for u: Unit in bt.combat.units.duplicate():
		bt.combat.units.erase(u)
	if DevArgs.text("part") == "pile":
		await _pile()
	else:
		_text()
		await _shotgun()
		await _flame()
		await _leak()
		await _rack()
		await _engine()

func wait(frames: int) -> void:
	for i in frames:
		if not _pin.is_empty() and (_pin[0] as Unit).alive:
			(_pin[0] as Unit).place(_pin[1], _pin[2], _pin[3])
			(_pin[0] as Unit).vel = Vector3.ZERO
		await process_frame

func _slot(kind: String) -> PlayerControl.Slot:
	return pilot.slots.filter(func(s: PlayerControl.Slot) -> bool: return s.kind == kind)[0]

## 把目標擺在座機正前方 far 公尺，turn＝它朝哪（0 背對座機、PI 正對、PI/2 側面），並瞄著車體
func _put(u: Unit, far: float, turn := 0.0) -> void:
	for k: Unit in bt.combat.units.duplicate():
		bt.combat.units.erase(k)
	for k: Unit in [foe, bunker, fort]:      # 上一個靶子搬走，不然會疊在一起
		if k != u:
			k.place(600.0, 900.0, 0.0)
	bt.combat.units.append(u)
	_pin = [u, -440.0, 360.0 + far, turn]
	me.place(-440, 360, 0.0)
	bt.rig.orbit = 0.0
	u.place(me.pos.x, me.pos.z + far, turn)
	u.vel = Vector3.ZERO
	_heal(u)
	pilot.targeting.foe = u
	pilot.targeting.part_key = "hull"
	pilot.targeting._manual = true
	me.aim_yaw = 0.0
	await seconds(0.8)

## 這段時間叫了幾次哪一種聲音（名稱不含第幾段），其他武器的聲音混進來也算出來
func _heard(kinds: Array) -> Array:
	return kinds.map(func(k: String) -> int:
		var n := 0
		for name: String in Sound.i.played:
			if name.begins_with(k):
				n += int(Sound.i.played[name])
		return n)

func _heal(u: Unit) -> void:
	for k: String in u.parts:
		var p: Part = u.parts[k]
		if p.alive:
			p.hp = p.max_hp

func _sum(u: Unit) -> float:
	var t := 0.0
	for k: String in u.parts:
		t += maxf(0.0, (u.parts[k] as Part).hp)
	return t

var _pin := []                   # 靶子釘在原地：［單位, x, z, 方向］
var hull_lost := 0.0             # 其中車體掉了多少

## 扣板機 sec 秒（一直按著）；目標不准動、不會死，回傳一共掉多少耐久
func _hold(s: PlayerControl.Slot, sec: float, u: Unit) -> float:
	var lost := 0.0
	hull_lost = 0.0
	for i in roundi(sec * 30.0):
		s.want = 1.0
		_heal(u)
		var was := _sum(u)
		await wait(1)
		lost += was - _sum(u)
		hull_lost += u.hull().max_hp - u.hull().hp
	s.want = 0.0
	return lost

## 整備頁寫的數字和戰場上用的一樣
func _text() -> void:
	var lo := Loadout.new()
	var c: Dictionary = Arsenal.CLOSE
	for q: Array in [["armR", "sct", ["重 %s 噸" % Loadout.WEIGHT.w.sct, "%d 顆" % c.sct.pellets, "%d 公尺內傷害完整" % c.sct.near, "%d 公尺外打不到" % c.sct.far, "轉輪 %d 發" % c.sct.drum, "重裝 %s 秒" % snappedf(c.sct.load * c.sct.drum, 0.1), "共 %d 發" % lo.capacity("sct")]],
		["armR", "flm", ["重 %s 噸" % Loadout.WEIGHT.w.flm, "%d 公尺內" % c.flm.rng, "再燒 %d 秒" % c.flm.after, "噴 %d 秒" % roundi(lo.capacity("flm") * c.flm.cd)]],
		["armR", "pil", ["重 %d 噸" % Loadout.WEIGHT.w.pil, "共 %d 發" % lo.capacity("pil"), "裝填 %d 秒" % c.pil.cd]],
		["back", "mrl", ["重 %s 噸" % Loadout.WEIGHT.back.mrl, "齊射 %d 發" % Arsenal.RACK.salvo, "周圍 %d 公尺" % Arsenal.RACK.wide, "%d 公尺內打不到" % Arsenal.RACK.near, "裝填 %d 秒" % Arsenal.RACK.cd]]]:
		var text := LoadoutShop._mod_text(q[0], q[1])
		var miss: Array = (q[2] as Array).filter(func(t: String) -> bool: return not text.contains(t))
		say(text != "" and miss.is_empty(), "整備頁的說明和數值一樣（%s）" % q[1], "缺：" + "、".join(miss) if not miss.is_empty() else "")

func _shotgun() -> void:
	var s := _slot("sct")
	var w: Dictionary = Arsenal.CLOSE.sct
	var full := float(w.pellets) * float(w.dmg)
	await _put(foe, 15.0, 0.0)
	say(s.ammo == 24 and s.drum == 6, "霰彈砲帶 24 發、轉輪 6 發", "%d、%d" % [s.ammo, s.drum])
	Sound.i.played.clear()
	var back := await _hold(s, 5.0, foe)      # 五秒剛好把轉輪打空
	var rang := _heard(["sct", "rf"])
	say(rang == [6, 0], "霰彈砲打六發響六聲自己的聲音", "霰彈砲 %d、主砲 %d" % rang)
	say(s.ammo == 18 and s.drum == 0 and s.cooldown > 2.0, "六發打空要重裝", "剩 %d 發、轉輪 %d、還要 %.1f 秒" % [s.ammo, s.drum, s.cooldown])
	say(back > full * 6.0 * 0.6, "15 公尺打背面：九顆裡大半打穿", "六發共 %d（全中是 %d）" % [roundi(back), roundi(full * 6.0)])
	await seconds(4.5)
	say(s.drum == 6, "4.2 秒後又裝滿", "%d" % s.drum)
	await _put(foe, 15.0, PI)
	await _hold(s, 0.6, foe)
	var front := hull_lost
	await _put(foe, 50.0, 0.0)
	await seconds(1.0)
	var far := await _hold(s, 1.5, foe)
	say(front < full * 0.3, "重型戰車的車體正面擋得住", "一發掉 %d" % roundi(front))
	say(far < full * 2.0 * 0.45, "50 公尺外剩沒多少", "兩發共 %d" % roundi(far))
	await _put(foe, 75.0, 0.0)
	await seconds(1.0)
	var none := await _hold(s, 2.0, foe)
	say(none < 1.0, "75 公尺打不到", "%d" % roundi(none))
	var was := s.drum
	await seconds(6.0)
	say(s.drum > was or was == 6, "停火一下轉輪會自己補滿", "%d → %d" % [was, s.drum])

func _flame() -> void:
	var s := _slot("flm")
	await _put(foe, 20.0, PI)
	var was := s.ammo
	Sound.i.played.clear()
	var dmg := await _hold(s, 4.0, foe)
	var rang := _heard(["flm", "flare", "flame"])
	say(rang[0] >= 18 and rang[0] <= 21 and rang[1] == 1 and rang[2] == 0, "按住時火聲一段接一段，只有開頭有點著的那一下", "火聲 %d、點火 %d、敵方的火 %d" % rang)
	var used := was - s.ammo
	say(used >= 30 and used <= 41, "噴火器每秒用 10 份燃料", "4 秒用 %d 份" % used)
	say(dmg > 120.0, "正面 115 公釐的裝甲擋不住火", "4 秒共 %d" % roundi(dmg))
	_heal(foe)
	var lost := 0.0
	for i in 150:
		var h := _sum(foe)
		await process_frame
		lost += h - _sum(foe)
	say(pilot.close._lit.is_empty() and lost > 20.0 and lost < 40.0, "火焰移開後再燒 4 秒就熄", "餘火共 %d" % roundi(lost))
	await _put(foe, 45.0, PI)
	say((await _hold(s, 2.0, foe)) < 1.0, "45 公尺噴不到", "")
	await _put(bunker, 14.0, PI)
	var hull := bunker.hull()
	hull.hp = hull.max_hp
	for i in 60:
		s.want = 1.0
		await process_frame
	say(is_equal_approx(hull.hp, hull.max_hp), "碉堡的混凝土燒不動", "%d／%d" % [roundi(hull.hp), roundi(hull.max_hp)])

func _leak() -> void:
	var s := _slot("flm")
	await seconds(1.0)
	s.ammo = 200
	var was := me.hull().hp
	bt.combat._stall(s.part, Vector3.FORWARD)
	await seconds(4.5)
	var lost := was - me.hull().hp
	say(s.ammo == 140 and lost > 20.0 and lost < 28.0, "油瓶被打到停擺：漏三成燃料、燒到自己 4 秒", "燃料剩 %d，車體掉 %d" % [s.ammo, roundi(lost)])
	s.part.mend(1.0)

func _rack() -> void:
	await _put(foe, 30.0, PI)
	pilot._back_want = true
	await seconds(1.0)
	say(pilot.back_ammo == 24, "多管火箭太近不會打，不浪費", "%d" % pilot.back_ammo)
	await _put(foe, 100.0, PI)
	for far: float in [-45.0, -30.0, -15.0, 0.0, 12.0]:      # 彈道上的樹先打掉：火箭在半路撞到樹冠就炸了，量不到散布
		for i: int in bt.map.props_near(foe.pos.x, foe.pos.z + far):
			var z: Dictionary = bt.map.prop_info[i]
			if bt.map.props[i] != null and z.has("hp"):
				bt.combat.hit_prop(i, Vector3(z.x, Gfx.height(z.x, z.z) + 1.2, z.z), 9999.0, true)
	await seconds(1.0)
	var fell := []
	var flying := []
	Sound.i.played.clear()
	pilot._back_want = true
	for i in 30 * 8:
		_heal(foe)
		await process_frame
		for r: Variant in bt.rockets._shells:
			if r.mine and not flying.has(r):
				flying.append(r)
		for r: Variant in flying.duplicate():
			if not bt.rockets._shells.has(r):
				flying.erase(r)
				fell.append(Vector2(r.p.x - pilot._back_at.x, r.p.z - pilot._back_at.z).length())
	say(pilot.back_ammo == 16 and fell.size() == 8, "一次齊射 8 發", "剩 %d、落地 %d" % [pilot.back_ammo, fell.size()])
	say(fell.max() < float(Arsenal.RACK.wide) + 1.5 and fell.max() > 3.0, "落在瞄準點周圍 %d 公尺" % int(Arsenal.RACK.wide), "離瞄準點 %s 公尺" % "、".join(fell.map(func(d: float) -> String: return str(roundi(d)))))
	await wait(1)
	var tips: MeshInstance3D = (me.parts.mrl as Part).meshes.filter(func(m: MeshInstance3D) -> bool: return m.has_meta("rockets"))[0]
	var full := (load("res://assets/models/p_mrr.res") as ArrayMesh).surface_get_array_index_len(0)
	var seen := (tips.mesh as ArrayMesh).surface_get_array_index_len(0) * 24.0 / full
	say(is_equal_approx(seen, 16.0) and (tips.get_node("Ident") as MeshInstance3D).mesh == tips.mesh, "打出去幾支，架上就空幾管", "看得到 %.1f 支" % seen)
	var rang := _heard(["mrl", "msl"])
	say(rang == [8, 0], "八支響八聲自己的聲音", "多管火箭 %d、飛彈 %d" % rang)
	say(pilot.back_cooldown > 4.0, "之後要裝填", "%.1f 秒" % pilot.back_cooldown)

## 放最後：引擎壞了會一直燒，會影響別項的數字
func _engine() -> void:
	var s := _slot("sct")
	await _put(foe, 15.0, 0.0)
	var eng: Part = foe.parts.eng
	var tough := eng.max_hp                  # 一發九顆會散，打中引擎幾顆每次不同，只看一輪會 1～3 發跳來跳去；改打八發算平均，引擎先加厚才不會中途壞掉
	eng.max_hp *= 50.0
	var took := []
	for k in 8:
		_heal(foe)
		s.ammo = 24
		s.drum = 6
		s.want = 1.0
		await seconds(0.8)
		took.append(eng.max_hp - eng.hp)
	var mean := float(took.reduce(func(a: float, b: float) -> float: return a + b)) / took.size()
	eng.max_hp = tough
	say(mean * 2.0 >= tough and took.min() > 0.0 and foe.alive, "從背面平均兩發內打掉重型戰車的引擎", "引擎 %d，八發平均各掉 %d（%s）" % [roundi(tough), roundi(mean), "、".join(took.map(func(d: float) -> String: return str(roundi(d))))])

func _pile() -> void:
	var s := _slot("pil")
	await _put(foe, 20.0, PI)
	s.want = 1.0
	await seconds(1.0)
	say(s.ammo == 12, "搆不到就不打，不浪費樁", "%d" % s.ammo)
	for q: Array in [[foe, "重型戰車正面", 150.0], [fort, "砲廓的混凝土牆", 500.0], [bunker, "托布魯克坑", 0.0]]:
		var u: Unit = q[0]
		await seconds(4.0)
		await _put(u, 12.0, 0.0 if u == fort else PI)
		for i in 140:                      # 往前走到頂住
			me.pos.z += 0.06
			await wait(1)
		pilot._salvaged[u] = true          # 打掉之後會從殘骸回收一支樁，這裡只數打出去的
		var was := s.ammo
		var hp := u.hull().hp
		Sound.i.played.clear()
		s.want = 1.0
		await wait(3)
		var rang := _heard(["pil", "slam", "rf"])
		say(rang == [1, 0, 0], "打樁機響自己的聲音（%s）" % q[1], "打樁 %d、鋼板 %d、主砲 %d" % rang)
		say(s.barrel.position.z > 1.0, "鋼樁推出去（%s）" % q[1], "%.2f 公尺" % s.barrel.position.z)
		await seconds(0.5)
		say(s.ammo == was - 1 and (hp - u.hull().hp > float(q[2]) if u != bunker else not u.alive), "貼身一樁%s%s" % ["打穿" if u != bunker else "打掉機槍，解決", q[1]], "車體 %d 掉 %d%s，相距 %.1f 公尺，樁 %d→%d" % [roundi(hp), roundi(hp - u.hull().hp), "" if u.alive else "，擊毀", u.pos.distance_to(me.pos), was, s.ammo])
		await seconds(1.5)
		say(absf(s.barrel.position.z) < 0.01, "鋼樁收回來", "%.2f" % s.barrel.position.z)
