extends "res://tests/battle_case.gd"
# 友軍支援機各部位分開受損（battle/support_plane.gd）：打哪裡傷哪裡，掉下來的樣子照壞的部位；轟炸機平常關著彈艙門，投彈前才開，炸彈從艙裡一枚一枚少。
# 主人 2027-01-01：「也要做好部位 這樣被防空系統攻擊的時候才不會是單純的被打完血而已」「炸彈直接掛在外面也有點神奇是符合史實的嗎」

var s: Support

func cases() -> void:
	s = bt.support
	bt.ai.set_process(false)
	for u: Unit in bt.combat.units.duplicate():      # 不要有別的防空砲來亂
		bt.ai.withdraw(u)
	await _toughness()
	await _engines()
	await _torn()
	await _bay()

func _send(kind: String) -> Support.Flight:
	s.left[kind] = 9
	var cell := MapGeo.cell_of(bt.player.pos)
	s.send(kind, cell.x, cell.y)
	var f: Support.Flight = s._flights[-1]
	f.node.position = Vector3(f.target.x, Gfx.height(f.target.x, f.target.z) + Support.ALTITUDE, f.target.z) - f.dir * 120.0
	return f

func _clear() -> void:
	for f: Support.Flight in s._flights.duplicate():
		f.node.queue_free()
		s._flights.erase(f)

## 照防空砲的散布亂打，平均要挨多少傷才掉下來：不能比以前只扣一條血的時候好打太多
func _toughness() -> void:
	for kind: String in ["recon", "bomb", "drop"]:
		var sum := 0.0
		var how := {}
		for n in 60:
			var f := _send(kind)
			var took := 0.0
			while f.flying():
				took += 7.0
				f.hit(7.0, f.node.global_position + Vector3(randf_range(-6, 6), randf_range(-3, 3), randf_range(-6, 6)), bt.fx)
			sum += took
			var why := f.fall if f.fall != "" else "炸開"
			how[why] = int(how.get(why, 0)) + 1
			_clear()
		var was := float(Support.KINDS[kind].hp)
		say(sum / 60.0 > was * 0.8 and sum / 60.0 < was * 1.5 and how.size() >= 2, "%s挨多少傷才掉，和以前差不多，掉法不只一種" % Support.KINDS[kind].plane, "平均 %.0f（以前 %.0f）%s" % [sum / 60.0, was, how])
		await wait(2)

## 雙發機壞一具還能飛完任務，壞兩具就往下滑；單發的壞了就掉
func _engines() -> void:
	var f := _send("bomb")
	f.hp = f.max_hp
	f.health.engL = 1.0
	f.wound("engL", 2.0, bt.fx)
	await wait(2)
	say(f.flying() and f.lost == "L" and not f.discs.has("propL") and f.discs.has("propR"), "轟炸機左發動機壞了，左邊螺旋槳停、照樣飛", "")
	var p := f.node.position
	await seconds(1.0)
	var v := Vector2(f.node.position.x - p.x, f.node.position.z - p.z).length()
	say(absf(v - 38.0 * SupportPlane.LAME) < 2.0, "剩一具發動機會變慢", "每秒 %.1f 公尺" % v)
	await seconds(7.0)
	say(f.bombs == 0, "瘸著腿也把炸彈投完", "剩 %d 枚" % f.bombs)
	f.health.engR = 1.0
	f.wound("engR", 2.0, bt.fx)
	say(f.fall == "glide", "兩具都壞就往下滑", f.fall)
	await _down(f, "失去動力")
	f = _send("recon")
	f.health.eng = 1.0
	f.wound("eng", 2.0, bt.fx)
	say(f.fall == "glide", "偵察機只有一具發動機，壞了就掉", f.fall)
	_clear()

func _torn() -> void:
	for job: Array in [["drop", "wingL", "roll"], ["bomb", "wingR", "roll"], ["recon", "tail", "dive"], ["bomb", "tur", ""]]:
		var f := _send(job[0])
		var had := f.parts.size()
		f.health[job[1]] = 1.0
		f.wound(job[1], 2.0, bt.fx)
		await wait(2)
		var gone: Array = Allies.KITS[f.kit].filter(func(p: Array) -> bool: return not f.parts.has(p[0])).map(func(p: Array) -> String: return p[0])
		say(f.fall == job[2] and gone.has(job[1]), "%s的 %s 打掉會扯下來" % [f.name, job[1]], "%s，少了 %s（%d 件）" % [f.fall, gone, had - f.parts.size()])
		if job[2] != "":
			await _down(f, job[1])
		_clear()

## 一路掉到地上才炸開，不會停在半空
func _down(f: Support.Flight, why: String) -> void:
	var top := f.node.position.y
	var last := top
	var t := 0.0
	while s._flights.has(f) and t < 15.0:
		last = f.node.position.y - Gfx.height(f.node.position.x, f.node.position.z)
		await process_frame
		t += 1.0 / 30.0
	say(not s._flights.has(f) and last < 4.0, "%s：掉到地上才炸開" % why, "%.1f 秒，最後離地 %.1f 公尺" % [t, last])
	await wait(3)

func _bay() -> void:
	var f := _send("bomb")
	await wait(3)
	var shut: float = (f.parts.bayL as Node3D).rotation.z
	var inside := f.eggs.all(func(e: MeshInstance3D) -> bool:
		var b := e.transform * e.mesh.get_aabb()
		return b.position.y > -1.17 and absf(b.get_center().x) + b.size.x / 2.0 < 0.58)
	say(shut == 0.0 and f.eggs.size() == 5 and inside, "平常彈艙門關著，五枚炸彈都在艙裡", "%d 枚" % f.eggs.size())
	var opened := -1.0
	var first := -1.0
	var t := 0.0
	while t < 9.0 and s._flights.has(f):
		await process_frame
		t += 1.0 / 30.0
		if opened < 0.0 and f.open >= 1.0:
			opened = t
		if first < 0.0 and f.eggs.size() < 5:
			first = t
	say(opened > 0.0 and first >= opened and f.eggs.is_empty(), "門全開了才投第一枚", "%.1f 秒全開、%.1f 秒投第一枚" % [opened, first])
	say(f.open == 0.0, "投完關門", "開 %.2f" % f.open)
