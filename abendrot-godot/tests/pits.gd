extends "res://tests/battle_case.gd"
# 工事的坑（主人 2026-12-28：「8公分迫擊炮之類的 他好像完全就是真的在土裡面…應該要適當的挖一個坑…確保玩家不會掉進那個坑被卡死」）：
# 坑口的地面真的有洞、洞外的地面沒被多剪；座機從 16 個方向撞每一個坑都進不去、也都走得開（工事毀掉之後也一樣）；
# 就算被放進坑裡（撞開、擠進去），走一步就出來；砲彈從上面打得進坑；坑口上沒有壓著別的東西。
# 砲廓的室內地板（規格表的 floor）：地板和外面的地面一樣高，兩個面會搶著顯示，射口裡一條條紅線和綠斑（HANDOFF K-018），所以室內的草地要剪掉；它不是坑，走路和彈道不能受影響。
const DT := 1.0 / 30.0
var me: Unit

func cases() -> void:
	bt._ended = true
	me = bt.player
	bt.set_process(false)
	var owners := {}
	for u: Unit in bt.combat.units:
		if u.is_static and Spec.of(u).has("dig"):
			owners[str(u.data.eid)] = int(owners.get(str(u.data.eid), 0)) + 1
	say(Pits.indoor >= 30 and owners.size() >= 7, "有坑的工事都挖了坑", "%d 個坑口，%s" % [Pits.indoor, str(owners)])
	_ground()
	_floors()
	_walk()
	_inside()
	await _shells()
	_clear()

func _mid(poly: PackedVector2Array) -> Vector2:
	var m := Vector2.ZERO
	for p in poly:
		m += p / poly.size()
	return m

## 一、地面：坑口裡沒有地面的三角形，坑口外半公尺有
func _ground() -> void:
	var t: Node = bt.map.terrain
	var covered := []
	var torn := []
	var points := 0
	for i in Pits.all.size():
		var poly := Pits.all[i]
		var c := _mid(poly)
		var tris := _triangles(t, c)
		for k in poly.size():
			var edge := poly[k].lerp(poly[(k + 1) % poly.size()], 0.5)
			for f: float in [0.0, 0.5, 0.95]:
				points += 1
				if _over(tris, c.lerp(edge, f)):
					covered.append([c, f, k])
			var out := edge + (edge - c).normalized() * 0.5
			points += 1
			if not Pits.open(out.x, out.y) and not _over(tris, out):      # 相連的坑、相鄰的房間：外面半公尺是另一塊
				torn.append([c, k])
	say(covered.is_empty(), "每個坑口都真的有洞，草皮沒有蓋在上面", "%d 個點，蓋住的 %s" % [points, str(covered.slice(0, 6))])
	say(torn.is_empty(), "坑口外半公尺的地面還在，沒有多剪", "破掉的 %s" % str(torn.slice(0, 6)))
	var stale: int = t._chunks.filter(func(m: MeshInstance3D) -> bool: return (m.get_node("Ident") as MeshInstance3D).mesh != m.mesh).size()
	say(stale == 0, "描邊用的地面也一起剪開（不然坑裡的東西沒有輪廓線、室內地板一條條紅線）", "沒跟著剪的 %d 塊" % stale)

func _triangles(t: Node, c: Vector2) -> Array:
	var out := []
	for mi: MeshInstance3D in t._chunks:
		var box := mi.transform * mi.mesh.get_aabb()      # 沒有坑的那些共用一張平的格子，位置在節點上
		if not Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(8.0).has_point(c):
			continue
		var f := mi.transform * mi.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var a := Vector2(f[i].x, f[i].z)
			if a.distance_to(c) < 14.0:
				out.append([a, Vector2(f[i + 1].x, f[i + 1].z), Vector2(f[i + 2].x, f[i + 2].z)])
	return out

func _over(tris: Array, p: Vector2) -> bool:
	p += Vector2(0.013, 0.007)            # 地面格線在整數公尺上，剛好落在邊線上的點兩邊的三角形都不算
	return tris.any(func(t: Array) -> bool: return Geometry2D.point_is_inside_triangle(p, t[0], t[1], t[2]))

## 一之二、砲廓室內：看得到的地板不能和草地在同一個高度（差不到 2 公分就會閃）；室內不長草；不能被當成坑
func _floors() -> void:
	var seen := {}
	var bad := []
	var pit := []
	for u: Unit in bt.combat.units:
		var id := str(u.data.get("eid", ""))
		if not Spec.CASEMATES.has(id):
			continue
		seen[id] = int(seen.get(id, 0)) + 1
		var clash := 0.0
		for m: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
			if m.name == "Ident" or m.mesh == null or m.get_meta("part", "") != "hull":
				continue
			var f := m.mesh.get_faces()
			var x := m.global_transform
			var flip := -1.0 if x.basis.determinant() < 0.0 else 1.0
			for i in range(0, f.size(), 3):
				var a := x * f[i]
				var b := x * f[i + 1]
				var c := x * f[i + 2]
				var n := (b - a).cross(c - a) * -flip      # 朝上的面
				if n.y < n.length() * 0.95 or n.length() < 0.00001:
					continue
				var side := mini(24, ceili(sqrt(n.length() * 10.0)))
				for p in side:
					for q in side - p:
						var at := a + (b - a) * ((p + 0.33) / side) + (c - a) * ((q + 0.33) / side)
						if absf(at.y - Gfx.height(at.x, at.z)) < 0.02 and not Pits.open(at.x, at.z):
							clash += n.length() / (side * (side + 1))
						if Pits.open(at.x, at.z) and Pits.has(at.x, at.z):
							pit.append(id)
		if clash > 1.0:
			bad.append("%s %.1f 平方公尺" % [id, clash])
	say(seen.size() == Spec.CASEMATES.size() and bad.is_empty(), "砲廓的室內地板不會和草地搶著顯示", "%s，還在搶的 %s" % [seen, str(bad)])
	say(Pits.all.size() > Pits.indoor and pit.is_empty(), "室內地板不算坑，走路和彈道照舊", "%d 塊室內地板，被當成坑的 %d 點" % [Pits.all.size() - Pits.indoor, pit.size()])

## 二、走路：不算工事本身的碰撞（等於工事已經被炸掉、清走了，最容易掉進去的情況）
func _walk() -> void:
	var fell := []
	var stuck := []
	var hits := 0
	for poly in Pits.all.slice(0, Pits.indoor):
		var c := _mid(poly)
		var size := 0.0
		for p in poly:
			size = maxf(size, p.distance_to(c))
		for k in 16:
			var dir := Vector2.RIGHT.rotated(TAU * k / 16.0)
			_stand(c - dir * (size + 6.0))
			var t: TerrainData = bt.map.terrain_data
			if t.deep(me.pos.x, me.pos.z) or Pits.has(me.pos.x, me.pos.z):
				continue
			hits += 1
			for i in 180:
				_go(dir)
				if Pits.has(me.pos.x, me.pos.z):
					fell.append(c.round())
					break
			var here := Vector2(me.pos.x, me.pos.z)
			if not _free(here, -dir):
				stuck.append("%s %d°" % [c.round(), k * 22])
	say(hits > 400 and fell.is_empty(), "座機從 16 個方向走向每一個坑，都不會走進去", "%d 趟，走進去的 %s" % [hits, str(fell.slice(0, 6))])
	say(stuck.is_empty(), "撞到坑邊之後都走得開", "%d 趟，卡住的 %s" % [hits, str(stuck.slice(0, 6))])

## 從停下來的地方，八個方向至少有一個走得開 8 公尺
func _free(home: Vector2, d: Vector2) -> bool:
	for k: int in [0, 1, -1, 2, -2, 3, -3, 4]:
		_stand(home)
		for i in 330:
			_go(d.rotated(k * PI / 4.0))
			if Vector2(me.pos.x, me.pos.z).distance_to(home) > 8.0:
				return true
	return false

func _inside() -> void:
	var kept := []
	for poly in Pits.all.slice(0, Pits.indoor):
		_stand(_mid(poly))
		for i in 3:
			_go(Vector2(0.3, 1).normalized())
		if Pits.has(me.pos.x, me.pos.z):
			kept.append(_mid(poly).round())
	say(kept.is_empty(), "被擠進坑裡會馬上被推出來", "出不來的 %s" % str(kept.slice(0, 6)))

## 三、砲彈：從正上方打每一座工事自己的坑口（砲位和坑道），要飛到地面以下才停（打到裡面的東西或坑底）
func _shells() -> void:
	var space: PhysicsDirectSpaceState3D = bt.shots.world.get_world_3d().direct_space_state
	var blocked := []
	var tried := 0
	for u: Unit in bt.combat.units:
		if not (u.is_static and Spec.of(u).has("dig")):
			continue
		tried += 1
		u.wake()
		await physics_frame
		var low := INF
		for shape: Variant in Spec.of(u).dig:
			var poly := Pits._outline([shape.x, shape.y, shape.z] if shape is Vector3 else shape, u)
			var c := _mid(poly)
			for k in poly.size():
				for f: float in [0.0, 0.4, 0.8]:
					var p := c.lerp(poly[k], f)
					var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, u.pos.y + 14.0, p.y), Vector3(p.x, Gfx.bottom(p.x, p.y), p.y), Gfx.HIT_UNIT | Gfx.HIT_PROP)
					var hit := space.intersect_ray(q)
					low = minf(low, (hit.position.y if not hit.is_empty() else q.to.y) - Gfx.height(p.x, p.y))
		if low > -0.3:
			blocked.append("%s %.1f" % [u.data.eid, low])
	say(tried >= 30 and blocked.is_empty(), "砲彈從上面打得進每一座工事的坑", "%d 座，打不進的 %s" % [tried, str(blocked.slice(0, 6))])

## 四、坑口上沒有壓著房屋、樹、牆
func _clear() -> void:
	var bad := []
	for p: Dictionary in bt.map.prop_info:
		if p.kind == "flat":
			continue
		var pts := [Vector2(p.x, p.z)]
		if p.has("seg"):
			var a := Vector2(p.seg[0], p.seg[1])
			var b := Vector2(p.seg[2], p.seg[3])
			for i in 9:
				pts.append(a.lerp(b, i / 8.0))
		if pts.any(func(v: Vector2) -> bool: return Pits.has(v.x, v.y)):
			bad.append("%s %s" % [p.kind, Vector2(p.x, p.z).round()])
	say(bad.is_empty(), "坑口上沒有壓著別的東西", "%s" % str(bad.slice(0, 8)))

func _stand(p: Vector2) -> void:
	me.pos = Vector3(p.x, Gfx.height(p.x, p.y), p.y)
	me.last_pos = me.pos
	me.vel = Vector3.ZERO

func _go(dir: Vector2) -> void:
	var speed: float = PlayerControl.SPEED * (1.0 - 0.42 * bt.map.terrain_data.slow(me.pos.x, me.pos.z))
	me.vel = me.vel.lerp(Vector3(dir.x, 0, dir.y) * speed, minf(1.0, DT * 5.0))
	me.pos.x += me.vel.x * DT
	me.pos.z += me.vel.z * DT
	Mover.block(me, 1.5, bt.map, [], DT)
