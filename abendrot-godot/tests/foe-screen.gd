extends "res://tests/battle_case.gd"
## 右上角的敵人命中螢幕不能被改掉（主人 2026-12-26：換介面風格時「敵人命中的那個螢幕不會被改掉吧」）。
## 用法（要開畫面）：xvfb-run -a -s "-screen 0 1600x720x24" godot --path . --fixed-fps 30 --rendering-driver opengl3 --resolution 1600x720 -s tests/foe-screen.gd -- --norotate --battle --nocine --nofoes --seed=3 --grace=99 --out=資料夾 [--update]
## 擺一台固定的敵人，拍三種狀態：只鎖定、剛打中、部位受損，切出那塊螢幕和 tests/golden/foe_*.png 比，不同的像素超過 0.2% 就算失敗。
## 只比那塊螢幕本身（框、模型、格線、機名、距離、命中文字、下面的部位名稱與百分比），把後面的戰場蓋成單色，才不會被地形影響。
## 基準圖是換介面之前的版本（第 151 版）拍的；除非主人要求改這塊螢幕，不要用 --update 換掉。

const LIMIT := 0.002
var _back := ColorRect.new()

func cases() -> void:
	var hud: Hud = bt.hud
	_back.color = Color8(96, 92, 78)          # 單色底：蓋住戰場，介面照常畫在上面
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.get_parent().add_child(_back)
	hud.get_parent().move_child(_back, hud.get_index())
	var p: Vector3 = bt.player.pos
	var u: Unit = bt.spawn("grabwaechter", p.x + 20.0, p.z + 60.0, 2.6)
	bt.combat.units.append(u)
	await wait(5)
	u.set_process(false)
	hud.pilot.targeting.foe = u
	await wait(20)
	await _look("lock", hud)
	bt.combat.last_hit = {"unit": u, "at": bt.combat.clock, "text": "擊穿 -88　引擎起火", "style": "y"}
	await wait(6)
	await _look("hit", hud)
	bt.combat.last_hit = {}
	for name: String in u.parts:
		if name.contains("trk") or name.contains("gun"):
			u.parts[name].hp = u.parts[name].max_hp * 0.25
	await wait(20)
	await _look("hurt", hud)

func _look(name: String, hud: Hud) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var r: Rect2 = hud._foe_rect
	r.size.y += hud.P(22.0)                   # 連下面那條部位名稱
	r = r.grow(hud.P(1.0)).intersection(Rect2(Vector2.ZERO, img.get_size()))
	var cut := img.get_region(Rect2i(r))
	cut.convert(Image.FORMAT_RGB8)
	cut.save_png("%s/foe_%s.png" % [DevArgs.text("out"), name])
	var file := ProjectSettings.globalize_path("res://tests/golden/foe_%s.png" % name)
	if DevArgs.has("update"):
		cut.save_png(file)
		say(true, name, "已更新基準圖")
		return
	var base := Image.load_from_file(file)
	if base == null or base.get_size() != cut.get_size():
		say(false, name, "沒有基準圖或大小不同 %s" % [cut.get_size()])
		return
	base.convert(Image.FORMAT_RGB8)
	var a := base.get_data()
	var b := cut.get_data()
	var bad := 0
	for i in range(0, a.size(), 3):
		if maxi(absi(a[i] - b[i]), maxi(absi(a[i + 1] - b[i + 1]), absi(a[i + 2] - b[i + 2]))) > 24:
			bad += 1
	var share := bad * 3.0 / a.size()
	say(share <= LIMIT, "敵人命中螢幕（%s）和換介面之前一樣" % {"lock": "鎖定中", "hit": "剛打中", "hurt": "部位受損"}[name], "不同的像素 %.4f%%" % (share * 100.0))
