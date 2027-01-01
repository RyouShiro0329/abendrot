extends SceneTree
# 履帶與輪子會不會轉（scripts/units/rolling.gd、shaders/roll.gdshaderinc、tools/roll_mesh.gd）。
# 主人 2026-12-30 看上岸影片發現戰車開著、履帶卻一動也不動，敵方和列車也都一樣，所以這裡把「會移動、有履帶或輪子」的單位全部列出來，漏掉任何一種就失敗。
# 用法：godot --headless --path abendrot-godot -s tests/rolling.gd                              規則與數字（下面 a～g）
#       xvfb-run -a godot --path abendrot-godot --rendering-driver opengl3 -s tests/rolling.gd -- --gpu   著色器算出來的位置和這裡的公式一樣（要有畫面）
#       godot --headless --path abendrot-godot -s tests/rolling.gd -- --save                      車輛模型故意改了外形之後，重記停著時的樣子（tests/golden/roll-rest.json）
# a 著地那一側的履帶板往後走得和車子一樣快（相對地面不動），上面那一側往前；b 輪緣和車速一樣快；c 走滿一節接得上下一節；d 原地轉向一邊往前一邊往後；
# e 停車、履帶斷了、陣亡就不動；f 停著時的外形和加這套之前一模一樣；g 該轉的一種都沒漏

const GOLD := "res://tests/golden/roll-rest.json"
const NEAR := 0.01               # 「重合」：差不到 1 公分
const TRACK := "履帶"
const WHEEL := "輪子"
const RAIL := "鐵道車輪"

## 會移動而且有履帶或輪子的敵方單位：[名稱, 有什麼, 網格 → 該有幾個輪子]
const ROLLS := {
	"fallbeil": ["斷頭台", TRACK, {"h_trk": 14}],
	"grabwaechter": ["守墓人", TRACK, {"t_trk": 11}],
	"grabwaechter_ausf_r": ["守墓人 R 型", TRACK, {"t_trk": 11}],
	"igel": ["刺蝟（自爆車）", TRACK, {"z_whlL": 9, "z_whlR": 9}],
	"mob_fm": ["擺渡人", TRACK, {"fm_trkL": 6, "fm_trkR": 6}],
	"mob_gf": ["墓穴", TRACK, {"gf_trkL": 8, "gf_trkR": 8}],
	"mob_gh": ["墳丘", TRACK, {"gh_trkL": 17, "gh_trkR": 17}],
	"mob_gs": ["墓碑", TRACK, {"gs_trkL": 13, "gs_trkR": 13}],
	"mob_gw4c": ["弔唁者", TRACK, {"p4_trkL": 8, "p4_trkR": 8}],
	"mob_kw": ["哭喪婦（半履帶機車）", TRACK, {"kw_trkL": 5, "kw_trkR": 5, "kw_body": 1}],
	"mob_pz3": ["訃報使", TRACK, {"p3_trkL": 21, "p3_trkR": 21}],
	"mob_sh": ["火葬堆與燃料拖車", TRACK, {"sh_trkL": 17, "sh_trkR": 17, "sh_trl": 2}],
	"mob_tg": ["死神教父", TRACK, {"tg_trkL": 9, "tg_trkR": 9}],
	"mob_tk": ["輓歌（半履帶火箭車）", TRACK, {"tk_trkL": 9, "tk_trkR": 9}],
	"mob_tm": ["安魂彌撒", TRACK, {"tm2_trk": 36}],
	"mob_ir": ["鬼火（水陸車）", WHEEL, {"ir_body": 4}],
	"mob_lb": ["報喪人（觀測車）", WHEEL, {"lb_body": 4}],
	"emp_opel": ["Opel 卡車防空砲", WHEEL, {"op_truck": 6}],
	"mob_tz": ["送葬列車", RAIL, {"tz_whl": 4}],
	"mob_ms": ["陵寢列車砲", RAIL, {"ms_bog": 24}],
	"panzerlok": ["武裝列車：機關車", RAIL, {"r_loco": 8}],
	"geschuetzwagen": ["武裝列車：砲車", RAIL, {"r_gdeck": 8}],
	"flakwagen": ["武裝列車：防空車", RAIL, {"r_fdeck": 8}],
	"raketenwagen": ["武裝列車：飛彈車", RAIL, {"r_mdeck": 8}],
}
## 不用轉的，以及為什麼。原因要和單位資料對得上（_why）
const STILL := {
	"fixed": ["bayfield", "belfast", "bismarck", "lst", "nevada", "rodney", "emp_battgen", "emp_c677", "emp_fcp", "emp_flak88", "emp_fmg", "emp_fv38", "emp_gw34", "emp_h669", "emp_lefh", "emp_m272", "emp_mgb", "emp_nw41", "emp_ost", "emp_pak40", "emp_pak43",
		"emp_q151", "emp_r667", "emp_sfh", "emp_tbmg", "emp_tbmo", "emp_tbr35", "emp_wach", "emp_wachp", "flugzeughalle", "gefechtsstand", "radarstation", "raketensilo", "treibstofflager"],
	"hover": ["bestatter", "spaeher"],
	"air": ["geier", "hornisse", "mob_rb", "mob_th", "mob_thp", "mob_tv", "mob_tvp", "muecke"],
	"legs": ["dirigent", "dreizack", "goetterdaemmerung", "player", "spinne", "totengraeber_a", "totengraeber_ausf_a", "totengraeber_ausf_b", "totengraeber_ausf_c", "totengraeber_ausf_d", "totengraeber_b"],
}
const REASON := {"fixed": "固定的陣地、建築、戰艦", "hover": "浮空", "air": "飛行", "legs": "用腿走"}

var fails := 0
var rest := {}                   # 這次量到的靜止外形

func _initialize() -> void:
	_run()

func say(ok: bool, what: String, detail := "") -> void:
	print("履帶 %s　%s%s" % ["通過" if ok else "失敗", what, "：" + detail if detail != "" else ""])
	if not ok:
		fails += 1

func _run() -> void:
	await process_frame
	if DevArgs.has("gpu"):
		await _gpu()
	else:
		_list()
		for name: String in ROLLS:
			_unit(name)
		for kit: String in AlliedTank.GROUPS:
			_ally(kit)
		_bridge()
		_rest()
		_blades()
	print("履帶檢查 全部通過" if fails == 0 else "履帶檢查 有 %d 項失敗" % fails)
	quit(1 if fails else 0)

# ---- g 盤點 ----

func _list() -> void:
	var known := {}
	for why: String in STILL:
		for n: String in STILL[why]:
			known[n] = why
	var bad := []
	for f in DirAccess.get_files_at("res://assets/units"):
		var name := f.trim_suffix(".remap").get_basename()
		if not f.contains(".scn") or name.begins_with("pm_"):       # pm_ 是座機的配備
			continue
		var u := _make(name)
		var why := _why(u)
		if ROLLS.has(name):
			var got := {}
			for mi in _rollers(u):
				var key := mi.mesh.resource_path.get_file().get_basename()
				got[key] = int(mi.mesh.get_meta("roll").wheels)
			if got != ROLLS[name][2]:
				bad.append("%s（%s）該轉的是 %s，網格裡有資料的是 %s" % [ROLLS[name][0], name, ROLLS[name][2], got])
			elif u._wheels == null:
				bad.append("%s 沒有接上 Rolling" % name)
			elif why != "" and not name in ["emp_opel", "mob_ms"]:      # 這兩種的資料寫固定，但卡車會換位置、列車砲會開到轉車台
				bad.append("%s 不會移動（%s），不該列在這裡" % [name, REASON[why]])
		elif not known.has(name):
			bad.append("%s 沒有列進盤點表：會移動又有履帶或輪子就要讓它轉（tools/roll_mesh.gd 的 SPEC），不會就寫進 STILL" % name)
		elif known[name] != why:
			bad.append("%s 記的原因是「%s」，資料看起來是「%s」" % [name, REASON[known[name]], REASON.get(why, "會在地上開的車")])
		u.free()
	say(bad.is_empty(), "會移動又有履帶或輪子的單位都會轉，其他的都有正當理由", "%d 種敵方車輛與列車、2 種友軍戰車、列車砲轉車台" % ROLLS.size() if bad.is_empty() else "；".join(bad))

## 從單位資料看，為什麼不用轉；空字串＝它是在地上開的
func _why(u: Unit) -> String:
	if u.has_legs():
		return "legs"
	if u.data.get("air", false):
		return "air"
	if u.data.get("hover", false):
		return "hover"
	return "fixed" if u.is_static else ""

func _make(name: String) -> Unit:
	var u: Unit = (load("res://assets/units/%s.scn" % name) as PackedScene).instantiate()
	root.add_child(u)
	u.place(0, 0, 0)
	return u

func _rollers(u: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for mi: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if mi.name != "Ident" and Rolling.has(mi.mesh):
			out.append(mi)
	return out

# ---- 飛機的螺旋槳、旋翼（units/rotor.gd） ----

## 敵方與友軍每一架：該轉的是哪幾件、幾件
const BLADES := {
	"geier": {"b_prop": 1}, "hornisse": {"v_fan": 1, "v_blade": 2}, "mob_rb": {"rb_prop": 1}, "muecke": {"d_prop": 4},
	"mob_th": {"th_r1": 1, "th_r2": 1}, "mob_thp": {"thp_r1": 1, "thp_r2": 1}, "mob_tv": {"tv_prop": 1}, "mob_tvp": {"tvp_prop": 1},
	"spitfire": {"spitfire_prop": 1}, "ally_recon": {"mustang_prop": 1}, "ally_bomber": {"marauder_prop": 2}, "ally_transport": {"skytrain_prop": 2},
}

func _blades() -> void:
	var names: Array = STILL.air + AllyRoster.LIST
	var bad := []
	var seen := 0
	for name: String in names:
		var u := UnitCatalog.make(name) as Unit
		root.add_child(u)
		if u.data.get("air", false) and not name.begins_with("balloon"):
			seen += 1
			var got := _spun(u, bad, name)
			if got != BLADES.get(name, {}):
				bad.append("%s 該轉的是 %s，轉的是 %s" % [name, BLADES.get(name, {}), got])
			for path: NodePath in u.find_children("*", "MeshInstance3D", true, false).map(func(n: Node) -> NodePath: return u.get_path_to(n)):
				var mi := u.get_node_or_null(path) as MeshInstance3D
				if mi and got.has(mi.mesh.resource_path.get_file().get_basename()):
					mi.free()                    # 槳打掉之後再轉也不能出錯（有錯會印 SCRIPT ERROR，run_all.sh 會抓）
			Rotor.spin(u, 0.01)
		u.free()
	if seen != BLADES.size():
		bad.append("量到 %d 種，表上有 %d 種" % [seen, BLADES.size()])
	say(bad.is_empty(), "飛機的螺旋槳、旋翼都會轉，而且在自己的槳盤裡轉", "%d 種" % seen if bad.is_empty() else "、".join(bad))

## 轉一小步，回傳動到的是哪幾件。不動的那根軸要是槳的短邊：朝天的旋翼繞著前後軸轉，就會整片翻跟斗
func _spun(u: Unit, bad: Array, name: String) -> Dictionary:
	var was := {}
	for mi: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if mi.name != "Ident":
			was[mi] = mi.global_transform
	Rotor.spin(u, 0.01)
	var got := {}
	for mi: MeshInstance3D in was:
		var before: Transform3D = was[mi]
		if mi.global_transform.is_equal_approx(before):
			continue
		var key := mi.mesh.resource_path.get_file().get_basename()
		got[key] = int(got.get(key, 0)) + 1
		var size := mi.mesh.get_aabb().size
		for k in 3:
			if (before.basis[k] as Vector3).angle_to(mi.global_transform.basis[k]) < 0.001 and size[k] > size[size.max_axis_index()] * 0.6:
				bad.append("%s 的 %s 轉錯軸，會翻跟斗" % [name, key])
	return got

# ---- 和著色器同一套公式（roll.gdshaderinc 的 roll_move） ----

## 一個網格的頂點與動法
class Verts:
	var pos: PackedVector3Array
	var nor: PackedVector3Array
	var how: PackedFloat32Array
	var at: PackedFloat32Array
	func _init(m: Mesh) -> void:
		var a := m.surface_get_arrays(0)
		pos = a[Mesh.ARRAY_VERTEX]
		nor = a[Mesh.ARRAY_NORMAL]
		how = a[Mesh.ARRAY_CUSTOM1]
		at = a[Mesh.ARRAY_CUSTOM2]
	func kind(v: int) -> int:
		return int(absf(how[v * 4 + 3]) + 0.5) & 7
	func side(v: int) -> int:
		return 1 if how[v * 4 + 3] > 0.0 else -1
	## 走了 roll 之後，第 v 個頂點在哪裡
	func moved(v: int, roll: Vector3) -> Vector3:
		var p := pos[v]
		var code := int(absf(how[v * 4 + 3]) + 0.5)
		var k := code & 7
		var a := how[v * 4]
		var b := how[v * 4 + 1]
		var c := how[v * 4 + 2]
		if roll.z <= 0.0 or k == 0 or k == RollMesh.BAND or (k == RollMesh.RING and c == 0.0):
			return p
		var dist := roll.x if how[v * 4 + 3] > 0.0 else roll.y
		var q := Vector2(p.y, p.z)
		var mid := Vector2(a, b)
		match k:
			RollMesh.WHEEL:
				var turn := dist * c
				if at[v * 4 + 1] > 0.0:
					turn = fposmod(turn, at[v * 4 + 1])
				q = mid + (q - mid).rotated(turn)
				return Vector3(p.x, q.x, q.y)
			RollMesh.ROD:
				q += mid.rotated(dist * c) - mid
				return Vector3(p.x, q.x, q.y)
			RollMesh.RING:
				var o := Vector3(at[v * 4 + 1], a, b)
				return o + (p - o).rotated(Vector3(-o.x, 0, -o.z).normalized(), dist * c)
		var t := fposmod(dist / at[v * 4 + 2], 1.0)
		var way := mid
		if c != 0.0:
			way = Vector2(-(q - mid).y, (q - mid).x).rotated(c * t) * signf(c)
			q = mid + (q - mid).rotated(c * t)
		else:
			q += way * t
		if k != RollMesh.LINK:
			var deep := float(((code >> 3) & 63) - 32) / 250.0 * (t if k == RollMesh.SINK else (1.0 - t) * roll.z)
			q -= Vector2(way.y, -way.x).normalized() * deep
		return Vector3(p.x, q.x, q.y)

func _roll_of(mi: MeshInstance3D) -> Vector3:
	var a: Variant = (mi.material_override as ShaderMaterial).get_shader_parameter("roll")
	var b: Variant = ((mi.get_node("Ident") as MeshInstance3D).material_override as ShaderMaterial).get_shader_parameter("roll")
	if a != b:
		say(false, "顏色畫面和編號畫面走得不一樣遠", "%s %s" % [a, b])
	return a if a != null else Vector3.ZERO

# ---- a～e ----

func _unit(name: String) -> void:
	var u := _make(name)
	var info: Array = ROLLS[name]
	var list := _rollers(u)
	u._tick(0.03)
	var bad := []
	if list.any(func(mi: MeshInstance3D) -> bool: return _roll_of(mi) != Vector3.ZERO):
		bad.append("還沒開就在轉")
	# 往前開 2 公尺，再看下一小步
	for i in 20:
		_go(u, 0.1, 0.0)
	var note := _measure(list, func(d: float) -> void: _go(u, d, 0.0), info[1] == TRACK, bad)
	# 倒車倒著轉
	var was := _roll_of(list[0])
	_go(u, -0.2, 0.0)
	if _roll_of(list[0]).x >= was.x and _roll_of(list[0]).y >= was.y:
		bad.append("倒車沒有倒著轉")
	# d 原地轉向
	if info[1] == TRACK:
		var l := 0.0
		var r := 0.0
		for mi in list:
			var a := _roll_of(mi)
			mi.set_meta("was", a)
		_go(u, 0.0, 0.05)
		for mi in list:
			var step: Vector3 = _roll_of(mi) - (mi.get_meta("was") as Vector3)
			if mi.mesh.get_meta("roll").band:
				var x := _x_of(mi, u)
				var both: bool = mi.mesh.get_meta("roll").x > 0.0 and mi.mesh.resource_path.contains("tm2")
				if x > 0.05 or both:
					l = step.x
				if x < -0.05 or both:
					r = step.y
		if l >= 0.0 or r <= 0.0 or absf(l + r) > 0.001:
			bad.append("原地往左轉，左右履帶該一退一進，結果 %.3f、%.3f" % [l, r])
	elif info[1] == RAIL:
		var a := _roll_of(list[0])
		_go(u, 0.0, 0.05)
		if _roll_of(list[0]) != a:
			bad.append("車輪在鐵軌上，車身轉個角度不該讓輪子空轉")
	# e 停車、斷履帶、陣亡
	var now := list.map(_roll_of)
	for i in 5:
		_go(u, 0.0, 0.0)
	if list.map(_roll_of) != now:
		bad.append("停車之後還在轉")
	var cut: Part = u.parts.get(list[0].get_meta("part", ""))
	if cut and not cut.main:
		cut.alive = false
		_go(u, 0.3, 0.0)
		if _roll_of(list[0]) != now[0]:
			bad.append("%s斷了還在轉" % cut.label)
	now = list.map(_roll_of)
	u.alive = false
	_go(u, 0.3, 0.0)
	if list.map(_roll_of) != now:
		bad.append("陣亡之後還在轉")
	say(bad.is_empty(), "%s（%s）" % [info[0], name], note if bad.is_empty() else "；".join(bad))
	u.free()

func _x_of(mi: MeshInstance3D, u: Unit) -> float:
	return (u.global_transform.affine_inverse() * mi.global_transform * mi.mesh.get_aabb().get_center()).x

func _go(u: Unit, ahead: float, turn: float) -> void:
	u.yaw += turn
	u.pos += Vector3(sin(u.yaw), 0, cos(u.yaw)) * ahead
	u._tick(0.03)

## 量一小步：每個零件走了多遠。step＝把車往前開幾公尺
func _measure(list: Array[MeshInstance3D], step: Callable, track: bool, bad: Array) -> String:
	const D := 0.02
	var before := list.map(_roll_of)
	step.call(D)
	for again in 5:                                                 # 這一小步剛好走滿一節、板子跳回原位的話量不出速度，再走一步
		if not range(list.size()).any(func(i: int) -> bool: return _jumped(list[i].mesh, before[i], _roll_of(list[i]))):
			break
		before = list.map(_roll_of)
		step.call(D)
	var low := Vector2(INF, -INF)      # 著地側、上側的履帶板速度（÷車速）範圍
	var high := Vector2(INF, -INF)
	var rim := Vector2(INF, -INF)
	var gap := 0.0
	var flat := 0
	var band := Vector2(INF, -INF)
	for i in list.size():
		var mi := list[i]
		var s: Verts = Verts.new(mi.mesh)
		var now := _roll_of(mi)
		var k := mi.global_basis.get_scale().x
		var ground := INF
		var top := -INF
		for v in s.pos.size():
			if s.kind(v) == RollMesh.LINK:
				ground = minf(ground, s.pos[v].y)
				top = maxf(top, s.pos[v].y)
		for v in s.pos.size():
			var kind := s.kind(v)
			if kind == 0 or kind == RollMesh.BAND:
				continue
			var way := (s.moved(v, now) - s.moved(v, before[i])) * k / D
			if kind == RollMesh.LINK:
				if s.pos[v].y < ground + 0.02 / k and absf(s.how[v * 4 + 2]) < 0.05 and absf(way.y) < 0.05:      # 平貼在地上的：走一節轉不到 0.05 弧度、不升不降。前後端正要繞上輪子的板子不算，外緣本來就比較快
					flat += 1
					low = Vector2(minf(low.x, way.z), maxf(low.y, way.z))
				elif s.pos[v].y > top - 0.02 / k and absf(way.y) < 0.1:
					high = Vector2(minf(high.x, way.z), maxf(high.y, way.z))
			elif kind == RollMesh.WHEEL and not (s.at[v * 4 + 1] > 0.0 and way.length() > 1.5):      # 半圈齒圈轉滿一齒會跳回來
				var r := Vector2(s.pos[v].y - s.how[v * 4], s.pos[v].z - s.how[v * 4 + 1])
				if r.length() * s.how[v * 4 + 2] > 0.9:                    # 輪緣：線速度換算回標稱半徑
					var speed := way.length() / (r.length() * s.how[v * 4 + 2])
					rim = Vector2(minf(rim.x, speed), maxf(rim.y, speed))
		var strip := _strip(mi.mesh, s)
		if strip != Vector2.ZERO:
			band = Vector2(minf(band.x, strip.x), maxf(band.y, strip.y))
		if mi.mesh.get_meta("roll").band:
			gap = maxf(gap, _wrap(s, k, mi.mesh.resource_path.get_file(), bad))
	var note := ""
	if low.x != INF:
		note += "著地側 %.3f～%.3f（%d 點）、上側 %.3f～%.3f 倍車速　" % [low.x, low.y, flat, high.x, high.y]
		if low.x < -1.05 or low.y > -0.95:
			bad.append("著地側的履帶板該以車速往後走，量到 %.3f～%.3f 倍" % [low.x, low.y])
		if high.x < 0.0:
			bad.append("上側的履帶板該往前走，量到 %.3f～%.3f 倍" % [high.x, high.y])
	if band.x != INF:
		note += "帶身花紋 %.3f～%.3f 倍　" % [band.x, band.y]
		if band.x < -1.05 or band.y > -0.95:
			bad.append("著地側帶身的花紋該以車速往後走，量到 %.3f～%.3f 倍" % [band.x, band.y])
	if track and low.x == INF and band.x == INF:
		bad.append("找不到著地的履帶，沒有量到速度")
	if rim.x != INF:
		note += "輪緣 %.3f～%.3f 倍　" % [rim.x, rim.y]
	if rim.x < 0.95 or rim.y > 1.05:
		bad.append("輪緣該和車速一樣快，量到 %.3f～%.3f 倍" % [rim.x, rim.y])
	if gap > 0.0:
		note += "走滿一節差 %.1f 公釐" % (gap * 1000.0)
	return note

func _jumped(m: Mesh, was: Vector3, now: Vector3) -> bool:
	var pitch := float(m.get_meta("roll").get("pitch", 0.0))
	return pitch > 0.0 and (floorf(was.x / pitch) != floorf(now.x / pitch) or floorf(was.y / pitch) != floorf(now.y / pitch))

## 帶身（一整條、節只畫在表面）：頂點不動，走的是花紋。花紋座標是「第幾節」，走一個節距就往前移一節，
## 所以著地那段每往後一公尺要剛好多 1÷節距 節。回傳花紋速度（÷車速）的範圍；沒有帶身是 (0,0)
func _strip(m: Mesh, s: Verts) -> Vector2:
	var idx: PackedInt32Array = m.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var low := INF
	for v in s.pos.size():
		if s.kind(v) == RollMesh.BAND:
			low = minf(low, s.pos[v].y)
	var out := Vector2(INF, -INF)
	for i in idx.size():
		var a := idx[i]
		var b := idx[i - 2 if i % 3 == 2 else i + 1]
		if s.kind(a) != RollMesh.BAND or s.kind(b) != RollMesh.BAND or maxf(s.pos[a].y, s.pos[b].y) > low + 0.006:
			continue
		var go := s.pos[b].z - s.pos[a].z
		var links := s.at[b * 4] - s.at[a * 4]
		if absf(go) < 0.05 or absf(links) > s.at[a * 4 + 1] * 0.5:                # 太短的邊除出來不準；跨過第 0 節的不算
			continue
		out = Vector2(minf(out.x, go / (links * s.at[a * 4 + 2])), maxf(out.y, go / (links * s.at[a * 4 + 2]))) if links != 0.0 else Vector2(0.0, 0.001)
	return out if out.x != INF else Vector2.ZERO

## c 走滿一節：每塊履帶板都要落在下一節原本的位置上。回傳差最多幾公尺
func _wrap(s: Verts, k: float, name: String, bad: Array) -> float:
	var grid := {}
	for v in s.pos.size():
		if s.kind(v) in [RollMesh.LINK, RollMesh.SINK, RollMesh.RISE]:
			var c := Vector3i((s.pos[v] / 0.02).floor())
			grid.get_or_add(c, []).append(v)
	var worst := 0.0
	var off := 0
	var n := 0
	for v in s.pos.size():
		if s.kind(v) != RollMesh.LINK and s.kind(v) != RollMesh.RISE:
			continue
		n += 1
		var one: float = s.at[v * 4 + 2] * 0.99999                          # 差一點點就滿一節
		var p: Vector3 = s.moved(v, Vector3(one, one, 1.0))
		var near := INF
		var c := Vector3i((p / 0.02).floor())
		for x in [-1, 0, 1]:
			for y in [-1, 0, 1]:
				for z in [-1, 0, 1]:
					for w: int in grid.get(c + Vector3i(x, y, z), []):
						near = minf(near, s.pos[w].distance_to(p))
		if near * k > NEAR:
			off += 1
		else:
			worst = maxf(worst, near * k)
	# 友軍的網格刪過看不見的面，有些節本來就缺幾個角，對不到同一個頂點
	if off > n * (0.05 if name.contains("sherman") or name.contains("churchill") or name == "" else 0.0):
		bad.append("%s 走滿一節有 %d／%d 個頂點對不上下一節" % [name, off, n])
	return worst

func _ally(kit: String) -> void:
	var tank := AlliedTank.new(kit)
	root.add_child(tank)
	tank._nodes.hull.visible = true
	var hull: MeshInstance3D = tank._nodes.hull
	var list: Array[MeshInstance3D] = [hull]
	var bad := []
	var at := [0.0, 0.0]
	var go := func(ahead: float, turn: float) -> void:
		at[0] += ahead
		at[1] += turn
		tank._wheels.step(Vector3(0, 0, at[0]) if turn == 0.0 else tank._wheels._pos, at[1])
	go.call(0.0, 0.0)
	for i in 20:
		go.call(0.1, 0.0)
	var note := _measure(list, func(d: float) -> void: go.call(d, 0.0), true, bad)
	var was := _roll_of(hull)
	go.call(0.0, 0.05)
	var step := _roll_of(hull) - was
	if step.x >= 0.0 or step.y <= 0.0 or absf(step.x + step.y) > 0.001:
		bad.append("原地往左轉，左右履帶該一退一進，結果 %.3f、%.3f" % [step.x, step.y])
	var other := AlliedTank.new(kit)
	if other._nodes.hull.material_override == hull.material_override:
		bad.append("兩輛戰車共用同一份材質，履帶會一起動")
	other.free()
	if int(hull.mesh.get_meta("roll").wheels) != {"sherman": 11, "churchill": 13}[kit]:
		bad.append("輪子數目不對")
	say(bad.is_empty(), "%s（%s）" % [Allies.NAMES[kit], kit], note if bad.is_empty() else "；".join(bad))
	tank.free()

## 列車砲轉車台：橋轉多少，兩端的走行輪就在環形軌上滾多少
func _bridge() -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://assets/turntable/bridge.res")
	root.add_child(mi)
	Gfx.dress(mi, Gfx.surface_material([0]), Gfx.ident_material(1, 0.0))
	var bad := []
	var r := Rolling.new()
	if not Rolling.has(mi.mesh):
		say(false, "列車砲轉車台", "走行輪沒有資料")
		return
	r.add(mi, mi)
	r.step(Vector3.ZERO, 0.0)
	r.step(Vector3.ZERO, 0.001)
	var s: Verts = Verts.new(mi.mesh)
	var n := {}
	for v in s.pos.size():
		if s.kind(v) != RollMesh.RING:
			continue
		n[s.at[v * 4]] = true
		if absf(s.pos[v].y - (s.how[v * 4] - 0.3)) < 0.002:               # 最低點：跟著橋轉、又往回滾，相對地面應該不動
			var slip := (s.moved(v, _roll_of(mi)).rotated(Vector3.UP, 0.001) - s.pos[v]).length()
			if slip > 0.0012:
				bad.append("走行輪在環形軌上打滑 %.4f 公尺（橋走了 0.012）" % slip)
	if n.size() != 4:
		bad.append("該有 4 個走行輪，找到 %d 個" % n.size())
	say(bad.is_empty(), "列車砲轉車台的走行輪", "4 個，貼著環形軌滾、不打滑" if bad.is_empty() else "；".join(bad))
	mi.free()

# ---- f 停著時的外形 ----

## 每個三角形三個角的位置（取到 0.1 公釐）、零件編號、顏色鍵，排序後算一個指紋：頂點順序、接縫多做的頂點不影響
static func shape(m: Mesh) -> Dictionary:
	var a := m.surface_get_arrays(0)
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var info: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var list := PackedStringArray()
	for i in range(0, idx.size(), 3):
		var t := PackedStringArray()
		for j in 3:
			var v := idx[i + j]
			var p := (pos[v] * 10000.0).round()
			t.append("%d,%d,%d,%d,%d,%d" % [p.x, p.y, p.z, roundi(info[v * 4] * 255.0), roundi(info[v * 4 + 1] * 255.0), roundi(info[v * 4 + 3] * 255.0)])
		list.append("|".join(t))
	list.sort()
	return {"tris": idx.size() / 3, "shape": "\n".join(list).md5_text()}

func _rest() -> void:
	var now := {}
	for dir: String in ["models", "allies", "turntable"]:
		for f in DirAccess.get_files_at("res://assets/" + dir):
			var name := f.trim_suffix(".remap").get_basename()
			if RollMesh.spec_name(name) != "":
				now[name] = shape(load("res://assets/%s/%s.res" % [dir, name]))
	if DevArgs.has("save"):
		var o := FileAccess.open(GOLD, FileAccess.WRITE)
		o.store_string(JSON.stringify(now, "\t") + "\n")
		print("記下 %d 個網格停著時的樣子" % now.size())
		return
	var gold: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLD))
	var bad := []
	for name: String in now:
		if not gold.has(name) or int(gold[name].tris) != int(now[name].tris) or gold[name].shape != now[name].shape:
			bad.append(name)
	for name: String in gold:
		if not now.has(name):
			bad.append(name + " 不見了")
	say(bad.is_empty(), "停著時的外形、面數和加履帶動作之前一模一樣", "%d 個網格" % now.size() if bad.is_empty() else "不一樣的是 %s。外形是故意改的就用 --save 重記" % ", ".join(bad))

# ---- 著色器（--gpu，要有畫面） ----

## 顯示卡真的把頂點搬到哪裡：每個頂點畫成一個像素，座標編進顏色（和編號畫面同一種 39 進位），讀回來和上面的公式比。
## 兩份公式（著色器、這個檔案）只要有一份改了沒改另一份，這裡就會不過
const CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/roll.gdshaderinc"
uniform int axis = 0;
varying flat vec3 v_out;
void vertex() {
	float part = 0., mixed;
	vec3 p = VERTEX, n = NORMAL;
	roll_move(CUSTOM1, CUSTOM2, p, n, part, mixed);
	int k = int(floor((p[axis] + 16.) * 1800. + .5));
	v_out = (64. + 5. * vec3(float(k % 39), float((k / 39) % 39), float(k / 1521))) / 255.;
	POSITION = vec4((vec2(float(VERTEX_ID % 256), float(VERTEX_ID / 256)) + .5) / 128. - 1., .5, 1.);
	POINT_SIZE = 1.;
}
void fragment() { ALBEDO = v_out; }
"""

func _gpu() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var cam := Camera3D.new()
	vp.add_child(cam)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = CODE
	var mi := MeshInstance3D.new()
	mi.material_override = mat
	mi.custom_aabb = AABB(Vector3(-50, -50, -50), Vector3(100, 100, 100))
	vp.add_child(mi)
	var worst := 0.0
	var bad := []
	var count := 0
	for dir: String in ["models", "allies", "turntable"]:
		for f in DirAccess.get_files_at("res://assets/" + dir):
			var name := f.trim_suffix(".remap").get_basename()
			if RollMesh.spec_name(name) == "":
				continue
			var mesh: Mesh = load("res://assets/%s/%s.res" % [dir, name])
			var a := mesh.surface_get_arrays(0)
			var points := []
			points.resize(Mesh.ARRAY_MAX)
			for i: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2]:
				points[i] = a[i]
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, points, [], {}, mesh.surface_get_format(0) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT | Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT))
			mi.mesh = am
			var s: Verts = Verts.new(mesh)
			var far := 0.0
			for roll: Vector3 in [Vector3.ZERO, Vector3(0.063, -0.041, 1.0), Vector3(7.31, 3.87, 0.6)]:
				mat.set_shader_parameter("roll", roll)
				var got: Array[PackedFloat32Array] = []
				for axis in 3:
					mat.set_shader_parameter("axis", axis)
					for i in 2:
						await process_frame
					got.append(_read(vp.get_texture().get_image(), s.pos.size()))
				for v in s.pos.size():
					far = maxf(far, Vector3(got[0][v], got[1][v], got[2][v]).distance_to(s.moved(v, roll)))
			count += 1
			worst = maxf(worst, far)
			if far > 0.003:
				bad.append("%s 差 %.1f 公釐" % [name, far * 1000.0])
	say(bad.is_empty() and count > 0, "顯示卡搬動頂點的結果和公式一致", "%d 個網格，最多差 %.1f 公釐" % [count, worst * 1000.0] if bad.is_empty() else "；".join(bad))

func _read(img: Image, n: int) -> PackedFloat32Array:
	img.convert(Image.FORMAT_RGB8)
	var b := img.get_data()
	var out := PackedFloat32Array()
	out.resize(n)
	for v in n:
		var i := v * 3                                                     # 第 v 個像素就是第 v 個頂點
		out[v] = (roundf((b[i] - 64) / 5.0) + 39.0 * roundf((b[i + 1] - 64) / 5.0) + 1521.0 * roundf((b[i + 2] - 64) / 5.0)) / 1800.0 - 16.0
	return out
