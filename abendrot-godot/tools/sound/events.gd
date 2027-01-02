extends SceneTree
## 把遊戲的各種聲音照戰場上的音量、音高、距離播一遍，由 listen.py 用 --write-movie 錄成檔案。
## 參數：結果檔（每段的開始與長度，單位是幀） 第幾份 總共幾份

const TIER: Array[String] = ["機槍", "機砲", "輕砲", "中口徑", "重砲"]
const TIMES := 2                     # 取樣是隨機挑的，每種播兩次取平均

var s: Sound
var log := {}
var jobs := []                       # [名稱, 要做的事, 錄幾秒]

func _init() -> void:
	_run.call_deferred()

func at(d: float) -> Vector3:
	return Vector3(0, 0, d)

func add(name: String, what: Callable, sec := 2.5) -> void:
	jobs.append([name, what, sec])

func _list() -> void:
	for t in 5:
		add("座機開火 " + TIER[t], Gunfire.sound.bind(at(10), t, true))
		add("敵方開火 60 公尺 " + TIER[t], Gunfire.sound.bind(at(60), t, false))
		add("擊穿 40 公尺 " + TIER[t], s.hit.bind(at(40), t), 1.5)
		add("跳彈 40 公尺 " + TIER[t], s.ricochet.bind(at(40), t), 1.2)
		add("未擊穿 40 公尺 " + TIER[t], s.stopped.bind(at(40), t, false), 1.5)
		add("打在混凝土 40 公尺 " + TIER[t], s.stopped.bind(at(40), t, true), 1.5)
	for k: float in [0.6, 1.0, 2.0, 3.0]:
		add("爆炸 40 公尺 規模 %.1f" % k, s.boom.bind(at(40), k), 3.0)
	add("部位、場景物件被打爛 40 公尺", s.rubble.bind(at(40)), 3.0)
	add("腳步", s.step.bind(at(10), 1.0), 1.2)
	add("遠處砲聲 300 公尺", s.artillery.bind(at(300), 1.0), 4.0)
	add("砲彈呼嘯", s.whistle, 1.6)
	add("火箭呼嘯 40 公尺", s.rocket_fall.bind(at(40)), 1.6)
	add("火箭呼嘯 六枚連續", _rain, 4.0)
	add("飛彈發射 30 公尺", s.missile.bind(at(30)))
	add("座機霰彈砲", s.shotgun.bind(at(10)), 1.6)
	add("座機噴火器 點著", s.burner.bind(at(10), true), 1.4)
	add("座機打樁機", s.ram.bind(at(10)), 1.9)
	add("座機多管火箭 一支", s.rack.bind(at(10)), 1.7)
	add("座機多管火箭 八支", _rack, 2.8)
	add("換彈種", s.play.bind("breech", 0.27), 1.2)
	add("煙幕彈", s.play.bind("smoke", 0.53), 2.0)
	add("火焰 20 公尺", s.play.bind("flame", 0.4, 1.0, at(20)), 1.0)
	add("汽笛 40 公尺", s.play.bind("horn", 0.5, 1.0, at(40)), 3.2)
	for k: Array in [["siren", "空襲來襲"], ["howl", "火箭齊射來襲"], ["bell", "完成一項目標"], ["supply", "補給箱到了"]]:
		add("提示 " + k[1], s.play.bind(k[0], {"bell": 0.21, "howl": 0.32}.get(k[0], 0.18)), 1.2)
	add("提示 起霧", s.play.bind("wind", 0.3), 5.4)
	add("敵方電報 發現座機", _wire, 4.5)
	add("提示 全部達成、晉升", s.chime.bind(true), 4.4)
	add("提示 武裝列車出動", s.play.bind("horn", 0.14, 0.92), 3.4)
	add("提示 無線電", s.play.bind("radio", 0.32), 1.0)
	add("空投箱落地 20 公尺", s.play.bind("crate", 0.8, 1.0, at(20)), 2.0)
	add("登陸 擱淺", s.play.bind("sand", 1.2, 1.0, at(15)), 2.4)
	add("登陸 浪花", s.play.bind("spray", 0.25, 1.0, at(15)), 1.8)
	add("登陸 絞盤", s.play.bind("chain", 0.4, 1.0, at(15)), 1.8)
	add("登陸 跳板落地", s.play.bind("slam", 0.45, 1.0, at(15)), 2.0)
	add("爆破 安裝", s.hold.bind("tap", 0.3), 3.2)
	add("爆破 裝好", s.play.bind("latch", 0.35), 0.8)
	add("爆破 鐘錶引信", s.play.bind("tick", 0.5), 0.6)
	add("維修 焊接", s.play.bind("weld", 0.16), 0.8)
	add("維修 一個部位好了", s.play.bind("wrench", 0.3), 0.9)
	add("維修 全部完成", s.play.bind("clank", 0.4), 0.9)
	add("撿到備件或補給", s.play.bind("parts", 0.4), 1.1)
	add("天賦投入", s.play.bind("type", 0.18), 1.1)
	add("按鍵", s.click, 0.8)
	add("座機旋轉機砲 連射", _burst.bind(Gunfire.MG, 10.0, true, 0.28))
	add("敵方機槍 60 公尺 連射", _burst.bind(Gunfire.MG, 60.0, false, 0.38))
	add("敵方機砲 60 公尺 連射", _burst.bind(Gunfire.AUTO, 60.0, false, 0.2))
	add("直升機引擎 40 公尺", _turn.bind(1, "heli", 1.0, 1.0, 40.0), 2.6)
	add("螺旋槳機引擎 40 公尺", _turn.bind(2, "prop", 1.0, 1.0, 40.0), 2.6)
	add("友軍運輸機 40 公尺", _turn.bind(6, "prop", 1.0, 0.89, 40.0), 2.6)
	add("敵機俯衝 40 公尺", _turn.bind(5, "dive", 1.0, 1.35, 40.0), 2.6)
	add("登陸艇引擎 15 公尺", _turn.bind(3, "diesel", 1.0, 0.95, 15.0), 2.6)
	add("列車砲行駛 40 公尺", _turn.bind(4, "roll", 1.0, 0.9, 40.0), 2.6)
	add("武裝列車 40 公尺", _puff, 2.6)

## 連續開火 2 秒
func _burst(t: int, d: float, own: bool, every: float) -> void:
	for i in int(2.0 / every):
		create_timer(i * every).timeout.connect(Gunfire.sound.bind(at(d), t, own))

## 一門六管火箭砲的六枚接連落在旁邊
func _rack() -> void:
	for i in int(Arsenal.RACK.salvo):
		create_timer(i * float(Arsenal.RACK.gap)).timeout.connect(s.rack.bind(at(10)))

func _rain() -> void:
	for i in 6:
		create_timer(i * 0.45).timeout.connect(s.rocket_fall.bind(at(40)))

func _wire() -> void:
	Morse.send("KR PZ F9", "測試")

## 引擎轉 2 秒
func _turn(id: int, kind: String, power: float, rate: float, d: float) -> void:
	for i in 60:
		s.engine(id, kind, power, rate, at(d), 1.0 / 30.0)
		await process_frame

func _puff() -> void:
	for i in 7:                      # 每秒 10 公尺，每 3 公尺一聲
		create_timer(i * 0.3).timeout.connect(s.chuff.bind(at(40)))

func _wait(sec: float) -> void:
	for i in int(sec * 30.0):
		await process_frame

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	await _wait(0.3)
	s = Sound.new()
	root.add_child(s)
	s.listener = Vector3.ZERO
	_list()
	await _wait(0.5)
	for n in TIMES:
		for i in range(int(a[1]), jobs.size(), int(a[2])):
			var j: Array = jobs[i]
			log["%s#%d" % [j[0], n]] = [Engine.get_process_frames(), int(float(j[2]) * 30.0)]
			(j[1] as Callable).call()
			await _wait(j[2])
	var f := FileAccess.open(a[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(log))
	f.close()
	quit()
