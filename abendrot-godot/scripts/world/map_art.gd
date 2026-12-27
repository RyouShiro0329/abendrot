class_name MapArt
extends RefCounted
## 小地圖底圖：小地圖、戰術地圖、出擊頁的地點地圖共用。照舊版畫上樹籬與大型物件（tools/bake_minimap.gd 預先做好 minimap.png）；
## 沒有預先做好的地圖就只用地表顏色。北邊朝上、東邊在右（世界的 -x）。

static func texture(map_key: String, t: TerrainData) -> ImageTexture:
	var path := "res://assets/maps/%s/minimap.png" % map_key
	if not ResourceLoader.exists(path):
		return ground(t)
	var img := (load(path) as Texture2D).get_image()
	img.convert(Image.FORMAT_RGB8)
	img.flip_x()                                   # minimap.png 照世界座標畫（左邊是 -x），地圖上東邊要在右
	return ImageTexture.create_from_image(img)

## 只有地表顏色（戰術地圖用；舊版的戰術地圖也沒有畫樹籬）
static func ground(t: TerrainData) -> ImageTexture:
	var img: Image = t.ground.duplicate()
	img.convert(Image.FORMAT_RGB8)                 # 地表底圖的透明度是地表種類，畫小地圖時不要
	img.flip_y()                                   # 底圖第一列是南邊；小地圖北邊朝上
	img.flip_x()                                   # 底圖第一欄是 -x，也就是東邊
	return ImageTexture.create_from_image(img)

static var _tracks := {}                          # 地圖代號 → 鐵路折線（正線、支線、側線）

## 在地圖上標出鐵路：黑底白段的鐵路圖例（主人 2026-12-27：看不出地圖上有鐵軌）。at 把世界的 x、z 換成畫面位置，w 是線寬（像素）
static func railway(on: CanvasItem, map_key: String, at: Callable, w: float) -> void:
	if not _tracks.has(map_key):
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/maps/%s/map.json" % map_key))
		var geo: Dictionary = info.get("geo", {})
		_tracks[map_key] = [geo.get("rail", []), geo.get("spur", [])] + geo.get("sidings", [])
	for line: Array in _tracks[map_key]:
		var pts := PackedVector2Array()
		for p: Array in line:
			var q: Vector2 = at.call(float(p[0]), float(p[1]))
			if pts.is_empty() or pts[-1].distance_to(q) >= w * 1.5 or p == line[-1]:      # 縮得很小時不必每一點都畫
				pts.append(q)
		if pts.size() < 2:
			continue
		on.draw_polyline(pts, Color(0.1, 0.085, 0.07), w)
		var dashes := PackedVector2Array()
		var run := 0.0
		var step := w * 2.6
		for i in pts.size() - 1:
			var a := pts[i]
			var d := pts[i + 1] - a
			var l := d.length()
			var s := 0.0
			while s < l:
				var e := minf(l, s + step - fmod(run + s, step) + 0.001)      # 這一段（白或黑）到哪裡結束
				if int((run + s) / step) % 2 == 0:
					dashes.append_array([a + d * (s / l), a + d * (e / l)])
				s = e
			run += l
		if not dashes.is_empty():
			on.draw_multiline(dashes, Color(0.93, 0.9, 0.82), w * 0.5)
