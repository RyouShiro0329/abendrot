class_name Repair
extends RefCounted
## 座機的損壞與維修（主人 2026-12-26 定案，參考《戰車世界》與《戰爭雷霆》手機版，見 docs/DESIGN.md「座機維修」）。
## 損壞分級：手臂與腿的耐久低於 70% 開始變差、低於 35% 明顯變差、歸零就停擺（part.gd 的 down）。扣多少在下面的表。
## 自動應急：停擺的部位過幾秒自己恢復到 35%，不用按、可以移動。
## 停車大修：按「維修」鍵（一定要停下來），手臂與腿同時修到全滿，免費、不限次數；修理中再按一次用掉一份備件：快很多，並修回車體 25%。
##   移動就中斷，修好的部位保留、修到一半的重來；正在修的那隻手臂不能開火。車體只能靠備件修（天賦「戰場損管」照舊）。
## 備件：基本 2 份，維修背包 +3（天賦「損管長」+4），攜帶「搶修備件」+2；敵方重型車輛的殘骸可以各拆 1 份（彈藥殉爆的整台燒毀，拆不出東西）；空投維修箱補滿。
## 裝甲板與背部掛載會被打飛，只有在空投維修箱旁邊大修才裝得回來。
## 由 player_control.gd 每幀呼叫 step()；按鍵是 press()；介面（ui/hud.gd）讀 shown()、working、left()、report()。
## 回基地的維修帳單在 battle/repair_bill.gd。

const WORN := 0.7
const BAD := 0.35
## 各級（正常、變差、明顯變差、停擺）的倍率
const RELOAD := [1.0, 1.15, 1.35, 1.35]         # 主砲與火箭莢艙的裝填時間
const SPREAD := [1.0, 1.2, 1.5, 1.5]            # 主砲散布
const RATE := [1.0, 1.2, 1.5, 1.5]              # 機砲兩發之間的時間
const LIMP := [0.0, 0.15, 0.4, 1.5]             # 每條腿減速：乘上配備算出來的跛腳減速（loadout.gd 的 lame，標準腿 30%）
const PATCH := {"leg": 8.0, "gat": 12.0, "rkt": 12.0, "can": 15.0}      # 停擺後幾秒自動恢復
const FULL := {"leg": 20.0, "gat": 22.0, "rkt": 22.0, "can": 25.0, "refit": 15.0}      # 大修一個完全停擺的部位要幾秒；refit＝裝回脫落的部位
const QUICK := 0.35              # 用了備件，時間剩幾成
const HULL_TIME := 8.0           # 一份備件修車體要幾秒
const HULL_SHARE := 0.25
const BASE := 2                  # 每台座機都帶的備件
const ITEM := 2                  # 任務物資「搶修備件」一件抵幾份
const HEAVY := 400.0             # 車體耐久這麼多以上的車輛，殘骸才拆得出能用的備件
const NEAR := 6.0                # 離殘骸、維修箱多近才算

var pilot: PlayerControl
var unit: Unit
var combat: Combat
var spares := 0
var room := 0                    # 最多放得下幾份備件
var working := false
var quick := false               # 這次大修用了備件
var crate: Node3D                # 旁邊的空投維修箱（battle/support.gd 放的），沒有是 null
var used := 0                    # 用掉幾份（測試與結算看）
var finished := 0                # 大修完成幾次（數據報告）
var _jobs := {}                  # 正在修的部位 → [一共要幾秒, 修了幾秒, 開始時是不是停擺]
var _hull_left := 0.0            # 車體還要修幾秒
var _lock := 0.0                 # 剛按下去的這段時間不收第二次，免得連點兩下就用掉備件
var _pack := 0                   # 維修背包裝了幾份
var _pack_on := false
var _stripped := {}              # 拆過的殘骸
var _tick := 0.0

func setup(p: PlayerControl) -> void:
	pilot = p
	unit = p.unit
	combat = p.combat
	_pack = (4 if Progress.has("aY") else 3) if p.back == "rep" else 0
	_pack_on = _pack > 0
	room = BASE + _pack + (ITEM if p.carried == "repair" else 0)
	spares = room

# ───────────── 損壞分級 ─────────────

## 0 正常、1 變差、2 明顯變差、3 停擺或已經脫落
static func level(p: Part) -> int:
	if p == null or not p.works():
		return 3
	var f := p.ratio()
	return 0 if f >= WORN else (1 if f >= BAD - 0.0001 else 2)

## 腿的狀況讓速度剩幾成
func pace() -> float:
	var k := 1.0
	for key: String in unit.parts:
		var p: Part = unit.parts[key]
		if p.kind == "leg":
			k -= float(LIMP[level(p)]) * float(pilot.stats.lame)
	return maxf(0.12, k)

## 這個部位修得了嗎（手臂與腿；車體、裝甲板、背部不算）
func _fixable(p: Part) -> bool:
	return p.alive and (p.kind == "leg" or weapon(p) != "")

## 這個部位是哪種武器（can、gat、rkt），不是手臂回傳空字串
func weapon(p: Part) -> String:
	for s in pilot.slots:
		if s.part == p:
			return s.kind
	return ""

func _type(p: Part) -> String:
	return "leg" if p.kind == "leg" else weapon(p)

## 天賦「損管長」：應急與大修都快 25%；「快拆工具架」：大修再快 25%
func _haste(patching: bool) -> float:
	return (0.75 if Progress.has("aY") else 1.0) * (0.75 if not patching and pilot.mod.sup == "tools" else 1.0)

## 停擺的部位還要幾秒自動恢復
func patch_left(p: Part) -> float:
	return maxf(0.0, float(PATCH[_type(p)]) * _haste(true) - p.fix)

# ───────────── 大修 ─────────────

## 修好一個部位要幾秒（還沒算備件）：完全停擺是表上的時間，只壞一點也要四成
func time_of(p: Part) -> float:
	if not p.alive:
		return float(FULL.refit) * _haste(false)
	return float(FULL[_type(p)]) * (0.4 + 0.6 * (1.0 - (0.0 if p.down else p.ratio()))) * _haste(false)

## 脫落的裝甲板與背部掛載
func lost() -> Array[Part]:
	var out: Array[Part] = []
	for key: String in unit.parts:
		var p: Part = unit.parts[key]
		if not p.alive and not p.main and p.torn:
			out.append(p)
	return out

## 維修箱就在旁邊
func at_crate() -> bool:
	return crate != null and is_instance_valid(crate) and unit.pos.distance_to(crate.position) < NEAR

## 有沒有東西值得修（決定「維修」鍵出不出現）
func needed() -> bool:
	for key: String in unit.parts:
		var p: Part = unit.parts[key]
		if _fixable(p) and level(p) > 0:
			return true
	return _hull_worn() and spares > 0 or at_crate() and not lost().is_empty()

func _hull_worn() -> bool:
	return unit.hull().ratio() < WORN

func shown() -> bool:
	return unit.alive and (working or needed())

func _still() -> bool:
	return unit.vel.length() <= 1.2 and pilot.controls.move().length() <= 0.1

func _say(text: String, style := "y") -> void:
	combat.noted.emit(unit.pos + Vector3(0, 4, 0), text, style)

## 按下「維修」鍵：沒在修就開始；修理中再按＝用一份備件
func press() -> void:
	if not unit.alive or _lock > 0.0:
		return
	if working:
		if quick:
			return
		if spares > 0:
			_use_spare()
		else:
			_say("沒有備件了", "g")
		return
	if not needed():
		return
	if not _still():
		_say("停下來才能維修", "g")
		return
	_jobs.clear()
	for key: String in unit.parts:
		var p: Part = unit.parts[key]
		if _fixable(p) and (p.down or p.ratio() < 0.999):
			_jobs[p] = [time_of(p), 0.0, p.down]
	if at_crate():
		for p in lost():
			_jobs[p] = [time_of(p), 0.0, false]
	working = true
	quick = false
	_hull_left = 0.0
	_lock = 0.6
	if _jobs.is_empty():             # 只有車體受傷：直接用備件
		_use_spare()
	else:
		_say("維修中，別移動")

func _use_spare() -> void:
	spares -= 1
	used += 1
	quick = true
	_hull_left = HULL_TIME * _haste(false)
	_lock = 0.6
	_say("動用備件　剩 %d 份" % spares)

## 正在修這個部位（修手臂的時候那隻手不能開火）
func busy(p: Part) -> bool:
	return working and _jobs.has(p)

## 這次大修還要幾秒
func left() -> float:
	var t := _hull_left
	for p: Part in _jobs:
		t = maxf(t, (float(_jobs[p][0]) - float(_jobs[p][1])) * (QUICK if quick else 1.0))
	return t

## 還沒開始時，按下去要幾秒（免費修）
func estimate() -> float:
	var t := 0.0
	for key: String in unit.parts:
		var p: Part = unit.parts[key]
		if _fixable(p) and (p.down or p.ratio() < 0.999):
			t = maxf(t, time_of(p))
	return t if t > 0.0 else HULL_TIME * _haste(false)

func stop(text: String, style := "r") -> void:
	working = false
	quick = false
	_jobs.clear()
	_hull_left = 0.0
	_say(text, style)

func step(dt: float) -> void:
	_lock -= dt
	_patch(dt)
	_supplies()
	if not working:
		return
	if not _still():
		stop("維修中斷")
		return
	if _hull_left > 0.0:
		var t := minf(dt, _hull_left)
		_hull_left -= t
		var hull := unit.hull()
		hull.hp = minf(hull.max_hp, hull.hp + hull.max_hp * (0.32 if Progress.has("a5") else HULL_SHARE) * t / (HULL_TIME * _haste(false)))
	for p: Part in _jobs.keys():
		var j: Array = _jobs[p]
		if p.down and not j[2]:          # 修到一半被打到停擺：重來
			j[0] = time_of(p)
			j[1] = 0.0
			j[2] = true
		j[1] = float(j[1]) + dt / (QUICK if quick else 1.0)
		if float(j[1]) < float(j[0]):
			continue
		_jobs.erase(p)
		if p.alive:
			p.mend(1.0)
		else:
			combat.refit(p)
		_say(p.label + " 修復")
		Sound.i.tone(420, 560, 0.12, 0.05, "triangle")
	_weld(dt)
	if _jobs.is_empty() and _hull_left <= 0.0:
		stop("維修完成", "y")
		finished += 1
		Sound.i.tone(520, 780, 0.25, 0.05, "triangle")

## 修理的樣子：每半秒在其中一個部位濺一點焊接火花
func _weld(dt: float) -> void:
	_tick -= dt
	if _tick > 0.0:
		return
	_tick = 0.5
	var where: Part = _jobs.keys().pick_random() if not _jobs.is_empty() else unit.hull()
	var at := where.center() if where.alive else unit.hull().center()
	pilot.fx.sparks(at, 4, Vector3.UP, 4.0)
	Sound.i.tone(randf_range(900, 1300), 700, 0.05, 0.02, "square")

## 自動應急
func _patch(dt: float) -> void:
	for key: String in unit.parts:
		var p: Part = unit.parts[key]
		if not p.down or not p.alive:
			continue
		p.fix += dt
		if patch_left(p) <= 0.0:
			p.mend(BAD)
			_say(p.label + " 應急修復")
			Sound.i.tone(360, 480, 0.12, 0.05, "triangle")

## 背包被打掉就少了裡面的備件；靠近重型車輛的殘骸拆備件
func _supplies() -> void:
	if _pack > 0:
		var pack: Part = unit.parts.get("pack")
		var on := pack != null and pack.alive
		if on != _pack_on:
			_pack_on = on
			room += _pack if on else -_pack
			if on:                       # 只有維修箱裝得回背包，箱子裡就有備件
				spares = room
			elif spares > room:
				spares = room
				_say("維修背包被打掉　備件剩 %d 份" % spares, "r")
	if spares >= room:
		return
	for w in combat.wrecks:
		if is_instance_valid(w) and not _stripped.has(w) and strippable(w) and w.pos.distance_to(unit.pos) < NEAR:
			_stripped[w] = true
			spares += 1
			_say("拆下備件　%d 份" % spares)
			Sound.i.tone(300, 420, 0.12, 0.05, "square")
			if spares >= room:
				return

## 這具殘骸拆不拆得出備件：重型車輛、而且沒有殉爆才有（碉堡、砲位、建築、飛機、輕型車輛沒有能用的零件）
static func strippable(w: Unit) -> bool:
	return not w.burnt and not w.is_static and not "eyj".contains(w.kind) and not w.data.get("air", false) and w.hull() != null and w.hull().max_hp >= HEAVY

## 走到空投維修箱旁邊：備件補滿（一個箱子一次）。回傳箱子用完了沒有：還有脫落的部位要裝就留著
func take_crate(c: Node3D) -> bool:
	var torn := not lost().is_empty()
	if crate != c:
		crate = c
		spares = room
		combat.announced.emit("維修箱：備件補滿 %d 份" % spares + ("　停在旁邊按「維修」裝回脫落的部位" if torn else ""))
	if torn:
		return false
	crate = null
	return true

## 沒用完的任務物資：至少還剩一整件的份才算沒用到，帶回庫存
func unused_item() -> String:
	return "" if pilot.carried == "repair" and spares < ITEM else pilot.carried

# ───────────── 給介面看的 ─────────────

## 長按座機受損圖看到的清單：［文字, 等級］。沒有損壞就是空的
func report() -> Array:
	var out := []
	for s in pilot.slots:
		if s.part:
			var lv := level(s.part)
			var cost := "" if lv == 0 or lv == 3 else ("射速 -%d%%" % roundi((1.0 - 1.0 / float(RATE[lv])) * 100.0) if s.kind == "gat" else "裝填 +%d%%" % roundi((float(RELOAD[lv]) - 1.0) * 100.0) + ("、散布 +%d%%" % roundi((float(SPREAD[lv]) - 1.0) * 100.0) if s.kind == "can" else ""))
			_line(out, s.part, lv, cost)
	for key: String in unit.parts:
		var p: Part = unit.parts[key]
		if p.kind == "leg":
			var lv := level(p)
			_line(out, p, lv, "速度 -%d%%" % roundi(float(LIMP[lv]) * float(pilot.stats.lame) * 100.0) if lv > 0 else "")
	for p in lost():
		out.append([p.label + "　脫落　要空投維修箱", 3])
	return out

func _line(out: Array, p: Part, lv: int, cost: String) -> void:
	if not p.alive or (lv == 0 and p.ratio() > 0.995):
		return
	if p.down:
		out.append(["%s　停擺　%d 秒後應急%s" % [p.label, ceili(patch_left(p)), "　" + cost if cost != "" else ""], 3])
	else:
		out.append(["%s　%d%%%s" % [p.label, roundi(p.ratio() * 100.0), "　" + cost if cost != "" else ""], lv])
