class_name GunSlide
extends RefCounted
## 座機的武器沿著砲耳軸左右滑。砲管抬高時後膛、彈鼓會往下掃，正好是大腿和髖關節的位置：
## 武器先往外滑開，讓到腿的外側，放平再滑回來（主人 2027-01-01 要求修掉碰大腿的穿模）。
## 每一種武器要讓多遠是量出來的（blender/check_arms.py：全部仰角、上半身轉一圈、走路每一步都不准碰到），改了武器或腿的模型要重量。

## 仰角（度）→ 往外滑幾公尺，中間照直線內插。c88 平放時也往外 8 公分，後膛才不會擠到車體側面的排氣管
const REACH := {
	"can": [[-26, 0.15], [-17, 0.0], [32, 0.0], [40, 0.17], [46, 0.27], [54.4, 0.42]],
	"gat": [[18, 0.0], [28, 0.17], [54.4, 0.6]],
	"c88": [[-26, 0.43], [-18, 0.18], [-10, 0.08], [20, 0.08], [28, 0.32], [36, 0.68], [46, 0.82], [54.4, 0.87]],
	"rkt": [[0, 0.0]],
	"sct": [[-26, 0.25], [-17, 0.0], [46, 0.0], [54.4, 0.1]],
	"flm": [[0, 0.0]],
	"pil": [[-26, 0.32], [-20, 0.04], [-18, 0.0], [44, 0.0], [54.4, 0.14]],
	# 各國主砲（T-025）。平放時也往外 8～12 公分，彈夾才不會擠到收著的過渡橋
	"c17p": [[-26, 0.38], [-18, 0.14], [-12, 0.12], [24, 0.12], [38, 0.36], [46, 0.68], [54.4, 0.92]],
	"c85z": [[-26, 0.44], [-18, 0.18], [22, 0.12], [36, 0.46], [44, 0.76], [54.4, 0.94]],
	"c75p": [[-26, 0.38], [-18, 0.14], [24, 0.08], [38, 0.42], [44, 0.68], [54.4, 0.86]],
}

var arm: Node3D
var nodes := []                  # [節點, 哪一側（右 -1、左 +1）, 原本的位置與角度, 現在是不是轉開了]
var level := {-1: 0.0, 1: 0.0}   # 這一側的武器回平了幾成（T-025 的砲補彈時，1＝完全放平，另一側照樣瞄準）
var kinds := {}                  # 哪一側 → REACH 的鑰匙

## 只有座機（資料裡有武器槽的）會滑，其他單位回傳 null
static func fit(unit: Unit, arm_node: Node3D) -> GunSlide:
	var slots: Array = unit.data.get("slots", []) if unit.data.get("slots") is Array else []
	if arm_node == null or slots.is_empty() or not unit.data.get("player", false):
		return null
	var g := GunSlide.new()
	g.arm = arm_node
	for s: Dictionary in slots:
		g.kinds[-1 if s.get("side", "R") == "R" else 1] = "c88" if s.get("l", false) else str(s.get("t025", s.get("w", "can")))
	for n: Node3D in arm_node.find_children("*", "Node3D", false, false):
		g.nodes.append([n, _side(n), n.transform, false])
	return g

static func reach(kind: String, degrees: float) -> float:
	var t: Array = REACH.get(kind, REACH.rkt)
	for i in range(1, t.size()):
		if degrees < t[i][0]:
			return remap(maxf(degrees, t[i - 1][0]), t[i - 1][0], t[i][0], t[i - 1][1], t[i][1])
	return t[-1][1]

func turn(pitch: float) -> void:
	for n: Array in nodes:
		if not is_instance_valid(n[0]) or n[0].get_parent() != arm:       # 被打掉的已經飛走了
			continue
		var back: float = pitch * level[n[1]]                         # 手臂抬了 pitch，這一側轉回來多少
		var at := n[2] as Transform3D
		if back != 0.0 or n[3]:                # 平常不准碰角度：旋轉機砲的砲管、霰彈砲的轉輪自己在轉
			at = Transform3D(Basis(Vector3.RIGHT, back), Vector3.ZERO) * at
			n[0].transform = at
			n[3] = back != 0.0                     # 放回去的那一次也要擺正
		n[0].position.x = at.origin.x + n[1] * reach(kinds.get(n[1], "rkt"), rad_to_deg(pitch - back))

## 這個零件是哪一側的：看它（或它底下第一個模型）屬於哪個部位，沒有部位的看位置
static func _side(n: Node3D) -> int:
	for m: Node in [n] + n.find_children("*", "MeshInstance3D", true, false):
		var k := str(m.get_meta("part", ""))
		if k in ["cannon", "plR"]: return -1
		if k in ["gat", "plL"]: return 1
	return -1 if n.position.x < 0.0 else 1
