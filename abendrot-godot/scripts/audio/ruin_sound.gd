class_name RuinSound
extends RefCounted
## 一棟大型建築倒塌的聲音，跟著 fx/collapse.gd 的磚石走：牆在歪、在往下坐時是低低的磨動，一大批砸到地上的那一刻才重重響一聲，全部停下來就收。
## 用的都是主人選定的石頭滾落聲（pd_6；磨動用的循環 grind 是從同一段錄音剪的）。
## 以前一被打中就從頭播到完（2 秒），教堂 3 秒多才砸到地上，那時已經沒聲音了（主人 2026-12-28：「確保動畫跟音效是同步的　倒塌建築那些也是」）。

const GAP := 0.3                     # 兩聲之間至少隔幾秒，才不會糊成一片
const RUSH := 0.1                    # 比上一聲重很多的不用等那麼久，砸到地上就要響
const FIRST := 0.006                 # 累積落地的磚石占整棟這麼多才響一聲
const SPEED := 4.0                   # 整棟平均每秒動這麼多公尺，磨動聲就開到最大

var _mass := 1.0                     # 整棟的磚石總量
var _hit := 0.0                      # 還沒響的落地量
var _wait := 0.0
var _last := 0.0                     # 上一聲占整棟多少
var _id := 0
var _takes: Array[Vector2i] = []
var _done := false

func _init(mass: float) -> void:
	_mass = maxf(mass, 0.001)
	_id = get_instance_id()

## 被打中的那一刻：牆面炸開一口，短短一聲（之後就看磚石怎麼掉）
func start(at: Vector3) -> void:
	var take := Sound.i.play("pd_6", 0.6, 1.0, at)
	Sound.i.fade(take, 0.5, 0.3)
	_wait = 0.15

## 有一塊用 speed（每秒幾公尺）砸到地上：越重、掉得越快越響
func land(mass: float, speed: float) -> void:
	_hit += mass * clampf(speed / 5.0, 0.3, 8.0)

## 每幀呼叫。moving＝這一幀還在動的磚石：重量乘速度的總和
func step(at: Vector3, moving: float, dt: float) -> void:
	_wait -= dt
	var k := sqrt(clampf(moving / _mass / SPEED, 0.0, 1.0))
	if k > 0.02:
		Sound.i.engine(_id, "grind", 1.1 * k, lerpf(0.8, 1.0, k), at, dt)
	var part := _hit / _mass
	if part > FIRST and (_wait <= 0.0 or (_wait <= GAP - RUSH and part > _last * 1.5)):
		_hit = 0.0
		_last = part
		_wait = GAP
		var big := clampf(pow(part * 2.2, 0.9), 0.18, 1.4)      # 一次落地的占整棟多少：越多越響、越低沉
		var take := Sound.i.play("pd_6", big, lerpf(1.1, 0.8, minf(big, 1.0)), at)
		Sound.i.fade(take, 0.8, 0.15)                       # 落地之後幾塊滾幾下就停，不讓前一批的尾巴蓋住後一批
		_takes.append(take)
		Sound.i.step(at, 0.4 + 1.6 * big)

## 全部停下來了：剩下的尾音跟著收
func finish() -> void:
	if _done:
		return
	_done = true
	for t in _takes:
		Sound.i.fade(t, 0.5)
