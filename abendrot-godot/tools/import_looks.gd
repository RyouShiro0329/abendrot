extends SceneTree
## 座機配件的外觀（abendrot-game/eisen_kits.py 做的 pf_*）轉成 assets/models/pf_*.res。配件不在任何單位場景裡，不必走 bake.mjs 與 import_models.gd，直接讀 bl.js。
## 用法：godot --headless --path abendrot-godot -s tools/import_looks.gd [-- --only=pf_muz_,pf_kit_de] [--from=別的檔，預設是倉庫的 bl.js]
##   --only 是鍵的開頭，逗號隔開；不寫就是全部 pf_ 開頭的。轉完再跑一次 --import

func _init() -> void:
	var path := DevArgs.text("from", ProjectSettings.globalize_path("res://") + "../abendrot-game/bl.js")
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path).trim_prefix("export const BL="))
	var want := DevArgs.text("only", "pf_").split(",", false)
	var n := 0
	for key: String in all:
		if not key.begins_with("pf_") or not Array(want).any(func(w: String) -> bool: return key.begins_with(w)):
			continue
		var mesh := MeshIO.bl(Marshalls.base64_to_raw(all[key]))
		ResourceSaver.save(mesh, "res://assets/models/%s.res" % key, ResourceSaver.FLAG_COMPRESS)
		n += 1
	print("配件模型 %d 個" % n)
	quit()
