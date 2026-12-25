extends SceneTree
# 戰場檢查的共用底座：開一場戰場（參數照開發參數給），跑 cases()，印「戰場檢查 通過／失敗」，最後印「戰場檢查 全部通過」。
# 用法：godot --headless --fixed-fps 30 --path abendrot-godot -s tests/檔名.gd -- --norotate --battle …
# 每一幀固定算 1/30 秒，所以「等幾秒」是遊戲時間，機器忙也不影響結果。

var bt: Node                     # battle/battle.gd
var fails := 0

func _initialize() -> void:
	root.add_child(load("res://scenes/main.tscn").instantiate())
	_run()

func _run() -> void:
	await wait(5)
	bt = find(root, "/battle/battle.gd")
	if bt == null:
		say(false, "戰場開得起來", "")
	else:
		await cases()
	print("戰場檢查 全部通過" if fails == 0 else "戰場檢查 有 %d 項失敗" % fails)
	quit(1 if fails else 0)

func cases() -> void:
	pass

func say(ok: bool, what: String, detail: String) -> void:
	print("戰場檢查 %s　%s：%s" % ["通過" if ok else "失敗", what, detail])
	if not ok:
		fails += 1

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

func seconds(s: float) -> void:
	await wait(roundi(s * 30.0))

func find(n: Node, file: String) -> Node:
	var s: Script = n.get_script()
	if s and s.resource_path.ends_with(file):
		return n
	for c in n.get_children():
		var r := find(c, file)
		if r:
			return r
	return null

## 離座機最近、代號是 id 的敵方單位
func nearest(id: String) -> Unit:
	var best: Unit = null
	for u: Unit in bt.combat.units:
		if u.alive and (str(u.data.get("eid", "")) == id or str(u.data.get("mid", "")) == id) and (best == null or u.pos.distance_to(bt.player.pos) < best.pos.distance_to(bt.player.pos)):
			best = u
	return best
