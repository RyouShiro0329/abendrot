extends "res://tests/battle_case.gd"
# 加掛裝甲（主人 2027-01-02）：裝了的那一面，裝甲板和車體的裝甲值真的變高；裝甲板凹陷也不會被打飛，停車大修可以敲平；沒加掛的裝甲板照舊會被打飛。
# 數字在 battle/loadout.gd 的 COVER，方向在 battle/combat.gd 的 cover()。用法見 battle_case.gd；開場參數寫在 run_all.sh 的 sim_moves。

var me: Unit

func cases() -> void:
	bt._ended = true
	Supply.frozen = true
	Progress.talents = []
	me = bt.player
	me.place(-400, 400, 0.0)
	await wait(5)
	_numbers()
	_hits()
	_dent()
	await _mend()
	_bare()

## 換上加掛裝甲（只換數值：把部位還原成資料檔的原值，再套一次配備）
func _wear(ad: String) -> void:
	var l := Loadout.new()
	l.mod.ad = ad
	for k: String in me.parts:
		var p: Part = me.parts[k]
		if p.torn:
			bt.combat.refit(p)
		p.alive = true
		p.max_hp = float(p.info.get("max", p.info.get("hp", 1)))
		p.armor = float(p.info.ar)
		p.bolted = false
		p.front = 0.0
		p.side = 0.0
	l.apply_to(me)
	for k: String in me.parts:
		(me.parts[k] as Part).mend(1.0)

## 從座機的哪一邊（deg 度，0＝正面、90＝左側、180＝背後）正對著打一發，回傳車體掉多少
func _shoot(key: String, deg: float, pen: float, dmg: float) -> float:
	var from := Vector3(sin(deg_to_rad(deg)), 0, cos(deg_to_rad(deg))).rotated(Vector3.UP, me.aim_yaw)
	var was := me.hull().hp
	bt.combat.hurt(me.parts[key], pen, dmg, from, -from, me.pos + from * 2.0 + Vector3(0, 2, 0), true)
	var lost := was - me.hull().hp
	me.hull().mend(1.0)
	return lost

func _numbers() -> void:
	var got := {}
	for ad: String in ["none", "front", "side", "both"]:
		_wear(ad)
		var l := Loadout.new()
		l.mod.ad = ad
		var h := me.hull()
		got[ad] = [0.0, 50.0, 90.0, -90.0, 180.0].map(func(d: float) -> float:
			return h.armor + bt.combat.cover(h, Vector3(sin(deg_to_rad(d)), 0, cos(deg_to_rad(d))).rotated(Vector3.UP, me.aim_yaw))) + [me.parts.plF.armor, me.parts.plL.armor, me.parts.plR.armor]
		say(is_equal_approx(got[ad][0], l.derive().front) and is_equal_approx(got[ad][2], l.derive().side), "整備頁寫的裝甲值和戰場上算的一樣（%s）" % ad, str(got[ad]))
	say(got.none == [60.0, 60.0, 60.0, 60.0, 60.0, 80.0, 45.0, 45.0], "不加掛：數字和原本一樣", str(got.none))
	say(got.front == [100.0, 60.0, 60.0, 60.0, 60.0, 120.0, 45.0, 45.0], "正面：車體和前裝甲 +40，其他方向不變", str(got.front))
	say(got.side == [60.0, 90.0, 90.0, 90.0, 60.0, 80.0, 75.0, 75.0], "兩側：車體側面和左右側裝甲 +30", str(got.side))
	say(got.both == [100.0, 90.0, 90.0, 90.0, 60.0, 120.0, 75.0, 75.0], "正面加兩側：背後沒有", str(got.both))
	say(is_equal_approx(bt.combat.cover(me.hull(), me.parts.plF.center() - me.pos), 40.0) and is_equal_approx(bt.combat.cover(me.hull(), me.parts.plL.center() - me.pos), 30.0), "模型上前裝甲那一面就是正面、側裝甲那一面就是側面", "")
	me.aim_yaw += 1.2
	var h := me.hull()
	say(is_equal_approx(bt.combat.cover(h, Vector3(sin(me.aim_yaw), 0, cos(me.aim_yaw))), 40.0), "上半身轉到哪裡，正面就跟到哪裡", "")
	me.aim_yaw -= 1.2

## PaK 40（穿深 96、傷害 104）打車體
func _hits() -> void:
	_wear("none")
	var bare := _shoot("hull", 0.0, 96.0, 104.0)
	_wear("front")
	var kept := _shoot("hull", 0.0, 96.0, 104.0)
	var back := _shoot("hull", 180.0, 96.0, 104.0)
	var big := _shoot("hull", 0.0, 185.0, 129.0)
	say(bare > 85.0 and kept < 31.0 and back > 85.0 and big > 105.0, "PaK 40 從正面打：沒加掛會擊穿，加掛就擋下來；背後照樣擊穿，PaK 43 照樣打得穿", "%.0f → %.0f，背後 %.0f，PaK 43 %.0f" % [bare, kept, back, big])

func _dent() -> void:
	_wear("front")
	var p: Part = me.parts.plF
	var first := _shoot("plF", 0.0, 999.0, p.max_hp * 2.0)
	say(p.down and p.alive and not p.torn and p.meshes.all(func(m: MeshInstance3D) -> bool: return m.is_visible_in_tree()) and is_equal_approx(p.armor, 120.0), "加掛的前裝甲耐久打光：凹陷，還裝在身上，裝甲值不變", "")
	var held := _shoot("plF", 0.0, 96.0, 104.0)
	var through := _shoot("plF", 0.0, 185.0, 129.0)
	say(held < 31.0 and held > 15.0 and through > 105.0, "凹陷之後：打不穿的照樣擋，打得穿的傷到車體", "擋下 %.0f、打穿 %.0f" % [held, through])
	bt.combat.splash(me, me.pos + Vector3(0, 2, 2.5), 6.0, 60.0)
	say(p.alive and not p.torn, "被爆風炸到也不會掉", "")
	me.hull().mend(1.0)

func _mend() -> void:
	var fix: Repair = bt.pilot.repair
	var p: Part = me.parts.plF
	var rows := " / ".join(fix.report().map(func(q: Array) -> String: return q[0]))
	await seconds(14.0)
	var stays := p.down
	fix.press()
	var works := fix.working
	var t: float = bt.combat.clock
	while fix.working and bt.combat.clock - t < 40.0:
		await wait(1)
	say(rows.contains("凹陷") and stays and works and not p.down and p.ratio() >= 1.0, "凹陷不會自己復原；停車點「維修」敲平，不用備件也不用維修箱", rows)

func _bare() -> void:
	_wear("side")
	_shoot("plF", 0.0, 999.0, 2000.0)
	_shoot("plL", 90.0, 999.0, 2000.0)
	var f: Part = me.parts.plF
	var l: Part = me.parts.plL
	say(f.torn and not f.alive and l.down and l.alive, "只加掛兩側：前裝甲照舊會被打飛，側裝甲不會", "")
	_wear("none")
