extends "res://tests/battle_case.gd"
# 打掉飛機的機翼、旋翼、螺旋槳一定要掉下來，而且剩下的東西不能懸空（主人 2026-12-27：機翼被打壞了，剩下零件還繼續透明的飛行）
# 飛機都是真的在交戰：編進小隊、AI 每幀在操控。懸空是量模型表面算的：從機身出發，連不到的表面就是浮在半空的。
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/air-break.gd -- --norotate --battle --nocine --nofoes --at=-400,288 --grace=999 --allopt --seed=3

const CELL := 0.1               # 表面取樣與判斷「連著」的格子（公尺）
const LOOSE := 20               # 連不到的格子超過這麼多才算懸空（約 0.2 平方公尺）
## 會飛的單位，打掉這些部位就要墜落（機身另外算）
const LIFT := {"mob_tv": ["wingL", "wingR", "prop"], "mob_rb": ["wingL", "wingR", "prop"], "mob_th": ["r1", "r2", "eng"], "mob_tvp": ["wingL", "wingR", "prop"], "mob_thp": ["r1", "r2", "eng"], "geier": ["wingL", "wingR"], "hornisse": ["rot"]}
## 打掉之後上面還架著、掛著別的東西的地面單位（gun+car＝先打掉砲、再打掉砲座）
const GROUND := {"bestatter": ["fanRF", "fanLB"], "dreizack": ["opt", "fcs", "feed", "crd", "gunL", "gunL+gunM", "opt+fcs+feed"], "emp_pak40": ["car"], "emp_pak43": ["car"], "emp_opel": ["car", "gun+car", "eye", "amm", "ctl"], "emp_q151": ["car", "gun", "gun+car"], "emp_mgb": ["ring", "gun+ring", "net", "gen"], "emp_wach": ["car", "gun+car", "lamp", "gen", "ctl", "amm"], "emp_wachp": ["car", "gun+car", "lamp", "gen", "ctl", "amm"], "emp_m272": ["car", "gun"], "emp_h669": ["car", "annex", "aroof"], "emp_r667": ["car"], "emp_tbr35": ["r35"], "mob_gf": ["cas"], "mob_lb": ["l1", "turn"], "radarstation": ["ant", "frey", "gen", "gen+frey"]}

var _points := {}               # 模型＋縮放 → 表面取樣點（模型自己的座標）

func cases() -> void:
	bt._ended = true
	Supply.frozen = true
	bt.ai.grace = 0.0
	await _each_part()
	await _in_a_row()
	await _far_and_crowded()
	await _ground()

## 一架正在交戰的飛機
func _fly(id: String, x: float, z: float) -> Unit:
	var u: Unit = bt.spawn(id, x, z, 3.0)
	bt.combat.units.append(u)
	var squad: Squad = bt.ai.new_squad("試飛 " + id, {"raid": true, "r": [[bt.player.pos.x, bt.player.pos.z]]})
	squad.fighting = true
	bt.ai.join(u, squad)
	return u

func _drop(u: Unit) -> void:
	bt.combat.units.erase(u)
	bt.combat.wrecks.erase(u)
	if is_instance_valid(u):
		u.queue_free()

## 等幾秒，期間座機不會被打死（座機死了敵方 AI 就停了）
func _pass(sec: float) -> void:
	for i in roundi(sec * 30.0):
		for k in bt.player.parts:
			(bt.player.parts[k] as Part).hp = (bt.player.parts[k] as Part).max_hp
		await process_frame

## 模型表面每隔一格取一點
func _surface(m: MeshInstance3D) -> PackedVector3Array:
	var size := absf(m.global_transform.basis.get_scale().x)      # 大黃蜂上層旋翼是左右鏡射的，縮放是負的
	var key := "%s %.2f" % [m.mesh.get_rid(), size]
	if not _points.has(key):
		var step := CELL * 0.8 / size
		var got := {}
		var f := m.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var a := f[i + 1] - f[i]
			var b := f[i + 2] - f[i]
			var n := maxi(1, ceili(maxf(a.length(), maxf(b.length(), (a - b).length())) / step))
			for p in n + 1:
				for q in n + 1 - p:
					var at := f[i] + a * (float(p) / n) + b * (float(q) / n)
					got[Vector3i((at / step).round())] = at
		_points[key] = PackedVector3Array(got.values())
	return _points[key]

## 這台單位看得到的表面裡，有幾格和機身（地面單位再加上碰到地的東西）連不起來
func _adrift(u: Unit) -> int:
	var frame := (u.hull().meshes[0] as Node3D).global_transform.orthonormalized().affine_inverse()
	var cells := {}
	var open: Array[Vector3i] = []
	for m: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if m.name == "Ident" or m.mesh == null or not m.is_visible_in_tree():
			continue
		var root: bool = u.hull().meshes.has(m)
		var xf := m.global_transform
		for p in _surface(m):
			var w := xf * p
			var c := Vector3i((frame * w / CELL).round())
			if not cells.has(c):
				cells[c] = true
				if root or (not u.data.get("air", false) and w.y < Gfx.height(w.x, w.z) + 0.15):
					open.append(c)
	for c in open:
		cells.erase(c)
	while not open.is_empty():
		var c: Vector3i = open.pop_back()
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					var o := c + Vector3i(x, y, z)
					if cells.has(o):
						cells.erase(o)
						open.append(o)
	return cells.size()

## 每個看得到的模型，描邊用的分身要一樣看得到、是同一個模型；兩份不同步就會只剩輪廓或只剩影子
func _twins(u: Unit) -> String:
	for m: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if m.name == "Ident":
			continue
		var twin := m.get_node_or_null("Ident") as MeshInstance3D
		if twin == null or twin.mesh != m.mesh or not twin.visible or m.layers != Gfx.LAYER_COLOR or twin.layers != Gfx.LAYER_IDENT:
			return m.name
	return ""

## 每一種飛機的每一個部位各打掉一次：影響升力的要墜落、解體；其他的繼續飛。剩下的零件都不能懸空，機身一直看得到
func _each_part() -> void:
	var list := []
	for f in DirAccess.get_files_at("res://assets/units"):
		if not f.ends_with(".scn"):
			continue
		var id := f.get_basename()
		var u := UnitCatalog.make(id) as Unit
		if u and u.data.get("air", false):
			for k: String in u.data.parts:
				var a := list.size() * 0.4
				list.append([_fly(id, bt.player.pos.x + sin(a) * 80.0, bt.player.pos.z + cos(a) * 80.0), id, k])
		if u:
			u.free()
	await _pass(3.0)
	var whole := {}
	for x: Array in list:
		if not whole.has(x[1]):
			whole[x[1]] = _adrift(x[0])
		bt.combat.break_part((x[0] as Unit).parts[x[2]], Vector3.UP)
	var still := []              # 打掉升力來源，過一會兒卻還在飛
	var loose := []
	var hollow := []
	await _pass(0.4)
	for x: Array in list:
		var u: Unit = x[0]
		var n: int = _adrift(u) - whole[x[1]]
		if n > LOOSE: loose.append("%s 打掉 %s 有 %d 格" % [x[1], x[2], n])
	for t in 9:
		await _pass(1.0)
		for x: Array in list:
			var bad := _twins(x[0])
			var body: MeshInstance3D = (x[0] as Unit).hull().meshes[0]
			if bad != "" or not body.is_visible_in_tree(): hollow.append("%s 打掉 %s：%s" % [x[1], x[2], bad if bad != "" else "機身"])
	for x: Array in list:
		var u: Unit = x[0]
		var lift: bool = (LIFT.get(x[1], []) as Array).has(x[2]) or x[2] == "hull"
		if lift and (u.alive or not u.has_meta("crashed") or u.air_height() > 2.0 or bt.combat.units.has(u)):
			still.append("%s 打掉 %s，9 秒後離地 %.0f 公尺、時速 %.0f" % [x[1], x[2], u.air_height(), u.vel.length() * 3.6])
		elif not lift and u.alive and not u.mobile:
			still.append("%s 打掉 %s 不該墜落" % [x[1], x[2]])
	say(list.size() >= 20 and still.is_empty(), "機翼、旋翼、螺旋槳打掉就會墜落解體", "%d 種情況%s" % [list.size(), "" if still.is_empty() else "；" + "；".join(still)])
	say(loose.is_empty(), "打掉部位後，飛機上沒有東西浮在半空", "%d 種情況%s" % [list.size(), "" if loose.is_empty() else "；" + "；".join(loose)])
	say(hollow.is_empty(), "機身一直看得到，本體和描邊一致", "%d 種情況%s" % [list.size(), "" if hollow.is_empty() else "；" + "；".join(hollow.slice(0, 5))])
	for x: Array in list:
		_drop(x[0])
	await wait(2)

## 接連打掉兩個部位、墜落途中又殉爆
func _in_a_row() -> void:
	var bad := []
	var list := [["geier", "wingL", "wingR"], ["geier", "wingR", "hull"], ["mob_rb", "gunL", "wingL"], ["mob_rb", "wingR", "hull"], ["mob_tv", "wingL", "prop"], ["mob_th", "r1", "r2"], ["mob_tvp", "wingR", "prop"], ["mob_thp", "eng", "r1"], ["hornisse", "podL", "rot"], ["hornisse", "rot", "hull"]]
	for x: Array in list:
		x.append(_fly(x[0], bt.player.pos.x + 70.0, bt.player.pos.z + 50.0))
	await _pass(3.0)
	for x: Array in list:
		x.append(_adrift(x[3]))
		bt.combat.break_part((x[3] as Unit).parts[x[1]], Vector3.UP)
	await _pass(0.6)
	for x: Array in list:
		bt.combat.break_part((x[3] as Unit).parts[x[2]], Vector3.UP)
	await _pass(0.3)
	for x: Array in list:
		if _adrift(x[3]) - x[4] > LOOSE: bad.append("%s 打掉 %s 再打 %s，有東西浮著" % x.slice(0, 3))
	await _pass(8.0)
	for x: Array in list:
		var u: Unit = x[3]
		if u.alive or not u.has_meta("crashed") or u.air_height() > 2.0: bad.append("%s 打掉 %s 再打 %s，還在天上 %.0f 公尺" % (x.slice(0, 3) + [u.air_height()]))
		var left := u.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.name != "Ident" and m.is_visible_in_tree() and not u.hull().meshes.has(m))
		if not left.is_empty(): bad.append("%s 落地後還掛著 %s" % [x[0], left[0].name])
		_drop(u)
	say(bad.is_empty(), "接連打掉兩個部位、墜落途中殉爆", "%d 種情況%s" % [list.size(), "" if bad.is_empty() else "；" + "；".join(bad)])
	await wait(2)

## 離座機很遠時被打掉、地上的碎片已經滿 40 件
func _far_and_crowded() -> void:
	var bad := []
	var list := []
	for id: String in ["geier", "mob_rb", "mob_tv", "hornisse"]:
		list.append([_fly(id, bt.player.pos.x + 330.0, bt.player.pos.z + 100.0), id, LIFT[id][0]])
	await _pass(1.0)
	var many: int = bt.fx.debris._pieces.size()
	for x: Array in list:
		x.append(Vector2(x[0].pos.x - bt.player.pos.x, x[0].pos.z - bt.player.pos.z).length())
		var p: Part = (x[0] as Unit).parts[x[2]]
		bt.combat.hurt(p, 200.0, 130.0, Vector3.BACK, Vector3.FORWARD, p.center(), true, true, "主砲")      # 照實際中彈的流程走一遍
		if p.alive: bad.append("%s 的 %s 挨了一發還在" % [x[1], x[2]])
	await _pass(8.0)
	for x: Array in list:
		var u: Unit = x[0]
		if u.alive or not u.has_meta("crashed") or u.air_height() > 2.0: bad.append("%s 在 %.0f 公尺外打掉 %s，還在天上 %.0f 公尺" % [x[1], x[3], x[2], u.air_height()])
		_drop(u)
	say(bad.is_empty() and many >= Debris.LIMIT and bt.fx.debris._pieces.size() <= Debris.LIMIT, "離很遠、碎片滿了也一樣會掉下來", "碎片 %d 件%s" % [many, "" if bad.is_empty() else "；" + "；".join(bad)])
	await wait(2)

## 地面單位：架著、掛著別的東西的部位被打掉，上面的東西不能浮在半空
func _ground() -> void:
	var bad := []
	var list := []
	for id: String in GROUND:
		for k: String in GROUND[id]:
			var u: Unit = bt.spawn(id, bt.player.pos.x - 60.0 - list.size() * 14.0, bt.player.pos.z + 40.0, 0.0)
			bt.combat.units.append(u)
			list.append([u, id, k])
	await _pass(0.5)
	for x: Array in list:
		if x[1] == "mob_lb": Mast.pose(x[0], 1.0, 0.1, 0.0)      # 雲梯升到頂
		x.append(_adrift(x[0]))
		for k: String in str(x[2]).split("+"):
			if ((x[0] as Unit).parts[k] as Part).alive:
				bt.combat.break_part((x[0] as Unit).parts[k], Vector3.UP)
	await _pass(0.5)
	for x: Array in list:
		var n: int = _adrift(x[0]) - x[3]
		if n > LOOSE: bad.append("%s 打掉 %s 有 %d 格" % [x[1], x[2], n])
		_drop(x[0])
	await _rooms()
	say(bad.is_empty(), "地面單位打掉一個部位，上面架著的東西不會浮在半空", "%d 種情況%s" % [list.size(), "" if bad.is_empty() else "；" + "；".join(bad)])

## 建築旁邊的一整間屋子毀了：燒黑、留在原地、還是走不過去的牆，但不再擋砲彈（裡面的發電機才打得到）；不能像裝甲碎片一樣整間飛出去
func _rooms() -> void:
	var bad := []
	for x: Array in [["emp_h669", "annex"], ["flugzeughalle", "ammo"]]:
		var u: Unit = bt.spawn(x[0], bt.player.pos.x - 90.0, bt.player.pos.z + 60.0, 0.0)
		bt.combat.units.append(u)
		await _pass(0.2)
		var p: Part = u.parts[x[1]]
		var was := p.meshes.map(func(m: MeshInstance3D) -> Vector3: return m.global_position)
		bt.combat.break_part(p, Vector3.UP)
		await _pass(2.0)
		var stays := p.meshes.size() == was.size()
		for i in mini(p.meshes.size(), was.size()):
			var m: MeshInstance3D = p.meshes[i]
			stays = stays and is_instance_valid(m) and m.is_visible_in_tree() and u.is_ancestor_of(m) and m.global_position.distance_to(was[i]) < 0.01 and m.find_children("*", "StaticBody3D", true, false).is_empty()
		if not stays or p.alive or Mover._gone(p):
			bad.append("%s 的%s" % [u.data.name, p.label])
		_drop(u)
	say(bad.is_empty(), "整間的附屋毀了燒黑留在原地，不會整間飛出去", "、".join(bad))
