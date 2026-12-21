class_name Support
extends Node
## 友軍支援（照舊版 support.js）：在戰術地圖上選一種支援、點一個 100 公尺的格子、確認派機。
## 每次出擊：空投 2 次、偵察 2 次、轟炸 1 次，沒有冷卻。飛機從登陸點南方外海進場，直線飛到目標格，飛過頭 260 公尺後離開。
## 空投：補給托盤掛降落傘落下，走到 6 公尺內領取，全部武器補滿（不回耐久）。
## 偵察：目標周圍 ±150 公尺的敵人在戰術地圖上標成橘點。轟炸：投 5 枚炸彈，24 公尺內的敵人受爆風，座機不受傷。
## 敵方防空（88 砲、Opel 卡車上的 3.7 公分砲、2 公分四聯裝）射程內會打飛機，打掉就沒有效果。
## 還沒搬：按住看飛機的鏡頭、戰術地圖上的防空射程圈、空投找不到平坦位置時的提示。

const KINDS := {
	"drop": {"n": "空投", "quota": 2, "hp": 260.0, "speed": 32.0, "hull": "x_plane", "prop": "x_prop", "props": [Vector3(-2.3, 0.4775, 1.05), Vector3(-1.15, 0.44875, 1.05), Vector3(1.15, 0.44875, 1.05), Vector3(2.3, 0.4775, 1.05)], "spin": 31.0},
	"recon": {"n": "偵察", "quota": 2, "hp": 110.0, "speed": 52.0, "hull": "xr_hull", "prop": "xr_prop", "props": [Vector3(0, 0, 1.2)], "spin": 38.0},
	"bomb": {"n": "轟炸", "quota": 1, "hp": 220.0, "speed": 38.0, "hull": "xb_hull", "prop": "xb_prop", "props": [Vector3(-0.88, 0.07, 0.96), Vector3(0.88, 0.07, 0.96)], "spin": 34.0},
}
## 防空：［射程, 開火間隔, 傷害］
const FLAK := {"flak88": [260.0, 2.2, 85.0], "opel": [180.0, 0.42, 20.0], "fv38": [150.0, 0.16, 7.0]}
const COLUMNS := "ABCDEFGHJK"

class Flight:
	var kind := ""
	var node: Node3D
	var target := Vector3.ZERO
	var dir := Vector3.ZERO
	var hp := 0.0
	var max_hp := 0.0
	var done := false
	var cell := ""
	var bombs := 0
	var bomb_tick := 0.0
	var cooldowns := {}          # 防空單位 → 下次開火還要多久

var battle: Node
var combat: Combat
var fx: Fx
var world: Node3D
var left := {"drop": 2, "recon": 2, "bomb": 1}
var marked := {}                 # 被偵察到的敵人（戰術地圖標成橘點）
var recon_cells: Array = []      # 偵察過的格子中心
var _flights: Array[Flight] = []
var _crates: Array = []          # [節點, 目標高度, 降落傘節點]
var _bombs: Array = []           # [節點, 速度]

## 第 col 欄、第 row 列（從 0 算，北邊是第 0 列）格子的名稱與中心
static func cell_name(col: int, row: int) -> String:
	return "%s%d" % [COLUMNS[clampi(col, 0, 9)], row + 1]

static func cell_center(col: int, row: int) -> Vector3:
	return Vector3(col * 100.0 - 450.0, 0, 700.0 - row * 100.0)

## 開發測試用：最近的一架支援機離某一點多遠（水平距離）
func nearest(to: Vector3) -> float:
	var best := INF
	for f in _flights:
		best = minf(best, Vector2(f.node.position.x - to.x, f.node.position.z - to.z).length())
	return best

func can_send(kind: String) -> bool:
	return int(left.get(kind, 0)) > 0 and combat.player.alive

## 派機。回傳有沒有派成
func send(kind: String, col: int, row: int) -> bool:
	if not can_send(kind):
		combat.announced.emit("無法派機，請確認剩餘次數或另選目標格")
		return false
	left[kind] = int(left[kind]) - 1
	var k: Dictionary = KINDS[kind]
	var f := Flight.new()
	f.kind = kind
	f.cell = cell_name(col, row)
	f.target = cell_center(col, row)
	if kind == "drop":                 # 空投：在格子裡找一塊不是深水、不太陡的地方
		for off: Vector2 in [Vector2.ZERO, Vector2(12, 0), Vector2(-12, 0), Vector2(0, 12), Vector2(0, -12), Vector2(26, 26), Vector2(-26, -26), Vector2(40, 0), Vector2(0, 40)]:
			var q := f.target + Vector3(off.x, 0, off.y)
			if not battle.map.terrain_data.deep(q.x, q.z) and not battle.map.terrain_data.steep(q.x, q.z):
				f.target = q
				break
	f.target.y = Gfx.height(f.target.x, f.target.z)
	var dz: Dictionary = battle.map.drop_zone(Game.drop_zone)
	var start := Vector3(float(dz.x), f.target.y + 32.0, -780.0)
	f.dir = Vector3(f.target.x - start.x, 0, f.target.z - start.z).normalized()
	f.hp = float(k.hp)
	f.max_hp = f.hp
	f.bombs = 5 if kind == "bomb" else 0
	f.node = ModelKit.plane(str(k.hull), str(k.prop), k.props, 5.0)
	f.node.position = start
	f.node.rotation.y = atan2(f.dir.x, f.dir.z)
	world.add_child(f.node)
	_flights.append(f)
	combat.announced.emit("%s前往 %s" % [str(k.n), f.cell])
	Sound.i.play("plane", 0.8, 1.0, start)
	return true

func _process(dt: float) -> void:
	for f in _flights.duplicate():
		_fly(f, dt)
	for c in _crates.duplicate():
		var node: Node3D = c[0]
		if node.position.y > float(c[1]):
			node.position.y = maxf(float(c[1]), node.position.y - 10.0 * dt)
			if node.position.y <= float(c[1]) and is_instance_valid(c[2]):
				(c[2] as Node3D).queue_free()      # 落地，收掉降落傘
		elif combat.player.alive and combat.player.pos.distance_to(node.position) < 6.0:
			battle.pilot.resupply(1.0)
			combat.announced.emit("空投補給已領取")
			node.queue_free()
			_crates.erase(c)
	for b in _bombs.duplicate():
		var node: Node3D = b[0]
		var v: Vector3 = b[1]
		v.y -= 22.0 * dt
		b[1] = v
		node.position += v * dt
		node.look_at(node.position + v)
		if node.position.y <= Gfx.height(node.position.x, node.position.z):
			var at := Vector3(node.position.x, Gfx.height(node.position.x, node.position.z) + 0.3, node.position.z)
			fx.boom(at, 2.2)
			fx.scorch(at, 3.0)
			Sound.i.boom(at, 1.2)
			for u: Unit in combat.units.duplicate():
				if u.alive and u.pos.distance_to(at) < 24.0:
					combat.splash(u, at, 16.0, 95.0)
			node.queue_free()
			_bombs.erase(b)

func _fly(f: Flight, dt: float) -> void:
	var k: Dictionary = KINDS[f.kind]
	f.node.position += f.dir * float(k.speed) * dt
	ModelKit.spin(f.node, float(k.spin), dt)
	var p := f.node.position
	# 敵方防空（不看視線）
	for u in combat.units:
		var eid := str(u.data.get("eid", ""))
		if not u.alive or not FLAK.has(eid) or u.pos.distance_to(Vector3(p.x, u.pos.y, p.z)) > float(FLAK[eid][0]):
			continue
		f.cooldowns[u] = float(f.cooldowns.get(u, 0.0)) - dt
		if float(f.cooldowns[u]) <= 0.0:
			f.cooldowns[u] = float(FLAK[eid][1])
			f.hp -= float(FLAK[eid][2])
			fx.smoke(p + Vector3(randf_range(-6, 6), randf_range(-3, 3), randf_range(-6, 6)), 2, 1.2, Color(0.2, 0.2, 0.2), 1.2)
	if f.hp < f.max_hp * 0.65 and randf() < dt * 8.0:
		fx.smoke(p, 1, 1.6 if f.hp < f.max_hp * 0.35 else 1.0, Color(0.16, 0.15, 0.14), 2.0)
	if f.hp < f.max_hp * 0.35 and randf() < dt * 6.0:
		fx.fire(p, 1.0)
	if f.hp <= 0.0:
		fx.boom(p, 2.0)
		Sound.i.boom(p, 1.0)
		combat.announced.emit("%s遭防空火力擊落 %s" % [str(k.n), f.cell])
		f.node.queue_free()
		_flights.erase(f)
		return
	var along := (f.target - p).dot(f.dir)
	if not f.done and along <= (30.0 if f.kind == "bomb" else 0.0):
		f.done = true
		match f.kind:
			"drop":
				var crate := ModelKit.part("xc_crate")
				var chute := ModelKit.part("xc_chute")
				chute.position = Vector3(0, 0.88, 0)
				crate.add_child(chute)
				crate.scale = Vector3.ONE * 2.0
				crate.position = Vector3(f.target.x, p.y, f.target.z)
				world.add_child(crate)
				_crates.append([crate, f.target.y, chute])
			"recon":
				var found := 0
				for u in combat.units:
					if u.alive and absf(u.pos.x - f.target.x) <= 150.0 and absf(u.pos.z - f.target.z) <= 150.0:
						marked[u] = true
						found += 1
				recon_cells.append(f.target)
				if found > 0:
					battle.add_xp(15)
		if f.kind != "bomb":
			combat.announced.emit("%s已完成 %s" % [str(k.n), f.cell])
	if f.bombs > 0 and f.done:
		f.bomb_tick -= dt
		if f.bomb_tick <= 0.0:
			f.bomb_tick = 0.22
			var side := Vector3(f.dir.z, 0, -f.dir.x) * (f.bombs - 3) * 6.0
			var bomb := ModelKit.part("xb_bomb")
			bomb.scale = Vector3.ONE * 2.0
			bomb.position = p + side + Vector3(0, -1.5, 0)
			world.add_child(bomb)
			_bombs.append([bomb, f.dir * 22.0])
			f.bombs -= 1
			if f.bombs == 0:
				combat.announced.emit("%s已完成 %s" % [str(k.n), f.cell])
	if along < -260.0:
		f.node.queue_free()
		_flights.erase(f)
