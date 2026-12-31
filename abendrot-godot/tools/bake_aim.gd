extends SceneTree
# 算每種單位、每個部位的鎖定瞄準點，寫進 assets/units/aim.json（scripts/units/aim_points.gd 讀）。
# 做法：從 12 個方向各拍一張「打得到哪個部位」的格子圖；一個瞄準點的分數＝12 張圖裡，它周圍半公尺內打得到的比例
#（打到選定的部位算 1、打到同一台的其他部位算 0.5、落空算 0；越靠近圈的正中央越重要，因為距離近的時候圈更小）。
# 埋在地面以下的不算（迫擊砲坑）。外框正中間分數夠好的就不記，照舊瞄正中間。
# 地面單位從水平方向看；飛行單位是從地面抬頭打，所以改從下方往上 30 度看。
# 另外看瞄準點本身那條線打不打得到（佔 25 分）：三腳架這種細長的東西，周圍打得到、正中間卻是空的。
# 車頂的小感測罩這種東西，只求「打得到車」會瞄到底下的砲塔，鎖著它卻永遠打不到它：
#   選出來的點要是 12 個方向裡不到 FEW 個會先打到那個部位，就改用嚴格的算法重選（正中間那條線要打到選定的部位才算分）。會彎的腳不用嚴格算法，太計較反而一動就落空。
# 用法：godot --headless --path abendrot-godot -s tools/bake_aim.gd      （全部約 5 分鐘；單位模型有更新時重跑；產生出來的，不手改）
#       後面加 -- 檔名 檔名… 只重算那幾種，其他保留原樣（單位出場的姿勢有亂數，每次重算會差一點點；只重算模型改過的，不要整份換掉）
#       要快就分四份同時跑：-- share=0/4 … share=3/4（各自寫到 data/aim_0.json…），全部跑完再跑一次 -- merge=4 合起來

const DIRS := 12
const R := 0.5            # 散布圈大約的半徑（主砲在 40 公尺左右）
const R_AIR := 1.0        # 飛機通常離得更遠，圈也比較大
const GOOD := 0.85        # 正中間有這個分數就不必另外記
const FULL := 6           # 候選點在外框各方向切幾格

var _cell := 0.1
var _r := R
const AIR_PITCH := 0.52   # 打飛機的仰角（弧度）
const FEW := 3
const CLOSE := 0.9        # 為了不落空，分數最多可以差一成
var _strict := false      # 正在用嚴格的算法
var _grids: Array = []    # 每個方向：{r, up, o0, y0, w, h, cells}

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	var only := OS.get_cmdline_user_args()
	var target := "res://assets/units/aim.json"
	var share := PackedStringArray()
	if only.size() == 1 and only[0].begins_with("merge="):
		_merge(int(only[0].trim_prefix("merge=")), target)
		return
	if only.size() == 1 and only[0].begins_with("share="):
		share = only[0].trim_prefix("share=").split("/")
		target = "res://data/aim_%s.json" % share[0]
		only = PackedStringArray()
	var out: Dictionary = {} if only.is_empty() else JSON.parse_string(FileAccess.get_file_as_string(target))
	var n := 0
	var turn := -1
	for e: Dictionary in UnitCatalog.all() + [{"file": "bismarck"}, {"file": "rodney"}, {"file": "nevada"}, {"file": "belfast"}, {"file": "bayfield"}, {"file": "lst"}]:      # 戰艦還沒排進戰場，不在清單裡
		var file := str(e.file)
		turn += 1
		if not share.is_empty() and turn % int(share[1]) != int(share[0]):
			continue
		if not only.is_empty() and not only.has(file):
			continue
		out.erase(file)
		var u := UnitCatalog.make(file)
		root.add_child(u)
		for i in 2:
			await process_frame
		if u.is_player:
			u.free()
			continue
		_shoot(u)
		var keys: Array = u.parts.keys()
		for k: String in keys:
			var part: Part = u.parts[k]
			if part.meshes.is_empty():
				continue
			var c := part.center()
			_strict = false
			var id := keys.find(k) + 1
			var base := _score(c, id)
			if base >= GOOD:
				continue
			var best := _search(part, id, c)
			var spot: Vector3 = best[0] if best[1] > base + 0.05 else c
			if _direct(spot, id) < FEW and not k.begins_with("leg"):
				_strict = true
				var firm := _search(part, id, c)
				if _direct(firm[0], id) > _direct(spot, id):
					best = firm
					base = 0.0
			if best[1] > base + 0.05:
				var p: Vector3 = part.meshes[0].global_transform.affine_inverse() * (best[0] as Vector3)
				if not out.has(file):
					out[file] = {}
				out[file][k] = [snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)]
				n += 1
				print("%s %s %s：%.2f → %.2f，中心高 %.2f → %.2f" % [file, u.data.get("name", ""), part.label, base, best[1], c.y - u.pos.y, best[0].y - u.pos.y])
		u.free()
	_save(out, target)
	print("寫好 %s：%d 種單位、%d 個部位" % [target.get_file(), out.size(), n])
	quit()

func _save(out: Dictionary, target: String) -> void:
	var f := FileAccess.open(target, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "", true) + "\n")
	f.close()

## 分份算的結果合成一份
func _merge(count: int, target: String) -> void:
	var out := {}
	for i in count:
		out.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/aim_%d.json" % i)))
	_save(out, target)
	print("寫好 aim.json：%d 種單位" % out.size())
	quit()

func _box(meshes: Array) -> AABB:
	var b := AABB()
	for i in meshes.size():
		var m: MeshInstance3D = meshes[i]
		var x: AABB = m.global_transform * m.get_aabb()
		b = x if i == 0 else b.merge(x)
	return b

## 從各方向打滿格子，記下每格先打到哪個部位（0＝落空）
func _shoot(u: Unit) -> void:
	var all := []
	for k in u.parts:
		all.append_array((u.parts[k] as Part).meshes)
	var b := _box(all)
	var keys: Array = u.parts.keys()
	var wide := b.size.length()
	var pitch := AIR_PITCH if u.data.get("air", false) else 0.0
	_r = R_AIR if pitch > 0.0 else R
	var tall := wide if pitch > 0.0 else b.size.y
	_cell = 0.25 if u is Warship else maxf(0.1, wide / 90.0)      # 戰艦一百多公尺長，照比例算的格子會大到看不見高射砲
	var mid := b.get_center()
	var space := root.get_world_3d().direct_space_state
	_grids.clear()
	for i in DIRS:
		var a := (i + 0.5) * TAU / DIRS
		var d := Vector3(sin(a) * cos(pitch), sin(pitch), cos(a) * cos(pitch))
		var r := d.cross(Vector3.UP).normalized()
		var up := r.cross(d)
		var w := ceili(wide / _cell) + 1
		var h := ceili(tall / _cell) + 1
		var cells := PackedByteArray()
		cells.resize(w * h)
		for y in h:
			for x in w:
				var from := mid + r * (x * _cell - wide / 2.0) + up * (y * _cell - tall / 2.0) - d * (wide + 2.0)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * (wide * 2.0 + 4.0), Gfx.HIT_UNIT))
				if not hit.is_empty():
					if pitch == 0.0 and hit.position.y < u.pos.y + 0.03:      # 埋在地面以下，打不到
						continue
					cells[y * w + x] = keys.find((hit.collider.get_meta("part") as Part).key) + 1
		_grids.append({"r": r, "up": up, "o0": mid.dot(r) - wide / 2.0, "y0": mid.dot(up) - tall / 2.0, "w": w, "h": h, "cells": cells})

func _score(p: Vector3, id: int) -> float:
	var sum := 0.0
	var n := ceili(_r / _cell)
	for g: Dictionary in _grids:
		var cx := roundi((p.dot(g.r) - float(g.o0)) / _cell)
		var cy := roundi((p.dot(g.up) - float(g.y0)) / _cell)
		var got := 0.0
		var total := 0.0
		for dy in range(-n, n + 1):
			for dx in range(-n, n + 1):
				if (dx * dx + dy * dy) * _cell * _cell > _r * _r:
					continue
				var far := sqrt(dx * dx + dy * dy) * _cell / _r
				var weight := 1.0 - 0.85 * far
				total += weight
				var x := cx + dx
				var y := cy + dy
				if x < 0 or y < 0 or x >= int(g.w) or y >= int(g.h):
					continue
				var v: int = g.cells[y * int(g.w) + x]
				got += weight * (1.0 if v == id else (0.5 if v > 0 else 0.0))
		var v := _at(g, cx, cy)
		sum += 0.75 * got / total + (0.25 if v == id or (v > 0 and not _strict) else 0.0)
	return sum / DIRS

func _at(g: Dictionary, x: int, y: int) -> int:
	return g.cells[y * int(g.w) + x] if x >= 0 and y >= 0 and x < int(g.w) and y < int(g.h) else 0

## 從幾個方向照著 p 打過去，會先打到那個部位
func _direct(p: Vector3, id: int) -> int:
	var n := 0
	for g: Dictionary in _grids:
		n += int(_at(g, roundi((p.dot(g.r) - float(g.o0)) / _cell), roundi((p.dot(g.up) - float(g.y0)) / _cell)) == id)
	return n

## 外框裡切格子找分數最高的點；差不多好的（97% 以上）挑離正中間最近的，免得瞄準點跑到邊邊
func _search(part: Part, id: int, c: Vector3) -> Array:
	var b := _box(part.meshes)
	var found := []
	var top := 0.0
	var peak := c
	for i in FULL + 1:
		for j in FULL * 2 + 1:
			for k in FULL + 1:
				var p := b.position + b.size * Vector3(float(i) / FULL, float(j) / (FULL * 2), float(k) / FULL)
				var s := _score(p, id)
				if s > top:
					top = s
					peak = p
				found.append([p, s])
	var step := b.size / Vector3(FULL, FULL * 2, FULL)          # 在最好的那格附近再切細一點
	for i in range(-2, 3):
		for j in range(-2, 3):
			for k in range(-2, 3):
				var p := peak + step * Vector3(i, j, k) * 0.3
				var s := _score(p, id)
				top = maxf(top, s)
				found.append([p, s])
	var best := [c, 0.0]
	var near := INF
	for f: Array in found:
		if f[1] >= top * 0.97 and (f[0] as Vector3).distance_to(c) < near:
			near = (f[0] as Vector3).distance_to(c)
			best = f
	var gaps := _gaps(best[0])
	if gaps > 0:                       # 有的方向照著這一點打過去會落空：分數差不多（九成以上）的裡面，改挑落空最少的
		for f: Array in found:
			if f[1] >= top * CLOSE and (_gaps(f[0]) < gaps or (_gaps(f[0]) == gaps and best[1] < f[1] and best[1] < top * 0.97)):
				gaps = _gaps(f[0])
				best = f
	return best

## 從幾個方向照著 p 打過去，中間那條線會落空，或只是擦著上緣（再高一格就是空的：真的砲是從三公尺高往下打，差一點就飛過去了）（例如迫擊砲坑：從沙包頂緣擦過，再從後面的缺口穿出去）
func _gaps(p: Vector3) -> int:
	var n := 0
	for g: Dictionary in _grids:
		var x := roundi((p.dot(g.r) - float(g.o0)) / _cell)
		var y := roundi((p.dot(g.up) - float(g.y0)) / _cell)
		n += int(_at(g, x, y) == 0 or _at(g, x, y + 1) == 0)
	return n
