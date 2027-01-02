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
	var out := 0.0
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
			out = maxf(out, s.loader.reach())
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
	say(out > 0.99, "送彈橋伸出去接上彈夾", "%.2f" % out)
	await wait(2)
	say(is_zero_approx(s.loader.reach()), "補完送彈橋收回來", "")
	if s.loader is ClipFeed:
		_whole()

## 整套裝填機構（T-048）：每一發都真的有位置，從彈鼓一路走到砲膛，不會憑空出現或消失
func _whole() -> void:
	var l := s.loader as ClipFeed
	var was := [l.clip, l.refill_t]
	l.refill_t = -1.0
	var held := func() -> int: return l.cells.filter(func(n: Node3D) -> bool: return n.visible).size() + int(l.chambered) + int(l.on_tray.visible)
	var wrong := []
	for n in range(l.clip_max, -1, -1):
		l.clip = n
		l.step(0.0001, 20)
		if held.call() != n:
			wrong.append("%d 發，機構裡有 %d 發" % [n, held.call()])
	say(wrong.is_empty(), "轉輪加砲膛裡的砲彈＝彈夾剩幾發", str(wrong))
	# 連打到空再補滿：逐格看砲彈走的路
	l.clip = l.clip_max
	l.step(2.0, 20)
	var cd := float(w.cd)
	var jump := 0.0
	var ram := 0
	var fed := 0
	var gap := 0.0
	var at := {}
	var out := 0
	for n in l.clip_max:
		l.on_fire(20, cd)
		for i in roundi(cd / 0.02):
			if l.clip == 0 and i * 0.02 > 1.0:      # 打空以後的補彈另外看
				break
			out += int(l.step(0.02, 20))
			ram += int(l.on_tray.visible and not at.has("t"))
			jump = maxf(jump, _moved(at, "t", l.on_tray))
		if l.clip > 0 and not l.chambered:
			wrong.append("剩 %d 發，下一發沒進砲膛" % l.clip)
	say(ram == l.clip_max - 1 and out == l.clip_max and wrong.is_empty(), "每打一發：退一個空彈殼、托盤送一發進砲膛", "送 %d 次、退 %d 個 %s" % [ram, out, wrong])
	while l.refill_t >= 0.0:
		var n := l.filled
		var from := l.moving.global_position
		l.step(0.02, 20)
		me._process(0.0)                            # 讓砲管回平、往外滑照這一格的樣子擺好
		if l.filled > n:                            # 放進轉輪了：接手的那一格要在同一個位置，下一發重新從彈鼓算起
			fed += 1
			gap = maxf(gap, from.distance_to(l.cells[l._cell(0) if not (l.dry and fed == 1) else l._cell(3)].global_position))
			at.erase("m")
			continue
		jump = maxf(jump, maxf(_moved(at, "m", l.moving), _moved(at, "t", l.on_tray)))
	say(fed == l.clip_max and l.chambered and held.call() == l.clip_max, "補彈：彈鼓一發一發送過去，補完砲膛和轉輪都有彈", "送 %d 發、機構裡 %d 發" % [fed, held.call()])
	say(gap < 0.06, "送到的位置就是轉輪那一格", "最多差 %.3f 公尺" % gap)
	say(jump < 0.12, "砲彈一路連續移動，不會瞬間跳位置", "0.02 秒最多 %.2f 公尺" % jump)
	l.clip = was[0]
	l.refill_t = was[1]

## 看得見的時候，這一格比上一格移動多遠；看不見就忘掉
func _moved(at: Dictionary, k: String, n: Node3D) -> float:
	if not n.visible:
		at.erase(k)
		return 0.0
	var d: float = n.position.distance_to(at.get(k, n.position))
	at[k] = n.position
	return d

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
