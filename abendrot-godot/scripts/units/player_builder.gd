class_name PlayerBuilder
extends RefCounted
## 依配備組出座機。每個選項各有一份「只改那一項」的座機場景（assets/units/pm_*.scn），
## 這裡拿它和預設座機比對：多出來的零件接上去，少掉的拆掉，部位與武器資料也跟著換。
## 這樣不必把上千種配備組合都存成檔案。

const DEFAULT := {"armR": "can", "amR": "std", "armL": "gat", "amL": "std", "back": "msl", "eng": "std", "ad": "none"}
const SKIP_KEYS := ["parts", "slots", "legs", "root", "body", "tur", "arm", "legsG", "pal", "obj", "flag", "name", "player", "bodyH", "pel", "matH", "barrel"]

static func _scene(file: String) -> Unit:
	return load("res://assets/units/%s.scn" % file).instantiate()

## 節點的「長相」：上層的長相＋自己的模型與位置。兩份場景裡長相相同的節點視為同一個零件
static func _signature(n: Node, root: Node, cache: Dictionary) -> String:
	if n == root:
		return "/"
	if cache.has(n):
		return cache[n]
	var s := _signature(n.get_parent(), root, cache) + "|" + n.get_class()
	if n is Node3D:
		var t: Transform3D = n.transform
		s += "@%s,%s" % [t.origin.snapped(Vector3.ONE * 0.001), t.basis.get_euler().snapped(Vector3.ONE * 0.001)]
	if n is MeshInstance3D and n.mesh:
		s += "#" + (n.mesh.resource_path if n.mesh.resource_path != "" and not n.mesh.resource_path.contains("::") else "inline%d" % n.mesh.get_faces().size())
		s += "~" + str(n.get_meta("part", ""))
	cache[n] = s
	return s

static func _index(root: Node) -> Dictionary:
	var cache := {}
	var out := {}
	for n in root.find_children("*", "", true, false):
		out[_signature(n, root, cache)] = n
	return out

## 把資料裡的節點路徑換成節點本身（之後再換回新的路徑）
static func _to_nodes(v: Variant, root: Node) -> Variant:
	if v is NodePath:
		var n := root.get_node_or_null(v)
		return n if n else v
	if v is Dictionary:
		var o := {}
		for k in v:
			o[k] = _to_nodes(v[k], root)
		return o
	if v is Array:
		return v.map(func(x): return _to_nodes(x, root))
	return v

static func _has_node(v: Variant) -> bool:
	if v is Node or v is NodePath:
		return true
	if v is Dictionary:
		for k in v:
			if _has_node(v[k]):
				return true
	if v is Array:
		for x in v:
			if _has_node(x):
				return true
	return false

static func _to_paths(v: Variant, root: Node, twin: Dictionary) -> Variant:
	if v is Node:
		var n: Node = twin.get(v, v)                 # 這個節點在預設座機裡的對應
		return root.get_path_to(n) if root.is_ancestor_of(n) else NodePath("")
	if v is Dictionary:
		var o := {}
		for k in v:
			o[k] = _to_paths(v[k], root, twin)
		return o
	if v is Array:
		return v.map(func(x): return _to_paths(x, root, twin))
	return v

## 套用一個選項：variant_file 是「只改這一項」的座機
static func _apply(unit: Unit, pristine: Unit, variant_file: String, dim: String) -> void:
	var v := _scene(variant_file)
	var in_base := _index(pristine)
	var in_var := _index(v)
	var vdata: Dictionary = _to_nodes(v.data, v)
	# 拆掉：預設有、這個選項沒有的零件（只拆最上層，底下的跟著走）
	for sig: String in in_base:
		var n: Node = in_base[sig]
		if not in_var.has(sig) and (n.get_parent() == pristine or in_var.has(_signature(n.get_parent(), pristine, {}))):
			var mine := unit.get_node_or_null(pristine.get_path_to(n))
			if mine:
				mine.get_parent().remove_child(mine)
				mine.free()
	# 接上：這個選項多出來的零件，接到預設座機裡長相相同的上層
	var twin := {}                                   # 選項場景的節點 → 預設座機的節點
	for sig: String in in_var:
		if in_base.has(sig):
			var mine := unit.get_node_or_null(pristine.get_path_to(in_base[sig]))
			if mine:
				twin[in_var[sig]] = mine
	twin[v] = unit
	for sig: String in in_var:
		var n: Node = in_var[sig]
		if in_base.has(sig) or not twin.has(n.get_parent()) or twin[n.get_parent()] == n.get_parent():
			continue                               # 已經在預設座機裡，或它的上層剛整串接過去了
		var parent: Node = twin[n.get_parent()]
		n.get_parent().remove_child(n)
		n.owner = null
		for c in n.find_children("*", "", true, false):
			c.owner = null
		parent.add_child(n, true)
		twin[n] = n
		for c in n.find_children("*", "", true, false):
			twin[c] = c
	# 資料：部位、武器、其他欄位
	var parts: Dictionary = unit.data.parts
	var vparts: Dictionary = vdata.get("parts", {})
	for k in parts.keys():
		if not vparts.has(k) and (pristine.data.parts as Dictionary).has(k):
			parts.erase(k)
	for k in vparts:
		var mesh: Variant = (vparts[k] as Dictionary).get("mesh")
		if not (pristine.data.parts as Dictionary).has(k) or (mesh is Node and twin.get(mesh) == mesh):
			parts[k] = _to_paths(vparts[k], unit, twin)
	if dim == "R" or dim == "L":
		var i := 0 if dim == "R" else 1
		(unit.data.slots as Array)[i] = _to_paths((vdata.slots as Array)[i], unit, twin)
	else:
		var base: Dictionary = pristine.data
		for k in unit.data.keys():                   # 預設有、這個選項沒有的欄位（例如換掉飛彈架後的飛彈砲口）
			if not SKIP_KEYS.has(k) and base.has(k) and not vdata.has(k):
				unit.data.erase(k)
		for k in vdata:
			# 只帶進這個選項自己的欄位：預設沒有的，或是不含節點、數值和預設不同的。
			# 預設就有的節點欄位不動：別的選項可能已經把它換掉或拿掉了（例如先換了背部，再套加掛裝甲）
			if SKIP_KEYS.has(k):
				continue
			if not base.has(k) or (not _has_node(vdata[k]) and var_to_str(vdata[k]) != var_to_str(base[k])):
				unit.data[k] = _to_paths(vdata[k], unit, twin)
	v.free()

## loadout 的欄位見 battle/loadout.gd
static func build(loadout: Dictionary) -> Unit:
	var unit := _scene("player")
	var pristine := _scene("player")
	var m := DEFAULT.duplicate()
	m.merge(loadout, true)
	var t025_kind := str(m.armR) if Arsenal.T025.has(str(m.armR)) else ""
	if t025_kind != "":
		if m.amR != "std":
			_apply(unit, pristine, "pm_R_can_%s" % m.amR, "R")
		_mount_t025(unit, t025_kind)
	elif m.armR != "can" or m.amR != "std":
		_apply(unit, pristine, "pm_R_%s_%s" % [m.armR, m.amR], "R")
	if m.armL != "gat" or m.amL != "std":
		_apply(unit, pristine, "pm_L_%s_%s" % [m.armL, m.amL], "L")
	if m.eng != "std":
		_apply(unit, pristine, "pm_eng_%s" % m.eng, "eng")
	elif m.back != "msl":
		_apply(unit, pristine, "pm_back_%s" % m.back, "back")
	if m.ad != "none":
		_apply(unit, pristine, "pm_ad_%s" % m.ad, "ad")
	pristine.free()
	if m.has("paint"):
		unit.data.pal = Paints.pal(str(m.paint))
	if m.get("arm", "") == "add":                    # 重裝甲：側面與正面的裝甲板看得出來比較厚（照舊版 1.6 倍，往外加厚）
		for k: String in ["plL", "plR", "plF"]:
			var plate := unit.get_node_or_null(unit.data.parts[k].mesh) as Node3D if (unit.data.parts as Dictionary).has(k) else null
			if plate:
				plate.scale = Vector3(1.0, 1.0, 1.6) if k == "plF" else Vector3(1.6, 1.0, 1.0)
	return unit

## 掛一件 T-025 的模型。材質、編號畫面、命中外形由 unit.gd 進場時統一處理，這裡不先上一次（會重複畫）
static func _t025_mesh(parent: Node3D, res_name: String, part: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = res_name
	mi.mesh = load("res://assets/meshes/t025/%s.res" % res_name) as ArrayMesh
	if part != "":
		mi.set_meta("part", part)
	parent.add_child(mi)
	return mi

## 右臂換成 T-025 的主砲：原本的砲身與砲管拆掉（留著看不到也會擋子彈），肩軸和重型／輕型臂的肩座留著，車尾加主彈藥艙與過渡橋
static func _mount_t025(unit: Unit, kind: String) -> void:
	var arm := unit.get_node(unit.data.arm) as Node3D
	var tur := unit.get_node(unit.data.tur) as Node3D
	var cannon: Dictionary = unit.data.parts.cannon
	var keep: Array = []
	for path: NodePath in cannon.meshes:
		var old := unit.get_node(path) as MeshInstance3D
		if old.mesh.resource_path.get_file().begins_with("p_sh"):
			keep.append(path)
		else:
			old.get_parent().remove_child(old)
			old.free()
	# 彈藥艙釘在車體上，打到算車體，不算右臂
	var mag := Node3D.new()
	mag.name = "T025MainMag"
	tur.add_child(mag)
	var sealed: bool = T025Loader.SEALED.has(kind)      # 砲彈全部包在裝甲裡的新做法（T-048）
	_t025_mesh(mag, "p_bay" if sealed else "p_mainmag", "hull")
	var bridge := _t025_mesh(mag, "p_bay_bridge" if sealed else "p_feed_bridge", "hull")
	bridge.name = "p_feed_bridge"
	bridge.position.x = T025Loader.bridge_travel(kind).x
	var gun := Node3D.new()
	gun.name = "T025Gun"
	gun.set_meta("t025_kind", kind)
	arm.add_child(gun)
	arm.move_child(gun, 0)                 # 砲身要是右臂的第一塊模型：瞄準點、部位中心都看第一塊
	var pfx := kind.substr(1)              # 17p／85z／75p
	var solid: Array = ["p_c" + pfx, "p_b" + pfx, "p_%s_blk" % pfx]
	var loose: Array = ["p_%s_cas" % pfx]
	if sealed:
		solid += ["p_%s_gate" % pfx, "p_%s_door" % pfx]
		for i in int(Arsenal.T025[kind].clip):
			solid.append("p_%s_r%d" % [pfx, i + 1])
	else:
		solid += [{"85z": "p_85z_hst", "75p": "p_75p_arm"}[pfx], "p_%s_tray" % pfx, "p_%s_ram" % pfx]
		loose.append("p_%s_rnd" % pfx)
	for rn: String in solid:
		_t025_mesh(gun, rn, "cannon")
	for rn: String in loose:      # 砲彈、彈殼只有裝填時看得到，不算部位
		_t025_mesh(gun, rn, "").visible = false
	cannon.mesh = unit.get_path_to(gun.get_node("p_c" + pfx))
	cannon.meshes = [cannon.mesh, unit.get_path_to(gun.get_node("p_b" + pfx))] + keep
	# 武器槽：還是主砲（can），多一個 t025 標記，砲口移到新砲管的前端
	var sl: Dictionary = (unit.data.slots as Array)[0]
	sl.w = "can"
	sl.t025 = kind
	sl.l = false
	sl.barrel = NodePath("")
	var muz := Marker3D.new()
	muz.name = "T025Muzzle"
	muz.position = Vector3(-1.42, 0.04, float(Arsenal.T025[kind].muzzle))
	gun.add_child(muz)
	sl.muz = unit.get_path_to(muz)
