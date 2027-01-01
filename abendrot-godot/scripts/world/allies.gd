class_name Allies
## 盟軍的車輛與飛機：每一個部位是自己的模型（tools/blender/ 的 sherman.py、churchill.py、spitfire.py、mustang.py、marauder.py、skytrain.py、balloon.py、convoy.py），
## 這裡記它們怎麼組起來。遊戲和工作台都讀這一份。

## 名稱 → [部位鑰匙, 檔名（assets/allies/）, 掛在哪個部位上, 原點在那個部位上的位置]；第一個是本體，上層要寫在前面
## 涉水筒還裝著的時候，砲塔要固定朝前，往後轉會撞到。拆掉之後左右不限
const KITS := {
	"sherman": [["hull", "sherman_hull", "", Vector3.ZERO], ["eng", "sherman_eng", "hull", Vector3.ZERO], ["trkL", "sherman_trkL", "hull", Vector3.ZERO], ["trkR", "sherman_trkR", "hull", Vector3.ZERO],
		["trunk", "sherman_trunk", "eng", Vector3.ZERO], ["tur", "sherman_tur", "hull", Vector3(0, 1.95, 0)], ["gun", "sherman_gun", "tur", Vector3(0, 0.285, 0.7)],
		["mg", "sherman_mg", "tur", Vector3.ZERO], ["hatch", "sherman_hatch", "tur", Vector3.ZERO]],      # 艙門打開的樣子是 sherman_hatch_open，原點相同，直接換
	"churchill": [["hull", "churchill_hull", "", Vector3.ZERO], ["eng", "churchill_eng", "hull", Vector3.ZERO], ["trkL", "churchill_trkL", "hull", Vector3.ZERO], ["trkR", "churchill_trkR", "hull", Vector3.ZERO],
		["trunk", "churchill_trunk", "eng", Vector3.ZERO], ["mg", "churchill_mg", "hull", Vector3(0.31, 1.33, 2.1)], ["tur", "churchill_tur", "hull", Vector3(0, 1.68, 0.18)], ["gun", "churchill_gun", "tur", Vector3(0, 0.36, 0.78)],
		["hatch", "churchill_hatch", "tur", Vector3.ZERO]],      # 艙門打開的樣子是 churchill_hatch_open，原點相同，直接換
	"spitfire": [["hull", "spitfire_hull", "", Vector3.ZERO], ["eng", "spitfire_eng", "hull", Vector3.ZERO], ["prop", "spitfire_prop", "eng", Vector3(0, 0, 2.24)],
		["wingL", "spitfire_wingL", "hull", Vector3.ZERO], ["wingR", "spitfire_wingR", "hull", Vector3.ZERO], ["tail", "spitfire_tail", "hull", Vector3.ZERO],
		["glass", "spitfire_glass", "hull", Vector3.ZERO]],     # 玻璃單獨一件（框留在機身），畫成鏤空網點就看得到座艙裡面
	"mustang": [["hull", "mustang_hull", "", Vector3.ZERO], ["eng", "mustang_eng", "hull", Vector3.ZERO], ["prop", "mustang_prop", "eng", Vector3(0, 0, 2.89)],
		["wingL", "mustang_wingL", "hull", Vector3.ZERO], ["wingR", "mustang_wingR", "hull", Vector3.ZERO], ["tail", "mustang_tail", "hull", Vector3.ZERO],
		["glass", "mustang_glass", "hull", Vector3.ZERO]],     # 美軍 F-6C 偵察機，原點在重心（第 99 號站位），部位分法和噴火相同
	"marauder": [["hull", "marauder_hull", "", Vector3.ZERO], ["wingL", "marauder_wingL", "hull", Vector3.ZERO], ["wingR", "marauder_wingR", "hull", Vector3.ZERO],
		["engL", "marauder_engL", "wingL", Vector3.ZERO], ["engR", "marauder_engR", "wingR", Vector3.ZERO], ["tail", "marauder_tail", "hull", Vector3.ZERO], ["tur", "marauder_tur", "hull", Vector3(0, 1.03, -4.68)],
		["bayL", "marauder_bayL", "hull", Vector3(0.595, -1.005, 0)], ["bayR", "marauder_bayR", "hull", Vector3(-0.595, -1.005, 0)],
		["bayL2", "marauder_bayL2", "bayL", Vector3(-0.31, -0.12, 0)], ["bayR2", "marauder_bayR2", "bayR", Vector3(0.31, -0.12, 0)],
		["propL", "marauder_prop", "engL", Vector3(3.33, 0.1, 3.33)], ["propR", "marauder_prop", "engR", Vector3(-3.33, 0.1, 3.33)], ["glass", "marauder_glass", "hull", Vector3.ZERO]],     # 炸彈是另一個檔 marauder_bomb，原點在重心
	"skytrain": [["hull", "skytrain_hull", "", Vector3.ZERO], ["wingL", "skytrain_wingL", "hull", Vector3.ZERO], ["wingR", "skytrain_wingR", "hull", Vector3.ZERO],
		["engL", "skytrain_engL", "hull", Vector3.ZERO], ["engR", "skytrain_engR", "hull", Vector3.ZERO], ["tail", "skytrain_tail", "hull", Vector3.ZERO],
		["propL", "skytrain_prop", "engL", Vector3(2.86, 0, 3.2)], ["propR", "skytrain_prop", "engR", Vector3(-2.86, 0, 3.2)],
		["glass", "skytrain_glass", "hull", Vector3.ZERO]],     # 貨艙門在左後方，門板拆掉了；空投箱 skytrain_crate、降落傘 skytrain_chute 不算飛機的部位
	"balloon": [["hull", "balloon_hull", "", Vector3.ZERO], ["bagF", "balloon_bagF", "hull", Vector3.ZERO], ["bagA", "balloon_bagA", "hull", Vector3.ZERO],
		["finL", "balloon_finL", "bagA", Vector3.ZERO], ["finR", "balloon_finR", "bagA", Vector3.ZERO], ["finB", "balloon_finB", "bagA", Vector3.ZERO],
		["rig", "balloon_rig", "hull", Vector3.ZERO], ["ballast", "balloon_ballast", "rig", Vector3.ZERO]],      # 原點是吊繩收攏的繫點，纜繩從轉環底下 (0, -0.27, 0) 往下畫。升空時 skip 掉 ballast
	"balloon_far": [["hull", "balloon_far", "", Vector3.ZERO]],      # 60 公尺以外用這個，原點與完整版相同
	"balloon_wreck": [["hull", "balloon_wreck", "", Vector3.ZERO]],
	"balloon_ground": [["hull", "balloon_winch", "", Vector3.ZERO], ["balPit", "balloon_wall", "hull", Vector3.ZERO], ["balGas", "balloon_gas", "hull", Vector3.ZERO], ["balMat", "balloon_tarp", "hull", Vector3.ZERO]],      # 綁在船上時只放絞盤：skip balPit、balGas、balMat。纜繩下端在捲筒前緣 (0, 0.80, 0.24)
}
const LIFT := {"sherman": 25.0, "churchill": 20.0}        # 主砲最多抬高幾度（史實）
## 主砲最多往下幾度：[離正前方幾度以內, 幾度]。再低砲管會碰到翹起的履帶、引擎蓋或車尾掛的東西
const DROP := {"sherman": [[180.0, 10.0]], "churchill": [[15.0, 12.0], [40.0, 10.0], [130.0, 12.0], [180.0, 5.0]]}
const PART := {"hull": "車體", "eng": "引擎", "trkL": "左履帶", "trkR": "右履帶", "tur": "砲塔", "gun": "主砲", "mg": "機槍", "hatch": "車長艙門", "trunk": "涉水筒",
	"wingL": "左主翼", "wingR": "右主翼", "tail": "機尾", "prop": "螺旋槳", "glass": "座艙罩", "engL": "左發動機", "engR": "右發動機", "propL": "左螺旋槳", "propR": "右螺旋槳", "bayL": "左彈艙門外片", "bayL2": "左彈艙門內片", "bayR": "右彈艙門外片", "bayR2": "右彈艙門內片",
	"bagF": "布囊前段", "bagA": "布囊後段", "finL": "左尾翼", "finR": "右尾翼", "finB": "下尾翼", "rig": "吊索", "ballast": "壓載沙包",
	"balPit": "沙包固定座", "balGas": "氫氣鋼瓶", "balMat": "鋪地帆布與器材"}
## 沒有自己上色的地方用的配色（舊版 PAL.air）
const PAL := [0x5d6148, 0x4f5342, 0x6c705a, 0x8a8c80, 0x5a5852, 0x26282a, 0xd8d2bd, 0x6e5a3e]

const NAMES := {"sherman": "雪曼 M4A1 戰車", "churchill": "邱吉爾 Mk VII 步兵戰車", "spitfire": "噴火戰鬥機 Mk IX", "mustang": "F-6C 野馬戰術偵察機", "marauder": "B-26B 掠奪者轟炸機", "skytrain": "C-47 空中列車運輸機", "balloon": "防空氣球",
	"balloon_ground": "氣球地面設備", "balloon_wreck": "洩氣的防空氣球", "balloon_far": "防空氣球（遠景）"}

static func mesh(file: String) -> ArrayMesh:
	return load("res://assets/allies/%s.res" % file)

## 飛機的發動機艙不叫引擎（百科和工作台顯示用）
static func part_name(kit: String, key: String) -> String:
	if kit in ["spitfire", "mustang", "marauder", "skytrain"] and key == "hull":
		return "機身"
	if key == "hull" and kit.begins_with("balloon"):
		return {"balloon": "布囊中段", "balloon_ground": "絞盤", "balloon_wreck": "洩氣的布囊", "balloon_far": "氣球"}[kit]
	return PART[key]

## 組成一台：回傳部位鑰匙 → 模型節點。skip 裡的部位不裝（例如上岸拆掉涉水筒）
static func build(kit: String, parent: Node3D, material: Material, ident: Material, skip := []) -> Dictionary:
	var out := {}
	for p: Array in KITS[kit]:
		if skip.has(p[0]) or skip.has(p[2]):
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh(p[1])
		mi.position = p[3]
		(out.get(p[2], parent) as Node3D).add_child(mi)
		Gfx.dress(mi, material, ident)
		out[p[0]] = mi
	return out

## 部位的原點在本體座標上的位置（一路往上加到本體）
static func place(kit: String, key: String) -> Vector3:
	var at := Vector3.ZERO
	if key.ends_with("#gun"):
		at = SWIVEL[kit]
	key = key.get_slice("#", 0)
	while key != "":
		for p: Array in KITS[kit]:
			if p[0] == key:
				at += p[3]
				key = p[2]
				break
	return at

## 轉起來的螺旋槳：槳葉換成一圓盤的網點（shaders/propeller.gdshader），只留中間的整流罩。回傳 [整流罩, 圓盤]，原點都是螺旋槳的原點，圓盤自己轉
const HUB := 0.36                # 整流罩的半徑，公尺；比這更外面的都是槳葉
const DISC := preload("res://shaders/propeller.gdshader")
const WHIRL := 16.0              # 圓盤每秒轉幾弧度。真的是一百三十左右，但每一格轉超過八分之一圈，四片槳葉看起來就會倒著轉

static func whirling(kit: String) -> Array[Mesh]:
	var name := kit + "/whirl"
	if _fused.has(name):
		return _fused[name]
	var from := mesh(kit + "_prop")
	var all := from.surface_get_arrays(0)
	var points: PackedVector3Array = all[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = all[Mesh.ARRAY_INDEX]
	var hub := PackedInt32Array()
	var wide := 0.0
	for i in range(0, index.size(), 3):
		var far := 0.0
		for k in 3:
			var p := points[index[i + k]]
			far = maxf(far, Vector2(p.x, p.y).length())
		wide = maxf(wide, far)
		if far < HUB:
			hub.append_array(index.slice(i, i + 3))
	all[Mesh.ARRAY_INDEX] = hub
	var spinner := ArrayMesh.new()
	spinner.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all, [], {}, from.surface_get_format(0) & CUSTOM)
	var flat := []
	flat.resize(Mesh.ARRAY_MAX)
	flat[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-wide, -wide, 0), Vector3(wide, -wide, 0), Vector3(wide, wide, 0), Vector3(-wide, wide, 0)])
	var size := Vector2(1.0 / wide, 0)
	flat[Mesh.ARRAY_TEX_UV2] = PackedVector2Array([size, size, size, size])
	flat[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var disc := ArrayMesh.new()
	disc.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, flat)
	var skin := ShaderMaterial.new()
	skin.shader = DISC
	disc.surface_set_material(0, skin)
	var out: Array[Mesh] = [spinner, disc]
	_fused[name] = out
	return out

const SWIVEL := {"sherman": Vector3(-0.43, 1.07, 0.25)}      # 車頂機槍在哪裡轉：槍架柱的正上方、耳軸的高度

## 一個模型只留槍架柱（post）或只留柱子以外的：柱子是轉軸周圍四公分以內、或整個在槍底下的那些三角形
static func _only(part: Array, axis: Vector3, post: bool) -> void:
	var points: PackedVector3Array = part[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = part[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for i in range(0, index.size(), 3):
		var high := -INF
		var wide := 0.0
		for k in 3:
			var p := points[index[i + k]]
			high = maxf(high, p.y)
			wide = maxf(wide, Vector2(p.x - axis.x, p.z - axis.z).length())
		if (high < axis.y - 0.14 or high < axis.y - 0.04 and wide < 0.04) == post:
			keep.append_array(index.slice(i, i + 3))
	part[Mesh.ARRAY_INDEX] = keep

static var _fused := {}
const CUSTOM := Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT | Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT

## 把一個部位的網格資料接到 all 後面（all 空的＝第一個），off＝往哪裡挪
static func join(all: Array, part: Array, off: Vector3) -> Array:
	if off != Vector3.ZERO:
		var points: PackedVector3Array = part[Mesh.ARRAY_VERTEX]
		for i in points.size():
			points[i] += off
		part[Mesh.ARRAY_VERTEX] = points
	if all.is_empty():
		return part
	var index: PackedInt32Array = part[Mesh.ARRAY_INDEX]
	var base: int = all[Mesh.ARRAY_VERTEX].size()
	for i in index.size():
		index[i] += base
	part[Mesh.ARRAY_INDEX] = index
	for i in Mesh.ARRAY_MAX:
		if part[i] != null:
			var whole: Variant = all[i]
			whole.append_array(part[i])
			all[i] = whole
	return all

## 把幾個不會各自動的部位接成一個網格（原點是第一個部位的原點）：戰場上少畫很多次。做過的留著共用。open＝車長艙門打開的樣子。
## 履帶帶著「怎麼動」的資料（tools/roll_mesh.gd），車體沒有，補零（＝不動）一起接起來
## 雪曼車頂那挺 .50 是一整個模型：「mg#post」是鎖在砲塔上的槍架柱，「mg#gun」是會轉的槍，原點在 SWIVEL（砲塔座標）
static func fused(kit: String, keys: Array, open := false) -> ArrayMesh:
	var name := kit + "/" + "+".join(keys) + ("/open" if open else "")
	if _fused.has(name):
		return _fused[name]
	var all := []
	var home := place(kit, keys[0])
	var bare := keys.map(func(k: String) -> String: return k.get_slice("#", 0))
	var used: Array = KITS[kit].filter(func(p: Array) -> bool: return bare.has(p[0]))
	var tracks: Array = used.filter(func(p: Array) -> bool: return Rolling.has(mesh(p[1])))
	for p: Array in used:
		var part := mesh(p[1] + ("_open" if open and p[0] == "hatch" else "")).surface_get_arrays(0)
		if not tracks.is_empty() and part[Mesh.ARRAY_CUSTOM1] == null:
			var still := PackedFloat32Array()
			still.resize((part[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 4)
			part[Mesh.ARRAY_CUSTOM1] = still
			part[Mesh.ARRAY_CUSTOM2] = still.duplicate()
		if keys.has(p[0] + "#post") != keys.has(p[0] + "#gun"):
			_only(part, SWIVEL[kit], keys.has(p[0] + "#post"))
		all = join(all, part, place(kit, p[0]) - home)
	var out := ArrayMesh.new()
	var like := mesh((used[0] if tracks.is_empty() else tracks[0])[1])
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all, [], {}, like.surface_get_format(0) & CUSTOM)
	if not tracks.is_empty():
		out.set_meta("roll", like.get_meta("roll"))
	_fused[name] = out
	return out
