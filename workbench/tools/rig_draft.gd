extends RefCounted
## 座機「真正的改裝」兩台粗模的組裝（T-049）。模型由 abendrot-game/rig_draft.py 產生、tools/import_t025.gd --dir= 轉檔；樣品放在專案外面，不進遊戲。
## k 的第一個字：a＝甲「自由改裝」，窄骨架加模組，57 公釐彈匣砲（a6、a12 彈匣，a30 背部的彈藥背包供彈）。
## b＝乙「整套特化」，整台為 21 公分砲設計，四足（bq）。

static func build(k: String, dir: String) -> Unit:
	if k == "bq":
		return _quad(dir)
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
	_by(u, "p_hull").mesh = load("%s/rga_core.res" % dir)
	var gun := _by(u, "p_cannon")
	gun.mesh = load("%s/rga_gun.res" % dir)
	_by(u, "p_barrel").mesh = load("%s/rga_brl.res" % dir)
	var gone := ["p_plL", "p_plR"]
	add.call(tur, "rga_eng")
	if k == "a30":
		add.call(tur, "rga_box")
	else:
		add.call(tur, "rga_back")
		add.call(tur, "rga_rack")
		add.call(gun, "rga_m%d" % int(k), Vector3(-1.42, 0.25, -0.10))
		for x: float in {6: [-0.74, -0.98, -1.22], 12: [-0.80, -1.16]}[int(k)]:
			add.call(tur, "rga_m%d" % int(k), Vector3(x, 0.42, -1.70))
	for m: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if gone.has(_res(m)):
			m.visible = false
			m.mesh = null
	return u

## 乙：敵人掘墓者的底盤、四條腿、裝甲板、砲塔照用，只換砲、塗裝和擋到砲塔轉動的東西（車頂零件、引擎）
static func _quad(dir: String) -> Unit:
	var u: Unit = load("res://assets/units/totengraeber_ausf_a.scn").instantiate()
	u.data.flag = 0
	u.data.pal = Paints.all()[0].pal
	u.data.parts.erase("opt")                          # 紅眼是敵方的記號
	u.data.erase("eyes")
	for eyes: Node in u.find_children("parts_opt_mesh", "", true, false):
		eyes.free()
	u.ready.connect(func() -> void: u._plant.call_deferred())
	_by(u, "e_hull").mesh = load("%s/rgq_hull.res" % dir)
	_by(u, "e_eng").mesh = load("%s/rgq_eng.res" % dir)
	var gun := _by(u, "gun")
	gun.mesh = load("%s/rgb_gun.res" % dir)
	var tur := u.get_node(u.data.tur) as Node3D
	tur.position.y += 0.13
	for a: Array in [[tur, "rgq_top", "tur"], [gun, "rgb_brl", "gun"]]:
		var mi := MeshInstance3D.new()
		mi.name = a[1]
		mi.mesh = load("%s/%s.res" % [dir, a[1]])
		mi.set_meta("part", a[2])
		(a[0] as Node).add_child(mi)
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
