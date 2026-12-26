class_name TacIntel
extends RefCounted
## 戰術地圖右欄的敵情：砲兵陣地剩幾門、機場與指揮中樞、油料與彈藥、還能開火的防空砲幾門。讓玩家看得出「先打掉哪個，後面會輕鬆多少」。
## 等級一是事前偵察完整的戰區，所以數字都是正確的（照舊版）。

## 回傳幾行 [文字, 是不是已經解除威脅]
static func lines(combat: Combat, theater: Theater) -> Array:
	var out := []
	var guns := []
	var left := 0
	for s: Dictionary in Theater.SOURCES:
		if str(s.k).begins_with("arty"):
			var n := int(theater.alive.get(s.k, 0))
			left += n
			var name := theater.title(s.grp, s.n)
			guns.append("%s %d%s" % [name.left(1), n, "（失去觀測）" if n > 0 and theater.blind.has(name) else ""])
	out.append(["重砲　" + "　".join(guns) + (" 門" if left > 0 else ""), left == 0])
	var air := int(theater.alive.get("air", 0)) > 0
	var command := int(theater.alive.get("c3", 0)) > 0
	out.append(["機場 %s　指揮中樞 %s" % ["可派出空襲" if air else "停擺", "運作中" if command else "停擺"], not air and not command])
	var fuel := not theater.lost.has("油料")
	var ammo := not theater.lost.has("彈藥")
	out.append(["油料 %s　彈藥 %s" % ["充足" if fuel else "斷絕", "充足" if ammo else "不繼"], not fuel and not ammo])
	var flak := 0
	for u: Unit in combat.units:
		var b := combat.ai.brain(u) if combat.ai else null
		if u.alive and b and Flak.GUNS.has(str(u.data.get("eid", ""))) and Spec.armed(u, b.reserve):
			flak += 1
	out.append(["防空砲 %d 門（紅圈是射程）" % flak, flak == 0])
	return out
