extends "res://tests/battle_case.gd"
# 參戰的戰艦（units/warship.gd）：每個部位都打得到、打得掉，打掉之後底下有斷口、上面的東西不會浮在半空；
# 每座砲照史實的射界轉一圈、俯仰、後座，不會撞到自己的船；開砲之後仰角不變；面數與部位數不超過主人定的上限。
# 舷窗整片貼在牆外，沒有一角陷進船殼（參戰版與開場小版都查）。
# 接觸關係是量模型表面算的，不看匯入工具排的名單（bears），名單漏了才抓得到。
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/warship.gd -- --norotate --battle --nocine --nofoes --calm --at=-400,400 --grace=9999 --ship=bismarck

const FACES := 44000              # 主人定的：一艘畫出來最多幾面（同款零件畫幾次算幾次）
const CELL := 0.16                # 表面取樣的格子（公尺）：兩塊的表面落在相鄰的格子就算連著

var ship := "bismarck"
var _touch := {}                  # 模型節點 → 碰得到的模型節點
var _fixed: TriangleMesh          # 整艘焊死的部分

func cases() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ship="): ship = a.get_slice("=", 1)
	bt._ended = true
	var u := await _new()
	_count(u)
	_contacts(u)
	_ports(u)
	await _reach(u)
	await _turn(u)
	await _sweep(u)
	_drop(u)
	await _lose_barrel()
	await _break_each()
	await _break_all()

func _new() -> Warship:
	var u: Warship = UnitCatalog.make(ship)
	bt.view.world.add_child(u)
	bt.combat.units.append(u)
	u.place(bt.player.pos.x, bt.player.pos.z + 160.0, 0.4)
	u.floor_at = func(_x: float, _z: float) -> float: return 60.0        # 架在半空中，地形與物件才不會擋在中間
	u.pos.y = 60.0
	u._pose(0.0)
	await wait(3)
	return u

func _drop(u: Unit) -> void:
	bt.combat.units.erase(u)
	bt.combat.wrecks.erase(u)
	u.queue_free()

func _meshes(u: Unit) -> Array:
	return u.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.has_meta("part"))

func _report(bad: Array, what: String, detail: String) -> void:
	say(bad.is_empty(), "%s：%s" % [ship, what], detail if bad.is_empty() else "%s；有 %d 處不對：%s" % [detail, bad.size(), "；".join(bad.slice(0, 8))])

# ---- 數量 ----

func _count(u: Warship) -> void:
	var faces := 0
	for m: MeshInstance3D in _meshes(u):
		faces += m.mesh.get_faces().size() / 3
	say(faces <= FACES and faces > FACES * 0.8, "%s：面數不超過上限" % ship, "%d／%d" % [faces, FACES])
	var bare := u.parts.values().filter(func(p: Part) -> bool: return p.meshes.is_empty() or p.max_hp <= 1.0 or p.label == p.key).map(func(p: Part) -> String: return p.key)
	var names := {}
	for p: Part in u.parts.values(): names[p.label] = true
	say(u.parts.size() >= 40 and u.parts.size() <= 55 and bare.is_empty() and names.size() == u.parts.size(), "%s：四、五十個部位，各有模型、耐久、不重複的名稱" % ship, "%d 個，會動的 %d 座%s" % [u.parts.size(), u.mounts.size(), "；缺：" + "、".join(bare) if not bare.is_empty() else ""])

# ---- 接觸關係 ----

## 模型表面每隔一小段取一點，換成格子
func _cells(m: MeshInstance3D, frame: Transform3D) -> Dictionary:
	var got := {}
	var xf := frame * m.global_transform
	var f := m.mesh.get_faces()
	for i in range(0, f.size(), 3):
		var o := xf * f[i]
		var a := xf * f[i + 1] - o
		var b := xf * f[i + 2] - o
		var n := maxi(1, ceili(maxf(a.length(), maxf(b.length(), (a - b).length())) / (CELL * 0.9)))
		for p in n + 1:
			for q in n + 1 - p:
				got[Vector3i(((o + a * (float(p) / n) + b * (float(q) / n)) / CELL).round())] = true
	return got

## 哪一塊碰得到哪一塊；順便檢查完好的時候就沒有整塊浮著的
func _contacts(u: Warship) -> void:
	var owners := {}
	var frame := u.global_transform.affine_inverse()
	for m: MeshInstance3D in _meshes(u):
		var name := str(u.get_path_to(m))
		_touch[name] = {}
		for c: Vector3i in _cells(m, frame):
			if not owners.has(c): owners[c] = []
			owners[c].append(name)
	for c: Vector3i in owners:
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					for b: String in owners.get(c + Vector3i(x, y, z), []):
						for a: String in owners[c]:
							if a != b: _touch[a][b] = true
	_report(_floating(u), "完好的時候沒有零件浮著", "%d 塊模型" % _touch.size())

## 看得到、但是沿著接觸關係走不回艦體的模型
func _floating(u: Warship) -> Array:
	var here := {}
	for m: MeshInstance3D in _meshes(u):
		here[str(u.get_path_to(m))] = true
	var open := []
	for m in u.hull().meshes:
		open.append(str(u.get_path_to(m)))
	for n: String in open: here.erase(n)
	while not open.is_empty():
		for b: String in _touch[open.pop_back()]:
			if here.erase(b): open.append(b)
	return here.keys()

# ---- 舷窗 ----

## 每個舷窗整片露在牆外、前面沒有東西擋著、背後就是牆（主人 2026-12-29：有一角陷進傾斜的船殼，看起來像缺角的三角形）。
## 直接從模型的三角形裡找舷窗：大版是正六角片（四個面共用第一個頂點），開場小版是凸出 20 公分的小四角錐（四個側面共用尖端）
func _ports(u: Warship) -> void:
	var faces := PackedVector3Array()
	for m: MeshInstance3D in _meshes(u):
		if m.get_parent() == u._base() and not m.has_meta("batch"): faces.append_array((u._base().global_transform.affine_inverse() * m.global_transform) * m.mesh.get_faces())
	var rows := [["參戰版", faces, 6, 0.44, 200]]
	var little := "res://assets/ships/ship_%s.res" % ship
	if ResourceLoader.exists(little): rows.append(["開場小版", (load(little) as Mesh).get_faces(), 4, 0.2053, 130])
	else: rows[0][4] = 40                                    # 登陸船團的背景版在 assets/allies/，窗是平貼的薄片，不查；船也比較小、舷窗少
	for row: Array in rows:
		var found := _find_ports(row[1], row[2], row[3])
		var bad := _sunk(row[1], found, row[2], row[3])
		if found.size() < row[4]: bad.append("只找到 %d 個" % found.size())
		_report(bad, "%s的舷窗整片貼在牆外" % row[0], "%d 個" % found.size())

## 舷窗從第幾個三角形開始
func _find_ports(f: PackedVector3Array, n: int, k: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var hub := 0 if n == 6 else 1                              # 四個面共用的頂點排在第幾個
	var i := 0
	while i + 12 <= f.size():
		var same := true
		for j in range(1, 4): same = same and f[i + hub] == f[i + j * 3 + hub]
		if same:
			var rim := _rim(f, i, n)
			var c := _middle(rim)
			var r := c.distance_to(rim[0])
			if r < 0.2 and rim.all(func(p: Vector3) -> bool: return absf(c.distance_to(p) - r) < r * 0.02) and absf(rim[0].distance_to(rim[1]) - r * 2.0 * sin(PI / n)) < r * 0.03 and (n == 6 or absf(c.distance_to(f[i + 1]) - 0.2 * k) < 0.004 * k):
				out.append(i / 3)
				i += 12
				continue
		i += 3
	return out

func _rim(f: PackedVector3Array, i: int, n: int) -> Array:
	return [f[i], f[i + 2], f[i + 1], f[i + 4], f[i + 7], f[i + 10]] if n == 6 else [f[i], f[i + 3], f[i + 6], f[i + 9]]

func _middle(rim: Array) -> Vector3:
	return rim.reduce(func(a: Vector3, b: Vector3) -> Vector3: return a + b, Vector3.ZERO) / rim.size()

## 從牆外 30 公分（實船）對著外框、邊、中心打：先碰到的要是這個舷窗；再往裡 15 公分內要有牆
func _sunk(f: PackedVector3Array, ports: PackedInt32Array, n: int, k: float) -> Array:
	var all := TriangleMesh.new()
	all.create_from_faces(f)
	var bad := []
	for at in ports:
		var rim := _rim(f, at * 3, n)
		var c := _middle(rim)
		var out := (rim[1] - rim[0] as Vector3).cross(rim[2] - rim[0]).normalized()
		var why := ""
		for j in n * 2 + 1:
			var p := c if j == n * 2 else c.lerp((rim[j / 2] + rim[(j / 2 + j % 2) % n]) / 2.0, 0.96)
			p += (rim[1] - rim[0]) * 0.013 + (rim[2] - rim[1]) * 0.007      # 避開三角形的接縫，射線才不會從縫裡漏過去
			var hit := all.intersect_segment(p + out * 0.3 * k, p - out * 0.01 * k)
			if hit.is_empty() or int(hit.face_index) < at or int(hit.face_index) >= at + (4 if n == 6 else 6): why = "有一角被蓋住"
			var wall := all.intersect_segment(p - out * 0.01 * k, p - out * 0.15 * k)
			if wall.is_empty(): why = "離牆太遠"
		if why != "": bad.append("(%.1f, %.1f, %.1f) %s" % [c.x / k, c.y / k, c.z / k, why])
	return bad

# ---- 打得到 ----

## 從四面八方朝每個部位的表面打：至少要有一成的射線先碰到它
func _reach(u: Warship) -> void:
	for m: Warship.Mount in u.mounts:                          # 登陸艦的艏跳板收在艏門後面：開門、放下跳板再量
		if m.kind.begins_with("gate") or m.kind == "ramp":
			m.pitch = float(m.spec.low if m.kind == "ramp" else m.spec.high)
			u._pose_mount(m)
	await physics_frame
	await physics_frame
	var space := u.get_world_3d().direct_space_state
	var bad := []
	var least := 1.0
	var who := ""
	for p: Part in u.parts.values():
		var hits := 0
		var shots := 0
		for m in p.meshes:
			var f := m.mesh.get_faces()
			for i in 6:
				var j := (i * 7919 % (f.size() / 3)) * 3
				var at := m.global_transform * ((f[j] + f[j + 1] + f[j + 2]) / 3.0)
				for k in 24:
					var a := k * TAU / 12.0
					var dir := Vector3(sin(a), 0.12 if k < 12 else 0.8, cos(a)).normalized()
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + dir * 90.0, at - dir * 0.5, Gfx.HIT_UNIT))
					shots += 1
					if hit and hit.collider.get_meta("part", null) == p: hits += 1
		var locked := 0                                          # 鎖定射擊會瞄的那一點
		for k in 24:
			var a := k * TAU / 12.0 + 0.1
			var dir := Vector3(sin(a), 0.0 if k < 12 else 0.7, cos(a)).normalized()
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p.aim_point() + dir * 90.0, p.aim_point() - dir * 3.0, Gfx.HIT_UNIT))
			locked += int(hit and hit.collider.get_meta("part", null) == p)
		if locked < 3: bad.append("%s 的瞄準點 24 個方向只有 %d 個打得到" % [p.label, locked])
		if float(hits) / shots < least:
			least = float(hits) / shots
			who = p.label
		if hits < shots * 0.1: bad.append("%s 只有 %d／%d" % [p.label, hits, shots])
	_report(bad, "每個部位都打得到", "%d 個部位，最難打的是%s（%d%% 的方向打得到）" % [u.parts.size(), who, roundi(least * 100)])

# ---- 轉動 ----

func _turn(u: Warship) -> void:
	var bad := []
	# 主砲慢的船（內華達號迴旋每秒 2 度、俯仰 4 度）照比例等久一點，迴旋每秒 4 度、俯仰 6 度以上的不加時間：turning＝轉到位給幾秒，laying＝轉完再抬到位給幾秒
	# 運輸艦、登陸艦沒有主砲：只查分組瞄準與收回
	var main: Warship.Mount = u.mount("main0")
	var turning := roundi(45.0 * maxf(1.0, deg_to_rad(4.0) / float(main.spec.turn))) if main else 45
	var laying := roundi(turning * 4.0 / 3.0 * maxf(1.0, deg_to_rad(6.0) / float(main.spec.raise))) if main else 60
	# 每一組對著舷外同一點瞄：轉得到的要在照規格算的時間內轉到位，轉不到的停在射界邊上
	for g: String in u.batteries:
		for spot: Vector3 in [Vector3(200, 40, 60), Vector3(-200, 40, -60)]:
			u.aim(g, u.global_transform * spot)
			for i in turning * 30: u._tick(1.0 / 30.0)
			for m: Warship.Mount in u.batteries[g]:
				if absf(m.bearing - m.want) > 0.02: bad.append("%s %d 秒還沒轉到位" % [m.key, turning])
				if m.bearing < float(m.spec.from) - 0.001 or m.bearing > float(m.spec.to) + 0.001: bad.append("%s 超出射界" % m.key)
				if m.arm and (m.pitch < float(m.spec.low) - 0.001 or m.pitch > float(m.spec.high) + 0.001): bad.append("%s 超出俯仰範圍" % m.key)
	# 迴旋速度
	var speed := 0.0
	if main:
		main.want = float(main.spec.from)
		for i in turning * 2 * 30: u._tick(1.0 / 30.0)
		main.want = main.bearing + 1.0
		for i in 5 * 30: u._tick(1.0 / 30.0)
		speed = (main.bearing - float(main.spec.from)) / 5.0
		if absf(speed - float(main.spec.turn)) > float(main.spec.turn) * 0.1: bad.append("主砲塔每秒轉 %.1f 度，規格 %.1f" % [rad_to_deg(speed), rad_to_deg(main.spec.turn)])
	# 後座：退回去、再推回原位，砲口跟著動；整個過程仰角與方向都不變（主人 2026-12-29：開砲後不用把砲管往下）
	for g: String in ["main_f", "main_a"]:
		u.aim(g, u.global_transform * Vector3(300, 0, 20), deg_to_rad(18.0))
	for i in laying * 30: u._tick(1.0 / 30.0)
	for m: Warship.Mount in u.mounts:
		if m.kind != "main": continue
		if not u.laid(m): bad.append("%s 沒有抬到 18 度" % m.key)
		var held := Vector2(m.bearing, m.pitch)
		var moved := 0.0
		for j in m.barrels.size(): u.kick(m, j)
		for i in 12 * 30:
			u._tick(1.0 / 30.0)
			moved = maxf(moved, held.distance_to(Vector2(m.bearing, m.pitch)))
		if moved > 0.0001: bad.append("%s 開砲後仰角或方向動了 %.1f 度" % [m.key, rad_to_deg(moved)])
		var at := u.muzzles(m)
		if at.size() != m.barrels.size(): bad.append("%s 砲口數量不對" % m.key)
		u.kick(m, 0)
		for i in 2: u._tick(1.0 / 30.0)
		if m.barrels[0].position.z > -0.3 or absf(m.barrels[1].position.z) > 0.001: bad.append("%s 後座不對" % m.key)
		for i in 40: u._tick(1.0 / 30.0)
		if absf(m.barrels[0].position.z) > 0.01: bad.append("%s 後座沒有推回原位" % m.key)
	for g: String in u.batteries: u.rest(g)
	for i in laying * 30: u._tick(1.0 / 30.0)
	for m in u.mounts:
		if absf(angle_difference(float(m.spec.mid) + m.bearing, float(m.spec.rest))) > 0.02: bad.append("%s 沒有收回原位" % m.key)
	_report(bad, "分組瞄準、迴旋速度、後座（仰角不動）、收回", "%d 組，主砲塔每秒 %.1f 度" % [u.batteries.size(), rad_to_deg(speed)])

## 每座照射界從一邊轉到另一邊，每 3 度量一次：砲管（用程式允許的最低仰角、平射、抬到最高）與砲塔本體都不能插進焊死的上層建築
func _sweep(u: Warship) -> void:
	var base := u._base()
	var solid := PackedVector3Array()
	for m: MeshInstance3D in _meshes(u):
		if not m.has_meta("batch") and m.get_parent() == base:
			var f := m.mesh.get_faces()
			for v in f: solid.append(m.transform * v)
	_fixed = TriangleMesh.new()
	_fixed.create_from_faces(solid)
	var bad := []
	var looked := 0
	var tightest := 1.0
	for m: Warship.Mount in u.mounts:
		if m.node.get_parent() != base:                          # 站在砲塔頂上的跟著砲塔轉，底下就是砲塔頂
			continue
		var tubes := _edges(m.barrels if not m.barrels.is_empty() else ([m.arm.get_child(0)] if m.arm else []), m.arm, 0.35)
		var yaw := m.node.get_node_or_null(^"yaw")
		var house := _edges([yaw] if yaw else [], m.node, 0.0)
		var span := float(m.spec.to) - float(m.spec.from)
		if span <= 0.0: continue                                 # 吊車、水上機不轉
		if span < minf(deg_to_rad(230.0) if m.kind == "main" else deg_to_rad(125.0), float(m.spec.arc) * 1.3): bad.append("%s 只轉得了 %d 度" % [m.key, roundi(rad_to_deg(span))])
		looked += 1
		tightest = minf(tightest, span / float(m.spec.arc) * 0.5)
		var step := deg_to_rad(3.0)
		for i in int(span / step) + 1:
			m.bearing = float(m.spec.from) + i * step
			u._pose_mount(m)
			var at := m.node.transform
			var n := 0
			for e in house.size() / 2:
				if maxf(house[e * 2].y, house[e * 2 + 1].y) > 0.1:      # 底緣本來就坐在座圈裡
					var h := _fixed.intersect_segment(at * house[e * 2], at * house[e * 2 + 1])
					if not h.is_empty() and h.position.y - m.node.position.y > 0.1: n += 1
			if n > 0: bad.append("%s 朝 %d 度，砲塔本體有 %d 條邊插進船身" % [m.key, roundi(rad_to_deg(m.node.rotation.y)), n])
			if m.arm == null: continue
			var gap := u._clear(m, m.bearing)
			if gap.x > gap.y + 0.001: bad.append("%s 朝 %d 度，砲管沒有地方放" % [m.key, roundi(rad_to_deg(m.node.rotation.y))])
			for pitch: float in [gap.x, clampf(0.0, gap.x, gap.y), (gap.x + gap.y) / 2.0, gap.y]:
				m.arm.rotation.x = -pitch
				var aim := at * m.arm.transform
				var k := 0
				for e in tubes.size() / 2:
					if not _fixed.intersect_segment(aim * tubes[e * 2], aim * tubes[e * 2 + 1]).is_empty(): k += 1
				if k > 0:
					bad.append("%s 朝 %d 度、抬 %d 度，砲管插進船身" % [m.key, roundi(rad_to_deg(m.node.rotation.y)), roundi(rad_to_deg(pitch))])
					break
		m.bearing = angle_difference(float(m.spec.mid), float(m.spec.rest))
		u._pose_mount(m)
	_report(bad, "照射界轉一圈，不會撞到上層建築", "%d 座，被自己的上層建築擋掉最多的一座剩規格的 %d%%" % [looked, roundi(tightest * 100)])
	await wait(1)

## 模型每一條邊的兩端（換到 frame 的座標）；from＝只看離耳軸這個比例以外的（砲管根部本來就在防盾裡）
func _edges(nodes: Array, frame: Node3D, from: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var far := 0.0
	for pass_no in 2:
		for m: MeshInstance3D in nodes:
			var f := m.mesh.get_faces()
			for i in range(0, f.size(), 3):
				for j in 3:
					var a := m.transform * f[i + j]
					var b := m.transform * f[i + (j + 1) % 3]
					if pass_no == 0: far = maxf(far, a.z)
					elif from <= 0.0 or (a.z > far * from and b.z > far * from): out.append_array([a, b])
	return out

# ---- 打掉 ----

## 每個部位各打掉一次（每次一艘新的）
func _break_each() -> void:
	var bad := []
	var hollow := []
	var stuck := []
	var keys: Array = (await _spare()).parts.keys()
	for k: String in keys:
		var u := await _spare()
		var p: Part = u.parts[k]
		if p.main: continue
		var was := _meshes(u).size()
		var spots := {}                                          # 會不見的轉盤 → 斷口
		for m in p.meshes + (p.info.bears as Array).reduce(func(all: Array, q: String) -> Array: return all + u.parts[q].meshes, []):
			if m.has_meta("stump"): spots[m.get_node(m.get_meta("stump"))] = m.get_parent()
		for n in 400:                                            # 照實際中彈的流程打到壞為止
			if not p.alive: break
			bt.combat.hurt(p, 400.0, 400.0, Vector3.BACK, Vector3.FORWARD, p.center(), true, true, "主砲")
		if p.alive: stuck.append(p.label + " 打不壞")
		await wait(1)
		var gone := was - _meshes(u).size()
		if p.flag("weld"):
			var burnt := p.materials[0].get_shader_parameter("burn") as float
			if p.meshes.is_empty() or not u.is_ancestor_of(p.meshes[0]) or burnt < 0.7: stuck.append("%s 應該燒黑留在原地" % p.label)
		elif gone == 0: stuck.append("%s 壞了卻還在" % p.label)
		for f: String in _floating(u): bad.append("打掉%s，%s 浮著" % [p.label, f])
		for scar: MeshInstance3D in spots:
			var on: Part = u.parts.get(scar.get_parent().name)
			if on and not on.alive: continue                     # 站的那座砲塔也飛了
			if not u._slot.has(scar): hollow.append("打掉%s，%s 沒有斷口" % [p.label, spots[scar].name])
			elif scar.get_parent() == u._base():
				var at := u._seat_of(scar)
				var r: float = at.basis.x.length() * scar.mesh.get_aabb().size.x * 0.5
				for i in 8:                                      # 斷口邊緣底下要踩得到船
					var q := at.origin + Vector3(sin(i * TAU / 8), 0, cos(i * TAU / 8)) * r * 0.7
					if _fixed.intersect_segment(q + Vector3.UP * r, q - Vector3.UP * (0.3 + r * 0.4)).is_empty():
						hollow.append("打掉%s，斷口底下是空的（%s）" % [p.label, scar.name])
						break
		_drop(u)
	_report(stuck, "每個部位都打得壞：砲與測距儀飛走，焊死的燒黑留在原地", "%d 個部位" % (keys.size() - 1))
	_report(hollow, "打掉之後底下有斷口，不是空洞", "%d 個部位" % (keys.size() - 1))
	_report(bad, "打掉之後上面、旁邊的東西沒有浮著", "%d 個部位" % (keys.size() - 1))

var _pool: Array[Warship] = []
func _spare() -> Warship:
	for p in bt.combat.fx.debris._pieces: p.node.queue_free()
	bt.combat.fx.debris._pieces.clear()
	var u := await _new()
	return u

## 打掉一根砲管之後，同一座砲塔照樣轉、其他砲管照樣後座；飛出去的那根不會再被砲塔拉著動，碎片清掉以後也不出錯
func _lose_barrel() -> void:
	var u := await _spare()
	var bad := []
	var seen := 0
	for m in u.mounts:
		if m.kind != "main" or m.barrels.size() < 2: continue
		seen += 1
		var lost: Node3D = m.barrels[0]
		var own: Part = u.parts[lost.get_meta("part")]
		bt.combat.break_part(own, Vector3.UP, true)
		await wait(1)
		var held := lost.position
		u.kick(m, 1)
		m.want = float(m.spec.to) * 0.5
		var back := 0.0
		for i in 20:
			u._tick(1.0 / 30.0)
			back = minf(back, m.barrels[1].position.z)
		if lost.position.distance_to(held) > 0.001: bad.append("%s：飛出去的砲管還被拉著動" % m.key)
		if back > -0.2: bad.append("%s：剩下的砲管沒有後座" % m.key)
		if u.muzzles(m).size() != m.barrels.size() - 1: bad.append("%s：砲口還有 %d 個" % [m.key, u.muzzles(m).size()])
		for d in bt.combat.fx.debris._pieces: d.node.free()
		bt.combat.fx.debris._pieces.clear()
		u.kick(m, 1)
		back = 0.0
		var from := m.bearing
		m.want = 0.0
		for i in 20:
			u._tick(1.0 / 30.0)
			back = minf(back, m.barrels[1].position.z)
		if back > -0.2 or is_equal_approx(m.bearing, from): bad.append("%s：碎片清掉以後砲塔不動了" % m.key)
		if not u.armed(): bad.append("還有砲管卻算不能打")
	_drop(u)
	_report(bad, "少一根砲管照樣轉、照樣打", "%d 座主砲塔" % seen)

## 砲塔轉到一半時全部依序打掉：還能不能打、斷口數、沒有東西浮著、艦體打穿不出錯
func _break_all() -> void:
	var u := await _new()
	var bad := []
	for g: String in u.batteries: u.aim(g, u.global_transform * Vector3(150, 30, 40))
	for i in 300: u._tick(1.0 / 30.0)
	if not u.armed(): bad.append("完好的時候應該有砲可以打")
	for p: Part in u.parts.values():
		if p.main or not p.alive: continue
		bt.combat.break_part(p, Vector3.UP, true)
		await wait(1)
		var f := _floating(u)
		if not f.is_empty(): bad.append("輪到%s時 %s 浮著" % [p.label, f[0]])
	if u.armed(): bad.append("砲都沒了還算能打")
	var shown := u._slot.keys().filter(func(n: Node) -> bool: return n.has_meta("scar")).size()
	if shown > u._scars.visible_instance_count or shown < mini(10, u._scars.instance_count): bad.append("斷口 %d 個" % shown)
	bt.combat.break_part(u.hull(), Vector3.UP, true)
	await seconds(3.0)
	if u.alive: bad.append("艦體打穿了還活著")
	if not is_instance_valid(u) or not u.hull().meshes[0].is_visible_in_tree(): bad.append("艦體不見了")
	_report(bad, "全部打掉", "剩 %d 個斷口" % shown)
	_drop(u)
