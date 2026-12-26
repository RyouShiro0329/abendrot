extends SceneTree
# 每一台單位的名稱、部位名稱用到的字（藏在 assets/units/*.scn 裡，python 讀不到）：給 tools/bake_font.py 做字型用，tests/glyphs.gd 也用同一份來檢查缺字。
# 用法：godot --headless --path abendrot-godot -s tools/unit_words.gd   印一行「字 …」

func _init() -> void:
	print("字 ", "".join(words().keys()))
	quit()

## 用到的中文字與全形標點 → 在哪一台看到的
static func words() -> Dictionary:
	var need := {}
	for f in DirAccess.get_files_at("res://assets/units"):
		var file := f.trim_suffix(".remap")
		if file.get_extension() == "scn":
			var u: Node = (load("res://assets/units/" + file) as PackedScene).instantiate()
			_eat(u.get("data"), file, need)
			u.free()
	return need

static func _eat(v: Variant, file: String, need: Dictionary) -> void:
	if v is String or v is StringName:
		for c in str(v):
			if c.unicode_at(0) > 0x2E7F and not need.has(c):
				need[c] = "%s 的「%s」" % [file, str(v).left(12)]
	elif v is Dictionary:
		for k in v:
			_eat(k, file, need)
			_eat(v[k], file, need)
	elif v is Array:
		for x in v:
			_eat(x, file, need)
