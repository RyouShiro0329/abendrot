extends SceneTree
## 把遊戲裡的正式模型匯出成工作台網頁讀的 .bin（一個模型一個檔）。模型是什麼樣子就匯出什麼樣子，不簡化。
## 用法：godot --headless --fixed-fps 30 --path 專案資料夾 -s ../workbench/tools/export_models.gd -- --out=輸出資料夾 [--only=player,mob_tm] [--tag=a]
##   --units=pm_R_c88_std,pm_L_gat_heavy 直接匯出 assets/units/ 裡的場景（座機每一種配備各一份，blender/check_arms.py 檢查穿模用），不進清單
##   --units=armR:c17p+amR:heavy 有冒號的是一套配備，照遊戲裡的組裝方式組出來再匯出（T-025 的主砲沒有自己的場景檔）
##   要看還沒放進遊戲的新模型：先在專案的副本裡匯入，再用 --tag=a 匯出成「名稱__a.bin」，工作台就能新舊互換。
## 檔案格式：4 位元組＝標頭長度，接著標頭（JSON），再來是各網格的資料（每段都對齊 4 位元組）：
##   位置 uint16×3（照 min、size 還原）＋補 2 位元組、法線 int8×4、CUSTOM0 uint8×4（色鍵、零件編號、材質種類、環境遮蔽）、有的話再加 COLOR uint8×4、索引 uint16 或 uint32
## 標頭：nodes 節點樹（名稱、上層、位置矩陣、網格、色票、部位）、parts 部位、tur／arm／spin 會動的節點、walk 走路的動作、dig 坑口

const WALK_WARM := 90            # 先走這麼多幀，步伐穩定了才開始記
const WALK_MAX := 70

var out := ""
var tag := ""
var units := []

func _initialize() -> void:
	var only := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--tag="): tag = "__" + a.substr(6)
		if a.begins_with("--only="): only = a.substr(7).split(",")
		if a.begins_with("--units="): units = a.substr(8).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	_run(only)

func _run(only: Array) -> void:
	await process_frame
	for f: String in units:
		await _unit({"file": f, "name": f})
	if not units.is_empty():
		quit()
		return
	var list := []
	for e: Dictionary in BookData.entries():
		if only.is_empty() or only.has(e.file):
			var row := await _unit(e)
			row["cat"] = e.cat
			row["gen"] = e.gen
			row["role"] = e.role
			list.append(row)
	for s: Array in FLEET:                   # 參戰的戰艦還沒放進單位清單（哪一場、是敵是友還沒定），另外列；部位照單位的格式匯出，點得到
		if (only.is_empty() or only.has(s[0])) and ResourceLoader.exists("res://assets/units/%s.scn" % s[0]):
			var row := await _unit({"file": s[0], "name": s[1]})
			row.merge({"cat": "land", "group": "船艦", "gen": 0, "role": ""})
			list.append(row)
	for group: Array in SCENERY:
		for f in DirAccess.get_files_at("res://assets/%s" % group[0]):
			if f.ends_with(".res") and (only.is_empty() or only.has(f.get_basename())) and not SKIP.has(f.get_basename()) and (group[0] != "ships" or Battleship.CLASSES.has(f.get_basename())) and (group[0] != "allies" or NAMES.has(f.get_basename())):
				var m: Resource = load("res://assets/%s/%s" % [group[0], f])
				if m is ArrayMesh:
					list.append(_prop(group, f.get_basename(), m))
	for kit: String in Allies.KITS:          # 盟軍的車輛、飛機：照遊戲裡的組裝表拼回去，點得到每個部位
		if only.is_empty() or only.has(kit):
			list.append(_kit(kit))
	var was := out + "/models%s.json" % tag
	if not only.is_empty() and FileAccess.file_exists(was):      # 只匯出幾台：清單裡其他的照舊，不能整份蓋掉
		var old: Array = JSON.parse_string(FileAccess.get_file_as_string(was)).list
		for e: Dictionary in list:
			var at := old.find_custom(func(o: Dictionary) -> bool: return o.file == e.file)
			if at < 0:
				old.append(e)
			else:
				old[at] = e
		list = old
	var file := FileAccess.open(was, FileAccess.WRITE)
	file.store_string(JSON.stringify({"cats": BookData.cats() + [["land", "地形與場景"]], "gens": BookData.text().gens, "list": list}))
	file.close()
	print("匯出 ", list.size(), " 個模型")
	quit()

# ---- 場景物件：資料夾、放在哪一組 ----
const SCENERY := [["flora", "植物"], ["houses", "房屋"], ["manor", "莊園"], ["railway", "鐵路"], ["obstacles", "障礙物"], ["gunsite", "砲兵陣地"], ["turntable", "轉車台"], ["battery", "海岸砲台"], ["boats", "船艦"], ["ships", "船艦"], ["allies", "盟軍"]]
const SKIP := ["grass"]
const FLEET := [["bismarck", "俾斯麥號（參戰版）"], ["rodney", "羅德尼號（參戰版）"], ["nevada", "內華達號（參戰版）"], ["belfast", "貝爾法斯特號（完整版）"], ["bayfield", "貝菲爾德號（完整版）"], ["lst", "戰車登陸艦（完整版）"]]
const NAMES := {"apple": "蘋果樹", "bush": "灌木", "grove": "樹叢", "hedge": "樹籬", "hedge_oak": "長橡樹的樹籬", "hedge_s": "短樹籬", "oak": "橡樹", "poplar": "白楊", "barn": "穀倉", "church": "教堂", "cottage": "農舍", "house": "民房", "longhouse": "長屋", "ruin": "房屋廢墟", "stone_wall": "石牆", "windmill": "風車", "fountain": "噴泉", "staff_car": "指揮車", "truck": "卡車", "ammo_bunker": "彈藥庫", "bridge_side": "鐵路橋側梁", "buffer_stop": "軌道止擋", "causeway_rail": "堤道護欄", "crates": "木箱", "gate_pillar": "門柱", "goods_shed": "貨倉", "platform": "月台", "rail_track": "鐵軌", "signal": "號誌桿", "station": "車站", "wagon_box": "棚車", "wagon_flat": "平車", "water_tower": "水塔", "at_wall": "反戰車牆", "belgian_gate": "比利時門", "dragon_tooth": "龍齒", "hedgehog": "捷克刺蝟", "mine_sign": "地雷警告牌", "ramp": "斜木架", "stake": "木樁", "stake_mine": "綁地雷的木樁", "wire": "鐵絲網", "camo_net": "偽裝網", "charge_cart": "藥包車", "charge_magazine": "藥包庫", "drive_house": "驅動機房", "fire_control": "射控所", "jib_crane": "旋臂吊車", "lamp_post": "燈柱", "magazine_ruin": "彈藥庫殘骸", "sandbags": "沙包", "shell_cart": "砲彈車", "shell_magazine": "砲彈庫", "spare_barrel": "備用砲管", "bridge": "轉車台橋面", "lcm_hull": "登陸艇艇身", "lcm_ramp": "登陸艇跳板", "lcm_sled": "登陸艇滑橇", "lcm_wreck": "登陸艇殘骸", "ship_bismarck": "俾斯麥號戰艦", "ship_rodney": "羅德尼號戰艦", "ship_nevada": "內華達號戰艦", "convoy_transport": "遠景：攻擊運輸艦（貝菲爾德號）", "convoy_lst": "遠景：戰車登陸艦 LST", "convoy_cruiser": "遠景：巡洋艦貝爾法斯特號",
	"ammo_607": "岸砲彈藥庫", "shelter_622": "雙班掩蔽部", "shelter_twin": "砲員掩蔽部", "power_183": "岸砲發電掩體", "kitchen_645": "廚房掩體", "water_646": "水站", "light_277": "探照燈車庫", "light_stand": "探照燈平台",
	"light_base": "探照燈燈座", "light_drum": "探照燈燈筒", "radio_room": "無線電室", "engine_283": "小發電掩體", "range_post": "測距儀基座", "range_tube": "測距儀", "water_cask": "木造水塔", "shell_stack": "待發彈堆", "cable_well": "電纜接線井",
	"door_net": "偽裝網", "trench": "壕壁",
	"sherman_wreck": "雪曼戰車殘骸", "churchill_wreck": "邱吉爾戰車殘骸"}

## 檔名 → 中文名；_a、_b、_c 是同一種的不同樣子
func _title(file: String) -> String:
	if NAMES.has(file):
		return NAMES[file]
	var i := ["_a", "_b", "_c"].find(file.right(2))
	return "%s %s" % [NAMES.get(file.left(-2), file.left(-2)), ["甲", "乙", "丙"][i]] if i >= 0 else file

func _prop(group: Array, name: String, mesh: ArrayMesh) -> Dictionary:
	# 海岸砲台的建築門朝 -z，和單位相反：轉過來，一打開就看到門面，不是背後的土坡
	var pieces: Array[Array] = [[name, mesh, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) if group[0] == "battery" else Transform3D.IDENTITY]]
	if Battleship.CLASSES.has(name):         # 戰艦的主砲塔、砲管是分開的模型：照遊戲裡的位置組回去
		var ship := Battleship.new(name)
		pieces = ship.parts()
		ship.free()
	var nodes := []
	var meshes := []
	var index := {}
	var blob := PackedByteArray()
	var box := AABB()
	var tri := 0
	for p: Array in pieces:
		if not index.has(p[1]):
			index[p[1]] = meshes.size()
			_mesh(p[1], meshes, blob)
		var b: AABB = p[2] * (p[1] as Mesh).get_aabb()
		box = b if nodes.is_empty() else box.merge(b)
		nodes.append({"n": p[0], "p": -1, "t": _flat(p[2]), "m": index[p[1]], "c": 0, "k": ""})
		tri += _tris(p[1])
	var head := {"file": name, "name": _title(name), "nodes": nodes, "pals": [PackedInt32Array(Allies.PAL)], "meshes": meshes, "parts": {}, "prop": true}
	_save(name, head, blob)
	return {"file": name, "name": _title(name), "cat": "land", "group": group[1], "gen": 0, "role": "", "tri": tri, "size": [snappedf(box.size.x, 0.1), snappedf(box.size.y, 0.1), snappedf(box.size.z, 0.1)]}

func _kit(kit: String) -> Dictionary:
	var nodes := []
	var meshes := []
	var blob := PackedByteArray()
	var parts := {}
	var at := {"": Vector3.ZERO}             # 每個部位在整台上的位置，算大小用
	var keys := []
	var box := AABB()
	var tri := 0
	for p: Array in Allies.KITS[kit]:
		var m := Allies.mesh(p[1])
		at[p[0]] = at[p[2]] + p[3]
		var b := Transform3D(Basis.IDENTITY, at[p[0]]) * m.get_aabb()
		box = b if nodes.is_empty() else box.merge(b)
		nodes.append({"n": p[0], "p": keys.find(p[2]), "t": _flat(Transform3D(Basis.IDENTITY, p[3])), "m": meshes.size(), "c": 0, "k": p[0]})
		parts[p[0]] = {"n": Allies.part_name(kit, p[0]), "hp": 0, "text": ""}
		keys.append(p[0])
		tri += _tris(m)
		_mesh(m, meshes, blob)
	var spin := [[keys.find("prop"), 2, Rotor.PROP]] if keys.has("prop") else []
	if box.position.y < -0.3:                # 飛機的原點在機身中線上：抬離地面，機翼才不會埋進土裡
		nodes[0].t = _flat(Transform3D(Basis.IDENTITY, Vector3(0, 1.5 - box.position.y, 0)))
	_save(kit, {"file": kit, "name": Allies.NAMES[kit], "nodes": nodes, "pals": [PackedInt32Array(Allies.PAL)], "meshes": meshes, "parts": parts,
		"tur": keys.find("tur"), "arm": keys.find("gun"), "spin": spin, "prop": true}, blob)
	return {"file": kit, "name": Allies.NAMES[kit], "cat": "land", "group": "盟軍", "gen": 0, "role": "", "tri": tri, "size": [snappedf(box.size.x, 0.1), snappedf(box.size.y, 0.1), snappedf(box.size.z, 0.1)]}

func _unit(e: Dictionary) -> Dictionary:
	var u: Unit
	if str(e.file).begins_with("rig:"):        # 整台改裝的樣品（tools/rig_draft.gd）：rig:a6、rig:bt……，代號見那支檔頭；模型資料夾用 --rig= 指定
		var k := str(e.file).substr(4)
		u = load(ProjectSettings.globalize_path("res://") + "../workbench/tools/rig_draft.gd").build(k, DevArgs.text("rig", ""))
	elif str(e.file).contains(":"):
		var mod := {}
		for kv in str(e.file).split("+"):
			mod[kv.get_slice(":", 0)] = kv.get_slice(":", 1)
		u = PlayerBuilder.build(mod)
	else:
		u = (load("res://assets/units/%s.scn" % e.file) as PackedScene).instantiate()
	root.add_child(u)
	if u.data.get("player", false):
		u.data.pal = Paints.all()[0].pal           # 座機用預設的塗裝
	u.place(0.0, 0.0, 0.0)
	await process_frame
	var nodes: Array[Node3D] = []
	_walk_tree(u, nodes)
	var rows := []
	var pals := []
	var meshes := []
	var index := {}
	var blob := PackedByteArray()
	var tri := 0
	var box := AABB()
	for n in nodes:
		var row := {"n": str(n.name), "p": _at(nodes, n.get_parent()), "t": _flat(n.transform), "m": -1, "c": 0, "k": ""}
		var mi := n as MeshInstance3D
		var seen := mi != null and mi.mesh != null and mi.is_visible_in_tree()
		if seen or mi and mi.mesh and u.has_meta("feed") and mi.mesh.resource_path.get_file().left(4) in ["rga_", "rgb_"]:      # 裝填動作會用到、現在藏著的（空彈殼、正在上膛的那一發）
			if not seen: row.t = HIDDEN
			var pal: Array = mi.get_meta("pal", u.data.pal)
			if not pals.has(pal):
				pals.append(pal)
			if not index.has(mi.mesh):
				index[mi.mesh] = meshes.size()
				_mesh(mi.mesh, meshes, blob)
			row.m = index[mi.mesh]
			row.c = pals.find(pal)
			row.k = str(mi.get_meta("part", ""))
			if not seen:
				rows.append(row)
				continue
			tri += _tris(mi.mesh)
			var b := mi.global_transform * mi.mesh.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
		rows.append(row)
	var parts := {}
	for k: String in u.parts:
		var p: Part = u.parts[k]
		parts[k] = {"n": p.label, "hp": roundi(p.max_hp), "text": BookData.part_text(e.file, k)}
	var head := {"file": e.file, "name": e.name, "nodes": rows, "pals": pals, "meshes": meshes, "parts": parts,
		"tur": _find(nodes, u, "tur"), "arm": _find(nodes, u, "arm"), "root": _find(nodes, u, "root"), "spin": _spin(nodes, u), "dig": _dig(u), "static": u.is_static, "air": bool(u.data.get("air", false))}
	if u.slide:
		head["slide"] = u.slide.nodes.map(func(n: Array) -> Array: return [nodes.find(n[0]), n[1], GunSlide.REACH[u.slide.kinds[n[1]]]])
	if u.data.get("player", false) or str(e.file).begins_with("rig:"):
		head["paints"] = Paints.all().map(func(p: Dictionary) -> Dictionary: return {"id": p.id, "n": p.n, "pal": p.pal})
	if u.has_legs():
		head["walk"] = await _gait(u, nodes)
	if u.has_meta("feed"):
		head["acts"] = _acts(u, nodes)
		if u.get_meta("feed").size == 30: head["arm"] = -1              # 供彈槽要跟著砲管彎，網頁不會算，砲管就不給抬
	_save(e.file, head, blob)
	u.queue_free()
	await process_frame
	return {"file": e.file, "name": e.name, "tri": tri, "size": [snappedf(box.size.x, 0.1), snappedf(box.size.y, 0.1), snappedf(box.size.z, 0.1)]}

## 裝填動作（tools/mag_feed.gd）：一格一格記下會動的節點。彈匣換了上層（砲身、吊臂、架子）的，換算回原本的上層
const HIDDEN := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
func _acts(u: Unit, nodes: Array[Node3D]) -> Array:
	var l: RefCounted = u.get_meta("feed")
	var homes := nodes.map(func(n: Node3D) -> Node: return n.get_parent())
	var list := []
	var fps := 15 if l.size == 21 else 30         # 裝一發要二十秒的，記疏一點，網頁在兩格之間補
	for act: Array in ([["打一發再裝好", 1, false, 6]] if l.size == 21 else [["連打五發", 5, false, 30]] if l.size == 30 else [["打一發", 1, false, l.size], ["打完換彈匣", 1, true, 1]]):
		if l.size < 20: l.on.show(act[3] - 1)
		if l.size < 21 or l.size == 30: l.chambered = true
		l.fire_t = 99.0
		var shots := []
		var level := []                          # 裝填時砲要放平的：網頁把抬砲角度乘上它
		var fired := 0
		var swapped := false
		var rest := 12
		while rest > 0 and shots.size() < 400:
			if fired < act[1] and l.ready():
				l.fire()
				fired += 1
			if act[2] and not swapped and l.fire_t > 0.6:
				l.swap()
				swapped = true
			l.step(1.0 / fps)
			if l.size == 21: level.append(snappedf(l.level, 0.01))
			if fired == act[1] and l.ready() and l.fire_t > 1.2: rest -= 1
			var shot := []
			for i in nodes.size():
				var n := nodes[i]
				shot.append((_flat((homes[i] as Node3D).global_transform.affine_inverse() * n.global_transform) if n.visible else HIDDEN) if u._tur.is_ancestor_of(n) else HIDDEN)
			shots.append(shot)
		var moving := range(nodes.size()).filter(func(i: int) -> bool: return shots.any(func(s: Array) -> bool: return s[i] != shots[0][i]))
		list.append({"n": act[0], "fps": fps, "level": level, "nodes": moving, "frames": shots.map(func(s: Array) -> Array:
			var row := []
			for i: int in moving: row.append_array(s[i])
			return row)})
	return list

## 由上往下收集節點；編號畫面的分身（Ident）與命中外形不要
func _walk_tree(n: Node, out_list: Array[Node3D]) -> void:
	if not n is Node3D or n is CollisionObject3D or str(n.name) == "Ident":
		return
	out_list.append(n)
	for c in n.get_children():
		_walk_tree(c, out_list)

func _at(nodes: Array[Node3D], n: Node) -> int:
	return nodes.find(n) if n is Node3D else -1

func _find(nodes: Array[Node3D], u: Unit, key: String) -> int:
	var path: Variant = u.data.get(key)
	return _at(nodes, u.get_node_or_null(path)) if path is NodePath and not (path as NodePath).is_empty() else -1

## 會自己轉的：[節點, 軸（1＝上下軸、2＝前後軸）, 每秒弧度]，速度和戰場同一份（units/rotor.gd）
func _spin(nodes: Array[Node3D], u: Unit) -> Array:
	var list := []
	for key: String in ["propM", "prop"]:
		if _find(nodes, u, key) >= 0: list.append([_find(nodes, u, key), 2, Rotor.PROP])
	if _find(nodes, u, "fanP") >= 0: list.append([_find(nodes, u, "fanP"), 2, Rotor.FAN])
	for i in 2:
		if _find(nodes, u, ["bladeA", "bladeB"][i]) >= 0: list.append([_find(nodes, u, ["bladeA", "bladeB"][i]), 1, Rotor.BLADE[i]])
	if u.data.get("rotG") is Array:
		for i in (u.data.rotG as Array).size():
			var n := _at(nodes, u.get_node_or_null(u.data.rotG[i]))
			if n >= 0: list.append([n, 1, Rotor.ROTOR[i % 2]])
	return list

func _dig(u: Unit) -> Array:
	var list := []
	var sp: Variant = u.data.get("sp")
	if u.is_static and sp is Dictionary:
		for s: Variant in (sp as Dictionary).get("dig", []):
			list.append([s.x, s.y, s.z] if s is Vector3 else s)
	return list

## 走路：讓它往前走，步伐穩定後把每個節點的姿勢記下來，挑最接近頭一幀的那一幀當作循環的結尾
func _gait(u: Unit, nodes: Array[Node3D]) -> Dictionary:
	var speed := clampf(float(u.data.get("spd", 3.0)), 1.5, 5.0)
	var shots := []
	for i in WALK_WARM + WALK_MAX:
		u.vel = Vector3(0, 0, speed)
		u.pos += u.vel / 30.0
		await process_frame
		if i >= WALK_WARM:
			var shot := []
			for n in nodes:
				var t := n.transform
				if n == u._root or str(n.get_parent().name) == "legsG":      # 腿直接放在世界座標裡，要扣掉走過的距離
					t.origin -= u.pos
				shot.append(_flat(t))
			shots.append(shot)
	var best := 1
	var gap := INF
	for i in range(12, WALK_MAX):
		var d := 0.0
		for n in nodes.size():
			for k in 12:
				d += absf(shots[i][n][k] - shots[0][n][k])
		if d < gap * 0.98:
			gap = d
			best = i
	var moving := []
	for n in nodes.size():
		var far := 0.0
		for i in best:
			for k in 12:
				far = maxf(far, absf(shots[i][n][k] - shots[0][n][k]))
		if far > 0.004:
			moving.append(n)
	var frames := []
	for i in best:
		var row := []
		for n: int in moving:
			for v: float in shots[i][n]:
				row.append(snappedf(v, 0.0005))
		frames.append(row)
	return {"nodes": moving, "frames": frames, "gap": snappedf(gap, 0.01), "speed": speed}

func _tris(m: Mesh) -> int:
	return maxi(m.surface_get_array_index_len(0), 0 if m.surface_get_array_index_len(0) > 0 else m.surface_get_array_len(0)) / 3

func _flat(t: Transform3D) -> Array:
	var b := t.basis
	return [b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z, t.origin.x, t.origin.y, t.origin.z].map(func(v: float) -> float: return snappedf(v, 0.0001))

func _mesh(mesh: Mesh, meshes: Array, blob: PackedByteArray) -> void:
	var a := mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nor: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var inf: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(pos.size()))
	var tint := false
	for i in range(0, inf.size(), 4):
		tint = tint or inf[i] * 255.0 > 14.5
	var box := mesh.get_aabb()
	var size := Vector3(maxf(box.size.x, 0.0001), maxf(box.size.y, 0.0001), maxf(box.size.z, 0.0001))
	var n := pos.size()
	var bytes := PackedByteArray()
	bytes.resize(n * (16 + (4 if tint else 0)))
	for i in n:
		var q := (pos[i] - box.position) / size
		bytes.encode_u16(i * 8, clampi(roundi(q.x * 65535.0), 0, 65535))
		bytes.encode_u16(i * 8 + 2, clampi(roundi(q.y * 65535.0), 0, 65535))
		bytes.encode_u16(i * 8 + 4, clampi(roundi(q.z * 65535.0), 0, 65535))
		for k in 3:
			bytes.encode_s8(n * 8 + i * 4 + k, clampi(roundi(nor[i][k] * 127.0), -127, 127))
		for k in 4:
			bytes[n * 12 + i * 4 + k] = clampi(roundi(inf[i * 4 + k] * 255.0), 0, 255)
	if tint:
		var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
		for i in n:
			for k in 3:
				bytes[n * 16 + i * 4 + k] = clampi(roundi(col[i][k] * 255.0), 0, 255)
	var wide := n > 65535
	var ib := PackedByteArray()
	ib.resize(idx.size() * (4 if wide else 2))
	for i in idx.size():
		# Godot 的正面是順時針，網頁（WebGL）是逆時針：每個三角形對調兩個頂點
		var v := idx[i - i % 3 + [0, 2, 1][i % 3]]
		if wide: ib.encode_u32(i * 4, v)
		else: ib.encode_u16(i * 2, v)
	while ib.size() % 4: ib.append(0)
	meshes.append({"v": n, "i": idx.size(), "at": blob.size(), "wide": wide, "tint": tint, "min": [box.position.x, box.position.y, box.position.z], "size": [size.x, size.y, size.z]})
	blob.append_array(bytes)
	blob.append_array(ib)

func _save(name: String, head: Dictionary, blob: PackedByteArray) -> void:
	var text := JSON.stringify(head).to_utf8_buffer()
	while text.size() % 4: text.append(32)
	var f := FileAccess.open("%s/%s%s.bin" % [out, name, tag], FileAccess.WRITE)
	f.store_32(text.size())
	f.store_buffer(text)
	f.store_buffer(blob)
	f.close()
