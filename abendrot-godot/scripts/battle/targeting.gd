class_name Targeting
extends RefCounted
## 鎖定目標與部位選擇（照舊版）：自動鎖定預設開啟，可以解除；鎖定後可以換目標、換要打的部位。
## 直接點畫面上的敵人（player_control.gd 的 tap）150 公尺內都能鎖，鎖住之後跑出 170 公尺才放掉（主人 2026-12-26）。
## 其他方式鎖的：目標跑出 140 公尺、被擊毀、失去戰力、起火等著殉爆或正在墜落，就馬上換下一個（主人 2026-12-26；舊版會在殘骸上停 1.8 秒）；附近沒有別的敵人就放掉鎖定。
## 自動找的候選是 100 公尺內、正在交戰或 70 公尺內的敵人；自己按鍵換目標、重新鎖定時 120 公尺內都算。優先選砲口方向上最近的。
## 自由瞄準在 player_control.gd 與 world/camera_rig.gd；第一人稱舊版已拿掉，不搬。

const PICK := 150.0              # 直接點敵人最遠鎖多遠
const KEEP := 140.0              # 鎖住之後超過這個距離就放掉
const KEEP_PICKED := 170.0       # 自己點的多留 20 公尺，才不會走兩步就掉

var combat: Combat
var ai: EnemyAI
var auto := true                 # 自動鎖定
var foe: Unit
var part_key := "hull"
var _picked: Unit                # 自己點的那一台

## manual＝玩家自己按的
func _candidates(player: Unit, facing: float, manual := false) -> Array[Unit]:
	var list: Array[Unit] = []
	for u in combat.units:
		var d := u.pos.distance_to(player.pos)
		var b := ai.brain(u) if ai else null
		if u.in_fight() and (d < 120.0 if manual else d < 100.0 and ((b and b.squad.fighting) or d < 70.0)):
			list.append(u)
	list.sort_custom(func(a: Unit, b: Unit): return _score(a, player, facing) < _score(b, player, facing))
	return list

func _score(u: Unit, player: Unit, facing: float) -> float:
	var to := u.pos - player.pos
	var off := absf(angle_difference(facing, atan2(to.x, to.z)))
	return off * 90.0 + to.length() * 0.35 + (400.0 if off > 0.75 else 0.0)   # 舊版 aimScore：優先鏡頭正前方

## 每幀呼叫。force＝一定重新找
func update(player: Unit, facing: float, force := false) -> void:
	var lost := foe == null or not is_instance_valid(foe) or not foe.in_fight() or foe.pos.distance_to(player.pos) >= (KEEP_PICKED if foe == _picked else KEEP)
	if not auto:
		if lost:
			foe = null
			part_key = "hull"
		return
	if not force and not lost:
		_fix_part()
		return
	var list := _candidates(player, facing, force)
	foe = list[0] if not list.is_empty() else null
	part_key = "hull"
	_fix_part()

## 玩家直接點了這一台的這個部位
func pick(u: Unit, key: String) -> void:
	foe = u
	_picked = u
	part_key = key
	_fix_part()

## 換下一個目標
func next_foe(player: Unit, facing: float) -> void:
	var list := _candidates(player, facing, true)
	if list.is_empty():
		foe = null
		return
	foe = list[(list.find(foe) + 1) % list.size()]
	part_key = "hull"
	_fix_part()

## 換下一個還在的部位
func next_part() -> void:
	if foe == null:
		return
	var keys := _alive_keys()
	if keys.is_empty():
		return
	part_key = keys[(keys.find(part_key) + 1) % keys.size()]

func toggle_auto(player: Unit, facing: float) -> void:
	auto = not auto and foe == null        # 自動鎖定關著、但自己點了目標時，這顆鍵是「解除鎖定」
	if auto:
		update(player, facing, true)
	else:
		foe = null
		part_key = "hull"

func _alive_keys() -> Array:
	var keys := []
	for k in foe.parts:
		if (foe.parts[k] as Part).alive:
			keys.append(k)
	return keys

## 選的部位被打掉了：護盾換成同一條腿，否則回到車體
func _fix_part() -> void:
	if foe == null:
		return
	var p: Part = foe.parts.get(part_key)
	if p and p.alive:
		return
	var keys := _alive_keys()
	var leg := "leg" + part_key.substr(2) if part_key.begins_with("sh") else ""
	part_key = leg if keys.has(leg) else ("hull" if keys.has("hull") else (keys[0] if not keys.is_empty() else "hull"))

func part() -> Part:
	return foe.parts.get(part_key) if foe else null
