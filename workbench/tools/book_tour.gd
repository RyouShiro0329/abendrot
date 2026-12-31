extends SceneTree
## 錄一段戰地百科的導覽：照 JOBS 的順序翻頁、按動作，給主人看新的分類（looks.json 寫 made、solo，做法見 pack_look.py）。
## 用法（要用專案的副本，解析度的設定照 record.sh）：xvfb-run … godot --path 副本 --rendering-driver opengl3 --write-movie 輸出.avi --fixed-fps 30
##       -s workbench/tools/book_tour.gd -- --norotate --menu=book [--part=0/2]   分幾段錄，之後接起來

## [單位, 檢視, 動作, 幾秒, 從哪個角度看（弧度，空的＝預設）]
const JOBS := [["bismarck", "color", "fire", 8.0], ["rodney", "color", "fire", 7.6], ["nevada", "color", "fire", 7.6], ["belfast", "normal", "fire", 7.6],
	["bayfield", "color", "fire", 3.6], ["lst", "color", "door", 13.0], ["lcm", "color", "door", 7.0], ["sherman", "color", "show", 6.0],
	["churchill", "normal", "move", 3.0], ["spitfire", "color", "fire", 3.6], ["ally_recon", "color", "move", 3.0], ["ally_bomber", "color", "fire", 4.6],
	["ally_transport", "color", "fire", 4.6, 2.3], ["balloon", "color", "stop", 2.4], ["balloon_ground", "color", "stop", 2.4]]

func _initialize() -> void:
	root.add_child((load("res://scenes/main.tscn") as PackedScene).instantiate())
	_run()

func _run() -> void:
	for i in 12:
		await process_frame
	var page := _menu(root)._book_page
	page._pick_cat("ally")
	var share := DevArgs.text("part", "0/1").split("/")
	var each := ceili(JOBS.size() / float(share[1]))
	var from := int(share[0]) * each
	for j: Array in JOBS.slice(from, from + each):
		page._pick_unit(j[0])
		page._pick_mode(j[1])
		page._pick_act(j[2])
		if j.size() > 4:
			page.stage.yaw = j[4]
		for i in int(float(j[3]) * 30.0):
			await process_frame
	quit()

func _menu(n: Node) -> Menu:
	for c in n.get_children(true):
		var m := c as Menu if c is Menu else _menu(c)
		if m:
			return m
	return null
