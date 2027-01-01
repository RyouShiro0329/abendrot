class_name Support
extends Node
## 友軍支援（照舊版 support.js）：在戰術地圖上選一種支援、點一個 100 公尺的格子、確認派機。
## 每次出擊：空投 2 次、維修箱 1 次、偵察 2 次、轟炸 1 次，沒有冷卻。飛機從登陸點南方外海進場，直線飛到目標格，飛過頭 260 公尺後離開。
## 空投：補給托盤掛降落傘落下，走到 6 公尺內領取，全部武器補滿（不回耐久）。
## 維修箱：同樣空投，走到旁邊備件補滿；有裝甲板被打飛時箱子會留著，停在旁邊按「維修」換上新的（battle/repair.gd）。
## 什麼都不缺的時候走過去不會領，箱子留著，需要時再來（_spare_it 只提醒一次）。
## 偵察：目標周圍 ±150 公尺的敵人在戰術地圖上標成橘點。轟炸：投 5 枚炸彈，24 公尺內的敵人受爆風，座機不受傷。
## 敵方防空（88 砲、Opel 卡車上的 3.7 公分砲、2 公分四聯裝）射程內會打飛機（battle/flak.gd），打掉就沒有效果。
## 飛行期間介面多一顆「按住看」鍵，鏡頭改看最近的那架（world/camera_rig.gd 的 watch）。

## kit＝哪一架（world/allies.gd 的 KITS，一比一）；engine＝引擎聲的音高
const KINDS := {
	"drop": {"n": "空投", "plane": "運輸機", "quota": 2, "hp": 260.0, "speed": 32.0, "kit": "skytrain"},
	"fix": {"n": "維修箱", "plane": "運輸機", "quota": 1, "hp": 260.0, "speed": 32.0, "kit": "skytrain"},
	"recon": {"n": "偵察", "plane": "偵察機", "quota": 2, "hp": 110.0, "speed": 52.0, "kit": "mustang"},
	"bomb": {"n": "轟炸", "plane": "轟炸機", "quota": 1, "hp": 220.0, "speed": 38.0, "kit": "marauder"},
}
const ALTITUDE := 32.0           # 比附近的地勢高多少（battle/flight_level.gd）
const BOMB := {"count": 5, "gap": 0.22, "speed": 22.0, "fall": 22.0}      # 一次幾顆、隔幾秒一顆、離機後往前每秒幾公尺、往下加速
const CHUTE := Vector3(0, 1.76, 0)    # 降落傘的吊繩收在箱子頂上哪裡
const UNFURL := 0.9              # 降落傘幾秒張開：剛離機時是收著的，張開前掉得快，才不會撞上機尾
const BAY := Vector3(0, -1.1, 0.1)     # 炸彈從彈艙哪裡掉出來（前彈艙的中間）
const DOOR := Vector3(3.0, -1.2, -6.5)      # 補給托盤從左後方的貨艙門推出去：艙門中心在 (1.07, 1.25, -6.5)，托盤有三公尺寬，放在門外側
const OUTSIDE := 80.0            # 從地圖南緣外幾公尺飛進來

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
	var climb := 0.0               # 現在每秒爬升幾公尺
	var discs: Array[Node3D] = []  # 轉起來的螺旋槳

var battle: Node
var combat: Combat
var fx: Fx
var world: Node3D
var left := {"drop": 2, "fix": 1, "recon": 2, "bomb": 1}
var marked := {}                 # 被偵察到的敵人（戰術地圖標成橘點）
var recon_cells: Array = []      # 偵察過的格子中心
var _flights: Array[Flight] = []
var _crates: Array = []          # [節點, 目標高度, 降落傘節點, 種類（drop 彈藥、fix 維修箱）]
var _bombs: Array = []           # [節點, 速度]
var flak := Flak.new()

func _ready() -> void:
	flak.combat = combat
	flak.fx = fx

## 第 col 欄、第 row 列（從 0 算，北邊是第 0 列）格子的名稱與中心
static func cell_name(col: int, row: int) -> String:
	return MapGeo.cell_name(col, row)

static func cell_center(col: int, row: int) -> Vector3:
	return MapGeo.cell_center(col, row)

## 開發測試用：最近的一架支援機離某一點多遠（水平距離）
func nearest(to: Vector3) -> float:
	var best := INF
	for f in _flights:
		best = minf(best, Vector2(f.node.position.x - to.x, f.node.position.z - to.z).length())
	return best

## 離座機最近、還在天上的那一架（「按住看」用），沒有就是 null
func nearest_flight() -> Flight:
	var best: Flight = null
	for f in _flights:
		if best == null or f.node.position.distance_squared_to(combat.player.pos) < best.node.position.distance_squared_to(combat.player.pos):
			best = f
	return best

## 空投要落在哪：從格子中心往外找，要在水面以上、周圍 3 公尺夠平、離場景物件與敵人夠遠（照舊版 supplySpot）。找不到回傳 INF
func drop_spot(center: Vector3) -> Vector3:
	const TRY := [0.0, 12.0, -12.0, 26.0, -26.0, 40.0, -40.0]
	for dz: float in TRY:
		for dx: float in TRY:
			var x := center.x + dx
			var z := center.z + dz
			var y := Gfx.height(x, z)
			if y < 0.8 or absf(Gfx.height(x + 3, z) - Gfx.height(x - 3, z)) > 2.0 or absf(Gfx.height(x, z + 3) - Gfx.height(x, z - 3)) > 2.0:
				continue
			if battle.map.terrain_data.deep(x, z):
				continue
			var blocked := false
			for i in battle.map.props_near(x, z):
				var p: Dictionary = battle.map.prop_info[i]
				if p.kind != "flat" and Vector2(x - p.x, z - p.z).length() < float(p.get("r", 2.0)) + 4.0:
					blocked = true
					break
			for u in combat.units:
				if u.alive and Vector2(x - u.pos.x, z - u.pos.z).length() < 12.0:
					blocked = true
					break
			if not blocked:
				return Vector3(x, y, z)
	return Vector3.INF

## 補給托盤，上面張著降落傘（子節點 chute，落地時拿掉）。戰地百科的運輸機也用這一份
static func pallet() -> Node3D:
	var box := crate()
	var chute := _loose("skytrain_chute")
	chute.name = "chute"
	chute.position = CHUTE
	chute.scale = Vector3(0.08, 0.1, 0.08)
	box.add_child(chute)
	return box

## 降落傘張開一點，回傳張開了多少（0～1）
static func unfurl(chute: Node3D, dt: float) -> float:
	var open := minf(1.0, chute.scale.y + dt / UNFURL)
	chute.scale = Vector3(maxf(0.08, open * open), open, maxf(0.08, open * open))
	return open

## 沒有掛傘的補給箱
static func crate() -> MeshInstance3D:
	return _loose("skytrain_crate")

static func _loose(file: String) -> MeshInstance3D:
	var skin := skins()
	var mi := MeshInstance3D.new()
	mi.mesh = Allies.mesh(file)
	Gfx.dress(mi, skin[0], skin[1])
	return mi

## 盟軍模型穿的材質：[顏色, 編號]
static func skins() -> Array[ShaderMaterial]:
	var skin := ShaderMaterial.new()
	skin.shader = Gfx.UNIT_SHADER
	return [skin, Gfx.ident_material(Gfx.next_obj(), 0.0)]

## 飛在天上的一架：每個部位各自一個模型（被打下來會散開），螺旋槳換成轉起來的樣子。discs 收那幾片會轉的
static func craft(kit: String, discs: Array[Node3D]) -> Node3D:
	var node := Node3D.new()
	var skin := skins()
	var parts := Allies.build(kit, node, skin[0], skin[1])
	var whirl := Allies.whirling(kit)
	for key: String in parts:
		if key.begins_with("prop"):
			var hub: MeshInstance3D = parts[key]
			hub.mesh = whirl[0]
			(hub.get_node("Ident") as MeshInstance3D).mesh = whirl[0]
			var disc := MeshInstance3D.new()
			disc.mesh = whirl[1]
			disc.layers = Gfx.LAYER_COLOR
			disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hub.add_child(disc)
			discs.append(disc)
	return node

## 一枚 500 磅炸彈
static func bomb() -> MeshInstance3D:
	return _loose("marauder_bomb")

## 還沒領的空投箱（地圖標記、畫面上的方位提示用）：[{at 落點, kind, falling 還在傘下}]
func supplies() -> Array:
	var out := []
	for c in _crates:
		var p := (c[0] as Node3D).position
		out.append({"at": Vector3(p.x, float(c[1]), p.z), "kind": c[3], "falling": p.y > float(c[1])})
	return out

func _spare_it(node: Node3D, why: String) -> void:
	if not node.has_meta("told"):
		node.set_meta("told", true)
		combat.announced.emit("%s　箱子先留著，需要時再來拿" % why)

func can_send(kind: String) -> bool:
	return int(left.get(kind, 0)) > 0 and combat.player.alive

## 派機。回傳有沒有派成
func send(kind: String, col: int, row: int) -> bool:
	if not can_send(kind):
		combat.announced.emit("無法派機，請確認剩餘次數或另選目標格")
		return false
	var target := cell_center(col, row)
	if kind == "drop" or kind == "fix":
		target = drop_spot(target)
		if target == Vector3.INF:
			combat.announced.emit("%s 格找不到能空投的平地，換一格再試" % cell_name(col, row))
			return false
	left[kind] = int(left[kind]) - 1
	var k: Dictionary = KINDS[kind]
	var f := Flight.new()
	f.kind = kind
	f.cell = cell_name(col, row)
	f.target = target
	f.target.y = Gfx.height(f.target.x, f.target.z)
	var dz: Dictionary = battle.map.drop_zone(Game.drop_zone)
	var start := Vector3(float(dz.x), ALTITUDE, -MapGeo.half_z - OUTSIDE)      # 從南邊外海進來
	f.dir = Vector3(f.target.x - start.x, 0, f.target.z - start.z).normalized()
	f.hp = float(k.hp)
	f.max_hp = f.hp
	f.bombs = BOMB.count if kind == "bomb" else 0
	f.node = craft(str(k.kit), f.discs)
	f.node.position = start
	f.node.rotation.y = atan2(f.dir.x, f.dir.z)
	world.add_child(f.node)
	_flights.append(f)
	combat.announced.emit("%s前往 %s" % [str(k.n), f.cell])
	return true

func _process(dt: float) -> void:
	flak.step(dt)
	for f in _flights.duplicate():
		_fly(f, dt)
	for c in _crates.duplicate():
		var node: Node3D = c[0]
		if node.position.y > float(c[1]):
			var open := 1.0
			if is_instance_valid(c[2]):
				open = unfurl(c[2], dt)
			node.position.y = maxf(float(c[1]), node.position.y - lerpf(16.0, 10.0, open) * dt)
			node.rotation.z = sin(node.position.y * 0.24) * 0.08      # 吊在傘下慢慢晃
			if node.position.y <= float(c[1]) and is_instance_valid(c[2]):
				node.rotation.z = 0.0
				(c[2] as Node3D).queue_free()      # 落地，收掉降落傘
				Sound.i.play("crate", 0.8, 1.0, node.position)
		elif combat.player.alive and combat.player.pos.distance_to(node.position) < 6.0:
			if c[3] == "fix":
				if not battle.pilot.repair.take_crate(node):
					if battle.pilot.repair.crate != node:
						_spare_it(node, "備件是滿的")
					continue                       # 還有裝甲板要換，或什麼都不缺：箱子留著
			elif battle.pilot.stocked():
				_spare_it(node, "彈藥是滿的")
				continue
			else:
				battle.pilot.resupply(1.0)
				combat.announced.emit("空投補給已領取")
				Sound.i.play("parts", 0.4)
			node.queue_free()
			_crates.erase(c)
	for b in _bombs.duplicate():
		var node: Node3D = b[0]
		var v: Vector3 = b[1]
		v.y -= BOMB.fall * dt
		b[1] = v
		node.position += v * dt
		node.look_at(node.position + v, Vector3.UP, true)      # 彈頭在 +z
		if node.position.y <= Gfx.height(node.position.x, node.position.z):
			var at := Vector3(node.position.x, Gfx.height(node.position.x, node.position.z) + 0.3, node.position.z)
			fx.boom(at, 3.8)              # 照「火球大小＝爆風範圍」：16 公尺 × 0.24（fx/impact.gd）
			for u: Unit in combat.units.duplicate():
				if u.alive and u.pos.distance_to(at) < 24.0:
					combat.splash(u, at, 16.0, 95.0 * (1.06 if combat.tagged(u) else 1.0), null, "友軍轟炸")
			node.queue_free()
			_bombs.erase(b)

## 轟炸機離目標多遠要開始投：炸彈往下掉時還會往前飛，中間那一顆要落在目標上
func _lead(f: Flight) -> float:
	var sec := sqrt(2.0 * maxf(1.0, f.node.position.y - 1.5 - f.target.y) / BOMB.fall)
	return BOMB.speed * sec + (BOMB.count - 1) * 0.5 * BOMB.gap * float(KINDS.bomb.speed)

func _fly(f: Flight, dt: float) -> void:
	var k: Dictionary = KINDS[f.kind]
	f.node.position += f.dir * float(k.speed) * dt
	var at := f.node.position
	f.climb = FlightLevel.climb(at.y, FlightLevel.ground(at.x, at.z) + ALTITUDE, f.climb, 6.0, 6.0, 1.5, dt)      # 看前後一大片的地勢慢慢爬升、下降，機頭跟著抬
	f.node.position.y += f.climb * dt
	f.node.rotation.x = -atan2(f.climb, float(k.speed))
	for d in f.discs:
		d.rotation.z += Allies.WHIRL * dt
	var p := f.node.position
	Sound.i.engine(f.node.get_instance_id(), "prop", 1.0, float(k.speed) / 36.0, p, dt)      # 從頭上飛過去聽得到，運輸機比較沉、偵察機比較尖
	flak.engage(f, p, f.dir * float(k.speed), dt)
	if f.hp < f.max_hp * 0.65 and randf() < dt * 8.0:
		fx.smoke(p, 1, 1.6 if f.hp < f.max_hp * 0.35 else 1.0, Color(0.16, 0.15, 0.14), 2.0)
	if f.hp < f.max_hp * 0.35 and randf() < dt * 6.0:
		fx.fire(p, 1.0)
	if f.hp <= 0.0:
		fx.boom(p, 3.2)
		combat.announced.emit("%s遭防空火力擊落 %s" % [str(k.n), f.cell])
		for d in f.discs:
			d.free()
		Wreckage.scatter(f.node, fx, f.dir * float(k.speed) * 0.5)      # 解體掉下來，不是憑空消失
		f.node.queue_free()
		_flights.erase(f)
		return
	var along := (f.target - p).dot(f.dir)
	if not f.done and along <= (_lead(f) if f.kind == "bomb" else (DOOR.z if f.kind != "recon" else 0.0)):
		f.done = true
		match f.kind:
			"drop", "fix":
				var box := pallet()
				box.position = f.node.global_transform * DOOR
				world.add_child(box)
				_crates.append([box, Gfx.height(box.position.x, box.position.z), box.get_node("chute"), f.kind])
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
			f.bomb_tick = BOMB.gap
			var side := Vector3(f.dir.z, 0, -f.dir.x) * (f.bombs - 3) * 3.6      # 離開彈艙後往兩側散開，落地時左右差 6 公尺
			var egg := bomb()
			world.add_child(egg)
			egg.global_transform = Transform3D(Basis(Vector3.UP, f.node.rotation.y), f.node.global_transform * BAY)
			_bombs.append([egg, f.dir * BOMB.speed + side])
			f.bombs -= 1
			if f.bombs == 0:
				combat.announced.emit("%s已完成 %s" % [str(k.n), f.cell])
	if along < -260.0:
		f.node.queue_free()
		_flights.erase(f)
