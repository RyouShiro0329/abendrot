class_name AlliedRoute
extends RefCounted
## 幫一輛友軍戰車找一段路（battle/allied_armour.gd 一次跑一件）：先挑停在哪裡，再用 1 公尺格繞過打不穿的障礙物、工事、殘骸、地雷、深水、陡坡。
## 算一次要十幾毫秒，一口氣算完手機會頓，所以拆成每幀做一點，一段路大約半秒算好；戰車邊開邊等，開到之前就接上了。
## 長距離不用這個：沿公路網走（world/road_net.gd），這裡只管接下來五十公尺怎麼開。

const MARGIN := 24               # 找路的範圍比起點、終點多寬幾公尺
const ROWS := 3                  # 每幀量幾排地面高度
const BLOCKS := 14               # 每幀擺幾個障礙物
const TRIES := 3                 # 挑好的位置開不過去，最多換幾個
const STEEP := 1.1               # 兩公尺內差這麼多就開不上去（29 度）
const CLIMB := 8.0               # 自己就停在陡坡上（被彈坑炸塌的邊坡）：這麼近的陡坡先當成很難開的路，才爬得出來
const HARD := 9.0
const OFF_ROAD := 1.7            # 沿路走的時候，路面以外的地方算遠幾倍
const CLOSE := 2.5               # 終點離想去的地方這麼近就算到得了

var tank: AlliedTank
var armour: AlliedArmour
var plan := ""                   # 做什麼用的：post 堤腳的位置、leg 沿路一段、perch 打任務目標的位置
var from := Vector2.ZERO
var spots: Array[Vector2] = []   # 想停的位置，排前面的優先
var good := Callable()           # 這個位置合不合用（看不看得到要打的東西）；沒給就不問
var road := PackedVector2Array() # 沿著哪條路走
var to := Vector2.INF            # 挑中的位置
var path := PackedVector2Array()
var reached := false             # 真的開得到；false 時 path 是開得到的最近處
var done := false

var _stage := 0
var _tries := 0
var _grid: AStarGrid2D
var _lo := Vector2i.ZERO
var _hi := Vector2i.ZERO
var _row := 0
var _high: Array[PackedFloat32Array] = []       # 每一排的地面高度（左右各多一格）
var _blocks: Array[Vector3] = []                # 障礙物：x、z、半徑（已經加上車寬）
var _mark := 0
var _tilted := false             # 起點自己就在陡坡上

func step() -> void:
	match _stage:
		0: _choose()
		1: _slopes()
		2: _obstacles()
		3: _solve()

## 一幀試一個停車位置
func _choose() -> void:
	if spots.is_empty():
		done = true
		return
	var at: Vector2 = spots.pop_front()
	if armour.fits(tank, at) and (not good.is_valid() or good.call(at)):
		to = at
		_grid = null
		_stage = 1

func _open() -> void:
	_lo = Vector2i(from.min(to).floor()) - Vector2i(MARGIN, MARGIN)
	_hi = Vector2i(from.max(to).ceil()) + Vector2i(MARGIN, MARGIN)
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(_lo, _hi - _lo)
	_grid.cell_size = Vector2.ONE
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	if road.size() > 1:
		_grid.fill_weight_scale_region(_grid.region, OFF_ROAD)
		for i in road.size() - 1:
			if maxf(road[i].distance_to(from), road[i].distance_to(to)) > from.distance_to(to) + MARGIN:
				continue
			for k in ceili(road[i].distance_to(road[i + 1]) / 2.0):
				var c := Vector2i(road[i].move_toward(road[i + 1], k * 2.0).round())
				_grid.fill_weight_scale_region(Rect2i(c - Vector2i(2, 2), Vector2i(5, 5)).intersection(_grid.region), 1.0)
	_blocks = armour.obstacles(tank, Rect2(_lo, _hi - _lo))
	_row = 0
	_mark = 0
	_high.clear()
	_tilted = maxf(absf(Gfx.height(from.x + 1, from.y) - Gfx.height(from.x - 1, from.y)), absf(Gfx.height(from.x, from.y + 1) - Gfx.height(from.x, from.y - 1))) > STEEP * 0.8

func _slopes() -> void:
	if _grid == null:
		_open()
		return
	var land: TerrainData = armour.battle.map.terrain_data
	var w := _hi.x - _lo.x
	for n in ROWS:
		var z := _lo.y - 1 + _row            # 多量上下各一排
		if z > _hi.y:
			_stage = 2
			return
		var line := PackedFloat32Array()
		line.resize(w + 2)
		for i in w + 2:
			line[i] = Gfx.height(_lo.x - 1 + i, z)
		_high.append(line)
		_row += 1
		if _high.size() < 3:
			continue
		var up := _high[-3]
		var mid := _high[-2]
		var y := z - 1
		for i in w:
			var x := _lo.x + i
			if absf(mid[i + 2] - mid[i]) > STEEP or absf(line[i + 1] - up[i + 1]) > STEEP or y < MapGeo.shore(x) + 1.0:
				if _tilted and from.distance_to(Vector2(x, y)) < CLIMB:
					_grid.set_point_weight_scale(Vector2i(x, y), HARD)
				else:
					_grid.set_point_solid(Vector2i(x, y))
			elif x % 2 == 0 and y % 2 == 0 and land.deep(x, y):
				_grid.fill_solid_region(Rect2i(x - 1, y - 1, 3, 3).intersection(_grid.region))

func _obstacles() -> void:
	for n in BLOCKS:
		if _mark >= _blocks.size():
			_stage = 3
			return
		var b := _blocks[_mark]
		_mark += 1
		var at := Vector2(b.x, b.y)
		var r := minf(b.z, from.distance_to(at) - 0.6)      # 已經貼著它停的：至少讓出車子現在站的地方，才開得出去
		for x in range(ceili(at.x - r), floori(at.x + r) + 1):
			for z in range(ceili(at.y - r), floori(at.y + r) + 1):
				var q := Vector2i(x, z)
				if _grid.region.has_point(q) and Vector2(q).distance_to(at) < r:
					_grid.set_point_solid(q)

func _solve() -> void:
	var a := Vector2i(from.round())
	for x in range(-1, 2):
		for z in range(-1, 2):
			_grid.set_point_solid(a + Vector2i(x, z), false)
	path = _straight(_grid.get_point_path(a, Vector2i(to.round()), true))
	reached = not path.is_empty() and path[-1].distance_to(to) < CLOSE
	_tries += 1
	if not reached and not spots.is_empty() and _tries < TRIES:
		_stage = 0
		return
	done = true

## 格子路線一格一格折來折去：中間沒有東西擋的就直接連過去
func _straight(way: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var i := 0
	while i < way.size() - 1:
		var k := mini(i + 24, way.size() - 1)
		while k > i + 1 and not _open_between(way[i], way[k]):
			k -= 1
		out.append(way[k])
		i = k
	return out

func _open_between(a: Vector2, b: Vector2) -> bool:
	var worst := maxf(_grid.get_point_weight_scale(Vector2i(a)), _grid.get_point_weight_scale(Vector2i(b)))
	var n := ceili(a.distance_to(b) * 1.5)
	for i in range(1, n):
		var q := Vector2i(a.lerp(b, float(i) / n).round())
		if _grid.is_point_solid(q) or _grid.get_point_weight_scale(q) > worst:
			return false
	return true
