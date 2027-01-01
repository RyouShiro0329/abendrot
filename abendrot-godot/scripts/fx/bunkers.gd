class_name Bunkers
extends RefCounted
## 哪些工事與建築被摧毀時會整座垮掉，以及每一座的哪些模型是混凝土、哪些裝在屋頂上（主人 2026-12-29：「碉堡被破壞的時候也能像教堂那些的一樣整個壞掉　指揮所那些也是」
## 「機庫、雷達站　哨站那些全部都改成會垮掉的　然後如果是存放會爆炸的例如油庫就是整個炸掉」）。
## 怎麼切在 fx/masonry.gd，怎麼垮在 fx/collapse.gd；這裡只有名單和切之前的準備。
## 托布魯克坑、野戰砲位、迫擊砲坑本來就是地上的一個坑，沒有東西可以垮，不在這裡。

const CONCRETE := Color(0.47, 0.45, 0.41)      # 混凝土的斷面：碎石子和水泥
const FOOT := 0.12               # 離地這麼高以下的是牆基與地板，垮了也留在原地
const SOOT := 0.3                # 瓦礫燻黑多少：斷開的混凝土是淺色的，不能像燒毀的車輛那樣全黑
const SCALE := 2.0               # 工事的模型放大兩倍擺
const WOOD := Color(0.42, 0.31, 0.2)          # 木頭的斷面

## 單位場景檔名 → 切法。
## cut＝混凝土的模型（切成塊垮下來）；top＝裝在屋頂上、跟著掉下來的整件（潛望鏡、天線、偽裝網）；out＝在外面、不會被壓到的（電線桿、室外發電機、沙包圈），留在原地；
## 其餘的都放在室內地板上，被壓進瓦礫裡。
## limbs＝混凝土模型裡一整根掉下來的零件編號（射擊指揮所頂板上的環形天線、門邊的天線管、牆上的電纜管）。
## small＝比這還小的面不補厚度（磚塊、波浪板的摺、木條本身就是密閉的小塊；補了只是多好幾倍的三角形）。
## 寫模型檔名，沒有單獨存檔的寫部位代號（同一個部位有好幾塊模型時寫那一塊自己的名字，tools/import_buildings.gd 的 bit）。wall＝牆多厚（公尺）；step＝一塊多大（fine＝旁邊的矮屋另外切細一點，不然一面牆就是一塊，垮了還像站著）；heap＝瓦礫堆多高
## ride＝架在高的那部分上面、跟著一起歪倒的整件（雷達的天線、哨塔上的機槍與探照燈）；stem、tip 和 fx/masonry.gd 的一樣
## flat＝整件的東西躺平時哪一軸朝上（天線盤：正面或背面朝上）
## big＝大片的整件（天線盤、操作艙）倒下來以後中心停在哪個範圍裡（模型座標 x、z；旁邊有別的房子的那一側要收窄）
## blast＝裝著油料、彈藥的：不是垮，是整個炸開，碎塊飛出去多快（每秒幾公尺）；charges＝依序炸的地方 [x, y, z, 爆炸多大, 第幾秒]，從被打中的那一邊開始，每一處把附近的東西炸飛；pace＝落石聲放多快，沒寫是 0.8，碎塊掉得久的要放慢（audio/ruin_sound.gd）
const PLANS := {
	"emp_c677": {"cut": ["c677_shell", "c677_roof"], "top": ["c677_exh", "c677_peri"]},
	"emp_h669": {"cut": ["h669_shell", "h669_roof", "h669_annex", "h669_aroof"], "top": ["h669_exh", "h669_peri"]},
	"emp_r667": {"cut": ["r667_shell", "r667_roof"], "top": ["r667_rf", "r667_eye"], "out": ["r667_gen"], "step": 2.0},
	"emp_m272": {"cut": ["m272_shell", "m272_roof"], "top": ["m272_trol"], "wall": 1.2, "step": 2.6, "heap": 1.5},
	"emp_mgb": {"cut": ["mb_shell"], "top": ["mb_net"], "out": ["mb_base", "mb_gen"], "wall": 0.7, "step": 1.5, "heap": 0.8},
	"emp_ost": {"cut": ["os_shell", "os_roof"], "top": ["os_rf", "os_eye", "os_sch"], "out": ["os_gen"], "wall": 0.7, "step": 1.7, "heap": 0.7},
	"emp_fcp": {"cut": ["fc_shell", "fc_roof"], "top": ["fc_cool", "fc_rack", "fc_range", "fc_rf", "fc_eye", "fc_shut"], "out": ["fc_yard", "fc_box", "fc_gen", "fc_wtank"], "limbs": [[90, 91, 92, 93, 94, 95], [140], [141], [142], [143], [150], [151], [152], [153], [155]], "wall": 1.0, "step": 2.4, "heap": 1.4},
	"emp_battgen": {"cut": ["gb_shell", "gb_roof"], "top": [], "out": ["gb_ext"], "wall": 0.6, "step": 1.6, "heap": 0.8},
	"gefechtsstand": {"cut": ["hull"], "top": ["ant"], "scale": 1.0, "step": 2.6, "heap": 1.6},
	"flugzeughalle": {"cut": ["hull", "gen", "ammo"], "top": [], "scale": 1.0, "foot": 0.35, "wall": 0.5, "step": 4.8, "fine": {"gen": 2.8, "ammo": 2.8}, "small": 1.4, "heap": 2.0, "cap": 0.35},
	"radarstation": {"cut": ["hull"], "top": [], "ride": ["cab", "eye", "ant", "chip"], "out": ["gen", "freyb", "frey"], "flat": {"ant": Vector3.BACK}, "big": Rect2(-2.4, -3.8, 6.2, 7.6), "tip": 0.4, "scale": 1.0, "wall": 0.45, "step": 1.7, "heap": 0.8},
	"emp_wach": TOWER,
	"emp_wachp": TOWER,
	"treibstofflager": {"cut": ["hull", "tank", "pump", "pipe"], "top": [], "scale": 1.0, "foot": 0.35, "wall": 0.4, "step": 2.6, "small": 1.4, "heap": 0.9, "soot": 0.7,
		"blast": 10.0, "pace": 0.65, "charges": [[2.3, 2.8, -0.8, 2.3, 0.0], [-2.3, 2.8, -0.8, 2.3, 0.4], [-3.1, 1.8, 4.2, 1.5, 0.75]]},
	"raketensilo": {"cut": ["o_silo"], "top": ["o_door", "o_rkt"], "foot": 0.14, "wall": 0.6, "step": 2.6, "heap": 0.5, "soot": 0.7,
		"blast": 9.0, "charges": [[0.0, 0.8, 0.0, 2.5, 0.0], [0.0, 4.5, 0.0, 1.7, 0.14], [0.0, 8.5, 0.0, 1.2, 0.3]]},
}
const TOWER := {"cut": ["wt_tower"], "top": [], "ride": ["wt_car", "wt_gun", "wp_car", "wp_gun", "wt_yoke", "wt_lamp", "wt_ctl", "wt_amm"], "out": ["wt_base", "wt_gen"],
	"stem": "all", "tip": 0.5, "wall": 0.25, "small": 0.9, "step": 1.9, "heap": 0.4, "core": WOOD}
const USUAL := {"wall": 0.9, "step": 2.3, "heap": 1.2, "tip": 0.0, "stem": [], "ride": [], "flat": {}, "out": [], "soot": SOOT, "foot": FOOT, "scale": SCALE, "cap": 0.55, "tumble": 0.6, "burst": 0.25, "core": CONCRETE}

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

## 裝著油料、彈藥，毀掉時整個炸開的
static func blows(u: Unit) -> bool:
	return plan(u).has("blast")

## 這個模型算哪一種：cut 切成塊的、top 屋頂上的、ride 跟著高的部分歪倒的、out 在外面的、in 室內的
static func role(mi: MeshInstance3D, how: Dictionary) -> String:
	var file := mi.mesh.resource_path.get_file()
	var tag: String = str(mi.get_meta("bit", mi.get_meta("part", ""))) if file.contains("::") else file.get_basename()
	for k: String in ["cut", "top", "ride", "out"]:
		if tag in how[k]:
			return k
	return "in"

## 現在還在身上的模型（打飛的已經不在這個節點底下，個別藏起來的不算）。整座單位暫時不畫（過場裡太小、太遠，battle/landing_stage.gd）的照樣算：
## 以前算成沒有模型，艦砲炸中時拆出零塊，過場看不到它垮，演完之後還好好站在那裡（主人 2027-01-01：「現在被艦炮射爆的時候不是不會坍塌」）
static func meshes(u: Unit) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for mi: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		if mi.name != "Ident" and mi.mesh and _shown(mi, u) and not mi.is_queued_for_deletion():
			out.append(mi)
	return out

static func _shown(n: Node3D, u: Unit) -> bool:
	while n and n != u:
		if not n.visible:
			return false
		n = n.get_parent_node_3d()
	return true

## 這個模型切成的塊；整件的鐵器就是一塊
static func blocks(u: Unit, mi: MeshInstance3D, how: Dictionary) -> Array:
	var pal: Array = mi.get_meta("pal", u.data.pal)
	if role(mi, how) != "cut":
		return [Masonry.whole(mi.mesh, pal)]
	return Masonry.warm(mi.mesh, _for(mi, how), pal)

static func _for(mi: MeshInstance3D, how: Dictionary) -> Dictionary:
	var fine: Variant = (how.get("fine", {}) as Dictionary).get(str(mi.get_meta("part", "")))
	return how if fine == null else how.merged({"step": fine}, true)

## 這座工事還沒準備的模型，一個一份（battle/muster.gd）：混凝土分幾次切，整件的鐵器一次做完
static func cuttings(u: Unit) -> Array:
	var out := []
	var how := plan(u)
	if not how.is_empty():
		for mi in meshes(u):
			if role(mi, how) == "cut":
				var job := Masonry.cutting(mi.mesh, _for(mi, how), mi.get_meta("pal", u.data.pal))
				if job:
					out.append(job)
			elif role(mi, how) != "out":
				out.append(Masonry.whole.bind(mi.mesh, mi.get_meta("pal", u.data.pal)))
	return out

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
