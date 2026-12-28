extends "res://tests/battle_case.gd"
# 開火特效在預設畫面設定（細像素、網點關）下真的看得到嗎：把戰場畫出來，和沒開火的畫面比，數有變化的像素。要有畫面（xvfb-run），不能用 --headless。
# 為什麼要數像素：2026-12-26 主人反映特效和舊版差很多，原因是半透明的煙在網點關的時候一顆都畫不出來，程式照跑、紀錄照印，只有看畫面才知道。
# 用法：xvfb-run -a godot --path abendrot-godot --rendering-driver opengl3 --resolution 1600x720 --fixed-fps 60 -s tests/fx-look.gd -- --norotate --battle --nocine --nofoes --calm --grace=99 --seed=3 --at=-400,400 --orbit=0

const BRIGHT := 0.1               # 一個像素的顏色差多少算「有變化」

var _base: Image

func cases() -> void:
	bt._ended = true
	bt.hud.visible = false
	Game.settings.shk = false
	bt.view.set_dither(0.0)
	RenderingServer.render_loop_enabled = false      # 只在要拍的那幾幀才畫，省時間
	await wait(100)
	var me: Unit = bt.player
	var fx: Fx = bt.fx
	var dir := Vector3(1, 0, 0.35).normalized()
	var at := me.pos + Vector3(-9, 2.6, 9)
	_base = await _shot()

	# 砲口：先有火光，再有煙；0.6 秒後煙還在
	var sizes: Array[int] = []
	for t in [Gunfire.MG, Gunfire.AUTO, Gunfire.LIGHT, Gunfire.MEDIUM, Gunfire.HEAVY]:
		Gunfire.fire(fx, at, dir, t)
		await wait(1)
		sizes.append(_fire(await _shot()))
		await wait(200)
	say(sizes[0] > 0 and sizes[1] > sizes[0] and sizes[2] > sizes[1] * 2 and sizes[3] > sizes[2] and sizes[4] > sizes[3] and sizes[3] > 60,
		"砲口火光看得到，口徑越大越大", "機槍、機砲、輕砲、中口徑、大口徑＝%s 個像素" % str(sizes))
	Gunfire.fire(fx, at, dir, Gunfire.MEDIUM)
	await wait(35)
	var smoke := _changed(await _shot())
	say(smoke > 150, "開火 0.6 秒後硝煙還沒散", "%d 個像素" % smoke)
	await wait(200)

	# 砲口閃光照在地上：從亮到暗要一點一點變，不能是一圈一圈的硬邊。關掉像素後製（它自己會分色階）再量
	bt.view.set_raw(true)
	await wait(1)
	var dark := await _shot()
	fx.light(at, 5.5)
	await wait(1)
	var lit := await _shot()
	bt.view.set_raw(false)
	bt.view.set_outline(true)           # 關後製時描邊會一起關掉
	var steps := {}
	var y := _on_screen(Vector3(at.x, Gfx.height(at.x, at.z), at.z)).y
	for x in lit.get_width():
		var was := dark.get_pixel(x, y).g
		var gain := lit.get_pixel(x, y).g - was
		if gain > 0.01 and lit.get_pixel(x, y).g < 0.97:
			var f := roundi(gain / (was * 0.95 + 0.048) * 50.0)      # 還原成「光有多強」，和地面本來的顏色無關
			steps[f] = int(steps.get(f, 0)) + 1
	var levels := steps.values().filter(func(n: int) -> bool: return n >= 3).size()
	say(levels >= 10, "砲口的光是平滑變暗", "同一列分得出 %d 種亮度" % levels)
	await wait(30)

	# 飛過的路上要留下煙：砲彈（含敵人打過來的，用同一份）、曲射砲彈、火箭
	for kind in ["中口徑砲彈", "大口徑砲彈", "曲射砲彈", "火箭"]:
		var from := me.pos + Vector3(-14, 3, 12)
		var to := me.pos + Vector3(14, 3, 12)
		var step := (to - from) / 20.0
		for i in 20:
			var p := from + step * (i + 1)
			match kind:
				"中口徑砲彈": Gunfire.trace(fx, p, step.normalized(), step.length(), 1.0 / 60.0, Gunfire.MEDIUM)
				"大口徑砲彈": Gunfire.trace(fx, p, step.normalized(), step.length(), 1.0 / 60.0, Gunfire.HEAVY)
				"曲射砲彈": Gunfire.shell_trail(fx, p, step * 60.0, step.length())
				"火箭": Gunfire.rocket_trail(fx, p, step.normalized(), step.length(), 1.0 / 60.0)
			await wait(1)
		await wait(14)
		var img := await _shot()
		var hit := 0
		for i in 24:                   # 沿路取 24 點，每點看附近幾個像素有沒有煙
			hit += 1 if _near(img, _on_screen(from.lerp(to, (i + 0.5) / 24.0))) else 0
		say(hit >= 17, kind + "後面拖著一道煙", "24 段有 %d 段看得到" % hit)
		await wait(260)

	# 煙幕：兩側都要有一大片看得到的煙牆，正前方留一道縫看得到敵人，座機自己不能被蓋住
	# （2026-12-28 查出以前只有一顆煙從機身正中央冒出來，被機體擋住，等於看不到）
	await wait(60)
	_base = await _shot()
	fx.screen.launch(me, 8.0)
	await wait(240)
	var wall := await _shot()
	var c := _on_screen(me.hull().center())
	var ahead := _on_screen(me.pos + Vector3(sin(me.aim_yaw), 0.15, cos(me.aim_yaw)) * 14.0)
	var part := {"左": 0, "右": 0, "正前方": 0, "座機": 0}
	for row in wall.get_height():
		for x in wall.get_width():
			if not _diff(wall, x, row):
				continue
			if absi(x - c.x) <= 26 and absi(row - c.y) <= 30:
				part["座機"] += 1
			elif absi(x - ahead.x) <= 14 and absi(row - ahead.y) <= 14:
				part["正前方"] += 1
			elif x < c.x:
				part["左"] += 1
			else:
				part["右"] += 1
	say(part["左"] > 2500 and part["右"] > 2500, "煙幕在座機兩側各有一道煙牆", "左 %d、右 %d 個像素" % [part["左"], part["右"]])
	say(part["正前方"] < 90 and part["座機"] < 700, "煙幕不擋正前方、不蓋住座機", "正前方 29×29 裡 %d 個、座機 53×61 裡 %d 個" % [part["正前方"], part["座機"]])

func _shot() -> Image:
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	img.resize(800, 360, Image.INTERPOLATE_NEAREST)
	return img

## 世界座標在 _shot() 的圖上是哪個像素（鏡頭畫在低解析度的子畫面上，要換算）
func _on_screen(p: Vector3) -> Vector2i:
	var cam: Camera3D = bt.view.camera
	var size := Vector2(cam.get_viewport().get_visible_rect().size)
	return Vector2i(cam.unproject_position(p) / size * Vector2(_base.get_size()))

func _diff(img: Image, x: int, y: int) -> bool:
	var a := img.get_pixel(x, y)
	var b := _base.get_pixel(x, y)
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > BRIGHT * 3.0

func _changed(img: Image) -> int:
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			n += 1 if _diff(img, x, y) else 0
	return n

## 火光：很紅又明顯不藍的像素（照在草地上的光偏黃綠，不算）
func _fire(img: Image) -> int:
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			n += 1 if c.r > 0.85 and c.r - c.b > 0.25 and c.r - c.g > 0.12 and _diff(img, x, y) else 0
	return n

func _near(img: Image, p: Vector2i) -> bool:
	for dy in range(-7, 8):
		for dx in range(-3, 4):
			var x := p.x + dx
			var y := p.y + dy
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and _diff(img, x, y):
				return true
	return false
