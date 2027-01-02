extends RefCounted
## 座機「真正的改裝」兩台粗模的組裝（T-049）。模型由 abendrot-game/rig_draft.py 產生、tools/import_t025.gd --dir= 轉檔；樣品放在專案外面，不進遊戲。
## k 的第一個字：a＝甲「自由改裝」，窄骨架加模組，57 公釐彈匣砲（a6、a12 彈匣，a30 背部的彈藥背包供彈）。
## b＝乙「整套特化」，整台為 21 公分砲設計，四足（bq）。

static func build(k: String, dir: String) -> Unit:
	var which := k[0]
	var u := PlayerBuilder.build({"back": "none"})
	u.ready.connect(func() -> void:
		u.slide = null
		u._plant.call_deferred())                 # 腳先踩好再拍，不然要等它一步一步走到位
	var tur := u.get_node(u.data.tur) as Node3D
	var arm := u.get_node(u.data.arm) as Node3D
	var add := func(to: Node, res: String, at := Vector3.ZERO) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.name = res + str(to.get_child_count())
		mi.mesh = load("%s/%s.res" % [dir, res])
		mi.position = at
		mi.set_meta("part", "hull")
		to.add_child(mi)
		return mi
	_by(u, "p_hull").mesh = load("%s/rg%s_%s.res" % [dir, "a" if which == "a" else "q", "core" if which == "a" else "tur"])
	var gun := _by(u, "p_cannon")
	gun.mesh = load("%s/rg%s_gun.res" % [dir, which])
	_by(u, "p_barrel").mesh = load("%s/rg%s_brl.res" % [dir, which])
	var gone := ["p_plL", "p_plR"]
	if which == "a":
		add.call(tur, "rga_eng")
		if k == "a30":
			add.call(tur, "rga_box")
		else:
			add.call(tur, "rga_back")
			add.call(tur, "rga_rack")
			add.call(gun, "rga_m%d" % int(k), Vector3(-1.42, 0.25, -0.10))
			for x: float in {6: [-0.74, -0.98, -1.22], 12: [-0.80, -1.16]}[int(k)]:
				add.call(tur, "rga_m%d" % int(k), Vector3(x, 0.42, -1.70))
	else:
		gone += ["p_gat", "p_rot", "p_plF", "p_shaft"]
		arm.position = Vector3(0, 0.90, 0.20)
		_by(u, "p_pel").mesh = load("%s/rgq_hull.res" % dir)
		var all: Array = []
		for leg: Dictionary in u.data.legs:
			for m: String in ["up", "lo", "ft"]:
				_first(u.get_node(leg[m])).mesh = load("%s/rgb_%s.res" % [dir, m])
			var hind := leg.duplicate()
			for m: String in ["up", "lo", "ft"]:
				var twin := (u.get_node(leg[m]) as Node).duplicate()
				u.get_node(leg[m]).get_parent().add_child(twin)
				hind[m] = u.get_path_to(twin)
			var s := float(leg.side)
			for d: Array in [[leg, 1.0, leg.grp], [hind, -1.0, 1.0 - float(leg.grp)]]:          # 肩座往外 0.30、腳再往外 1.27，方向 (0.8, 0.6)
				d[0].merge({"hip": Vector3(s * 1.30, -0.05, d[1] * 1.60), "home": Vector3(s * 2.32, 0, d[1] * 2.36), "pole": Vector3(s * 0.8, 1.0, d[1] * 0.6), "grp": d[2]}, true)
				all.append(d[0])
		u.data.legs = all
		u.data.bodyH = 1.85
	for m: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if gone.has(_res(m)):
			m.visible = false
			m.mesh = null
	return u

static func _res(m: MeshInstance3D) -> String:
	return m.mesh.resource_path.get_file().get_basename() if m.mesh else ""

static func _first(n: Node) -> MeshInstance3D:
	return n as MeshInstance3D if n is MeshInstance3D else n.find_children("*", "MeshInstance3D", true, false)[0]

static func _by(u: Unit, res: String) -> MeshInstance3D:
	for m: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if _res(m) == res:
			return m
	return null
