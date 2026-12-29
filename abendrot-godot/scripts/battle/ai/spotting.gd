class_name Spotting
extends RefCounted
## 彈著觀測（主人 2026-12-29：「被敵人發現就是會被通報…原本的通報砲兵飛機改為彈著觀測機 就是會讓砲兵打得更準 普通通報就沒有」）。
## 普通通報：任何敵人發現座機就算（contact.gd）。所有砲兵都會打，包括列車砲，但是座標有誤差、不抓提前量、隔比較久才打一發。
## 彈著觀測：報死鳥、列車砲的偵察機、報喪人升到頂的雲梯、前沿觀測所，看著砲彈落在哪裡一路修正。座標準、會抓提前量、照正常的間隔打。
##   把觀測的打掉、或躲到它看不見的地方，砲擊不會停，只會變回普通通報的打法。
## 砲自己看得到座機也算準的（gunnery.gd）。海岸砲另外要有射擊指揮所（coast_battery.gd）。

const VAGUE := 1.2                # 普通通報的座標最多差多少：爆風半徑的幾倍。實測站著不動，每一發的平均傷害剩彈著觀測的一半（44～55%）
const SLOW := 1.5                 # 普通通報時，裝填與齊射的間隔乘幾倍
const HOLD := 0.7                 # 看一眼算數多久：大家都是每半秒看一次
const POSTS := {"ost": [150.0, "sch"], "fcp": [700.0, "rf"]}      # 觀測用的固定設施：看多遠、用哪個部位看

var ai: EnemyAI
var _last := -1e9                 # 最近一次有觀測單位看著座機
var _directed := -1e9             # 最近一次射擊指揮所看得到座機
var _tick := 0.0

## by 正在觀測彈著（看得到座機的時候一直叫）。text＝怎麼告訴玩家；停了一陣子之後再開始，才會再說一次
func watch(by: Unit, text: String) -> void:
	var again := ai.now() - _last > Contact.LOST
	_last = ai.now()
	ai.contact.seen(by)
	if again:
		ai.combat.noted.emit(by.pos + Vector3(0, 4, 0), "彈著觀測中", "r")
		ai.combat.announced.emit(text + "　砲擊變準")
		Sound.i.alert("radio", 0.4)
		Morse.report(Morse.SPOT, Morse.who(by), ai.combat.player.pos, ai.brain(by).squad.name, Contact.REPORT_AFTER)

## 現在有沒有人在觀測彈著
func on() -> bool:
	return ai.now() - _last < HOLD

## 射擊指揮所現在看不看得到座機
func directed() -> bool:
	return ai.now() - _directed < HOLD

func tick(dt: float) -> void:
	_tick -= dt
	if _tick > 0.0:
		return
	_tick = 0.5
	if ai.is_safe():
		return
	var ost := _post("ost")
	if ost:
		watch(ost, "前沿觀測所正在觀測彈著")
	var fcp := _post("fcp")
	if fcp:
		_directed = ai.now()
		ai.contact.seen(fcp)

func stop() -> void:
	_last = -1e9
	_directed = -1e9

## 看得到座機的那一座設施，沒有就是 null
func _post(eid: String) -> Unit:
	var me := ai.combat.player
	for u in ai.combat.units:
		var b := ai.brain(u)
		if not u.alive or str(u.data.get("eid", "")) != eid or b == null or not Spec.armed(u, b.reserve) or u.pos.distance_to(me.pos) > float(POSTS[eid][0]):
			continue
		var eye: Part = u.parts.get(POSTS[eid][1])
		if eye and ai.line_of_sight(eye.center(), me.hull().center()):
			return u
	return null

## 普通通報這一次的座標偏到哪裡（爆風半徑 radius 公尺的砲）。roll 是先抽好的：一輪齊射共用一個，砲才轉得過去
static func error(roll: Vector2, radius: float) -> Vector2:
	return roll * radius * VAGUE

static func roll() -> Vector2:
	return Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.0)
