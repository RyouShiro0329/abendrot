class_name Muster
extends Node
## 出擊前的準備：在選單畫面後面，一幀做一點，把進戰場要現算的東西先算好存起來：
## 每種模型的命中外形、會垮的碉堡與建築切好的碎塊、樹折斷後的樣子。算好的整個遊戲期間都留著，第二次出擊也直接用。
## 起因（主人 2027-01-01）：「我點地圖要出擊的時候總是會等一段時間　沒辦法點了就很順暢的進入」。以前全部等按下出擊才一次算。
## 還沒準備完就按出擊也沒關係：app.gd 拉上黑幕，把剩下的做完（rush）再進場。

const SLICE := 6000.0            # 一幀最多做幾微秒：選單要保持流暢
const RUSH := 40000.0            # 已經按了出擊：黑幕後面一幀做久一點，快點做完

var rush := false
var done := false
var _jobs: Array = []            # 還沒做的：Callable（做一次就完）或 Masonry.Cutting（要分幾次切）；後面的先做
var _keep: Array = []            # 讀進來的場景留著，出擊的時候不必再讀一次

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_jobs.append(_list)

func _process(_dt: float) -> void:
	if not rush and not Preheat.finished and not DevArgs.has("nopreheat"):      # 著色器預熱先做完
		return
	work(RUSH if rush else SLICE)

## 做 usec 微秒。回傳全部做完了沒
func work(usec: float) -> bool:
	var from := Time.get_ticks_usec()
	while not _jobs.is_empty():
		var job: Variant = _jobs[-1]
		if job is Callable:
			_jobs.pop_back()
			(job as Callable).call()
		elif (job as Masonry.Cutting).run(maxf(500.0, usec - (Time.get_ticks_usec() - from))):
			_jobs.pop_back()
		if Time.get_ticks_usec() - from > usec:
			break
	done = _jobs.is_empty()
	if done:
		set_process(false)
	return done

## 這張地圖上有哪些東西
func _list() -> void:
	var dir := "res://assets/maps/%s/" % Game.MAP
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "map.json"))
	var files := {}
	for g: Dictionary in info.get("patrols", []):
		for id: Variant in g.get("t", []):
			files[int(id)] = true
	for id: int in files:
		_jobs.append(_unit.bind(id))
	for f in DirAccess.get_files_at(dir):
		f = f.trim_suffix(".remap")
		if f.begins_with("props_") and f.ends_with(".scn"):
			_jobs.append(_props.bind(dir + f))

func _unit(id: int) -> void:
	var u := UnitCatalog.make(id)
	_keep.append(load(u.scene_file_path) if u.scene_file_path else null)
	for job in Bunkers.cuttings(u):
		_jobs.append(job)
	for mi: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh and mi.name != "Ident" and not mi.has_meta("hit_shape"):
			_jobs.append(Unit.shape_of.bind(mi.mesh))
	u.free()

func _props(path: String) -> void:
	var scene: PackedScene = load(path)
	_keep.append(scene)
	var part := scene.instantiate()
	var seen := {}
	for p in part.get_children():
		if p is MeshInstance3D and (p as MeshInstance3D).mesh and not seen.has((p as MeshInstance3D).mesh):
			var mesh := (p as MeshInstance3D).mesh
			seen[mesh] = true
			_jobs.append(GameMap._shape.bind(mesh))
			if (p.get_meta("prop") as Dictionary).kind == "tree":
				_jobs.append(TreeFall.points.bind(mesh))
				_jobs.append(TreeFall.warm.bind(mesh))
			var job := Masonry.cutting(mesh)
			if job:
				_jobs.append(job)
	part.free()
