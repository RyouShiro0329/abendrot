extends Node
## 遊戲的最外層：在「基地選單」和「戰場」之間切換。
## 所有畫面都放在一個「舞台」裡。手機直拿時把舞台轉 90 度，遊戲一律以橫向呈現（主人定的規則：介面以橫拿為主，直拿時整頁轉 90 度）；
## 觸控位置由舞台的容器自動換算。
## 選單用 Godot 的版面節點（要把觸控當成滑鼠點擊）；戰場自己處理多點觸控（不能當成滑鼠），所以切換時一併切換這個設定。

const BATTLE := preload("res://scenes/battle.tscn")

var _current: Node
var _holder := SubViewportContainer.new()
var _stage := SubViewport.new()
var _muster := Muster.new()      # 在選單後面先把進戰場要現算的準備好
var _curtain: ColorRect          # 出擊時拉上的黑幕

func _ready() -> void:
	Game.load_settings()
	add_child(Sound.new())
	_holder.stretch = true
	_holder.process_mode = Node.PROCESS_MODE_ALWAYS      # 戰場暫停（開設定）時，舞台還是要把手指轉送進去，不然設定面板完全按不動
	add_child(_holder)
	_stage.handle_input_locally = false
	_stage.audio_listener_enable_2d = false
	_holder.add_child(_stage)
	get_tree().root.size_changed.connect(_fit)
	_fit()
	if not DevArgs.has("nopreheat"):                # 開發用：--nopreheat 不預熱（比對卡頓用）
		add_child(Preheat.new())                    # 在開始畫面後面先把每種著色器畫一次（見 render/preheat.gd）
	if not (DevArgs.has("shot") or DevArgs.has("battle")):
		add_child(_muster)
	if DevArgs.has("ownall"):                       # 開發用：當成上尉、細部改裝與套件全部買了（只在這次執行，不存檔）、--carry=repair|L|R 帶任務物資
		Supply.load_all()
		Supply.frozen = true
		Progress.load_all()
		Progress.xp = 3000
		for sl: Dictionary in Fittings.data().slots:
			for o: Dictionary in sl.o:
				Supply.own["%s:%s" % [sl.k, o.id]] = 1
		for kt: Dictionary in Fittings.data().kits:
			Supply.kits[kt.id] = 1
		Supply.stock.repair = 1
		Supply.stock.ammo = 1
		Supply.stock.selected = DevArgs.text("carry")
	if DevArgs.has("editlayout"):                   # 開發用：直接進按鍵配置編輯
		Game.load_settings()
		Game.edit_layout = true
		Game.settings.customs[0] = {"armL": {"x": 0.08, "y": 0.2, "k": 1.2}, "evac": {"x": 0.3, "y": 0.5, "k": 1.0, "hide": true}}
	if DevArgs.has("layout"):                       # 開發用：--layout=0～3 指定按鍵配置（不存檔）
		Game.load_settings()
		Game.settings.layout = int(DevArgs.number("layout"))
	if DevArgs.has("mod"):                          # 開發用：--mod=armR:c88,back:how 指定配備
		for kv in DevArgs.text("mod").split(",", false):
			var p := kv.split(":")
			Game.loadout.mod[p[0]] = p[1]
		Game.loadout.fix()
	if DevArgs.has("import"):                       # 開發用：?import 直接匯入舊版進度並把結果印到主控台
		print("［匯入］", OldSave.import_all(), " → 經驗 ", Progress.xp, " 天賦 ", Progress.talents, " 配備 ", Game.loadout.mod, " 設定 ", Game.settings)
	if DevArgs.has("menu"):                         # 開發用：--menu=頁名 --shot=檔名 拍選單畫面
		if DevArgs.text("menu") == "debrief":
			Game.result = DebriefPage.sample()
		_menu(DevArgs.text("menu"))
	elif DevArgs.has("shot") or DevArgs.has("battle"):
		_battle(int(DevArgs.number("dz", 0)))      # 開發用：直接進戰場
	else:
		Settlement.settle()                         # 上一場打到一半被關掉：先補結算
		_menu("title")

var _frames := 0

## 舞台填滿視窗；視窗是直的就轉 90 度
func _fit() -> void:
	var win := Vector2(get_tree().root.size)
	if win.y > win.x and not DevArgs.has("norotate"):
		_holder.size = Vector2(win.y, win.x)
		_holder.rotation = PI / 2.0
		_holder.position = Vector2(win.x, 0)
	else:
		_holder.size = win
		_holder.rotation = 0.0
		_holder.position = Vector2.ZERO

func _process(_dt: float) -> void:
	_frames += 1
	if DevArgs.has("flowshot") and _frames == int(DevArgs.number("frames", 200)):   # 開發用：拍整個流程跑到這一幀的畫面
		get_tree().root.get_texture().get_image().save_png(DevArgs.text("flowshot"))
		get_tree().quit()
	if DevArgs.has("menu") and DevArgs.has("shot") and _frames == int(DevArgs.number("frames", 20.0)):      # 預設第 20 幀拍；--frames 可以指定晚一點（看會動的東西）
		get_tree().root.get_texture().get_image().save_png(DevArgs.text("shot"))
		get_tree().quit()

func _swap(n: Node) -> void:
	if _current:
		_current.queue_free()
	_current = n
	n.process_mode = Node.PROCESS_MODE_PAUSABLE          # 舞台不停，裡面的畫面要停
	_stage.add_child(n)

func _menu(page: String) -> void:
	Input.emulate_mouse_from_touch = true
	Sound.i.listener = Vector3.INF
	Sound.i.release()
	if page == "debrief" and Game.result.get("won", false):
		Sound.i.victory()
	else:
		Sound.i.music("base")
	if DevArgs.has("log"):
		print("［流程］選單 ", page, " ", Game.result)
	var m := Menu.new()
	m.page = page
	m.sortie.connect(_deploy)
	_swap(m)

## 按了出擊：馬上拉上黑幕，沒準備完的在黑幕後面做完，組好戰場再拉開。一般情況選單裡就準備好了，只看得到一下淡出淡入
func _deploy(drop_zone: int) -> void:
	if _curtain:                     # 連按兩下
		return
	var top := CanvasLayer.new()
	top.layer = 100
	top.process_mode = Node.PROCESS_MODE_ALWAYS
	_curtain = ColorRect.new()
	_curtain.color = Color.BLACK
	_curtain.size = Vector2(_stage.size)
	_curtain.modulate.a = 0.0
	top.add_child(_curtain)
	_stage.add_child(top)
	await _fade(1.0, 0.16)
	_muster.rush = true
	while not _muster.done:
		await get_tree().process_frame
	_battle(drop_zone)
	await get_tree().process_frame      # 第一幀最久（網格、貼圖送進顯示卡）：也在黑幕後面
	await get_tree().process_frame
	await _fade(0.0, 0.3)
	_curtain = null
	top.queue_free()

func _fade(to: float, seconds: float) -> void:
	var t := _curtain.create_tween()
	t.tween_property(_curtain, "modulate:a", to, seconds)
	await t.finished

func _battle(drop_zone: int) -> void:
	Input.emulate_mouse_from_touch = false
	Game.drop_zone = drop_zone
	var b := BATTLE.instantiate()
	b.finished.connect(func():
		var page := "settings" if Game.edit_layout else "debrief"
		Game.edit_layout = false
		_menu.call_deferred(page))
	_swap(b)
