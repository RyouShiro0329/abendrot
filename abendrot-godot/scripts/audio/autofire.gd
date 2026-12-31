class_name AutoFire
extends RefCounted
## 連發武器（座機的旋轉機砲、敵方機槍）的聲音跟著畫面上的每一發走：打幾發響幾發，停火就收。
## 以前一段錄音播了就放到完，放開按鍵後還會自己多響半秒，和槍口火光對不上（主人 2026-12-28：「確保動畫跟音效是同步的」）。

const OWN := {                       # 座機三型：名稱 → [一段錄音是幾發, 錄音裡兩發隔幾秒]（tools/sound/mix_effects.py 照這個排）
	"mgP": [4, 0.07], "mgPf": [6, 0.045], "mgPh": [2, 0.125],
}
const LOUD := {"mgP": 0.95, "mgPf": 0.885, "mgPh": 1.19}      # 座機三型各開多大。以前一律 0.72，連射時比戰場音樂還小 2 分貝，被音樂蓋掉（主人 2026-12-31：「座機的機槍聲音太小了」）；現在和音樂差不多大（主人選的甲），重型的錄音本來就小聲，開比較多
const FOE := 0.38                    # 敵方 MG 42 射速太快，畫面只畫得出一部分曳光，不能一發對一聲：開火期間每隔這麼久接一段
const FOE_STOP := 0.22               # 敵方這麼久沒再開火就算停了（畫面上兩發最多隔 0.15 秒）
const CUT := 0.1                     # 停火後幾秒內收掉
const ECHO := 0.25                   # 這一段剛好整段打完的，餘音留這麼久

class Gun:
	var last := 0.0                  # 上一發是什麼時候
	var stop := 0.0                  # 超過這麼久沒有下一發就是停火
	var left := 0                    # 這段錄音裡還有幾發沒打出去
	var since := 0.0                 # 這一段從什麼時候開始播
	var takes: Array[Vector2i] = []  # 正在播的（Sound.fade 用）

var _guns := {}                      # 哪一把 → Gun

## 座機打出一發。cd＝這一型原本幾秒一發，slow＝打壞之後慢幾倍（錄音跟著放慢，才對得上砲管轉的速度）
func own(at: Vector3, cd: float, slow: float, now: float) -> void:
	var kind := "mgPf" if cd < 0.06 else ("mgPh" if cd > 0.1 else "mgP")
	var g := _gun("own", now)
	g.stop = cd * slow + 0.045       # 加一幀半：手機每秒 30 幀，每一發的間隔會差到一幀
	if g.left <= 0:
		g.left = OWN[kind][0]
		_keep(g, Sound.i.play(kind, LOUD[kind], 1.0 / slow, at))
	g.left -= 1

## 敵方機槍打出一發：同一處的算同一把
func foe(at: Vector3, now: float) -> void:
	var g := _gun(Vector2i(roundi(at.x / 3.0), roundi(at.z / 3.0)), now)
	g.stop = FOE_STOP
	g.left = 1
	if now - g.since >= FOE:
		g.since = now
		_keep(g, Sound.i.play("mgE", 0.36, 1.0, at))

func _gun(key: Variant, now: float) -> Gun:
	if not _guns.has(key):
		_guns[key] = Gun.new()
		_guns[key].since = -9.0
	_guns[key].last = now
	return _guns[key]

func _keep(g: Gun, take: Vector2i) -> void:
	g.takes.append(take)
	if g.takes.size() > 3:
		g.takes.pop_front()

## 每幀：停火的收掉
func step(now: float) -> void:
	for key: Variant in _guns.keys():
		var g: Gun = _guns[key]
		if now - g.last < g.stop:
			continue
		for t in g.takes:
			Sound.i.fade(t, CUT if g.left > 0 else ECHO)
		_guns.erase(key)
