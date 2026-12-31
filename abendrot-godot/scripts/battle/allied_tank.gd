class_name AlliedTank
extends Node3D
## 一輛跟著登陸艇上岸的友軍戰車（雪曼、邱吉爾）。開下跳板 → 繞過障礙物開到堤腳支援 → 往內陸推進，去打任務目標。
## 要去哪裡、停在哪、打誰由友軍 AI 決定（battle/allied_armour.gd），這裡管怎麼開、怎麼瞄、怎麼挨打；機槍在 allied_mg.gd。
## 主砲傷害很低，拆掉一座工事要很久；敵人把它和座機一樣看待（battle/ai/prey.gd），會被打壞，殘骸留在原地擋路、擋砲彈，座機可以躲在後面。
## 不是單位（Unit）：敵人的 AI 只認得座機。擋路與中彈當成場景物件（world/game_map.gd 的 add_prop，車子開到哪登記就跟到哪）；敵人什麼時候轉過來打它在 battle/allied_armour.gd。
## 車長平常探頭出來看路（world/people.gd 的 2D 人物，主人 2026-12-30 點頭），車子一被打到就縮進去關上艙門，過一陣子才再出來。
## 模型的組法在 world/allies.gd；原點在履帶底的正中央，車頭朝 +Z。

## 每一種車：耐久、砂灘上每秒幾公尺（真車越野每小時 20～25、13 公里，鬆砂再打折）、每秒轉幾弧度、裝填幾秒、砲彈打在工事上扣多少、停車時離堤腳幾公尺。
## armor 裝甲（公釐）：雪曼 M4A1 車首 51 公釐鑄造、傾斜約 40～55 度，換算正面約 75；側面 38、車尾 38、頂部 19。邱吉爾 Mk VII 正面 152、側面 95、車尾 50、頂部 20。
const DATA := {
	"sherman": {"hp": 420.0, "speed": 3.4, "turn": 0.6, "reload": 6.0, "damage": 16.0, "back": 9.0, "armor": {"front": 75.0, "side": 38.0, "rear": 38.0, "top": 19.0}},
	"churchill": {"hp": 620.0, "speed": 2.4, "turn": 0.45, "reload": 7.5, "damage": 17.0, "back": 12.0, "armor": {"front": 152.0, "side": 95.0, "rear": 50.0, "top": 20.0}},
}
## 哪些部位在戰場上永遠一起動，接成一個網格少畫幾次；砲塔、主砲、會轉的機槍、涉水筒各自分開
const GROUPS := {
	"sherman": {"hull": ["hull", "eng", "trkL", "trkR"], "tur": ["tur", "mg#post", "hatch"], "gun": ["gun"], "mg": ["mg#gun"], "trunk": ["trunk"]},
	"churchill": {"hull": ["hull", "eng", "trkL", "trkR"], "tur": ["tur", "hatch"], "gun": ["gun"], "mg": ["mg"], "trunk": ["trunk"]},
}
const ON := {"tur": "hull", "gun": "tur", "trunk": "hull"}      # 各組裝在哪一組上；機槍看 Allies.KITS
const ACCEL := 0.9               # 起步、煞車每秒增減多少
const SHELL := 78.0              # 砲彈多快（和戰場上同級的砲一樣照遊戲的比例）
const TRAVERSE := 0.42           # 砲塔迴旋（弧度／秒）：雪曼的液壓迴旋每秒 24 度
const ELEVATE := 0.25
const REACH := 115.0             # 打多遠以內的
const STEADY := 0.003            # 停車時的散布：一百公尺外偏 30 公分以內，打得中機槍陣地這種矮目標；行進間大三倍
const EYE := 2.5                 # 砲手的瞄準鏡離地多高
const PEN := 90.0                # 主砲穿深（公釐）：75 公厘 M3、QF 75 打被帽穿甲彈，五百公尺內約 75～90
const BORED := 9.0               # 停著看不到目標多久、有目標卻一直打不出去多久，就換個位置
const VAIN := 16.0
const ROAD := 1.45               # 在內陸走公路、草地，比鬆砂快幾倍
const HALT := 9.0                # 推進途中看到敵人，停下來打幾秒；打完至少再開幾秒才會再停
const MOVE_ON := 7.0
const PATIENCE := 4.0            # 前面被擋住幾秒，就繞過去
const SMASH := 22.0              # 轟開擋路的東西時站在多遠
const GIVE_UP := 45.0            # 轟多久還不開就算了
const RECOIL := 0.32             # 砲管後座幾公尺
const DECK_Z := 1.6              # 在船上停在船中心往前幾公尺
const SHED := 26.0               # 開上沙灘幾公尺後把涉水筒炸掉（真車用小炸藥解開固定索，裝著的時候砲塔不能往後轉）
const TRACK := 1.5               # 每幾公尺壓一段履帶印
const WIDE := 1.75               # 繞障礙物時，車子算多寬（半徑）
const COLOR := 0x4f523a
const NAME := {"sherman": "雪曼", "churchill": "邱吉爾"}
const DUCK := Vector2(3.0, 6.0)       # 被打到之後，車長躲在裡面幾秒

var kit := ""
var boat: LandingCraft
var armour: Node                 # battle/allied_armour.gd
var battle: Node
var state := "aboard"            # aboard 在船上、roll 開下跳板、drive 開往某處、hold 停著打、dead 殘骸
# 友軍 AI 用的（battle/allied_armour.gd）
var pushing := false             # 已經離開堤腳往內陸推進
var prize: Unit                  # 正在去打哪個任務目標
var road := PackedVector2Array() # 沿公路網的路線，走到第幾點
var leg := 0
var by_road := false             # 打這個目標已經試過走公路
var tried: Array[Vector2] = []   # 打這個目標試過哪些位置
var skipped := {}                # 打不到的目標 → 到什麼時候再考慮
var detours := 0
var breach := -1                 # 正在轟開擋路的哪個場景物件
var breach_since := 0.0
var job: AlliedRoute             # 正在算的路
var stay := 0.0                  # 停了幾秒、停著看不到目標幾秒、有目標但打不出去幾秒、被擋在路上幾秒
var idle := 0.0
var vain := 0.0
var waited := 0.0
var hp := 0.0
var yaw := 0.0
var speed := 0.0
var goal := Vector3.ZERO
var target: Unit                 # 正在打誰
var mark := Vector3.INF          # 瞄準點；spot＝離目標多遠
var spot := Vector3.ZERO
var guns: Array[AlliedMg] = []   # 機槍
var shots := 0                   # 打了幾發、中了幾發（測試用）
var hits := 0
var travelled := 0.0
var rids: Array[RID] = []
var seen_at := -1e9              # 最近一次有敵人看到它（ai/prey.gd）：迫擊砲靠這個座標打
var quarrel: Unit                # 最近一次朝誰開砲、什麼時候：對方會還擊（ai/prey.gd）
var quarrel_at := -1e9
var hunters := 0                 # 現在有幾個敵人在打它（ai/enemy_ai.gd 每幀數一次）
var _nodes := {}                 # 哪一組（GROUPS）→ 模型
var _whole: MeshInstance3D       # 還在船上時砲塔、砲管都固定著，整輛當一個模型畫
var _path := PackedVector2Array()
var _prop := -1                  # 在地圖上登記的序號
var _reload := 0.0
var _look := 0.0
var _kick := 99.0
var _tur := 0.0                  # 砲塔、砲管現在的角度（相對車體）
var _gun := 0.0
var _gun_home := Vector3.ZERO
var _muzzle := 0.0               # 砲口離耳軸多遠
var _pitch := 0.0
var _roll := 0.0
var _mark := 0.0                 # 離上一段履帶印多遠
var _burn := 0.0
var _plan := ""                  # 現在這條路是做什麼的（AlliedRoute 的 plan）
var _halt := 0.0                 # 推進途中還要停幾秒、再開幾秒才能再停
var _roll_on := 0.0
var _ident: ShaderMaterial
var _crew: People                # 車長
var _duck := 0.0                 # 還要躲幾秒

var _surface := ShaderMaterial.new()      # 每一輛自己一份：履帶各走各的
var _wheels := Rolling.new()

func _init(what: String) -> void:
	kit = what
	hp = DATA[kit].hp
	_surface.shader = Gfx.UNIT_SHADER
	var ident := Gfx.ident_material(Gfx.next_obj(), 0.0)
	_ident = ident
	var parts: Array = []
	for g: String in GROUPS[kit]:
		parts.append_array(GROUPS[kit][g])
	_whole = _skin(self, Allies.fused(kit, parts, true), ident)
	_nodes.hull = _skin(self, Allies.fused(kit, GROUPS[kit].hull), ident)
	for g: String in ["tur", "gun", "mg", "trunk"]:
		var keys: Array = GROUPS[kit][g]
		var base: String = ON.get(g, "hull" if kit == "churchill" else "tur")
		_nodes[g] = _skin(_nodes[base], Allies.fused(kit, keys, g == "tur"), ident)
		_nodes[g].position = Allies.place(kit, keys[0]) - Allies.place(kit, GROUPS[kit][base][0])
	for m: Dictionary in AlliedMg.MOUNTS[kit]:
		guns.append(AlliedMg.new(self, m))
	_nodes.hull.visible = false
	var top := Node3D.new()          # 還在船上時砲塔不是單獨的模型：車長坐在砲塔原本的位置
	top.position = Allies.place(kit, "tur")
	_whole.add_child(top)
	_crew = People.seat(kit, {"tur": top}, ident)
	_wheels.add(_nodes.hull, self)
	_gun_home = _nodes.gun.position
	_muzzle = _nodes.gun.mesh.get_aabb().end.z
	_reload = randf_range(1.0, 4.0)

func _skin(on: Node3D, mesh: Mesh, ident: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	on.add_child(mi)
	Gfx.dress(mi, _surface, ident)
	return mi

## 裝上船
func board(on: LandingCraft) -> void:
	boat = on
	_ride()

func _ride() -> void:
	global_transform = boat.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, LandingCraft.DECK, DECK_Z))
	visible = boat.visible

## 隨船沉了
func lost() -> void:
	visible = false
	state = "dead"
	armour.drop(self)

## 跳板放下了：開下去，同時找一條路到堤腳
func roll_off() -> void:
	state = "roll"
	_nodes.hull.visible = true
	_whole.queue_free()
	_crew = People.seat(kit, _nodes, _ident)
	yaw = boat.rotation.y
	position = Vector3(boat.position.x, 0, boat.position.z + DECK_Z)
	var gate := Vector2(position.x, boat.position.z + LandingCraft.BOW + LandingCraft.RAMP + 3.4)
	_path = PackedVector2Array([gate])
	armour.post(self)

## 路算好了：接在現在的路後面開過去
func go(path: PackedVector2Array, plan: String) -> void:
	_path.append_array(path)
	goal = Vector3(path_end().x, 0, path_end().y)
	idle = 0.0
	vain = 0.0
	_plan = plan
	if plan == "leg" and breach < 0:
		detours = 0
	if state == "hold":
		state = "drive"
		stay = 0.0

## 現在這條路開到底會在哪裡
func path_end() -> Vector2:
	return _path[-1] if not _path.is_empty() else Vector2(position.x, position.z)

func halt_here() -> void:
	_path.clear()
	if state == "drive":
		state = "hold"

## 停在哪裡：堤腳前面，離卵石堤幾公尺
func goal_near(x: float) -> Vector2:
	return Vector2(x, MapGeo.shore(x) + MapGeo.tide(x) - DATA[kit].back)

## 整台離開跳板了
func ashore() -> bool:
	return state != "roll" and state != "aboard"

func alive() -> bool:
	return state != "dead"

## 車體中央（給人瞄準用）
func center() -> Vector3:
	return global_transform * Vector3(0, 1.5, 0)

## 現在往哪裡開、多快（敵人抓前置量用）
func pace() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw)) * speed

## 打在這一面的裝甲多厚：n＝命中面的法線
func plate(n: Vector3) -> float:
	var a: Dictionary = DATA[kit].armor
	var face := global_basis.inverse() * n
	if absf(face.y) > 0.6:
		return a.top
	return a.front if face.z > 0.5 else (a.rear if face.z < -0.5 else a.side)

## 這一點離車身多遠（車身當成一個盒子）
func gap_to(at: Vector3) -> float:
	var box: AABB = (_nodes.hull.mesh as Mesh).get_aabb()
	var p := global_transform.affine_inverse() * at
	return p.distance_to(p.clamp(box.position, box.end))

func step(dt: float) -> void:
	match state:
		"aboard":
			_ride()
			return
		"dead":
			_smoulder(dt)
			return
	_kick += dt
	if state != "hold":
		_drive(dt)
	else:
		speed = 0.0
		_face(_front(), dt)
		idle = idle + dt if target == null or pushing and armour.holds(prize) and target != prize and stay > HALT * 2.0 else 0.0
		armour.orders(self, dt)
	_wheels.step(position, yaw)
	_stand(dt)
	_fight(dt)
	for g in guns:
		if state != "roll":
			g.step(dt)
	_look_out(dt)
	var near: float = global_position.distance_to(Sound.i.listener)
	if near < 90.0:
		Sound.i.engine(get_instance_id(), "diesel", 0.3 + 0.35 * speed / DATA[kit].speed, 0.62 + 0.4 * speed / DATA[kit].speed, position, dt)

# ---- 開車 ----

## 停著的時候車頭朝哪裡：對著正在打的目標，裝甲最厚的一面朝前；沒有目標就朝內陸
func _front() -> float:
	if target:
		return atan2(target.pos.x - position.x, target.pos.z - position.z)
	return yaw if pushing else 0.0

func _face(want: float, dt: float) -> float:
	var off := angle_difference(yaw, want)
	yaw += clampf(off, -DATA[kit].turn * dt, DATA[kit].turn * dt)
	return absf(off)

func _drive(dt: float) -> void:
	var here := Vector2(position.x, position.z)
	while not _path.is_empty() and here.distance_to(_path[0]) < (1.4 if _path.size() > 1 else 0.5):
		_path.remove_at(0)
	if state == "roll" and position.z > boat.position.z + LandingCraft.BOW + LandingCraft.RAMP + 3.0:
		state = "drive"
		_enlist()
	if pushing and breach < 0 and job == null and _left() < 14.0 and state == "drive" and armour.holds(prize) and _plan == "leg":
		armour.press_on(self)
	if _path.is_empty():
		speed = move_toward(speed, 0.0, ACCEL * 3.0 * dt)
		if breach >= 0:
			_smash()
		elif job == null:                  # 到了；還在算下一段就等一下
			state = "hold"
			stay = minf(stay, 0.0)
		return
	var way := _path[0] - here
	var off := _face(atan2(way.x, way.y), dt)
	var top: float = DATA[kit].speed * (ROAD if pushing else 1.0)
	var want: float = top * clampf(1.15 - off / 0.7, 0.0, 1.0) * (0.55 if state == "roll" else 1.0)      # 要轉很多就先停下來原地轉；下跳板慢慢開
	if armour.in_the_way(self):
		want = 0.0
		waited += dt
		if waited > PATIENCE and pushing and job == null and breach < 0:      # 一直不走開：從旁邊繞過去
			_path.clear()
			armour.reroute(self)
	elif waited > 0.0:
		waited = 0.0 if speed > 1.0 else waited
	if _smash() or _covering(dt):
		want = 0.0
	speed = move_toward(speed, want, ACCEL * dt)
	var move := Vector2(sin(yaw), cos(yaw)) * speed * dt
	position.x += move.x
	position.z += move.y
	travelled += move.length()
	if _prop >= 0:
		battle.map.move_prop(_prop, position.x, position.z)
		_flatten()
	if _nodes.has("trunk") and state == "drive" and position.z > MapGeo.shore(position.x) + SHED:
		_shed()
	_mark += move.length()
	if _mark > TRACK and state == "drive":
		_mark = 0.0
		if position.distance_to(battle.player.pos) < 120.0:
			_churn()

## 這條路還剩幾公尺
func _left() -> float:
	var sum := 0.0
	var from := Vector2(position.x, position.z)
	for p in _path:
		sum += from.distance_to(p)
		from = p
	return sum

## 推進途中看到敵人：停下來打幾砲再走，不會一路埋頭開過去
func _covering(dt: float) -> bool:
	if not pushing or state != "drive":
		return false
	if _halt > 0.0:
		_halt -= dt
		if target == null:
			_halt -= dt * 3.0
		if _halt <= 0.0:
			_roll_on = MOVE_ON
		return true
	_roll_on -= dt
	if target and _roll_on <= 0.0:
		_halt = HALT
	return false

## 要轟開擋路的東西：離得夠近、砲口對得到就停下來打。開了就接著走
func _smash() -> bool:
	if breach < 0:
		return false
	var p: Dictionary = battle.map.prop_info[breach]
	var at := Vector2(p.x, p.z)
	var open: bool = battle.map.props[breach] == null
	if open or battle.ai.now() - breach_since > GIVE_UP:
		breach = -1
		_path.clear()
		armour.reroute(self, Vector2.INF if open else at)
		return false
	return at.distance_to(Vector2(position.x, position.z)) < SMASH

## 履帶印與揚起來的砂
func _churn() -> void:
	var fx: Fx = battle.fx
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	for side: float in [-1.05, 1.05]:
		var p := position + right * side - Vector3(sin(yaw), 0, cos(yaw)) * 1.8
		p.y = Gfx.height(p.x, p.z) + 0.04
		fx.tracks.stamp(p, 0.52, Color(0.46, 0.38, 0.27, 0.5), false, 3.0, yaw)
		fx.dust(p, 1, 0.45, Color(0.62, 0.55, 0.42))

## 貼著地面：車頭、車尾、左右各量一點高度；還在船上、跳板上時量的是甲板
func _stand(dt: float) -> void:
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var right := Vector3(fwd.z, 0, -fwd.x)
	var at := func(p: Vector3) -> float: return boat.floor_y(p.x, p.z) if state == "roll" else Gfx.height(p.x, p.z)
	var a: float = at.call(position + fwd * 2.0)
	var b: float = at.call(position - fwd * 2.0)
	var c: float = at.call(position + right * 1.0)
	var d: float = at.call(position - right * 1.0)
	var k := 1.0 - exp(-dt * 7.0)
	_pitch = lerpf(_pitch, atan2(b - a, 4.0), k)
	_roll = lerpf(_roll, atan2(c - d, 2.0), k)
	position.y = lerpf(position.y, (a + b) * 0.5, k) if position.y != 0.0 else (a + b) * 0.5
	basis = Basis.from_euler(Vector3(_pitch, yaw, _roll))

## 木樁、鐵絲網這些小東西直接輾過去
func _flatten() -> void:
	var nose := position + Vector3(sin(yaw), 0, cos(yaw)) * 2.4
	for i: int in battle.map.props_near(nose.x, nose.z):
		var p: Dictionary = battle.map.prop_info[i]
		if i == _prop or battle.map.props[i] == null or not armour.soft(p):
			continue
		var q := Vector2(p.x, p.z)
		if p.has("seg"):
			q = Geometry2D.get_closest_point_to_segment(Vector2(nose.x, nose.z), Vector2(p.seg[0], p.seg[1]), Vector2(p.seg[2], p.seg[3]))
		if q.distance_to(Vector2(nose.x, nose.z)) < 1.5:
			battle.combat.hit_prop(i, Vector3(q.x, Gfx.height(q.x, q.y) + 0.5, q.y), 9999.0, true, true, Vector3(sin(yaw), 0, cos(yaw)) * speed)

func _shed() -> void:
	var trunk: Node3D = _nodes.trunk
	_nodes.erase("trunk")
	battle.fx.sparks(trunk.global_transform * Vector3(0, 1.4, -2.6), 8, Vector3.UP, 4.0)
	battle.fx.debris.throw(trunk, basis * Vector3(randf_range(-0.8, 0.8), 3.2, -2.6))

# ---- 打仗 ----

func _fight(dt: float) -> void:
	_reload -= dt
	_look -= dt
	if state == "roll":
		return
	if _look <= 0.0:
		_look = randf_range(0.7, 1.1)
		target = armour.pick(self)
	var want_yaw := 0.0
	var want_gun := 0.0
	var ready := false
	var seen := Vector3.INF
	var wall := _smash()
	if wall:
		var p: Dictionary = battle.map.prop_info[breach]
		mark = Vector3(p.x, Gfx.height(p.x, p.z) + 0.8, p.z)
	elif target and is_instance_valid(target) and target.alive:
		mark = target.pos + spot
		seen = mark
		mark += target.vel * (_pivot().distance_to(mark) / SHELL)      # 會動的抓前置量
	else:
		target = null
	if wall or target:
		var local := basis.inverse() * Arsenal.launch(_pivot(), mark, SHELL)
		want_yaw = atan2(local.x, local.z)
		want_gun = asin(clampf(local.y, -1.0, 1.0))
		ready = not _nodes.has("trunk") or absf(want_yaw) < 1.2
	_tur = wrapf(rotate_toward(_tur, want_yaw if ready else 0.0, TRAVERSE * dt), -PI, PI)      # 砲塔會一直往同一邊轉：不收回來，_drop() 會查錯方位
	_gun = move_toward(_gun, clampf(want_gun, -_drop(), deg_to_rad(Allies.LIFT[kit])), ELEVATE * dt)
	_nodes.tur.rotation.y = _tur
	_nodes.gun.rotation.x = -_gun
	_nodes.gun.position = _gun_home - Vector3(0, 0, minf(_kick / 0.05, 1.0) * (1.0 - smoothstep(0.1, 0.7, _kick)) * RECOIL)
	if ready and _reload <= 0.0 and absf(angle_difference(_tur, want_yaw)) < 0.02 and absf(_gun - want_gun) < 0.03:
		if armour.free_to_fire(self, muzzle(), seen if seen != Vector3.INF else mark, null if wall else target):
			_shoot(mark)
		else:
			_reload = 1.0
	vain = vain + dt if target and not wall else 0.0      # 有目標卻一直打不出去（被擋住、砲管壓不下去）

## 這個方位上，砲管最多往下幾弧度（再低會碰到車體，world/allies.gd）
func _drop() -> float:
	for d: Array in Allies.DROP[kit]:
		if absf(rad_to_deg(_tur)) <= d[0]:
			return deg_to_rad(d[1])
	return 0.0

func _pivot() -> Vector3:
	return _nodes.gun.global_position

## 砲手從哪裡看出去
func eye() -> Vector3:
	return global_transform * Vector3(0, EYE, 0)

func muzzle() -> Vector3:
	return _nodes.gun.global_transform * Vector3(0, 0, _muzzle)

func _shoot(at: Vector3) -> void:
	vain = 0.0
	if target:
		quarrel = target
		quarrel_at = battle.ai.now()
	_reload = DATA[kit].reload * randf_range(0.9, 1.3)
	_kick = 0.0
	shots += 1
	var m := muzzle()
	var s: Shots.Shot = battle.shots.fire(null, m, at, STEADY * (1.0 if speed < 0.2 else 3.0), SHELL, PEN, 80.0, true)
	s.ally = self
	s.exclude = rids.duplicate()
	Gunfire.sound(m, Gunfire.LIGHT)

# ---- 挨打 ----

## 被打到了（battle/allied_armour.gd、combat.gd 的 hit_prop 呼叫）：車長縮進去，關上艙門
func duck() -> void:
	if _duck <= 0.0:
		_hatch(false)
	_duck = randf_range(DUCK.x, DUCK.y)

func _look_out(dt: float) -> void:
	if _duck > 0.0:
		_duck -= dt
		if _duck <= 0.0:
			_hatch(true)

func _hatch(open: bool) -> void:
	var tur: MeshInstance3D = _nodes.tur
	tur.mesh = Allies.fused(kit, GROUPS[kit].tur, open)
	(tur.get_node("Ident") as MeshInstance3D).mesh = tur.mesh
	_crew.inside = not open

## 上了沙灘：登記成擋路、打得到的東西
func _enlist() -> void:
	_solid(_nodes.hull, (_nodes.hull.mesh as Mesh).get_aabb().grow(-0.04))
	_solid(_nodes.tur, (_nodes.tur.mesh as Mesh).get_aabb().intersection(AABB(Vector3(-2, -0.1, -2), Vector3(4, 0.95, 4))))
	_prop = battle.map.props.size()
	battle.map.add_prop(self, {"kind": "solid", "metal": true, "r": 2.3, "hp": hp, "col": COLOR, "x": position.x, "z": position.z, "bodied": true, "tank": self})
	for b: StaticBody3D in find_children("*", "StaticBody3D", true, false):
		b.set_meta("prop", _prop)

func _solid(on: Node3D, box: AABB) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Gfx.HIT_PROP
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box.size
	cs.shape = shape
	cs.position = box.get_center()
	body.add_child(cs)
	on.add_child(body)
	rids.append(body.get_rid())

## 耐久打光了（battle/allied_armour.gd 的 wound 呼叫）：炸開，換成殘骸，留在原地當掩體
func destroy(push: Vector3) -> void:
	if state == "dead":
		return
	state = "dead"
	speed = 0.0
	var fx: Fx = battle.fx
	var c := center()
	fx.boom(c, 1.9)
	fx.splinter(c, 26, Color(0.31, 0.32, 0.23), 8.0, 0.24)
	fx.sparks(c, 24, Vector3.UP)
	Sound.i.boom(c, 1.3)
	var hull: MeshInstance3D = _nodes.hull
	for k: String in ["tur", "trunk"]:
		if _nodes.has(k):
			_nodes[k].queue_free()
	hull.mesh = Allies.mesh(kit + "_wreck")
	(hull.get_node("Ident") as MeshInstance3D).mesh = hull.mesh
	_nodes = {"hull": hull}
	_burn = 14.0
	battle.combat.noted.emit(c + Vector3(0, 2.0, 0), "友軍%s被擊毀" % NAME[kit], "y")
	armour.drop(self)
	battle.combat.shaken.emit(0.25 * clampf(1.0 - c.distance_to(battle.player.pos) / 60.0, 0.0, 1.0))

## 收掉太遠的舊殘骸
func retire() -> void:
	battle.map.take_prop(_prop)
	queue_free()

## 剛被打壞的殘骸燒一陣子，和敵人的殘骸一樣，不會一直冒煙
func _smoulder(dt: float) -> void:
	if _burn <= 0.0 or _nodes.is_empty():
		return
	_burn -= dt
	if randf() < dt * 7.0 and position.distance_to(battle.player.pos) < 160.0:
		var p := position + basis * Vector3(randf_range(-0.8, 0.8), 1.9, randf_range(-2.0, 1.0))
		battle.fx.smoke(p, 1, 1.3 * minf(1.0, _burn / 8.0 + 0.3), Fx.SMOKE, 2.8)
		if _burn > 5.0:
			battle.fx.fire(p, 0.7)
