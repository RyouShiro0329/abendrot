extends SceneTree
## 把還沒定案的座機草模（abendrot-game/me_b*.py 烘焙出來的 me_b*_bl.js 與 me_b*.json）組成臨時單位，存在 data/drafts/（不進版本庫、不進單位清單與百科、不會打包）。
## 骨架、部位、武器資料全部沿用現在的座機（assets/units/player.scn），只換模型、各部位的位置和腿的尺寸，所以走路、瞄準、匯出工作台都能直接用。
## 用法：godot --headless --path abendrot-godot -s tools/draft_units.gd [-- --only=me_b1]
##   之後 workbench/tools/export_models.gd -- --out=資料夾 --only=me_b1,me_b2,me_b3 就會匯出成工作台的 .bin

const NAMES := {"me_b1": "座機草模一 戰車工業派", "me_b2": "座機草模二 工程重機派", "me_b3": "座機草模三 低伏獵殲派"}
const ARM := Vector3(0, 0.62, 0.1)          # 手臂轉軸在砲塔座標的位置，和現在的座機一樣

func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://data/drafts")
	for name: String in NAMES:
		if FileAccess.file_exists("res://../abendrot-game/%s.json" % name) and (DevArgs.text("only", "") == "" or DevArgs.text("only", "").split(",").has(name)):
			_make(name)
	quit()

func _make(name: String) -> void:
	var dir := ProjectSettings.globalize_path("res://") + "../abendrot-game/"
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + name + ".json"))
	var bl: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + name + "_bl.js").trim_prefix("export const ME="))
	var u: Node3D = (load("res://assets/units/player.scn") as PackedScene).instantiate()
	u.name = name
	var data: Dictionary = u.get("data").duplicate(true)
	data.name = NAMES[name]
	data.bodyH = float(meta.bodyH)
	var put := func(path: Variant, key: String) -> Node3D:
		var mi := u.get_node(path) as MeshInstance3D
		mi.mesh = _mesh(Marshalls.base64_to_raw(bl[key]))
		mi.remove_meta("hit_shape")
		return mi
	put.call(data.pel, "pel")
	for pair in [["hull", "hull"], ["cannon", "cannon"], ["gat", "gat"], ["plR", "plR"], ["plL", "plL"], ["plF", "plF"], ["podR", "podR"], ["podL", "podL"]]:
		var mi: Node3D = put.call(data.parts[pair[0]].mesh, pair[1])
		if pair[0].begins_with("p"):              # 裝甲板、飛彈架：掛在自己的支點上
			var org: Array = meta.org[pair[1]]
			var at := Vector3(org[0][0], org[0][1], org[0][2])
			(mi.get_parent() as Node3D).transform = Transform3D(Basis.from_euler(Vector3(org[1], 0, org[2])), at - (ARM if pair[0] in ["plR", "plL"] else Vector3.ZERO))
	put.call(data.slots[0].barrel, "barrel")
	put.call(data.slots[1].rot, "rot")
	for l: Dictionary in data.legs + [data.parts.legR.leg, data.parts.legL.leg]:
		var s := "L" if int(l.side) > 0 else "R"
		for k in ["up", "lo", "ft"]:
			put.call(l[k], k + s)
		for k in ["l1", "l2", "ank"]:
			l[k] = float(meta[k])
		l.pole = Vector3(meta.pole[0], meta.pole[1], meta.pole[2])
		l.hip = Vector3(float(l.side) * float(meta.hip[0]), meta.hip[1], meta.hip[2])
		l.home = Vector3(float(l.side) * float(meta.home[0]), 0, meta.home[2])
	u.set("data", data)
	for n in u.find_children("*", "", true, false):
		n.owner = u
	var ps := PackedScene.new()
	ps.pack(u)
	ResourceSaver.save(ps, "res://data/drafts/%s.scn" % name, ResourceSaver.FLAG_COMPRESS)
	print("草模 ", name)
	u.free()

## *_bl.js 裡的一個模型（int16 位置、int8 法線、四個位元組的資訊、uint16 索引）→ 遊戲的網格；轉法和 tools/bake.mjs 的 convBL 一樣
func _mesh(b: PackedByteArray) -> ArrayMesh:
	var nv := b.decode_u32(0)
	var ni := b.decode_u32(4)
	var at := 8 + nv * 13
	at += at % 2
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in nv:
		pos.append(Vector3(b.decode_s16(8 + i * 6), b.decode_s16(10 + i * 6), b.decode_s16(12 + i * 6)) / 4000.0)
		var q := 8 + nv * 6 + i * 3
		nor.append(Vector3(b.decode_s8(q), b.decode_s8(q + 1), b.decode_s8(q + 2)) / 127.0)
	for i in range(0, ni, 3):
		for k: int in [0, 2, 1]:
			idx.append(b.decode_u16(at + (i + k) * 2))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pos
	a[Mesh.ARRAY_NORMAL] = nor
	a[Mesh.ARRAY_CUSTOM0] = MeshIO.info(b.slice(8 + nv * 9, 8 + nv * 13))
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, MeshIO.FMT)
	return m
