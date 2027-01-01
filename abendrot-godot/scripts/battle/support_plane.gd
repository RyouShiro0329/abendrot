class_name SupportPlane
extends RefCounted
## 天上的一架友軍支援機（battle/support.gd 派、battle/flak.gd 打）：每個部位各有耐久，打掉哪裡就怎麼出事。
## 起因（主人 2027-01-01）：「也要做好部位 這樣被防空系統攻擊的時候才不會是單純的被打完血而已」「飛機那些要符合歷史原型」。
##   發動機　打壞就起火、螺旋槳停下來。雙發機靠另一具照樣飛得完任務，只是變慢、往壞的那邊歪；全壞了就一路往下滑、機腹著地
##   機翼　　斷掉就往斷的那邊翻滾墜落
##   機尾　　斷掉就機頭朝下栽下去
##   砲塔　　打掉就掉下來，不影響飛行
##   機身　　耐久打完就在空中炸開
## 砲彈在哪裡炸開，多半傷到離那裡近的部位；機身骨架跟著受一部分傷。

## 各部位的耐久，佔整架的幾成（機身用整架的耐久）
const SHARE := {"wingL": 0.36, "wingR": 0.36, "engL": 0.2, "engR": 0.2, "eng": 0.42, "tail": 0.34, "tur": 0.2}
const THROUGH := 0.7             # 部位挨的傷，有幾成算到機身
const LAME := 0.74               # 雙發機只剩一具發動機時的速度
const SINK := 3.0                # 斷翼、斷尾之後往下加速（每秒每秒幾公尺的倍數，見 _fall）
const DOOR_OUTER := 1.69         # 彈艙門外片往外翻幾弧度
const DOOR_INNER := 2.29         # 內片再往外摺幾弧度，貼在外片上
## 500 磅炸彈掛在彈艙裡的位置：四枚掛下層，一枚掛上層
const RACK := [Vector3(0.245, -0.82, -0.85), Vector3(-0.245, -0.82, 1.05), Vector3(-0.245, -0.82, -0.85), Vector3(0.245, -0.82, 1.05), Vector3(0.245, -0.34, -0.85)]

var kind := ""
var kit := ""
var node: Node3D
var hp := 0.0
var max_hp := 0.0
var name := ""                       # 廣播怎麼叫它
var parts := {}                      # 部位 → 模型
var health := {}                     # 部位 → 剩多少耐久
var discs := {}                      # 螺旋槳 → 轉起來的那片圓盤
var eggs: Array[MeshInstance3D] = [] # 還掛在彈艙裡的炸彈
var fall := ""                       # 怎麼掉的：glide 失去動力、roll 斷翼、dive 斷尾；空的＝還在飛
var lost := ""                       # 哪一邊壞了（L、R）
var news := ""                       # 要廣播的事，support.gd 念完清掉
var _sink := 0.0
var _spin := 0.0
var _burn := 0.0

func _init(what := "", speaks := "", life := 0.0) -> void:
	kit = what
	name = speaks
	hp = life
	max_hp = life
	if kit == "":
		return
	node = Node3D.new()
	var skin := Support.skins()
	parts = Allies.build(kit, node, skin[0], skin[1])
	var whirl := Allies.whirling(kit)
	for key: String in parts:
		if SHARE.has(key):
			health[key] = life * float(SHARE[key])
		if key.begins_with("prop"):
			discs[key] = _spin_up(parts[key], whirl)
	if kit == "marauder":
		for at: Vector3 in RACK:
			var egg := Support.bomb()
			node.add_child(egg)
			egg.position = at
			eggs.append(egg)

static func _spin_up(hub: MeshInstance3D, whirl: Array[Mesh]) -> MeshInstance3D:
	hub.mesh = whirl[0]
	(hub.get_node("Ident") as MeshInstance3D).mesh = whirl[0]
	var disc := MeshInstance3D.new()
	disc.mesh = whirl[1]
	disc.layers = Gfx.LAYER_COLOR
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hub.add_child(disc)
	return disc

func flying() -> bool:
	return fall == "" and hp > 0.0

## 現在飛多快，是平常的幾成
func pace() -> float:
	return LAME if lost != "" and fall == "" else 1.0

func turn_props(dt: float) -> void:
	for d: Node3D in discs.values():
		d.rotation.z += Allies.WHIRL * dt

## 彈艙門開多少（0 關、1 全開）。parts＝部位 → 模型（戰地百科也用）
static func doors(of: Dictionary, open: float) -> void:
	for side: Array in [["bayL", 1.0], ["bayR", -1.0]]:
		if of.has(side[0]):
			(of[side[0]] as Node3D).rotation.z = DOOR_OUTER * open * float(side[1])
			(of[side[0] + "2"] as Node3D).rotation.z = DOOR_INNER * open * float(side[1])

## 砲彈在 at 炸開：破片多半打到離那裡近的部位，也可能飛去打到別的
func hit(dmg: float, at: Vector3, fx: Fx) -> void:
	if hp <= 0.0 or not is_instance_valid(node) or node.is_queued_for_deletion():      # 砲彈還在路上，飛機已經炸開或飛走了
		return
	var near := ""
	var best := INF
	for key: String in health:
		if float(health[key]) > 0.0:
			var mi: MeshInstance3D = parts[key]
			var p := mi.global_transform.affine_inverse() * at
			var box := mi.mesh.get_aabb()
			var d := (p.distance_to(p.clamp(box.position, box.end)) + 1.0) * randf_range(0.3, 1.7)
			if d < best:
				best = d
				near = key
	wound(near, dmg, fx)

## 某個部位受傷，空的＝只傷到機身。耐久灌得比滿血還多的（測試、錄影）打不壞
func wound(key: String, dmg: float, fx: Fx) -> void:
	if hp > max_hp or hp <= 0.0:
		return
	hp -= dmg * (THROUGH if key != "" else 1.0)
	if key != "":
		health[key] = float(health[key]) - dmg
		if float(health[key]) <= 0.0 and hp > 0.0:
			_break(key, fx)

func _break(key: String, fx: Fx) -> void:
	var side := key.right(1) if key.right(1) in ["L", "R"] else ""
	var at := (parts[key] as MeshInstance3D).global_transform * (parts[key] as MeshInstance3D).mesh.get_aabb().get_center()
	fx.sparks(at, 10, Vector3.UP)
	match key.trim_suffix(side) if side != "" else key:
		"eng":
			fx.fire(at, 1.6)
			_stop("prop" + side)
			_burn = 1.0
			if side == "" or lost != "":
				_drop_out("glide", "%s失去動力，往下掉了" % name)
			else:
				lost = side
				news = "%s%s發動機起火，還飛得動" % [name, _word(side)]
		"wing":
			lost = side
			_tear(key, fx)
			_drop_out("roll", "%s%s機翼斷了" % [name, _word(side)])
		"tail":
			_tear(key, fx)
			_drop_out("dive", "%s機尾斷了" % name)
		"tur":
			_tear(key, fx)

func _word(side: String) -> String:
	return {"L": "左", "R": "右", "": ""}[side]

func _drop_out(how: String, say: String) -> void:
	if fall == "":
		fall = how
		news = say

## 螺旋槳停下來：圓盤拿掉，換回看得到葉片的那一個
func _stop(key: String) -> void:
	if discs.has(key):
		(discs[key] as Node3D).queue_free()
		discs.erase(key)
		var hub: MeshInstance3D = parts[key]
		hub.mesh = Allies.mesh(kit + "_prop")
		(hub.get_node("Ident") as MeshInstance3D).mesh = hub.mesh

## 整個部位扯下來，裝在上面的（機翼上的發動機、螺旋槳）一起掉
func _tear(key: String, fx: Fx) -> void:
	var mi: MeshInstance3D = parts[key]
	var gone := parts.keys().filter(func(k: String) -> bool: return parts[k] == mi or mi.is_ancestor_of(parts[k]))
	for k: String in gone:
		_stop(k)
		health.erase(k)
		parts.erase(k)
	Wreckage.fling(mi, fx, node.global_position, node.global_basis.z * 14.0)

## 冒煙、起火：壞掉的發動機一路拖著黑煙；機身傷得重也會冒煙
func smoke(fx: Fx, dt: float, vel: Vector3) -> void:
	var p := node.global_position
	if hp < max_hp * 0.65 and randf() < dt * 8.0:
		fx.smoke(p, 1, 1.6 if hp < max_hp * 0.35 else 1.0, Color(0.16, 0.15, 0.14), 2.0)
	if _burn > 0.0:
		for key: String in ["eng", "engL", "engR"]:
			if parts.has(key) and float(health.get(key, 1.0)) <= 0.0:
				var mi: MeshInstance3D = parts[key]
				var at := mi.global_transform * mi.mesh.get_aabb().get_center() - node.global_basis.z * 0.6
				if randf() < dt * 14.0:
					fx.smoke(at, 1, 1.3, Color(0.13, 0.12, 0.11), 2.4, 1.0, 1.6, 0.95, vel * 0.45)
				if randf() < dt * 16.0:
					fx.fire(at, 0.8, vel * 0.9)

## 壞一具發動機：機身往壞的那邊歪一點
func lean(dt: float) -> void:
	var want := 0.0 if lost == "" else (-0.13 if lost == "L" else 0.13)
	node.rotation.z = move_toward(node.rotation.z, want, dt * 0.1)

## 正在往下掉。回傳落地了沒有
func falling(dt: float, speed: float, fx: Fx) -> bool:
	var ahead := node.global_basis.z
	var drop := {"glide": 3.2, "roll": 9.0, "dive": 11.0}[fall] as float
	_sink = move_toward(_sink, {"glide": 13.0, "roll": 34.0, "dive": 42.0}[fall], drop * dt)
	_spin = move_toward(_spin, {"glide": 0.0, "roll": 3.4, "dive": 0.5}[fall], dt * 2.2)
	var flat := Vector3(ahead.x, 0, ahead.z).normalized()
	node.position += flat * speed * (0.85 if fall != "dive" else 0.6) * dt + Vector3.DOWN * _sink * dt
	node.rotation.x = move_toward(node.rotation.x, {"glide": 0.16, "roll": 0.7, "dive": 1.15}[fall], dt * {"glide": 0.12, "roll": 0.4, "dive": 0.75}[fall])
	node.rotate_object_local(Vector3.BACK, _spin * dt * (1.0 if lost == "R" else -1.0))
	if fall != "glide" and randf() < dt * 16.0:
		fx.smoke(node.global_position, 1, 1.5, Color(0.14, 0.13, 0.12), 2.4)
		if randf() < 0.5:
			fx.fire(node.global_position, 1.0)
	return node.position.y - 1.2 <= Gfx.height(node.position.x, node.position.z)

## 炸開、散成各部位掉下來
func burst(fx: Fx, vel: Vector3) -> void:
	for d: Node3D in discs.values():
		d.free()
	discs.clear()
	hp = 0.0
	Wreckage.scatter(node, fx, vel)
	node.queue_free()
