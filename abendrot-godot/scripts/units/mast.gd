class_name Mast
extends RefCounted
## 報喪人（Leichenbitter，雲梯觀測車）的雲梯。動作與時間照舊版 vmodels.js：放支腳 → 轉盤轉、梯子抬到約 65 度 → 伸出第二、三節，全程 8 秒；
## 觀測頭靠連桿保持水平，升到頂之後左右掃視，看到目標就轉過去。收梯是倒過來做。
## 轉檔時這幾層節點沒有名字，所以從觀測頭往上一層一層找：頭 → 第三節 → 第二節 → 第一節（仰角）→ 轉盤。

const SECONDS := 8.0             # 從收好到升到頂要幾秒
const EYE_AT := 0.98             # 升到這個程度觀測頭才看得到東西

static func has(u: Unit) -> bool:
	return str(u.data.get("mid", "")) == "lb" and u.parts.has("head")

## k＝升到哪（0 收好、1 到頂）；time 算掃視；at＝盯著哪裡（世界座標）
static func pose(u: Unit, k: float, dt: float, time: float, at := Vector3.INF) -> void:
	var r := _rig(u)
	if r.is_empty():
		return
	var feet := smoothstep(0.0, 1.5, k * SECONDS)           # 0～1.5 秒放支腳
	var raise := smoothstep(1.5, 4.0, k * SECONDS)          # 1.5～4 秒轉盤與仰角
	var reach := smoothstep(4.0, 6.5, k * SECONDS)          # 4～6.5 秒伸第二、三節，之後等晃動停下來
	if r.pads:
		r.pads.position.y = 0.15 * (1.0 - feet)
	r.table.rotation.y = 0.7 * raise
	var up := -0.12 - 1.03 * raise
	r.first.rotation.x = up
	r.second.position.z = 2.0 * reach
	r.third.position.z = 1.95 * reach
	var look := 0.0
	if k >= EYE_AT:
		look = sin(time * 1.3) * 0.6
		if at != Vector3.INF:
			var to: Vector3 = (r.table as Node3D).to_local(at) - (r.table as Node3D).to_local((r.head as Node3D).global_position)
			look = atan2(to.x, to.z)
	var now: float = r.head.get_meta("look", 0.0)
	now = lerp_angle(now, look, minf(1.0, dt * 3.0))
	r.head.set_meta("look", now)
	r.head.basis = Basis(Vector3.RIGHT, -up) * Basis(Vector3.UP, now)      # 先扶正再轉頭（順序反過來頭會歪）

## 觀測頭鏡頭的位置
static func eye(u: Unit) -> Vector3:
	var r := _rig(u)
	return (r.head as Node3D).global_transform * Vector3(0, 0.35, 0) if not r.is_empty() else u.pos + Vector3(0, 3, 0)

static func _rig(u: Unit) -> Dictionary:
	if u.has_meta("mast"):
		return u.get_meta("mast")
	var out := {}
	if has(u) and not (u.parts.head as Part).meshes.is_empty():
		var head := (u.parts.head as Part).meshes[0].get_parent() as Node3D
		var third := head.get_parent() as Node3D
		var second := third.get_parent() as Node3D
		var first := second.get_parent() as Node3D
		out = {"head": head, "third": third, "second": second, "first": first, "table": first.get_parent() as Node3D, "pads": null}
		for m: MeshInstance3D in u.hull().meshes:      # 支腳的腳墊：車體那一組裡唯一掛在「另一層」的
			if m.get_parent() != (out.table as Node3D).get_parent():
				out.pads = m.get_parent()
	u.set_meta("mast", out)
	return out
