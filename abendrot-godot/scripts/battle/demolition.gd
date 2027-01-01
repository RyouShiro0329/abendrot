class_name Demolition
extends RefCounted
## 貼牆爆破（主人 2026-12-26 同意的方案）：碉堡、砲廓這種目標硬打很耗彈藥，走到旁邊裝炸藥直接炸毀。
## 停在固定工事或建築的牆邊 REACH 公尺內會出現「爆破」鍵；按一下開始裝，TIME 秒，一移動就中斷（不扣炸藥）；
## 裝好後 FUSE 秒引爆，目標直接炸毀，DANGER 公尺內不分敵我都會受傷，所以裝完要退開。
## 有射口的砲廓，砲還在的時候不能從正面裝：那裡就是砲口前面。繞到側面或背後。
## 每次出擊帶 ROOM 份，空投彈藥箱補滿（battle/support.gd）。裝的時候武器不能開火（player_control.gd 的 usable）。
## 由 player_control.gd 每幀呼叫 step()；介面（ui/hud.gd）讀 shown()、working、left_time()、fuse()、target()。

const ROOM := 12
const REACH := 6.0
const TIME := 3.0
const FUSE := 8.0
const BEAT := 0.5               # 倒數幾秒響一下，拍子固定到爆炸為止（主人 2026-12-28：「不用故意提速」）
const DANGER := 15.0
const BLAST := 170.0             # 炸藥的爆風傷害（最近的地方），越遠越小，裝甲會抵掉一部分
const FRONT := 0.9               # 射口正面左右各幾弧度（約 52 度）不能裝
const NAME := "炸藥"

class Charge:
	var unit: Unit
	var at := Vector3.ZERO
	var fuse := FUSE
	var node: Node3D

var pilot: PlayerControl
var unit: Unit
var combat: Combat
var left := ROOM
var working := false
var _on: Unit                    # 正在裝的目標
var _done := 0.0
var _beep := 0.0
var _live: Array[Charge] = []    # 裝好、正在倒數的
var _near: Unit                  # 旁邊裝得到的目標
var _look := 0.0
var _boxes := {}                 # 單位 → 外殼範圍（相對單位本身）

func setup(p: PlayerControl) -> void:
	pilot = p
	unit = p.unit
	combat = p.combat

# ───────────── 目標 ─────────────

## 炸得掉的：固定的工事、砲位與建築。卡車載的高射砲會跑，不算
static func accepts(u: Unit) -> bool:
	return u.alive and not u.is_player and (u.is_static or (u.kind != "" and "gkqyoj".contains(u.kind))) and str(u.data.get("eid", "")) != "opel"

## 離目標外殼多遠（公尺，水平距離）
func gap(u: Unit) -> float:
	if not _boxes.has(u):
		var box := AABB()
		var to_root := (u.get_node(u.data.root) as Node3D).global_transform.affine_inverse()
		for m in u.hull().meshes:
			if is_instance_valid(m) and m.is_inside_tree():
				var b := to_root * m.global_transform * m.get_aabb()
				box = b if box.size == Vector3.ZERO else box.merge(b)
		_boxes[u] = box
	var b: AABB = _boxes[u]
	var t := (u.get_node(u.data.root) as Node3D).global_transform
	var p := t.affine_inverse() * unit.pos
	var q := t * p.clamp(b.position, b.end)
	return Vector2(q.x - unit.pos.x, q.z - unit.pos.z).length()

## 座機在這座砲廓的射口正面，而且裡面的砲還在
func in_front(u: Unit) -> bool:
	if not Spec.casemate(u) or not Spec.armed(u, 0):
		return false
	var f := (u.get_node(u.data.root) as Node3D).global_transform.basis.z
	return absf(angle_difference(atan2(f.x, f.z), atan2(unit.pos.x - u.pos.x, unit.pos.z - u.pos.z))) < FRONT

func _mined(u: Unit) -> bool:
	return _live.any(func(c: Charge) -> bool: return c.unit == u)

## 旁邊裝得到的目標（最近的一座），沒有是 null
func target() -> Unit:
	return _near if _near != null and is_instance_valid(_near) and _near.alive else null

func _find() -> void:
	_near = null
	var best := REACH
	for u in combat.units:
		if accepts(u) and u.pos.distance_to(unit.pos) < 60.0 and not _mined(u):
			var d := gap(u)
			if d < best:
				best = d
				_near = u

# ───────────── 按鍵 ─────────────

func shown() -> bool:
	return unit.alive and (working or fuse() > 0.0 or target() != null)

func _still() -> bool:
	return unit.vel.length() <= 1.2 and pilot.controls.move().length() <= 0.1

func _say(text: String, style := "y") -> void:
	combat.noted.emit(unit.pos + Vector3(0, 4, 0), text, style)

func press() -> void:
	var u := target()
	if not unit.alive or working or u == null:
		return
	if left <= 0:
		_say("炸藥用完了　空投彈藥箱可以補", "g")
	elif in_front(u):
		_say("正面是射口　繞到側面或背後裝", "g")
	elif pilot.repair.working:
		_say("維修中，修完再裝", "g")
	elif not _still():
		_say("停下來才能裝炸藥", "g")
	else:
		working = true
		_on = u
		_done = 0.0
		_say("安裝炸藥，別移動")
		Sound.i.hold("tap", 0.3)

## 還要幾秒裝好
func left_time() -> float:
	return maxf(0.0, TIME - _done)

## 最快引爆的那一份還有幾秒；沒有在倒數、或人已經離得夠遠就是 0
func fuse() -> float:
	var t := 0.0
	for c in _live:
		if c.at.distance_to(unit.pos) < DANGER + 5.0 and (t <= 0.0 or c.fuse < t):
			t = c.fuse
	return t

func refill(share := 1.0) -> void:
	left = mini(ROOM, left + ceili(ROOM * share))

# ───────────── 每幀 ─────────────

func step(dt: float) -> void:
	_burn(dt)
	_look -= dt
	if _look <= 0.0:
		_look = 0.25
		_find()
	if not working:
		return
	if not is_instance_valid(_on) or not _on.alive:
		working = false
		Sound.i.release()
		return
	if not _still() or not unit.alive:
		working = false
		Sound.i.release()
		_say("中斷　炸藥沒有用掉", "r")
		return
	_done += dt
	if _done >= TIME:
		working = false
		_place(_on)

func _place(u: Unit) -> void:
	left -= 1
	combat.stats.fired(NAME)
	var c := Charge.new()
	c.unit = u
	c.at = _wall(u)
	c.node = Support.crate()
	c.node.scale = Vector3.ONE * 0.35         # 同一種木箱的小號
	c.node.position = c.at
	pilot.battle.view.world.add_child(c.node)
	if u.riding():                       # 會走會轉的（列車砲）：炸藥黏在車上跟著走
		c.node.reparent(u.get_node(u.data.root))
	_live.append(c)
	_near = null
	combat.announced.emit("炸藥裝好　%d 秒後引爆，退開 %d 公尺" % [roundi(FUSE), roundi(DANGER)])
	Sound.i.play("latch", 0.35)

## 炸藥貼在哪：從座機往目標打一條射線，碰到牆的地方；底下不能懸空也不能埋進土裡
func _wall(u: Unit) -> Vector3:
	var from := unit.pos + Vector3(0, 1.2, 0)
	var to := Vector3(u.pos.x, from.y, u.pos.z)
	var hit := unit.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Gfx.HIT_UNIT, unit.hit_rids))
	var at := unit.pos + (to - from).normalized() * minf(2.5, from.distance_to(to))
	if not hit.is_empty() and (hit.collider as Object).has_meta("part") and ((hit.collider as Object).get_meta("part") as Part).unit == u:
		at = (hit.position as Vector3) - (to - from).normalized() * 0.35
	at.y = Gfx.height(at.x, at.z) + 0.05
	return at

func _burn(dt: float) -> void:
	if _live.is_empty():
		_beep = 0.0
		return
	_beep -= dt
	var tick := _beep <= 0.0
	if tick:
		_beep += BEAT
	for c in _live.duplicate():
		c.fuse -= dt
		c.at = c.node.global_position
		if tick:
			pilot.fx.dot(c.at + Vector3(0, 0.9, 0), Vector3.ZERO, 0.45, Color(1, 0.2, 0.12), 0.1, 1).fade = false
			Sound.i.play("tick", 0.5, 1.0, c.at)
		if c.fuse <= 0.0:
			_live.erase(c)
			_blow(c)

func _blow(c: Charge) -> void:
	c.node.queue_free()
	var at := c.at + Vector3(0, 0.8, 0)
	pilot.fx.boom(at, 2.6)
	pilot.fx.splinter(at, 26, Color(0.6, 0.58, 0.54), 9.0, 0.3)
	combat.shaken.emit(clampf(1.2 - at.distance_to(unit.pos) / 60.0, 0.1, 1.0))
	var u := c.unit
	if is_instance_valid(u) and u.alive:
		combat.stats.landed(NAME)
		combat.stats.dealt(NAME, maxf(0.0, u.hull().hp))
		u.wake()
		u.struck = u.pos - at
		combat.hit.emit(u)
		combat.kill(u, true)
	elif is_instance_valid(u) and Bunkers.stands(u):      # 倒數的時候關鍵機構先被打掉：失去戰力但還站著的建築，照樣炸垮
		u.wake()
		u.struck = u.pos - at
		combat.cave_in(u)
	for v: Unit in combat.units.duplicate():
		if v != u and v.alive and v.pos.distance_to(at) < DANGER + 8.0:
			combat.splash(v, at, DANGER, BLAST, null, NAME)
	if unit.alive:
		combat.splash(unit, at, DANGER, BLAST, null, "自己的炸藥")
