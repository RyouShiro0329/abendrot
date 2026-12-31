class_name AllyRoster
extends RefCounted
## 戰地百科「友軍」這一類有哪些（主人 2026-12-31：「百科也要多一個友軍的分類」），以及怎麼把它們組成百科看得懂的單位（units/unit.gd）。
## 戰場上的友軍不是單位：戰車是 battle/allied_tank.gd、登陸艇是 world/landing_craft.gd、支援機是 battle/support.gd……各有各的寫法。
## 百科要的是同一種東西（部位、材質、會動的節點），所以在這裡拿同一批模型重新組一次。模型、部位的位置、武器的位置都讀戰場那一份，不另外抄。
## 新增友軍：LIST 加一筆、下面 make() 寫怎麼組、assets/data/book.json 寫文字、縮圖重拍（tools/bake_thumbs.py）。
## data 多兩樣東西：ally＝它在 LIST 裡的名字（有這個就是友軍）；arms＝開火示範用的武器清單（格式見 ui/book/book_arms.gd）。

## 百科照這個順序排
const LIST: Array[String] = ["bismarck", "rodney", "nevada", "belfast", "bayfield", "lst", "lcm", "sherman", "churchill", "spitfire", "ally_recon", "ally_bomber", "ally_transport", "balloon", "balloon_ground"]
const SHIPS: Array[String] = ["bismarck", "rodney", "nevada", "belfast", "bayfield", "lst"]
## 支援機：哪一種支援（battle/support.gd 的 KINDS）、主翼從離中線多遠算起、機尾從哪裡算起（模型座標，模型是 1/5，放大 5 倍）
const PLANES := {"ally_recon": ["recon", 0.3, -0.5], "ally_bomber": ["bomb", 0.6, -0.9], "ally_transport": ["drop", 1.0, -1.0]}
const PLANE_SIZE := 5.0
const SKY := 12.0                # 飛機離地幾公尺（插圖沒有地面，只是讓炸彈有地方掉）
const BOMB_SIZE := 2.0           # 炸彈模型是 1/2（abendrot-game/sup_bomber.py）
const PROPS := ["右外側螺旋槳", "右內側螺旋槳", "左內側螺旋槳", "左外側螺旋槳"]

static func has(file: String) -> bool:
	return LIST.has(file)

static func is_ally(u: Unit) -> bool:
	return u.data.has("ally")

static func make(file: String) -> Unit:
	var u: Unit
	if SHIPS.has(file):
		u = load("res://assets/units/%s.scn" % file).instantiate()
		u.data = u.data.duplicate()
	elif PLANES.has(file):
		u = _plane(file)
	elif file == "lcm":
		u = _boat()
	else:
		u = _kit(file)
	u.data.ally = file
	return u

## 空的骨架：root → body，和 tools/import_models.gd 產生的一樣
static func _frame(more := {}) -> AllyUnit:
	var u := AllyUnit.new()
	var top := Node3D.new()
	top.name = "root"
	u.add_child(top)
	var body := Node3D.new()
	body.name = "body"
	top.add_child(body)
	u.data = {"kind": "", "flag": 0, "bodyH": 0.0, "pal": ModelKit.AIR, "root": ^"root", "body": ^"root/body", "parts": {}, "legs": [], "arms": []}
	u.data.merge(more, true)
	return u

static func _put(on: Node3D, mesh: Mesh, key: String, at := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = key
	mi.mesh = mesh
	mi.position = at
	mi.set_meta("part", key)
	on.add_child(mi)
	return mi

static func _part(u: Unit, key: String, label: String) -> void:
	u.data.parts[key] = {"label": label, "max": 1.0, "ar": 0.0, "main": key == "hull"}

## 砲口：掛在 on 上的一個點，回傳它在單位裡的路徑
static func _muzzle(u: Unit, on: Node3D, at: Vector3) -> NodePath:
	var n := Node3D.new()
	n.position = at
	on.add_child(n)
	n.name = "muz%d" % n.get_index()
	return u.get_path_to(n)

## 戰車、噴火、氣球：world/allies.gd 的 KITS
static func _kit(file: String) -> Unit:
	var u := _frame()
	var body: Node3D = u.get_node(u.data.body)
	var nodes := {}
	for p: Array in Allies.KITS[file]:
		if file == "balloon" and p[0] == "ballast":      # 升空之後沙包就卸掉了
			continue
		var open: String = "_open" if p[0] == "hatch" else ""      # 車長探頭出來，艙門是開的
		nodes[p[0]] = _put(nodes.get(p[2], body), Allies.mesh(p[1] + open), p[0], p[3])
		_part(u, p[0], Allies.part_name(file, p[0]))
	if People.SEATS.has(file):
		var s: Dictionary = People.SEATS[file]
		u.crew.append([nodes[s.on], s.who, s.at, deg_to_rad(s.yaw)])
	if AlliedTank.DATA.has(file):
		var facts: Dictionary = AlliedTank.DATA[file]
		var gun: MeshInstance3D = nodes.gun
		u.data.merge({"sp": {"mv": "trk", "v": facts.speed}, "tur": u.get_path_to(nodes.tur), "arm": u.get_path_to(gun), "hp": facts.hp}, true)
		u.data.arms = [{"kind": "gun", "gap": facts.reload, "tier": Gunfire.MEDIUM, "muz": [_muzzle(u, gun, Vector3(0, 0, gun.mesh.get_aabb().end.z))]}]
		for m: Dictionary in AlliedMg.MOUNTS[file]:      # 機槍：位置、射速和戰場上同一份
			var g: Dictionary = AlliedMg.GUNS[m.gun]
			var part: String = AlliedTank.GROUPS[file][m.on][0]
			var on := part.get_slice("#", 0)
			var at: Vector3 = Allies.place(file, part) - Allies.place(file, on) + m.muzzle
			u.data.arms.append({"kind": "burst", "gap": g.gap, "count": roundi((AlliedMg.BURST.x + AlliedMg.BURST.y) / 2.0 / g.gap), "rest": 2.4, "first": 1.2 + u.data.arms.size() * 1.3, "tier": Gunfire.MG, "hull": m.on == "hull", "muz": [_muzzle(u, nodes[on], at)]})
	elif file == "spitfire":
		u.data.merge({"air": true, "bodyH": SKY, "airscrews": [u.get_path_to(nodes.prop)]}, true)
		var guns := {}
		for list: Array in [LandingRaid.CANNON, LandingRaid.BROWNING]:
			guns[list] = list.map(func(at: Vector3) -> NodePath: return _muzzle(u, nodes.hull, at))
		u.data.arms = [{"kind": "burst", "gap": 0.1, "count": 10, "rest": 1.6, "tier": Gunfire.AUTO, "hull": true, "muz": guns[LandingRaid.CANNON]},
			{"kind": "burst", "gap": 0.06, "count": 18, "rest": 1.5, "tier": Gunfire.MG, "hull": true, "muz": guns[LandingRaid.BROWNING]}]
	return u

## 支援機：機身是一整塊，照主翼、機尾分成四個部位（只是分開畫，拼起來和原本一模一樣）
static func _plane(file: String) -> Unit:
	var set: Array = PLANES[file]
	var k: Dictionary = Support.KINDS[set[0]]
	var u := _frame({"air": true, "bodyH": SKY, "hp": k.hp})
	var rig := Node3D.new()
	rig.name = "rig"
	rig.scale = Vector3.ONE * PLANE_SIZE
	u.get_node(u.data.body).add_child(rig)
	var pieces := _carve(load("res://assets/models/%s.res" % k.hull), set[1], set[2])
	for key: String in ["hull", "wingL", "wingR", "tail"]:
		_put(rig, pieces[key], key)
		_part(u, key, Allies.part_name("spitfire", key))
	var props := []
	for i in k.props.size():
		var key := "prop%d" % i
		props.append(u.get_path_to(_put(rig, load("res://assets/models/%s.res" % k.prop), key, k.props[i])))
		_part(u, key, "螺旋槳" if k.props.size() == 1 else (PROPS[i] if k.props.size() == 4 else ["右螺旋槳", "左螺旋槳"][i]))
	u.data.airscrews = props
	if set[0] == "bomb":
		u.data.bombFile = "xb_bomb"
		u.data.arms = [{"kind": "bomb", "gap": Support.BOMB.gap, "count": Support.BOMB.count, "rest": 5.0, "first": 1.0, "muz": [_muzzle(u, u.get_node(u.data.body), Vector3(0, -1.5, 0))]}]
	elif set[0] == "drop":                # 從機尾的貨艙門推出去
		u.data.arms = [{"kind": "crate", "gap": 6.0, "first": 0.8, "muz": [_muzzle(u, u.get_node(u.data.body), Vector3(0, -1.6, -15.0))]}]
	return u

## 照三角形的位置分成幾塊：wing 以外是主翼，tail 以後是機尾，其他是機身。每一塊只留自己的頂點，標註線才會指到自己的中央
static func _carve(mesh: ArrayMesh, wing: float, tail: float) -> Dictionary:
	var all := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = all[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = all[Mesh.ARRAY_INDEX]
	var lists := {"hull": PackedInt32Array(), "wingL": PackedInt32Array(), "wingR": PackedInt32Array(), "tail": PackedInt32Array()}
	for i in range(0, index.size(), 3):
		var c := (points[index[i]] + points[index[i + 1]] + points[index[i + 2]]) / 3.0
		var key := "tail" if c.z < tail else ("wingL" if c.x > wing else ("wingR" if c.x < -wing else "hull"))
		lists[key].append_array(index.slice(i, i + 3))      # 不能先轉型別：緊湊陣列轉型會複製一份
	var out := {}
	for key: String in lists:
		out[key] = ArrayMesh.new()
		out[key].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _only(all, lists[key]), [], {}, mesh.surface_get_format(0) & Allies.CUSTOM)
	return out

## 只留 index 用到的頂點
static func _only(all: Array, index: PackedInt32Array) -> Array:
	var spot := {}                       # 原本第幾個頂點 → 新的第幾個
	var again := PackedInt32Array()
	for i in index:
		if not spot.has(i):
			spot[i] = spot.size()
		again.append(spot[i])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var total: int = all[Mesh.ARRAY_VERTEX].size()
	for a in Mesh.ARRAY_MAX:
		if all[a] == null or a == Mesh.ARRAY_INDEX:
			continue
		var wide: int = all[a].size() / total      # 一個頂點佔幾格（切線、附加資料是四格）
		var kept: Variant = all[a].slice(0, 0)
		for i: int in spot:
			kept.append_array(all[a].slice(i * wide, (i + 1) * wide))
		out[a] = kept
	out[Mesh.ARRAY_INDEX] = again
	return out

## 登陸艇：world/landing_craft.gd 的船殼、跳板、鋼索、編號、船員
static func _boat() -> Unit:
	var u := _frame()
	var body: Node3D = u.get_node(u.data.body)
	var hull := _put(body, load("res://assets/boats/lcm_hull.res"), "hull")
	_put(hull, LandingCraft._number(27), "hull")
	_put(body, load("res://assets/boats/lcm_ramp.res"), "ramp", LandingCraft.HINGE)
	var rope := _put(body, LandingCraft._cables(), "ramp")
	u.data.rope = u.get_path_to(rope)
	u.data.ramp = ^"root/body/ramp"
	for key: String in ["hull", "ramp"]:
		_part(u, key, {"hull": "船體", "ramp": "艏跳板"}[key])
	for c: Array in LandingCraft.CREW:
		u.crew.append([hull, c[0], c[1], 0.0])
	set_ramp(u, LandingCraft.RAMP_UP)
	return u

## 跳板放到幾度（弧度），鋼索跟著拉長縮短
static func set_ramp(u: Unit, angle: float) -> void:
	(u.get_node(u.data.ramp) as Node3D).rotation.x = angle
	(u.get_node(u.data.rope) as Node3D).transform = LandingCraft.rope_at(angle)

## 有人坐著的單位：車長、飛行員、艇員（world/people.gd 的 2D 人物）。要等單位的材質都穿好才坐進去
class AllyUnit extends Unit:
	var crew: Array = []         # [掛在哪個節點, 誰, 皮帶的位置, 面向]
	var people: Array[People] = []

	func _ready() -> void:
		super()
		lean_rate = 0.0
		for c: Array in crew:
			people.append(People.add(c[0], c[1], c[2], c[3], _ident))
