class_name Squad
extends RefCounted
## 一個小隊：一起警戒、一起交戰。資料來自地圖的 patrols（n 名稱、fixed 固定陣地、amb 埋伏…）。

var index := 0
var name := ""
var info := {}
var members: Array[Unit] = []
var fighting := false
var helping := false             # 是被別的小隊叫來支援的
var waypoint := 0                # 巡邏走到路線的第幾個點

func alive_members() -> Array[Unit]:
	var out: Array[Unit] = []
	for u in members:
		if is_instance_valid(u) and u.alive:
			out.append(u)
	return out
