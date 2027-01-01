class_name RuinSound
extends RefCounted
## 一棟大型建築倒塌的聲音，跟著 fx/collapse.gd 的磚石走：牆在歪、在往下坐時是低低的磨動，每一批砸到地上就響一聲，全部停下來就收。
## 用的都是主人選定的石頭滾落聲（pd_6；磨動用的循環 grind 是從同一段錄音剪的）。2026-12-28 另外剪了三組真的石頭倒塌錄音來比較，主人仍選這一個。
## 整個炸掉的（油庫、導彈井、彈藥掩體）不一樣：碎塊是一起飛上去、一起掉下來，落石聲整段只播一次（主人 2026-12-29：「主要是落石的聲音重複了 應該播放一個落石聲音就好了」）。
## 不可以拿腳步聲墊低音：聽起來像有人在走路（主人 2026-12-28：「為什麼都會有走路的聲音」）。
## 以前一被打中就從頭播到完（2 秒），教堂 3 秒多才砸到地上，那時已經沒聲音了（主人 2026-12-28：「確保動畫跟音效是同步的　倒塌建築那些也是」）。

const GAP := 0.15                    # 兩聲之間至少隔幾秒，才不會糊成一片；太久的話落地了還要等，就對不上
const RUSH := 0.07                   # 和上一聲差不多重、或更重的，隔這麼久就能響
const HEAVY := 3.0                   # 比上一聲重這麼多倍的當場就響，不等：哨塔整段塔身砸地，剛好前一刻先掉了一小塊，以前就被擋住，又和後面那批併成一聲
const FIRST := 0.006                 # 累積落地的磚石占整棟這麼多才響一聲
const GAIN := 1.5                    # 整體音量：和主人 2026-12-29 在工作台選的那一版一樣大聲
const SHOWER := 0.05                 # 只播一次的：落地累積到這麼多才開始，不會被最先掉下來的一小塊提早觸發
const BREATH := 0.45                 # 只播一次的：最後一處炸開之後，最久這麼多秒就要接上落石聲，中間不能沒聲音
const POUR := 0.3                    # 只播一次的：剛落地的碎塊，這麼多秒之內都算「正在落」
const FULL := 0.5                    # 「正在落」的占整棟這麼多，就開到最大聲
const AIRBORNE := 0.3                # 只播一次的：碎塊還在空中、沒有東西落地時的音量占多少
const LIFT := 0.6                    # 只播一次的：錄音自己越後面越小聲，放過 WANE 秒之後每秒補回這麼多。不補的話，主體晚一點才砸地的那幾次，開到最大也蓋不過前面的零星碎塊，聽起來整體早 0.3 秒
const WANE := 0.4
const RISE := 3.0                    # 音量每秒最多變多少
const SPEED := 4.0                   # 整棟平均每秒動這麼多公尺，磨動聲就開到最大

var _mass := 1.0                     # 整棟的磚石總量
var _hit := 0.0                      # 還沒響的落地量
var _wait := 0.0
var _last := 0.0                     # 上一聲占整棟多少
var _id := 0
var _takes: Array[Vector2i] = []
var _done := false
var _pace := 0.0                     # 大於 0＝整段只播一次，用這麼快的速度放：碎塊掉得越久放得越慢，2.4 秒的錄音才蓋得滿
var _level := 0.25                   # 只播一次的：現在多大聲（0～1）。先掉下來的零星幾塊小聲，大片落地時最大聲，之後跟著還在動的碎塊變小
var _pour := 0.0                     # 只播一次的：剛落地的碎塊占整棟多少
var _ran := 0.0                      # 只播一次的：錄音放到第幾秒
var _calm := INF                     # 只播一次的：再過幾秒一定要接上落石聲

func _init(mass: float, pace := 0.0) -> void:
	_mass = maxf(mass, 0.001)
	_pace = pace
	_id = get_instance_id()

## 被打中的那一刻：牆面炸開一口，短短一聲（之後就看磚石怎麼掉）。loud＝多響：碉堡同時有彈藥殉爆的爆炸聲，這一聲要小，不然開頭會比屋頂砸下來還響
func start(at: Vector3, loud := 0.6) -> void:
	var take := Sound.i.play("pd_6", loud, 1.0, at)
	Sound.i.fade(take, 0.5, 0.3)
	_wait = 0.15

## 最後一處炸開了
func last_bang() -> void:
	_calm = BREATH

## 有一塊用 speed（每秒幾公尺）砸到地上：越重、掉得越快越響
func land(mass: float, speed: float) -> void:
	_hit += mass * clampf(speed / 5.0, 0.3, 8.0)

## 每幀呼叫。moving＝這一幀還在動的磚石：重量乘速度的總和
func step(at: Vector3, moving: float, dt: float) -> void:
	if _pace > 0.0:
		_calm -= dt
		if _takes.is_empty() and (_hit / _mass > SHOWER or _calm < 0.0):
			_takes.append(Sound.i.play("pd_6", GAIN * _level, _pace, at))
		elif not _takes.is_empty():      # 音量跟著落地的碎塊走。以前跟著「還在動的」：碎塊在空中飛的時候動得最快，還沒落地就最大聲
			_pour = _pour * exp(-dt / POUR) + _hit / _mass
			_hit = 0.0
			var falling := sqrt(clampf(moving / _mass / SPEED, 0.0, 1.0))
			_level = move_toward(_level, clampf(sqrt(_pour / FULL), AIRBORNE * falling, minf(1.0, 1.6 * falling)), RISE * dt)
			_ran += dt * _pace
			Sound.i.level(_takes[0], GAIN * _level * (1.0 + LIFT * maxf(0.0, _ran - WANE)), at)
		return
	_wait -= dt
	var k := pow(clampf(moving / _mass / SPEED, 0.0, 1.0), 0.42)      # 用開根號的話，最後一兩塊還在滑時磨動聲小到像斷掉
	if k > 0.02:
		Sound.i.engine(_id, "grind", GAIN * k, lerpf(0.8, 1.0, k), at, dt)
	var part := _hit / _mass
	if part > FIRST and (_wait <= 0.0 or (_wait <= GAP - RUSH and part > _last * 0.9) or part > _last * HEAVY):
		_hit = 0.0
		_last = part
		_wait = GAP
		var big := clampf(1.61 * pow(part, 0.6), 0.15, 1.4)         # 一次落地的占整棟多少：越多越響、越低沉。差距要夠大，先掉的零星幾塊才不會和主體砸地一樣響；聽到的能量是音量的平方，所以不能照比例放大，不然最重的那一批會蓋過其他的
		var take := Sound.i.play("pd_6", big * GAIN, lerpf(1.1, 0.9, minf(big, 1.0)), at)
		Sound.i.fade(take, 0.9, 0.2)                        # 落地之後滾幾下就停，不讓前一批的尾巴蓋住後一批
		_takes.append(take)

## 全部停下來了：剩下的尾音跟著收
func finish() -> void:
	if _done:
		return
	_done = true
	for t in _takes:
		Sound.i.fade(t, 0.5)
