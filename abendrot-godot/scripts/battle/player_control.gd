class_name PlayerControl
extends Node
## 座機操控：移動（含擋路）、車體與砲塔轉向、瞄準、兩臂武器開火。數值照舊版的預設配備。
## 鎖定與部位選擇在 battle/targeting.gd。開火鍵按下就打（最多等 1 秒讓砲塔對準），按著裝好自動接著打；設定成「放開才打」的話放開那一下才打；按住可以拖曳轉鏡頭（自由瞄準時可在設定關掉）。「裝彈」鍵提早補滿彈夾。
## 自由瞄準：不管鎖定，兩臂都打畫面中心對到的那一點（free_point），飛彈追準星對到的部位（free_part）。
## 配備與數值來自 battle/loadout.gd：兩臂武器（主砲、88 長砲、機砲、火箭莢艙；霰彈砲、噴火器、打樁機在 battle/close_arms.gd）、背部（飛彈、曲射砲、多管火箭、維修與彈藥背包）、彈種切換。
## 細部改裝、國籍件與套件的修正：主砲數值在 cannon_stat()，其餘散在用到的地方；資料在 battle/fittings.gd。
## 煙霧彈（smoke 鍵）、任務物資的彈箱（store 鍵，停下來作業 3 秒）、靠近殘骸回收彈藥也在這裡。損壞、停擺與維修（repair 鍵）的規則在 battle/repair.gd。

const SPEED := 5.4

## 一隻手臂上的武器
class Slot:
	var kind := ""               # can 主砲（long＝88 長砲管）、gat 旋轉機砲、rkt 火箭莢艙、sct 霰彈砲、flm 噴火器、pil 打樁機
	var long := false
	var arm := "R"
	var part: Part
	var muzzle: Node3D
	var barrel: Node3D
	var rotor: Node3D
	var side := 1.0              # 右臂 -1、左臂 +1（拋殼方向）
	var cooldown := 0.0
	var recoil := 0.0
	var spin := 0.0
	var ammo := 0
	var shells := {}             # 主砲各彈種剩幾發
	var want := 0.0              # 按一下開火的指令保留多久
	var salvo := 0               # 火箭莢艙這一輪還剩幾發
	var salvo_tick := 0.0
	var salvo_at := Vector3.ZERO
	var heavy := false           # 武器超過手臂承重：散布 ×1.6、裝填 ×1.15
	var reload := 0.0            # 這一發的裝填時間（準星旁的裝填倒數用）
	var drum := 0                # 霰彈砲轉輪裡還有幾發
	var idle := 0.0              # 霰彈砲停火多久了；打樁機搆不到的提示說過了沒（放開前只說一次）
	var t025 := ""               # T-025 兩段式自動供彈主砲代號（c17p / c85z / c75p）
	var loader: T025Loader       # T-025 動畫與 4/6/6 彈夾控制器

var battle: Node                 # battle.gd
var unit: Unit
var controls: TouchControls
var rig: CameraRig
var shots: Shots
var rockets: Rockets
var fx: Fx
var map: GameMap
var combat: Combat
var loadout: Loadout
var stats := {}                  # loadout.derive() 的結果
var slots: Array[Slot] = []
var shell := "ap"
var hints := MoveHints.new()
var targeting := Targeting.new()
var repair := Repair.new()
var demolition := Demolition.new()    # 貼牆爆破
var close := CloseArms.new()     # 近距離的三種手臂武器
# 背部：msl 飛彈、how 曲射砲、mrl 多管火箭、rep 維修背包（多帶備件）、amm 彈藥背包、空字串＝沒有
var back := ""
var back_ammo := 0
var back_cooldown := 0.0
var back_charge := 0.0           # 背包使用中的倒數
var _back_salvo := 0
var _back_tick := 0.0
var _back_at := Vector3.ZERO
var _back_home: Part
var _back_want := false
var _back_total := 0.0          # 這次裝填或作業一共要幾秒（畫進度用）
var _back_max := 0
var _racked := -1                  # 多管火箭的模型現在露出幾支
var _era := 0
var _gat_count := 0
var mod := {}                    # 這次出擊的配備（loadout.mod 的副本；側裙網破了只改這一份）
var kf := {}                     # 國籍件與套件的倍率（stats.k）
var recoil := 0.0                # 主砲連續開火累積的後座（每發 +1，上限 4，每秒退 1.4），會讓散布變大
var smoke_left := 0              # 煙霧彈還剩幾次
var carried := ""                # 帶出來的任務物資：repair（多 2 份備件）、L、R 彈箱、空字串
var store_charge := 0.0          # 任務物資作業中的倒數
var _salvaged := {}              # 回收過的殘骸
var free_point := Vector3.ZERO   # 自由瞄準：畫面中心對到的點
var free_part: Part              # 自由瞄準：準星對到的敵方部位
## 瞄準（主人 2026-12-22：參考《戰車世界》）。縮圈：bloom 是散布的倍數，站穩不動、砲塔不轉時慢慢縮回 1（最準）；
## 走路、轉砲塔、開火會把它撐大。穿深指示：pen_hint 是這一發打準星對到的地方會不會擊穿。準星由 ui/hud.gd 照這幾個值畫。
const AIM_TIME := 1.7            # 從最大縮到最準大約要幾秒（立體測距儀、射擊訓練會縮短）
const BLOOM_MOVE := 1.3          # 全速行走時散布多幾倍（1.3＝變成 2.3 倍）
const BLOOM_TURN := 0.7          # 砲塔全速轉動時多幾倍
const BLOOM_SHOT := 1.2          # 主砲每開一發多幾倍
const BLOOM_NEW := 1.3           # 鎖定換到另一個目標：重新量距離、標定，先撐大再縮回來（德系套件只撐大一半）
## 站在斜坡上主砲散布變大：四公尺內高低差超過 SLOPE_FREE 公尺才開始算，每多一公尺 +50%，最多 +50%（地圖上八成五的地方不受影響）
const SLOPE_FREE := 0.35
const SLOPE_SPREAD := 0.5
## 鎖定射擊的前置量是估出來的（主人 2026-12-25：鎖定模式的散布調整得合理一點）：砲彈飛到之前目標橫向移動幾公尺，就乘上這個比例當成誤差，加進散布。
## 目標停著不動就沒有誤差；機砲看得到曳光、邊打邊修，誤差比主砲小；「火控計算機」（天賦 f5）把誤差降到三分之一
const LEAD_ERROR := {"can": 0.25, "gat": 0.12}
const LEAD_ERROR_MAX := 1.5      # 誤差最多幾公尺（飛機飛太快，不設上限的話準圈會大到沒有意義）
var bloom := 1.0
var scan := 1.0                  # 小地圖揭露範圍的倍率（光學觀測、紅外線探照燈）
var aim_now := Vector3.ZERO      # 這一幀的瞄準點
var pen_hint := 0                # 0＝準星沒有對到敵方部位，1＝會擊穿，2＝不一定，3＝會跳彈，4＝角度太斜、打不穿，5＝無法擊穿
var pen_wall := false            # 準星對到的是混凝土、沙包、建築的牆（battle/pierce.gd）
var blocked_at := Vector3.INF    # 鎖定時彈道會先撞到東西：撞在哪裡（INF＝打得到）。準星的「被擋住」用
var _prev_aim_yaw := 0.0
var _prev_foe: Unit
var _block_tick := 0.0
var _block_last := Vector3.INF

func setup() -> void:
	stats = loadout.derive()
	mod = loadout.mod.duplicate()
	kf = stats.k
	scan = (1.4 if Progress.has("m3") else 1.0) * (1.2 if mod.fc == "ir" else 1.0)
	combat.player_loud = float(stats.loud)
	combat.player_mesh = 40.0 if mod.skirt == "mesh" else 0.0
	combat.player_kit_hp = float(kf.kitHp) if Supply.kit_on else 0.0
	combat.player_rack = 0.03 if mod.breech == "rack" else 0.08
	combat.player_rkt = float(kf.rkt)
	combat.fitting_lost.connect(_on_fitting_lost)
	smoke_left = 2 if mod.sup == "smoke" else 0
	for d: Dictionary in unit.data.get("slots", []):
		var s := Slot.new()
		s.kind = str(d.get("w", ""))
		s.long = bool(d.get("l", false))
		s.t025 = str(d.get("t025", ""))
		s.arm = str(d.get("side", "R"))
		s.part = unit.parts.get(str(d.get("key", "")))
		s.muzzle = unit.get_node_or_null(d.get("muz", ^"")) if d.get("muz") is NodePath else null
		s.barrel = unit.get_node_or_null(d.get("barrel", ^"")) if d.get("barrel") is NodePath else null
		for key: String in ["rot", "drum"]:
			if d.get(key) is NodePath:
				s.rotor = unit.get_node_or_null(d[key])
		s.side = -1.0 if s.arm == "R" else 1.0
		s.heavy = bool(stats.arm_heavy[s.arm])
		if s.t025 != "" and Arsenal.T025.has(s.t025):
			s.loader = T025Loader.fit(unit)
		_fill(s)
		slots.append(s)
	for k in ["ap", "he", "apds"]:
		if shells_left(k) > 0:
			shell = k
			break
	if unit.data.get("muzP") is Dictionary:
		back = "msl"
		back_ammo = 18 if Progress.has("s3") else 12
	elif unit.data.get("muzH") is NodePath:
		back = "how"
		back_ammo = 14 if Progress.has("s3") else 10
	elif unit.data.get("muzR") is NodePath:
		back = "mrl"
		back_ammo = 32 if Progress.has("s3") else 24
	elif unit.parts.has("pack"):
		back = str(loadout.mod.back)
		back_ammo = 2
	_back_max = back_ammo
	repair.setup(self)
	demolition.setup(self)
	close.setup(self)
	_era = 3 if Progress.has("aX") else 0
	combat.player_era = _era
	targeting.auto = bool(Game.settings.get("lk", true))
	targeting.combat = combat
	targeting.ai = battle.ai
	controls.button_up.connect(_on_button_up)
	controls.button_down.connect(_on_button_down)
	controls.aimed.connect(func(d: Vector2): if not rig.free or Game.settings.get("fire_look", true): rig.aim_drag(d, targeting.foe != null))
	controls.tapped.connect(tap)
	controls.pinched.connect(rig.pinch)
	controls.wheeled.connect(rig.wheel)

## 側裙網破了：這場剩下的時間就沒有了（舊版還會把配備改回不裝，下一場要重新選）。英系套件被打掉：只剩速度懲罰，回基地才修好
func _on_fitting_lost(what: String) -> void:
	if what == "mesh":
		mod.skirt = "none"
		loadout.mod.skirt = "none"
		loadout.save()
	elif what == "kit":
		Supply.kit_on = false
		Supply.save()
		kf = Fittings.factors(mod, false)
		combat.player_rkt = 1.0

## 主砲這一發的數值（照舊版 canStat）：散布、裝填、穿深、傷害、彈速、爆風
func cannon_stat(s: Slot) -> Dictionary:
	var sh: Dictionary = Arsenal.T025[s.t025] if s.t025 != "" and Arsenal.T025.has(s.t025) else Arsenal.SHELLS[shell]
	var moving := unit.vel.length() > 1.0
	var boost := Progress.has("f2")
	var sp := float(sh.sp) * (0.8 if Progress.has("f3") else 1.0) * (0.6 if moving and Progress.has("m2") else 1.0) * (0.8 if s.long else 1.0) * (1.6 if s.heavy else 1.0)
	sp *= (1.05 if mod.muz == "flash" else 1.0) * (0.9 if mod.fc == "stereo" and not moving else 1.0) * float(kf.sp) * (float(kf.mvSp) if moving else 1.0)
	sp *= (0.95 if Progress.has("m5") and targeting.foe else 1.0) * (1.0 + recoil * (0.03 if mod.muz == "brake" else 0.04) * float(kf.rcl)) * (1.15 if combat.clock < combat.player_smoke_until else 1.0)
	var p := unit.pos                  # 站在斜坡上散布變大；瑞系套件把變大的部分減輕
	var tilt := absf(Gfx.height(p.x + 2.0, p.z) - Gfx.height(p.x - 2.0, p.z)) + absf(Gfx.height(p.x, p.z + 2.0) - Gfx.height(p.x, p.z - 2.0))
	sp *= 1.0 + clampf(tilt - SLOPE_FREE, 0.0, 1.0) * SLOPE_SPREAD * float(kf.slope)
	var worn := Repair.level(s.part)    # 手臂受損：散布變大、裝填變慢
	sp *= float(Repair.SPREAD[worn])
	var he := float(sh.get("he", 0.0)) > 0.0
	return {"sp": sp,
		"cd": float(sh.cd) * (0.92 if Progress.has("f1") else 1.0) * (1.35 if s.long else 1.0) * (1.15 if s.heavy else 1.0) * (0.9 if mod.breech == "ram" else 1.0) * (1.05 if mod.breech == "rack" else 1.0) * float(kf.cd) * float(Repair.RELOAD[worn]),
		"pen": (float(sh.pen) + (10.0 if boost else 0.0)) * (1.35 if s.long else 1.0) + float(kf.pen),
		"dmg": float(sh.dmg) * (1.08 if boost else 1.0) * (1.25 if s.long else 1.0) * float(kf.dmg) * (float(kf.heD) if he else 1.0),
		"v": float(sh.v) * (1.3 if s.long else 1.0),
		"he": float(sh.get("he", 0.0)) * float(kf.heD),
		"he_radius": (3.9 if Progress.has("fB") else Arsenal.HE_RADIUS) * float(kf.heR)}

## 這件武器載滿是多少。各國主砲（T-025）只帶穿甲彈，載彈量看那一門，不照 75 短砲的配彈
func full_load(s: Slot) -> Dictionary:
	return {"ap": loadout.capacity(s.t025), "he": 0, "apds": 0} if s.loader else loadout.ammo_for(s.kind, s.long)

## 這一門現在打哪一種彈：T-025 的砲只有穿甲彈，左手的主砲換彈種不影響它
func loaded(s: Slot) -> String:
	return "ap" if s.loader else shell

func _fill(s: Slot) -> void:
	var a := full_load(s)
	if s.kind == "can":
		s.shells = a
		s.ammo = int(a.ap) + int(a.he) + int(a.apds)
	else:
		s.ammo = int(a.n)
		if s.kind == "sct":
			s.drum = mini(int(Arsenal.CLOSE.sct.drum), s.ammo)

## 按住連續打的（放開就停）；其他的按一下打一發
static func holds(kind: String) -> bool:
	return kind == "gat" or kind == "flm"

## 砲彈直直飛出去的（算得出前置量、有沒有被擋住）；火箭、噴火、打樁不是
static func direct(kind: String) -> bool:
	return kind == "can" or kind == "gat" or kind == "sct"

## 能換彈種的主砲合計，這個彈種還剩幾發（T-025 的砲只有自己的穿甲彈，不算進來）
func shells_left(kind: String) -> int:
	var n := 0
	for s in slots:
		if s.kind == "can" and s.loader == null and s.part and s.part.alive:
			n += int(s.shells.get(kind, 0))
	return n

## 換下一種還有彈的彈種
func cycle_shell() -> void:
	var order := ["ap", "he", "apds"]
	for i in range(1, 4):
		var k: String = order[(order.find(shell) + i) % 3]
		if shells_left(k) > 0:
			shell = k
			for s in slots:                # 退掉膛裡的、換上新的：要重新裝填
				if s.kind == "can" and s.loader == null:
					s.reload = reload_time(s)
					s.cooldown = maxf(s.cooldown, s.reload)
			combat.noted.emit(unit.pos + Vector3(0, 4, 0), "換裝 " + str(Arsenal.SHELLS[k].name), "y")
			Sound.i.play("breech", 0.27)
			return

## 給介面用：某隻手臂的按鍵名稱
func button_of(s: Slot) -> String:
	return "armR" if s.arm == "R" else "armL"

## 這隻手臂的開火鍵現在按著、而且按著就算要開火
func _pressing(s: Slot) -> bool:
	var b := button_of(s)
	return controls.is_held(b) and (holds(s.kind) or controls.is_keyed(b) or not TouchControls.fires_on_release())

## 扣扳機的那一下：不能打就說為什麼；能打就等砲塔對準，最多等 1 秒
func _trigger(s: Slot) -> void:
	var at := unit.pos + Vector3(0, 4, 0)
	if not usable(s):
		combat.noted.emit(at, "%s修理中" % ("右臂" if s.arm == "R" else "左臂") if repair.busy(s.part) else "%s停擺　%d 秒後應急" % ["右臂" if s.arm == "R" else "左臂", ceili(repair.patch_left(s.part))], "g")
	elif not holds(s.kind):
		if (s.cooldown > 1.0 or s.salvo > 0) and s.ammo > 0:
			combat.noted.emit(at, "裝填中", "g")
		s.want = 1.0

## 手臂上有沒有彈夾或轉輪（有才出現「裝彈」鍵）
func has_clip() -> bool:
	return slots.any(func(s: Slot) -> bool: return s.part != null and s.part.alive and (s.loader != null or s.kind == "sct"))

func can_reload() -> bool:
	return slots.any(_short)

## 這隻手臂的彈夾或轉輪缺彈，而且現在能補
func _short(s: Slot) -> bool:
	if not usable(s):
		return false
	if s.loader:
		return s.loader.lacking(s.ammo) > 0 and not s.loader.is_refilling()
	return s.kind == "sct" and s.drum > 0 and close.lacking(s) > 0

## 「裝彈」鍵：還沒打空也先補滿，兩手都有就一起補。剩下的砲彈留著，缺幾發補幾發；打空的不用按，會自己補
func reload_clips() -> void:
	for s in slots:
		if not _short(s):
			continue
		if s.loader:
			s.loader.start_refill(s.ammo)
		else:
			close.reload(s)

func _on_button_up(name: String, inside: bool) -> void:
	if unit == null or not unit.alive or (controls.from_key and name.begins_with("arm")):
		return
	for s in slots:
		if name != button_of(s) or s.part == null or not s.part.alive:
			continue
		if not inside:
			if TouchControls.fires_on_release() and controls.is_cancelling(name):
				combat.noted.emit(unit.pos + Vector3(0, 4, 0), "取消射擊", "g")
		elif holds(s.kind):                # 按住連射的：短按補一小段射擊，按住夠久就放開即停
			s.want = 0.0 if s.spin > 0.5 or not usable(s) else 0.21
		elif TouchControls.fires_on_release():
			_trigger(s)
	if not inside:
		return
	if name == "back" and back in ["msl", "how", "mrl"]:
		_back_want = true

func _on_button_down(name: String) -> void:
	if unit == null or not unit.alive:
		return
	if not name.begins_with("arm") and not ["back", "shell"].has(name):      # 武器鍵有自己的聲音
		Sound.i.click()
	if name.begins_with("arm"):            # 按下就打，按著裝填好接著打；選了放開才打的，這一下只是開始瞄準（鍵盤、滑鼠不受影響）
		for s in slots:
			if name == button_of(s) and s.part and s.part.alive and (controls.from_key or holds(s.kind) or not TouchControls.fires_on_release()):
				_trigger(s)
		return
	match name:
		"lock": targeting.toggle_auto(unit, rig.orbit)
		"part": targeting.next_part()
		"target": targeting.next_foe(unit, rig.orbit)
		"shell": cycle_shell()
		"reload": reload_clips()
		"smoke": _smoke()
		"repair": repair.press()
		"charge": demolition.press()
		"back":
			if back == "rep":           # 維修背包：背部鍵等於維修鍵
				repair.press()
			elif back == "amm":         # 彈藥背包：按一下用一份，一直按著也不會接著用第二份
				_back_want = true
		"free": rig.set_free(not rig.free)
		"rng_up": rig.sight_range = minf(rig.sight_range + ScopeReticle.STEP, minf(200.0, floorf(reach() / ScopeReticle.STEP) * ScopeReticle.STEP))
		"rng_dn": rig.sight_range = maxf(Arsenal.ZERO, rig.sight_range - ScopeReticle.STEP)
		"scope": rig.set_scope(not rig.scope)
		"shoulder":
			if rig.free:
				rig.shoulder = -rig.shoulder

## 點一下畫面：點到敵人就鎖定它，點到哪個部位就瞄哪個部位（照舊版 tap：點的位置附近上下左右 12、24 像素都試，手指不必點得很準）。
## 自動鎖定開著也一樣，換過去之後就一直鎖著它，直到擊毀或跑出 170 公尺；離座機 150 公尺以上的鎖不到，會寫出距離。
func tap(at: Vector2) -> bool:
	if unit == null or not unit.alive or battle.hud.map_open or battle.hud.cine != "" or battle.hud.over or battle.hud.asking_evac:
		return false
	var view: PixelView = battle.view
	var space := view.world.get_world_3d().direct_space_state
	var step := 12.0 * maxf(1.0, DisplayServer.screen_get_scale())
	for o: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
		var ray := view.screen_ray(at + o * step)
		var q := PhysicsRayQueryParameters3D.create(ray[0], ray[0] + ray[1] * 260.0, Gfx.HIT_UNIT, unit.hit_rids)
		var hit := space.intersect_ray(q)
		if hit.is_empty() or not (hit.collider as Object).has_meta("part"):
			continue
		var part: Part = (hit.collider as Object).get_meta("part")
		var u := part.unit
		if u == null or u == unit or not u.alive or u.is_player:
			continue
		var far := u.pos.distance_to(unit.pos)
		if far > Targeting.PICK:
			combat.announced.emit("太遠鎖不到　%d 公尺（%d 公尺內）" % [roundi(far), int(Targeting.PICK)])
			return false
		targeting.pick(u, part.key if part.alive else "hull")
		Sound.i.click()
		return true
	return false

## 這隻手臂現在能不能開火：沒有停擺、不是正在修、也不是正在裝炸藥
func usable(s: Slot) -> bool:
	return s.part != null and s.part.works() and not repair.busy(s.part) and not demolition.working

## 裝填秒數：火箭莢艙一輪 6 秒，主砲看彈種與改裝
func reload_time(s: Slot = null) -> float:
	if s and s.kind == "rkt":
		return (4.5 if Progress.has("s2") else 6.0) * (0.85 if Progress.has("fY") else 1.0) * float(kf.rel) * float(Repair.RELOAD[Repair.level(s.part)])
	if s and CloseArms.has(s.kind):
		return maxf(0.1, s.reload)
	if s == null:
		return float(Arsenal.SHELLS[shell].cd)
	return s.loader.refill_time() if s.loader and s.loader.is_refilling() else float(cannon_stat(s).cd)

## 開火的聲響：sec 秒內附近的敵人會被驚動
func _noise(sec: float) -> void:
	combat.player_noise = maxf(combat.player_noise, sec)

## 煙霧彈：8 秒，期間近距離的敵人打不準，自己的主砲也受影響
func _smoke() -> void:
	if smoke_left <= 0 or combat.clock < combat.player_smoke_until:
		return
	smoke_left -= 1
	combat.player_smoke_until = combat.clock + 8.0
	combat.noted.emit(unit.pos + Vector3(0, 4, 0), "煙幕　剩 %d" % smoke_left, "y")
	fx.screen.launch(unit, 8.0)
	Sound.i.play("smoke", 0.53)

## 任務物資的彈箱現在能補哪一隻手臂的武器；不能用回傳 null（「搶修備件」不用按，出擊時就算進備件）
func store_target() -> Variant:
	for s in slots:
		if s.arm == carried and s.part and s.part.alive:
			var full := full_load(s)
			var top := int(full.ap) + int(full.he) + int(full.apds) if s.kind == "can" else int(full.n)
			if s.ammo < top:
				return s
	return null

## 彈箱：停下來按一下 store 鍵，不動 3 秒就完成；一移動就作廢、要重按（照舊版，不用一直按著）
func _store(dt: float) -> void:
	if carried != "L" and carried != "R":
		return
	var target: Variant = store_target()
	if target == null or unit.vel.length() > 1.0 or controls.move().length() > 0.1:
		store_charge = 0.0
		return
	if store_charge <= 0.0 and not controls.is_held("store"):
		return
	store_charge += dt
	if store_charge < 3.0:
		return
	store_charge = 0.0
	_fill(target)
	combat.announced.emit("指定武器已補彈")
	carried = ""

## 全部武器都是滿的：這時候用掉彈藥箱、彈藥背包就浪費了
func stocked() -> bool:
	if demolition.left < Demolition.ROOM:
		return false
	for s in slots:
		if s.part and s.part.alive:
			var full := full_load(s)
			if s.ammo < (int(full.ap) + int(full.he) + int(full.apds) if s.kind == "can" else int(full.n)):
				return false
	return not back in ["msl", "how", "mrl"] or back_ammo >= _back_max

## 補給：每件武器補回載彈量的 share（1＝補滿）。背部的飛彈與曲射砲、爆破用的炸藥也補
func resupply(share: float) -> void:
	demolition.refill(share)
	for s in slots:
		if s.part == null or not s.part.alive:
			continue
		var full := full_load(s)
		if s.kind == "can":
			for kind: String in full:
				var add := mini(ceili(int(full[kind]) * share), int(full[kind]) - int(s.shells.get(kind, 0)))
				if add > 0:
					s.shells[kind] = int(s.shells.get(kind, 0)) + add
					s.ammo += add
		else:
			s.ammo = mini(int(full.n), s.ammo + ceili(int(full.n) * share))
	if back in ["msl", "how", "mrl"]:
		back_ammo = mini(_back_max, back_ammo + ceili(_back_max * share))

const SALVAGE := {"gat": 150, "rkt": 6, "sct": 3, "flm": 30, "pil": 1}

## 靠近殘骸 6 公尺內回收彈藥，每具一次：主砲補 3 發（88 長砲 2 發；野戰補給再多 1 發）、其他武器照 SALVAGE、背部 3～4（多管火箭 8）
func _salvage() -> void:
	for w in combat.wrecks:
		if _salvaged.has(w) or not is_instance_valid(w) or w.pos.distance_to(unit.pos) > 6.0:
			continue
		_salvaged[w] = true
		var got := false
		for s in slots:
			if s.part == null or not s.part.alive:
				continue
			var full := full_load(s)
			if s.kind == "can":
				for i in (2 if s.long else 3) + (1 if Progress.has("a5") else 0):
					var need := ""                    # 一發一發補，補缺最多的那種
					for kind: String in full:
						if int(full[kind]) - int(s.shells.get(kind, 0)) > (int(full[need]) - int(s.shells.get(need, 0)) if need != "" else 0):
							need = kind
					if need == "":
						break
					s.shells[need] = int(s.shells.get(need, 0)) + 1
					s.ammo += 1
					got = true
			else:
				var add := mini(int(SALVAGE.get(s.kind, 6)), int(full.n) - s.ammo)
				if add > 0:
					s.ammo += add
					got = true
		if back != "" and back_ammo < _back_max:
			back_ammo = mini(_back_max, back_ammo + int({"how": 3, "mrl": 8}.get(back, 4)))
			got = true
		if got:
			combat.noted.emit(unit.pos + Vector3(0, 4, 0), "回收彈藥", "y")

func _pulse(kind: String) -> void:
	for s in slots:
		if s.kind == kind:
			s.want = 0.4

func _process(dt: float) -> void:
	if unit == null:
		return
	if not unit.alive:
		unit.vel *= 0.9
		return
	recoil = maxf(0.0, recoil - dt * 1.4)
	combat.player_noise = maxf(0.0, combat.player_noise - dt)
	_move(dt)
	_store(dt)
	_salvage()
	repair.step(dt, controls.is_held("repair") or back == "rep" and controls.is_held("back"))
	demolition.step(dt)
	var aim := _aim_point()
	aim_now = aim
	_aim_state(dt)
	var off := unit.aim_at(aim, 2.6 * float(stats.turn), dt)
	# 車體朝行進方向，但不離砲塔方向超過 0.9 弧度；倒著走時車尾朝行進方向
	var body := atan2(unit.vel.x, unit.vel.z) if unit.vel.length() > 0.8 else unit.aim_yaw
	if absf(angle_difference(unit.aim_yaw, body)) > PI / 2.0:
		body += PI
	body = unit.aim_yaw + clampf(angle_difference(unit.aim_yaw, body), -0.9, 0.9)
	unit.yaw = rotate_toward(unit.yaw, body, 2.4 * dt)
	var ready := off < 0.12
	for s in slots:
		s.want = maxf(0.0, s.want - dt)
		if s.kind == "can":
			_cannon(s, s.want > 0.0 or _pressing(s), ready, _aim_for(s, aim), dt)
		elif s.kind == "gat":
			_gatling(s, _pressing(s) or s.want > 0.0, ready, _aim_for(s, aim), dt)
		elif s.kind == "rkt":
			_rocket_pod(s, s.want > 0.0 or _pressing(s), ready, aim, dt)
		else:
			var on := s.want > 0.0 or _pressing(s)
			if not on and s.kind == "pil":
				s.idle = 0.0
			s.spin = lerpf(s.spin, 1.0 if on else 0.0, minf(1.0, dt * 5.0)) if s.kind == "flm" else s.spin
			close.step(s, on, ready, _aim_for(s, aim), dt)
	close.tick(dt)
	_back(aim, dt)

func _move(dt: float) -> void:
	var inp := controls.move()
	var a := rig.orbit
	var speed := SPEED * repair.pace() * float(stats.speed) * (1.0 - (0.21 if Progress.has("m1") else 0.42) * map.terrain_data.slow(unit.pos.x, unit.pos.z))
	var hull := unit.hull()
	if Progress.has("mX") and hull.hp < hull.max_hp * 0.35:
		speed *= 1.3                       # 急速脫離
	if Progress.has("a3") and battle.clock() - combat.player_hit_time > 5.0 and hull.hp < hull.max_hp * 0.6:
		hull.hp = minf(hull.max_hp * 0.6, hull.hp + 2.0 * float(kf.rg) * dt)   # 戰場損管（蘇系套件加倍）
	# 搖桿方向以鏡頭為準：往上推＝往畫面深處走
	var want := (Vector3(sin(a), 0, cos(a)) * -inp.y + Vector3(-cos(a), 0, sin(a)) * inp.x) * speed
	if battle.dev_walk > 0.0:
		want = Vector3(sin(a), 0, cos(a)) * battle.dev_walk
	unit.vel = unit.vel.lerp(want, minf(1.0, dt * 5.0))
	unit.pos.x += unit.vel.x * dt
	unit.pos.z += unit.vel.z * dt
	var broken := Mover.block(unit, 1.5, map, combat.units + combat.wrecks, dt)
	hints.step(unit, combat, dt)
	if Mover.pushed >= 0:
		hints.push(unit, combat, Mover.pushed, dt)
	for i in broken:
		var p: Dictionary = map.prop_info[i]
		combat.hit_prop(i, Vector3(p.x, Gfx.height(p.x, p.z) + 1.2, p.z), 99.0, p.has("seg"), true, unit.vel, unit)
		if p.has("seg"):
			combat.noted.emit(unit.pos + Vector3(0, 3.5, 0), {"wire": "壓垮鐵絲網", "sand": "推倒沙包牆", "brick": "推倒石牆"}.get(p.kind, "推倒樹籬"), "y")

## 瞄準點：有鎖定就瞄選定的部位（算上目前這隻手臂的提前量），沒有就瞄砲口前方 40 公尺
func _aim_point() -> Vector3:
	var a := rig.orbit
	targeting.update(unit, a)
	rig.sky.foe = targeting.foe if targeting.foe and targeting.foe.data.get("air", false) and not rig.free else null
	_scout()
	var part := targeting.part()
	if rig.free:
		_free_ray()
		combat.focus = free_part
		return free_point
	if targeting.foe and part:
		combat.focus = part
		var use := slot_in_use()
		return _lead(part, use) if use else _lead_from(part, unit.pos, 62.0)
	combat.focus = null
	return unit.pos + Vector3(sin(a), 0, cos(a)) * 40.0 + Vector3(0, 2.4, 0)

## 鎖著碉堡、砲廓時，從現在用的砲口找看得到的弱點（battle/weak_spot.gd）
func _scout() -> void:
	var use := slot_in_use()
	if use and use.muzzle and direct(use.kind) and not rig.free:
		targeting.scout(unit.get_world_3d().direct_space_state, WeakSpot.Eye.new(unit, use.muzzle.global_position), muzzle_speed(), _pen_of(use), unit.hit_rids, unit.get_process_delta_time())

func _pen_of(s: Slot) -> float:
	if CloseArms.has(s.kind):
		return float(Arsenal.CLOSE[s.kind].get("pen", 0.0))
	return float(cannon_stat(s).pen) if s.kind == "can" else float(stats.gatling.pen)

## 這隻手臂鎖定射擊要打的點。兩臂的初速不同，前置量各算各的（原本機砲每秒 75 公尺也照主砲的 62 公尺算，打在移動目標的前面）。
## 主砲：沒有「火控計算機」（天賦 f5）時，照這門砲打標準穿甲彈的初速估；有的話照目前這種彈的實際初速算
func _lead(part: Part, s: Slot) -> Vector3:
	var speed := 62.0
	if CloseArms.has(s.kind):
		speed = float(Arsenal.CLOSE[s.kind].get("v", 400.0))      # 打樁機是貼著打的，不用算前置量
	elif s.kind == "gat":
		speed = Arsenal.GATLING_SPEED
	elif s.kind == "can":
		speed = float(cannon_stat(s).v) if Progress.has("f5") else float(Arsenal.SHELLS.ap.v) * (1.3 if s.long else 1.0)
	return _lead_from(part, s.muzzle.global_position if s.muzzle else unit.pos, speed)

## 目標照現在的速度走，砲彈從 from 以 speed 飛過去會在哪裡碰上：先用現在的距離估飛行時間，再用估出來的點修兩次。
## 地面單位的高低跟著地形走，飛行單位另外加上爬升、下降
func _lead_from(part: Part, from: Vector3, speed: float) -> Vector3:
	var u := part.unit
	var c := targeting.aim_point() if part == targeting.part() else part.aim_point()
	var at := c
	if u.vel.length() < 0.1 and absf(u.climb) < 0.1:
		return c
	for i in 3:
		var t := from.distance_to(at) / speed
		at = c + Vector3(u.vel.x, u.climb, u.vel.z) * t
		var slope := Gfx.height(at.x, at.z) - Gfx.height(c.x, c.z)
		var run := Vector2(at.x - c.x, at.z - c.z).length()
		at.y += clampf(slope, -run * 0.6, run * 0.6)      # 前面是懸崖邊就不要跟著跳下去
	return at

## 這隻手臂現在該打哪裡：鎖定時各算各的前置量，自由瞄準與沒有目標時兩臂同一點
func _aim_for(s: Slot, aim: Vector3) -> Vector3:
	var part := targeting.part()
	return aim if rig.free or part == null or s == null else _lead(part, s)

## 自由瞄準：從鏡頭沿畫面中心打一條 200 公尺的射線，打到單位、場景物件或地面的那一點就是瞄準點
func _free_ray() -> void:
	var from := rig.view.camera.global_position
	var d := rig.aim_dir
	free_part = null
	map.ensure_line(from, from + d * 200.0)
	var hit := unit.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * 200.0, Gfx.HIT_UNIT | Gfx.HIT_PROP, unit.hit_rids))
	var far := 200.0
	if not hit.is_empty():
		far = from.distance_to(hit.position)
		if (hit.collider as Object).has_meta("part"):
			free_part = (hit.collider as Object).get_meta("part")
	var t := 1.5
	while t < far:                     # 地面比物件近就用地面
		var q := from + d * t
		if q.y < Gfx.bottom(q.x, q.z):
			far = t
			free_part = null
			break
		t += 1.5
	free_point = from + d * far

## 目前會用的那隻手臂：按著開火鍵的優先，都沒按就用第一隻能用的（兩隻都停擺就先用第一隻的數值畫準星）
func slot_in_use() -> Slot:
	var use: Slot = null
	var any := slots.any(func(s: Slot) -> bool: return s.part != null and s.part.works())
	for s in slots:
		if s.part and s.part.alive and (s.part.works() or not any) and (use == null or controls.is_held(button_of(s))):
			if use == null or controls.is_held(button_of(s)):
				use = s
	return use

## 縮圈與穿深指示，每幀算一次
func _aim_state(dt: float) -> void:
	var top := maxf(1.0, SPEED * float(stats.speed))
	var move := clampf(unit.vel.length() / top, 0.0, 1.0)
	var turn := clampf(absf(angle_difference(_prev_aim_yaw, unit.aim_yaw)) / maxf(dt, 0.001) / 1.6, 0.0, 1.0)
	_prev_aim_yaw = unit.aim_yaw
	var foe := targeting.foe if not rig.free else null
	if foe != _prev_foe:
		_prev_foe = foe
		_block_tick = 0.0
		_block_last = Vector3.INF
		blocked_at = Vector3.INF
		if foe:
			bloom = maxf(bloom, 1.0 + BLOOM_NEW * (0.5 if float(kf.lock) > 0.0 else 1.0))
	var want := 1.0 + move * BLOOM_MOVE * (1.5 if rig.scope else 1.0) + turn * BLOOM_TURN      # 在瞄準鏡裡走路更不準
	if bloom < want:
		bloom = minf(want, bloom + dt * 6.0)            # 撐大很快
	else:
		var aim_time := AIM_TIME * (0.85 if mod.fc == "stereo" else 1.0) * (0.9 if Progress.has("f3") else 1.0)
		bloom = want + (bloom - want) * exp(-dt * 3.0 / aim_time)
	pen_hint = _pen_hint()
	_check_block(dt)

## 彈道有沒有被擋住：每 0.1 秒查一次，連續兩次結果一樣才換提示（邊走邊打時才不會一直閃）
func _check_block(dt: float) -> void:
	_block_tick -= dt
	if _block_tick > 0.0:
		return
	_block_tick = 0.1
	var use := slot_in_use()
	var part := targeting.part()
	var now := Vector3.INF
	if not rig.free and part and use and use.muzzle and direct(use.kind):
		map.ensure_line(use.muzzle.global_position, aim_now)
		now = LineOfFire.blocked_at(unit.get_world_3d().direct_space_state, use.muzzle.global_position, aim_now, muzzle_speed(), part.unit, unit.hit_rids)
	if now.is_finite() == _block_last.is_finite():
		blocked_at = now
	_block_last = now

## 這一發打準星對到的地方會不會擊穿：從砲口往瞄準點打一條射線，拿到實際會打中的部位與那個面的法線，
## 用和 combat.hurt() 同一條規則算（battle/pierce.gd）。散布會讓實際落點偏一點，所以差不多的時候算「不一定」。
func _pen_hint() -> int:
	pen_wall = false
	var use := slot_in_use()
	var p: Part = combat.focus
	if use == null or use.muzzle == null or use.kind == "rkt" or p == null or not is_instance_valid(p.unit) or p.unit.is_player or not p.unit.alive:
		return 0
	var from := use.muzzle.global_position
	var dir := (aim_now - from).normalized()
	var n := -dir
	var hit := unit.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, aim_now + dir * 4.0, Gfx.HIT_UNIT, unit.hit_rids))
	if not hit.is_empty() and (hit.collider as Object).has_meta("part"):
		var q: Part = (hit.collider as Object).get_meta("part")
		if q.unit == p.unit:
			p = q
			n = hit.normal
	if not p.alive:
		p = p.unit.hull()
	if use.kind == "flm":                # 不看裝甲：燒得到就有用，混凝土燒不動
		return 0 if from.distance_to(aim_now) > float(Arsenal.CLOSE.flm.rng) else (5 if Pierce.masonry(p) else 1)
	if use.kind == "pil" and close.contact(use, aim_now).part == null:
		return 0                         # 還搆不到
	if use.kind == "sct" and from.distance_to(aim_now) > float(Arsenal.CLOSE.sct.far):
		return 0
	var pen := _pen_of(use)
	var blunt := use.kind == "can" and float(cannon_stat(use).he) > 0.0
	var ca := clampf(-n.dot(dir), 0.12, 1.0)
	var armor := combat._armor(p, n)
	pen_wall = Pierce.masonry(p)
	var k := pen / maxf(Pierce.thickness(armor, ca), 1.0)
	if k >= 0.9:
		return 1 if k >= 1.15 else 2
	return {Pierce.GLANCE: 3, Pierce.STUCK: 4, Pierce.SOLID: 5}[Pierce.judge(pen, armor, ca, pen_wall, blunt)]

## 目前會用的那隻手臂打出去的初速（瞄準鏡的距離刻度用）；沒有直射武器回傳 0
func muzzle_speed() -> float:
	var use := slot_in_use()
	if use == null or not direct(use.kind):
		return 0.0
	if use.kind == "sct":
		return float(Arsenal.CLOSE.sct.v)
	return Arsenal.GATLING_SPEED if use.kind == "gat" else float(cannon_stat(use).v)

## 目前會用的那隻手臂打得到多遠（公尺）
func reach() -> float:
	var use := slot_in_use()
	if use and CloseArms.has(use.kind):
		return float(Arsenal.CLOSE[use.kind].get("far", Arsenal.CLOSE[use.kind].get("rng", 0.0)))
	return muzzle_speed() * (Arsenal.SHELL_LIFE if use and use.kind == "can" else 1.6)

## 這隻手臂現在打 aim 這一點的散布（方向上加的亂數幅度）：武器本身的散布乘上縮圈，鎖定時再加前置量的估算誤差。開火和準圈都用這一個，圈多大就是多準
func _spread(s: Slot, aim: Vector3) -> float:
	if s.kind == "sct":                  # 鋼珠本來就會散開，縮圈只影響一半
		return float(Arsenal.CLOSE.sct.sp) * (1.6 if s.heavy else 1.0) * (1.0 + (bloom - 1.0) * 0.5) * float(Repair.SPREAD[Repair.level(s.part)])
	var sp := float(stats.gatling.sp) * (1.6 if s.heavy else 1.0) * (1.0 + (bloom - 1.0) * 0.5) if s.kind == "gat" else float(cannon_stat(s).sp) * bloom
	return sp + _lead_error(s, aim) / (sqrt(3.0) * maxf(1.0, s.muzzle.global_position.distance_to(aim)))

## 前置量的估算誤差（公尺）：目標在砲彈飛行時間裡橫向移動的距離 × LEAD_ERROR
func _lead_error(s: Slot, aim: Vector3) -> float:
	var part := targeting.part()
	if rig.free or part == null:
		return 0.0
	var moved := aim - targeting.aim_point()
	var line := (aim - s.muzzle.global_position).normalized()
	var side := (moved - line * moved.dot(line)).length()
	return minf(LEAD_ERROR_MAX, side * float(LEAD_ERROR[s.kind]) * (0.33 if Progress.has("f5") else 1.0))

## 給介面畫散布圈：目前會用的那隻手臂的散布半徑（公尺，在瞄準點上），已經算進縮圈
func spread_radius() -> float:
	var use := slot_in_use()
	if use == null or use.muzzle == null:
		return 0.0
	if use.kind == "rkt":
		return sqrt(2.0) * 1.3
	if use.kind == "flm" or use.kind == "pil":
		return float(Arsenal.CLOSE.flm.wide) if use.kind == "flm" else 0.4
	return sqrt(3.0) * _spread(use, aim_now) * use.muzzle.global_position.distance_to(aim_now)

func _eject(s: Slot, size: Vector3, color: Color) -> void:
	if s.muzzle == null:
		return
	var p := s.muzzle.global_position - Vector3(sin(unit.aim_yaw), 0, cos(unit.aim_yaw)) * 3.0
	fx.chips.add(p, Vector3(cos(unit.aim_yaw) * s.side * randf_range(2, 3.5), randf_range(2.5, 4), -sin(unit.aim_yaw) * s.side * randf_range(2, 3.5)), size, color)

func _cannon(s: Slot, on: bool, ready: bool, aim: Vector3, dt: float) -> void:
	s.cooldown -= dt
	s.recoil *= exp(-dt * 6.0)
	if s.barrel:
		s.barrel.position.z = -s.recoil * 0.6
	if s.loader and not _load_clip(s, dt):
		return
	if s.loader == null and int(s.shells.get(shell, 0)) <= 0 and shells_left(shell) <= 0:
		cycle_shell()                  # 這種彈打完了，自動換下一種
	var round := loaded(s)
	if not (usable(s) and int(s.shells.get(round, 0)) > 0 and on and s.cooldown <= 0.0 and ready and s.muzzle):
		return
	var st := cannon_stat(s)
	s.cooldown = float(st.cd)
	s.want = 0.0
	s.ammo -= 1
	s.shells[round] = int(s.shells[round]) - 1
	if s.loader:
		s.loader.on_fire(s.ammo, float(st.cd))
	var m := s.muzzle.global_position
	s.reload = float(st.cd)
	shots.fire(unit, m, aim, _spread(s, aim), st.v, st.pen, st.dmg, true, st.he, Arsenal.SHELL_LIFE, st.he_radius, rig.free)
	recoil = minf(4.0, recoil + 1.0)
	bloom = minf(3.4, bloom + BLOOM_SHOT)
	if mod.muz != "flash":                 # 消焰器：開主砲不會驚動敵人
		_noise(3.0)
	Sound.i.cannon(m, 1.15 if s.long else 1.0, true)
	s.recoil = 1.0
	unit.recoil = 0.9 if s.long else 0.7
	rig.shake = maxf(rig.shake, 0.36 if s.long else 0.28)
	if s.loader == null:                   # T-025 的砲等開閂才退殼（_load_clip）
		_eject(s, Vector3(0.16, 0.16, 0.5), Color(0.85, 0.66, 0.3))

## T-025 的砲每一幀的裝填機構：彈夾打空就停射、右邊的砲自己回平、車尾彈藥艙伸橋補滿。現在能打就回傳 true
func _load_clip(s: Slot, dt: float) -> bool:
	if not usable(s):                      # 手臂停擺或修理中：裝填機構停在原地
		return false
	if s.loader.clip <= 0 and s.ammo > 0 and not s.loader.is_refilling():
		s.loader.start_refill(s.ammo)
	var filling := s.loader.is_refilling()
	if s.loader.step(dt, s.ammo):
		_eject(s, Vector3(0.16, 0.16, 0.5), Color(0.85, 0.66, 0.3))
	if not s.loader.is_refilling():
		if filling:
			Sound.i.play("breech", 0.27)
		return true
	s.want = 0.0                           # 補彈中按的不算，補完再按
	s.reload = s.loader.refill_time()      # 準星旁、按鈕上的倒數都看這兩個數字
	s.cooldown = s.loader.refill_left()
	return false

func _gatling(s: Slot, on: bool, ready: bool, aim: Vector3, dt: float) -> void:
	s.cooldown -= dt
	var g: Dictionary = stats.gatling
	var firing := usable(s) and s.ammo > 0 and on
	s.spin += ((1.0 if firing else 0.0) - s.spin) * minf(1.0, dt * 5.0)
	if s.rotor and usable(s):
		s.rotor.rotation.z += s.spin * dt * 26.0
	if not (firing and s.spin > 0.5 and s.cooldown <= 0.0 and ready and s.muzzle):
		return
	s.cooldown = maxf(s.cooldown, -dt) + float(g.cd) * float(Repair.RATE[Repair.level(s.part)])   # 不滿一幀的零頭留到下一發，射速才不會被幀數拖慢
	s.ammo = maxi(0, s.ammo - 2)
	var m := s.muzzle.global_position
	_gat_count += 1
	var chain := 20.0 if Progress.has("sY") and _gat_count % 4 == 0 else 0.0   # 穿甲彈鏈
	shots.fire(unit, m, aim, _spread(s, aim), Arsenal.GATLING_SPEED, float(g.pen) + chain, g.dmg, false, 0.0, 1.6, 3.0, rig.free)
	_noise(1.5)
	Sound.i.gatling(m, true, float(g.cd), float(Repair.RATE[Repair.level(s.part)]))
	rig.shake = maxf(rig.shake, 0.05)
	_eject(s, Vector3(0.07, 0.07, 0.24), Color(0.95, 0.76, 0.34))

## 火箭莢艙：一輪 6 發連射，之後裝填 6 秒
func _rocket_pod(s: Slot, on: bool, ready: bool, aim: Vector3, dt: float) -> void:
	s.cooldown -= dt
	var alive := usable(s)
	if alive and s.ammo > 0 and on and s.cooldown <= 0.0 and ready and s.salvo == 0:
		s.want = 0.0
		_noise(3.0)
		s.salvo = mini(6, s.ammo)
		s.salvo_tick = 0.0
		s.cooldown = reload_time(s)
		s.salvo_at = aim
	if s.salvo > 0 and alive and s.muzzle:
		s.salvo_tick -= dt
		if s.salvo_tick <= 0.0:
			s.salvo_tick = 0.1
			s.salvo -= 1
			s.ammo -= 1
			rockets.launch(unit, s.muzzle.global_position, s.salvo_at + Vector3(randf_range(-1.3, 1.3), 0, randf_range(-1.3, 1.3)), 0.1, false, 0.0, 0.0, null, "火箭莢艙")
			rig.shake = maxf(rig.shake, 0.12)

## 背部掛載的部位（飛彈架有左右兩個）
func back_parts() -> Array[Part]:
	var out: Array[Part] = []
	for k: String in {"msl": ["podL", "podR"], "how": ["how"], "mrl": ["mrl"]}.get(back, ["pack"]):
		if unit.parts.has(k):
			out.append(unit.parts[k])
	return out

## 這個背部掛載現在能不能用：沒有停擺，也不是正在修
func _mounted(p: Part) -> bool:
	return p.works() and not repair.busy(p)

## 背部武器或背包能不能用（飛彈架剩一個就還能打）
func back_alive() -> bool:
	return back_parts().any(_mounted)

## 背部裝填或作業進行到幾成（0～1；1＝可以用）
func back_progress() -> float:
	var left := maxf(back_charge, back_cooldown)
	if left <= 0.0:
		_back_total = 0.0
		return 1.0
	_back_total = maxf(_back_total, left)
	return 1.0 - left / _back_total

## 背部：飛彈一輪 4 發會追蹤鎖定的部位；曲射砲打到瞄準點；彈藥背包停下來按一下，不動 3 秒就會完成，彈藥全滿時不會用掉（維修背包只是多帶備件，見 battle/repair.gd）
func _back(aim: Vector3, dt: float) -> void:
	back_cooldown -= dt
	var want := _back_want and not demolition.working
	_back_want = false
	if back == "rep":
		return
	if back == "amm":
		var pack: Part = unit.parts.get("pack")
		var live := pack != null and _mounted(pack) and back_ammo > 0
		if not live:
			back_charge = 0.0
			return
		if want and back_charge <= 0.0 and back_cooldown <= 0.0:
			if stocked():
				combat.noted.emit(unit.pos + Vector3(0, 4, 0), "彈藥是滿的", "g")
				return
			back_charge = 3.0 * (0.75 if mod.sup == "tools" else 1.0) * float(Repair.RELOAD[repair.back_level()])
			combat.noted.emit(unit.pos + Vector3(0, 4, 0), "補彈中，別移動", "y")
		if back_charge > 0.0:
			if unit.vel.length() > 1.2:
				back_charge = 0.0
				back_cooldown = 0.6
				combat.noted.emit(unit.pos + Vector3(0, 4, 0), "中斷", "r")
				return
			back_charge -= dt
			if back_charge <= 0.0:
				back_cooldown = 0.6
				back_ammo -= 1
				for s in slots:
					if s.part and s.part.alive:
						_fill(s)
				combat.noted.emit(unit.pos + Vector3(0, 4, 0), "補彈完成", "y")
		return
	if back == "how":
		var p: Part = unit.parts.get("how")
		var muzzle := unit.get_node_or_null(unit.data.muzH) as Node3D
		if p and _mounted(p) and back_ammo > 0 and want and back_cooldown <= 0.0 and muzzle:
			back_cooldown = 7.0 * (0.85 if Progress.has("fY") else 1.0) * float(kf.rel) * float(Repair.RELOAD[repair.back_level()])
			_noise(3.0)
			back_ammo -= 1
			var t := aim + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
			t.y = Gfx.height(t.x, t.z)
			rockets.launch(unit, muzzle.global_position, t, 0.85, true, 0.0, 0.0, null, "曲射砲")
			Sound.i.cannon(muzzle.global_position, 1.1)
			Gunfire.lob(fx, muzzle.global_position, (t - muzzle.global_position + Vector3(0, muzzle.global_position.distance_to(t), 0)).normalized(), "how")
			rig.shake = maxf(rig.shake, 0.25)
		return
	if back == "mrl":
		_rack(aim, want, dt)
		return
	if back != "msl":
		return
	var pods := []
	for k in ["podL", "podR"]:
		var q: Part = unit.parts.get(k)
		if q and _mounted(q):
			pods.append(k)
	if not pods.is_empty() and back_ammo > 0 and want and back_cooldown <= 0.0 and _back_salvo == 0:
		_back_salvo = mini(4, back_ammo)
		_back_tick = 0.0
		back_cooldown = 9.0 * float(kf.rel) * float(Repair.RELOAD[repair.back_level()])
		_noise(3.0)
		_back_at = aim
		_back_home = free_part if rig.free else targeting.part()
	if _back_salvo > 0 and not pods.is_empty():
		_back_tick -= dt
		if _back_tick <= 0.0:
			_back_tick = 0.18
			var k: String = pods[_back_salvo % pods.size()]
			_back_salvo -= 1
			back_ammo -= 1
			var muzzle := unit.get_node_or_null((unit.data.muzP as Dictionary).get(k, ^"")) as Node3D
			if muzzle:
				rockets.launch(unit, muzzle.global_position, _back_at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), 0.5, false, 0.0, 0.0, _back_home if _back_home and _back_home.alive else null, "飛彈")
			rig.shake = maxf(rig.shake, 0.1)

## 多管火箭：一輪 8 發照順序打出去，落在瞄準點周圍一大片，不追蹤；太近的打不到（管子固定往上翹，火箭會飛過頭）
func _rack(aim: Vector3, want: bool, dt: float) -> void:
	var w: Dictionary = Arsenal.RACK
	var p: Part = unit.parts.get("mrl")
	var muzzle := unit.get_node_or_null(unit.data.muzR) as Node3D
	if _racked != back_ammo:                 # 打出去、補彈之後，管裡看得到的火箭跟著變
		_racked = back_ammo
		RocketRack.show(unit, back_ammo)
	if p == null or not _mounted(p) or muzzle == null:
		_back_salvo = 0
		return
	if want and back_ammo > 0 and back_cooldown <= 0.0 and _back_salvo == 0:
		if Vector2(aim.x - unit.pos.x, aim.z - unit.pos.z).length() < float(w.near):
			combat.noted.emit(unit.pos + Vector3(0, 4, 0), "太近　%d 公尺外才打得到" % int(w.near), "g")
			return
		_back_salvo = mini(int(w.salvo), back_ammo)
		_back_tick = 0.0
		back_cooldown = float(w.cd) * (0.85 if Progress.has("fY") else 1.0) * float(kf.rel) * float(Repair.RELOAD[repair.back_level()])
		_noise(4.0)
		_back_at = aim
	if _back_salvo <= 0:
		return
	_back_tick -= dt
	if _back_tick > 0.0:
		return
	_back_tick = float(w.gap)
	_back_salvo -= 1
	back_ammo -= 1
	var from := muzzle.to_global(RocketRack.tube(back_ammo % RocketRack.TUBES))
	var a := randf() * TAU
	var r := sqrt(randf()) * float(w.wide)
	var to := _back_at + Vector3(cos(a) * r, 0, sin(a) * r)
	to.y = Gfx.height(to.x, to.z)            # 落點算在地上；照瞄準點的高度算，低平的彈道會多飛好幾公尺才落地
	rockets.launch(unit, from, to, float(w.up), false, 0.0, 0.0, null, str(w.name))
	rig.shake = maxf(rig.shake, 0.14)
