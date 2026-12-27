class_name RailTraffic
extends RefCounted
## 鐵軌上的狀況：有沒有列車還在跑、哪裡被殘骸或停著的車廂佔住、座機與車輛有沒有站在前面，以及新的列車可以從哪條路線的哪一頭開進來。
## 都用世界座標判斷，不看路線編號：好幾條路線會共用同一段軌道或互相交叉，停在交會處的殘骸兩邊都擋得到。

const LANE := 3.4                # 車身半寬大約 1.5 公尺，兩節車廂的中心線靠近到這個距離就會擦到（側線的中心線離正線 6 公尺，不算）
const BODY := 3.2                # 站在軌道上的座機、車輛：離軌道中心這麼近就會被撞到
const STEP := 2.0                # 沿線每隔幾公尺看一次
const AWAY := 200.0              # 進場的地方離座機至少多遠（鏡頭只看得到 170 公尺，所以一定看不到它冒出來）
const HEAR := 150.0              # 列車的聲音傳多遠：這個距離內小地圖看得到它（和飛機同一個道理）
const EDGE := 15.0               # 路線的端點離地圖邊緣這麼近，就算通到地圖外面
const SMALL := "znd"             # 自爆車、蜘蛛、無人機：火車不會為它們停車

## 鐵道上的單位：武裝列車的車廂、送葬列車、列車砲
static func on_rails(u: Unit) -> bool:
	return u.kind == "r" or str(Spec.of(u).get("mv", "")) == "rail"

static func is_loco(u: Unit) -> bool:
	return u.kind == "r" and str(u.data.get("sub", "")) == "L"

## 還活著、還能動的列車（送葬列車或武裝列車的車頭）。固定在支線上的列車砲不算
static func moving(u: Unit) -> bool:
	return u.alive and u.mobile and (is_loco(u) or (str(Spec.of(u).get("mv", "")) == "rail" and not Spec.of(u).get("stat", false)))

static func running(units: Array[Unit]) -> bool:
	return units.any(moving)

## 車身半長（含緩衝器）
static func half(u: Unit) -> float:
	if u.has_meta("rail_half"):
		return u.get_meta("rail_half")
	var out := 0.0
	var hull := u.hull()
	var root := u.get_node_or_null(u.data.get("root", ^"")) as Node3D
	if hull and root and root.is_inside_tree():
		var into := root.global_transform.affine_inverse()
		for m in hull.meshes:
			if is_instance_valid(m) and m.is_inside_tree():
				var b := into * m.global_transform * m.get_aabb()
				out = maxf(out, maxf(absf(b.position.z), absf(b.end.z)))
	if out <= 0.0:
		out = 5.0
	u.set_meta("rail_half", out)
	return out

## 佔住軌道的東西：[[一端, 另一端, 多近算擋到], …]。others＝自己的車廂（不算）。
## rails＝true 只看鐵道車輛與它們的殘骸（撞上去就是火車相撞，一定要停住）；false 看座機、地面車輛與它們的殘骸（煞得住就煞）。
## around、reach：只看這附近的（開車時每秒要看好幾次，全場一百多台不必每次都查）
static func bodies(combat: Combat, mine: Array[Unit], rails: bool, around := Vector3.ZERO, reach := INF) -> Array:
	var out := []
	var all: Array[Unit] = combat.units + combat.wrecks
	if not rails and combat.player and combat.player.alive:
		all.append(combat.player)
	for u in all:
		if not is_instance_valid(u) or absf(u.pos.x - around.x) > reach or absf(u.pos.z - around.z) > reach or mine.has(u) or on_rails(u) != rails:
			continue
		var c := Vector2(u.pos.x, u.pos.z)
		if rails:
			var d := Vector2(sin(u.yaw), cos(u.yaw)) * half(u)
			out.append([c - d, c + d, LANE])
		elif not u.is_building() and u.kind != "e" and not u.data.get("air", false) and not (u.kind != "" and SMALL.contains(u.kind)):
			out.append([c, c, BODY])
	return out

## 從 s 往 dir 走，最多看 reach 公尺：走多遠會碰到東西（沒有就是 reach）
static func room(path: RailPath, s: float, dir: float, reach: float, list: Array) -> float:
	if list.is_empty() or reach <= 0.0:
		return maxf(reach, 0.0)
	var here := path.at(s)
	var close := list.filter(func(b: Array) -> bool: return Geometry2D.get_closest_point_to_segment(here, b[0], b[1]).distance_to(here) < reach + STEP * 2.0)
	if close.is_empty():
		return reach
	var run := 0.0
	while run < reach:
		if _taken(path.at(s + dir * run), close):
			run = maxf(0.0, run - STEP)      # 大步找到之後，退回去用小步量準：煞車要看確切距離，一次差 2 公尺會變成急煞
			while not _taken(path.at(s + dir * run), close):
				run += STEP / 10.0
			return maxf(0.0, run - STEP / 10.0)
		run += STEP
	return reach

static func _taken(p: Vector2, list: Array) -> bool:
	return list.any(func(b: Array) -> bool: return Geometry2D.get_closest_point_to_segment(p, b[0], b[1]).distance_to(p) < float(b[2]))

## 路線的這一頭（tail＝false 是頭、true 是尾）是不是通到地圖外面；不是的就是終點站
static func leaves_map(path: RailPath, tail: bool) -> bool:
	var p := path.at(path.length if tail else 0.0)
	return absf(p.x) > MapGeo.half_x - EDGE or absf(p.y) > MapGeo.half_z - EDGE

## 這一頭在戰區的哪一面（提示用）：世界的 +z 是北、-x 是東
static func side(path: RailPath, tail: bool) -> String:
	var p := path.at(path.length if tail else 0.0)
	if absf(p.y) / MapGeo.half_z >= absf(p.x) / MapGeo.half_x:
		return "北面" if p.y > 0.0 else "南面"
	return "東面" if p.x < 0.0 else "西面"

## 一列長 span 公尺的列車可以從哪裡進場：[{path, tail 從尾端進來, open 進場後往前有多長一段是通的}, …]，越適合的排越前面。
## 條件：整列停得下、離座機夠遠看不到、進場的那一段沒有殘骸，而且前面至少還有 run 公尺可以走。
## 排法：先挑會從座機附近經過、而且不必開太久就到的（遠遠繞過去的，玩家根本碰不到），通到地圖外面的優先於終點站，再加一點隨機：
## 好幾條路線共用同一個入口時差不多分數，每次開往不同的方向。
static func entries(combat: Combat, span: float, run: float) -> Array:
	var out := []
	var none: Array[Unit] = []
	var stuck := bodies(combat, none, true)
	var me := Vector2(combat.player.pos.x, combat.player.pos.z)
	for r: Dictionary in MapGeo.routes:
		var path := RailPath.new(r.get("q", []))
		if not path.usable() or path.length < span + run:
			continue
		for tail: bool in [true, false]:
			var from := path.length if tail else 0.0
			var dir := -1.0 if tail else 1.0
			var open := room(path, from, dir, path.length, stuck)
			if open < span + run:
				continue
			var hidden := true
			var nearest := INF           # 沿線離座機最近時多近，開到那裡要走多遠
			var way := 0.0
			var s := 0.0
			while s < open:
				var d := path.at(from + dir * s).distance_to(me)
				if s <= span + 5.0 and d < AWAY:
					hidden = false
					break
				if d < nearest:
					nearest = d
					way = s
				s += 10.0
			if hidden:
				out.append({"path": path, "tail": tail, "open": open, "rank": maxf(0.0, nearest - 80.0) + way * 0.25 + (0.0 if leaves_map(path, tail) else 120.0) + randf() * 60.0})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.rank < b.rank)
	return out
