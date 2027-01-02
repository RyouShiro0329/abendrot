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

## 乙：敵人掘墓者的底盤、四條腿、裝甲板、引擎原封不動，砲塔整個拆掉，換上我方的 21 公分砲座和塗裝
static func _quad(dir: String) -> Unit:
	var u: Unit = load("res://assets/units/totengraeber_ausf_a.scn").instantiate()
	u.data.flag = 0
	u.data.pal = Paints.all()[0].pal
	for part: String in ["opt"]:                       # 紅眼是敵方的記號
		u.data.parts.erase(part)
	for eyes: Node in u.find_children("parts_opt_mesh", "", true, false):
		eyes.free()
	u.data.erase("eyes")
	var hull := _by(u, "e_hull")
	hull.mesh = _yellow(hull.mesh)
	u.ready.connect(func() -> void: u._plant.call_deferred())
	_by(u, "tur").mesh = load("%s/rgq_tur.res" % dir)
	var gun := _by(u, "gun")
	gun.mesh = load("%s/rgb_gun.res" % dir)
	(u.get_node(u.data.tur) as Node3D).position.y += 0.34                # 墊高，讓開底盤車頂的工具箱和引擎蓋
	(u.get_node(u.data.arm) as Node3D).position = Vector3(0, 0.82, 0.20)
	var brl := MeshInstance3D.new()
	brl.name = "rgb_brl"
	brl.mesh = load("%s/rgb_brl.res" % dir)
	brl.set_meta("part", "gun")
	gun.add_child(brl)
	return u

## 駕駛席的紅色觀察縫改成我方的黃光（色鍵 9 紅 → 11 黃，只改發光件）
static func _yellow(mesh: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for i in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(i)
		var c: PackedByteArray = a[Mesh.ARRAY_CUSTOM0].to_byte_array()          # 每個頂點四個數（0～1），半精度或單精度
		var half: bool = c.size() == a[Mesh.ARRAY_VERTEX].size() * 8
		var wide := 2 if half else 4
		var at: Callable = func(k: int) -> int: return roundi((c.decode_half(k) if half else c.decode_float(k)) * 255.0)
		for k in range(0, c.size(), wide * 4):
			if at.call(k) == 9 and at.call(k + wide * 2) % 16 == 3:
				if half:
					c.encode_half(k, 11.0 / 255.0)
				else:
					c.encode_float(k, 11.0 / 255.0)
		a[Mesh.ARRAY_CUSTOM0] = c.to_float32_array()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (mesh as ArrayMesh).surface_get_format(i))
	return out

static func _res(m: MeshInstance3D) -> String:
	return m.mesh.resource_path.get_file().get_basename() if m.mesh else ""

static func _first(n: Node) -> MeshInstance3D:
	return n as MeshInstance3D if n is MeshInstance3D else n.find_children("*", "MeshInstance3D", true, false)[0]

static func _by(u: Unit, res: String) -> MeshInstance3D:
	for m: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if _res(m) == res:
			return m
	return null
