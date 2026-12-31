class_name Footprint
extends RefCounted
## 擋路外形：建築在地面上圍起來的範圍，座機與車輛走到這裡就停。砲彈與視線照模型本身算（world/game_map.gd 的命中外形），不看這裡。
## 大多數建築用整個模型的外框就夠準。外框裡有大塊空地的（風車的葉片、L 形的房子、圓的覆土、散落的瓦礫）寫在下面兩張表，拆成幾塊貼著牆的形狀。
## 每一塊：四個數字是矩形 [x0, z0, x1, z1]，三個數字是圓 [x, z, 半徑]，都是模型自己的座標、公尺。一棟最多 4 塊（每一幀都要算）；垮掉以後的瓦礫不寫在這裡，由 fx/rubble.gd 照最後躺成的樣子切成細條，走近了才細算（push_heap）。
## 怎麼取：座機高 4.8 公尺，離地 0.3～4.8 公尺看得到的東西都要包進去（再低的地坪、鐵軌踩得過去）；高牆多留 0.35 公尺，座機肩膀比腳寬，貼太近會插進牆裡。
## 改了模型或加了新建築跑 tests/air-wall.gd：離牆太遠就被擋住、或走得進牆裡，都會列出來。

## 場景物件：模型檔名
const PROPS := {
	"windmill": [[0.0, 0.0, 3.45], [2.0, -2.1, 1.35]],                                    # 石塔、最低那片葉片的尖端（離地 2.8 公尺）
	"church": [[-4.35, -6.7, 4.35, 10.85], [-2.85, -12.17, 2.85, -6.7]],                 # 中殿、鐘樓
	"goods_shed": [[-5.0, -6.5, 5.0, 6.5], [5.0, 3.4, 6.4, 5.8]],                        # 貨棚、斜坡道
	"ruin_b": [[-4.6, -4.75, 4.43, 5.0], [-2.85, 5.0, 4.43, 5.6], [-0.1, 5.6, 4.15, 7.1], [-5.21, 5.9, -3.9, 7.35]],   # 牆、牆外三堆石塊（0.6～0.8 公尺高）
	"charge_magazine": [[-5.6, -5.64, 5.6, 0.0], [0.0, -0.4, 5.5]],                      # 正面擋牆、覆土的弧形斜坡
	"shell_magazine": [[-5.7, -6.4, 5.7, 0.5], [0.0, -0.1, 5.75]],                       # 正面兩道翼牆中間有吊彈的天車，整塊擋住
	"magazine_ruin": [[-5.5, -3.6, 5.5, 0.3], [-4.8, -4.6, 4.8, -3.6], [0.0, -0.2, 5.6], [-1.6, -4.2, 3.25]],   # 炸剩的覆土、散在門口的碎塊
	"fire_control": [[-5.0, -2.1, 5.0, 1.6], [-3.6, -3.55, 3.6, -2.1], [0.0, 0.15, 4.75]],   # 覆土與前面的弧形斜坡、後門
	"ammo_bunker_a": [[0.0, 1.32, 4.79], [-5.1, -3.5, 5.0, 3.2], [-4.4, -5.2, 4.85, -3.4]],      # 覆土、正面牆與翼牆、門前的小車和絞盤（窄軌踩得過去）
	"ammo_bunker_b": [[0.0, 1.4, 4.3], [-5.55, -3.05, 5.6, 3.75], [-5.2, -5.6, 3.25, -2.7], [-4.4, 3.0, 4.4, 4.95]],      # 覆土（後面兩塊）、正面牆與翼牆、擋牆和門型吊車
	# 海岸砲台與觀測所的配套建築（tools/blender/battery.py）：三面覆土的土丘，連正面兩道翼牆整塊擋住。高度從壕邊的地面算（壕底往上 1.6 公尺）
	"ammo_607": [[-11.0, -5.95, 11.0, 5.9], [-9.6, -5.95, 9.7, 7.7], [-5.5, -7.9, -4.1, -5.4]],                 # 後兩個角是圓的，用兩塊交疊；第三塊是門口的吊臂
	"shelter_622": [[-10.2, -6.3, 11.2, 6.4], [-9.0, -6.3, 10.1, 7.9]],
	"power_183": [[-9.5, -6.3, 9.2, 8.2], [-8.4, -6.3, 8.2, 9.65], [-9.8, -8.3, -7.8, -5.8], [-5.1, -6.7, 6.8, -5.9]],      # 後兩塊是加油口和門面上的配電箱
	"kitchen_645": [[-10.0, -6.25, 8.1, -2.8], [-8.8, -6.25, 8.05, 5.75], [-8.4, -6.2, 7.2, 7.8]],
	"water_646": [[-7.1, -4.6, 7.1, 5.6], [-6.0, -4.6, 5.8, 6.25], [-0.2, -4.7, 3.0]],                # 第三塊是門前半圓井的欄杆
	"light_277": [[-9.2, -6.1, 9.1, 7.0], [-8.2, -6.1, 7.9, 8.1]],
	"light_stand": [[0.0, 0.0, 3.8], [-3.3, -4.0, 1.9, -1.0], [-1.0, 0.0, 0.6, 4.3]],
	"shelter_twin": [[-5.5, -3.2, 5.1, 3.4], [-5.2, -3.2, 5.0, 3.9]],
	"engine_283": [[-6.6, -4.7, 6.1, 4.9], [-5.8, -4.9, 5.8, 5.9]],
	"radio_room": [[-4.9, -3.4, 4.9, 3.6], [-4.4, -3.4, 4.2, 4.4]],
	"range_post": [[-4.95, -1.0, 4.95, 4.05], [-3.7, -2.3, 3.4, -0.9], [-0.5, -3.6, 2.5, -2.2]],      # 基座與撐偽裝網的木架。架子之間的縫走不進去，算實心，免得從上面落下來卡在裡面
	"drive_house": [[-2.3, -1.77, 3.2, 1.65]],                                           # 旁邊那片 18 公分厚的地坪踩得過去
}

## 單位類的建築：模型檔名 → 部位（battle/mover.gd 的 SOLID_PARTS）。沒列到的部位照自己的外框；空的＝整個埋在主體或地下，不必擋。
## 坑道口（觀測所、發電機碉堡的後門）由 world/pits.gd 擋，這裡不用寫。
const UNITS := {
	"raketensilo": {"hull": [[0.0, 0.0, 3.75], [3.1, 1.9, 4.65, 3.25]]},                 # 井口的圓牆、控制箱；外圈 12 公分厚的地坪踩得過去
	"gefechtsstand": {"hull": [[-6.3, -2.6, 6.3, 5.8], [-4.3, -6.1, 4.3, -2.6], [4.3, -4.7, 5.3, -2.6], [-2.3, 5.8, 2.3, 7.0]]},   # 主屋、前廳、天線架、後門臺階
	"emp_mgb": {"hull": [[0.0, 0.0, 3.6], [-2.3, -3.83, 1.3, -2.5]], "gen": [[2.15, -2.25, 0.95]]},   # 圓形沙包、後門
	"emp_wach": {"hull": [[0.0, 0.0, 3.27], [-3.67, -2.62, 2.1, -0.9]]},                 # 圓形沙包、上去的梯子
	"emp_wachp": {"hull": [[0.0, 0.0, 3.27], [-3.67, -2.62, 2.1, -0.9]]},
	"emp_m272": {"hull": [[-6.4, -7.6, 6.4, 6.64], [-1.8, -9.5, 1.8, -7.6]]},            # 砲廓、後門的擋牆
	"emp_battgen": {"hull": [[-3.5, -3.0, 3.5, 2.8]]},
	"emp_r667": {"gen": [[0.95, -11.1, 5.45, -9.0], [1.6, -11.72, 4.7, -11.1], [0.95, -9.0, 4.1, -5.3]]},          # 發電機掩體、連到砲廓的管線
	"emp_fcp": {"hull": [[-6.0, -6.2, 6.0, 1.2], [-7.2, -3.8, 7.2, 0.0], [-6.9, 1.2, 6.9, 4.6], [-6.1, 4.6, 6.1, 7.0], [-5.1, 7.0, 5.1, 9.15], [-12.6, -6.5, -12.0, -0.55], [-12.6, -1.15, -8.15, -0.55], [11.05, -3.4, 12.15, -1.0], [9.15, -0.15, 10.25, 1.65],      # 主體、兩側的電纜管、往前收的階、發電機的兩道擋牆、配電櫃、線盤
			[-3.75, -6.95, 1.75, -6.2], [2.6, -7.95, 4.95, -6.2], [5.05, -8.0, 6.1, -6.2], [-5.5, -6.55, -4.6, -6.2], [-8.9, -4.95, -6.0, -4.05], [6.0, -5.25, 8.15, -2.7],      # 背面的百葉與機櫃、後門的擋牆、通到發電機與水櫃的管線
			[-7.35, 1.05, 7.35, 2.35], [-6.35, 4.6, 6.35, 5.7], [-5.75, 7.0, 5.75, 7.75], [-5.45, 7.75, 5.45, 8.7]],      # 前緣一階一階收進去的牆腳
		"comp": [], "gen": [[-12.0, -6.1, -8.9, -1.15]], "wtank": [[8.15, -6.0, 11.25, -2.5]]},
	"emp_ost": {"hull": [[-3.75, -3.3, 3.75, 3.09]], "comp": [], "gen": [[-3.83, -6.42, -1.05, -4.0]]},
}

## 垮掉以後還站著的部位外形變小的：垮下來的那一塊由瓦礫自己擋（fx/rubble.gd），不要留著原本的牆
const FALLEN := {
	"emp_mgb": {"hull": [[0.0, 0.0, 3.35], [-1.7, -3.8, 1.05, -2.5]]},       # 沙包圈、後門剩下的矮牆
	"emp_fcp": {"hull": [[-12.6, -6.5, -12.0, -0.55], [-12.6, -1.15, -8.15, -0.55], [11.05, -3.4, 12.15, -1.0], [9.15, -0.15, 10.25, 1.65], [-8.9, -4.95, -6.0, -4.05], [6.0, -5.25, 8.15, -2.7]]},      # 主體整個垮了，剩下院子裡的擋牆、配電櫃、線盤、管線
}

static func box(b: AABB) -> Array:
	return [[b.position.x, b.position.z, b.end.x, b.end.z]]

static func of_prop(mesh: Mesh) -> Array:
	return PROPS.get(mesh.resource_path.get_file().get_basename(), box(mesh.get_aabb()))

static func of_part(file: String, part: String, b: AABB, fallen := false) -> Array:
	if fallen and FALLEN.has(file) and (FALLEN[file] as Dictionary).has(part):
		return FALLEN[file][part]
	return (UNITS.get(file, {}) as Dictionary).get(part, box(b))

## 一堆瓦礫的擋路外形，分兩步（fx/rubble.gd 用）：strips 把一塊磚石邊線上的點歸到一條一條的格子裡，slabs 把所有磚石的併起來。
## 同一條裡兩堆中間空得下座機的就分成兩塊。橫著切、直著切各試一次，取圍起來比較小的
const SLAB := 0.6                # 一條多寬（公尺）：擋路範圍最多比瓦礫大這麼多
const ROOM := 2.5                # 中間空超過這麼多才分開（座機寬 2.55）
const MISS := 0.1                # 斜的邊在兩點中間多伸出去的一點點

## 回傳 [橫著切, 直著切]，各是 {第幾條: [Vector4(沿著這一條從哪到哪, 這一條裡最窄到哪到哪), …]}
static func strips(points: PackedVector2Array) -> Array:
	var out := []
	for axis in 2:
		var side := 1 - axis
		var rows := {}
		for v in points:
			var k := floori(v[axis] / SLAB)
			if not rows.has(k):
				rows[k] = PackedVector2Array()
			rows[k].append(Vector2(v[side], v[axis]))
		for k: int in rows:
			var line: PackedVector2Array = rows[k]
			line.sort()
			var parts := []
			var now := Vector4(line[0].x, line[0].x, line[0].y, line[0].y)
			for v in line:
				if v.x - now.y >= ROOM:
					parts.append(now)
					now = Vector4(v.x, v.x, v.y, v.y)
				now.y = v.x
				now.z = minf(now.z, v.y)
				now.w = maxf(now.w, v.y)
			parts.append(now)
			rows[k] = parts
		out.append(rows)
	return out

static func slabs(all: Array) -> Array:
	var best := []
	var least := INF
	for axis in 2:
		var rows := {}
		for one: Array in all:
			for k: int in one[axis]:
				if not rows.has(k):
					rows[k] = []
				rows[k].append_array(one[axis][k])
		var out := []
		var area := 0.0
		for k: int in rows:
			var line: Array = rows[k]
			line.sort()
			var now: Vector4 = line[0]
			for v: Vector4 in line + [Vector4(INF, INF, 0, 0)]:
				if v.x - now.y < ROOM:
					now = Vector4(now.x, maxf(now.y, v.y), minf(now.z, v.z), maxf(now.w, v.w))
					continue
				area += (now.y - now.x) * (now.w - now.z)
				now += Vector4(-MISS, MISS, -MISS, MISS)
				out.append([now.z, now.x, now.w, now.y] if axis == 0 else [now.x, now.z, now.y, now.w])
				now = v
		if area < least:
			least = area
			best = out
	return best

## 離原點最遠伸到幾公尺（先用這個粗篩，太遠的不必細算）
static func reach(shapes: Array) -> float:
	var r := 0.0
	for s: Array in shapes:
		r = maxf(r, Vector2(s[0], s[1]).length() + float(s[2]) if s.size() == 3 else Vector2(maxf(absf(s[0]), absf(s[2])), maxf(absf(s[1]), absf(s[3]))).length())
	return r

## 把 p（模型座標）推到外形外面 pad 公尺，沿最近的那面牆出去；本來就在外面就不動
static func push(p: Vector2, pad: float, shapes: Array) -> Vector2:
	for k in mini(shapes.size(), 2):         # 兩塊交界的凹角：推出這一塊可能又碰到前一塊，再推一次
		var was := p
		for s: Array in shapes:
			p = _round(p, pad + float(s[2]), Vector2(s[0], s[1])) if s.size() == 3 else _rect(p, s[0] - pad, s[1] - pad, s[2] + pad, s[3] + pad)
		if p == was:
			break
	return p

## 把 p 推到一堆瓦礫（slabs 切出來的細長條）外面 pad 公尺：人當成圓的，每次從最近的那一條正對著推開，凹角裡推幾次就會停在兩邊都碰不到的地方。
## 夾在兩堆中間、縫又比人窄的，兩邊推來推去停不下來：改找整堆的出口
static func push_heap(p: Vector2, pad: float, shapes: Array) -> Vector2:
	var near := shapes.filter(func(s: Array) -> bool: return p.x > s[0] - pad * 2.0 and p.x < s[2] + pad * 2.0 and p.y > s[1] - pad * 2.0 and p.y < s[3] + pad * 2.0)
	var from := p
	for k in 12:
		var least := pad - 0.001
		var off := Vector2.ZERO
		for s: Array in near:
			var d := Vector2(p.x - clampf(p.x, s[0], s[2]), p.y - clampf(p.y, s[1], s[3]))
			var l := d.length()
			if l < least:
				least = l
				off = d
			if l < 0.001:                    # 已經在裡面了：先沿最近的那一邊出去
				return _out(from, pad, shapes)
		if least >= pad - 0.001:
			return p
		p += off / least * (pad - least)
	return _out(from, pad, shapes)

## 站在瓦礫正中央（垮下來的時候人就在那裡）：往四個方向各走到底，取最近的出口
static func _out(p: Vector2, pad: float, shapes: Array) -> Vector2:
	var best := p
	var least := INF
	for axis in 2:
		for side: float in [-1.0, 1.0]:
			var q := p
			var hit := true
			while hit:
				hit = false
				for s: Array in shapes:
					if q.x > s[0] - pad + 0.001 and q.x < s[2] + pad - 0.001 and q.y > s[1] - pad + 0.001 and q.y < s[3] + pad - 0.001:
						q[axis] = float(s[axis + (2 if side > 0.0 else 0)]) + pad * side
						hit = true
			if absf(q[axis] - p[axis]) < least:
				least = absf(q[axis] - p[axis])
				best = q
	return best

static func _round(p: Vector2, r: float, c: Vector2) -> Vector2:
	var d := p - c
	var l := d.length()
	return p if l >= r else c + (d / l if l > 0.001 else Vector2.RIGHT) * r

static func _rect(p: Vector2, x0: float, z0: float, x1: float, z1: float) -> Vector2:
	if p.x <= x0 or p.x >= x1 or p.y <= z0 or p.y >= z1:
		return p
	var m := minf(minf(p.x - x0, x1 - p.x), minf(p.y - z0, z1 - p.y))
	if m == p.x - x0:
		p.x = x0
	elif m == x1 - p.x:
		p.x = x1
	elif m == p.y - z0:
		p.y = z0
	else:
		p.y = z1
	return p
