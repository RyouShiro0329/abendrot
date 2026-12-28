# 把 data/specs.json 的規格寫進單位檔（assets/units/emp_*.scn、mob_*.scn）的 data.sp，模型一個點都不動。
# 先跑 node tools/bake_specs.mjs。只存有變的單位，並列出改了哪些數字。
# 用法：godot --headless --path . -s tools/import_specs.gd            （加 -- --check 只比對不寫入，有不一致就回傳 1）
extends SceneTree

func _init() -> void:
	var check := OS.get_cmdline_user_args().has("--check")
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/specs.json"))
	var changed := 0
	for name: String in table:
		var file := "res://assets/units/%s.scn" % name
		if not ResourceLoader.exists(file):
			continue
		var root: Node = (load(file) as PackedScene).instantiate()
		var data: Dictionary = (root.get("data") as Dictionary).duplicate(true)
		var sp: Dictionary = data.get("sp", {})
		var diff: Array[String] = []
		for key: String in table[name]:
			var want: Variant = table[name][key]
			if not _same(sp.get(key), want):
				diff.append("%s %s→%s" % [key, sp.get(key, "無"), want])
				sp[key] = want
		if not diff.is_empty():
			changed += 1
			print("%s：%s" % [name, "　".join(diff)])
			if not check:
				data["sp"] = sp
				root.set("data", data)
				var ps := PackedScene.new()
				ps.pack(root)
				ResourceSaver.save(ps, file, ResourceSaver.FLAG_COMPRESS)
		root.free()
	print("規格不同的單位 %d 種%s" % [changed, "（只比對）" if check else ""])
	quit(1 if check and changed > 0 else 0)

## 轉檔時數字只留 5 位小數，比對時也放寬到這個程度
static func _same(a: Variant, b: Variant) -> bool:
	if (a is float or a is int) and (b is float or b is int):
		return absf(float(a) - float(b)) < 1e-4
	if a is Array and b is Array:
		if a.size() != b.size():
			return false
		for i in a.size():
			if not _same(a[i], b[i]):
				return false
		return true
	if a is Dictionary and b is Dictionary:
		for k: Variant in b:
			if not _same(a.get(k), b[k]):
				return false
		return true
	return typeof(a) == typeof(b) and a == b
