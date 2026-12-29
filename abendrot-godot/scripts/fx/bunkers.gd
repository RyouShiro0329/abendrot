class_name Bunkers
extends RefCounted
## 哪些碉堡、指揮所被摧毀時會整座垮掉，以及每一座的哪些模型是混凝土、哪些裝在屋頂上（主人 2026-12-29：「碉堡被破壞的時候也能像教堂那些的一樣整個壞掉　指揮所那些也是」）。
## 怎麼切在 fx/masonry.gd，怎麼垮在 fx/collapse.gd；這裡只有名單和切之前的準備。
## 托布魯克坑、野戰砲位、迫擊砲坑本來就是地上的一個坑，沒有東西可以垮，不在這裡。

const CONCRETE := Color(0.47, 0.45, 0.41)      # 混凝土的斷面：碎石子和水泥
const FOOT := 0.12               # 離地這麼高以下的是牆基與地板，垮了也留在原地
const SOOT := 0.3                # 瓦礫燻黑多少：斷開的混凝土是淺色的，不能像燒毀的車輛那樣全黑
const SCALE := 2.0               # 工事的模型放大兩倍擺

## 單位場景檔名 → 切法。
## cut＝混凝土的模型（切成塊垮下來）；top＝裝在屋頂上、跟著掉下來的整件（潛望鏡、天線、偽裝網）；out＝在外面、不會被壓到的（電線桿、室外發電機、沙包圈），留在原地；
## 其餘的都放在室內地板上，被壓進瓦礫裡。
## limbs＝混凝土模型裡一整根掉下來的零件編號（射擊指揮所屋頂的天線塔）。
## 寫模型檔名，沒有單獨存檔的寫部位代號。wall＝牆多厚（公尺）；step＝一塊多大；heap＝瓦礫堆多高
const PLANS := {
	"emp_c677": {"cut": ["c677_shell", "c677_roof"], "top": ["c677_exh", "c677_peri"]},
	"emp_h669": {"cut": ["h669_shell", "h669_roof", "h669_annex", "h669_aroof"], "top": ["h669_exh", "h669_peri"]},
	"emp_r667": {"cut": ["r667_shell", "r667_roof"], "top": ["r667_rf", "r667_eye"], "out": ["r667_gen"], "step": 2.0},
	"emp_m272": {"cut": ["m272_shell", "m272_roof"], "top": ["m272_trol"], "wall": 1.2, "step": 2.6, "heap": 1.5},
	"emp_mgb": {"cut": ["mb_shell"], "top": ["mb_net"], "out": ["mb_base", "mb_gen"], "wall": 0.7, "step": 1.5, "heap": 0.8},
	"emp_ost": {"cut": ["os_shell", "os_roof"], "top": ["os_rf", "os_eye", "os_sch"], "out": ["os_gen"], "wall": 0.7, "step": 1.7, "heap": 0.7},
	"emp_fcp": {"cut": ["fc_shell", "fc_roof"], "top": ["fc_rf", "fc_eye"], "limbs": [[168, 229, 34, 95, 73, 96, 157]], "wall": 0.8, "step": 2.1, "heap": 1.3},
	"emp_battgen": {"cut": ["gb_shell", "gb_roof"], "top": [], "out": ["gb_ext"], "wall": 0.6, "step": 1.6, "heap": 0.6},
	"gefechtsstand": {"cut": ["hull"], "top": ["ant"], "scale": 1.0, "step": 2.6, "heap": 1.6},
}
const USUAL := {"wall": 0.9, "step": 2.3, "heap": 1.2, "tip": 0.0, "stem": [], "out": [], "foot": FOOT, "scale": SCALE, "cap": 0.55, "tumble": 0.6, "burst": 0.25, "core": CONCRETE}

static var _full := {}

## 這台單位的切法；不會垮的回傳空的
static func plan(u: Unit) -> Dictionary:
	var file := u.scene_file_path.get_file().get_basename()
	if not PLANS.has(file):
		return {}
	if not _full.has(file):
		_full[file] = (PLANS[file] as Dictionary).merged(USUAL)
	return _full[file]

## 是會垮的那幾種，而且還站著
static func stands(u: Unit) -> bool:
	return not plan(u).is_empty() and not u.has_meta("ruin")

## 這個模型算哪一種：cut 混凝土、top 屋頂上的、out 在外面的、in 室內的
static func role(mi: MeshInstance3D, how: Dictionary) -> String:
	var file := mi.mesh.resource_path.get_file()
	var tag: String = str(mi.get_meta("part", "")) if file.contains("::") else file.get_basename()
	for k: String in ["cut", "top", "out"]:
		if tag in how[k]:
			return k
	return "in"

## 現在還在身上的模型（打飛的已經不在這個節點底下，藏起來的不算）
static func meshes(u: Unit) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for mi: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if mi.name != "Ident" and mi.mesh and mi.is_visible_in_tree() and not mi.is_queued_for_deletion():
			out.append(mi)
	return out

## 這個模型切成的塊；整件的鐵器就是一塊
static func blocks(u: Unit, mi: MeshInstance3D, how: Dictionary) -> Array:
	var pal: Array = mi.get_meta("pal", u.data.pal)
	return Masonry.warm(mi.mesh, how, pal) if role(mi, how) == "cut" else [Masonry.whole(mi.mesh, pal)]

## 開戰前先切好，打垮的那一刻才不會頓。同一種工事只切一次
static func warm(units: Array) -> void:
	var seen := {}
	for u: Unit in units:
		var how := plan(u)
		if how.is_empty() or seen.has(u.scene_file_path):
			continue
		seen[u.scene_file_path] = true
		for mi in meshes(u):
			if role(mi, how) != "out":
				blocks(u, mi, how)
