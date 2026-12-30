# 替現有的車輛網格補上「履帶與輪子怎麼動」的頂點資料（做法見 tools/roll_mesh.gd）。外形、面數、顏色不變，重跑幾次結果都一樣（沒有變的不會重存）。
# 用法：godot --headless --path abendrot-godot -s tools/add_roll.gd                     全部
#       godot --headless --path abendrot-godot -s tools/add_roll.gd -- p3_trkL,op_truck  只做這幾個
#       最後加一個 --dry 只檢查、不存檔
# import_models.gd 與 import_flora.gd（allies、turntable）重新匯入時會自己補，不必再跑這個。
extends SceneTree

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var dry := args.has("--dry")
	var only: PackedStringArray = args[0].split(",") if args.size() > 0 and not args[0].begins_with("--") else PackedStringArray()
	var bad := 0
	var saved := 0
	for dir: String in ["res://assets/models/", "res://assets/allies/", "res://assets/turntable/"]:
		for f in DirAccess.get_files_at(dir):
			var name := f.get_basename()
			if not f.ends_with(".res") or RollMesh.spec_name(name) == "" or (not only.is_empty() and not only.has(name)):
				continue
			var maker := RollMesh.new()
			var out := maker.run(load(dir + f), name)
			if maker.wrong != "":
				bad += 1
			elif not dry and not _same(load(dir + f), out):
				ResourceSaver.save(out, dir + f, ResourceSaver.FLAG_COMPRESS)
				saved += 1
	print("有問題的網格 %d 個，存了 %d 個" % [bad, saved])
	quit(1 if bad else 0)

## 已經補過、內容也沒變：不必重存（法線每存一次最後一位數字會差一點點，檔案就白白不一樣）
func _same(old: ArrayMesh, new: ArrayMesh) -> bool:
	var a := old.surface_get_arrays(0)
	var b := new.surface_get_arrays(0)
	return old.has_meta("roll") and [Mesh.ARRAY_VERTEX, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_COLOR, Mesh.ARRAY_INDEX].all(func(i: int) -> bool: return a[i] == b[i])
