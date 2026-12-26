class_name LandingStage
extends RefCounted
## 過場時從海上看不到的東西先不畫（崖頂後面、海灣兩側以外的場景物件與單位），手機才跑得順；過場一結束全部放回來。
## 平常的鏡頭只看 170 公尺，過場要看 300 公尺，不藏的話艙內那個鏡頭要多畫一倍的東西，而且都被懸崖擋住。

const BEHIND := 45.0             # 崖腳往內陸幾公尺以外就看不到
const ASIDE := 230.0             # 離航道兩側多遠

var _hidden: Array[Node3D] = []

func clear(battle: Node, x: float) -> void:
	for i in battle.map.props.size():
		var p: Node3D = battle.map.props[i]
		if p:
			var info: Dictionary = battle.map.prop_info[i]
			_hide(p, info.x, info.z, x)
	for u: Unit in battle.combat.units:
		_hide(u, u.pos.x, u.pos.z, x)

func _hide(n: Node3D, nx: float, nz: float, x: float) -> void:
	if n.visible and (nz > MapGeo.cliff(nx) + BEHIND or absf(nx - x) > ASIDE):
		n.visible = false
		_hidden.append(n)

func restore() -> void:
	for n in _hidden:
		if is_instance_valid(n):
			n.visible = true
	_hidden.clear()
