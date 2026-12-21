extends Node
## 遊戲的最外層：在「基地選單」和「戰場」之間切換。
## 選單用 Godot 的版面節點（要把觸控當成滑鼠點擊）；戰場自己處理多點觸控（不能當成滑鼠），所以切換時一併切換這個設定。

const BATTLE := preload("res://scenes/battle.tscn")

var _current: Node

func _ready() -> void:
	Game.load_settings()
	add_child(Sound.new())
	if DevArgs.has("mod"):                          # 開發用：--mod=armR:c88,back:how 指定配備
		for kv in DevArgs.text("mod").split(",", false):
			var p := kv.split(":")
			Game.loadout.mod[p[0]] = p[1]
		Game.loadout.fix()
	if DevArgs.has("import"):                       # 開發用：?import 直接匯入舊版進度並把結果印到主控台
		print("［匯入］", OldSave.import_all(), " → 經驗 ", Progress.xp, " 天賦 ", Progress.talents, " 配備 ", Game.loadout.mod, " 設定 ", Game.settings)
	if DevArgs.has("menu"):                         # 開發用：--menu=頁名 --shot=檔名 拍選單畫面
		if DevArgs.text("menu") == "debrief":
			Game.result = {won = false, reason = "作戰目標沒有全部完成就撤離", kills = 7, time = 754.0, objectives = [{n = "灘頭砲廓", done = true}, {n = "海岸砲台", done = false}]}
		_menu(DevArgs.text("menu"))
	elif DevArgs.has("shot") or DevArgs.has("battle"):
		_battle(int(DevArgs.number("dz", 0)))      # 開發用：直接進戰場
	else:
		_menu("home")

var _frames := 0

func _process(_dt: float) -> void:
	_frames += 1
	if DevArgs.has("flowshot") and _frames == int(DevArgs.number("frames", 200)):   # 開發用：拍整個流程跑到這一幀的畫面
		get_tree().root.get_texture().get_image().save_png(DevArgs.text("flowshot"))
		get_tree().quit()
	if DevArgs.has("menu") and DevArgs.has("shot") and _frames == 20:
		get_tree().root.get_texture().get_image().save_png(DevArgs.text("shot"))
		get_tree().quit()

func _swap(n: Node) -> void:
	if _current:
		_current.queue_free()
	_current = n
	add_child(n)

func _menu(page: String) -> void:
	Input.emulate_mouse_from_touch = true
	Sound.i.listener = Vector3.INF
	if page == "debrief" and Game.result.get("won", false):
		Sound.i.victory()
	else:
		Sound.i.music("base")
	if DevArgs.has("log"):
		print("［流程］選單 ", page, " ", Game.result)
	var m := Menu.new()
	m.page = page
	m.sortie.connect(_battle)
	_swap(m)

func _battle(drop_zone: int) -> void:
	Input.emulate_mouse_from_touch = false
	Sound.i.music("combat")
	Game.drop_zone = drop_zone
	var b := BATTLE.instantiate()
	b.finished.connect(func(): _menu.call_deferred("debrief"))
	_swap(b)
