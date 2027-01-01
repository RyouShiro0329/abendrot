class_name PlayerBuilder
extends RefCounted
## 依配備組出座機。每個選項各有一份「只改那一項」的座機場景（assets/units/pm_*.scn），
## 這裡拿它和預設座機比對：多出來的零件接上去，少掉的拆掉，部位與武器資料也跟著換。
## 這樣不必把上千種配備組合都存成檔案。

const DEFAULT := {"armR": "can", "amR": "std", "armL": "gat", "amL": "std", "back": "msl", "eng": "std", "ad": "none"}
const SKIP_KEYS := ["parts", "slots", "legs", "root", "body", "tur", "arm", "legsG", "pal", "obj", "flag", "name", "player", "bodyH", "pel", "matH", "barrel"]

## 每個配件裝上去長什麼樣子：assets/data/looks.json，寫法見 dress()
const LOOKS := "res://assets/data/looks.json"
const MODELS := "res://assets/models/%s.res"

static var _looks := {}

static func looks() -> Dictionary:
	if _looks.is_empty():
		_looks = JSON.parse_string(FileAccess.get_file_as_string(LOOKS))
	return _looks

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
	if m.armR != "can" or m.amR != "std":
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
	var dressed := dress(unit, m)
	if m.get("arm", "") == "add" and not dressed.has("arm"):      # 重裝甲還沒有自己的模型時：側面與正面的裝甲板加厚 1.6 倍
		for k: String in ["plL", "plR", "plF"]:
			var plate := unit.get_node_or_null(unit.data.parts[k].mesh) as Node3D if (unit.data.parts as Dictionary).has(k) else null
			if plate:
				plate.scale = Vector3(1.0, 1.0, 1.6) if k == "plF" else Vector3(1.6, 1.0, 1.0)
	return unit

## 照配備把配件的外觀裝上去，回傳有改到外觀的欄位。換哪一個選項，就只看 looks.json 裡「欄位/代號」那一筆（例如 "muz/brake"、"leg/hyd"、"kit/de"）：
##   "swap": {"p_up": "pf_leg_hyd_up"}   把原本的模型整個換掉（位置、部位、命中外形都跟著新模型）
##   "add": [{"on": "cannon.1", "mesh": "pf_muz_brake", "at": [x,y,z], "rot": [x,y,z 弧度], "if": ["can"]}]   另外裝上去的零件
## on＝掛在哪個部位的第幾個模型上（hull＝車體、hull.1＝下半身、legL.0＝左小腿、legL.1＝左大腿、legL.2＝左腳…），座標就是那個模型自己的座標，會跟著一起動、跟著部位一起被打掉。
##   "arm.1" 代表兩隻手臂都裝（R＝部位 cannon、L＝部位 gat）：座標寫左手的，右手的 x 自動反過來（照右手建的砲裝到左手時整隻是鏡像的，機砲裝到右手也一樣，這時再反一次）。
##   模型直接照那支武器自己的座標畫的話，"at" 不必寫，左右手都對得上；"if" 是這隻手臂拿什麼武器才裝；"meshR" 可以另外指定右手的模型。
## 裝上去的零件記著自己是哪個欄位的（meta "look"），戰鬥中被打掉時用 undress() 拿掉。英系套件被打掉、還沒回基地修好時（Supply.kit_on）不裝。
## 只有外觀：命中外形、血量、砲口位置都不變。"muz": 公尺 可以把砲口（火光的起點）往前移，"arm" 的零件才用得到。
static func dress(unit: Unit, m: Dictionary) -> Dictionary:
	var done := {}
	for slot: String in m:
		var look: Dictionary = looks().get("%s/%s" % [slot, m[slot]], {})
		if look.is_empty() or (slot == "kit" and m[slot] == "uk" and not Supply.kit_on):
			continue
		done[slot] = true
		var swap: Dictionary = look.get("swap", {})
		if not swap.is_empty():
			for mi: MeshInstance3D in unit.find_children("*", "MeshInstance3D", true, false):
				var key := mi.mesh.resource_path.get_file().get_basename() if mi.mesh else ""
				if swap.has(key):
					mi.mesh = load(MODELS % swap[key])
					mi.remove_meta("hit_shape")
		for e: Dictionary in look.get("add", []):
			var on := str(e.on).split(".")
			var index := int(on[1]) if on.size() > 1 else 0
			if on[0] != "arm":
				_hang(unit, on[0], index, e, 1.0, str(e.mesh), slot)
				continue
			for i in 2:
				var s: Dictionary = unit.data.slots[i]
				var weapon := str(m["armR" if i == 0 else "armL"])
				if e.has("if") and not (e["if"] as Array).has(weapon):
					continue
				_hang(unit, str(s.key), index, e, -1.0 if i == 0 else 1.0, str(e.get("meshR", e.mesh)) if i == 0 else str(e.mesh), slot)
				var muz := unit.get_node_or_null(s.get("muz", ^"")) as Node3D
				if muz and e.has("muz"):
					muz.position.z += float(e.muz)
	return done

static func _hang(unit: Unit, part: String, index: int, e: Dictionary, side: float, mesh: String, slot: String) -> void:
	var d: Dictionary = (unit.data.parts as Dictionary).get(part, {})
	var all: Array = [d.mesh] if d.has("mesh") else []
	all.append_array(d.get("meshes", []).filter(func(x): return not all.has(x)))
	var host := unit.get_node_or_null(all[index]) as MeshInstance3D if index < all.size() else null
	if host == null:                                 # 這一組配備沒有這個部位（例如沒掛背包）
		return
	if _mirrored(host, unit):
		side = -side
	var mi := MeshInstance3D.new()
	mi.name = "look_" + mesh
	mi.mesh = load(MODELS % mesh)
	var at: Array = e.get("at", [0, 0, 0])
	var rot: Array = e.get("rot", [0, 0, 0])
	mi.position = Vector3(float(at[0]) * side, at[1], at[2])
	mi.rotation = Vector3(rot[0], float(rot[1]) * side, float(rot[2]) * side)
	mi.set_meta("part", host.get_meta("part", part))
	mi.set_meta("look", slot)                       # 只有外觀，不擋子彈（units/unit.gd）
	host.add_child(mi, true)

## 這個模型是不是被上層鏡像過來的（75 砲裝在左手、機砲裝在右手）
static func _mirrored(n: Node3D, unit: Node) -> bool:
	var b := Basis.IDENTITY
	while n and n != unit:
		b = n.transform.basis * b
		n = n.get_parent() as Node3D
	return b.determinant() < 0.0

## 戰鬥中某個欄位的配件被打掉了（側裙鐵絲網、英系套件）：把它的外觀從座機上拿掉
## fx 有給的話，每一件變成碎片飛出去（debris.gd 會收走）；沒給就直接消失。回傳拿掉幾件
static func undress(unit: Unit, slot: String, fx: Fx = null) -> int:
	var out := unit.find_children("look_*", "MeshInstance3D", true, false).filter(func(mi: Node) -> bool: return str(mi.get_meta("look", "")) == slot)
	for mi: MeshInstance3D in out:
		for p: Part in unit.parts.values():
			p.meshes.erase(mi)
		mi.remove_meta("look")
		if fx and mi.is_inside_tree():
			var away := mi.global_transform * mi.mesh.get_aabb().get_center() - unit.global_position
			away.y = 0.0
			fx.debris.throw(mi, unit.vel * 0.5 + away.normalized() * randf_range(2.0, 4.0) + Vector3.UP * randf_range(2.0, 4.0))
		else:
			mi.get_parent().remove_child(mi)
			mi.queue_free()
	return out.size()
