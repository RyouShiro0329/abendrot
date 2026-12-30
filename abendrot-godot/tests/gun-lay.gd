extends "res://tests/battle_case.gd"
# 曲射火砲開火時，砲管真的抬到砲彈射出去的角度（主人 2026-12-29：大口徑火砲在百科裡平射，飛出去的砲彈卻是曲線的）。
# 每一種會曲射的單位都真的打幾發，在開火那一刻量三件事：
#   砲管實際指向（拿模型節點的世界座標算，不讀程式變數）和砲彈初速方向差幾度（仰角、方位分開量）、砲彈從離真砲口多遠的地方出來、砲管每一幀最多動幾度（要平滑，不能瞬間跳）。
# 真砲口與砲管軸線是從模型網格量出來的（下面的 BORE），和遊戲程式裡用的數字分開寫，互相對照。
# 用法：戰場 …-s tests/gun-lay.gd -- --norotate --battle --seed=3 --part=mort|rock|heavy --nocine --nofoes --at=-330,60 --grace=0
#       百科 …-s tests/gun-lay.gd -- --norotate --menu=book        加 --only=檔名 只測一種；加 --table 印出每一發

## 砲管在哪個網格上、真砲口在那個網格的哪裡、砲管軸線比網格的前方仰起幾度（迫擊砲的管子是和轉盤做在一起的）
const BORE := {
	"emp_gw34": ["root/body/n2/tur/parts_tt_mesh", Vector3(0, 0.107, 0.161), 60.0],
	"emp_tbmo": ["root/body/n2/tur/parts_mo_mesh", Vector3(0, 0.0696, 0.0776), 70.0],
	"mob_fm": ["root/body/n2/tur/n12/parts_tube_mesh", Vector3(0, 0, 0.944), 0.0],
	"mob_ms": ["root/body/n2/n3/n6/parts_gun_mesh", Vector3(0, 0, 7.152), 0.0],
	"emp_lefh": ["root/body/n2/tur/arm/parts_gun_mesh", Vector3(0, 0, 1.66), 0.0],
	"emp_sfh": ["root/body/n2/tur/arm/parts_gun_mesh", Vector3(0, 0, 2.473), 0.0],
	"emp_m272": ["root/body/n2/tur/arm/parts_gun_mesh", Vector3(0, 0, 3.202), 0.0],
}
const FIELD := {"mort": ["emp_gw34", "emp_tbmo", "mob_fm"], "rock": ["emp_nw41", "mob_tk"], "heavy": ["emp_m272", "emp_sfh"]}
const AWAY := {"emp_tbmo": 45.0, "emp_nw41": 150.0, "mob_tk": 150.0, "emp_sfh": 165.0}      # 重榴彈砲：落點加上座標誤差與散布都要在 Theater.SEEN（230 公尺）以內，再遠砲彈就不是從砲口出來的
const ALIGN := 2.0               # 砲管和砲彈最多差幾度
const LOOSE := {"mob_tk": 4.0}   # 發射框固定朝車頭，火箭沒有導引，左右允許散開一點
const MOUTH := 0.35              # 砲彈離真砲口最多幾公尺
const JUMP := 1.5                # 砲管每一幀最多動幾度

## 一發：砲管仰角、砲彈仰角、仰角差、方位差（度）、離砲口（公尺）
class Shot:
	var barrel := 0.0
	var shell := 0.0
	var up := 0.0
	var side := 0.0
	var off := 0.0

func _run() -> void:
	if not DevArgs.has("menu"):
		await super()
		return
	await wait(40)
	await _book(_menu(root))
	print("戰場檢查 全部通過" if fails == 0 else "戰場檢查 有 %d 項失敗" % fails)
	quit(1 if fails else 0)

func _menu(n: Node) -> Menu:
	if n is Menu:
		return n
	for c in n.get_children():
		var r := _menu(c)
		if r:
			return r
	return null

## 這台單位所有曲射武器的砲口：[砲管節點, 真砲口在節點上的位置, 軸線在節點上的方向]。要在開始動作之前先記下來
func _barrels(u: Unit, file: String) -> Array:
	if BORE.has(file):
		var a := deg_to_rad(float(BORE[file][2]))
		return [[u.get_node(BORE[file][0]), BORE[file][1], Vector3(0, sin(a), cos(a))]]
	var out := []
	for w: Dictionary in BookArms.of(u):
		if BookArms.ARC.has(str(w.kind)):
			for path: NodePath in w.muz:
				var m := u.get_node(path) as Node3D
				out.append([m.get_parent(), m.position, Vector3(0, 0, 1)])
	return out

static func _dir(b: Array) -> Vector3:
	return ((b[0] as Node3D).global_basis * (b[2] as Vector3)).normalized()

static func _deg(v: Vector3) -> float:
	return rad_to_deg(asin(clampf(v.normalized().y, -1.0, 1.0)))

## 砲管對車身的仰角（扣掉車身的俯仰：開砲時車身會往後仰一下，那是後座，不是砲管在跳）
static func _lift(u: Unit, b: Array) -> float:
	var hull := u.get_node(u.data.body) as Node3D
	return _deg(hull.global_basis.inverse() * _dir(b))

## 砲彈從 at 以 v 射出：和離它最近的那根砲管比
func _compare(barrels: Array, at: Vector3, v: Vector3) -> Shot:
	var s := Shot.new()
	s.off = INF
	for b: Array in barrels:
		var mouth: Vector3 = (b[0] as Node3D).global_transform * (b[1] as Vector3)
		if mouth.distance_to(at) < s.off:
			var d := _dir(b)
			s.off = mouth.distance_to(at)
			s.barrel = _deg(d)
			s.shell = _deg(v)
			s.up = absf(s.shell - s.barrel)
			s.side = absf(rad_to_deg(angle_difference(atan2(d.x, d.z), atan2(v.x, v.z)))) if Vector2(d.x, d.z).length() > 0.01 else 0.0
	return s

func _judge(where: String, u: Unit, file: String, shots: Array[Shot], need: int, jump: float) -> void:
	var w := Shot.new()
	for s in shots:
		if DevArgs.has("table"):
			print("　%s　砲管 %.1f°　砲彈 %.1f°　仰角差 %.1f°　方位差 %.1f°　離砲口 %.2f 公尺" % [u.data.name, s.barrel, s.shell, s.up, s.side, s.off])
		if s.up >= w.up:
			w.barrel = s.barrel
			w.shell = s.shell
		w.up = maxf(w.up, s.up)
		w.side = maxf(w.side, s.side)
		w.off = maxf(w.off, s.off)
	say(shots.size() >= need and w.up <= ALIGN and w.side <= float(LOOSE.get(file, ALIGN)) and w.off <= MOUTH and jump <= JUMP, "%s %s 砲彈沿著砲管飛出去" % [where, u.data.name],
		"%d 發　砲管 %.1f°、砲彈 %.1f°　最多差：仰角 %.1f°、方位 %.1f°　離砲口 %.2f 公尺　砲管每幀最多動 %.1f°" % [shots.size(), w.barrel, w.shell, w.up, w.side, w.off, jump])

# ── 戰場 ──

func cases() -> void:
	bt._ended = true
	bt.ai.grace = 0.0
	bt.events._raid = INF
	bt.events._deck._left = INF
	Supply.frozen = true
	await seconds(0.5)
	for file: String in FIELD[DevArgs.text("part", "mort")]:
		if DevArgs.text("only", file) == file:
			await _field(file)

func _field(file: String) -> void:
	var me: Vector3 = bt.player.pos
	var u: Unit = bt.spawn(file, me.x, me.z + float(AWAY.get(file, 130.0)), PI - 0.5)      # 故意沒對準：要自己轉過來
	bt.combat.units.append(u)
	var mode := str(Spec.of(u).mode)
	var squad: Squad = bt.ai.new_squad("甲砲兵陣地" if mode == "how" else "比對", {"r": [[u.pos.x, u.pos.z]]})      # 重砲由戰區連動下令（battle/theater.gd），認小隊名稱
	bt.ai.join(u, squad)
	var b: Object = bt.ai.brain(u)
	b.cooldown = 7.0
	bt.theater._arty = 9.0
	var barrels := _barrels(u, file)
	var stand := u.pos
	var known := {}
	var shots: Array[Shot] = []
	var need := {"mort": 3, "rock": 6, "coast": 1, "how": 2}[mode] as int
	var before := NAN
	var jump := 0.0
	var low := INF
	var lit := 0                        # 擊發那一刻砲口亮起來的有幾發
	var hidden := 0                     # 同一刻別處正好有爆炸，看不出來的有幾發：照亮周圍的光全場只有一個（fx.gd 的 _flash）。不算數，多打一發補上
	for f in 75 * 30:
		squad.fighting = mode != "how"
		if f > 45:                      # 前面先不回報座標：看它本來擺什麼姿勢、怎麼抬起來
			bt.ai.force_report()
		for k in bt.player.parts:
			(bt.player.parts[k] as Part).hp = (bt.player.parts[k] as Part).max_hp
		u.pos = Vector3(stand.x, u.pos.y, stand.z)
		await process_frame
		var now := _deg(_dir(barrels[0]))
		if f > 15:                      # 剛放下來時先落到地面上
			jump = maxf(jump, absf(_lift(u, barrels[0]) - before))
			low = minf(low, now)
		before = _lift(u, barrels[0])
		for r: Object in bt.rockets._shells:
			if known.has(r):
				continue
			known[r] = true
			var g: float = r.get("fall") if r.get("fall") != null else 9.8
			var v: Vector3 = r.v + Vector3(0, g * r.t, 0)
			shots.append(_compare(barrels, r.p - v * r.t + Vector3(0, g * r.t * r.t, 0) if r.t > 0.0 else r.p, v))
			var glow: Vector4 = bt.fx._flash
			var off := INF
			for q: Array in barrels:
				off = minf(off, Vector3(glow.x, glow.y, glow.z).distance_to((q[0] as Node3D).global_transform * (q[1] as Vector3)))
			if glow.w > 0.8 and off < 1.5:
				lit += 1
			elif glow.w > 0.8:
				hidden += 1
		if shots.size() - hidden >= need:
			break
	_judge("戰場", u, file, shots, need, jump)
	if mode == "rock":
		var tilt := shots.map(func(s: Shot) -> float: return s.barrel)
		say(not shots.is_empty() and tilt.max() - tilt.min() < 2.0, "戰場 %s 一輪齊射中砲管不會放下來" % u.data.name, "%.0f～%.0f°" % [tilt.min(), tilt.max()] if not shots.is_empty() else "沒有開火")
	if mode != "rock":                  # 火箭往後噴，另外一種畫法
		say(lit > 0 and lit == shots.size() - hidden, "戰場 %s 開火有砲口火光" % u.data.name, "%d 發裡有 %d 發" % [shots.size() - hidden, lit])
	if mode == "how" or mode == "rock":
		say(low < 15.0 and not shots.is_empty() and shots[0].barrel > low + 20.0, "戰場 %s 開火前才把砲管搖起來" % u.data.name, "平常 %.0f°，開火時 %.0f°" % [low, shots[0].barrel if not shots.is_empty() else 0.0])
	bt.combat.units.erase(u)
	bt.ai.leave(u)
	u.queue_free()
	bt.rockets._shells.clear()
	await wait(3)

# ── 百科 ──

func _book(menu: Menu) -> void:
	menu.show_page("book")
	await wait(3)
	var page: BookPage = menu._book_page
	var n := 0
	var files: Array = page.entries.map(func(e: Dictionary) -> String: return str(e.file))
	files.push_front("player")               # 座機看兩次：預設的飛彈架，換成曲射砲加火箭莢艙再看一次
	for i in files.size():
		var file := str(files[i])
		if DevArgs.text("only", file) != file:
			continue
		if i == 0:
			Game.loadout.mod.merge({"armL": "rkt", "back": "how"}, true)
		elif file == "player":
			Game.loadout.mod.merge({"armL": "gat", "back": "msl"}, true)
		page._pick_unit(file)
		await wait(2)
		var u := page.unit
		var arms := BookArms.of(u).filter(func(w: Dictionary) -> bool: return BookArms.ARC.has(str(w.kind)))
		if arms.is_empty():
			continue
		n += 1
		var barrels := _barrels(u, file)
		var shots: Array[Shot] = []
		var need := 0
		for w: Dictionary in arms:
			need += maxi(2, int(w.get("count", 1)))
		page._pick_act("fire")
		var before := _lift(u, barrels[0])
		var jump := 0.0
		var between := INF              # 第一發和第二發之間，砲管放到多低
		for f in 34 * 30:
			await process_frame
			var now := _deg(_dir(barrels[0]))
			jump = maxf(jump, absf(_lift(u, barrels[0]) - before))
			before = _lift(u, barrels[0])
			if shots.size() == 1:
				between = minf(between, now)
			for r: Dictionary in page.demo.guns._rounds:
				if (r.look == "shell" or r.look == "rocket") and float(r.t) == 0.0:      # 這一幀剛射出來的
					shots.append(_compare(barrels, r.p, r.v))
			if shots.size() >= need:
				break
		_judge("百科", u, file, shots, need, jump)
		if str(Spec.of(u).get("mode", "")) == "how":
			say(between < 5.0, "百科 %s 每發都放平裝填再抬起來" % u.data.name, "兩發之間最低 %.0f°" % between)
		page._pick_act("stop")
		await wait(2)
	say(n >= 17 or DevArgs.has("only"), "會曲射的都看過了", "%d 種" % n)
