class_name LineOfFire
extends RefCounted
## 射線有沒有被擋住：照鎖定射擊真正會飛的彈道（Arsenal.launch 的仰角加下墜）一段一段檢查，看砲彈飛到目標以前會不會先撞到東西。
## 準星的「被擋住」提示用（主人 2026-12-25 同意加）。判斷要和 battle/shots.gd 的飛行一致，那邊改了這裡也要改。

const STEP := 0.05               # 每段飛幾秒（主砲約 3 公尺、機砲約 4 公尺）
const NEAR := 1.2                # 離瞄準點這麼近就算飛到了：貼地的目標旁邊本來就是土

## 從 from 以 speed 打 to，會先撞到東西就回傳撞到的位置，打得到就回傳 INF。
## 打到目標自己或別台還活著的敵人都不算被擋住；場景物件、地面、殘骸才算。
static func blocked_at(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, speed: float, target: Unit, own: Array[RID]) -> Vector3:
	var p := from
	var v := Arsenal.launch(from, to, speed) * speed
	var total := from.distance_to(to)
	while from.distance_to(p) < total - NEAR:
		var q := p + v * STEP
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, q, Gfx.HIT_UNIT | Gfx.HIT_PROP, own))
		if not hit.is_empty():
			var body: Object = hit.collider
			if body.has_meta("part"):
				var u: Unit = (body.get_meta("part") as Part).unit
				if u == target or u.alive:
					return Vector3.INF
			return hit.position
		for k: float in [0.5, 1.0]:
			var g := p.lerp(q, k)
			if from.distance_to(g) < total - NEAR and g.y < Gfx.height(g.x, g.z):
				return Vector3(g.x, Gfx.height(g.x, g.z), g.z)
		p = q
		v.y -= Arsenal.GRAVITY * STEP
	return Vector3.INF
