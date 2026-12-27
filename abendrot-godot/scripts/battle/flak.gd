class_name Flak
extends RefCounted
## 敵方防空砲打友軍支援機（battle/support.gd 每幀叫）。
## 照現實：一門砲同時只能顧一個目標，正在和座機交戰的那門就不會打飛機；砲塔要先轉過去、抬高砲口才開火；
## 朝飛機的前置點打，砲彈飛到了才算傷害。所以先把防空砲打掉，或是自己去纏住它，飛機都比較進得去。

## ［射程, 開火間隔, 傷害, 彈速］
const GUNS := {"flak88": [260.0, 2.2, 85.0, 240.0], "opel": [180.0, 0.42, 20.0, 200.0], "fv38": [150.0, 0.16, 7.0, 190.0], "q151": [140.0, 0.12, 4.0, 210.0]}
const TURN := 1.6                # 方向機每秒最多轉幾弧度
const AIM := 0.22                # 差多少弧度以內才開火

var combat: Combat
var fx: Fx
var _rounds: Array[Dictionary] = []      # 飛行中的砲彈：起點、落點、飛了多久、要飛多久、等級、傷害、打誰
var _wait := {}                  # 防空單位 → 下次開火還要多久

## 這門砲現在能不能打飛機
func ready(u: Unit) -> bool:
	if not u.alive or not GUNS.has(str(u.data.get("eid", ""))):
		return false
	var b := combat.ai.brain(u)
	if b == null or not Spec.armed(u, b.reserve):
		return false
	return not (b.squad.fighting and combat.player.alive and u.pos.distance_to(combat.player.pos) < float(b.spec.get("rng", 100.0)))

## 射程內的防空砲追著這架飛機打。plane 要有 hp；at 是位置、vel 是速度
func engage(plane: Object, at: Vector3, vel: Vector3, dt: float) -> void:
	for u in combat.units:
		if not ready(u):
			continue
		var g: Array = GUNS[str(u.data.eid)]
		var flat := Vector2(at.x - u.pos.x, at.z - u.pos.z).length()
		if flat > float(g[0]):
			continue
		var b := combat.ai.brain(u)
		var from := b.muzzle.global_position if b.muzzle else u.pos + Vector3(0, 2.5, 0)
		var time := from.distance_to(at) / float(g[3])
		var lead := at + vel * time
		u.wake()
		var want := atan2(lead.x - u.pos.x, lead.z - u.pos.z)
		u.aim_yaw = rotate_toward(u.aim_yaw, want, TURN * dt)
		u.pitch = move_toward(u.pitch, clampf(atan2(lead.y - from.y, flat), 0.0, 1.3), TURN * dt)
		_wait[u] = float(_wait.get(u, 0.0)) - dt
		if float(_wait[u]) > 0.0 or absf(angle_difference(u.aim_yaw, want)) > AIM:
			continue
		_wait[u] = float(g[1])
		var tier := Gunfire.tier(float(g[2]), float(g[2]) > 50.0)
		var miss := Vector3(randf_range(-6, 6), randf_range(-3, 3), randf_range(-6, 6))
		Gunfire.fire(fx, from, (lead - from).normalized(), tier)
		Gunfire.sound(from, tier)
		b.next_barrel()
		u.recoil = 0.6 if tier >= Gunfire.LIGHT else u.recoil
		_rounds.append({"from": from, "to": lead + miss, "t": 0.0, "time": time, "tier": tier, "dmg": float(g[2]), "at": plane})

## 飛行中的砲彈；飛到了就在飛機旁邊炸開
func step(dt: float) -> void:
	var keep: Array[Dictionary] = []
	for r in _rounds:
		r.t += dt
		var way: Vector3 = r.to - r.from
		var p: Vector3 = (r.from as Vector3).lerp(r.to, minf(1.0, r.t / r.time))
		if r.t < r.time:
			Gunfire.trace(fx, p, way.normalized(), way.length() / r.time * dt, dt, int(r.tier))
			keep.append(r)
			continue
		var big: bool = r.dmg > 50.0                 # 88 砲是一大團黑煙，小口徑是一小團灰煙
		fx.smoke(p, 3 if big else 1, 2.2 if big else 0.9, Color(0.15, 0.14, 0.13) if big else Color(0.5, 0.48, 0.42), 2.6 if big else 0.9)
		if big:
			fx.sparks(p, 6, Vector3.UP)
			Sound.i.boom(p, 0.5)
		if is_instance_valid(r.at):
			r.at.hp -= float(r.dmg)
	_rounds = keep
