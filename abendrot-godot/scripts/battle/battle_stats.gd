class_name BattleStats
extends RefCounted
## 這場作戰的數字，給戰後「數據報告」用（主人 2026-12-26：打完截圖就能照數字調難度）。只收集，不影響任何規則。
## combat.gd 記傷害與停擺、shots.gd 與 rockets.gd 記開火與命中、battle.gd 記目標完成時間；幀數在 frame_log.gd；顯示在 ui/debrief_page.gd。
## 「中」＝打在還能動的敵人身上（含跳彈與沒打穿的）；打到殘骸、房屋、地面不算。

var guns := {}                   # 座機的武器 → [開幾發, 中幾發, 跳彈幾發, 造成多少傷害, 被擋下幾發（未擊穿與無法擊穿）]
var taken := {}                  # 傷害來源 → [受傷幾次, 一共多少傷害]
var last := ""                   # 最近一次打中座機的來源；座機被擊毀時就是致命一擊
var stalls := 0                  # 手臂或腿停擺幾次
var hull_low := 1.0              # 車體耐久最低剩幾成
var goals := []                  # [[作戰目標, 第幾秒完成], …]

## 敵方單位在報告上的名稱；沒有發射單位的是遠方打來的
static func name_of(by: Unit) -> String:
	return str(by.data.get("name", "不明")) if by else "不明"

func _gun(name: String) -> Array:
	if not guns.has(name):
		guns[name] = [0, 0, 0, 0.0, 0]
	return guns[name]

func fired(gun: String) -> void:
	_gun(gun)[0] += 1

## result＝這一發的結果（battle/pierce.gd）
func landed(gun: String, result := Pierce.THROUGH) -> void:
	_gun(gun)[1] += 1
	if result == Pierce.GLANCE:
		_gun(gun)[2] += 1
	elif result != Pierce.THROUGH:
		_gun(gun)[4] += 1

func dealt(gun: String, damage: float) -> void:
	_gun(gun)[3] += damage

func hit_by(src: String) -> void:
	last = src if src != "" else "不明"

func took(src: String, damage: float) -> void:
	hit_by(src)
	if not taken.has(last):
		taken[last] = [0, 0.0]
	taken[last][0] += 1
	taken[last][1] += damage

## 整理成報告（可以直接存成 JSON）。傷害四捨五入，武器照開火數、來源照傷害由多到少
func report(battle: Node) -> Dictionary:
	var g := []
	for name: String in guns:
		var v: Array = guns[name]
		g.append([name, v[0], v[1], v[2], roundi(v[3]), v[4]])
	g.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	var t := []
	for name: String in taken:
		t.append([name, taken[name][0], roundi(taken[name][1])])
	t.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	var calls := []
	for k: String in Support.KINDS:
		var n: int = int(Support.KINDS[k].quota) - int(battle.support.left[k])
		if n > 0:
			calls.append([str(Support.KINDS[k].n), n])
	return {"guns": g, "taken": t, "killer": "" if battle.player.alive else last, "stalls": stalls, "hull_low": hull_low, "goals": goals.duplicate(true),
		"repairs": battle.pilot.repair.finished, "spares": battle.pilot.repair.used, "support": calls, "fps": battle.frames_log.report()}
