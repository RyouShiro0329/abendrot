extends "res://tests/battle_case.gd"
# 哨站的探照燈（主人 2026-12-28：「再增加一個哨站 武裝有機槍跟探照燈」）：
# 平時左右掃、光柱照得到地面；照到座機就停住，連續照住 1.5 秒把座標報給砲兵；座機離開之後跟丟、不再報；
# 放煙幕照不到；發電機或燈被打掉就熄；武器被打掉但燈還在，哨站仍然算有作用，也還會照人。
const FAR := 92.0             # 比哨站自己的發現距離（75）遠、比燈照得到的距離（115）近：這段距離只有燈能報座標（75 公尺內槍手看得到，本來就會報）

func cases() -> void:
	bt._ended = true
	var me: Unit = bt.player
	var towers: Array = bt.combat.units.filter(func(v: Unit) -> bool: return v.data.get("lamp") is Dictionary)
	say(towers.size() >= 5, "地圖上有哨站", "%d 座" % towers.size())
	var lights: Searchlight = bt.ai.searchlight
	var u: Unit = null
	var l: Searchlight.Lamp = null
	var face := 0.0                                    # 哨站前方哪個方位是空地（中間沒有樹、房子、土坡擋著）
	for x: Searchlight.Lamp in lights._lamps:
		for a: float in [0.0, 0.2, -0.2, 0.4, -0.4, 0.6, -0.6, 0.8, -0.8]:
			if u == null and _open(x, a):
				u = x.unit
				l = x
				face = a
	say(u != null, "找得到前方空曠的哨站", "%s 方位 %.1f" % [u.pos.round() if u else "", face])
	for v: Unit in bt.combat.units.duplicate():        # 只留這一座
		if v != u:
			bt.combat.units.erase(v)
	lights._lamps.assign([l])
	var said := []
	bt.combat.announced.connect(func(text: String) -> void: said.append(text))
	# 一、平時：座機在背後 150 公尺（畫得到、照不到），看它左右掃
	_stand(u, PI, 150.0)
	var yaws := []
	var grounds := 0
	for i in 40:
		await seconds(0.5)
		yaws.append(l.pan.rotation.y)
		grounds += int(l.look != null and l.look.beam.visible and l.look.pool.visible)
	say(yaws.max() - yaws.min() > 1.5 and grounds >= 36, "平時左右慢慢掃，光柱照在地上", "20 秒掃了 %.0f 度，40 次裡 %d 次看得到光圈" % [rad_to_deg(yaws.max() - yaws.min()), grounds])
	# 二、走進前方：照到、停住、報座標
	bt.ai.report_time = -99.0
	_stand(u, face, FAR)
	var t := 0.0
	var first := -1.0
	while t < 30.0 and bt.ai.report_time < 0.0:
		await process_frame
		t += 1.0 / 30.0
		if first < 0.0 and l.caught > 0.0:
			first = t
	say(first >= 0.0 and t - first >= Searchlight.HOLD - 0.1 and t - first < Searchlight.HOLD + 2.0, "照住 1.5 秒把座標報給砲兵", "第 %.1f 秒照到、第 %.1f 秒報座標" % [first, t])
	say(bt.ai.report_pos.distance_to(me.pos) < 1.0 and said.any(func(s: String) -> bool: return s.contains("探照燈照住你")), "報的是座機現在的位置，畫面有提示", str(said))
	var cell := MapGeo.cell_of(me.pos)
	var wire := Morse.sent.filter(func(s: String) -> bool: return s.begins_with("KR ") and s.ends_with(" " + MapGeo.cell_name(cell.x, cell.y)))      # 開場時在別格被發現的不算
	say(wire.size() == 1 and Morse.sent.back() == wire[0] and int(Sound.i.played.get("radio_0", 0)) == 1, "無線電響一聲；發現座機的電報只有一段，寫的是座機那一格", str(Morse.sent))
	say(MessageFilter.shows("探照燈照住你，正在把你的座標報給砲兵"), "提示不會被訊息過濾擋掉", "")
	# 三、橫著走，燈跟得住
	_stand(u, face - 0.2, FAR)
	await seconds(3.0)
	var held := 0
	var clear := 0                                     # 中間沒有東西擋著的次數
	for i in 60:
		var side := Vector3(cos(u.yaw + face), 0, -sin(u.yaw + face)) * 4.0 / 30.0
		for k in 5:
			me.pos += side
			me.pos.y = Gfx.height(me.pos.x, me.pos.z)
			await process_frame
		if bt.ai.line_of_sight(l.eye.global_position, me.hull().center()):
			clear += 1
			held += int(l.caught > 0.0)
	say(clear >= 40 and held >= clear - 4, "座機橫著走，光柱跟著", "走 40 公尺，沒有東西擋的 %d 次裡 %d 次照住" % [clear, held])
	# 四、煙幕：照不到
	bt.combat.player_smoke_until = bt.combat.clock + 8.0
	await seconds(1.0)
	say(l.caught <= 0.0, "放煙幕就照不到", "")
	bt.combat.player_smoke_until = 0.0
	# 五、跑到背後：跟丟、不再報
	_stand(u, PI, 150.0)
	await seconds(1.0)
	var last: float = bt.ai.report_time
	await seconds(Searchlight.SEARCH + 6.0)
	say(l.caught <= 0.0 and l.left <= 0.0 and is_equal_approx(bt.ai.report_time, last), "離開照得到的範圍就跟丟，座標不再更新", "")
	# 六、武器被打掉：還算有作用，照樣照人
	bt.combat.break_part(u.parts.gun, Vector3.BACK)
	bt.ai.report_time = -99.0
	_stand(u, face, FAR)
	await seconds(25.0)
	say(u.alive and Spec.armed(u, 9) and bt.ai.report_time > 0.0, "武器被打掉，燈還會照人、報座標", "")
	# 七、打掉發電機：熄燈
	bt.combat.break_part(u.parts.gen, Vector3.BACK)
	await seconds(0.5)
	say(not Searchlight.lit(u) and not lights._lamps.has(l) and not Spec.armed(u, 9), "發電機被打掉就熄燈，沒有武器也沒有燈就算失去作用", "")
	bt.ai.report_time = -99.0
	await seconds(4.0)
	say(bt.ai.report_time < 0.0, "熄燈之後不再報座標", "")

## 從燈往前方 a 看出去，座機站在 FAR 公尺外、左右各 20 公尺都照得到
func _open(x: Searchlight.Lamp, a: float) -> bool:
	for off: float in [-0.22, -0.11, 0.0, 0.11, 0.22]:
		var b := x.unit.yaw + a + off
		var p := Vector3(x.unit.pos.x + sin(b) * FAR, 0, x.unit.pos.z + cos(b) * FAR)
		p.y = Gfx.height(p.x, p.z) + 2.4
		if bt.map.terrain_data.deep(p.x, p.z) or not bt.ai.line_of_sight(x.eye.global_position, p):
			return false
	return true

func _stand(u: Unit, turn: float, far: float) -> void:
	var a := u.yaw + turn
	var me: Unit = bt.player
	me.place(u.pos.x + sin(a) * far, u.pos.z + cos(a) * far, a + PI)
	me.vel = Vector3.ZERO
