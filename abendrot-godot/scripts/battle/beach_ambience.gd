class_name BeachAmbience
extends Node
## 灘頭的氣氛（照舊版 beachAmb／beachDress／stepLC）。座機還在崖腳以南時才有：
## 落彈：海灘上還有能打的迫擊砲、火砲、海岸砲越多，落得越密；多半落在遠處，偶爾很近（6 公尺內會受傷）。
## 擱淺燒毀的登陸艇 3～5 艘、崖坡上 4～6 處草火（每次出擊位置不同），靠近才冒煙。
## 後續波次的登陸艇：每 9～15 秒來一艘（同時最多 3 艘），靠岸放跳板、停 28 秒後倒退離開，有些靠岸前就中彈起火。只是畫面，不是單位。

const GUNS := ["gw34", "tbmo", "h669", "c677", "m272", "lefh", "sfh", "nw41"]

class Wave:
	var craft: LandingCraft
	var stop := 0.0              # 停靠的位置（船中心）
	var state := "in"
	var t := 0.0
	var burning := false
	var hit_at := 0.0            # 離岸多遠時中彈（0＝不會）

var battle: Node
var combat: Combat
var ai: EnemyAI
var fx: Fx
var theater: Theater
var world: Node3D
var _fires: Array = []           # [位置, 是不是殘骸（黑煙加火）]
var _shell := 2.0
var _smoke := 0.0
var _next_wave := 6.0
var _waves: Array[Wave] = []

## 崖腳（地圖的地理資料 MapGeo）
static func cliff(x: float) -> float:
	return MapGeo.cliff(x)

func _ready() -> void:
	for i in randi_range(3, 5):        # 擱淺燒毀的登陸艇
		var x := randf_range(MapGeo.bay.x + 10.0, MapGeo.bay.y - 10.0)
		var z := theater.shore(x) + randf_range(-4.0, 40.0)
		var c := LandingCraft.new(true)
		c.position = Vector3(x, maxf(-0.6, Gfx.height(x, z)) - 0.35, z)
		c.rotation = Vector3(randf_range(-0.04, 0.08), randf_range(-0.9, 0.9), randf_range(-0.12, 0.12))
		world.add_child(c)
		if randf() < 0.75:
			_fires.append([c.position + Vector3(0, 2.0, 0), true])
	for i in randi_range(4, 6):        # 崖坡草火
		var x := randf_range(MapGeo.bay.x + 5.0, MapGeo.bay.y - 5.0)
		var z := cliff(x) + randf_range(12.0, 70.0)
		_fires.append([Vector3(x, Gfx.height(x, z) + 0.3, z), false])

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
		for f in _fires:
			var at: Vector3 = f[0]
			var d := at.distance_to(player.pos)
			if f[1] and d < 220.0:
				fx.fire(at + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-3, 3)), 0.9)
				fx.smoke(at + Vector3(0, 1.0, 0), 1, 1.3, Color(0.14, 0.13, 0.12), 3.0, 2.2)
			elif not f[1] and d < 320.0:
				fx.smoke(at, 1, 1.0, Color(0.72, 0.7, 0.66), 2.6, 1.6)
		for w in _waves:
			if w.burning:
				fx.fire(w.craft.position + Vector3(randf_range(-1.5, 1.5), 2.0, randf_range(-4, 4)), 0.9)
				fx.smoke(w.craft.position + Vector3(0, 3.0, 0), 1, 1.3, Color(0.14, 0.13, 0.12), 3.0, 2.2)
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
		fx.smoke(at, 5, 1.2, Color(0.92, 0.95, 0.95), 1.0, 4.0)
		fx.smoke(at + Vector3(0, 1.5, 0), 4, 0.9, Color(0.85, 0.9, 0.9), 1.3, 6.0)
		fx.smoke(at + Vector3(0, 3.0, 0), 3, 0.7, Color(0.8, 0.86, 0.88), 1.6, 7.0)
	else:
		fx.boom(at, 1.2)
		fx.dust(at, 12, 1.4, Color(0.42, 0.34, 0.25))
		fx.scorch(at, 2.0)
	Sound.i.boom(at, 0.7)
	var d := at.distance_to(player.pos)
	if d < 30.0:
		combat.shaken.emit(0.3 * (1.0 - d / 30.0))
	if d < 6.0 and not ai.is_safe():
		combat.splash(player, at, 6.0, 44.0)

func _step_waves(dt: float, on_beach: bool) -> void:
	var player := combat.player
	_next_wave -= dt
	if on_beach and _next_wave <= 0.0 and _waves.size() < 3:
		_next_wave = randf_range(9.0, 15.0)
		var x := randf_range(MapGeo.bay.x + 10.0, MapGeo.bay.y - 10.0)
		if absf(x - player.pos.x) > 25.0:
			var w := Wave.new()
			w.craft = LandingCraft.new()
			w.stop = theater.shore(x) - 1.0 - 7.5
			w.craft.position = Vector3(x, -0.35, w.stop - 102.5)
			w.hit_at = randf_range(5.0, 40.0) if randf() < 0.4 else 0.0
			world.add_child(w.craft)
			_waves.append(w)
	for w: Wave in _waves.duplicate():
		var c: LandingCraft = w.craft
		match w.state:
			"in":
				c.position.z = minf(w.stop, c.position.z + 7.0 * dt)
				c.position.y = -0.35 + sin(c.position.z * 0.3) * 0.12
				if w.hit_at > 0.0 and not w.burning and w.stop - c.position.z < w.hit_at:
					w.burning = true
					fx.boom(c.position + Vector3(0, 2, 0), 1.6)
					Sound.i.boom(c.position, 0.8)
				if c.position.z >= w.stop:
					w.state = "ramp"
			"ramp":
				c.ramp.rotation.x = minf(0.35, c.ramp.rotation.x + 1.6 * dt)
				if c.ramp.rotation.x >= 0.349:
					w.state = "wait"
					w.t = 28.0
			"wait":
				w.t -= dt
				if w.t <= 0.0:
					w.state = "out"
					w.t = 14.0
					if w.burning:          # 燒起來的就留在灘頭當殘骸
						_fires.append([c.position + Vector3(0, 2.0, 0), true])
						_waves.erase(w)
			"out":
				w.t -= dt
				c.ramp.rotation.x = maxf(-1.45, c.ramp.rotation.x - 1.6 * dt)
				c.position.z -= 4.0 * dt
				if w.t <= 0.0:
					c.queue_free()
					_waves.erase(w)
