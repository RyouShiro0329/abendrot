class_name BeachAmbience
extends Node
## 灘頭的氣氛（照舊版 beachAmb／beachDress／stepLC）。座機還在崖腳以南時才有：
## 落彈：海灘上還有能打的迫擊砲、火砲、海岸砲越多，落得越密；多半落在遠處，偶爾很近（6 公尺內會受傷，座機和友軍戰車都一樣）。
## 擱淺燒毀的登陸艇 3～5 艘（每次出擊位置不同），靠近才冒煙。舊版崖坡上的草火不搬（主人 2026-12-26：沒必要的煙霧不用加）。
## 後續波次的登陸艇：每 9～15 秒來一艘（同時最多 3 艘），靠岸推下補給、或是放一輛戰車開上去，再退灘離開，有些靠岸前被瓦勒岬的海岸砲打中起火（ai/coast_battery.gd）。只是畫面，不是單位。

const TANKS := 0.5               # 岸上的友軍戰車還有空位時，多少比例的船載的是戰車（battle/allied_armour.gd 的 MOST）
const GUNS := ["gw34", "tbmo", "h669", "c677", "m272", "lefh", "sfh", "nw41"]

var battle: Node
var combat: Combat
var ai: EnemyAI
var fx: Fx
var theater: Theater
var world: Node3D
var _wrecks: Array[LandingCraft] = []  # 還在燒的登陸艇殘骸
var _shell := 2.0
var _smoke := 0.0
var _next_wave := 6.0
var _waves: Array[CraftRun] = []
var _taken: Array[float] = []     # 已經有船的位置（x），新的一波不要撞上去

## 崖腳（地圖的地理資料 MapGeo）
static func cliff(x: float) -> float:
	return MapGeo.cliff(x)

func _ready() -> void:
	var lanes := LandingFleet.lanes(float(battle.map.drop_zone(Game.drop_zone).x))      # 座機與船隊這次搶灘的航道要淨空
	for i in randi_range(3, 5):        # 擱淺燒毀的登陸艇
		var x := _free_x(lanes, 17.0)
		if is_nan(x):
			continue
		var z := theater.shore(x) + randf_range(-4.0, 40.0)
		var c := LandingCraft.new(true)
		c.position = Vector3(x, maxf(-0.1, Gfx.height(x, z)) + randf_range(0.3, 0.5), z)      # 船底陷進沙裡一點
		c.rotation = Vector3(randf_range(-0.04, 0.06), randf_range(-0.9, 0.9), randf_range(-0.1, 0.1))
		world.add_child(c)
		c.obstruct(battle.map)
		_taken.append(x)
		if randf() < 0.75:
			_wrecks.append(c)

## 海灣裡找一個離所有 busy 與已經有船的位置至少 room 公尺的 x；找不到回傳 NAN
func _free_x(busy: Array[float], room: float) -> float:
	for i in 40:
		var x := randf_range(MapGeo.bay.x + 10.0, MapGeo.bay.y - 10.0)
		if (busy + _taken).all(func(o: float) -> bool: return absf(o - x) > room):
			return x
	return NAN

func _on_beach() -> bool:
	return combat.player.pos.z < cliff(combat.player.pos.x) + 30.0

func _process(dt: float) -> void:
	var player := combat.player
	if player == null:
		return
	var on_beach := _on_beach() and not DevArgs.has("calm")     # 開發用：--calm 不要灘頭落彈與後續波次
	_smoke -= dt
	if _smoke <= 0.0:
		_smoke = 0.12
		for c in _wrecks:
			if c.position.distance_to(player.pos) < 220.0:
				CraftRun.flames(fx, c)
	_step_waves(dt, on_beach)
	if not on_beach or not player.alive or battle.landing.active:
		return
	_shell -= dt
	if _shell > 0.0:
		return
	var guns := 0
	for u in combat.units:
		var b := ai.brain(u)
		if u.alive and u.pos.z < MapGeo.beach_back and GUNS.has(str(u.data.get("eid", ""))) and b and Spec.armed(u, b.reserve):
			guns += 1
	if guns == 0:
		_shell = 2.0
		return
	_shell = randf_range(0.4, 1.0) * minf(4.0, 9.0 / (guns + 2.0))
	var r := randf_range(4.0, 10.0) if randf() < 0.12 else (randf_range(10.0, 55.0) if randf() < 0.7 else randf_range(55.0, 150.0))
	var a := randf() * TAU
	var x := clampf(player.pos.x + cos(a) * r, MapGeo.bay.x, MapGeo.bay.y)
	var z := clampf(player.pos.z + sin(a) * r * 1.4, theater.shore(x) - 60.0, cliff(x) + 6.0)
	var ground := Gfx.height(x, z)
	var at := Vector3(x, maxf(ground, 0.0) + 0.2, z)
	if battle.map.terrain_data.deep(x, z) or ground < 0.05:
		Impact.water(fx, at, 1.3)
		Sound.i.boom(at, 0.7)
	else:
		fx.boom(at, 1.2)
		fx.dust(at, 12, 1.4, Color(0.42, 0.34, 0.25))
	var d := at.distance_to(player.pos)
	if d < 30.0:
		combat.shaken.emit(0.3 * (1.0 - d / 30.0))
	combat.blast_allies(at, 6.0, 44.0)
	if d < 6.0 and not ai.is_safe():
		combat.splash(player, at, 6.0, 44.0, null, "灘頭落彈")

func _step_waves(dt: float, on_beach: bool) -> void:
	var player := combat.player
	_next_wave -= dt
	if on_beach and _next_wave <= 0.0 and not battle.landing.active and _afloat() < 3:
		_next_wave = randf_range(9.0, 15.0)
		var x := _free_x(_lanes_in_use(), 25.0)
		if not is_nan(x):
			var boat := LandingCraft.new()
			var r := CraftRun.new(battle, boat, x, 110.0)
			if battle.armour.room() and randf() < TANKS:      # 岸上的戰車被打掉了，有些船載來補充
				r.carry(battle.armour.board(["sherman", "sherman", "churchill"].pick_random(), boat))
			else:
				boat.stow()
			r.hit_at = randf_range(5.0, 40.0) if randf() < 0.4 else -1.0
			_waves.append(r)
			_taken.append(x)
	for r: CraftRun in _waves.duplicate():
		r.step(dt)
		if r.done:
			_waves.erase(r)
			_taken.erase(r.x)

## 現在有人在用的航道：座機腳下、座機那艘船、一起搶灘的船隊（靠岸的位置與現在的位置都算，掉頭時會往旁邊偏）
func _lanes_in_use() -> Array[float]:
	var out: Array[float] = [combat.player.pos.x]
	if is_instance_valid(battle.landing.craft):
		out.append(battle.landing.craft.position.x)
	for r: CraftRun in _waves + battle.landing.fleet.runs:
		out.append(r.x)
		out.append(r.craft.position.x)
	return out

## 還沒離開的登陸艇（和座機一起上岸的也算），殘骸不算
func _afloat() -> int:
	var n := 0
	for r: CraftRun in _waves + battle.landing.fleet.runs:
		if r.state != "wreck" and r.state != "away":
			n += 1
	return n
