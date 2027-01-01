extends "res://tests/battle_case.gd"
# 開場搶灘過場與登陸艇（battle/landing*.gd、battle/craft_run.gd、world/landing_craft.gd）。
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/landing-scene.gd -- --norotate --battle --dz=0 [--case=scene|story|raid|leave|skip|navy|odds]
# --case=scene 從頭演到尾：鏡頭順序、一鏡到底的地方鏡頭不跳、只有開場的俾斯麥號抬砲管、船速、船浮在水面、座機站在甲板上、不擦到船舷；外海的三艘戰艦浮在水上、砲塔朝岸、火光從砲口出來
# --case=story 開場每一段該有的都有：一開場就是三艘戰艦輪流齊射、岸砲的四發砲彈全程看得到而且和戰場上同一條彈道、一炸完就交還鏡頭、射擊口令一句接一句不打架、觀測員報的和砲彈真的落在哪裡一樣、第一輪齊射就放戰場曲、之後一路不變小、兩輪齊射各打掉登陸點一側的灘頭砲廓、不打壞別的、不算座機的戰果、鏡頭不跟著砲彈跑、砲聲跟著火光、近失彈之後耳朵先聾再恢復、岸砲真的拍得到、座機開機、對話講完
# --case=raid 空戰（battle/landing_raid.gd）：從第一個鏡頭起遠遠的天上就看得到飛機過來；五架渡鴉護航三架禿鷲從岸上飛來、五架噴火從船隊頭上迎上去，渡鴉先散開、對頭開火、再變成五對五；岸上的防空砲打噴火；翻滾不抖動；三架禿鷲一架被打中起火掉下去、一架逃走、帶頭的炸登陸艇之後被打掉；噴火開火有槍口火光、曳光、彈殼；飛機順著機頭飛、不撞在一起、不穿過地面和船；船和座機都沒事，不算戰果
# --case=leave 演完之後：旁邊的船放下戰車（或補給）、退灘離開，座機那艘也開走，船和船、障礙物不相撞
# --case=skip 每個鏡頭按跳過都要能正常開始，第二次齊射照樣會來
# --case=navy 三艘戰艦各打哪一座：登陸點左右最近的砲廓一定有，由右到左排好，不挑瓦勒岬的海岸砲；之後背景隔一陣子響一輪艦砲，越往內陸越小聲
# --case=odds 海岸砲打中登陸艇的機會和舊版一樣

const KNOTS := 1.944
const FIRED := 27                # 第一輪一共幾門：俾斯麥號 8、羅德尼號 9、內華達號 10

func cases() -> void:
	bt._ended = true
	match DevArgs.text("case", "scene"):
		"scene": await _scene()
		"story": await _story()
		"raid": await _raid()
		"leave": await _leave()
		"skip": await _skip()
		"odds": _odds()
		"navy": await _navy()

func _scene() -> void:
	var land: Landing = bt.landing
	var me: Unit = bt.player
	var order: Array[String] = []
	var t := 0.0
	var top := 0.0                     # 最快船速
	var last := Vector3.INF
	var foot_off := 0.0                # 腳離甲板多遠
	var reach := 0.0                   # 腳離該踩的地方多遠
	var wide := 0.0                    # 腿離船中線最遠多少
	var lift := 0.0                    # 船離水面多遠
	var blocked := 0
	var frames := 0
	var walls := LandingCraft.HINGE.y + 1.6
	var guards := 0
	var fleet := {}                    # 外海的戰艦：每艘一筆，記整段過場裡最差的情況
	var glide := {}                    # 一鏡到底的每一段：[鏡頭一幀最多移動幾公尺, 最多轉幾度, 視角最多變幾度]
	var stood := Transform3D()         # 鏡頭上一幀在哪裡
	var lens := 0.0
	var where := {}                    # 羅德尼號每座砲塔開火的時候，三座各在畫面左右哪裡（−1 最左、1 最右）
	var early := 0                     # 岸砲還沒開火，四周就先有落彈
	var back := 0.0                    # 羅德尼號打完、滑到內華達號的路上，鏡頭往回走最多幾公尺
	var along := -INF                  # 這段路上鏡頭走到最遠的地方（沿著戰艦隊伍）
	var heads: Array[float] = []       # 這段路上每一幀朝哪個方位
	var raised := {}                   # 近看戰艦的每個鏡頭：砲管放得最低的時候，是該有仰角的幾成
	_battery(land.fleet.ships)
	while land.active and t < 120.0:
		await process_frame
		t += 1.0 / 30.0
		var c: LandingCraft = land.craft
		var view: Camera3D = bt.view.camera
		var joined := not order.is_empty() and LandingCams.joined(order[-1], land.scene)
		if joined or (not order.is_empty() and order[-1] == land.scene):
			for take: Array in LandingCams.TAKES:
				if land.scene in take:
					var g: Array = glide.get_or_add(take[0], [0.0, 0.0, 0.0])
					g[0] = maxf(g[0], stood.origin.distance_to(view.global_position))
					g[1] = maxf(g[1], rad_to_deg(stood.basis.get_rotation_quaternion().angle_to(view.global_basis.get_rotation_quaternion())))
					g[2] = maxf(g[2], absf(view.fov - lens))
		stood = view.global_transform
		lens = view.fov
		if order.is_empty() or order[-1] != land.scene:
			order.append(land.scene)
			last = Vector3.INF
		if last != Vector3.INF:
			top = maxf(top, last.distance_to(c.position) * 30.0)
		last = c.position
		lift = maxf(lift, absf(c.position.y))
		guards += 1 if bt.ai.is_safe() else 0
		if land.fleet.ships and (Warships.CLOSE_UPS.has(land.scene) or Warships.SPOTS.has(land.scene)):
			_watch(land.fleet.ships, land.scene, fleet)
		early += int(land.fire.first < 0.0 and not land.fire.guns.is_empty() and land.fire.rounds.any(func(q: LandingFire.Round) -> bool: return q.gun == null))
		if land.scene == "rodney":
			var rod: Battleship = land.fleet.ships.ships[1]
			for i in rod.bearing.size():
				if rod._since[i] < 0.05:
					where[i] = range(3).map(func(k: int) -> float:
						var p := view.global_transform.affine_inverse() * (rod.global_transform * (rod.seat(k) * Vector3(0, 1, 0)))
						return p.x / -p.z / (tan(deg_to_rad(view.fov) * 0.5) * 20.0 / 9.0))
		if land.scene in ["rodney", "nevada"] and where.size() == 3:
			along = maxf(along, view.global_position.x)
			back = maxf(back, along - view.global_position.x)
			heads.append(rad_to_deg(Vector2(view.global_basis.z.x, view.global_basis.z.z).angle()))
		if land.fleet.ships and Warships.CLOSE_UPS.has(land.scene):
			for ship in land.fleet.ships.ships:
				if ship.visible:
					raised[land.scene] = minf(raised.get(land.scene, INF), Array(ship.pitch).min() / float(ship.spec.lay))
		frames += 1
		if land._ramp_down < 0.2:
			for l in me._legs:
				foot_off = maxf(foot_off, absf(l.foot.y - c.floor_y(l.foot.x, l.foot.z)))
				reach = maxf(reach, Vector2(l.foot.x - me.pos.x, l.foot.z - me.pos.z).length())
			for mi: MeshInstance3D in me.find_children("*", "MeshInstance3D", true, false):
				var box := c.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
				if mi.name != "Ident" and box.get_center().y < walls:
					wide = maxf(wide, maxf(absf(box.position.x), absf(box.end.x)))
		# 鏡頭不可以在地面下、船殼裡
		var eye: Vector3 = bt.view.camera.global_position
		if eye.y < Gfx.height(eye.x, eye.z) + 0.3:
			blocked += 1
	say(order == (["dawn", "bismarck", "rodney", "nevada", "guns", "over", "eye", "inbound", "raid", "chase", "battery", "well", "shore", "bow", "gate", "again", "walk", "follow", "hand"] as Array[String]), "鏡頭照順序演完", " → ".join(order))
	for name: String in glide:
		say(glide[name][0] < 4.0 and glide[name][1] < 6.0 and glide[name][2] < 2.0, "一鏡到底：從 %s 開始的那一段，鏡頭一路滑過去，沒有跳" % name, "一幀最多移動 %.1f 公尺、轉 %.1f 度、視角變 %.1f 度" % glide[name])
	say(glide.size() == LandingCams.TAKES.size(), "　每一段都演到", "%d 段" % glide.size())
	say(raised.size() == Warships.CLOSE_UPS.size() and raised.bismarck < 0.5 and raised.keys().all(func(k: String) -> bool: return k in ["dawn", "bismarck"] or raised[k] > 0.99), "只有開場的俾斯麥號抬砲管，其他齊射一出現就已經瞄好", "、".join(raised.keys().map(func(k: String) -> String: return "%s %.0f%%" % [k, raised[k] * 100.0])))
	var twice := range(Warships.HALVES.size()).filter(func(i: int) -> bool: return Warships.HALVES[i].size() > 1 and Warships.HALVES[i][0].any(func(a: Array) -> bool: return Warships.HALVES[i][1].any(func(b: Array) -> bool: return a[0] == b[0])))
	say(twice.is_empty() and Warships.HALVES[1].size() == 1 and where.size() == 3, "俾斯麥號的兩批是不同的砲塔打的；羅德尼號三座砲塔一次打完（主人 2026-12-31：「第二艘可以直接齊射一輪就好　就是不一定要分砲塔」）", "")
	say(range(3).all(func(i: int) -> bool: return where.has(i) and where[i].all(func(x: float) -> bool: return absf(x) < 0.9)), "　齊射的那一刻，三座都在畫面裡", "在畫面 %s" % "、".join(where.get(0, []).map(func(x: float) -> String: return "%.2f" % x)))
	say(not heads.is_empty() and back < 0.5 and heads.max() - heads.min() < 20.0, "　打完鏡頭方向不變，順著船身滑到內華達號，不轉回來（主人 2026-12-31：「第二艘鏡頭就不用再轉一次就順著下去就好」）", "方向最多差 %.1f 度、往回走最多 %.2f 公尺" % [heads.max() - heads.min() if heads else INF, back])
	say(early == 0, "岸砲先開火，四周才開始落彈", "%d 幀" % early)
	say(t > 74.5 and t < 82.5, "全長約 79 秒（登陸點離岸砲越遠，砲彈飛得越久）", "%.1f 秒" % t)
	say(top <= CraftRun.CRUISE + 0.3, "船速不超過真實登陸艇的 11 節", "最快 %.1f 節" % (top * KNOTS))
	say(lift < 0.2, "船浮在水面上", "上下最多 %.2f 公尺" % lift)
	say(fleet.size() == Warships.LINE.size(), "外海擺著每一艘戰艦", "、".join(fleet.keys()))
	for ship: String in fleet:
		var f: Dictionary = fleet[ship]
		say(f.keel < -0.3 and f.bob < 0.1, "%s：船底一直在水面下，沒有懸空" % ship, "船底最高 %.2f 公尺、起伏 %.2f 公尺" % [f.keel, f.bob])
		say(f.shore > 0.8 and f.wings > 0.95, "　主砲塔、朝岸那一舷的副砲塔都對著岸", "主砲 %.2f、副砲 %.2f（1 是正對著岸）" % [f.shore, f.wings])
		say(f.shots > 0 and f.guns > 0.95, "　每次開砲，砲管都已經抬到該有的仰角", "%d 次，最低抬到 %.0f%%" % [f.shots, f.guns * 100.0])
		say(f.drop > 0.99, "　開完砲砲管不放低", "最低 %.0f%%" % (f.drop * 100.0))
		say(f.seen > 45, "　過場鏡頭看得到", "在畫面裡 %.1f 秒" % (f.seen / 30.0))
	var drawn: Terrain = Gfx.terrain
	var bad := 0
	for i in range(0, drawn.data.nx, 7):
		var x := int(drawn.data.origin.x + i * drawn.data.cell.x - drawn.data.ground_origin.x)
		for j in range(0, drawn.data.nz, 3):
			var z := drawn.data.origin.y + j * drawn.data.cell.y
			if z < drawn.data.shore[clampi(x, 0, drawn.data.shore.size() - 1)] - 1.0 and drawn._drawn(i, j) < -0.001:
				bad += 1
	say(bad == 0, "畫出來的海面在海平面上，沒有凹下去", "%d 個點低於海平面" % bad)
	say(foot_off < 0.25 and reach < 2.6, "座機的腳踩在甲板上", "離甲板最多 %.2f 公尺、離車體 %.1f 公尺" % [foot_off, reach])
	say(wide > 0.5 and wide < 2.72, "座機的腿不會擦到船舷", "離船中線最遠 %.2f 公尺（船舷內側 2.72）" % wide)
	say(blocked == 0, "鏡頭沒有鑽到地下", "%d 幀" % blocked)
	say(guards == frames, "過場期間敵人不會發現座機", "%d／%d 幀" % [guards, frames])
	say(land.fleet.runs.filter(func(r: CraftRun) -> bool: return r.burning).size() == 1, "船隊有一艘中彈", "%d 艘裡" % land.fleet.runs.size())
	_crews()
	_figure()
	say(bt.armour.tanks.size() >= 4 and bt.armour.tanks.all(func(k: AlliedTank) -> bool: return k.is_visible_in_tree()), "從頭看到尾，友軍戰車每一輛都看得到（在戰艦近景裡開下船的也要放回來）", "%d 輛裡看得到 %d 輛" % [bt.armour.tanks.size(), bt.armour.tanks.filter(func(k: AlliedTank) -> bool: return k.is_visible_in_tree()).size()])
	var cam: Camera3D = bt.view.camera
	say(not me.riding() and me.pos.y > 0.0 and is_equal_approx(cam.near, 2.0) and is_equal_approx(cam.far, PixelView.FAR) and bt.hud.cine == "", "結束後座機踩在沙灘上、鏡頭與介面恢復", "高 %.2f 公尺" % me.pos.y)

## 戰艦的零件對不對得上：砲塔坐在座圈上，砲口、火光、砲彈都在砲管的最前端，開砲時砲管往後縮
func _battery(fleet: Warships) -> void:
	for ship in fleet.ships:
		var hull: PackedVector3Array = ship._part("").surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var gap := 0.0                 # 砲塔和座圈頂差多少
		for at: Vector3 in ship.spec.seats:
			var near := INF
			for v in hull:
				if Vector2(v.x - at.x, v.z - at.z).length() < 1.3 and v.y > at.y - 0.3:
					near = minf(near, absf(v.y - at.y))
			gap = maxf(gap, near)
		say(gap < 0.03, "%s：砲塔坐在座圈上" % ship.kind, "最多差 %.3f" % gap)
		var tip := 0.0                 # 砲管網格最前面在哪
		for v: Vector3 in ship._part("_gun").surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			tip = maxf(tip, v.z)
		var off := 0.0
		var wild := 0.0
		var back := INF
		for i in ship.bearing.size():
			for j in ship.bores(i).size():
				var mouth: Vector3 = ship.global_transform * ship.barrel(i, j) * Vector3(0, 0, tip)
				var before: int = bt.fx.particles._fresh.size()
				fleet._fire(ship, i, j, 1.0, j == 0)
				var made: Array = bt.fx.particles._fresh.slice(before)
				var axis: Array = made.slice(0, 5) + made.filter(func(d: Particles.Dot) -> bool: return d.kind == 2 and d.life > 3.0)      # 火柱五團、砲彈一發：只能在砲管的延長線上，從砲口往前排
				off = maxf(off, INF if axis.size() != 6 else 0.0)
				for d: Particles.Dot in axis:
					var ahead: Vector3 = d.pos - mouth
					off = maxf(off, ahead.length() if ahead.length() < 0.05 else ahead.slide(ship.aim(i)).length() + maxf(0.0, ahead.length() - 4.5) + maxf(0.0, -ahead.dot(ship.aim(i))))
				for d: Particles.Dot in made:                     # 罩住砲口的火雲、火星、水霧：不能從別的地方冒出來
					wild = maxf(wild, Vector2(d.pos.x - mouth.x, d.pos.z - mouth.z).length())
				ship._kick[i * ship.spec.bores.size() + j] = 0.1
				back = minf(back, (ship.barrel(i, j).origin - ship.cradle(i).origin).dot(-ship.cradle(i).basis.z))
				ship._kick[i * ship.spec.bores.size() + j] = 99.0
		ship._since.fill(99.0)                                    # 剛才是試射，不算這艘船真的開過砲
		say(off < 0.05, "　火光和砲彈從每一根砲管的砲口出來", "最多偏 %.3f" % off)
		say(wild < 8.0, "　火雲都圍在砲口附近", "最遠 %.1f 公尺" % wild)
		say(back > 0.2, "　開砲時砲管往後縮", "%.2f" % back)

func _watch(fleet: Warships, scene: String, out: Dictionary) -> void:
	var cam: Camera3D = bt.view.camera
	for ship in fleet.ships:
		if not ship.visible:                                  # 這個鏡頭沒有它
			continue
		var f: Dictionary = out.get_or_add(ship.kind, {keel = -INF, bob = 0.0, shore = INF, guns = INF, drop = INF, wings = INF, shots = 0, seen = 0})
		f.keel = maxf(f.keel, ship.position.y + ship._part("").get_aabb().position.y)
		f.bob = maxf(f.bob, absf(ship.position.y))
		for i in ship.bearing.size():
			f.shore = minf(f.shore, ship.aim(i).z)
			if ship._since[i] < 0.05:                       # 這一幀才開的砲
				f.shots += 1
				f.guns = minf(f.guns, ship.pitch[i] / float(ship.spec.lay))
			elif ship._since[i] < 30.0:                     # 開過砲之後：砲管要一直抬著，不能放下去
				f.drop = minf(f.drop, ship.pitch[i] / float(ship.spec.lay))
		var facing: Array = range(ship._side.size()).map(func(i: int) -> float: return (ship.global_basis * ship.wing(i).basis.z).z)
		facing.sort()
		f.wings = minf(f.wings, facing[-facing.size() / 2])   # 朝岸那一舷的，一座都不能少
		var p := cam.global_transform.affine_inverse() * ship.global_position
		if p.z < 0.0 and absf(p.x / p.z) < tan(deg_to_rad(cam.fov) * 0.5) * 20.0 / 9.0 and scene != "well":
			f.seen += 1

func _leave() -> void:
	var land: Landing = bt.landing
	land.skip()
	var boat: LandingCraft = land.craft
	var x: float = land._x
	var others: Array[CraftRun] = land.fleet.runs.duplicate()
	var states := {}
	var nearest_boats := INF
	var gone := -1.0
	var t := 0.0
	while t < 95.0:
		await process_frame
		t += 1.0 / 30.0
		bt.ai.grace = 1e9
		bt.ambience._shell = 9.0
		var all: Array[CraftRun] = others.filter(func(r: CraftRun) -> bool: return not r.done)
		for r in all:
			if not states.has(r):
				states[r] = []
			if states[r].is_empty() or states[r][-1] != r.state:
				states[r].append(r.state)
			for q: CraftRun in all:
				if q != r and not q.done:
					nearest_boats = minf(nearest_boats, _gap(r.craft, q.craft))
			if is_instance_valid(boat) and not boat.is_queued_for_deletion():
				nearest_boats = minf(nearest_boats, _gap(r.craft, boat))
		if gone < 0.0 and (not is_instance_valid(boat) or boat.is_queued_for_deletion()):
			gone = t
	var fine := others.filter(func(r: CraftRun) -> bool: return not r.burning)
	say(gone > 20.0, "座機那艘船收跳板、退灘開走", "第 %.0f 秒開到看不見" % gone)
	say(fine.all(func(r: CraftRun) -> bool: return states[r] == ["in", "drop", "unload", "wait", "back", "turn", "away"]), "其他的船：靠岸、放跳板、放下載的東西、倒退、掉頭、離開", "%d 艘" % fine.size())
	say(bt.armour.landed >= fine.size(), "每艘載的戰車都開上沙灘", "%d 輛" % bt.armour.landed)
	say(nearest_boats > 8.0, "船和船不會撞在一起", "最近 %.1f 公尺" % nearest_boats)
	var left := 0
	for i: int in bt.map.props_near(x, CraftRun.berth(x)):
		var p: Dictionary = bt.map.prop_info[i]
		left += 1 if bt.map.props[i] and p.get("metal", false) and absf(p.x - x) < 4.0 else 0
	say(left == 0, "船開走後，原地不會留下看不見的障礙", "%d 個" % left)

## 兩艘船中心線的距離：船長 18 公尺，用前後兩個點量
func _gap(a: LandingCraft, b: LandingCraft) -> float:
	var out := INF
	for i: float in [-5.0, 5.0]:
		for j: float in [-5.0, 5.0]:
			out = minf(out, (a.position + a.basis.z * i).distance_to(b.position + b.basis.z * j))
	return out

## 每一段該有的都有沒有演到。時間都從過場的時鐘讀（和配樂剪輯對的是同一個時鐘）
func _story() -> void:
	var land: Landing = bt.landing
	var me: Unit = bt.player
	var snd: Sound = Sound.i
	var tune := -1.0                   # 戰場曲第幾秒進來
	var thin := 1.0                    # 放了之後，音樂最小聲的時候剩幾成（連匯流排的音量一起算）
	var full: float = AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Music"))
	var said := {}                     # 講過的對話
	var cuts := {}                     # 每個鏡頭從第幾秒開始
	var close := 0                     # 近看戰艦時，畫面上還有照實際大小畫的登陸艇
	var murk := 0                      # 全黑而且有人講話，幾幀
	var dark := false                  # 開機前感測鏡片是暗的
	var bright := false
	var gun: Unit = land.fire.guns[0]
	var shown := 0                     # 岸砲在畫面裡、沒被地形擋住幾幀
	var battery := 0
	var coast := {}                    # 岸砲的每一發：[從畫面裡看得到幾幀, 飛了幾幀, 照戰場上的彈道算差多少, 落地時離座機那艘船、中彈那艘船的中心多遠]
	var idle := 0                      # 座機下了船站著不動幾幀
	var salvo: Array[Vector3] = []
	var landed := -1.0
	var worse := -1                    # 第一輪全部落完 1 秒，岸上有幾個單位少血（更晚的不算：下船時友艇的機槍真的會打到碉堡）
	var release := -1.0
	var slam := -1.0
	var forts := land.navy.targets.duplicate()      # 兩輪齊射要打的砲廓
	var fell := {}                     # 每一座在第幾秒垮掉
	var seen := 0                      # 垮的時候在畫面裡的有幾座
	var broke := 0                     # 垮的時候真的拆成一塊一塊、沒有被藏起來的有幾座
	var should := 0                    # 有坍塌演出的工事有幾座
	var kills: int = bt.hud.kills
	var earned: int = bt.ledger.xp
	var flash: Array[float] = []       # 每一座砲塔開火在第幾秒（從它這一批的第一根砲管算）
	var fresh := {}                    # 每一座砲塔上一次有砲管開火是第幾秒
	var shots: Array[Array] = [[], []]       # 每一根砲管開火：[第幾秒, 哪艘船, 第幾根, 第幾輪]，兩輪各一組
	var waves: Array[Dictionary] = [{}, {}]      # 第幾發 → 在第幾秒落地，兩輪各一組
	var kick: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]      # 上一幀每根砲管的後座時鐘：變小就是剛開火
	var overhead := {}                 # 第一輪飛的時候，在畫面裡出現過的是哪幾發
	var checked := {}
	var tracks: Array[Vector4] = []    # 第一輪每一發：[從哪個 x 飛進來, 落在哪個 x, 第幾秒落地, 哪艘船打的]
	var air: LandingShells = null      # 正在飛（或剛飛完）的那一輪
	var wave := -1
	var close_by := INF                # 沒命中的落點，離還站著的工事最近多少
	var blocked := 0                   # 沒命中的落點上有東西的有幾發
	var crammed := 0                   # 粒子滿了、有東西畫不出來幾幀
	var where: Array[Array] = [[], []]       # 每一發落在哪裡，兩輪各一組
	var heard: Array[float] = []       # 砲聲在第幾秒響
	var booms := 0
	var struck: Array[float] = []      # 每一發落地各在第幾秒、爆炸聲各在第幾秒
	var blasts: Array[float] = []
	var bangs := _played(LandingShells.BANG)
	var rode := INF                    # 砲彈飛的時候，鏡頭離座機那艘船最遠多少（跟著砲彈跑就會很遠）
	var missed := -1.0                 # 近失彈落下
	var quietest := 1.0                # 耳朵聾掉時，聲音剩幾成
	var muffled := [1.0, 1.0]          # 放跳板前在船艙裡聽外面剩幾成、砸下去之後
	var deaf_at := -1.0                # 聲音完全回來是第幾秒
	var single := 0                    # 過場時一個一個分開畫的場景物件
	var kinds := {}                    # 過場時合起來畫的模型
	for m in land._stage._crowds:
		kinds[m.multimesh.mesh] = m.multimesh.instance_count
	for p: Node3D in bt.map.props:
		single += 1 if p and p.visible else 0
	var hp := {}
	for u: Unit in bt.combat.units:
		if u != me:
			hp[u] = _health(u)
	while land.active and land._t < 120.0:
		await process_frame
		if tune < 0.0 and snd._music_gain["combat"] > 0.99 and (snd._music["combat"] as AudioStreamPlayer).playing:
			tune = land._t
		elif tune > 0.0:
			thin = minf(thin, snd._music_gain["combat"] * AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Music")) / full)
		for u: Unit in forts:
			if not u.alive and not fell.has(u):
				fell[u] = land._t
				should += int(not Bunkers.plan(u).is_empty())
				broke += int(u.visible and bt.fx.ruins._ruins.any(func(r: Collapse.Ruin) -> bool: return r.unit == u and r.pieces.size() > 20))
				seen += 1 if _in_view(u.pos + Vector3(0, 5, 0)) and _clear_of(me, u.pos) else 0
		_track(coast)
		if not cuts.has(land.scene):
			cuts[land.scene] = land._t
		idle += int(land._ramp_down > 1.0 and me.vel.length() < 1.0 and land.scene != "hand")
		_listen(land, land._t, said)
		if Warships.CLOSE_UPS.has(land.scene):
			close += land.fleet.runs.filter(func(r: CraftRun) -> bool: return r.craft.is_visible_in_tree()).size() + int(land.craft.visible) + int(me.visible)
			close += bt.armour.tanks.filter(func(k: AlliedTank) -> bool: return k.is_visible_in_tree()).size()
		var ships: Warships = land.fleet.ships
		for n in ships.ships.size() if ships else 0:
			var ship := ships.ships[n]
			for i in ship._kick.size():
				if kick[n].size() == ship._kick.size() and ship._kick[i] < kick[n][i]:
					shots[int(land.scene == "again")].append([land._t, n, i])
					var tower := Vector2i(n, i / ship.spec.bores.size())
					if land._t - fresh.get(tower, -INF) > 0.5:      # 這座砲塔這一批的第一根
						flash.append(land._t)
					fresh[tower] = land._t
			kick[n] = ship._kick.duplicate()
		if _played("naval") > booms:
			heard.append(land._t)
		booms = _played("naval")
		crammed += int(bt.fx.particles._full)
		if land.navy.shells and land.navy.shells != air:      # 最後一發落地的那一幀它就收掉了，所以留著上一次拿到的
			air = land.navy.shells
			wave += 1
		if air:
			for i in air.shells.size():
				if air.progress(i) >= 1.0 and not waves[wave].has(i):
					waves[wave][i] = land._t
					struck.append(land._t)
			if wave == 0 and tracks.is_empty():
				for g: Array in NavalSupport.groups(NavalSupport.FIRST_ROUND):
					for i: int in Warships.barrels(g[0], g[1]).reduce(func(sum: int, n: int) -> int: return sum + n):
						var q: LandingShells.Shell = air.shells[tracks.size()]
						tracks.append(Vector4(q.off.x, q.at.x, q.after, g[0]))
			if where[wave].is_empty():
				where[wave].assign(air.shells.map(func(q: LandingShells.Shell) -> Vector3: return q.at))
			for i in air.shells.size():
				var down: Vector3 = air.shells[i].at
				if wave == 0 and air.shells[i].node and air.shells[i].node.visible and _in_view(air.shells[i].node.global_position):
					overhead[i] = true
				if not checked.has(air):      # 剛飛進來，誰都還沒垮
					var doomed: Array = air.shells.filter(func(q: LandingShells.Shell) -> bool: return forts.any(func(u: Unit) -> bool: return u.alive and Vector2(u.pos.x - q.at.x, u.pos.z - q.at.z).length() < 1.0))
					if air.shells[i] in doomed:
						continue
					for u: Unit in bt.combat.units:
						var gap := Vector2(u.pos.x - down.x, u.pos.z - down.z).length()
						if u != me and u.alive and not doomed.any(func(q: LandingShells.Shell) -> bool: return Vector2(u.pos.x - q.at.x, u.pos.z - q.at.z).length() < 1.0):
							close_by = minf(close_by, gap)
					blocked += int(not forts.any(func(u: Unit) -> bool: return land.navy.room(down, u)))
			checked[air] = true
		while blasts.size() < _played(LandingShells.BANG) - bangs:
			blasts.append(land._t)
		if missed < 0.0 and land.fire.missed:
			missed = land._t
		if missed > 0.0 and deaf_at < 0.0:
			quietest = minf(quietest, snd.deaf())
			if land._t > missed + 1.0 and snd.deaf() >= 1.0:
				deaf_at = land._t
		if wave == 0 and not air.over():
			rode = (0.0 if rode == INF else rode)
			rode = maxf(rode, bt.view.camera.global_position.distance_to(land.craft.position))
			salvo.assign(air.shells.map(func(q: LandingShells.Shell) -> Vector3: return q.at))
			if landed < 0.0 and air.progress(0) >= 1.0:
				landed = land._t
		if worse < 0 and waves[0].size() == FIRED and land._t > waves[0].values().max() + 1.0:
			worse = hp.keys().filter(func(u: Unit) -> bool: return not u in forts and (not is_instance_valid(u) or _health(u) < hp[u])).size()
		murk += int(bt.hud.blackout > 0.99 and land.radio.words != "")
		if land.scene == "eye":
			dark = dark or not land._lit
			bright = bright or land._lit
		if land.scene == "battery" and gun:
			battery += 1
			shown += 1 if _in_view(gun.pos + Vector3(0, 4.0, 0)) else 0
		if release < 0.0 and land.craft.angle > LandingCraft.RAMP_UP + 0.001:
			release = land._t
		if release > 0.0 and slam < 0.0 and land._ramp_down < 0.0:
			muffled[0] = minf(muffled[0], snd._att(snd.listener + Vector3(0, 0, 60)) / maxf(snd._att(snd.listener + Vector3(0, 0, 13)), 0.01))
		if slam > 0.0:
			muffled[1] = snd._att(snd.listener + Vector3(0, 0, 60)) / maxf(snd._att(snd.listener + Vector3(0, 0, 13)), 0.01)
		if slam < 0.0 and land._ramp_down >= 0.0:
			slam = land._t
	var lead: float = cuts.bismarck      # 開頭那一小段演完的時刻
	say(lead > 5.0 and lead < 7.2 and not flash.is_empty() and flash[0] - lead < 2.0, "開頭一小段（主人 2027-01-01：「感覺缺少一個開頭」），不超過七秒；滑到俾斯麥號之後 2 秒內開第一砲", "開頭 %.1f 秒，第一砲第 %.2f 秒" % [lead, flash[0] if flash else INF])
	say(murk > 45, "　黑畫面的時候有人講話（主人 2027-01-01：「一開始黑畫面的時候可以播放適合的台詞」）", "%.1f 秒" % (murk / 30.0))
	var lengths: Array = range(1, cuts.size()).map(func(i: int) -> float: return cuts.values()[i] - cuts.values()[i - 1])
	var stay: Array = range(4).map(func(i: int) -> float: return lengths[i + 1] - LandingCams.MOVE.get(cuts.keys()[i + 1], 0.0))      # 扣掉從上一艘滑過來的時間
	say(cuts.guns - lead < 16.5 and stay.max() < 4.7, "三艘戰艦輪流齊射，鏡頭停在一艘前面最多四秒半", "、".join(stay.map(func(q: float) -> String: return "%.1f" % q)) + "；每個鏡頭 " + "、".join(lengths.map(func(q: float) -> String: return "%.1f" % q)))
	say(not flash.is_empty() and absf(tune - flash[0]) < 0.05, "第一輪齊射的那一刻，戰場曲用原本的大小進來", "第 %.2f 秒" % tune)
	say(thin > 0.99, "音樂放了之後一路不變小，開機、近失彈、放跳板都不讓開", "最小剩 %.0f%%" % (thin * 100.0))
	say(absf(landed - lead - 19.7) < 0.15 and absf(release - missed - 6.6) < 0.2 and absf(slam - missed - 8.0) < 0.2, "落彈、鬆跳板、砸下的時間沒有跑掉", "第 %.1f 秒落彈，近失彈之後 %.1f 秒鬆跳板、%.1f 秒砸下" % [landed, release - missed, slam - missed])
	say(close == 0, "近看戰艦時旁邊沒有登陸艇、友軍戰車和座機（戰艦是縮小的，擺在一起會穿幫）", "%d" % close)
	var inland := salvo.filter(func(p: Vector3) -> bool: return p.z > MapGeo.shore(p.x) + 20.0)
	var by := range(3).map(func(n: int) -> int: return shots[0].filter(func(q: Array) -> bool: return q[1] == n).size())
	say(by == [8, 9, 10] and shots[0].size() == FIRED and waves[0].size() == FIRED and inland.size() == FIRED, "第一輪：俾斯麥號 8 門、羅德尼號 9 門、內華達號 10 門全打，頭上就飛過 27 發，全部砸在岸上", "開了 %s 門、落下 %d 發" % [str(by), waves[0].size()])
	say(shots[1].size() == 8 and waves[1].size() == 8 and shots[1].all(func(q: Array) -> bool: return q[1] == 0), "第二輪：只有俾斯麥號裝填好，8 門就是 8 發", "開了 %d 門、落下 %d 發" % [shots[1].size(), waves[1].size()])
	var first := NavalSupport.groups(NavalSupport.FIRST_ROUND)
	var second := NavalSupport.groups(NavalSupport.SECOND)
	for n in 2:                        # 同一次齊射裡，落地的先後間隔要和砲口噴火一樣；第一輪三艘之間集中到看灘頭的鏡頭裡，照開火的先後（NavalSupport.groups）
		var beat := 0.0
		var queue := 0.0
		var from := 0
		for g: Array in [first, second][n]:
			var per: int = Battleship.CLASSES[Warships.LINE[g[0]][0]].bores.size()
			var tubes := []                # 這一批照順序是哪幾根砲管
			for tower: Array in Warships.HALVES[g[0]][g[1]]:
				tubes.append_array(tower[1].map(func(j: int) -> int: return tower[0] * per + j))
			var fired: Array = tubes.map(func(k: int) -> Array: return shots[n].filter(func(q: Array) -> bool: return q[1] == g[0] and q[2] == k)[0])
			for i in fired.size():
				beat = maxf(beat, absf((fired[i][0] - fired[0][0]) - (waves[n].get(from + i, INF) - waves[n].get(from, INF))))
			queue = maxf(queue, absf(waves[n].get(from, INF) - waves[n].get(0, INF) - g[2]))
			from += fired.size()
		say(beat < 0.1 and queue < 0.1 and from == waves[n].size(), "　第%s輪落地的先後間隔和開火一樣，一艘落完下一艘才落" % ["一", "二"][n], "同一次齊射最多差 %.2f 秒、每一組之間最多差 %.2f 秒" % [beat, queue])
	for n in 3:
		var rest := INF                # 同一根砲管隔多久又開火
		var seen_at := {}
		for q: Array in shots[0] + shots[1]:
			if q[1] == n:
				rest = minf(rest, q[0] - seen_at.get(q[2], -INF))
				seen_at[q[2]] = q[0]
		say(rest >= Warships.RELOAD[n], "　%s 每一根砲管，裝填好才再開火" % Warships.LINE[n][0], "只開過一次" if rest == INF else "隔 %.1f 秒（至少 %.0f）" % [rest, Warships.RELOAD[n]])
	say(overhead.size() >= 24, "　飛過頭上的砲彈看得到", "%d／27 發進過畫面" % overhead.size())
	say(close_by > 15.0 and blocked == 0, "　沒命中的都落在空地上，不會砸在東西上卻沒壞", "離別的工事最近 %.0f 公尺、落點上有東西的 %d 發" % [close_by, blocked])
	say(crammed == 0, "　兩輪齊射的煙火都畫得出來，粒子沒有滿", "滿了 %d 幀" % crammed)
	say(rode < 12.0, "　鏡頭留在船上，不跟著砲彈跑", "離船最遠 %.1f 公尺" % rode)
	say(flash.size() == 15 and _apart(flash, heard) < 0.05, "戰艦開火：砲聲跟著火光一起響", "%d 座次砲塔開火，最多差 %.2f 秒" % [flash.size(), _apart(flash, heard)])
	say(struck.size() == 35 and _apart(struck, blasts) < 0.05, "砲彈落地：爆炸聲跟著火光一起響", "%d 發，最多差 %.2f 秒" % [struck.size(), _apart(struck, blasts)])
	say(quietest < 0.3 and deaf_at > missed + 1.5 and deaf_at < missed + 3.0, "近失彈：耳朵先聾掉，再慢慢恢復", "第 %.1f 秒落下，聲音剩 %.0f%%，第 %.1f 秒恢復" % [missed, quietest * 100.0, deaf_at])
	say(muffled[0] < 0.3 and muffled[1] > 0.6, "放跳板前在船艙裡，外面的槍砲聲隔著鋼板；砸下去才全部進來", "60 公尺外剩 %.0f%%，砸下後 %.0f%%" % [muffled[0] * 100.0, muffled[1] * 100.0])
	say(worse == 0, "　第一輪只打掉它要打的那一座，岸上別的東西一個都沒少", "少血 %d 個" % worse)
	var aside: Array = forts.map(func(u: Unit) -> float: return u.pos.x - land._x)
	say(forts.size() == 3 and aside[0] < aside[1] and aside[1] < aside[2] and aside[0] < 0.0 and aside[2] > 0.0 and forts.all(func(u: Unit) -> bool: return not u.alive and not Bunkers.stands(u)), "三艘戰艦各炸垮一座工事：俾斯麥號最右邊、羅德尼號中間、內華達號最左邊", "、".join(forts.map(func(u: Unit) -> String: return "%s（%+d 公尺）" % [u.data.eid, u.pos.x - land._x])))
	say(seen == 3 and fell.size() == 3 and fell.get(forts[1], INF) < fell.get(forts[2], 0.0) and fell.get(forts[2], INF) < cuts.eye and fell.get(forts[0], 0.0) > slam + 1.0, "　三座都在畫面裡炸開，沒有被座機擋住：第一輪先中間、再左邊，右邊那座第二輪才中", "第 %s 秒" % str(fell.values().map(func(q: float) -> float: return snappedf(q, 0.1))))
	say(should >= 2 and broke == should, "　被艦砲打中的工事和戰場上一樣一塊一塊垮下來，不會因為離得遠就不演", "%d／%d 座" % [broke, should])
	var walls: int = forts.filter(func(u: Unit) -> bool: return str(u.data.eid) in NavalSupport.FORTS).size()
	bt.mission.refresh(bt.combat.units, bt.ai)
	var goal: Mission.Objective = bt.mission.objectives.filter(func(o: Mission.Objective) -> bool: return o.squad == "灘頭砲廓群")[0]
	say(walls >= 2 and goal.total - goal.left == walls and bt.hud.kills == kills and bt.ledger.xp == earned, "　打掉幾座砲廓，作戰目標就少幾座，但不算座機的戰果", "少 %d 座，剩 %d／%d 座，擊毀 %d、功勳 %d" % [walls, goal.left, goal.total, bt.hud.kills - kills, bt.ledger.xp - earned])
	say(dark and bright, "座機開機：感測鏡片先暗後亮", "")
	say(shown >= battery * 0.9, "岸砲還擊：從海上看得到遠處那門砲", "%d／%d 幀看得到" % [shown, battery])
	_coast(coast)
	say(idle < 33, "座機下船走到定位，砲廓剛好炸垮就交還鏡頭，不會站在那裡乾等", "站著不動 %.1f 秒" % (idle / 30.0))
	_pattern(where, forts)
	_tracks(tracks)
	var merged := 0
	for k: Mesh in kinds:
		merged += kinds[k]
	say(single < 40 and merged > 100, "灘頭的障礙物、樹同一種一次畫完（這一幕以前是全遊戲最重的畫面）", "合起來 %d 個、%d 種，分開畫 %d 個" % [merged, kinds.size(), single])
	for i in 105:                      # 交還鏡頭之後還有一句在講，再聽 3.5 秒
		await process_frame
		_listen(land, land._t + (i + 1) / 30.0, said)
	_lines(said, land.radio.said, shots, waves, cuts)
	var late: float = said.hit[1] - land._t if said.has("hit") else INF
	var trail: float = said.rapid[1] - land._t if said.has("rapid") else INF
	say(late < 0.5 and trail < 2.8, "「命中」在交還鏡頭前後講完，只剩「急速射」那一句跟著進戰場", "差 %.1f 秒、%.1f 秒" % [late, trail])
	say(bt.hud.radio == "" and land.navy.shells == null and land._stage._crowds.is_empty() and land.fleet.runs.all(func(r: CraftRun) -> bool: return r.craft.visible), "結束後對話收掉、船和場景物件都放回來", "")
	say(me.parts.values().all(func(p: Part) -> bool: return not p.alive or p.materials.all(func(m: ShaderMaterial) -> bool: return m.get_shader_parameter("dark") in [null, 0.0])), "　座機的燈全部亮著", "")

## 岸砲打出來的每一發，每幀記一次
func _track(coast: Dictionary) -> void:
	var fire: LandingFire = bt.landing.fire
	for r in fire.rounds:
		if r.gun == null or r.wait > 0.0:
			continue
		if not coast.has(r):             # 拿戰場上真的會打的那一發來比（battle/rockets.gd），比完就丟掉
			var dir := Vector3(r.to.x - r.from.x, 0, r.to.z - r.from.z).normalized() + Vector3(0, tan(float(GunLay.LAY.m272[1])), 0)
			var real: Rockets.Shell = bt.ai.rockets.lob(r.gun, r.from, dir, r.to, GunLay.hang("coast", Vector2(r.to.x - r.from.x, r.to.z - r.from.z).length()), true, 0.0, 0.0)
			bt.ai.rockets._shells.erase(real)
			var off := 0.0
			var p := real.p
			var v := real.v
			for i in int(r.time * 240.0):
				v.y -= real.fall / 240.0
				p += v / 240.0
				off = maxf(off, p.distance_to(r.at((i + 1) / 240.0 / r.time)))
			coast[r] = {"seen": 0, "all": 0, "off": off, "gun": r.gun, "muzzle": r.from.distance_to(bt.ai.brain(r.gun).muzzle.global_position), "scene": "", "well": 0, "near": 0}
		var c: Dictionary = coast[r]
		c.scene = bt.landing.scene
		c.all += 1
		c.seen += int(_in_view(r.at(r.t / r.time)))
		if c.scene == "well":
			c.well += 1
			c.near += int(_in_view(r.at(r.t / r.time)))
		c.own = (bt.landing.craft.global_transform.affine_inverse() * r.to)
		c.other = fire.victim.craft.global_transform.affine_inverse() * r.to if fire.victim else Vector3.INF

func _coast(coast: Dictionary) -> void:
	var all: Array = coast.values()
	say(all.size() == 4 and range(4).all(func(i: int) -> bool: return all.filter(func(c: Dictionary) -> bool: return c.gun == all[i].gun).size() == 1), "岸砲一趟打四發，一門砲只打一發（15 公分砲裝填要二十幾秒）", "%d 發" % all.size())
	if all.size() != 4:
		return
	say(all.all(func(c: Dictionary) -> bool: return c.muzzle < 1.0 and c.off < 1.5), "　從砲口飛出來，彈道和戰場上同一門砲一樣", "最多差 %.1f 公尺" % all.map(func(c: Dictionary) -> float: return c.off).max())
	say(all[0].seen > all[0].all * 0.9 and all[1].seen > all[1].all * 0.9 and all[2].near > all[2].well * 0.85, "　前兩發從開火到落地都在畫面裡，第三發換到艙裡之後也一路看得到", "%d／%d、%d／%d、%d／%d 幀" % [all[0].seen, all[0].all, all[1].seen, all[1].all, all[2].near, all[2].well])
	say(all[0].scene == "battery" and Vector2(all[0].own.x, all[0].own.z).length() > 11.0 and Vector2(all[0].other.x, all[0].other.z).length() > 9.0, "　第一發落在兩艘船中間的水裡", "離座機的船 %.0f 公尺、離隔壁的船 %.0f 公尺" % [Vector2(all[0].own.x, all[0].own.z).length(), Vector2(all[0].other.x, all[0].other.z).length()])
	say(all[1].scene == "battery" and absf(all[1].other.x) < 2.7 and absf(all[1].other.z) < 9.0, "　第二發直接打在隔壁的船上", "%s" % str(all[1].other.round()))
	say(all[2].scene == "well" and absf(all[2].own.x) > 3.6 and absf(all[2].own.x) < 7.5 and absf(all[2].own.z) < 9.0, "　第三發貼著座機的船落下，沒有打進船裡", "離船中線 %.1f 公尺" % absf(all[2].own.x))

## 記下每一句從第幾秒講到第幾秒、在哪個鏡頭、字幕寫什麼
func _listen(land: Landing, now: float, said: Dictionary) -> void:
	for key in land.radio.said:
		if not said.has(key):
			var file: AudioStream = load(LandingRadio.FOLDER % key) if ResourceLoader.exists(LandingRadio.FOLDER % key) else null
			said[key] = [now, now + (file.get_length() if file else INF), land.scene, land.battle.hud.radio]

## 無線電：每一句都有錄音、都講到；前一句講完才講下一句；每艘船照自己國家的程序，喊「放」之後才開火；喊「注意，彈著」之後才落地、落地之後才報遠近
func _lines(said: Dictionary, order: Array[String], shots: Array[Array], waves: Array[Dictionary], cuts: Dictionary) -> void:
	var missing: Array = LandingRadio.LINES.keys().filter(func(k: String) -> bool: return not said.has(k) or said[k][1] == INF or said[k][3] != "%s：%s" % LandingRadio.LINES[k])
	say(missing.is_empty() and order.size() == LandingRadio.LINES.size(), "無線電每一句都講到，都有錄音和字幕", "%d 句%s" % [order.size(), "" if missing.is_empty() else "，缺 " + "、".join(missing)])
	if not missing.is_empty():
		return
	var tight := INF                   # 前後兩句最少隔多久
	var pair := ""
	for i in range(1, order.size()):
		if said[order[i]][0] - said[order[i - 1]][1] < tight:
			tight = said[order[i]][0] - said[order[i - 1]][1]
			pair = "%s、%s" % [order[i - 1], order[i]]
	say(tight > 0.2, "　前一句講完，喘口氣才講下一句（主人 2026-12-31：「台詞好像有點快」）", "最近隔 %.2f 秒（%s）" % [tight, pair])
	for q: Array in [["fire_1", 0, 0], ["rod_fire", 0, 1], ["nev_fire", 0, 2], ["fire_2", 1, 0]]:
		var wait: float = shots[q[1]].filter(func(f: Array) -> bool: return f[1] == q[2])[0][0] - said[q[0]][0]
		var after: float = wait - (said[q[0]][1] - said[q[0]][0])
		say(after > -0.25 and after < 0.7, "　「%s」講完就開火" % LandingRadio.LINES[q[0]][1], "隔 %.2f 秒" % after)
	say(said.rod_open[0] > said.rod_ready[1] and said.rod_fire[0] > said.rod_open[1] and said.nev_plot[0] > said.nev_ready[1] and said.nev_fire[0] > said.nev_plot[1], "　羅德尼號：備便、准許、放；內華達號：砲塔備便、諸元完成、放", "")
	for q: Array in [["rodney", "rod_ready", 0], ["nevada", "nev_ready", 1]]:      # 聲音先行：下一艘的報告在上一艘還在打的時候就先進來，畫面才換過去；喊「放」一定在自己的近景裡
		var early: float = cuts[q[0]] - said[q[1]][0]
		var last: float = shots[0].filter(func(f: Array) -> bool: return f[1] == q[2]).map(func(f: Array) -> float: return f[0]).min()
		say(early > 0.0 and said[q[1]][0] > last and said[q[1].left(4) + "fire"][0] > cuts[q[0]], "　%s的報告先進來，畫面才換過去" % LandingRadio.LINES[q[1]][0].left(4), "早 %.2f 秒" % early)
	var lead: float = said.splash[0] - waves[0][0]
	say(lead >= 0.0 and lead < 0.2, "　砲彈落下的那一刻才喊「注意，彈著」", "晚 %.2f 秒" % lead)
	var after: Array = [said.over[0] - waves[0][7], said.rod_straddle[0] - waves[0][8], said.nev_hit[0] - waves[0][17], said.straddle[0] - waves[1][0], said.hit[0] - waves[1][4]]      # 看得到土柱才報（主人 2026-12-31：「還沒看到彈著點就說台詞了」）
	say(after.min() > 0.3 and after.max() < 1.3, "　看到彈著點才報遠彈、跨射、命中", "落地後 %.2f～%.2f 秒" % [after.min(), after.max()])
	say(said.rapid[0] > said.hit[1], "　命中了才下令急速射", "")
	say(said.alarm[2] == "eye" and said.alarm[1] < said.tally[0] and said.tally[2] == "inbound" and said.tally[0] < cuts.raid + LandingRaid.CHARGE.x, "　軍艦先喊「左舷警報」，噴火長機喊「目視敵機」，才開火", "")
	say(said.correct[0] > said.over[1] and said.ready[0] > said.correct[1] and said.permit[0] > said.ready[1] and said.fire_2[0] > said.permit[1], "　報了遠彈才修正；第二輪照德國海軍的程序：備便請求、艦長准許、放", "")

## 落點照觀測員報的樣子：遠彈八發都在目標後面約一百公尺；跨射有近有遠、左右都有；命中的那一發砸在目標上
func _pattern(where: Array[Array], forts: Array[Unit]) -> void:
	var far: Array = where[0].slice(0, 8).map(func(p: Vector3) -> float: return p.z - forts[0].pos.z)
	say(far.size() == 8 and far.min() > 85.0 and far.max() < 118.0, "俾斯麥號報「遠彈」、修正「減一百」：八發都落在它的目標後面約一百公尺", "%.0f～%.0f 公尺" % [far.min(), far.max()])
	_straddled(where[0].slice(8, 17), forts[1].pos, 3, 3, "羅德尼號報「跨射，正中」：九發裡三發近、三發遠、一發正中")
	_straddled(where[1].slice(0, 4), forts[0].pos, 2, 2, "俾斯麥號第二輪報「跨射」：兩發近、兩發遠")
	var on := func(some: Array, u: Unit) -> int: return some.filter(func(p: Vector3) -> bool: return p.distance_to(u.pos) < 2.0).size()
	say(on.call(where[0].slice(8, 17), forts[1]) == 1 and on.call(where[0].slice(17, 22), forts[2]) == 1 and on.call(where[1].slice(4, 8), forts[0]) == 1, "報「正中」「命中」：那一批裡有一發直接砸在目標上", "")

## 第一輪的彈道對得上船的位置：看著岸上，俾斯麥號從右邊來、羅德尼號從中間、內華達號從左邊，一艘落完換下一艘，空中不交叉
func _tracks(tracks: Array[Vector4]) -> void:
	var of := func(ship: int, axis: int) -> Array: return tracks.filter(func(t: Vector4) -> bool: return int(t.w) == ship).map(func(t: Vector4) -> float: return t[axis])
	var mixed := 0                     # 後一艘的砲彈，比前一艘的早到
	var crossed := 0                   # 同一輪裡，飛進來時在左邊、落地卻在右邊
	for a in tracks:
		for b in tracks:
			mixed += int(a.w < b.w and a.z >= b.z)
			crossed += int(a.w < b.w and a.x >= b.x)
	var mean := range(3).map(func(ship: int) -> float: return of.call(ship, 1).reduce(func(sum: float, x: float) -> float: return sum + x, 0.0) / of.call(ship, 1).size())      # 三座工事靠得近，落點的邊緣會重疊，所以比中心
	crossed += int(mean[0] >= mean[1]) + int(mean[1] >= mean[2])
	for ship in 3:
		var from: Array = of.call(ship, 0)
		var to: Array = of.call(ship, 1)
		for half: Array in [range(0, Warships.barrels(ship, 0).reduce(func(sum: int, n: int) -> int: return sum + n)), range(Warships.barrels(ship, 0).reduce(func(sum: int, n: int) -> int: return sum + n), from.size())]:
			for i: int in half:
				for j: int in half:
					crossed += int(from[i] < from[j] - 0.01 and to[i] > to[j] + 0.01)
	say(of.call(0, 0).max() < -10.0 and of.call(2, 0).min() > 10.0 and of.call(1, 0).max() < 10.0 and of.call(1, 0).min() > -10.0, "砲彈從各船的方位飛過來：俾斯麥號從右邊、羅德尼號從中間、內華達號從左邊", "")
	say(tracks.size() == FIRED and mixed == 0 and crossed == 0, "　落地的順序就是開火的順序，彈道不交叉", "順序顛倒 %d 對、交叉 %d 對" % [mixed, crossed])

## 夾住 at：剛好 near 發落在前面、beyond 發落在後面，左右兩邊都有，不能散得太開
func _straddled(points: Array, at: Vector3, near: int, beyond: int, what: String) -> void:
	var off: Array = points.map(func(p: Vector3) -> Vector2: return Vector2(p.x - at.x, p.z - at.z))
	var short: Array = off.filter(func(p: Vector2) -> bool: return p.y < -14.0)
	var long: Array = off.filter(func(p: Vector2) -> bool: return p.y > 14.0)
	var wide := func(some: Array) -> bool: return some.any(func(p: Vector2) -> bool: return p.x < 0.0) and some.any(func(p: Vector2) -> bool: return p.x > 0.0)
	say(short.size() == near and long.size() == beyond and wide.call(short) and wide.call(long) and off.all(func(p: Vector2) -> bool: return p.length() < 44.0),
		what + "，把目標夾在中間", "、".join(off.map(func(p: Vector2) -> String: return "%+.0f／%+.0f" % [p.y, p.x])))

## 每一個時間點，離另一組裡最近的那個差幾秒：回傳最差的
func _apart(a: Array[float], b: Array[float]) -> float:
	var worst := 0.0 if not a.is_empty() and not b.is_empty() else INF
	for t in a:
		worst = maxf(worst, b.map(func(q: float) -> float: return absf(q - t)).min() if not b.is_empty() else INF)
	return worst

## 這種聲音（全部變化加起來）播過幾次
func _played(kind: String) -> int:
	var sum := 0
	for k: String in Sound.i.played:
		if k == kind or k.begins_with(kind + "_") and k.trim_prefix(kind + "_").is_valid_int():
			sum += Sound.i.played[k]
	return sum

func _health(u: Unit) -> float:
	var sum := 0.0
	for k: String in u.parts:
		sum += u.parts[k].hp if u.parts[k].alive else 0.0
	return sum

## 這一點在手機橫拿 20:9 的畫面裡，中間也沒有地形擋著
func _in_view(at: Vector3) -> bool:
	var cam: Camera3D = bt.view.camera
	var q := cam.global_transform.affine_inverse() * at
	var v := tan(deg_to_rad(cam.fov) * 0.5)
	if q.z > 0.0 or absf(q.y / q.z) > v * 0.78 or absf(q.x / q.z) > v * 20.0 / 9.0:
		return false
	for i in range(1, 20):
		var p := cam.global_position.lerp(at, i / 20.0)
		if p.y < Gfx.height(p.x, p.z):
			return false
	return true

## 從鏡頭看過去，這座工事有沒有被座機擋住：往它中間和左右各 3 公尺拉三條視線，至少兩條沒碰到座機身上的任何一片
func _clear_of(me: Unit, at: Vector3) -> bool:
	var eye: Vector3 = bt.view.camera.global_position
	var side := (at - eye).cross(Vector3.UP).normalized() * 3.0
	var free := 0
	for k: float in [-1.0, 0.0, 1.0]:
		var to := at + Vector3(0, 3, 0) + side * k
		free += int(me.find_children("*", "MeshInstance3D", true, false).all(func(mi: MeshInstance3D) -> bool:
			var back := mi.global_transform.affine_inverse()
			return mi.name == "Ident" or not mi.is_visible_in_tree() or mi.mesh.generate_triangle_mesh().intersect_segment(back * eye, back * to).is_empty()))
	return free >= 2

## 空戰。飛機的快慢、方向、距離都從每一幀實際的位置量，不看航線表
func _raid() -> void:
	var land: Landing = bt.landing
	var raid: LandingRaid = land.raid
	var me: Unit = bt.player
	var foes: Array = raid.bombers + raid.ravens
	var all: Array = foes + raid.spits
	await _approach(raid, foes)
	var hp := _health(me)
	var kills: int = bt.hud.kills
	var burning: int = land.fleet.runs.filter(func(r: CraftRun) -> bool: return r.burning).size()
	var was: Array = all.map(func(p: LandingRaid.Flyer) -> Vector3: return _plane(p))
	say(raid.bombers.size() == 3 and raid.ravens.size() == 5 and raid.spits.size() == 5, "三架禿鷲、五架渡鴉、五架噴火", "")
	_muzzles(raid)
	raid.flashes = 0
	_formation(raid, land.craft.position)
	var looked := 0.0                  # 聽到警報，座機轉頭多少度
	var called := {}                   # 哪一句在空戰的第幾秒講
	var opened := INF                  # 第一次開火在第幾秒
	var coming := 0                    # 開火之前，八架敵機同時在畫面裡幾幀
	var over := INF                    # 噴火編隊從座機頭上多高過去
	var wrong := 0                     # 鏡頭還朝著海的時候就看得到敵機：會以為敵機是從船團那邊來的
	var whirl := 0.0                   # 滾得最快的一刻，每秒幾度
	var shaky := 0                     # 一秒之內左、右、左來回滾（各超過每秒 60 度）幾次：看起來就是抖。只換一次邊是正常的轉彎
	var tilt: Array = all.map(func(p: LandingRaid.Flyer) -> Basis: return p.at.basis)
	var leaned: Array = all.map(func(_p: LandingRaid.Flyer) -> Array: return [0.0, -INF])      # 每一架上一次滾得很快是往哪邊、上一次換邊是第幾秒
	var spread := INF                  # 對頭開火的那一刻，護航的渡鴉離原本的隊形最少多遠
	var hurt := INF                    # 第二架禿鷲第一次中彈是第幾秒
	var doom := 0                      # 它從中彈到掉進海裡，在畫面裡幾幀、總共幾幀
	var dying := 0
	var veer := 0.0                    # 它往下掉的路上，一幀之內速度最多變多少（突然停住、突然往下掉就會很大）
	var speed := Vector3.ZERO
	var sink := [0, 0, 0.0, Vector3.ZERO, INF, INF, 0]      # 被防空砲打下來的那架噴火：[在畫面裡幾幀, 總共幾幀, 一幀之內速度最多變多少, 上一幀的速度, 第一次中彈第幾秒, 落海時離最近的船多遠, 那時岸砲的砲彈落了幾發]
	var own := INF                     # 防空砲瞄著的噴火，旁邊的敵機最近多遠
	var same := 0.0                    # 防空砲彈的速度，和戰場上那一型差幾成
	var turned := 0.0                  # 開火時砲塔和射向差幾弧度
	var wet := INF                     # 帶頭的禿鷲掉進海裡是過場第幾秒
	var gap := INF                     # 之後幾秒岸砲就開火
	var slow := INF
	var fast := 0.0
	var skid := 0.0                    # 機頭和飛行方向最多差幾度
	var low := INF                     # 離地面、海面最近
	var boats := INF                   # 離登陸艇最近
	var close := INF                   # 兩架飛機最近
	var wander := 0.0                  # 打起來之後，離沙灘上空的中心最遠多少
	var pops := 0                      # 在畫面裡憑空跳到別的地方
	var aimed := {}                    # 防空砲瞄過哪幾架噴火
	var whole := 0                     # 還在飛的戰鬥機全部在同一個畫面裡，幾幀
	var most := 0                      # 纏鬥的時候，十架戰鬥機最多幾架在同一個畫面裡
	var frames := 0
	var seen := 0                      # 俯衝的那架在畫面裡幾幀
	var kill_seen := false             # 掉進海裡的時候在畫面裡
	var lit := -1.0                    # 噴火打中第一發
	var grave := Vector3.INF
	var clear := INF                   # 第二架禿鷲掉進海裡的時候，離最近的船多遠
	var safe := false                  # 投彈、掉下去的時候，座機沒受傷、也沒有船燒起來（後來被岸砲打中的那一艘不算它的）
	var blast := INF                   # 炸彈落點離最近的船多遠
	var fired := {}                    # 哪幾組開過火
	var middle := raid._home + LandingRaid.MIDDLE
	var loser: LandingRaid.Flyer = raid.spits[LandingRaid.SHOT]
	while land.scene != "hand":
		await process_frame
		for key: String in ["alarm", "tally"]:
			if land.radio.said.has(key) and not called.has(key):
				called[key] = raid.clock
		looked = minf(looked, rad_to_deg(me.aim_yaw) if raid.clock < 0.0 else 0.0)
		var ahead: Vector3 = -bt.view.camera.global_basis.z
		if raid.visible and raid.clock < LandingRaid.CLOSE_BY and ahead.z < 0.0 and foes.any(func(p: LandingRaid.Flyer) -> bool: return _in_view(p.shown.origin)):
			wrong += 1
		if raid.flashes > 0:
			if opened == INF:
				opened = raid.clock
				for i in raid.ravens.size():
					spread = minf(spread, raid.ravens[i].at.origin.distance_to(raid._home + LandingFlight.inbound(raid.clock, LandingFlight.ESCORT[i])))
		elif foes.all(func(p: LandingRaid.Flyer) -> bool: return _in_view(_plane(p))):
			coming += 1
		if raid.clock > 1.2 and raid.down < 0.0:      # 鏡頭跟上帶頭那架之後，一直到它掉進海裡
			frames += 1
			seen += int(_in_view(raid.bombers[0].node.global_position))
		if lit < 0.0 and raid.hits > 0:
			lit = raid.clock
		if raid.holed > 0 and raid.lost < 0.0:
			hurt = minf(hurt, raid.clock)
			dying += 1
			doom += int(_in_view(raid.bombers[1].at.origin))
			if raid.bombers[1].struck > -INF:
				veer = maxf(veer, speed.distance_to(raid.bombers[1].vel))
			speed = raid.bombers[1].vel
		if raid.pierced > 0 and sink[4] == INF:
			sink[4] = raid.clock
		if raid.clock > LandingRaid.HIT_BY_FLAK - 0.9 and raid.ours < 0.0:
			sink[0] += int(_in_view(loser.at.origin))
			sink[1] += 1
			if loser.struck > -INF and raid.clock > loser.struck + 0.05:
				sink[2] = maxf(sink[2], loser.vel.distance_to(sink[3]))
			sink[3] = loser.vel
		if raid.ours >= 0.0 and sink[5] == INF:
			sink[6] = land.fire.rounds.filter(func(r: LandingFire.Round) -> bool: return r.gun != null and r.t >= r.time).size()
			for r in land.fleet.runs + [land]:
				sink[5] = minf(sink[5], (r.craft.position * Vector3(1, 0, 1)).distance_to(raid.sunk))
		for r in raid.flak.flak._rounds:              # 剛打出去的：從砲口到落點的速度、砲塔和射向差幾度
			if r.t > 0.0 and r.t < 0.05:
				var gun: Unit = r.gun
				same = maxf(same, absf((r.from as Vector3).distance_to(r.to) / r.time / float(Flak.GUNS[str(gun.data.eid)][3]) - 1.0))
				var flat: Vector3 = (r.to - r.from) * Vector3(1, 0, 1)
				turned = maxf(turned, absf(angle_difference(gun.aim_yaw, atan2(flat.x, flat.z))) * flat.length() / (r.from as Vector3).distance_to(r.to))      # 打正上方的時候，方位差很多，實際只差一點點
		for i in raid.flak.guns.size():
			if raid.flak._aim[i]:
				own = minf(own, foes.map(func(q: LandingRaid.Flyer) -> float: return q.at.origin.distance_to(raid.flak._aim[i].at.origin)).min())
		if raid.down >= 0.0 and wet == INF:
			wet = land._t
		if gap == INF and wet < INF and land.fire.first >= 0.0:
			gap = land._t - wet
		if raid.splashed > 0 and blast == INF:
			for d: float in [-1.0, 1.0]:
				for r in land.fleet.runs + [land]:
					blast = minf(blast, (r.craft.position * Vector3(1, 0, 1)).distance_to(raid.bombed[int(d > 0.0)]))
		if raid.lost >= 0.0 and clear == INF:         # 掉進海裡的那一刻量：船一直往岸上開
			for r in land.fleet.runs + [land]:
				clear = minf(clear, r.craft.position.distance_to(raid.bombers[1].at.origin))
		if raid.down >= 0.0 and grave == Vector3.INF:
			grave = raid._grave
			kill_seen = _in_view(grave + Vector3(0, 3, 0))
			safe = is_equal_approx(_health(me), hp) and land.fleet.runs.filter(func(r: CraftRun) -> bool: return r.burning).size() == burning
		var on_screen := 0
		var gone: Array = all.map(func(p: LandingRaid.Flyer) -> bool: return not p.up_there())      # 被打掉的另外量
		for g in raid.flak._aim:
			if g:
				aimed[g] = true
		for i in all.size():
			var p: LandingRaid.Flyer = all[i]
			if gone[i]:
				continue
			var at := _plane(p)
			var v: Vector3 = (at - was[i]) * 30.0
			var shown := raid.visible and _in_view(at)
			on_screen += int(shown and i > 2)
			if v.length() > 120.0:                        # 換一段航線：只准在畫面外
				pops += int(shown or (raid.visible and _in_view(was[i])))
				was[i] = at
				tilt[i] = p.at.basis
				continue
			was[i] = at
			var b: Basis = tilt[i]
			var nose := p.at.basis.z
			var roll := rad_to_deg((b.y - nose * b.y.dot(nose)).normalized().signed_angle_to(p.at.basis.y.normalized(), nose)) * 30.0
			tilt[i] = p.at.basis
			whirl = maxf(whirl, absf(roll))
			if absf(roll) > 60.0:
				if leaned[i][0] * roll < 0.0:
					shaky += int(raid.clock - leaned[i][1] < 1.0)
					leaned[i][1] = raid.clock
				leaned[i][0] = signf(roll)
			slow = minf(slow, v.length())
			fast = maxf(fast, v.length())
			skid = maxf(skid, rad_to_deg(p.at.basis.z.angle_to(v)))
			low = minf(low, at.y - maxf(0.0, Gfx.height(at.x, at.z)))
			if i > 2 and raid.clock > 3.0:
				wander = maxf(wander, at.distance_to(middle))
			if p in raid.spits and absf(at.z - me.pos.z) < 6.0 and raid.clock < 0.0:
				over = minf(over, at.y - me.pos.y)
			for r in land.fleet.runs + [land._own if land._own else null]:
				if r:
					boats = minf(boats, at.distance_to(r.craft.global_position))
			for j in i:
				if not gone[j]:
					close = minf(close, at.distance_to(_plane(all[j])))
		whole += int(raid.clock > 0.0 and on_screen >= 8 and on_screen == gone.slice(3).count(false))
		most = maxi(most, on_screen)
		for i in raid._volley.size():
			if raid._volley[i] > 0.0:
				fired[i] = true
	say(called.get("alarm", INF) < -4.5 and looked < -20.0, "軍艦喊警報，座機轉頭看過去", "轉 %.0f 度" % -looked)
	say(coming > 45, "開火之前先看清楚：八架敵機一起在畫面裡飛過來", "%.1f 秒" % (coming / 30.0))
	say(wrong == 0, "鏡頭朝著海的時候看不到敵機，不會以為敵機從船團那邊來", "%d 幀" % wrong)
	say(spread > 12.0, "護航的渡鴉在交火之前就散開了，不是被打才散（主人 2026-12-31：「應該是會提前散開開始準備空中搏鬥」）", "離原本的隊形最少 %.0f 公尺" % spread)
	say(whirl < 150.0 and shaky == 0, "飛機翻滾的快慢和真的一樣，不會抖來抖去（同一天：「他們被襲擊的時候突然開始抖動很奇怪」）", "最快每秒 %.0f 度，一秒內來回滾 %d 次" % [whirl, shaky])
	say(raid.flak.guns.size() >= 2 and raid.flak.fired > 40, "岸上的防空砲對噴火開火（主人 2026-12-31：「可以讓範圍內的敵人對空武器可以去攻擊戰鬥機」）", "%d 座，打了 %d 發" % [raid.flak.guns.size(), raid.flak.fired])
	say(same < 0.15 and turned < 0.35, "　用的是戰場上那一份開火程式（主人 2026-12-31：「那個攻擊特效是遊戲內真實的嗎」）", "砲彈速度和戰場上最多差 %.0f%%，砲塔和射向最多差 %.0f 度" % [same * 100.0, rad_to_deg(turned)])
	say(own > LandingFlak.OURS - 6.0, "　旁邊有自己的飛機就不打", "瞄準的時候自己人最近 %.0f 公尺，停手 %d 次" % [own, raid.flak.held])
	say(aimed.size() >= 3, "　進了射程的噴火都會被打，不是只打一架（主人 2027-01-01：「到範圍就該被攻擊」）", "打過 %d 架，第五架以外中了 %d 發、掉了 %d 架（第 %s 秒）" % [aimed.size(), raid.grazed, raid.crashed.size(), "、".join(raid.spits.filter(func(p: LandingRaid.Flyer) -> bool: return p != loser and not p.up_there()).map(func(p: LandingRaid.Flyer) -> String: return "%.1f" % p.struck))])
	var others: Array = raid.spits.filter(func(p: LandingRaid.Flyer) -> bool: return p != loser and not p.up_there())
	say(raid.crashed.all(func(q: Array) -> bool: return q[1] > 24.0) and others.all(func(p: LandingRaid.Flyer) -> bool: return p.wounds.lost.all(func(k: String) -> bool: return float(p.wounds.health[k]) <= 0.0)), "　被打下來的都是部位打壞了才掉，沒有砸在船上", "%s" % "、".join(raid.crashed.map(func(q: Array) -> String: return "離船 %.0f 公尺" % q[1])))
	say(raid.flak.marksmen.size() >= 2 and raid.pierced >= 3 and sink[4] < loser.struck and absf(loser.struck - LandingRaid.HIT_BY_FLAK) < 0.6, "岬角上的防空砲打下一架噴火（主人 2026-12-31：「可以讓一架噴火被打下來」）", "%d 座，先中 %d 發、第 %.1f 秒開始，第 %.1f 秒起火" % [raid.flak.marksmen.size(), raid.pierced, sink[4], loser.struck])
	say(sink[0] >= sink[1] * 0.95 and sink[1] > 60 and sink[2] < 3.0, "　從中彈到落海都在畫面裡，沿著弧線掉", "%d／%d 幀，一幀之內速度最多變 %.1f 公尺／秒" % [sink[0], sink[1], sink[2]])
	say(raid.ours >= 0.0 and sink[5] > 40.0 and MapGeo.shore(raid.sunk.x) - raid.sunk.z > 20.0 and Gfx.height(raid.sunk.x, raid.sunk.z) < 0.0 and sink[6] == 0, "　掉在沙灘前面的海裡，離船夠遠，比岸砲第一發早落下", "離岸線 %.0f 公尺、離最近的船 %.0f 公尺" % [MapGeo.shore(raid.sunk.x) - raid.sunk.z, sink[5]])
	say(raid.holed > 6 and hurt < raid.bombers[1].struck and doom > dying * 0.95, "第二架禿鷲：看得到噴火打中它，才起火往下掉（主人 2026-12-31：「我不知道為什麼會突然墜機」）", "中 %d 發，第 %.1f 秒開始中彈、第 %.1f 秒起火，%d／%d 幀在畫面裡" % [raid.holed, hurt, raid.bombers[1].struck, doom, dying])
	say(veer < 3.0, "　沿著弧線掉，不會停在半空或突然往下", "一幀之內速度最多變 %.1f 公尺／秒" % veer)
	say(gap < 1.2, "　帶頭的禿鷲掉進海裡，岸砲馬上接著開火，沒有空檔（主人 2026-12-31：「不用好像要等事件一樣」）", "隔 %.2f 秒" % gap)
	say(over > 15.0 and over < 45.0, "噴火編隊從座機頭上飛過去攔截", "最低在頭上 %.0f 公尺" % over)
	say(called.get("tally", INF) < opened and opened > LandingRaid.CHARGE.x - 0.1 and opened < 0.0, "長機喊「目視敵機」之後才對頭開火", "喊在第 %.1f 秒、開火第 %.1f 秒" % [called.get("tally", INF), opened])
	say(whole > 0, "散開之後，還在飛的戰鬥機全部在同一個畫面裡纏鬥", "最多 %d 架，%.1f 秒" % [most, whole / 30.0])
	say(wander < 300.0 and pops == 0, "戰鬥機一直在沙灘上空打，沒有憑空出現、消失", "離中心最遠 %.0f 公尺，畫面裡跳了 %d 次" % [wander, pops])
	say(range(LandingRaid.DUELS.size()).all(func(i: int) -> bool: return fired.has(i) or not raid.spits[LandingRaid.DUELS[i][0]].up_there()) and raid.flashes > 60, "每一組都有開火（噴火已經被打下來的那一組除外），噴火開火看得到火光", "%d 組，噴火閃了 %d 次" % [fired.size(), raid.flashes])
	var off := [raid.bombers[1].at.origin, grave].map(func(p: Vector3) -> float: return MapGeo.shore(p.x) - p.z)      # 被打掉的兩架離岸線多遠：都要掉在海裡
	say(raid.lost >= 0.0 and raid.bombers[1].at.origin.y < 1.0 and off.min() > 20.0 and clear > 40.0, "第二架禿鷲攔截時被打下來，掉在沙灘前面的海裡", "離岸線 %.0f 公尺、離最近的船 %.0f 公尺" % [off[0], clear])
	say(_plane(raid.bombers[2]).z - land.craft.position.z > 400.0, "第三架往內陸逃走了", "")
	say(raid.splashed == 2 and blast > 6.0 and blast < 20.0, "帶頭的禿鷲俯衝投彈：兩枚炸彈落在登陸艇旁邊", "離船 %.0f 公尺" % blast)
	say(slow > 25.0 and fast < 95.0 and skid < 9.0, "飛機順著機頭的方向飛，快慢合理", "每秒 %.0f～%.0f 公尺，機頭最多偏 %.1f 度" % [slow, fast, skid])
	say(low > 12.0 and boats > 9.0 and close > 14.0, "不會穿過地面、船、另一架飛機", "離地最低 %.0f、離船最近 %.0f、兩架最近 %.0f 公尺" % [low, boats, close])
	say(lit > LandingRaid.BURSTS[1].x and raid.hits > 3 and grave != Vector3.INF, "噴火先開火，打中了才掉下去", "第 %.1f 秒打中，中 %d 發" % [lit, raid.hits])
	var near := INF
	for r in land.fleet.runs:
		near = minf(near, Vector2(r.craft.position.x - grave.x, r.craft.position.z - grave.z).length())
	say(near > 35.0 and Gfx.height(grave.x, grave.z) < 0.5 and grave.z < MapGeo.shore(grave.x) - 30.0, "掉在船隊旁邊的海上，沒有砸到船，也沒有掉到岸上", "離最近的船 %.0f 公尺、離岸 %.0f 公尺" % [near, MapGeo.shore(grave.x) - grave.z])
	for q: Array in [["第二架禿鷲", raid.bombers[1]], ["帶頭的禿鷲", raid.bombers[0]], ["噴火", loser]]:
		var w: PlaneWounds = q[1].wounds
		say(w.doomed() and w.lost.all(func(k: String) -> bool: return float(w.health[k]) <= 0.0) and w.lost.size() <= 2, "%s是部位被打壞才掉下去的，不是排好的動作（主人 2027-01-01：「我是希望像是真的遊戲中兩個模組打起來的樣子」）" % q[0], "中 %d 發，壞了 %s" % [w.taken, "、".join(w.lost)])
		for k in ["wingL", "wingR"]:
			if k in w.lost:
				say(not is_instance_valid(q[1].parts[k]) or not (q[1].node as Node).is_ancestor_of(q[1].parts[k]), "　斷掉的機翼離開機身", "")
	say(seen > frames * 0.9 and kill_seen, "俯衝的那架一直到掉進海裡都在畫面裡", "%d／%d 幀" % [seen, frames])
	say(safe and bt.hud.kills == kills, "座機、船都沒事，不算戰果", "")
	land.skip()
	await seconds(0.2)
	say(not is_instance_valid(raid), "過場結束整組拿掉", "")

## 從第一個鏡頭到座機開機：遠遠的天上就看得到飛機過來（主人 2026-12-31：「一開始艦炮的時候就可以讓戰鬥機在遠景開始過來了不然看起來就像他們突然出現」）。
## 看著海的戰艦近景裡是五架噴火，看灘頭落彈的時候懸崖上空是八架敵機
func _approach(raid: LandingRaid, foes: Array) -> void:
	var land: Landing = bt.landing
	var cam: Camera3D = bt.view.camera
	var had := {}                      # 每個鏡頭：[五架噴火都在畫面裡幾幀, 八架敵機都在畫面裡幾幀, 總共幾幀]
	var size := [INF, 0.0]             # 畫出來的翼展佔畫面寬度的百分之幾，最小、最大
	var close := INF                   # 畫在離鏡頭多近：不可以跑到縮小的戰艦前面
	var jump := 0.0                    # 一幀在天上最多移動多少（佔畫面寬度的百分之幾）
	var was := {}
	var point := -INF                  # 其他四架最多超前長機幾公尺（負的＝都在後面）
	var inland := INF                  # 往岸上飛的速度最慢多少：負的就是往外海飛，看起來像從敵人那邊來
	var early := 0                     # 瞭望還沒喊警報，就畫得出敵機的有幾幀
	var track := {}                    # 看戰艦的每個鏡頭：噴火長機最先、最後在天上的哪個方向、畫多大（佔畫面寬度的百分之幾）
	while land.scene != "inbound":
		await process_frame
		var got: Array = had.get_or_add(land.scene, [0, 0, 0])
		got[2] += 1
		early += int(not land.radio.said.has("alarm") and (raid.bombers[0].node.visible or (raid._far.raven as MultiMesh).visible_instance_count != 0 or (raid._far.bomber as MultiMesh).visible_instance_count != 0))
		for p: LandingRaid.Flyer in raid.spits:
			if p != raid.spits[0]:
				point = maxf(point, (p.at.origin - raid.spits[0].at.origin).dot(raid.spits[0].vel.normalized()))
			inland = minf(inland, p.vel.z)
		if not raid.visible:
			continue
		var span := tan(deg_to_rad(cam.fov) * 0.5) * 20.0 / 9.0 * 2.0
		got[0] += int(raid.spits.all(func(p: LandingRaid.Flyer) -> bool: return _in_view(p.shown.origin)))
		got[1] += int(raid.sighted() and foes.any(func(p: LandingRaid.Flyer) -> bool: return _in_view(p.shown.origin)))
		for p: LandingRaid.Flyer in raid.spits:
			if not _in_view(p.shown.origin):
				was.erase(p)
				continue
			var far := p.shown.origin.distance_to(cam.global_position)
			var wide := 11.2 * p.shown.basis.x.length() / far / span * 100.0
			size = [minf(size[0], wide), maxf(size[1], wide)]
			close = minf(close, far)
			var way := (p.shown.origin - cam.global_position).normalized()
			if was.has(p):
				jump = maxf(jump, way.angle_to(was[p]) / span * 100.0)
			was[p] = way
			if p == raid.spits[0]:
				track.get_or_add(land.scene, [way, way, wide, wide, 0])
				track[land.scene][1] = way
				track[land.scene][3] = wide
				track[land.scene][4] += 1
	for q: String in ["bismarck", "rodney", "nevada"]:
		say(had.has(q) and had[q][0] > had[q][2] * 0.5 and had[q][1] == 0, "看 %s 的時候，後面的天上就有五架噴火遠遠飛過來" % q, "%.1f／%.1f 秒看得到" % [had[q][0] / 30.0, had[q][2] / 30.0])
	for q: String in track:
		var t: Array = track[q]
		var pace: float = rad_to_deg((t[0] as Vector3).angle_to(t[1])) / (t[4] / 30.0)
		say(t[4] < 15 or pace > 2.5 or t[3] > t[2] * 1.5, "　%s：看得出編隊在飛，不會卡在天上同一個地方" % q, "每秒移動 %.1f 度，大小 %.1f → %.1f%%" % [pace, t[2], t[3]])
	say(inland > 20.0, "噴火一路都從外海往岸上飛（主人 2027-01-01：「看起來像是從敵人那飛過來一樣」）", "往岸上每秒至少 %.0f 公尺" % inland)
	say(point < -5.0, "　長機在最前面，人字的尖端朝著飛的方向（同一天：「聯隊的隊形好像反過來了」）", "其他四架至少在後面 %.0f 公尺" % -point)
	say(early == 0 and had.values().all(func(g: Array) -> bool: return g[1] == 0), "敵機等瞭望喊了警報才出現", "提早 %d 幀" % early)
	say(size[0] > 0.6 and size[1] < 6.0 and close > 200.0, "　看得出是飛機、又還是遠景", "一架佔畫面寬度 %.1f～%.1f%%，畫在 %.0f 公尺外" % [size[0], size[1], close])
	say(jump < 0.5, "　慢慢飛近，不會跳", "一幀最多移動畫面寬度的 %.2f%%" % jump)

## 還沒看到的時候：八架同一個方向、保持隊形，禿鷲在中間、渡鴉在兩側和上面，還在很遠的內陸；噴火在外海
## （主人 2026-12-31：「敵人轟炸機的方向為什麼從友軍的方向來不是從沙灘的方向來」）
func _formation(raid: LandingRaid, boat: Vector3) -> void:
	var foes: Array = raid.bombers + raid.ravens
	var turn := 0.0
	for p: LandingRaid.Flyer in foes:
		turn = maxf(turn, rad_to_deg(p.vel.angle_to(raid.bombers[0].vel)))
	var above: float = raid.ravens.map(func(p: LandingRaid.Flyer) -> float: return p.at.origin.y).min() - raid.bombers.map(func(p: LandingRaid.Flyer) -> float: return p.at.origin.y).max()
	var far: float = foes.map(func(p: LandingRaid.Flyer) -> float: return _plane(p).distance_to(boat)).min()
	say(turn < 6.0 and above > 5.0 and far > 400.0, "敵機一開始是整齊的編隊，渡鴉在禿鷲上方護航", "方向差 %.1f 度、高 %.0f 公尺、離座機 %.0f 公尺" % [turn, above, far])
	say(foes.all(func(p: LandingRaid.Flyer) -> bool: return _plane(p).z > MapGeo.shore(boat.x) + 150.0) and raid.spits.all(func(p: LandingRaid.Flyer) -> bool: return _plane(p).z < boat.z - 150.0), "敵機從岸上（德軍那邊）來，噴火從海上（船團那邊）來", "")

## 這一架在哪裡：看它剛算好的位置。遠的是合起來畫的，沒有畫面的時候讀不回來；還很遠的時候畫在比較近的地方（LandingRaid.LOOM），節點的位置不準
func _plane(p: LandingRaid.Flyer) -> Vector3:
	return p.at.origin

## 噴火開一次火：火光貼著機砲的砲口、機槍的槍孔，曳光往前飛，彈殼從翼下掉
func _muzzles(raid: LandingRaid) -> void:
	var p := raid.spits[0]
	var hull: PackedVector3Array = Allies.fused("spitfire", ["wingL", "wingR"]).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var gap := 0.0                     # 每一根機砲的砲口離模型上的砲管多遠
	for m: Vector3 in LandingRaid.CANNON:
		var near := INF
		for v in hull:
			near = minf(near, v.distance_to(m))
		gap = maxf(gap, near)
	var stars := INF
	var rounds := 0
	var shells := 0
	var slowest := INF
	for i in 2:
		var from: int = bt.fx.particles._fresh.size()
		raid._fire(p, p.at.origin + p.at.basis.z * 100.0, 100.0, true)
		for d: Particles.Dot in bt.fx.particles._fresh.slice(from):
			if d.kind == 1:                              # 第一次畫出來已經走了一幀
				var at: Vector3 = d.pos + d.vel * raid._dt
				for m: Vector3 in LandingRaid.CANNON + LandingRaid.BROWNING:
					stars = minf(stars, at.distance_to(p.at * m))
			elif d.kind == 2 and d.gravity < 0.0:
				shells += 1
			elif d.kind == 2:
				rounds += 1
				slowest = minf(slowest, (d.vel - p.vel).dot(p.at.basis.z))
	say(gap < 0.12 and stars < 0.7 and rounds == 4 and slowest > 200.0 and shells == 4, "噴火開火：砲口有火光、打出曳光、翼下掉彈殼", "砲口離砲管 %.2f 公尺、火光離砲口 %.2f 公尺、曳光 %d 發、彈殼 %d 個" % [gap, stars, rounds, shells])

func _skip() -> void:
	var want := DevArgs.text("at_scene", "rodney")
	var land: Landing = bt.landing
	var t := 0.0
	while land.scene != want and t < 100.0:
		await process_frame
		t += 1.0 / 30.0
	await seconds(0.3)
	var early := land._ramp_down < 0.0
	var talking: bool = Sound.i._voice.playing
	land.skip()
	var me: Unit = bt.player
	var goal := MapGeo.shore(me.pos.x) - 1.0 + Landing.END
	var foot := 0.0
	for l in me._legs:
		foot = maxf(foot, Vector2(l.foot.x - me.pos.x, l.foot.z - me.pos.z).length())
	say(not land.active and absf(me.pos.z - goal) < 0.1 and foot < 2.6 and not me.riding(), "「%s」時跳過：直接站在沙灘上" % want, "腳離車體 %.1f 公尺" % foot)
	say(is_equal_approx(Sound.i.shelter, 1.0), "　聲音恢復成平常的聽法", "")
	say(bt.hud.radio == "" and not (early and Sound.i._voice.playing), "　無線電跟著停，不會到了沙灘上還在講", "跳過的時候%s" % ("正在講" if talking else "沒人在講"))
	say(land.craft.angle >= land.craft.ramp_floor() - 0.01 and bt.hud.cine == "" and is_equal_approx(bt.view.camera.near, 2.0), "　跳板已放下、介面恢復", "")
	var gone: int = range(bt.map.props.size()).filter(func(i: int) -> bool: return bt.map.props[i] != null and not bt.map.props[i].visible).size()
	say(gone == 0 and bt.combat.units.all(func(u: Unit) -> bool: return u.visible), "　過場時先不畫的東西都放回來", "還藏著 %d 件" % gone)
	await seconds(12.0)
	say(land.navy.targets.size() == 3 and land.navy.targets.all(func(u: Unit) -> bool: return not u.alive), "　三艘戰艦照樣各打掉一座工事", "")
	say(land._own != null and land._own.state in ["back", "turn"], "　船自己退灘", land._own.state if land._own else "不見了")
	say(land.fleet.runs.filter(func(r: CraftRun) -> bool: return r.burning).size() == 1, "　船隊有一艘中彈擱淺", "")
	_crews()
	_figure()

## 下方中央的座機受損圖：座機身上看得到的零件，圖上一件都不能少（過場把座機藏起來的時候建立過，抄到空的；主人 2026-12-31：「座機的狀態顯示直接不見了」）
func _figure() -> void:
	var view: DamageView = bt.hud._self_view
	var body: Array = bt.player.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.is_visible_in_tree() and m.mesh != null and not m.layers & Gfx.LAYER_IDENT)
	var drawn := view._clones.map(func(c: Array) -> Node: return c[0])
	var gone := body.filter(func(m: MeshInstance3D) -> bool: return not m in drawn)
	say(bt.hud._self_disp.visible and body.size() > 10 and gone.is_empty(), "座機受損圖有畫出整台座機", "座機 %d 件，圖上少 %d 件" % [body.size(), gone.size()])

func _navy() -> void:
	var land: Landing = bt.landing
	land.skip()
	var x := land._x
	for spot: Dictionary in bt.map.info.dz:      # 每個登陸點：面前左右最近的兩座砲廓一定有
		var at := float(spot.p[0])
		var three := NavalSupport.choose(bt.combat.units, at)
		var walls: Array = bt.combat.units.filter(func(u: Unit) -> bool: return u.alive and str(u.data.get("eid", "")) in NavalSupport.FORTS and absf(u.pos.x - at) < NavalSupport.REACH)
		var ahead := 0
		for side: float in [-1.0, 1.0]:
			var some: Array = walls.filter(func(u: Unit) -> bool: return signf(u.pos.x - at) == side)
			some.sort_custom(func(a: Unit, b: Unit) -> bool: return absf(a.pos.x - at) < absf(b.pos.x - at))
			ahead += int(not some.is_empty() and some[0] in three)
		say(ahead == 2 and three.size() == 3 and not null in three and three[0].pos.x < three[1].pos.x - 15.0 and three[1].pos.x < three[2].pos.x - 15.0, "%s：面前左右兩座砲廓都會被掃掉，三艘由右到左各一座" % spot.n, "、".join(three.map(func(u: Unit) -> String: return "%s %+d" % [u.data.eid, u.pos.x - at])))
		say(three.all(func(u: Unit) -> bool: return str(u.data.eid) != "m272"), "　瓦勒岬的海岸砲不會被挑到", "")
	await seconds(8.0)                 # 第二次齊射打完
	var booms := _played("naval_far")
	var total := 0
	var last := [-INF, -INF, -INF]     # 每艘船上一輪在第幾秒
	var gap := [INF, INF, INF]
	var count: Array = land.navy.rounds.duplicate()
	for f in 30 * 300:                 # 不必真的等五分鐘：只讓它自己的時鐘走
		land.navy._process(1.0 / 30.0)
		for n in 3:
			if land.navy.rounds[n] > count[n]:
				count[n] = land.navy.rounds[n]
				gap[n] = minf(gap[n], f / 30.0 - last[n])
				last[n] = f / 30.0
				total += 1
	for n in 3:
		say(gap[n] >= Warships.RELOAD[n] and count[n] >= 3, "背景的艦砲：%s 裝填好才打下一輪" % Warships.LINE[n][0], "五分鐘 %d 輪，最快隔 %.0f 秒（裝填至少 %.0f 秒）" % [count[n], gap[n], Warships.RELOAD[n]])
	await seconds(3.0)                 # 一輪裡後面幾聲是延後播的
	say(_played("naval_far") - booms >= total * 3, "　真的有聲音", "響了 %d 聲" % (_played("naval_far") - booms))
	var coast := NavalSupport.loudness(Vector3(x, 0, MapGeo.shore(x)))
	var deep := NavalSupport.loudness(Vector3(x, 0, MapGeo.shore(x) + 1500.0))
	say(coast > deep * 2.0 and deep > 0.15, "　離海越遠越小聲，但一直聽得到", "水邊 %.2f、最內陸 %.2f" % [coast, deep])

## 舊版（開進來 7.5 秒、一趟兩到四發都照機會落下）抽 4 萬趟，和現在（一趟四發，只有第四發照機會）比：座機那艘船中彈的機會要一樣
func _odds() -> void:
	const N := 40000
	for directed: bool in [true, false]:
		var old := 0
		var new := 0
		var near := INF                # 沒打中的，離船最近多少
		for n in N:
			var hit := false
			var t := 2.0
			while t < 7.5:
				var r := randf_range(2.0, 24.0) if directed else randf_range(7.0, 40.0)
				var a := randf() * TAU
				hit = hit or Vector2(cos(a) * r * 0.7, 6.0 + sin(a) * r + _old_z(t) - _old_z(t + 1.6)).length() < LandingFire.HIT
				t += randf_range(1.8, 3.2)
			old += int(hit)
			var o := LandingFire.last(directed)
			new += int(o.length() < LandingFire.HIT)
			if o.length() >= LandingFire.HIT:
				near = minf(near, absf(o.x))
		say(absf(old - new) < N * 0.02, "海岸砲打中座機那艘船的機會和舊版一樣（指揮所%s）" % ("還在" if directed else "被打掉"), "%.1f%% 對 %.1f%%" % [old * 100.0 / N, new * 100.0 / N])
		say(near > 4.5, "　沒打中的不會落在船身上", "離船中線至少 %.1f 公尺" % near)

func _old_z(t: float) -> float:
	return -100.0 * pow(1.0 - minf(1.0, t / 7.5), 1.7)

## 船員：好的船上舵手一名、機槍手兩名（2D 人物），燒掉的那艘不留人
func _crews() -> void:
	var right: bool = bt.landing.fleet.runs.all(func(r: CraftRun) -> bool: return r.craft.crew.size() == (0 if r.burning else LandingCraft.CREW.size()))
	var left: Array = bt.landing.fleet.runs.filter(func(r: CraftRun) -> bool: return r.burning and not r.craft.find_children("*", "People", true, false).filter(func(p: Node) -> bool: return p.get_parent() == r.craft).is_empty())
	say(right and left.is_empty(), "　每艘船有舵手和兩名機槍手，燒掉的那艘不留人", "%d 艘" % bt.landing.fleet.runs.size())
