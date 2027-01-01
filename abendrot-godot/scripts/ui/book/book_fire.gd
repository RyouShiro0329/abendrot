class_name BookFire
extends RefCounted
## 百科的開火示範怎麼播：每件武器照自己的節奏打，彈頭照戰場的樣子飛出去、落地。每一台有哪些武器在 book_arms.gd，什麼時候開火由 book_demo.gd 決定。
## 砲口特效、彈道、落地、聲音都叫戰場用的那一份（fx/gunfire.gd、fx/beam.gd），所以和實戰看到的一樣；這裡的彈頭只是畫面，不會打到東西。

## 一件武器。開火展示時每件武器各跑各的節奏（主人 2026-12-23：主砲和機槍射速一樣、音效一樣、一直瘋狂開火——原本是所有砲口共用一個節奏）
class Weapon:
	var muzzles: Array[Node3D] = []
	var kind := "gun"
	var gap := 4.0               # 每發間隔
	var count := 1               # 一串幾發
	var rest := 0.0              # 兩串之間停多久
	var first := 0.6             # 按下開火後多久打第一發
	var tier := Gunfire.MEDIUM   # 口徑等級
	var lob := "how"             # 曲射砲的種類
	var hull := false            # 固定在車體上的：只沿車頭方向打
	var big := false
	var timer := 0.6
	var left := 0
	var next := 0
	var shots := 0               # 這次展示打了幾發（測試用）
	var hot := 0.0               # 光束砲還要照多久
	var far := 0.0               # 座機的噴火器噴多遠（0＝敵方那種）
	var rack := false            # 座機的多管火箭：聲音和飛彈不同
	var moves: NodePath          # 開火會動的零件：霰彈砲的轉輪、打樁機的鋼樁

const SWEEP := 2.2               # 光束砲掃幾秒

var stage: BookStage
var unit: Unit
var weapons: Array[Weapon] = []
var _rounds: Array[Dictionary] = []      # 飛行中的彈頭
var _raise := 0.0                        # 發射架抬起多少（0 放平、1 抬到發射角度）
var _open := 0.0                         # 彈艙門開了多少
var _hold := 0.0                         # 剛打完，砲管再停幾秒才放下

func arm(u: Unit) -> void:
	unit = u
	weapons.clear()
	for r in _rounds:                      # 上一台打出去、還沒落地的
		_gone(r)
	_rounds.clear()
	_raise = 0.0
	for facts: Dictionary in BookArms.of(u):
		var w := Weapon.new()
		for path: NodePath in facts.muz:
			var n := u.get_node_or_null(path) as Node3D
			if n and not w.muzzles.has(n):
				w.muzzles.append(n)
		for key: String in facts:
			if key != "muz":
				w.set(key, facts[key])
		if not w.muzzles.is_empty():
			weapons.append(w)

## 每件武器從頭開始算自己的節奏
func reset() -> void:
	for w in weapons:
		w.left = 0
		w.timer = w.first
		w.shots = 0
		w.hot = 0.0
		if w.rack:
			RocketRack.show(unit, RocketRack.TUBES)

func step(dt: float) -> void:
	for w in weapons:
		w.timer -= dt
		if w.rack and w.shots % RocketRack.TUBES == 0 and w.timer < 1.0 and w.timer + dt >= 1.0:      # 24 支打完，下一輪開打前裝滿
			RocketRack.show(unit, RocketRack.TUBES)
		if w.kind == "rail" or w.kind == "beam":
			_charge(w, dt)
		if w.timer > 0.0:
			continue
		if BookArms.ARC.has(w.kind) and not _laid():      # 砲管還沒抬到位：等它
			w.timer = 0.0
			continue
		var m := w.muzzles[w.next % w.muzzles.size()]
		w.next += 1
		if not is_instance_valid(m) or not m.is_inside_tree():
			w.timer = 1.0
			continue
		if unit.battery and unit.battery.index_of(m) >= 0:      # Dreizack ：這一根還沒裝好就等它
			if not unit.battery.ready(unit.battery.index_of(m)):
				w.next -= 1
				w.timer = 0.1
				continue
			unit.battery.fire(unit.battery.index_of(m))
		_shoot(w, m)
		w.shots += 1
		w.left = (w.left if w.left > 0 else w.count) - 1
		w.timer = w.gap if w.left > 0 or w.count == 1 else w.rest

## 曲射砲、火箭框抬到位了嗎
func _laid() -> bool:
	return GunLay.up(unit) and (not unit.data.get("rkF") is Array or _raise >= 1.0)

## 現在該不該把砲管抬著：快打下一發了、一輪還沒打完、剛打完還沒放下
func raised() -> bool:
	for w in weapons:
		if BookArms.ARC.has(w.kind) and (w.left > 0 or w.timer < GunLay.seconds(unit) + 1.0):
			return true
	return _hold > 0.0

## 往哪個方向打：曲射的沿著砲管；其他的看砲塔（或車體）的方位與俯仰
func _aim(w: Weapon, m: Node3D) -> Vector3:
	if BookArms.ARC.has(w.kind):
		return GunLay.bore(m)
	var yaw := unit.yaw if w.hull else unit.aim_yaw
	var pitch := 0.0 if w.hull else unit.pitch
	if unit.battery:             # Dreizack 的散布看射控機匣、感測圓頂還在不在（units/triple_gun.gd）
		var off := unit.battery.spread()
		yaw += randf_range(-off, off)
		pitch += randf_range(-off, off)
	return Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))

func _shoot(w: Weapon, m: Node3D) -> void:
	var at := m.global_position
	var dir := _aim(w, m)
	if BookArms.ARC.has(w.kind):
		_hold = GunLay.HOLD
	var fx := stage.fx
	match w.kind:
		"flame":                   # 噴火：一道往前噴的火舌
			if w.far > 0.0:
				CloseArms.stream(fx, at, dir, w.far, false, w.gap)
				if w.left % 5 == 0:
					Sound.i.burner(at, w.left == 0)
				return
			for i in 3:
				fx.fire(at + dir * randf_range(1.0, 9.0) + Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.5), randf_range(-0.4, 0.4)), randf_range(0.5, 1.1))
		"scatter":                 # 霰彈砲：九顆鋼珠散開，轉輪轉一格
			Gunfire.fire(fx, at, dir, w.tier)
			Sound.i.shotgun(at)
			unit.recoil = 0.6
			for i in int(Arsenal.CLOSE.sct.pellets):
				var k := float(Arsenal.CLOSE.sct.sp)
				_rounds.append({"look": "shot", "p": at, "v": (dir + Vector3(randf_range(-k, k), randf_range(-k, k), randf_range(-k, k))).normalized() * float(Arsenal.CLOSE.sct.v), "t": 0.6, "tier": Gunfire.AUTO})
			var drum := unit.get_node_or_null(w.moves) as Node3D
			if drum:
				drum.create_tween().tween_property(drum, "rotation:z", drum.rotation.z + TAU / 6.0, 0.15)
		"ram":                     # 打樁機：鋼樁推出去，再慢慢收回來
			Gunfire.fire(fx, at - dir * 1.4, dir, w.tier)
			Sound.i.ram(at)
			unit.recoil = 1.0
			var stake := unit.get_node_or_null(w.moves) as Node3D
			if stake:
				var t := stake.create_tween()
				t.tween_property(stake, "position:z", 1.15, 0.04)
				t.tween_interval(0.3)
				t.tween_property(stake, "position:z", 0.0, 0.8)
		"bomb":                    # 投彈：沒有火光，帶著飛機的速度往下掉
			_rounds.append({"look": "bomb", "p": at, "v": Vector3(dir.x, 0, dir.z).normalized() * 5.0, "t": 0.0, "node": FallingBomb.drop(unit, w.next - 1, fx.get_parent())})
		"crate":                   # 空投：補給托盤掛著降落傘慢慢落地（模型和戰場同一份，battle/support.gd）
			var node := Support.pallet()
			fx.get_parent().add_child(node)
			node.position = at
			_rounds.append({"look": "crate", "t": 0.0, "node": node})
		"salvo":
			if w.rack:             # 從還裝著的那一管出去；24 支打完，下一輪重新裝滿
				var n := RocketRack.TUBES - 1 - w.shots % RocketRack.TUBES
				at = m.to_global(RocketRack.tube(n))
				RocketRack.show(unit, n)
			Gunfire.rocket(fx, at, dir)
			if w.rack:
				Sound.i.rack(at)
			else:
				Sound.i.missile(at)
			_rounds.append({"look": "rocket", "p": at, "v": dir * 40.0, "t": 0.0, "size": 0.9})
		"missile":                 # 大型導彈：整枚從架上飛走，架子放下來再裝一枚
			Gunfire.lob(fx, at, dir, "how")
			Sound.i.missile(at)
			Sound.i.artillery(at, 1.3)
			_rounds.append({"look": "rocket", "p": at, "v": dir * 40.0, "t": 0.0, "size": 2.0})
		"lob":
			Gunfire.lob(fx, at, dir, w.lob)
			if w.lob == "mort":
				Sound.i.cannon(at, 0.7)
			else:
				Sound.i.artillery(at, 1.6)
				unit.recoil = 1.5
			_rounds.append({"look": "shell", "p": at, "v": dir * 45.0, "t": 0.0, "size": 1.0})
		"rail":
			Beam.rail(fx, at, dir, 60.0)
			Sound.i.cannon(at, 1.8)
			unit.recoil = 2.0
		"beam":
			w.hot = SWEEP
		_:
			shoot(at, dir, w.tier, true, w.gap)
			if w.tier >= Gunfire.LIGHT and not unit.data.get("air", false):
				unit.recoil = [0.0, 0.0, 0.9, 1.1, 1.5][w.tier]

## 一發直射的砲彈、子彈：砲口的火、聲音、曳光。loud＝要不要出聲（軍艦上十幾座一起打，book_ally.gd）
func shoot(at: Vector3, dir: Vector3, tier: int, loud := true, gap := 0.1) -> void:
	Gunfire.fire(stage.fx, at, dir, tier)
	if loud:
		Gunfire.sound(at, tier, unit.is_player, gap)
	_rounds.append({"look": "shot", "p": at, "v": dir * (110.0 if tier >= Gunfire.LIGHT else 75.0), "t": 0.0, "tier": tier})

## 軌道砲、光束砲：發射前砲口聚光；光束砲照著的時候左右橫掃
func _charge(w: Weapon, dt: float) -> void:
	var m := w.muzzles[0]
	if not m.is_inside_tree():
		return
	if w.hot > 0.0:
		w.hot -= dt
		var side := unit.yaw + sin((1.0 - w.hot / SWEEP) * PI * 2.0) * 0.3
		Beam.ray(stage.fx, m.global_position, m.global_position + Vector3(sin(side), -0.09, cos(side)) * 30.0, dt)
	elif w.timer < w.first:
		Beam.glow(stage.fx, m.global_position, (0.3 if w.kind == "rail" else 0.2) + (w.first - w.timer) * 0.25, dt)
		if w.kind == "rail" and (int(w.timer * 10.0) % 2 == 1 or w.timer < 0.6):
			Beam.laser(stage.fx, m.global_position, m.global_position + _aim(w, m) * 40.0, dt)

## 飛行中的彈頭：樣子和戰場同一份
func fly(dt: float) -> void:
	var keep: Array[Dictionary] = []
	var fx := stage.fx
	for r: Dictionary in _rounds:
		if r.look == "crate":
			if _sink(r, dt):
				keep.append(r)
			continue
		var v: Vector3 = r.v
		v.y -= (Arsenal.GRAVITY if r.look == "shot" else 9.8) * dt
		r.v = v
		r.p += v * dt
		r.t += dt
		var p: Vector3 = r.p
		var ground := Gfx.height(p.x, p.z)
		if p.y < ground:
			p.y = ground + 0.1
			match r.look:
				"shot":
					Gunfire.ground(fx, p, v.normalized(), int(r.tier))
				_:
					fx.boom(p, 1.2)
			_gone(r)
			continue
		if r.t > (4.0 if r.look == "bomb" else 1.4):
			_gone(r)
			continue
		var step := v.length() * dt
		match r.look:
			"shot":
				Gunfire.trace(fx, p, v.normalized(), step, dt, int(r.tier))
			"shell":
				Gunfire.shell_trail(fx, p, v, step)
			"bomb":
				if is_instance_valid(r.node):
					(r.node as FallingBomb).fly(p, v, dt)
			"rocket":
				Gunfire.rocket_trail(fx, p, v.normalized(), step, dt)
		keep.append(r)
	_rounds = keep

## 掛著降落傘的托盤：等速往下，吊著慢慢晃；落地收掉傘，箱子再留幾秒。回傳還在不在
func _sink(r: Dictionary, dt: float) -> bool:
	var node := r.node as Node3D
	r.t += dt
	if r.t > 5.5 or not is_instance_valid(node):
		_gone(r)
		return false
	var ground := Gfx.height(node.position.x, node.position.z)
	node.position.y = maxf(ground, node.position.y - 4.0 * dt)
	node.rotation.z = sin(node.position.y * 0.5) * 0.08 if node.position.y > ground else 0.0
	var chute := node.get_node_or_null("chute") as Node3D
	if chute:
		Support.unfurl(chute, dt)
	if chute and node.position.y <= ground:
		chute.queue_free()
		Sound.i.play("crate", 0.8, 1.0, node.position)
	return true

## 落地、飛出畫面：有模型的（炸彈）收掉
func _gone(r: Dictionary) -> void:
	if r.get("node") != null and is_instance_valid(r.node):
		r.node.queue_free()

## 彈艙：快投彈了才開門，投一枚少一枚；投完關門，下一次投彈前又掛滿（和戰場的 battle/support_plane.gd 同一套）
func _bay(dt: float, firing: bool) -> void:
	var w := weapons[0]
	var rack: Array = unit.data.rack
	var gone := 0
	if firing and w.left > 0:
		gone = w.count - w.left
	elif firing and w.shots > 0 and w.timer > 1.5:
		gone = rack.size()
	for i in rack.size():
		(unit.get_node(rack[i]) as Node3D).visible = i >= gone
	_open = move_toward(_open, 1.0 if firing and (w.left > 0 or w.timer < 1.4 or w.timer > w.rest - 0.5 and w.shots > 0) else 0.0, dt / 0.9)
	var of := {}
	for key: String in ["bayL", "bayR", "bayL2", "bayR2"]:
		var leaf := unit.find_child(key, true, false)
		if leaf:
			of[key] = leaf
	SupportPlane.doors(of, _open)

## 要先抬起來才打得出去的：火箭框（輓歌）、導彈豎起架（導彈車）、列車砲的砲身。firing＝正在播開火。榴彈砲那種砲塔上的砲管在 book_demo.gd 的 _aim
func pose(dt: float, firing: bool) -> void:
	_hold -= dt
	var bombs := FallingBomb.carried(unit)
	if bombs:                              # 丟掉了掛架就空著，下一次投彈前才又掛上
		bombs.visible = not firing or weapons.all(func(w: Weapon) -> bool: return w.kind != "bomb" or w.left == 0 and (w.shots == 0 or w.timer < 1.5))
	if unit.data.has("rack"):
		_bay(dt, firing)
	var frames: Array = unit.data.rkF if unit.data.get("rkF") is Array else []
	var erector: Variant = unit.data.get("ersG")
	var gun := unit.parts.get("gun") as Part if Spec.of(unit).get("blast", false) else null
	if frames.is_empty() and not erector is NodePath and gun == null:
		return
	var loaded := true
	if erector is NodePath and not weapons.is_empty():      # 打出去之後放下來，裝好下一枚（最後 5 秒）才再豎起
		var w := weapons[0]
		loaded = w.shots == 0 or w.timer < 5.0
		var missile := unit.parts.get("msl") as Part
		if missile:
			for mesh in missile.meshes:
				mesh.visible = w.shots == 0 or w.timer < 5.4 or not firing
	_raise = move_toward(_raise, 1.0 if firing and loaded else 0.0, dt * (0.22 if erector is NodePath else 0.5))
	if not frames.is_empty():
		GunLay.frames(unit, _raise)
	if erector is NodePath:
		(unit.get_node(erector) as Node3D).rotation.x = -1.2 * _raise
	if gun:
		(gun.meshes[0].get_parent() as Node3D).rotation.x = -RailGun.LAY * _raise
