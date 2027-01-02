extends SceneTree
## 戰場按鍵有沒有互相壓到（主人：介面「不要被其他的按鈕擋住」）。純計算，不開畫面，幾秒跑完。
## 用法：godot --headless --path . -s tests/hud-layout.gd
## 每一種螢幕比例 × 每一種按鍵配置（四種現成的，加上把它們載入成自訂配置）× 每一種時刻（受傷、有煙幕、自由瞄準、瞄準鏡、支援機在天上…）都排一次版，
## 檢查：鍵和鍵、鍵和兩張受損圖（含敵人命中螢幕下面那一行字）、鍵和圓儀表都不能重疊，也不能超出畫面。

const SCREENS := [Vector2(1600, 720), Vector2(1280, 720), Vector2(2400, 1080), Vector2(1024, 768), Vector2(2560, 1200), Vector2(800, 360), Vector2(2340, 1080)]
const ALWAYS := ["repair", "smoke", "charge", "reload"]      # 座機活著就一直都在的鍵：每一種時刻都要再加上它們排一次
const MOMENTS := {"平常": ["set"], "受傷": ["set", "repair", "smoke"], "拿著物資": ["set", "repair", "smoke", "store"], "支援機在天上": ["set", "repair", "smoke", "fly"],
	"自由瞄準": ["set", "repair", "smoke", "shoulder", "scope"], "瞄準鏡": ["set", "repair", "smoke", "scope", "rng_up"], "瞄準鏡又有支援機": ["set", "repair", "smoke", "store", "fly", "scope", "rng_up"], "自由瞄準又有支援機": ["set", "repair", "smoke", "store", "fly", "shoulder", "scope"],
	"展開目標清單": ["repair", "smoke", "charge"],
	"站在工事旁邊": ["set", "charge"], "工事旁邊、受傷、有煙幕": ["set", "repair", "smoke", "charge"], "爆破加自由瞄準": ["set", "repair", "smoke", "charge", "shoulder", "scope"], "全部的鍵都在": ["set", "repair", "smoke", "charge", "store", "fly", "scope", "rng_up"]}

func _init() -> void:
	var bad := {}
	var n := 0
	for s: Vector2 in SCREENS:
		for which in 7:
			for i in MOMENTS.size() * 2:
				var moment: String = MOMENTS.keys()[i / 2]
				var extra: Array = MOMENTS[moment]
				if i % 2:
					extra = extra + ALWAYS.filter(func(k: String) -> bool: return not extra.has(k))
				var l := HudLayout.new()
				if which < 4:
					l.battle(s, extra, which, {})
				else:
					l.battle(s, extra, 4, HudLayout.as_custom(s, which - 3))
				n += 1
				for t: String in _check(l, s, moment):
					var key := "%s：%s" % [["雙指", "三指", "四指", "左撇子", "自訂＝三指", "自訂＝四指", "自訂＝左撇子"][which], t]
					if not bad.has(key):
						bad[key] = "%s（%d×%d）" % [moment, s.x, s.y]
	for k: String in bad:
		print("按鍵重疊 失敗　%s　%s" % [k, bad[k]])
	print("按鍵重疊 %s" % ("全部通過（%d 種排法）" % n if bad.is_empty() else "有 %d 種重疊" % bad.size()))
	quit(0 if bad.is_empty() else 1)

func _check(l: HudLayout, s: Vector2, moment: String) -> Array[String]:
	var out: Array[String] = []
	var things := {}
	for name: String in l.buttons:
		var r: Rect2 = l.buttons[name]
		if r.size.x > 0.0:
			things[name] = [r, HudLayout.ROUND.has(name) or name.begins_with("arm")]
			if r.position.x < -1.0 or r.position.y < -1.0 or r.end.x > s.x + 1.0 or r.end.y > s.y + 1.0:
				out.append(name + " 超出畫面")
	var foe := l.foe_rect
	foe.size.y += l.p(18)
	things["敵人命中螢幕"] = [foe, false]
	things["座機受損圖"] = [l.self_rect.grow(-l.p(4)), false]
	for i in l.gauges.size():
		things["儀表%d" % (i + 1)] = [l.gauges[i], true]
	if moment == "展開目標清單":
		things["目標清單"] = [l.goals(s, 7), false]
	var names := things.keys()
	for i in names.size():
		for j in range(i + 1, names.size()):
			if _touching(things[names[i]], things[names[j]], l.p(1.5)):
				out.append("%s 壓到 %s" % [names[i], names[j]])
	return out

## 圓鍵照圓形算（方框的角碰到不算），容許 slack 以內的貼邊
func _touching(a: Array, b: Array, slack: float) -> bool:
	var ra: Rect2 = a[0]
	var rb: Rect2 = b[0]
	if a[1] and b[1]:
		return ra.get_center().distance_to(rb.get_center()) < (ra.size.x + rb.size.x) / 2.0 - slack
	if a[1] or b[1]:
		var c := ra if a[1] else rb
		var q := rb if a[1] else ra
		var m := c.get_center()
		return m.distance_to(m.clamp(q.position, q.end)) < c.size.x / 2.0 - slack
	var both := ra.intersection(rb)
	return both.size.x > slack and both.size.y > slack
