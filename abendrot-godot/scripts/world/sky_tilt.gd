class_name SkyTilt
extends RefCounted
## 鎖定敵機時鏡頭自動抬高，打完再回到原本的角度（主人 2026-12-29：「可以 然後要平滑的過渡」）。world/camera_rig.gd 每幀用。
## 平常的視角往下看，敵機飛在樹頂上方就會跑出畫面上緣，挨打卻看不到是誰。
## 規則：
##   只動上下，不動左右（鏡頭不跟鎖定轉是主人定案的）；敵機不在鏡頭前方就不動。
##   只抬到敵機剛好進畫面為止，而且座機一直留在畫面內。本來就看得到就不動。
##   照玩家自己往上拖的同一種鏡位走，不另外發明角度。玩家在這段期間自己上下拖，就停在那裡交給玩家，換目標或打完才歸還。
##   目標沒了先停 LINGER 秒（看得到它掉下去；馬上換鎖下一架也不會一上一下），再慢慢回去。
## 平滑：目標鏡位和玩家原本的鏡位差多少（位置、方向），先緩一次再用臨界阻尼的彈簧跟過去。起步慢慢加速、停下慢慢減速，不會衝過頭來回晃。
## 不能直接平滑「俯角修正」這個數字：俯角壓到最低之後鏡位換一種算法，數字平滑、畫面卻會在那裡頓一下。

const TOP := 0.5                 # 敵機最高只能在畫面的這個高度（0＝正中間，1＝上緣）；上面留給羅盤、警告文字與敵人螢幕
const FEET := -0.8               # 座機的中心最低只能到這裡
const PULL := 4.0                # 快慢：約 1.6 秒走完 95%
const LINGER := 1.0
const TAKE := 30.0               # 手指上下拖超過這麼多，才算玩家要自己來（左右轉的時候難免帶到一點上下）
const FORGET := 15.0             # 每秒忘掉多少
const LOWEST := -1.6             # 俯角修正最多到哪裡（和手動拖一樣）

## 會慢慢跟上目標值的向量
class Ease:
	var now := Vector3.ZERO
	var _soft := Vector3.ZERO    # 緩過一次的目標值
	var _rate := Vector3.ZERO
	func step(want: Vector3, dt: float) -> void:
		var fade := exp(-PULL * dt)      # 照精確解走一步，幀數低也不會抖
		_soft = want + (_soft - want) * fade
		var off := now - _soft
		var push := _rate + PULL * off
		now = _soft + (off + push * dt) * fade
		_rate = (_rate - PULL * push * dt) * fade
	func still() -> bool:
		return now.length() < 0.002 and _rate.length() < 0.002
	func stop() -> void:
		now = Vector3.ZERO
		_soft = Vector3.ZERO
		_rate = Vector3.ZERO

var foe: Unit                    # 現在鎖定的敵機；鎖地面目標、自由瞄準時是空的（battle/player_control.gd 給）
var want := 0.0                  # 要多抬多少，加在玩家的俯角修正上（0 或負的）
var _shift := Ease.new()         # 鏡頭位置差多少（以鏡頭朝向的左右、上下、前後算，轉動視角時跟著轉）
var _turn := Ease.new()          # 方向差多少（旋轉向量）
var _left := 0.0                 # 目標沒了還要停幾秒
var _last := 0                   # 上一架的編號
var _dragged := 0.0              # 最近上下拖了多少（放著會慢慢歸零）
var _held := 0.0                 # 開始拖的時候抬了多少
var _hands_off := false          # 玩家自己拖過了：這一架不再自動調

func idle() -> bool:
	return want == 0.0 and _shift.now == Vector3.ZERO and _turn.now == Vector3.ZERO

## 這一幀鏡頭在哪裡、朝哪裡看。pose＝給俯角修正，回傳照舊的鏡位；wide＝畫面的寬高比
func look(dt: float, pitch_off: float, orbit: float, me: Unit, pose: Callable, fov: float, wide: float) -> Transform3D:
	_decide(dt, pitch_off, me, pose, tan(deg_to_rad(fov) / 2.0), wide)
	var base: Transform3D = pose.call(pitch_off)
	if idle():
		return base
	var goal := base if want == 0.0 else pose.call(maxf(pitch_off + want, LOWEST)) as Transform3D
	var facing := Basis(Vector3.UP, orbit)
	var q := (base.basis.inverse() * goal.basis).get_rotation_quaternion()
	_shift.step(facing.inverse() * (goal.origin - base.origin), dt)
	_turn.step(q.get_axis() * q.get_angle() if q.get_angle() > 0.00001 else Vector3.ZERO, dt)
	if want == 0.0 and _shift.still() and _turn.still():
		_shift.stop()
		_turn.stop()
		return base
	var at := base.origin + facing * _shift.now
	at.y = maxf(at.y, Gfx.height(at.x, at.z) + 1.2)
	var angle := _turn.now.length()
	return Transform3D(base.basis * Basis(_turn.now / angle, angle) if angle > 0.00001 else base.basis, at)

func _decide(dt: float, pitch_off: float, me: Unit, pose: Callable, half: float, wide: float) -> void:
	var on := is_instance_valid(foe)
	if on and foe.get_instance_id() != _last:
		_last = foe.get_instance_id()
		_hands_off = false
		_dragged = 0.0
	if not _hands_off:
		_dragged = move_toward(_dragged, 0.0, FORGET * dt)
	if on and not _hands_off:
		var at := foe.pos + Vector3(0, foe.body_height(), 0)
		var side := _on_screen(pose.call(maxf(pitch_off + want, LOWEST)), at, half)
		on = side.z > 0.0 and absf(side.x) < wide * (1.4 if _left > 0.0 else 1.05)
		if on:
			want = _find(pitch_off, me.pos + Vector3(0, 2.0, 0), at, pose, half)
			_left = LINGER
	if not on:
		_left -= dt
		if _left <= 0.0:
			want = 0.0
			_last = 0

## 玩家自己上下拖
func drag(y: float) -> void:
	if want == 0.0 or _hands_off:
		return
	if _dragged == 0.0:
		_held = want
	_dragged += y
	if absf(_dragged) > TAKE:        # 確定是玩家要自己來：剛才自動抵消掉的還給玩家，拖多少就算多少
		_hands_off = true
		want = _held

## 最少要多抬多少，敵機才會在畫面裡；到了座機快出畫面就不再抬
func _find(pitch_off: float, me: Vector3, at: Vector3, pose: Callable, half: float) -> float:
	if _on_screen(pose.call(pitch_off), at, half).y <= TOP:
		return 0.0
	var a := pitch_off               # 還不夠
	var b := minf(LOWEST, pitch_off)
	for i in 9:
		var m := (a + b) / 2.0
		var xf: Transform3D = pose.call(m)
		if _on_screen(xf, at, half).y <= TOP or _on_screen(xf, me, half).y < FEET:
			b = m
		else:
			a = m
	return a - pitch_off

## 在畫面哪裡：x、y 以畫面半高為 1，z＝離鏡頭多遠（負的＝在後面）
static func _on_screen(cam: Transform3D, at: Vector3, half: float) -> Vector3:
	var p := cam.affine_inverse() * at
	var far := maxf(-p.z, 0.1)
	return Vector3(p.x / far / half, p.y / far / half, -p.z)
