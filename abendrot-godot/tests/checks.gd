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
	_progress()
	_builder()
	_catalog()
	_terrain()
	_mission()
	print("全部通過" if _fail == 0 else "有 %d 項失敗" % _fail)
	quit(1 if _fail else 0)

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
	for w in ["can", "c88", "gat", "rkt"]:
		for a in ["std", "heavy", "lite"]:
			cases.append({"armR": w, "amR": a})
			cases.append({"armL": w, "amL": a})
	for b in ["msl", "how", "rep", "amm", "none"]:
		cases.append({"back": b})
	for e in ["turbo", "heavy"]:
		cases.append({"eng": e, "back": "none"})
	for a in ["front", "side", "both"]:
		cases.append({"ad": a})
	cases.append({"armR": "c88", "amR": "heavy", "armL": "rkt", "back": "how", "ad": "both"})
	cases.append({"armR": "gat", "armL": "can", "eng": "heavy", "back": "none", "ad": "side"})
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
		if str((u.data.slots as Array)[0].w) != ("can" if m.armR == "c88" else m.armR) or str((u.data.slots as Array)[1].w) != ("can" if m.armL == "c88" else m.armL):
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
	ok("單位清單 68 種都載得進來、有車體與模型", list.size() == 68 and bad.is_empty(), "、".join(bad))

func _terrain() -> void:
	var t: TerrainData = load("res://assets/maps/l1n/terrain.res")
	ok("地形格點 401×593、底圖 500×750", t.nx == 401 and t.nz == 593 and t.ground.get_width() == 500 and t.ground.get_height() == 750)
	ok("外海是深水、地表種類是海（3）", t.deep(0.0, -720.0) and t.surface(0.0, -720.0) == 3)
	ok("登陸點不是深水、高度在海平面附近", not t.deep(-150.0, -663.0) and absf(t.height(-150.0, -663.0)) < 1.0, str(t.height(-150.0, -663.0)))
	ok("崖頂比灘頭高 20 公尺以上", t.height(-150.0, -300.0) - t.height(-150.0, -600.0) > 20.0, str(t.height(-150.0, -300.0)))
	var steep := 0
	var z := -560.0
	while z < -300.0:
		if t.steep(-60.0, z):
			steep += 1
		z += 2.0
	ok("灘頭到崖頂之間有爬不上去的陡坡（卵石堤與崖坡）", steep > 10, str(steep))
	ok("地圖外查詢不會出錯", t.surface(9999.0, 0.0) == -1 and not t.deep(9999.0, 0.0) and t.slow(9999.0, 0.0) == 0.0)

func _mission() -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/l1n/map.json"))
	var m := Mission.new()
	m.setup((info.ms as Array)[0])
	ok("等級一戰區有 7 項作戰目標、3 個登陸點、69 個小隊", m.objectives.size() == 7 and (info.dz as Array).size() == 3 and (info.patrols as Array).size() == 69)
	ok("第一項目標是灘頭砲廓群、第二項只算海岸砲廓", m.objectives[0].squad == "灘頭砲廓群" and m.objectives[1].eid == "m272")
