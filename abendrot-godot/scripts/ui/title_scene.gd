class_name TitleScene
extends Control
## 標題畫面的背景（封面圖與上面會動的東西），照舊版 outpost.js。ui/title_screen.gd 把它放在字和按鍵的後面，每幀呼叫 advance()。
## 封面是從掩體裡往外看：上面是偽裝網、右下是沙包與油燈、中間的開口外面是下著雨的山谷與著火的村莊。
## 所以外面的東西（雨、火光、砲擊閃光、煙柱、地上的漣漪）只能畫在開口的範圍裡——用一塊遮罩裁掉，被沙包、油燈、偽裝網擋住的地方就看不到。
## 主人 2026-12-23：搬到 Godot 時漏了遮罩，雨下得像在掩體裡；補上舊版那塊粗略的多邊形後，雨又斷在沙包上方的半空中（下緣是直線、沒貼著沙包），
## 所以遮罩改成對著放大圖手描的輪廓（assets/title/scene.json）。
## 掩體裡的東西不裁：偽裝網邊緣滴下來的水珠、油燈火焰的搖曳與它照在桌面上的光、閃電照進來的光暈。
## 偽裝網隨風擺動在 shaders/title_cover.gdshader。座標一律是封面的 1774 × 887。
## 還沒搬：照封面亮度算的閃電受光圖（這裡是整張圖提亮加幾塊光暈）。

const COVER := Vector2(1774, 887)
## 村莊裡著火的地方
const FIRES: Array[Vector2] = [Vector2(1050, 394), Vector2(1091, 391), Vector2(1170, 391), Vector2(1209, 384), Vector2(1241, 390), Vector2(1401, 380), Vector2(1428, 378)]
## 砲擊閃光：24 秒一輪裡的第幾秒、位置
const BLASTS := [[4.28, Vector2(1115, 389)], [7.92, Vector2(1430, 378)], [8.22, Vector2(1406, 379)], [19.6, Vector2(1238, 384)]]
## 煙柱的起點
const SMOKES: Array[Vector2] = [Vector2(1210, 385), Vector2(1427, 375), Vector2(1092, 387)]
## 偽裝網的下緣（粗略的七個點）：算偽裝網擺動的範圍用，和 shaders/title_cover.gdshader 的 edge 同一組
const NET_EDGE: Array[Vector2] = [Vector2(633, 166), Vector2(827, 75), Vector2(994, 59), Vector2(1215, 68), Vector2(1400, 92), Vector2(1550, 57), Vector2(1774, 65)]
const RAIN := [[990, 0.78, 0.21], [450, 1.32, 0.31], [110, 1.94, 0.39]]      # 三層雨：數量、線寬、濃度（遠的細而淡、近的粗而快）

var _t := 0.0                    # 24 秒一輪（和雷雨聲檔一樣長）
var _show := 1.0
var _k := 1.0
var _cover: Texture2D
var _glow_tex: GradientTexture2D
var _outline := PackedVector2Array()      # 掩體外面的範圍（assets/title/scene.json 的 mask，對著放大圖手描的：貼著偽裝網下緣、沙包頂緣與油燈的輪廓）
var _drips: Array = []           # 水珠從哪裡滴：[x, 網尖的 y, 掉多長]（scene.json 的 drips）
var _time := 0.0                 # 沒有取 24 秒餘數的時間（算偽裝網擺到哪裡，要和著色器一致）
var _motes: Array = []           # 雨滴與漣漪用的亂數 [a, b, c, e]
var _bg := Node2D.new()          # 封面
var _back := Node2D.new()        # 閃電的光暈（加亮）
var _mask := Polygon2D.new()     # 開口：底下的東西只畫在這個形狀裡
var _outside := Node2D.new()     # 外面：火光、砲擊、煙、雨、漣漪
var _inside := Node2D.new()      # 掩體裡：滴水、油燈（加亮）
var _cover_mat := ShaderMaterial.new()

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover = load("res://assets/title/abendrot.webp")
	for i in 1550:
		_motes.append([randf(), randf(), randf(), randf()])
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.22, 0.56, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.68), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)])
	_glow_tex = GradientTexture2D.new()
	_glow_tex.gradient = g
	_glow_tex.fill = GradientTexture2D.FILL_RADIAL
	_glow_tex.fill_from = Vector2(0.5, 0.5)
	_glow_tex.fill_to = Vector2(1.0, 0.5)
	_glow_tex.width = 96
	_glow_tex.height = 96
	_cover_mat.shader = load("res://shaders/title_cover.gdshader")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/title/scene.json"))
	for p: Array in data.mask:
		_outline.append(Vector2(float(p[0]), float(p[1])))
	_drips = data.drips
	_cover_mat.set_shader_parameter("edge", PackedVector2Array(NET_EDGE))
	_bg.material = _cover_mat
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_back.material = add
	_inside.material = add
	_mask.polygon = _outline
	_mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_mask.add_child(_outside)
	for n: Node2D in [_bg, _back, _mask, _inside]:
		add_child(n)
	_bg.draw.connect(func(): _bg.draw_texture_rect(_cover, Rect2(Vector2.ZERO, COVER), false))
	_back.draw.connect(_draw_back)
	_outside.draw.connect(_draw_outside)
	_inside.draw.connect(_draw_inside)

## 每幀呼叫：time＝標題畫面開了多久，show＝開場淡入的程度（0～1），area＝畫面大小
func advance(time: float, show: float, area: Vector2) -> void:
	_t = fmod(time, 24.0)
	_time = time
	_show = show
	size = area
	_k = maxf(area.x / COVER.x, area.y / COVER.y)      # 封面鋪滿畫面（照舊版對齊在圖的 75%、48% 處）
	var origin := Vector2((area.x - COVER.x * _k) * 0.75, (area.y - COVER.y * _k) * 0.48)
	for n: Node2D in [_bg, _back, _mask, _inside]:
		n.position = origin
		n.scale = Vector2(_k, _k)
		n.queue_redraw()
	_outside.queue_redraw()
	var f := flash()
	_cover_mat.set_shader_parameter("t", time)
	_cover_mat.set_shader_parameter("gain", Vector3(show + f * 0.5, show + f * 0.55, show + f * 0.6))
	for n: CanvasItem in [_back, _mask, _inside]:
		n.modulate.a = show

static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

## 在 at 秒亮起來、照 decay 的速度退掉（閃電、砲擊）
func _burst(at: float, decay: float) -> float:
	return 0.0 if _t < at else exp((at - _t) / decay) * _ease((_t - at) * 35.0)

## 閃電的亮度（24 秒一輪裡兩次：1.74 秒連閃兩下、14.68 秒一下）
func flash() -> float:
	return _burst(1.74, 0.26) + 0.38 * _burst(1.95, 0.27) + 0.86 * _burst(14.68, 0.38)

## 偽裝網這一點現在擺到哪裡（和 shaders/title_cover.gdshader 同一條算式，水珠才會跟著網尖走）
func _sway(p: Vector2) -> Vector2:
	var low := NET_EDGE[6].y
	if p.x <= NET_EDGE[0].x:
		low = NET_EDGE[0].y + (NET_EDGE[0].x - p.x) * 0.6
	else:
		for i in 6:
			if p.x <= NET_EDGE[i + 1].x:
				low = lerpf(NET_EDGE[i].y, NET_EDGE[i + 1].y, (p.x - NET_EDGE[i].x) / (NET_EDGE[i + 1].x - NET_EDGE[i].x))
				break
	low += 70.0
	var net := smoothstep(540.0, 640.0, p.x) * (1.0 - smoothstep(low - 26.0, low, p.y)) * pow(clampf(p.y / maxf(low, 1.0), 0.0, 1.0), 1.5)
	var gust := 0.6 + 0.4 * sin(_time * 0.85)
	return net * gust * Vector2(sin(_time * 1.15 + p.x * 0.011) * 4.6 + sin(_time * 2.4 + p.x * 0.043 + p.y * 0.02) * 1.4, cos(_time * 0.95 + p.x * 0.017) * 2.2)

## 水珠串的網尖現在的位置
func _tip(d: Array) -> Vector2:
	var p := Vector2(float(d[0]), float(d[1]))
	return p + _sway(p)

## 一團柔和的光（或煙）：中心 p、半寬 w、半高 h
func _glow(on: CanvasItem, p: Vector2, w: float, h: float, color: Color, a: float) -> void:
	if a < 0.002 or w <= 0.0 or h <= 0.0:
		return
	on.draw_texture_rect(_glow_tex, Rect2(p.x - w, p.y - h, w * 2.0, h * 2.0), false, Color(color, clampf(a, 0.0, 1.0)))

func _draw_back() -> void:
	var f := flash()
	if f < 0.002:
		return
	_glow(_back, Vector2(1260, 145), 810, 480, Color8(164, 203, 255), f * 0.48)      # 天空
	_glow(_back, Vector2(1400, 241), 340, 104, Color8(252, 246, 218), f * 0.52)      # 雲後面
	for d: Array in _drips:                                                          # 濕的網尖反光
		_glow(_back, _tip(d), 6, 10, Color8(177, 213, 255), f * 0.82)
	_glow(_back, Vector2(1182, 700), 540, 240, Color8(138, 180, 240), f * 0.16)      # 照進掩體的桌面

func _draw_outside() -> void:
	var t := _t
	var f := flash()
	# 村莊的火光：閃爍的橘色光團、中間一點亮的火舌、下面水面的倒影
	for i in FIRES.size():
		var p := FIRES[i]
		var a := 0.55 + 0.2 * sin(t * 7.0 + i) + 0.18 * cos(13.0 * t + i * 7.0) + 0.1 * sin(28.0 * t + i)
		_glow(_outside, p, 39, 34, Color8(255, 89, 15), a * 0.46)
		_glow(_outside, p - Vector2(0, 3), 7, 10.0 * a, Color8(255, 162, 41), a * 0.92)
		_glow(_outside, p + Vector2(0, 78), 7, 15, Color8(240, 118, 38), a * 0.16)
	# 砲擊的閃光
	for b: Array in BLASTS:
		var a := _burst(float(b[0]), 0.39)
		var p: Vector2 = b[1]
		_glow(_outside, p, 120, 77, Color8(247, 100, 28), a * 0.83)
		_glow(_outside, p - Vector2(0, 4), 26, 20, Color8(255, 217, 141), a * 1.6)
		_glow(_outside, p + Vector2(0, 70), 13, 29, Color8(255, 147, 58), a * 0.48)
	# 煙柱：一團團往右上飄、越飄越大
	for p in SMOKES:
		for i in 21:
			var u := fmod(t * 0.082 + i / 21.0 + p.x * 0.13, 1.0)
			var r := 12.0 + u * 71.0
			_glow(_outside, Vector2(p.x + u * 73.0 + sin(u * 9.0 + i) * u * 23.0, p.y - 179.0 * u), r, r * 0.89, Color8(20, 26, 32), 0.13 * sin(PI * u))
	# 雨：三層，風大的時候斜得多
	var wind := 0.033 + 0.027 * sin(t * 0.85)
	var thin := 1.0 / maxf(_k, 0.01)                  # 螢幕上至少一個像素粗
	var first := 0
	for layer in 3:
		var lines := PackedVector2Array()
		for i in int(RAIN[layer][0]):
			var m: Array = _motes[first + i]
			var h := fmod(float(m[1]) + t * (0.78 + 0.48 * float(m[2]) + layer * 0.58), 1.0)
			var y := 660.0 * h
			var x := 630.0 + float(m[0]) * 1230.0 - h * wind * 660.0 + 7.0 * sin(t * 0.9 + float(m[3]) * 7.0)
			var length := (5.0 + layer * 10.0) * (0.52 + float(m[3]))
			lines.append(Vector2(x, y))
			lines.append(Vector2(x - length * wind, y + length))
		first += int(RAIN[layer][0])
		_outside.draw_multiline(lines, Color(0.84, 0.9, 0.93, float(RAIN[layer][2]) + f * 0.14), maxf(float(RAIN[layer][1]), thin))
	# 雨打在地上的漣漪
	for i in 85:
		var m: Array = _motes[i]
		var u := fmod(t * 3.0 + float(m[2]), 1.0)
		var c := Vector2(760.0 + float(m[0]) * 655.0, 438.0 + float(m[1]) * 106.0)
		var ring := PackedVector2Array()
		for s in 13:
			var ang := TAU * s / 12.0
			ring.append(c + Vector2(cos(ang) * (1.0 + u * 8.0), sin(ang) * (0.4 + u * 1.4)))
		_outside.draw_polyline(ring, Color(0.84, 0.9, 0.93, (1.0 - u) * 0.37), thin)

func _draw_inside() -> void:
	var t := _t
	var f := flash()
	# 偽裝網尖端的水珠（主人 2026-12-23：圖上畫的水珠卡在半空不會動）：畫上去的那些已經從封面抹掉（tools/title/title_art.py），
	# 改成真的會動的——先在網尖慢慢變大，脫離後越掉越快、拉長、淡掉。長的那幾串同時有兩顆。位置跟著網尖擺動。
	for i in _drips.size():
		var d: Array = _drips[i]
		var tip := _tip(d)
		var reach := float(d[2]) * 1.7 + 70.0
		var beads := 2 if float(d[2]) > 80.0 else 1
		for j in beads:
			var u := fmod(t * (11 + (i * 5 + j * 3) % 7) / 24.0 + i * 0.347 + j * 0.5, 1.0)      # 24 秒整數圈，時間繞回來不會跳
			var grow := _ease(u / 0.42)
			var fall := maxf(0.0, u - 0.42) / 0.58
			var y := tip.y + 3.0 + fall * fall * reach
			var a := (0.82 + f * 0.4) * grow * (1.0 - _ease((fall - 0.72) / 0.28))
			_glow(_inside, Vector2(tip.x - 2.0 * fall, y), 2.2 + 1.4 * grow, 3.0 + 3.5 * grow + fall * 16.0, Color8(196, 222, 242), a)
			_glow(_inside, Vector2(tip.x - 2.0 * fall, y + 1.0 + fall * 6.0), 1.2, 1.6, Color8(240, 248, 255), a * 0.9)      # 水珠裡的一點亮光
	# 油燈：火焰搖曳、照亮周圍與桌面
	var flicker := 0.55 + 0.23 * sin(t * 6.0) + 0.12 * sin(t * 17.5) + 0.09 * sin(t * 25.0) + 0.11 * cos(t * 3.0)
	_glow(_inside, Vector2(1563, 580), 184, 190, Color8(255, 122, 32), 0.14 + 0.24 * flicker)
	_glow(_inside, Vector2(1562.0 + sin(8.0 * t) * 2.0, 583.0 - 5.0 * flicker), 12, 20.0 + 13.0 * flicker, Color8(255, 196, 98), flicker)
	_glow(_inside, Vector2(1480, 798), 258, 59, Color8(255, 126, 41), 0.2 * flicker)
	_glow(_inside, Vector2(1548, 781), 34, 8, Color8(255, 172, 63), 0.45 * flicker)
