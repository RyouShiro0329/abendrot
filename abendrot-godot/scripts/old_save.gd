class_name OldSave
extends RefCounted
## 匯入舊版（網頁版 abendrot-game）存在瀏覽器裡的進度。兩個版本放在同一個網站底下，所以 Godot 網頁版讀得到。
## 只讀取、不修改舊版的資料。匯入：經驗、天賦、配備與配彈、畫面與聲音設定。
## 沒有對應的不匯入：補給券與已購買的項目、細部改裝、各國套件、任務紀錄、地圖迷霧。

const TREE_VERSION := "2"     # 舊版天賦樹的版本；不同版本的天賦存檔不匯入

static func _read(key: String) -> String:
	var v: Variant = JavaScriptBridge.eval("(function(){try{return localStorage.getItem('%s')||''}catch(e){return ''}})()" % key)
	return str(v) if v != null else ""

## 這台裝置的瀏覽器裡有沒有舊版的存檔
static func available() -> bool:
	return OS.has_feature("web") and (_read("abendrot-xp") != "" or _read("abendrot-mod") != "" or _read("abendrot-tree") != "")

## 匯入並存檔，回傳給玩家看的摘要
static func import_all() -> String:
	if not OS.has_feature("web"):
		return "只有網頁版能匯入舊版進度"
	var done := []
	var xp := _read("abendrot-xp")
	if xp.is_valid_int() or xp.is_valid_float():
		Progress.xp = maxi(Progress.xp, int(float(xp)))
		done.append("經驗 %d（%s）" % [Progress.xp, Progress.rank_name()])
	var tree: Variant = JSON.parse_string(_read("abendrot-tree"))
	if tree is Array and _read("abendrot-tree-v") == TREE_VERSION:
		var ids := []
		for id in tree:
			if not Progress.node(str(id)).is_empty() and not ids.has(str(id)):
				ids.append(str(id))
		Progress.talents = ids
		done.append("天賦 %d 個" % ids.size())
	elif tree is Array:
		done.append("天賦版本不同，沒有匯入")
	Progress.save()
	var mod: Variant = JSON.parse_string(_read("abendrot-mod"))
	if mod is Dictionary:
		for k in ["armR", "amR", "armL", "amL", "back", "eng", "ad", "gat", "arm", "leg"]:
			if mod.has(k) and _valid(k, str(mod[k])):
				Game.loadout.mod[k] = str(mod[k])
		done.append("配備")
	var shells: Variant = JSON.parse_string(_read("abendrot-load"))
	if shells is Dictionary:
		for k in ["ap", "he", "apds"]:
			if shells.has(k):
				Game.loadout.mod[k] = clampi(int(shells[k]), 0, 60)
		done.append("配彈")
	Game.loadout.fix()
	Game.loadout.save()
	var st: Variant = JSON.parse_string(_read("abendrot-set"))
	if st is Dictionary:
		if st.has("px") and [320, 230, 150].has(int(st.px)): Game.settings.px = int(st.px)
		if st.has("dith"): Game.settings.dith = clampf(float(st.dith), 0.0, 1.0)
		if st.has("line"): Game.settings.line = bool(st.line)
		if st.has("vol"): Game.settings.vol = clampf(float(st.vol), 0.0, 1.0)
		if st.has("mus"): Game.settings.mus = clampf(float(st.mus), 0.0, 1.0)
		if st.has("snd"): Game.settings.snd = bool(st.snd)
		Game.save_settings()
		done.append("設定")
	return "已匯入：" + "、".join(done) if not done.is_empty() else "這台裝置的瀏覽器裡沒有舊版的存檔"

static func _valid(group: String, option: String) -> bool:
	for g: Array in Loadout.GROUPS:
		if g[0] == group:
			for o: Array in g[2]:
				if o[0] == option:
					return true
	return false
