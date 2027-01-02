extends RefCounted
## 座機「真正的改裝」兩台粗模的組裝（T-049）。模型由 abendrot-game/rig_draft.py 產生、tools/import_t025.gd --dir= 轉檔；樣品放在專案外面，不進遊戲。
## a＝甲「自由改裝」：窄骨架加模組，57 公釐彈匣砲（mag＝6、12、30）。b＝乙「整套特化」：整台為 21 公分砲設計。fire＝架砲（只有乙）：放下駐鋤、尾撐，蹲低，砲管抬起。

static func build(which: String, fire: bool, dir: String, mag := 6) -> Unit:
	var u := PlayerBuilder.build({"back": "none"})
	u.ready.connect(func() -> void: u.slide = null)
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
	_by(u, "p_hull").mesh = load("%s/rg%s_%s.res" % [dir, which, "core" if which == "a" else "hull"])
	var gun := _by(u, "p_cannon")
	gun.mesh = load("%s/rg%s_gun.res" % [dir, which])
	_by(u, "p_barrel").mesh = load("%s/rg%s_brl.res" % [dir, which])
	var gone := ["p_plL", "p_plR"]
	if which == "a":
		for m: String in ["rga_eng", "rga_back", "rga_rack"]:
			add.call(tur, m)
		add.call(gun, "rga_m%d" % mag, Vector3(-1.42, 0.25, -0.10))
		var spare: Array = {6: [-0.74, -0.98, -1.22], 12: [-0.80, -1.16], 30: [-1.00]}[mag]
		for x: float in spare:
			add.call(tur, "rga_m%d" % mag, Vector3(x, 0.42, -1.70))
	else:
		gone += ["p_gat", "p_rot", "p_plF", "p_shaft"]
		arm.position = Vector3(0, 1.12, 0.25)
		for x: float in [-0.62, 0.62]:
			var hinge := Vector3(x, 0.20, -2.72)
			var tail := add.call(tur, "rgb_tail", hinge) as Node3D
			tail.rotation = Vector3(0.40 if fire else 2.86, (-0.22 if x > 0 else 0.22) if fire else 0.0, 0)
			var inner := add.call(tail, "rgb_tin", Vector3(0, -1.20 if fire else -0.06, 0)) as Node3D
			var pad := add.call(inner, "rgb_pad", Vector3(0, -1.61, -0.24)) as Node3D
			pad.rotation.x = -0.15 if fire else -3.05
			for s: float in [-1.0, 1.0]:
				_ram(add, tur, 75, Vector3(x + s * 0.19, 0.44 if fire else 0.06, -2.44), hinge + tail.basis * Vector3(s * 0.19, -0.72, 0))
		for side in 2:
			var leg: Dictionary = u.data.legs[side]
			for k: String in ["up", "lo", "ft"]:
				_first(u.get_node(leg[k])).mesh = load("%s/rgb_%s.res" % [dir, k])
			var spd := add.call(u.get_node(leg.ft), "rgb_spd", Vector3(0, 0.34, -0.44)) as Node3D
			spd.rotation.x = 0.0 if fire else 1.75
			if fire:
				leg.home = Vector3(leg.home.x * 1.28, leg.home.y, leg.home.z + (0.55 if side == 0 else -0.35))
		if fire:
			u.data.bodyH = float(u.data.bodyH) - 0.42
			u.pitch = 0.42
	for m: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if gone.has(_res(m)):
			m.visible = false
			m.mesh = null
	return u

static func _ram(add: Callable, to: Node, r: int, p: Vector3, q: Vector3) -> void:
	var b := Basis.looking_at(p - q, Vector3.UP if absf((q - p).normalized().y) < 0.98 else Vector3.BACK)
	(add.call(to, "rg_cyl%d" % r, p) as Node3D).basis = b
	(add.call(to, "rg_rod%d" % r, q) as Node3D).basis = b

static func _res(m: MeshInstance3D) -> String:
	return m.mesh.resource_path.get_file().get_basename() if m.mesh else ""

static func _first(n: Node) -> MeshInstance3D:
	return n as MeshInstance3D if n is MeshInstance3D else n.find_children("*", "MeshInstance3D", true, false)[0]

static func _by(u: Unit, res: String) -> MeshInstance3D:
	for m: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if _res(m) == res:
			return m
	return null
