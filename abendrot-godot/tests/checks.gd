# 規則與資料檢查（不開畫面）：配備重量與承載、天賦規則、座機各配備的組裝、單位清單、地形查詢、作戰目標。
# 用法：godot --headless --path abendrot-godot -s tests/checks.gd      全部通過時最後一行是「全部通過」，結束碼 0
extends SceneTree

var _fail := 0

func ok(name: String, cond: bool, extra := "") -> void:
	print(("通過 " if cond else "失敗 ") + name + ("：" + extra if extra != "" else ""))
	if not cond:
		_fail += 1

func _init() -> void:
	_loadout()
	_ballistics()
	_boot()
	_title()
	_progress()
	_builder()
	_catalog()
	_terrain()
	_mission()
	_supply()
	_no_duds()
	_morse()
	_meshes()
	print("全部通過" if _fail == 0 else "有 %d 項失敗" % _fail)
	quit(1 if _fail else 0)

## 彈道：照 shots.gd 的算法一步一步飛，看彈著在哪裡
func _fly(from: Vector3, dir: Vector3, speed: float, dist: float) -> Vector3:
	var p := from
	var d := dir
	var dt := 1.0 / 30.0
	while Vector2(p.x - from.x, p.z - from.z).length() < dist:
		var step := minf(speed * dt, dist - Vector2(p.x - from.x, p.z - from.z).length() + 0.001)
		p += d * step
		var v := d * speed + Vector3(0, -Arsenal.GRAVITY * step / speed, 0)
		speed = v.length()
		d = v / speed
	return p

func _ballistics() -> void:
	var from := Vector3(0, 3, 0)
	var worst := 0.0
	for k: String in Arsenal.SHELLS:
		var v := float(Arsenal.SHELLS[k].v)
		for d: float in [30.0, 60.0, 90.0]:
			var to := Vector3(0, 2.0, d)
			worst = maxf(worst, absf(_fly(from, Arsenal.launch(from, to, v), v, d).y - to.y))
	ok("彈道：火控解算的彈著離瞄準點不到 0.25 公尺（三種彈、30／60／90 公尺）", worst < 0.25, "%.2f" % worst)
	var ap := float(Arsenal.SHELLS.ap.v)
	var apds := float(Arsenal.SHELLS.apds.v)
	var level := Vector3(0, 0, 1)
	var at_zero := _fly(from, Arsenal.zeroed(level, ap), ap, Arsenal.ZERO).y - from.y
	ok("彈道：歸零直瞄在 50 公尺回到視線上", absf(at_zero) < 0.15, "%.2f" % at_zero)
	var low := from.y - _fly(from, Arsenal.zeroed(level, ap), ap, 100.0).y
	ok("彈道：歸零直瞄打 100 公尺會偏低，量和刻度一致", low > 0.8 and absf(low - Arsenal.holdover(100.0, ap)) < 0.25, "偏低 %.2f　刻度 %.2f" % [low, Arsenal.holdover(100.0, ap)])
	ok("彈道：初速快的脫殼穿甲彈掉得比穿甲彈少", Arsenal.holdover(100.0, apds) < Arsenal.holdover(100.0, ap) * 0.6, "%.2f 對 %.2f" % [Arsenal.holdover(100.0, apds), Arsenal.holdover(100.0, ap)])

## 遊戲內更新：開機時「要不要用更新包」的判斷（scripts/boot/boot.gd）。在暫存資料夾裡擺出各種情況
func _boot() -> void:
	var B: GDScript = load("res://scripts/boot/boot.gd")
	var S: int = B.SHELL
	var n := 0
	var fresh := func() -> String:
		n += 1
		var d := OS.get_cache_dir().path_join("abendrot-boot-test-%d-%d" % [OS.get_process_id(), n])
		DirAccess.make_dir_recursive_absolute(d)
		for f in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d.path_join(f))
		return d
	var put := func(d: String, bytes: int, meta: String) -> void:
		var f := FileAccess.open(d.path_join("game.pck"), FileAccess.WRITE)
		f.store_buffer(PackedByteArray([0]).duplicate() if bytes == 0 else _zeros(bytes))
		f.close()
		if meta != "":
			var m := FileAccess.open(d.path_join("meta.json"), FileAccess.WRITE)
			m.store_string(meta)
			m.close()
	var meta := func(code: int, size: int, shell: int) -> String:
		return JSON.stringify({"code": code, "size": size, "shell": shell, "sha256": "x"})
	var has := func(d: String, f: String) -> bool:
		return FileAccess.file_exists(d.path_join(f))
	var d: String = fresh.call()
	ok("更新：沒有更新包就用內建的", B.resolve(d, 130).path == "")
	d = fresh.call(); put.call(d, 1000, meta.call(131, 1000, S))
	var r: Dictionary = B.resolve(d, 130)
	ok("更新：完整、比較新的更新包會被採用，並留下「還沒確認開機成功」的記號", str(r.path).ends_with("game.pck") and FileAccess.get_file_as_string(d.path_join("boot_pending")).strip_edges() == "1", str(r))
	DirAccess.remove_absolute(d.path_join("boot_pending"))      # 遊戲開到標題畫面會刪掉記號
	ok("更新：上次開機成功，這次照樣採用", B.resolve(d, 130).path != "" and B.failed_boots(d) == 1)
	ok("更新：上次沒開到標題畫面，再給一次機會", B.resolve(d, 130).path != "" and B.failed_boots(d) == 2)
	r = B.resolve(d, 130)
	ok("更新：連續兩次沒開到標題畫面就丟掉，改用內建的", r.path == "" and not has.call(d, "game.pck") and not has.call(d, "meta.json") and not has.call(d, "boot_pending"), str(r.note))
	ok("更新：丟掉之後再開一次是乾淨的", B.resolve(d, 130).path == "" and not has.call(d, "boot_pending"))
	d = fresh.call(); put.call(d, 900, meta.call(131, 1000, S))
	r = B.resolve(d, 130)
	ok("更新：下載沒完成（大小不對）不採用並刪掉", r.path == "" and not has.call(d, "game.pck"), str(r.note))
	d = fresh.call(); put.call(d, 1000, "")
	r = B.resolve(d, 130)
	ok("更新：沒有說明檔不採用並刪掉", r.path == "" and not has.call(d, "game.pck"), str(r.note))
	d = fresh.call(); put.call(d, 1000, meta.call(131, 1000, S + 1))
	r = B.resolve(d, 130)
	ok("更新：給另一代 App 本體的資料包不採用", r.path == "" and not has.call(d, "game.pck"), str(r.note))
	d = fresh.call(); put.call(d, 1000, meta.call(131, 1000, S))
	r = B.resolve(d, 131)
	ok("更新：後來裝了一樣新或更新的 APK，舊的更新包不能蓋回去", r.path == "" and not has.call(d, "game.pck"), str(r.note))
	d = fresh.call(); put.call(d, 1000, "這不是 JSON")
	ok("更新：說明檔壞掉不採用", B.resolve(d, 130).path == "" and not has.call(d, "game.pck"))
	ok("更新：主場景是開機程式（先掛更新包再進遊戲）", str(ProjectSettings.get_setting("application/run/main_scene")) == "res://scenes/boot.tscn")

func _zeros(n: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(n)
	return b

## 標題畫面：手描的資料（assets/title/scene.json）
func _title() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/title/scene.json"))
	var low := 0.0
	var inside := true
	for p: Array in d.mask:
		low = maxf(low, float(p[1]))
		if float(p[0]) < 600.0 or float(p[0]) > 1774.0 or float(p[1]) < 0.0 or float(p[1]) > 887.0:
			inside = false
	ok("標題畫面：掩體外面的遮罩是手描的細輪廓（超過 100 個點、都在封面範圍內）", (d.mask as Array).size() > 100 and inside, str((d.mask as Array).size()))
	ok("標題畫面：遮罩的下緣貼到沙包頂緣（最低處超過 590），雨才不會斷在半空", low > 590.0 and low < 610.0, str(low))
	ok("標題畫面：遮罩切得出三角形（引擎畫得出來）", Geometry2D.triangulate_polygon(PackedVector2Array((d.mask as Array).map(func(p: Array) -> Vector2: return Vector2(float(p[0]), float(p[1]))))).size() >= 300)
	var tips_ok := true
	for q: Array in d.drips:
		if float(q[1]) > 300.0 or float(q[2]) < 15.0:
			tips_ok = false
	ok("標題畫面：水珠從偽裝網的尖端滴下來（位置都在上半部）", (d.drips as Array).size() >= 15 and tips_ok, str((d.drips as Array).size()))

func _loadout() -> void:
	var l := Loadout.new()
	var w := l.weights()
	ok("預設配備總重 40.15 噸（和舊版測試相同）", absf(float(w.total) - 40.15) < 0.01, str(w.total))
	ok("預設配備承載 46 噸、不超重", is_equal_approx(float(w.cap), 46.0) and not w.blocked)
	ok("預設車體耐久倍率 1.4、速度約 99%", is_equal_approx(float(l.derive().hull), 1.4) and absf(float(l.derive().speed) - 0.99) < 0.02, str(l.derive().speed))
	l.mod.armR = "c88"
	ok("88 長砲管裝在標準臂：扛不動，不能出擊", l.weights().no_arm and l.weights().blocked)
	l.mod.amR = "heavy"
	ok("88 長砲管裝在重型臂：可以出擊、不吃力", not l.weights().no_arm and not l.weights().arms.R.heavy)
	l.mod = Loadout.DEFAULT.duplicate()
	l.mod.armL = "can"
	ok("75 短砲管裝在輕型臂以外的標準臂：正常", not l.weights().arms.L.heavy)
	l.mod.amL = "lite"
	ok("75 短砲管裝在輕型臂：吃力但能出擊", l.weights().arms.L.heavy and not l.weights().no_arm)
	l.mod = Loadout.DEFAULT.duplicate()
	l.mod.eng = "heavy"
	l.fix()
	ok("大型引擎佔掉背部", l.mod.back == "none")
	l.mod = Loadout.DEFAULT.duplicate()
	l.mod.arm = "add"; l.mod.ad = "both"; l.mod.armR = "c88"; l.mod.amR = "heavy"; l.mod.leg = "servo"
	ok("重裝甲＋加掛裝甲＋88 長砲配高速腿：超重", l.weights().over, "%.1f／%.1f" % [l.weights().total, l.weights().cap])
	l.mod = Loadout.DEFAULT.duplicate()
	ok("88 長砲管照比例換算成 20 發", int(l.ammo_for("can", true).ap) == 20 and int(l.ammo_for("can", false).ap) == 60)

func _progress() -> void:
	Progress.load_all()
	var keep_xp := Progress.xp
	var keep_t := Progress.talents.duplicate()
	Progress.xp = 0
	Progress.talents = []
	ok("二等兵天賦上限 6 點", Progress.cap() == 6 and Progress.rank_name() == "二等兵")
	Progress.xp = 500
	ok("經驗 500 是中士、上限 18 點", Progress.rank_name() == "中士" and Progress.cap() == 18)
	Progress.xp = 3000
	ok("經驗 3000 是上尉、上限 32 點", Progress.rank_name() == "上尉" and Progress.cap() == 32)
	var n := 0
	for b in Progress.tree():
		n += (b.nodes as Array).size()
	ok("天賦四條路線共 36 個節點", Progress.tree().size() == 4 and n == 36, str(n))
	ok("沒有前置的節點可以點、有前置的不行", Progress.can_buy("f1") and not Progress.can_buy("f2"))
	Progress.talents = ["f1", "f2", "fA"]
	ok("二選一：點了脫殼穿甲彈教範就不能點高爆彈教範", not Progress.can_buy("fB"))
	ok("天賦解鎖配備選項", Progress.unlocked("shell", "apds") and not Progress.unlocked("shell", "he") and not Progress.unlocked("gat", "fast"))
	Progress.xp = 0
	Progress.talents = ["f1", "f2", "f3", "a1"]
	ok("點數用完就不能再點（二等兵 6 點，已用 4 點，2 點的還行、再多不行）", Progress.can_buy("f4") and Progress.spent() == 4)
	Progress.talents = ["f1", "f2", "f3", "a1", "f4"]
	ok("已用 6 點後不能再點", not Progress.can_buy("s1"))
	Progress.xp = keep_xp
	Progress.talents = keep_t

func _builder() -> void:
	var count := 0
	var bad := []
	var cases := []
	for w in ["can", "c88", "c17p", "c85z", "c75p", "gat", "rkt", "sct", "flm", "pil"]:
		for a in ["std", "heavy", "lite"]:
			cases.append({"armR": w, "amR": a})
			if not Arsenal.T025.has(w):          # 各國主砲只做右手的
				cases.append({"armL": w, "amL": a})
	for b in ["msl", "how", "mrl", "rep", "amm", "none"]:
		cases.append({"back": b})
	for e in ["turbo", "heavy"]:
		cases.append({"eng": e, "back": "none"})
	for a in ["front", "side", "both"]:
		cases.append({"ad": a})
	cases.append({"armR": "c88", "amR": "heavy", "armL": "rkt", "back": "how", "ad": "both"})
	cases.append({"armR": "gat", "armL": "can", "eng": "heavy", "back": "none", "ad": "side"})
	cases.append({"armR": "pil", "amR": "heavy", "armL": "sct", "amL": "lite", "back": "mrl", "ad": "both"})
	for c: Dictionary in cases:
		var u := PlayerBuilder.build(c)
		count += 1
		var broken := false
		for k in u.data.parts:
			var mp: Variant = (u.data.parts[k] as Dictionary).get("mesh")
			if not (mp is NodePath) or u.get_node_or_null(mp) == null:
				broken = true
		for s: Dictionary in u.data.slots:
			if not (s.get("muz") is NodePath) or u.get_node_or_null(s.muz) == null:
				broken = true
		var m: Dictionary = PlayerBuilder.DEFAULT.duplicate()
		m.merge(c, true)
		if str((u.data.slots as Array)[0].w) != ("can" if m.armR == "c88" or Arsenal.T025.has(m.armR) else m.armR) or str((u.data.slots as Array)[1].w) != ("can" if m.armL == "c88" else m.armL):
			broken = true
		if (m.back == "msl" and m.eng == "std") != (u.data.get("muzP") is Dictionary):
			broken = true
		if broken:
			bad.append(str(c))
		u.free()
	ok("座機 %d 種配備都組得出來，部位與砲口的連結都在" % count, bad.is_empty(), "、".join(bad))

func _catalog() -> void:
	var list := UnitCatalog.all()
	var bad := []
	for e: Dictionary in list:
		var u := UnitCatalog.make(int(e.id))
		if not (u.data.get("parts", {}) as Dictionary).has("hull") or u.find_children("*", "MeshInstance3D", true, false).is_empty():
			bad.append(str(e.file))
		u.free()
	ok("單位清單 70 種都載得進來、有車體與模型", list.size() == 70 and bad.is_empty(), "、".join(bad))

func _terrain() -> void:
	var t: TerrainData = load("res://assets/maps/brv/terrain.res")
	ok("地形格點 961×1294、底圖 700×950", t.nx == 961 and t.nz == 1294 and t.ground.get_width() == 700 and t.ground.get_height() == 950)
	ok("外海是深水、地表種類是海（3）", t.deep(0.0, -920.0) and t.surface(0.0, -920.0) == 3)
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/brv/map.json"))
	for d: Dictionary in info.dz:
		ok("登陸點不是深水、高度在海平面附近：%s" % d.n, not t.deep(d.p[0], d.p[1]) and absf(t.height(d.p[0], d.p[1])) < 1.0, str(t.height(d.p[0], d.p[1])))
	ok("崖頂比灘頭高 14 公尺以上（規劃的崖高約 15 公尺）", t.height(-100.0, -600.0) - t.height(-100.0, -740.0) > 14.0, str(t.height(-100.0, -600.0) - t.height(-100.0, -740.0)))
	# 中段的混凝土海堤（tools/map/plan.py 的 SEAWALL）整段都要擋得住，只有中谷口的道路開口過得去；崖坡是緩坡，走得上去
	var open := []
	for x in range(-84, 55):
		var blocked := false
		for z in range(-745, -705):
			blocked = blocked or t.steep(x, z)
		if not blocked:
			open.append(x)
	ok("海堤整段爬不上去，只有中谷口一個道路開口", not open.is_empty() and open[-1] - open[0] == open.size() - 1 and open.size() <= 12 and absf((open[0] + open[-1]) * 0.5 + 30.0) < 6.0, str(open))
	ok("地圖外查詢不會出錯", t.surface(9999.0, 0.0) == -1 and not t.deep(9999.0, 0.0) and t.slow(9999.0, 0.0) == 0.0)
	# 草叢：新圖曾經整張沒有草（2026-12-25 發現）；而且只搬動一部分的做法，結果要和整片重排一樣
	var walked := Grass.new()
	walked.build(t)
	for k in 12:
		walked.follow(Vector3(-284.0 + k * 9.0, 0, -60.0 + k * 5.0))
	var fresh := Grass.new()
	fresh.build(t)
	fresh.follow(Vector3(-284.0 + 11 * 9.0, 0, -60.0 + 11 * 5.0))
	var shown := 0
	var off := 0
	for k in walked._mm.instance_count:
		var a := walked._mm.get_instance_transform(k)
		shown += int(a.basis.get_scale().x > 0.1)
		off += int(not a.is_equal_approx(fresh._mm.get_instance_transform(k)))
	ok("內陸看得到草叢（%d 叢裡長出 %d 叢）" % [walked._mm.instance_count, shown], shown > walked._mm.instance_count / 3)
	ok("邊走邊搬的草叢和整片重排的結果一樣", off == 0, str(off))
	walked.free()
	fresh.free()

func _mission() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/brv/map.json"))
	var m := Mission.new()
	m.setup((info.ms as Array)[0])
	ok("布雷瓦勒戰區有 7 項作戰目標、3 個登陸點、93 個小隊", m.objectives.size() == 7 and (info.dz as Array).size() == 3 and (info.patrols as Array).size() == 93)      # 2026-12-31 海岸砲台與觀測所外圍加四隊
	ok("第一項目標是灘頭砲廓群、第二項只算海岸砲廓", m.objectives[0].squad == "灘頭砲廓群" and m.objectives[1].eid == "m272")

## 補給券、細部改裝、國籍件、野戰套件、任務物資（數值照舊版 prog.js 與 game.js）
func _supply() -> void:
	var xp := Progress.xp
	var talents := Progress.talents.duplicate()
	var keep := Supply.snapshot().duplicate(true)
	Supply.restore({})
	Progress.talents = []
	Progress.xp = 0
	ok("細部改裝六個欄位、國籍件 9 個、套件 9 個", Fittings.data().slots.size() == 6 and Fittings.data().kits.size() == 9 and Fittings.slot("hyd").o.size() == 8)
	ok("沒有補給券時買不了砲口制退器", not Supply.buy("muz", "brake"))
	Supply.earned = 100
	ok("二等兵買不了一等兵才能買的砲口制退器", not Supply.buy("muz", "brake") and Supply.blocked("muz", "brake") == "一等兵可買")
	Progress.xp = 500
	ok("中士買砲口制退器：花 12 張，剩 88", Supply.buy("muz", "brake") and Supply.available() == 88)
	ok("免費的腿部護套不用買", Supply.blocked("skirt", "boots") == "")
	var l := Loadout.new()
	l.mod.muz = "brake"
	l.mod.skirt = "boots"
	l.mod.breech = "reserve"
	l.fix()
	ok("還沒買的備用主砲彈架會被退回不裝", l.mod.breech == "none" and l.mod.muz == "brake")
	ok("細部改裝算進總重：40.15 + 0.3 + 0.8", absf(float(l.weights().total) - 41.25) < 0.01, str(l.weights().total))
	ok("腿部護套：腿耐久倍率 1.25 × 1.2", absf(float(l.derive().leg_hp) - 1.5) < 0.001)
	ok("砲口制退器：被發現距離 ×1.1", absf(float(l.derive().loud) - 1.1) < 0.001)
	Supply.buy("breech", "reserve")
	l.mod.breech = "reserve"
	ok("備用主砲彈架：短砲 68 發、長砲 24 發", l.capacity("can") == 68 and l.capacity("c88") == 24)
	Supply.buy("breech", "ram")
	l.mod.breech = "ram"
	l.fix()
	ok("電動推彈器：短砲 56 發，配彈跟著減到 56", l.capacity("can") == 56 and int(l.mod.ap) == 56)
	ok("買國籍件 14 張、改二型 10 張", Supply.buy("fc", "field_de") and Supply.grade("field_de") and Supply.available() == 88 - 12 - 14 - 14 - 10)
	l.mod.fc = "field_de"
	ok("德系校準鏡座二型：主砲散布 ×0.90、轉向 ×0.96", absf(float(l.factors().sp) - 0.9) < 0.0001 and absf(float(l.factors().turn) - 0.96) < 0.0001)
	Supply.earned = 200
	ok("買捷系套件 44 張", Supply.buy_kit("cz") and Supply.kit_mark("cz") == 1)
	l.mod.kit = "cz"
	ok("捷系套件一型：承載 +3 噸、腿耐久 ×1.12", is_equal_approx(float(l.weights().cap), 49.0) and absf(float(l.factors().leg) - 1.12) < 0.0001)
	ok("套件升二型原價 20 張", Supply.upgrade_cost("cz") == 20)
	Supply.sorties["cz"] = 2
	ok("帶著撤離 2 場後升二型半價 10 張", Supply.upgrade_cost("cz") == 10 and Supply.upgrade_kit("cz") and Supply.kit_mark("cz") == 2)
	ok("升三型要三等士官長", not Supply.upgrade_kit("cz"))
	var before := Supply.available()
	ok("兌換搶修備件 10 張，放進庫存", Supply.exchange("repair") and Supply.available() == before - 10 and int(Supply.stock.repair) == 1)
	Supply.stock.selected = "repair"
	ok("出擊帶走一件，庫存變 0；帶回來變 1", Supply.issue() == "repair" and int(Supply.stock.repair) == 0)
	Supply.give_back("repair")
	ok("沒用掉的帶回庫存", int(Supply.stock.repair) == 1)
	Progress.talents = ["f1", "f2", "fA", "f3", "f5", "f6", "fX"]
	ok("彈藥架獵手機率封頂 24%", is_equal_approx(Progress.rack_chance(), 0.24))
	Progress.talents = ["s1", "s2"]
	ok("曳光指示的前置是二選一（只有火箭快速裝填也能點）", Progress.can_buy("s4"))
	Progress.talents = ["a1", "a3", "a5", "aY"]
	Progress.refund("a3")
	ok("退還戰場損管，靠它的野戰補給與損管長一起退", Progress.talents == ["a1"])
	Progress.talents = talents
	Progress.xp = xp
	Supply.restore(keep)
	Progress.save()                    # 檢查過程會存檔，最後把原本的內容存回去
	Supply.save()

## 花點數、花補給券的東西不可以沒有作用：每個天賦、每個細部改裝、套件的每一項數值，程式裡都要有地方真的用到
## （2026-12-26 查到曳光指示、光學觀測、德系「鎖定切換更快」買了完全沒有效果，瑞系「坡地較穩」反而變差）。
## 這裡只看有沒有用到；用了之後數值對不對，看上面幾段與 tests/upgrades.gd。
func _no_duds() -> void:
	var code := ""
	var todo := ["res://scripts"]
	while not todo.is_empty():
		var dir: String = todo.pop_back()
		for d in DirAccess.get_directories_at(dir):
			todo.append(dir + "/" + d)
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				code += FileAccess.get_file_as_string(dir + "/" + f)
	var dud: Array[String] = []
	var need: Array = Progress.UNLOCKS.values().map(func(g: Dictionary) -> Array: return g.values()).reduce(func(a: Array, b: Array) -> Array: return a + b, [])
	for b: Dictionary in Progress.tree():
		for n: Dictionary in b.nodes:
			if not code.contains("Progress.has(\"%s\")" % n.id) and not need.has(n.id):
				dud.append("天賦「%s」" % n.n)
	var used := {}
	for sl: Dictionary in Fittings.data().slots:
		for o: Dictionary in sl.o:
			for e: Array in (o.fx if o.fx != null else []):
				used[e[0]] = o.n
			if o.id != "none" and o.fx == null and not code.contains("mod.%s == \"%s\"" % [sl.k, o.id]) and not code.contains("mod.%s != \"%s\"" % [sl.k, o.id]) and not (sl.k == "breech" and code.contains("\"%s\": [" % o.id)) and o.id != "radio":      # 增程無線電只有連線用得到，說明裡寫明「單人沒有效果」
				dud.append("細部改裝「%s」" % o.n)
	for k: Dictionary in Fittings.data().kits:
		for m: Dictionary in k.mk:
			for stat: String in m:
				used[stat] = k.n
	for stat: String in used:
		if not Fittings.BASE.has(stat) or not (code.contains("k.%s)" % stat) or code.contains("kf.%s)" % stat) or code.contains("factors().%s)" % stat)):
			dud.append("「%s」的 %s" % [used[stat], stat])
	ok("每個天賦、細部改裝、套件都有作用", dud.is_empty(), "、".join(dud) if not dud.is_empty() else "36 個天賦、%d 種數值" % used.size())

## 敵方無線電：把算出來的波形當成錄音，量每一聲有多長，再查表翻回字母，要和發的內容一樣（節拍、間隔、編碼都對才翻得回來）
func _morse() -> void:
	var back := {}
	for c: String in Morse.CODE:
		back[Morse.CODE[c]] = c
	ok("摩斯電碼 36 個字各不相同", back.size() == 36, str(back.size()))
	var bad: Array[String] = []
	var texts := ["KR PZ F9", "R PAK J12", "QTH VB F9 46", "QRV 2PZ N19", "ABCDEFGHIJKLMNOPQRSTUVWXYZ 0123456789"]
	for text: String in texts:
		var raw := Morse.wave(text, 700.0)
		var s := range(raw.size() / 2).map(func(i: int) -> float: return raw.decode_s16(i * 2) / 32768.0)
		var unit := Morse.DOT * Morse.RATE
		var got := ""
		var sign := ""
		var on := 0                    # 這一聲響了多久
		var off := 0                   # 停了多久
		for v in s:
			if absf(v) > 0.05:
				if off > unit * 0.5 and on > 0:
					sign += "-" if on > unit * 2.0 else "."
					on = 0
					if off > unit * 2.0:
						got += str(back.get(sign, "?")) + (" " if off > unit * 5.0 else "")
						sign = ""
				on += off + 1 if off <= unit * 0.5 else 1
				off = 0
			else:
				off += 1
		sign += "-" if on > unit * 2.0 else "."
		got += str(back.get(sign, "?"))
		if got != text or absf(s.size() / float(Morse.RATE) - Morse.seconds(text)) > 0.01:
			bad.append("%s→%s" % [text, got])
	ok("把電報的波形聽寫回來，內容一樣", bad.is_empty(), "、".join(bad) if not bad.is_empty() else "、".join(texts.slice(0, 4).map(func(t: String) -> String: return "%s（%.1f 秒）" % [t, Morse.seconds(t)])))

## 模型的頂點資訊（色鍵、零件編號、材質種類、環境遮蔽）要存成四個小數。
## 存成四個位元組的話，相容性算繪器只讀得到第一個，板縫、鉚釘、鏽斑、石牆紋路、零件之間的內輪廓線全部畫不出來（2026-12-21 主人發現畫面變陽春，查到的原因）。
func _meshes() -> void:
	var want := Mesh.ARRAY_CUSTOM_RGBA_FLOAT
	var bad := []
	var kinds := {}
	var list := ["res://assets/models/p_hull.res"]
	var d := DirAccess.open("res://assets/models")
	for f in d.get_files():
		if f.ends_with(".res") and list.size() < 40:
			list.append("res://assets/models/" + f)
	for path: String in list:
		if not ResourceLoader.exists(path):
			continue
		var m: ArrayMesh = load(path)
		if (m.surface_get_format(0) >> Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) & Mesh.ARRAY_FORMAT_CUSTOM_MASK != want:
			bad.append(path)
		var info: PackedFloat32Array = m.surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]
		for i in range(2, info.size(), 4):
			kinds[roundi(info[i] * 255.0)] = true
	ok("單位模型的頂點資訊是小數格式", bad.is_empty(), str(bad.slice(0, 3)))
	ok("模型裡有多種材質種類（裝甲板、砲鋼、發光件…）", kinds.size() >= 4, str(kinds.keys()))
	var scenes := ["res://assets/maps/brv/props_boc.scn", "res://assets/maps/hq.scn"]
	var wrong := 0
	var total := 0
	for path: String in scenes:
		var s: Node = (load(path) as PackedScene).instantiate()
		for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			total += 1
			if (mi.mesh.surface_get_format(0) >> Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) & Mesh.ARRAY_FORMAT_CUSTOM_MASK != want:
				wrong += 1
		s.free()
	ok("場景物件與機庫的頂點資訊是小數格式", wrong == 0 and total > 100, "%d／%d 不對" % [wrong, total])
