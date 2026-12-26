class_name BattleLedger
extends RefCounted
## 這場作戰賺到的功勳（經驗）與補給券。都是當下就存檔（照舊版）：打到一半閃退、關掉遊戲，已經賺到的不會不見；這裡另外記一份明細給結算畫面。
## 升階當場就出「晉升」橫幅。

var combat: Combat
var xp := 0
var tp := {"kill": 0, "goal": 0, "mission": 0}
var _small_kills := {"dn": 0, "z": 0}      # 無人機與自走蜘蛛每 3 台、自爆車每 4 台才給 1 張
var _rank := Progress.rank()               # 目前的階級
var _rank0 := Progress.rank_name()         # 開戰時的階級

func add_xp(n: int) -> void:
	if n <= 0:
		return
	xp += n
	Progress.add_xp(n)
	if Progress.rank() <= _rank:
		return
	_rank = Progress.rank()
	var name := Progress.rank_name()
	combat.get_tree().create_timer(1.2, false).timeout.connect(func():
		combat.announced.emit("晉升　" + name)
		Sound.i.chime(true))

func promoted() -> bool:
	return Progress.rank_name() != _rank0

## 擊毀一台敵機
func kill(u: Unit) -> void:
	add_xp(int(Progress.KILL_XP.get(u.kind, 12)))
	var n := int(Supply.KILL.get(u.kind, 1))
	if u.kind == "d" or u.kind == "n" or u.kind == "z":
		var key := "z" if u.kind == "z" else "dn"
		_small_kills[key] = int(_small_kills[key]) + 1
		n = 1 if int(_small_kills[key]) % (4 if key == "z" else 3) == 0 else 0
	n = mini(n, Supply.KILL_CAP - int(tp.kill))       # 一場作戰任務的擊毀券有上限
	if n > 0:
		tp.kill = int(tp.kill) + n
		Supply.earn(n)

## 完成一項作戰目標：10 張補給券、40 功勳
func objective() -> void:
	tp.goal = int(tp.goal) + Supply.OBJECTIVE
	Supply.earn(Supply.OBJECTIVE)
	add_xp(40)

## 作戰勝利的獎勵。info＝地圖資料的 ms[0]
func victory(info: Dictionary) -> void:
	add_xp(int(info.get("xp", 0)))
	tp.mission = int(info.get("tp", 0))
	Supply.earn(int(tp.mission))
