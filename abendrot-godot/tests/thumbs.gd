# 縮圖完整性：百科每一台單位、整備每一個選項都要有縮圖或圖示，清單才不會有一格空的。
# 新增單位或配件後忘了重跑 python3 tools/bake_thumbs.py（圖示是 tools/bake_icons.py），這裡會提醒。
# 用法：godot --headless --path abendrot-godot -s tests/thumbs.gd -- --norotate --menu=loadout
# 印出「縮圖 通過／失敗 …」，最後一行「縮圖檢查 全部通過」或「縮圖檢查 有 N 項失敗」。
extends SceneTree

var fails := 0

func _initialize() -> void:
	root.add_child((load("res://scenes/main.tscn") as PackedScene).instantiate())      # 配備、進度由遊戲開場時載入
	_run()

func _run() -> void:
	for i in 10:
		await process_frame
	var bad := []
	var seen := 0
	for e: Dictionary in BookData.entries():
		seen += 1
		if not Thumbs.has("book", str(e.file)):
			bad.append(e.file)
	say(bad, seen, "百科每一台都有線描縮圖")
	bad = []
	seen = 0
	var pics := 0
	for c: Array in LoadoutPage.categories():
		if c[0] == "ammo":
			continue
		for it: LoadoutShop.Item in LoadoutShop.items(c[0]):
			seen += 1
			if c[0] == "paint":             # 塗裝畫的是自己的色塊
				if not Paints.has(it.id):
					bad.append("塗裝 " + it.name)
			elif Thumbs.gear(c[0], it.id) != "":
				pics += 1
			elif not Icons.has(Thumbs.gear_icon(c[0], it.id)):
				bad.append("%s %s（圖示 %s）" % [c[1], it.name, Thumbs.gear_icon(c[0], it.id)])
	say(bad, seen, "整備每一個選項都有縮圖或圖示（縮圖 %d、圖示 %d）" % [pics, seen - pics - bad.size()])
	bad = []
	seen = 0
	for b: Dictionary in Progress.tree():
		for n: Dictionary in b.nodes:
			seen += 1
			if not Icons.has(str(n.id)):
				bad.append("%s %s" % [n.id, n.n])
	say(bad, seen, "每一個天賦都有圖示")
	# 介面圖集縮小顯示時要有平滑層，而且匯入設定要進版本庫：第 152 版漏了，自動打包出來的圖示是鋸齒的
	bad = []
	seen = 0
	var ignored := []
	OS.execute("git", ["-C", ProjectSettings.globalize_path("res://"), "check-ignore", "assets/ui/icons.png.import"], ignored)
	for f in ResourceLoader.list_directory("res://assets/ui"):
		if f.get_extension() in ["png", "webp"]:
			seen += 1
			if not FileAccess.get_file_as_string("res://assets/ui/%s.import" % f).contains("mipmaps/generate=true"):
				bad.append(f + " 沒有平滑層")
	if "".join(ignored).strip_edges() != "":
		bad.append("匯入設定被 .gitignore 忽略")
	say(bad, seen, "介面圖集縮小顯示有平滑層，匯入設定有進版本庫")
	print("縮圖檢查 全部通過" if fails == 0 else "縮圖檢查 有 %d 項失敗" % fails)
	quit(1 if fails else 0)

func say(bad: Array, seen: int, what: String) -> void:
	var ok := bad.is_empty() and seen > 0
	if not ok:
		fails += 1
	print("縮圖 %s　%s：%s" % ["通過" if ok else "失敗", what, "%d 個" % seen if ok else "缺 %d 個（共 %d 個），例如 %s" % [bad.size(), seen, bad.slice(0, 6)]])
