extends SceneTree
# 座機的配件裝上去，外觀真的會變：
#   一、looks.json 每一筆的欄位、代號都是整備畫面有的選項，用到的模型都在，掛的部位找得到；
#   二、--all：整備畫面每一個選項（標準件與「不裝」除外）都要和預設座機長得不一樣，沒做外觀的列出來。
# 用法：godot --headless --path abendrot-godot -s tests/player-looks.gd -- [--all]

func _init() -> void:
	_run.call_deferred()

func _shape(mod: Dictionary) -> Array:
	var u := PlayerBuilder.build(mod)
	var out := []
	for mi: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		out.append("%s %s %s" % [mi.mesh.resource_path.get_file(), mi.position.snapped(Vector3.ONE * 0.001), mi.scale.snapped(Vector3.ONE * 0.01)])
	out.sort()
	u.free()
	return out

func _run() -> void:
	var bad := 0
	var options := []
	for g: Array in Loadout.GROUPS:
		for o: Array in g[2]:
			options.append([g[0], o[0], o[1]])
	for s: Dictionary in Fittings.data().slots:
		for o: Dictionary in s.o:
			options.append([s.k, o.id, o.n])
	for k: Dictionary in Fittings.data().kits:
		options.append(["kit", k.id, k.n])
	var names := options.map(func(o): return "%s/%s" % [o[0], o[1]])
	for key: String in PlayerBuilder.looks():
		if key == "_":
			continue
		var e: Dictionary = PlayerBuilder.looks()[key]
		if not names.has(key):
			bad += 1
			print("失敗 %s 不是整備畫面的選項" % key)
		for f: String in (e.get("swap", {}) as Dictionary).values() + e.get("add", []).map(func(a): return a.mesh) + e.get("add", []).map(func(a): return a.get("meshR", a.mesh)):
			if not ResourceLoader.exists(PlayerBuilder.MODELS % f):
				bad += 1
				print("失敗 %s 的模型 %s 不存在" % [key, f])
	var plain := _shape(Loadout.DEFAULT)
	var same := []
	for o: Array in options:
		if str(Loadout.DEFAULT.get(o[0], "none")) == o[1]:
			continue
		var mod: Dictionary = Loadout.DEFAULT.duplicate()
		mod[o[0]] = o[1]
		var changed := _shape(mod) != plain
		if not changed:
			same.append("%s/%s %s" % o)
		if PlayerBuilder.looks().has("%s/%s" % [o[0], o[1]]) and not changed:
			bad += 1
			print("失敗 %s/%s 寫了外觀，裝上去卻沒有變化" % [o[0], o[1]])
	print("%d 個選項，裝上去外觀不變的 %d 個：%s" % [options.size(), same.size(), "、".join(same)])
	if OS.get_cmdline_user_args().has("--all"):
		bad += same.size()
	print("結束，失敗 %d" % bad)
	quit(1 if bad else 0)
