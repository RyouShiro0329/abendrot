# 做小地圖底圖 assets/maps/<圖>/minimap.png（小地圖、戰術地圖、出擊頁的地點地圖共用），照舊版 game.js 的 buildMbg：
# 地表顏色每格取樣一點，再畫上樹籬（深綠線，寬 1.5 格）與大型物件（半徑 1.5 公尺以上，3 格見方的深色方塊）。
# 舊版的底圖是 192 格見方蓋住 (2×half＋10) 公尺，這裡用同樣的公尺／格，只裁出地圖本身那塊；先放大 4 倍畫再縮回去，線條邊緣和舊版的反鋸齒一樣柔。
# 用法：godot --headless --path abendrot-godot -s tools/bake_minimap.gd -- l1n      （地圖或場景物件有更新時重跑；產生出來的，不手改）
extends SceneTree

const SS := 4

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var key := args[0] if args.size() > 0 else "l1n"
	var dir := "res://assets/maps/%s/" % key
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "map.json"))
	var t: TerrainData = load(dir + "terrain.res")
	var mw := 2.0 * float(info.get("half", 180)) + 10.0
	var mpp := mw / 192.0                                        # 舊版一格幾公尺
	var w := roundi(t.ground_size.x / mpp)
	var h := roundi(t.ground_size.y / mpp)
	# 地表：每格取中心點的顏色（舊版 mapCol 也是逐格取樣）
	var g: Image = t.ground.duplicate()
	g.convert(Image.FORMAT_RGB8)
	var img := Image.create(w * SS, h * SS, false, Image.FORMAT_RGB8)
	for j in h:
		for i in w:
			var gx := clampi(int((i + 0.5) / w * g.get_width()), 0, g.get_width() - 1)
			var gy := clampi(int((1.0 - (j + 0.5) / h) * g.get_height()), 0, g.get_height() - 1)   # 底圖第一列是南邊
			img.fill_rect(Rect2i(i * SS, j * SS, SS, SS), g.get_pixel(gx, gy))
	var px := func(x: float, z: float) -> Vector2:
		return Vector2((x - t.ground_origin.x) / mpp, (t.ground_origin.y + t.ground_size.y - z) / mpp) * SS
	var hedge := Color8(0x2f, 0x3a, 0x22)
	var block := Color8(0x3a, 0x34, 0x2c)
	var segs := 0
	var blocks := 0
	for f in DirAccess.get_files_at(dir):
		f = f.trim_suffix(".remap")
		if not (f.begins_with("props_") and f.ends_with(".scn")):
			continue
		var part: Node3D = load(dir + f).instantiate()
		for p: Node in part.get_children():
			var pi: Dictionary = p.get_meta("prop")
			if pi.has("seg"):
				var s: Array = pi.seg
				_line(img, px.call(float(s[0]), float(s[1])), px.call(float(s[2]), float(s[3])), 1.5 * SS, hedge)
				segs += 1
			elif float(pi.get("r", 1)) > 1.5 and pi.get("kind") != "flat" and pi.get("kind") != "truck":
				var c: Vector2 = px.call(float(pi.x), float(pi.z))
				img.fill_rect(Rect2i(roundi(c.x - 1.5 * SS), roundi(c.y - 1.5 * SS), 3 * SS, 3 * SS), block)
				blocks += 1
		part.free()
	img.resize(w, h, Image.INTERPOLATE_BILINEAR)
	img.save_png(dir + "minimap.png")
	print("小地圖底圖 %s：%d×%d 格（每格 %.2f 公尺），樹籬 %d 段、大型物件 %d 個" % [key, w, h, mpp, segs, blocks])
	quit()

## 畫一條有寬度的線（逐點填圓）
func _line(img: Image, a: Vector2, b: Vector2, width: float, c: Color) -> void:
	var n := int(ceil(a.distance_to(b))) + 1
	var r := width / 2.0
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		for y in range(int(p.y - r), int(p.y + r) + 1):
			for x in range(int(p.x - r), int(p.x + r) + 1):
				if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and Vector2(x + 0.5, y + 0.5).distance_to(p) <= r:
					img.set_pixel(x, y, c)
