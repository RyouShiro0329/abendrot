extends "res://tests/battle_case.gd"
# 各國主砲（T-025：17 磅砲、85mm、7.5cm L/70）的彈夾與自動供彈，真的開火打。
# 數值在 battle/arsenal.gd 的 T025，動作在 units/t025_loader.gd，開火在 battle/player_control.gd 的 _load_clip。
# --mod=armR:c17p,armL:can 左手也是主砲（彈種不互相影響）；--mod=armR:c85z／c75p,armL:gat。用法見 battle_case.gd，開場參數寫在 run_all.sh。

var me: Unit
var pilot: PlayerControl
var s: PlayerControl.Slot
var w: Dictionary

func cases() -> void:
	bt._ended = true
	Progress.talents = []
	me = bt.player
	pilot = bt.pilot
	for u: Unit in bt.combat.units.duplicate():
		bt.combat.units.erase(u)
	s = pilot.slots[0]
	if s.loader == null:
		say(false, "右手是各國主砲", "")
		return
	w = Arsenal.T025[s.t025]
	_model()
	await _clip()
	await _refill()
	await _ammo()
	await _stall()
	if pilot.slots[1].kind == "can":
		await _pair()

## 扣著扳機等到打出一發或時間到，回傳等了幾秒（沒打出去是 -1）
func _shot(limit := 15.0) -> float:
	var was := s.ammo
	for i in roundi(limit * 30.0):
		s.want = 1.0
		await wait(1)
		if s.ammo < was:
			s.want = 0.0
			return i / 30.0
	s.want = 0.0
	return -1.0

func _model() -> void:
	var gun := me.get_node(me.data.arm).get_node("T025Gun") as Node3D
	var twice := 0
	for mi: MeshInstance3D in me.find_children("*", "MeshInstance3D", true, false):
		if mi.name != "Ident" and mi.get_children().filter(func(c: Node) -> bool: return c is MeshInstance3D).size() != 1:
			twice += 1
	say(twice == 0, "每個零件只畫一次", "重複的有 %d 個" % twice)
	var old := me.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.mesh and m.mesh.resource_path.get_file() in ["p_cannon.res", "p_barrel.res"])
	say(old.size() == (0 if pilot.slots[1].kind != "can" else 4), "右手原本的砲拆乾淨了，不會看不見卻擋子彈", "%d" % old.size())
	say(s.part.meshes[0].get_parent() == gun and s.part.center().distance_to(gun.global_position) < 3.0, "右臂的部位換成新的砲", "")
	say(me.slide.kinds[-1] == s.t025, "避開大腿的距離用這門砲自己量的", str(me.slide.kinds[-1]))
	var brl := gun.get_node("p_b" + s.loader.pfx) as MeshInstance3D
	var tip := (brl.global_transform * brl.mesh.get_aabb()).end.z
	say(absf(s.muzzle.global_position.distance_to(gun.global_position) - Vector2(brl.mesh.get_aabb().end.z, 1.42).length()) < 0.1, "砲口在砲管最前端", "%.2f" % tip)

func _clip() -> void:
	say(s.ammo == 24 and s.loader.clip == int(w.clip), "帶 24 發、彈夾 %d 發" % w.clip, "%d、%d" % [s.ammo, s.loader.clip])
	await _shot()
	var gaps := []
	for i in int(w.clip) - 1:
		gaps.append(await _shot())
	var ok := gaps.all(func(g: float) -> bool: return absf(g - float(w.cd)) < 0.15)
	say(ok, "彈夾裡每 %.1f 秒一發" % w.cd, str(gaps))
	say(s.ammo == 24 - int(w.clip) and s.loader.is_refilling(), "打空就停射、開始補彈", "剩 %d" % s.ammo)

func _refill() -> void:
	var left := me.slide.nodes.filter(func(n: Array) -> bool: return n[1] == 1)[0][0] as Node3D
	var gun := s.muzzle.get_parent() as Node3D
	var out := s.loader.bridge.position.x
	var took := 0.0
	var tilt := 99.0
	var aimed := 99.0
	var was := s.ammo
	var full := 0
	for i in 400:
		s.want = 1.0                          # 一直按著也不准打
		await wait(1)
		me.pitch = 0.4                        # 左手抬高瞄準中
		me._process(0.0)
		if s.loader.is_refilling():
			was = mini(was, s.ammo)
			took += 1.0 / 30.0
			out = minf(out, s.loader.bridge.position.x)
			if s.loader.refill_left() > s.loader.refill_time() * 0.4 and s.loader.refill_left() < s.loader.refill_time() * 0.6:
				tilt = absf(asin(clampf((gun.global_basis.z.normalized()).y, -1, 1)))
				aimed = asin(clampf(left.global_basis.z.normalized().y, -1, 1))
		else:
			full = s.loader.clip + 24 - int(w.clip) - s.ammo      # 補滿的那一格扳機還按著，會馬上打出一發，加回來
			break
	say(absf(took - float(w.clip_cd)) < 0.3, "%.1f 秒補滿" % w.clip_cd, "%.1f 秒" % took)
	say(was == 24 - int(w.clip) and full == int(w.clip), "補彈中打不出去，補完彈夾是滿的", "剩 %d、彈夾 %d" % [was, full])
	say(tilt < 0.12, "補彈時右邊的砲回平", "仰角 %.2f" % tilt)
	say(aimed > 0.25, "左手的武器照樣瞄準，不會被拉下來", "仰角 %.2f" % aimed)
	if pilot.slots[1].kind == "gat":
		var rotor: Node3D = pilot.slots[1].rotor
		var was_z := rotor.rotation.z
		for i in 30:
			pilot.slots[1].want = 1.0
			await wait(1)
		say(absf(rotor.rotation.z - was_z) > 1.0, "左手機砲的砲管照樣會轉", "%.1f 弧度" % (rotor.rotation.z - was_z))
	say(out < T025Loader.bridge_travel(s.t025).y + 0.01, "過渡橋伸出去接上彈夾", "%.2f" % out)
	await wait(2)
	say(is_equal_approx(s.loader.bridge.position.x, T025Loader.bridge_travel(s.t025).x), "補完過渡橋收回來", "")
	if T025Loader.SEALED.has(s.t025):
		_sealed()

## 砲彈包在裝甲裡的砲：觀察孔裡亮幾顆要和彈夾對得上，補彈門、拋殼門會開也會關
func _sealed() -> void:
	var l := s.loader
	var lit := func() -> int: return l.seen.filter(func(n: Node3D) -> bool: return n.visible).size()
	var was := [l.clip, l.refill_t, l.small_t]
	var wrong := []
	for n in range(l.clip_max, 0, -1):
		l.clip = n
		l._show_rounds(0.0)
		if lit.call() != n:
			wrong.append("%d 發亮 %d 顆" % [n, lit.call()])
	say(l.seen.size() == l.clip_max and wrong.is_empty(), "觀察孔亮幾顆＝彈夾剩幾發", str(wrong))
	l.clip = 0
	l.refill_t = -1.0
	l.start_refill(20)
	l.step(l.refill_time() * 0.5, 20)
	var half: int = lit.call()
	var up := l.gate.position.y
	l.step(l.refill_time() * 0.49, 20)
	say(half > 0 and half < l.clip_max and lit.call() == l.clip_max and up > 0.2 and l.gate.position.y < 0.01, "補彈時補彈門打開、彈底一顆一顆補回來，補完關上", "一半時 %d 顆、門開 %.2f" % [half, up])
	l.refill_t = -1.0
	l._pose_small(0.3)
	var open := l.door.rotation.x
	l._reset_small()
	say(open > 1.0 and l.door.rotation.x == 0.0, "退彈殼時底下的拋殼門打開，退完關上", "%.1f" % open)
	l.clip = was[0]
	l.refill_t = was[1]
	l.small_t = was[2]
	l._show_rounds(0.0)

func _ammo() -> void:
	s.ammo = 3
	s.shells = {"ap": 3, "he": 0, "apds": 0}
	pilot.resupply(1.0)
	say(s.ammo == 24 and int(s.shells.ap) == 24 and int(s.shells.he) + int(s.shells.apds) == 0, "補給補滿 24 發，不會塞進打不出去的彈種", str(s.shells))
	say(pilot.store_target() == null, "滿的時候不會浪費任務物資的彈箱", "")
	s.ammo = 1
	s.shells.ap = 1
	s.loader.clip = 1
	s.cooldown = 0.0
	await _shot()
	await seconds(1.0)
	say(s.ammo == 0 and not s.loader.is_refilling() and (await _shot(3.0)) < 0.0, "全部打完就停，不會一直補空氣", "剩 %d" % s.ammo)
	pilot.resupply(1.0)
	await seconds(float(w.clip_cd) + 1.0)
	say(s.loader.clip == int(w.clip), "打光之後拿到補給，會自己裝滿彈夾", "%d" % s.loader.clip)

## 手臂停擺：裝填停住，修好再接著裝
func _stall() -> void:
	s.loader.clip = 0
	await wait(20)
	var was := s.loader.refill_left()
	s.part.down = true
	s.part.hp = 0.0
	await wait(20)
	say(is_equal_approx(s.loader.refill_left(), was), "手臂停擺時補彈也停住", "")
	s.part.mend(1.0)
	await seconds(float(w.clip_cd) + 0.5)
	say(s.loader.clip == int(w.clip), "修好之後接著補完", "%d" % s.loader.clip)

## 左手也是主砲、換成高爆彈：右手照打自己的穿甲彈
func _pair() -> void:
	var l: PlayerControl.Slot = pilot.slots[1]
	l.shells = {"ap": 10, "he": 10, "apds": 0}
	l.ammo = 20
	pilot.shell = "ap"
	pilot.cycle_shell()
	say(pilot.shell == "he" and l.cooldown > 0.5, "左手換成高爆彈", pilot.shell)
	s.cooldown = 0.0
	var was := int(s.shells.ap)
	var t := await _shot(3.0)
	say(t >= 0.0 and int(s.shells.ap) == was - 1, "右手不受影響，照樣打穿甲彈", "等 %.1f 秒" % t)
	l.shells = {"ap": 0, "he": 10, "apds": 0}
	pilot.shell = "ap"
	await wait(3)
	say(pilot.shell == "he", "左手的穿甲彈打完會自動換，不會被右手的存量卡住", pilot.shell)
