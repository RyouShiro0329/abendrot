class_name Progress
extends RefCounted
## 成長：經驗、軍階、天賦。存在裝置上（user://progress.json）。
## 天賦點數的上限由軍階決定（二等兵 6 點，每升一階 +3，上尉 32 點）；重置免費。
## 天賦資料在 assets/data/talents.json（由舊版 prog.js 匯出）：四條路線，節點有花費 c、前置 r、二選一 ex。
## 主要配備不用買（舊版也是）；要花補給券的細部改裝與套件在 supply.gd。

const PATH := "user://progress.json"
const RANKS := [["二等兵", 0], ["一等兵", 60], ["上等兵", 150], ["下士", 300], ["中士", 500], ["上士", 800], ["三等士官長", 1150], ["少尉", 1600], ["中尉", 2200], ["上尉", 3000]]
const RANK_CAP := [6, 9, 12, 15, 18, 21, 24, 27, 30, 32]
## 擊毀各種單位得到的經驗（沒列的是 12）
const KILL_XP := {"t": 14, "h": 16, "a": 14, "k": 14, "w": 16, "b": 14, "r": 16, "y": 14, "o": 18, "j": 16, "i": 50, "d": 2, "n": 2, "z": 2}

static var xp := 0
static var talents: Array = []
static var _tree: Array = []
static var _loaded := false

static func load_all() -> void:
	if _loaded:
		return
	_loaded = true
	_tree = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/talents.json"))
	if FileAccess.file_exists(PATH):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary:
			xp = int(d.get("xp", 0))
			talents = d.get("talents", [])

static func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"xp": xp, "talents": talents}))

static func tree() -> Array:
	load_all()
	return _tree

static func rank() -> int:
	var i := 0
	for k in RANKS.size():
		if xp >= int(RANKS[k][1]):
			i = k
	return i

static func rank_name() -> String:
	return str(RANKS[rank()][0])

static func cap() -> int:
	return int(RANK_CAP[rank()])

static func node(id: String) -> Dictionary:
	for b: Dictionary in tree():
		for n: Dictionary in b.nodes:
			if n.id == id:
				return n
	return {}

static func spent() -> int:
	var s := 0
	for id in talents:
		s += int(node(str(id)).get("c", 0))
	return s

static func has(id: String) -> bool:
	load_all()
	return talents.has(id)

## 這個節點現在能不能點：前置都有、沒選到二選一的另一邊、點數夠
static func can_buy(id: String) -> bool:
	var n := node(id)
	if n.is_empty() or talents.has(id):
		return false
	if not _req_ok(n, talents):
		return false
	if str(n.ex) != "" and talents.has(n.ex):
		return false
	return spent() + int(n.c) <= cap()

## 前置夠不夠：一般要全部都有；標了 any 的（曳光指示）只要有其中一個
static func _req_ok(n: Dictionary, have: Array) -> bool:
	var hits := 0
	for r in n.r:
		if have.has(r):
			hits += 1
	return hits > 0 or (n.r as Array).is_empty() if int(n.get("any", 0)) == 1 else hits == (n.r as Array).size()

## 退還一個天賦：靠它當前置的也一起退
static func refund(id: String) -> void:
	talents.erase(id)
	var changed := true
	while changed:
		changed = false
		for t in talents.duplicate():
			if not _req_ok(node(str(t)), talents):
				talents.erase(t)
				changed = true
	save()

## 彈藥架獵手的機率：15% 起，火力管制每投 2 點加 3%，最高 24%
static func rack_chance() -> float:
	if not has("fX"):
		return 0.0
	var pts := 0
	for b: Dictionary in tree():
		if b.k == "f":
			for n: Dictionary in b.nodes:
				if talents.has(n.id):
					pts += int(n.c)
	return minf(0.24, 0.15 + 0.03 * floorf(pts / 2.0))

static func buy(id: String) -> void:
	if can_buy(id):
		talents.append(id)
		save()

static func reset() -> void:
	talents.clear()
	save()

static func add_xp(n: int) -> void:
	xp += n
	save()

## 配備選項需要哪個天賦才能選（沒列的不用）
const UNLOCKS := {"gat": {"fast": "sA", "heavy": "sB"}, "arm": {"add": "aA", "lite": "aB"}, "leg": {"hyd": "mA", "servo": "mB"}, "shell": {"apds": "fA", "he": "fB"}}

static func unlocked(group: String, option: String) -> bool:
	var need: String = (UNLOCKS.get(group, {}) as Dictionary).get(option, "")
	return need == "" or has(need)
