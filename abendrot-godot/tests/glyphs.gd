# 介面字型缺字檢查：程式與資料裡出現的每一個中文字與全形標點，三個介面字型都要有。
# 為什麼要測：電腦上缺的字會由系統字型補上，看截圖看不出來；網頁版沒有系統字型，會變成方塊
# （2026-12-26：字型來源換了大版本，，：；（）全部不見，整套測試卻都通過，是看網頁版截圖才發現的）。
# 單位與部位的名稱存在模型檔（.scn）裡，也要掃（同一天：網頁版「浴缸車體」的「浴」是方塊，這個檢查卻通過）。
# 用法：godot --headless --path abendrot-godot -s tests/glyphs.gd
extends SceneTree

func _init() -> void:
	var need := {}
	for c in "，。、：；！？「」『』（）《》…—～／％＋－・　":
		need[c] = "常用標點"
	for dir: String in ["res://scripts", "res://assets/data", "res://assets/maps", "res://assets/units"]:
		_scan(dir, need)
	var units: Dictionary = preload("res://tools/unit_words.gd").words()
	for c: String in units:
		if not need.has(c):
			need[c] = units[c]
	print("字型 %s　單位與部位名稱也掃了：%d 個字" % ["通過" if units.size() > 100 else "失敗", units.size()])
	var fails := 0 if units.size() > 100 else 1         # 一個都沒掃到不算通過
	for file: String in ["serif", "serif-semibold", "sans-bold"]:
		var f: FontFile = load("res://assets/fonts/%s.woff2" % file)
		f.allow_system_fallback = false
		var gone := []
		for c: String in need:
			if not f.has_char(c.unicode_at(0)):
				gone.append("%s（%s）" % [c, need[c]])
		if not gone.is_empty():
			fails += 1
		print("字型 %s　%s：%d 個字%s" % ["通過" if gone.is_empty() else "失敗", file, need.size(), "都有" if gone.is_empty() else "，缺 %d 個，例如 %s。跑 python3 tools/bake_font.py" % [gone.size(), "、".join(gone.slice(0, 8))]])
	print("字型檢查 全部通過" if fails == 0 else "字型檢查 有 %d 項失敗" % fails)
	quit(1 if fails else 0)

func _scan(dir: String, need: Dictionary) -> void:
	for d in DirAccess.get_directories_at(dir):
		_scan(dir + "/" + d, need)
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() == "gd" or f.get_extension() == "json":
			for c in FileAccess.get_file_as_string(dir + "/" + f):
				if c.unicode_at(0) > 0x2E7F and not need.has(c):
					need[c] = f
