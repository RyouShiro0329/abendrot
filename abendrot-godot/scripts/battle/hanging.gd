class_name Hanging
extends RefCounted
## 掛在、架在某個部位上的東西：那個部位被打掉，它跟著一起掉，不能留在半空中（battle/combat.gd 的 break_part 呼叫）。
## 為什麼要有：渡鴉的兩門機砲吊在機翼下面，機翼被打掉後砲還浮在機身兩旁跟著飛，看起來像機翼只是變透明（主人 2026-12-27 回報）。
## 名單不是猜的：把每個模型的表面量過一遍，打掉一個部位後和機身（或地面）連不起來的就是。檢查在 tests/air-break.gd。

## 單位場景檔名 → {打掉的部位: 跟著一起毀掉的部位}
const WITH := {
	"dreizack": {"crd": ["gunL", "gunM", "gunR"]},     # Dreizack ：三根砲都架在同一個搖架上
	"mob_rb": {"wingL": ["gunL"], "wingR": ["gunR"]},      # 渡鴉：兩門機砲莢艙各吊在一邊機翼下
	"mob_gf": {"cas": ["feed", "eye", "mast"]},        # 墓穴：推彈機構、感測罩、感測桅都裝在戰鬥室上
	"mob_lb": {"l1": ["head"], "turn": ["l1", "head"]},        # 報喪人：觀測頭在雲梯頂，雲梯在轉盤上
	"emp_h669": {"car": ["drum"]},                     # H669：彈鼓裝在砲架上
	"emp_opel": {"car": ["eye"]},                      # 防空卡車：測距感測罩架在砲座的防盾上
	"emp_q151": {"car": ["amm", "sig"]},               # 新四聯機槍：彈鏈箱與照門都裝在旋轉砲座上
}

## 跟著 p 一起毀掉的部位
static func parts(p: Part) -> Array[Part]:
	var out: Array[Part] = []
	var file := p.unit.scene_file_path.get_file().get_basename()
	for k: String in (WITH.get(file, {}) as Dictionary).get(p.key, p.info.get("bears", [])):      # 戰艦的名單由轉檔工具照模型排好，寫在部位資料的 bears
		var q: Part = p.unit.parts.get(k)
		if q and q.alive:
			out.append(q)
	return out

## 掛在 p 上、自己不算部位的零件：浮升扇的扇葉與感測罩的鏡片（資料裡列在這個部位的 meshes，模型沒標）、禿鷲翼下的炸彈
static func loose(p: Part) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var paths: Array = (p.info.get("meshes", []) as Array).duplicate()
	if lifts(p):
		paths.append(p.unit.data.get("bombM"))
	for path: Variant in paths:
		var m := p.unit.get_node_or_null(path) as MeshInstance3D if path is NodePath else null
		if m and m.is_visible_in_tree() and not p.meshes.has(m):
			out.append(m)
	return out

## 飛機的主翼
static func lifts(p: Part) -> bool:
	return p.unit.data.get("air", false) and p.key.begins_with("wing")

## 建築旁邊的一整間屋子（H669 的發電機附屋、機庫的彈藥庫）、固定在室內的整排機櫃（射擊指揮所與觀測所的計算機）：
## 毀了就燒黑、留在原地，不能像裝甲碎片一樣整間飛出去，或穿過屋頂飛走
static func room(p: Part) -> bool:
	return p.unit.is_static and (p.key == "annex" or p.key == "comp" or p.flag("mag"))

## 砲架、砲座（規格表的作用是方向機構）上面還架著砲：砲架只會燒黑、卡死，不會整個飛走，不然砲會浮在半空
static func carries_gun(p: Part) -> bool:
	return p.info.get("role", "") == "tur" and p.unit.parts.values().any(func(q: Part) -> bool: return q.alive and q.info.get("role", "") == "gun")
