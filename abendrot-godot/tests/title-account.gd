# 標題畫面的帳號區（ui/title_account.gd，主人 2026-12-27：明明綁好了，標題還是顯示綁定 Google 的畫面）與版本號（scripts/release.gd，同一天：一直卡在 v0.99.0）。
# 直接改登入狀態，看畫面半秒內會不會跟著變、字與按鍵對不對、有沒有超出框；綁好之後不能被幽靈帳號換掉。
# 用法：godot --headless --path abendrot-godot -s tests/title-account.gd -- --norotate --menu=title --cloud-android      印出「標題 通過／失敗 …」，最後一行「標題檢查 全部通過」
extends SceneTree

const SIZES := [Vector2i(712, 320), Vector2i(1280, 720), Vector2i(2400, 1080)]
var fails := 0

func _initialize() -> void:
	root.add_child((load("res://scenes/main.tscn") as PackedScene).instantiate())
	_run()

func say(ok: bool, what: String, note := "") -> void:
	if not ok:
		fails += 1
	print("標題 %s　%s%s" % ["通過" if ok else "失敗", what, "：" + note if note != "" else ""])

func _run() -> void:
	for i in 5:
		await process_frame
	var cloud := CloudAndroid.get_instance()
	var keep := cloud.S.duplicate()
	var cases := [
		["沒登入", {"user": null, "ghost": false, "name": "", "busy": false, "msg": ""}, ["雲端存檔（也可直接開始，稍後在設定綁定）"], ["幽靈帳號開始", "Google 登入"]],
		["登入中", {"busy": true, "msg": "正在登入…"}, ["正在登入…"], ["幽靈帳號開始", "Google 登入"]],
		["登入失敗", {"busy": false, "msg": "失敗：連不上網路"}, ["失敗：連不上網路"], ["幽靈帳號開始", "Google 登入"]],
		["幽靈帳號", {"user": "u1", "ghost": true, "name": "幽靈帳號 #AB12", "msg": "已用幽靈帳號登入"}, ["幽靈帳號 #AB12　還沒綁定 Google"], ["雲端存檔", "綁定 Google"]],
		["綁好 Google", {"user": "u2", "ghost": false, "name": "指揮官", "msg": "已登入"}, ["已綁定 Google", "指揮官"], ["雲端存檔與帳號"]],
		["名字很長", {"name": "這是一個非常非常非常非常非常非常長的帳號名稱"}, ["已綁定 Google", "這是一個非常非常非常非常非常非常長的帳號名稱"], ["雲端存檔與帳號"]]]
	for s: Vector2i in SIZES:
		root.size = s
		await process_frame
		for c: Array in cases:
			for k: String in c[1]:
				cloud.S[k] = c[1][k]
			await create_timer(0.7).timeout
			var a: TitleAccount = root.find_children("*", "TitleAccount", true, false)[0]
			var lines := a.get_children().filter(func(n: Node) -> bool: return n is RollLabel)
			var keys := a.get_children().filter(func(n: Node) -> bool: return n is Button)
			var words: Array = lines.map(func(l: RollLabel) -> String: return l.text)
			var names: Array = keys.map(func(b: Button) -> String: return b.text)
			var inside: bool = (lines + keys).all(func(n: Control) -> bool: return Rect2(Vector2.ZERO, a.size).grow(1.5).encloses(Rect2(n.position, n.size)))
			var on_screen := Rect2(Vector2.ZERO, Vector2(root.get_visible_rect().size)).encloses(a.get_global_rect())
			var fits: bool = keys.all(func(b: Button) -> bool: return b.get_minimum_size().x <= b.size.x + 1.0)
			say(words == c[2] and names == c[3] and inside and on_screen and fits, "%s（%d×%d）" % [c[0], s.x, s.y], "%s｜%s%s%s%s" % [" ".join(words), " ".join(names), "" if inside else "　超出框", "" if on_screen else "　超出畫面", "" if fits else "　按鍵放不下字"])
	# 綁好之後按到「幽靈帳號」也不會被換掉
	var said: String = await cloud._ghost()
	say(cloud.S.user == "u2" and not cloud.S.ghost, "已綁定 Google 時不會被幽靈帳號換掉", said)
	# 「雲端存檔與帳號」真的帶到設定頁
	var a2: TitleAccount = root.find_children("*", "TitleAccount", true, false)[0]
	(a2.get_children().filter(func(n: Node) -> bool: return n is Button)[0] as Button).pressed.emit()
	for i in 4:
		await process_frame
	var menu: Menu = root.find_children("*", "Menu", true, false)[0]
	var words2: Array = menu.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	say(menu.page == "settings" and words2.any(func(w: String) -> bool: return w.begins_with("已綁定 Google：")), "按「雲端存檔與帳號」到設定頁，那裡也寫已綁定", menu.page)
	cloud.S = keep
	# 版本號：看打包編號，不是寫死的
	say(Release.name_of(Release.code_of('{"code":169,"name":"x"}')) == "v0.169.0" and Release.name_of(Release.code_of("")) == "開發版" and Release.name_of(Release.code_of("[]")) == "開發版", "版本號照打包編號算", Release.name_of(169))
	print("標題檢查 全部通過" if fails == 0 else "標題檢查 有 %d 項失敗" % fails)
	quit(1 if fails else 0)
