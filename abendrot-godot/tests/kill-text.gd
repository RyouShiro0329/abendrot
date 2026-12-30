extends "res://tests/battle_case.gd"
# 主人 2026-12-28：不管打掉建築還是敵人，都一律顯示「敵機」。要說清楚打掉的是什麼（battle/kill_text.gd）。

const VERBS := {"leg": ["擊毀", "失去戰力"], "veh": ["擊毀", "失去戰力"], "rail": ["擊毀", "失去戰力"], "air": ["擊落", "擊落"], "gun": ["摧毀", "失去戰力"], "fort": ["摧毀", "失去戰力"], "site": ["摧毀", "失去戰力"]}
const SIZES := [Vector2i(1600, 720), Vector2i(2340, 1080), Vector2i(1280, 960), Vector2i(960, 540)]      # 一般手機、大螢幕、4:3 平板、小螢幕
# 沒有彈藥的，不可以說「彈藥殉爆」
const UNARMED := ["treibstofflager", "flugzeughalle", "gefechtsstand", "radarstation", "emp_ost", "emp_fcp", "emp_battgen", "mob_lb", "mob_tv", "mob_tvp"]

var notes: Array[String] = []
var texts: Array[String] = []

func cases() -> void:
	bt._ended = true
	Supply.frozen = true
	_every_unit()
	await _fits()
	await _really_kill()

## 目錄裡的每一種都檢查：不叫敵機、結果的用詞和百科的分類一致、訊息過濾不會把它濾掉
func _every_unit() -> void:
	var bad: Array[String] = []
	var kinds := {}
	for e: Dictionary in UnitCatalog.all():
		var u := UnitCatalog.make(str(e.file))
		root.add_child(u)
		var cat := str(BookData.note(str(e.file)).get("cat", ""))
		kinds[KillText.kind(u)] = true
		for i in 2:
			var ammo := i == 0
			var t := KillText.banner(u, ammo)
			var boom := t.contains("彈藥殉爆")
			if t.contains("敵機") or t.begins_with("敵人") or t.contains("雜魚") or t.contains("（") or not t.contains("　%s" % VERBS[cat][i]) or boom != (ammo and str(e.file) not in UNARMED) or not MessageFilter.shows(t) or not MessageFilter.shows(KillText.big(u, ammo)):
				bad.append(t)
			texts.append(t)
		print("［擊毀］%s｜%s｜%s" % [e.file, KillText.banner(u, true), KillText.banner(u, false)])
		u.free()
	say(bad.is_empty() and kinds.size() > 30, "每一種單位都說得出打掉的是什麼，用詞符合種類，不叫敵機", "%d 種單位、%d 種說法，不對的 %s" % [UnitCatalog.all().size(), kinds.size(), bad])

## 每一句在各種螢幕上都放得進橫幅（橫幅最寬是畫面的七成，兩邊各留一點空，見 hud.gd），不會縮字或切掉
func _fits() -> void:
	var hud: Hud = bt.hud
	var wide: Array[String] = []
	var most := 0.0
	for size: Vector2i in SIZES:
		root.size = size
		await wait(3)
		for t in texts:
			var part: float = (hud._k.width(t, 10.6) + hud.P(44)) / (hud.get_viewport_rect().size.x * 0.7)
			most = maxf(most, part)
			if part > 1.0:
				wide.append("%s %s" % [size, t])
	say(wide.is_empty() and most > 0.2, "每一句在四種螢幕上都寫得下", "最長的用掉橫幅的 %d%%，放不下的 %s" % [roundi(most * 100.0), wide])

## 真的在戰場上打掉：建築、火砲、戰車、飛機、列車車廂，看橫幅和大字
func _really_kill() -> void:
	bt.combat.noted.connect(func(_at: Vector3, text: String, style: String):
		if style == "k":
			notes.append(text))
	var hud: Hud = bt.hud
	var me: Unit = bt.player
	for c: Array in [["radarstation", true, "雷達站 Radarstation　摧毀", "摧毀"], ["emp_pak40", true, "反戰車砲 PaK 40　摧毀　彈藥殉爆", "摧毀"], ["emp_pak40", false, "反戰車砲 PaK 40　失去戰力", "喪失戰鬥能力"],
			["mob_tm", true, "中戰車 Totenmesse　擊毀　彈藥殉爆", "擊毀"], ["fallbeil", true, "驅逐戰車 Fallbeil　擊毀　彈藥殉爆", "擊毀"], ["mob_tv", false, "彈著觀測機 Totenvogel　擊落", "擊落"], ["panzerlok", true, "裝甲機關車 Panzerlok　擊毀　彈藥殉爆", "擊毀"]]:
		var u: Unit = bt.spawn(c[0], me.pos.x, me.pos.z + 60.0, PI)
		bt.combat.units.append(u)
		await wait(2)
		hud._banner_hold = 0.0
		notes.clear()
		var n: int = hud.kills
		bt.combat.kill(u, c[1])
		await wait(2)
		say(hud._banner == c[2] and notes == [c[3]] and hud.kills == n + 1, "打掉 %s" % c[0], "橫幅「%s」、大字 %s" % [hud._banner, notes])
		bt.combat.wrecks.erase(u)
		u.queue_free()
		await wait(1)
	# 剛出現的任務訊息不會被它蓋掉
	hud.banner("作戰目標完成：測試")
	var v: Unit = bt.spawn("mob_tm", me.pos.x, me.pos.z + 60.0, PI)
	bt.combat.units.append(v)
	bt.combat.kill(v, true)
	await wait(1)
	say(hud._banner == "作戰目標完成：測試", "剛出現的任務訊息不會被擊毀的橫幅蓋掉", hud._banner)
