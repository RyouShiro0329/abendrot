class_name Unit
extends Node3D
## 一台單位（座機、敵機、火砲、工事、載具）。節點樹與 data 由 tools/import_models.gd 從模型資料產生；
## 這裡負責材質、部位、命中外形、移動、身體姿勢與落腳。傷害規則在 battle/combat.gd，武器在 battle/ 底下，不寫在這個檔案。

## 腿斷了或被擊毀，車體重重摔到地上的那一刻（飛機墜地在 battle/ai/air.gd）
signal fell
## 腳踩到地上時發出（位置、腳掌朝向）
signal stepped(at: Vector3, foot_yaw: float)

@export var data: Dictionary = {}

const STRIDE := 1.25              # 一次踩地期間身體可以往前走幾個「腳的餘裕」（前半步加後半步，2.0 是理論上限）

var obj := 0
var is_player := false
var is_static := false           # 固定不動的工事、火砲陣地
var pos := Vector3.ZERO          # 腳下的位置
var vel := Vector3.ZERO          # 水平速度（公尺／秒）
var yaw := 0.0                   # 車體朝向（0＝朝 +Z）
var aim_yaw := 0.0               # 砲塔朝向
var pitch := 0.0                 # 火砲俯仰
var step_time := 0.36            # 一步要花的秒數
var step_lift := 0.75            # 抬腳高度
var materials := {}              # 「部位鑰匙/色票」→ 表面材質（中彈閃白、燒焦是整個部位一起）
var parts := {}                  # 部位鑰匙 → Part
var kind := ""                   # 種類代號（見 tools/bake.mjs 的說明）
var alive := true
var mobile := true               # 還能不能移動
var doomed := false              # 彈藥或油料已經起火，等著殉爆：還沒爆，但打不了仗了
var lost := 0                    # 斷了幾條腿／幾個風扇
var burn := 0.0                  # 殘骸還要燒多久
var burnt := false               # 彈藥殉爆、整台燒毀（拆不出備件，見 battle/repair.gd）
var recoil := 0.0                # 開砲後座（車體後仰）
var drop_target := 0.0           # 擊毀後車體要沉下去多少
var tilt_target := Vector3.ZERO  # 擊毀或斷腿後車體要歪多少
var floor_at := Callable()       # 站在別的東西上（登陸艇的甲板、跳板）：給 x、z，回傳腳下的高度。沒設定＝踩地面
var mirrored := false             # 整座左右鏡像（側射砲廓：翼牆一定要朝海那一面，見 place()）
var lean_rate := 0.018           # 走得多快車身就前傾多少（飛行單位的姿勢由 battle/ai/flight_pose.gd 決定，設成 0）
var fly_height := -1.0           # 飛行單位現在離地多高（-1＝用資料裡的 bodyH；由 battle/ai/air.gd 控制）
var hit_rids: Array[RID] = []    # 這台單位所有命中外形（開火時排除自己）
var climb := 0.0                 # 飛行單位的垂直速度（公尺／秒，往上為正；由 battle/ai/air.gd 更新），鎖定射擊算前置量用
var tagged_until := -1e9         # 曳光指示：被座機機砲打中，標記到什麼時候（combat.tagged）
var by_ally := false             # 被戰艦、友軍戰車打掉的：不算座機的戰果（battle/naval_support.gd、allied_armour.gd）
var claimed := false             # 座機打傷過：之後就算是友軍補最後一下，還是座機的戰果
var struck := Vector3.ZERO        # 上一次從哪個方向被打（碉堡從那一面開始垮，fx/collapse.gd）
var last_pos := Vector3.INF      # 上一幀的位置（擋路判定用）

var _root: Node3D
var _body: Node3D
var _tur: Node3D
var _arm: Node3D
var _legs: Array[Leg] = []
var _leg_room := INF             # 腳可以離站立位置多遠（取最短的那條腿，見 Leg.room）
var _leg_groups := 0             # 腿分成幾組輪流跨
var _behind := 0.0               # 步態小步計算時，離這一幀結束還有幾秒（見 _walk）
var _bob := 0.0
var _lean := 0.0
var _time := 0.0
var _drop := 0.0
var _drop_vel := 0.0
var _tilt := Vector3.ZERO
var _slope := Vector2.ZERO         # 載具順著坡面貼合地形的俯仰與側傾（x＝pitch、y＝roll）
var _ident: ShaderMaterial
var _wheels: Rolling               # 履帶與輪子（沒有的單位是 null）
var battery: TripleGun             # Dreizack 的三根砲與裝填機構（別的單位是 null）
var _burn_tick := 0.0

static var _shapes := {}         # 模型 → 命中外形（同一種模型共用一份）

## 任務目標的建築（機庫、油庫、指揮所、雷達站…）
func is_building() -> bool:
	return kind != "" and "yogj".contains(kind)

## 靠腿走路的（座機、多足機甲）：爬得上矮坎
func has_legs() -> bool:
	return not _legs.is_empty()

func _ready() -> void:
	obj = Gfx.next_obj()
	is_player = data.get("player", false)
	if is_player:
		step_time = 0.34
		step_lift = 0.62
	else:
		step_time = data.get("stepT", 0.36)
		step_lift = data.get("lift", 0.75)
	kind = str(data.get("kind", ""))
	# 每台單位自己一份編號材質（擊毀後要拿掉敵人紅框）
	_ident = ShaderMaterial.new()
	_ident.shader = Gfx.IDENT_SHADER
	_ident.set_shader_parameter("obj", float(obj))
	_ident.set_shader_parameter("flag", float(data.get("flag", 0)))
	var pdata: Dictionary = data.get("parts", {})
	for k: String in pdata:
		var d: Dictionary = pdata[k]
		var p := Part.new()
		p.unit = self
		p.key = k
		p.label = str(d.get("label", k))
		p.max_hp = float(d.get("max", d.get("hp", 1)))
		p.hp = float(d.get("hp", p.max_hp))
		p.armor = float(d.get("ar", 0))
		p.kind = str(d.get("kind", ""))
		p.main = bool(d.get("main", false))
		p.info = d
		parts[k] = p
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var pal: Array = mi.get_meta("pal", data.pal)
		var pk: String = mi.get_meta("part", "")
		var key := "%s%s/%d" % [pk, ":works" if mi.has_meta("works") else "", int(pal[0])]      # 裡面的機構自己一份材質，百科切外殼時不會一起切掉
		if not materials.has(key):
			materials[key] = Gfx.surface_material(pal)
			if parts.has(pk):
				(parts[pk] as Part).materials.append(materials[key])
		_paint(mi, materials[key])
		if parts.has(pk):
			(parts[pk] as Part).meshes.append(mi)
			if not mi.has_meta("look"):         # 座機的外觀配件不擋子彈（units/player_builder.gd）
				_add_hit_body(mi, parts[pk])
	_root = get_node(data.root)
	_wheels = Rolling.fit(self)
	if _wheels:                    # 編號畫面也要跟著轉，每一組自己一份（左右兩側走得不一樣遠）
		for g in _wheels.gears:
			g.ident.material_override = _ident.duplicate()
	_body = get_node_or_null(data.get("body", ^""))
	_tur = get_node_or_null(data.get("tur", ^""))
	_arm = get_node_or_null(data.get("arm", ^""))
	GunLay.fit(self)
	battery = TripleGun.fit(self)
	for d: Dictionary in data.get("legs", []):
		var l := Leg.from_data(self, d)
		_legs.append(l)
		var lk := str((d.get("part", {}) as Dictionary).get("key", ""))
		if parts.has(lk):
			l.part = parts[lk]
			(parts[lk] as Part).leg = l
	var groups := {}
	for l in _legs:
		_leg_room = minf(_leg_room, l.room(body_height()))
		groups[l.grp] = true
	_leg_groups = groups.size()
	# 混凝土工事、火砲陣地與建築不會晃、不會跟著坡面歪（主人 2026-12-19）：擺好之後就不必每幀更新
	var sp: Dictionary = data.get("sp", {}) if data.get("sp") is Dictionary else {}
	is_static = kind == "e" or is_building() or sp.get("stat", false)

## 一個零件怎麼畫：顏色加編號各一份。零件很多的單位自己合批（units/warship.gd）
func _paint(mi: MeshInstance3D, surface: ShaderMaterial) -> void:
	Gfx.dress(mi, surface, _ident)

## 這個零件要被拆下來拋出去了（合批的單位要先從批次裡拿掉）
func unhook(_mi: MeshInstance3D) -> void:
	pass

## 打掉的部位往哪裡飛。out＝從單位中心往外的水平方向
func toss(_p: Part, out: Vector3) -> Vector3:
	return out * randf_range(2, 5) + Vector3(randf_range(-1, 1), randf_range(4, 7), randf_range(-1, 1))

static func shape_of(mesh: Mesh) -> Shape3D:
	if not _shapes.has(mesh):
		_shapes[mesh] = mesh.create_trimesh_shape()
	return _shapes[mesh]

## 命中外形：跟著模型動的靜態碰撞體。有簡化外形就用簡化的，沒有就用模型本身的三角形。
func _add_hit_body(mi: MeshInstance3D, part: Part) -> void:
	var shape: Shape3D = mi.get_meta("hit_shape") if mi.has_meta("hit_shape") else null
	if shape == null:
		shape = shape_of(mi.mesh)
	if shape == null:
		return
	var body := StaticBody3D.new()
	body.name = "Hit"
	body.collision_layer = Gfx.HIT_UNIT
	body.collision_mask = 0
	body.set_meta("part", part)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	mi.add_child(body)
	hit_rids.append(body.get_rid())

## 拿掉敵人紅框（擊毀後）
func clear_flag() -> void:
	_ident.set_shader_parameter("flag", 0.0)
	if _wheels:
		for g in _wheels.gears:
			if is_instance_valid(g.ident):
				(g.ident.material_override as ShaderMaterial).set_shader_parameter("flag", 0.0)

## 車體、砲塔上的一點（模型座標）現在在世界的哪裡
func body_point(local: Vector3) -> Vector3:
	return (_body if _body else _root).global_transform * local

func turret_point(local: Vector3) -> Vector3:
	return (_tur if _tur else (_body if _body else _root)).global_transform * local

func hull() -> Part:
	return parts.get("hull")

## 砲塔往目標轉、火砲調俯仰（rate＝每秒最多轉幾弧度）。回傳砲塔和目標方向還差多少弧度
func aim_at(target: Vector3, rate: float, dt: float) -> float:
	var from := (_arm if _arm else _root).global_position
	var dx := target.x - from.x
	var dz := target.z - from.z
	var want := atan2(dx, dz)
	aim_yaw = rotate_toward(aim_yaw, want, rate * dt)
	var want_pitch := clampf(atan2(target.y - from.y, Vector2(dx, dz).length()), -1.1 if data.get("air", false) else -0.45, 0.95 if is_player else 0.5)
	pitch += clampf(want_pitch - pitch, -dt, dt)
	return absf(angle_difference(aim_yaw, want))

## 還值不值得打：活著、不是正等著殉爆、也不是正在墜落的飛機。自動鎖定只找這種（battle/targeting.gd）
func in_fight() -> bool:
	return alive and not doomed and (mobile or not data.get("air", false))

## 擊毀後的樣子：沉下去、歪掉、燒焦冒煙。ammo＝彈藥殉爆
func wreck(ammo: bool) -> void:
	alive = false
	mobile = false
	burnt = ammo
	clear_flag()
	for k in parts:
		(parts[k] as Part).set_burn(0.8 if ammo else 0.35)
	_come_down()
	burn = 30.0 if ammo else 12.0
	if not data.get("air", false):          # 飛行中被打掉的照原本的速度往前掉（battle/ai/flight_pose.gd）
		vel = Vector3.ZERO
	set_process(true)

## 擊毀後車體往下掉多少、歪多少。建築、工事、火砲陣地是蓋在地上的，不是車輛：留在原地，不沉也不歪（主人 2026-12-27）
func _come_down() -> void:
	drop_target = 0.0
	tilt_target = Vector3.ZERO
	if is_static:
		return
	if on_rails():                                    # 車輪還卡在鐵軌上：只往旁邊歪一點，不會車頭插進地裡
		tilt_target.z = 0.03 if randf() < 0.5 else -0.03
		return
	tilt_target = Vector3(randf_range(-0.14, 0.14), 0, randf_range(-0.14, 0.14))
	if is_player:
		drop_target = 1.15
	elif data.get("air", false) or data.get("hover", false):          # 飛機與漂浮型：機腹貼到地面為止
		drop_target = body_height() - Wreckage.rest(self)
	elif data.get("biped", false):
		drop_target = 2.4
	else:
		drop_target = 0.04 if _legs.is_empty() else 1.25

## 在鐵軌上跑的（武裝列車、送葬列車）
func on_rails() -> bool:
	var sp: Dictionary = data.get("sp", {}) if data.get("sp") is Dictionary else {}
	return kind == "r" or sp.get("mv", "") == "rail"

## 車體離地的高度
func body_height() -> float:
	return fly_height if fly_height >= 0.0 else float(data.get("bodyH", 0.0))

## 掉落的速度（每秒幾公尺）與掉到現在還離地多高：墜落的飛行單位用
func fall_speed() -> float:
	return _drop_vel

func air_height() -> float:
	return maxf(0.0, body_height() - _drop)

## 砲塔被炸飛：之後的轉向、俯仰不再動它（它已經是地上的碎片了）
func lose_turret() -> void:
	_tur = null
	_arm = null

## 擊毀或墜落後，車體掉到底了沒
func grounded() -> bool:
	return _drop >= drop_target - 0.05

## 把單位放到地圖上，腳直接站在各自的落腳點
func place(x: float, z: float, facing: float) -> void:
	pos = Vector3(x, Gfx.height(x, z), z)
	yaw = facing
	aim_yaw = facing
	# 側射砲廓（規格表有 wing）的翼牆在模型的 -x；砲口朝 +x（西）打的那幾座翼牆會跑到陸側，所以整座左右鏡像（照舊版 emplace.js）
	var sp: Dictionary = data.get("sp", {}) if data.get("sp") is Dictionary else {}
	mirrored = bool(sp.get("wing", false)) and sin(facing) > 0.0
	if _body:
		_body.scale.x = -1.0 if mirrored else 1.0
	_plant()
	last_pos = pos
	_pose(0.0)
	set_process(not is_static)

static var prof_usec := 0          # 開發用（--prof）：所有單位自己的每幀更新總共花了多久

func _process(dt: float) -> void:
	var _t0 := Time.get_ticks_usec()
	_tick(dt)
	prof_usec += Time.get_ticks_usec() - _t0

func _tick(dt: float) -> void:
	_time += dt
	# 位置由操控它的程式更新（座機：battle/player_control.gd；敵方：battle/ai/enemy_ai.gd），因為移動完要先做擋路判定
	if riding() and vel.length() < 0.1:        # 搭在登陸艇上被載著走：不邁步，腳跟著甲板走
		_plant()
	else:
		_walk(dt)
	_pose(dt)
	if battery and alive:
		battery.step(dt)
	if _wheels and alive:
		_wheels.step(pos, yaw)
	var flashing := false
	for k in parts:                # 中彈閃白很快退掉
		var p: Part = parts[k]
		for m in p.materials:
			var h: float = m.get_shader_parameter("hit")
			if h > 0.0:
				flashing = true
				m.set_shader_parameter("hit", maxf(0.0, h - dt * 9.0))
	if is_static and not flashing and burn <= 0.0 and absf(_drop - drop_target) < 0.01:
		set_process(false)         # 固定工事沒事做就不必每幀更新；被打到時 wake() 會叫醒

func riding() -> bool:
	return floor_at.is_valid()

func _ground(x: float, z: float) -> float:
	return floor_at.call(x, z) if riding() else Gfx.height(x, z)

## 每隻腳都放到車體目前位置下該踩的地方
func _plant() -> void:
	for l in _legs:
		l.foot = _home(l)
		l.yaw = yaw
		l.t = 1.0

## 固定工事平常不更新，中彈或被擊毀時叫醒它
func wake() -> void:
	set_process(true)

## 殘骸悶燒時每 0.12 秒要冒一次煙；回傳這一幀該不該冒
func burn_tick(dt: float) -> bool:
	if burn <= 0.0:
		return false
	_burn_tick += dt
	if _burn_tick < 0.12:
		return false
	_burn_tick = 0.0
	burn -= 0.12
	return true

## 這條腿在車體目前位置下該踩的地方
func _home(l: Leg) -> Vector3:
	var p := pos - vel * _behind + Vector3(l.home.x, 0.0, l.home.z).rotated(Vector3.UP, yaw)
	p.y = _ground(p.x, p.z)
	return p

## 跨一步要多久：走得快，步頻就跟著變快，腳才不會落後到腿拉不住（一條腿踩著的時候，其他幾組要輪流跨完）
func _step_seconds() -> float:
	var speed := vel.length()
	if speed < 0.5 or _leg_groups < 2:
		return step_time
	return clampf(_leg_room * STRIDE / (speed * (_leg_groups - 1)), 0.07, step_time)

## 步態切成不超過 1/60 秒的小步算：掉到每秒十幾幀時，一幀走的距離就超過短腿的餘裕，整幀算一次腳會跟不上。
## 每一小步都用車體「當時」的位置（_behind＝離這一幀結束還有幾秒）
func _walk(dt: float) -> void:
	if _legs.is_empty():
		return
	var n := clampi(ceili(dt * 60.0 - 0.01), 1, 12)
	for i in n:
		_behind = dt * (1.0 - float(i + 1) / n)
		_gait(dt / n)
	_behind = 0.0

## 落腳：踩著的腳離該踩的地方太遠就跨一步。雙足一次只動一條腿，多足同一組的腿一起動。
func _gait(dt: float) -> void:
	var moving_grp := -1
	var moving_t := 0.0
	var seconds := _step_seconds()
	var lead := (vel * maxf(0.2 if is_player else 0.24, seconds * 0.6)).limit_length(_leg_room * 0.8)   # 往前進方向多踩一點
	for l in _legs:
		if l.part and not l.part.alive:
			continue
		if l.t >= 1.0:
			continue
		l.t = minf(1.0, l.t + dt / seconds)
		if l.t < 1.0:
			moving_grp = l.grp
			moving_t = maxf(moving_t, l.t)
		var e := l.t * l.t * (3.0 - 2.0 * l.t)
		var to := _home(l) + lead
		to.y = _ground(to.x, to.z)
		l.to = to
		l.foot = l.from.lerp(to, e)
		l.foot.y += sin(l.t * PI) * step_lift
		l.yaw = rotate_toward(l.yaw, yaw, dt * 6.0)
		if l.t >= 1.0:
			_bob = -0.11
			stepped.emit(l.foot, l.yaw)
	var threshold := 0.22
	if vel.length() > 0.3:
		threshold = minf(0.55 if is_player else 0.7, _leg_room * 0.5)   # 腿短的（蜘蛛型）要早一點跨
	var ahead := Vector2(vel.x, vel.z).normalized() if vel.length() > 0.3 else Vector2.ZERO
	var best: Leg = null
	if not mobile:
		return
	for l in _legs:
		if l.t < 1.0 or (l.part and not l.part.alive):
			continue
		var h := _home(l)
		var lag := Vector2(h.x - l.foot.x, h.z - l.foot.z)
		lag -= ahead * minf(0.0, lag.dot(ahead))      # 踩在前面的不算落後：不然剛落地的腳會馬上又被選去跨，另一組永遠輪不到
		l.off = lag.length() + absf(angle_difference(yaw, l.yaw)) * 0.5
		# 同一組的腿要一起跨；那組已經跨到一半才想加入的不行，不然會一條接一條，另一組一直等
		if l.off > threshold and (moving_grp < 0 or (not is_player and l.grp == moving_grp and moving_t < 0.35)):
			threshold = l.off
			best = l
	if best == null:
		return
	for l in _legs:
		if l == best or (not is_player and l.grp == best.grp and l.t >= 1.0 and l.off > 0.25):
			l.from = l.foot
			l.t = 0.0

## 是不是順著坡面貼地走的地面載具（戰車、驅逐車、卡車、半履帶機車等；不含固定工事、雙足／多足、飛行器、列車與站在登陸艇上的）
func _ground_vehicle() -> bool:
	return not is_static and not is_player and _legs.is_empty() and not data.get("air", false) and not data.get("hover", false) and kind != "r" and not riding()

## 把「順著坡面傾斜」扣掉的變換（世界座標）：敵人命中螢幕用，那個畫面照主人定案的樣子畫，車身不跟著地面歪（ui/damage_view.gd）
func unslope() -> Transform3D:
	if _body == null or _slope == Vector2.ZERO:
		return Transform3D.IDENTITY
	var up := (_body.get_parent() as Node3D).global_transform
	var level := Transform3D(Basis.from_euler(_body.rotation - Vector3(_slope.x, 0.0, _slope.y)).scaled_local(_body.scale), _body.position)
	return up * level * _body.global_transform.affine_inverse()

## 身體高度、前傾、砲塔與火砲角度，再解出每條腿的關節
func _pose(dt: float) -> void:
	var on_slope := _ground_vehicle()
	if dt > 0.0:
		pos.y = _ground(pos.x, pos.z) if riding() else lerpf(pos.y, Gfx.height(pos.x, pos.z), minf(1.0, dt * (18.0 if on_slope else 6.0)))
	if on_slope:
		var span := 1.1 if data.get("fod", false) else 1.8
		var span_w := 0.65 if data.get("fod", false) else 1.1
		var fx := sin(yaw)
		var fz := cos(yaw)
		var rx := cos(yaw)
		var rz := -sin(yaw)
		var hf := Gfx.height(pos.x + fx * span, pos.z + fz * span)
		var hb := Gfx.height(pos.x - fx * span, pos.z - fz * span)
		var hpx := Gfx.height(pos.x + rx * span_w, pos.z + rz * span_w)
		var hnx := Gfx.height(pos.x - rx * span_w, pos.z - rz * span_w)
		var want_slope := Vector2(
			clampf(-atan2(hf - hb, 2.0 * span), -0.55, 0.55),
			clampf(atan2(hpx - hnx, 2.0 * span_w), -0.45, 0.45)
		)
		_slope = want_slope if dt <= 0.0 else _slope.lerp(want_slope, minf(1.0, dt * 10.0))
	else:
		_slope = Vector2.ZERO
	_bob *= exp(-dt * 7.0)
	recoil *= exp(-dt * 6.0)
	if _drop < drop_target:        # 擊毀後車體往下掉
		_drop_vel += 9.0 * dt
		_drop = minf(drop_target, _drop + _drop_vel * dt)
		if _drop >= drop_target:
			if _drop_vel > 1.5 and drop_target > 1.0 and not data.get("air", false):
				fell.emit()
			_drop_vel = 0.0
	_tilt = _tilt.lerp(tilt_target, minf(1.0, dt * 5.0))
	var stride := 0.0
	for l in _legs:
		if l.t < 1.0:
			stride = maxf(stride, l.t)
	_root.position = pos
	_root.rotation.y = yaw
	if _body:
		_body.position.y = body_height()
		if not is_static:
			_body.position.y += -_drop + _bob + sin(stride * PI) * 0.09
			if alive:
				_body.position.y += sin(_time * 2.0) * 0.015 + sin(_time * 31.0) * 0.006
		var fwd := vel.x * sin(yaw) + vel.z * cos(yaw)
		_lean = lerpf(_lean, fwd * lean_rate, minf(1.0, dt * 4.0))
		var kick := angle_difference(yaw, aim_yaw)
		_body.rotation = Vector3.ZERO if is_static and not riding() else Vector3(      # 列車車廂也是「固定」的，但要順著鐵軌的坡度俯仰
			_slope.x + _tilt.x + _lean - recoil * 0.07 * cos(kick), 0.0, _slope.y + _tilt.z + recoil * 0.07 * sin(kick))
	if _tur:
		_tur.rotation.y = angle_difference(yaw, aim_yaw) * (-1.0 if mirrored else 1.0)
	if _arm:
		_arm.rotation.x = -pitch
	for l in _legs:
		if l.part and not l.part.alive:
			continue
		var lift := sin(l.t * PI) if l.t < 1.0 else 0.0
		l.solve((_body if _body else _root).global_transform * l.hip, yaw, is_player, lift * 0.5 if is_player else 0.0)
