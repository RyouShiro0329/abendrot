class_name Sound
extends Node
## 音效與音樂。用 Godot 的音訊匯流排：「音效」「音樂」各一條，音量照系統設定。
## 音效：依離鏡頭的距離衰減（照舊版的式子，170 公尺外聽不到），每次播放音高略有變化；同一處的機槍聲會節流。
## 戰場上很多聲音疊在一起會超過上限而破音，所以「音效」先壓縮、最後輸出再限制一次（_guard；網頁版吃不到引擎的效果器，由 tools/web_audio.js 在瀏覽器裡做）。
## 飛機、登陸艇、列車砲的引擎聲在 audio/engines.gd。
## 音樂：基地、戰場兩首循環曲交叉淡入淡出，勝利時另播一首。
## 取樣檔在 assets/sfx/，全部是 CC0 錄音（出處見裡面的 CREDITS.txt；剪輯在 tools/sound/mix_effects.py）；音樂在 assets/music/。
## 遊戲裡不臨時用程式算聲音，都是播檔案；摩斯電碼例外，發報機本來就是電子音。
## 敵方 MG 42、跳彈、登陸艇擱淺、投入天賦，以及空襲、火箭齊射、完成目標、補給箱的提示音是主人試聽後指定的合成音（mix_kept.py），其他都是錄音。
## 主砲開火後不播彈殼聲（主人 2026-12-28：「不要有任何落彈殼聲」）。
## 摩斯電碼在 audio/morse.gd 產生，這裡用自己的播放器播（混在一般音效裡會被槍聲擠掉）。

const SAMPLES := {
	"rf": 2, "thump": 1, "mgP": 3, "mgPf": 3, "mgPh": 3, "mgE": 1, "msl": 1, "flame": 3, "breech": 3, "smoke": 3,      # 開火（breech＝換彈種）
	"hit": 3, "ping": 1, "xboom": 4, "pd_6": 1,                          # 命中與爆炸（pd_6＝石頭滾落）
	"step": 2, "chuff": 3, "horn": 1, "sand": 1, "spray": 2, "chain": 1, "slam": 1,           # 行走、列車、登陸艇
	"crack": 11, "timber": 1,            # 樹折斷（一聲一聲照順序，倒到哪裡放哪一聲，見 fx/tree_fall.gd）、樹冠著地
	"whistle": 3, "crate": 1,                                                                            # 砲彈落下前的呼嘯、空投箱落地
	"siren": 1, "howl": 1, "radio": 3, "wind": 1, "bell": 1, "bell2": 1, "supply": 1,         # 提示音（見 alert）
	"tap": 1, "tick": 8, "weld": 3, "wrench": 1, "latch": 1, "clank": 1, "parts": 1, "click": 1, "type": 1,      # 裝炸藥、維修、介面
}
const STEADY := ["type", "siren", "howl", "bell", "bell2", "supply"]            # 有音調的提示音，每次都一樣高（其他聲音每次播放高低略有不同）
const FADE := 1.35
const TUNES := {                     # 音樂：名稱 → [檔案, 音量]
	"base": ["base-home", 1.0],
	"combat": ["combat", 0.22],      # 這首錄得比另外兩首大聲 15 分貝，照原樣播會把所有槍砲聲蓋掉；調到三首一樣大，永遠墊在音效底下（主人 2026-12-28）
	"win": ["victory-return", 1.0],
}
const ENGINE := 0.85                 # 引擎聲開到最大時的音量
const ALERT_GAP := 8.0               # 同一種提示音隔這麼多秒才再響
const ALERT_WAIT := 2.0              # 前面還有提示音在響就排隊；要等超過這麼多秒就不響了（文字已經顯示）

static var i: Sound                  # 目前的音效系統（整個遊戲只有一個）

var listener := Vector3.INF          # 鏡頭位置；INF＝不做距離衰減（選單）
var _streams := {}                   # 名稱 → [AudioStream…]
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _engines := EngineSound.new()
var _radio := AudioStreamPlayer.new()   # 敵方無線電
var _work := AudioStreamPlayer.new()    # 手上正在做的事（安裝炸藥），中斷就停
var _alerts := {}                    # 提示音名稱 → 上次響的時間
var _alert_free := 0.0               # 目前的提示音響到什麼時候
var _fell := -9.0                    # 上一枚火箭的呼嘯是什麼時候
var _music := {}                     # 名稱 → AudioStreamPlayer
var _music_gain := {}                # 名稱 → 目前音量（0～1）
var _music_want := ""
var _gat_time := {}                  # 位置格 → 上次播機槍聲的時間
var _clock := 0.0
var _loops := {}                     # 名稱 → 循環播放的播放器（開始畫面的雨聲）
var played := {}                     # 開發用：各取樣播了幾次

func _init() -> void:
	i = self
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	for bus in ["Sfx", "Music"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	_guard()
	for k: String in SAMPLES:
		var list := []
		var n: int = SAMPLES[k]
		for j in n:
			list.append(load("res://assets/sfx/%s.ogg" % (k if n == 1 else "%s_%d" % [k, j])))
		_streams[k] = list
	for j in 24:
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		_pool.append(p)
	for p: AudioStreamPlayer in [_radio, _work]:
		p.bus = "Sfx"
		add_child(p)
	_work.process_mode = Node.PROCESS_MODE_PAUSABLE      # 按暫停時跟著停，回來接著響
	add_child(_engines)
	for k: String in TUNES:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		var s: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % TUNES[k][0])
		s.loop = k != "win"
		p.stream = s
		p.volume_db = -80.0
		add_child(p)
		_music[k] = p
		_music_gain[k] = 0.0
	apply_settings()

## 不破音：很多槍砲同時響時先把整體壓低一點，再不准超過上限
func _guard() -> void:
	var sfx := AudioServer.get_bus_index("Sfx")
	if AudioServer.get_bus_effect_count(sfx) > 0:
		return
	var press := AudioEffectCompressor.new()
	press.threshold = -5.0
	press.ratio = 2.0
	press.attack_us = 2000.0
	press.release_ms = 160.0
	AudioServer.add_bus_effect(sfx, press)
	var limit := AudioEffectHardLimiter.new()
	limit.ceiling_db = -0.8
	limit.release = 0.12
	AudioServer.add_bus_effect(0, limit)

## 照系統設定調整音量（總音量、音樂音量、音效開關）
func apply_settings() -> void:
	var vol := float(Game.settings.get("vol", 1.0))
	var mus := float(Game.settings.get("mus", 1.0))
	var sfx: bool = Game.settings.get("snd", true)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Sfx"), linear_to_db(maxf(vol, 0.0001)))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Sfx"), not sfx or vol <= 0.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(vol * mus, 0.0001)))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), vol * mus <= 0.0)

## 距離衰減：0（聽不到）～1
func _att(at: Vector3) -> float:
	if at == Vector3.INF or listener == Vector3.INF:
		return 1.0
	return pow(clampf(1.12 - at.distance_to(listener) / 170.0, 0.0, 1.0), 1.5)

## 播一個取樣。at＝發聲位置（INF＝不衰減）；delay＝幾秒後才響
func play(key: String, volume := 1.0, rate := 1.0, at := Vector3.INF, delay := 0.0) -> void:
	var list: Array = _streams.get(key, [])
	var g := volume * _att(at)
	if list.is_empty() or g < 0.02:
		return
	if delay > 0.0:
		get_tree().create_timer(delay).timeout.connect(_start.bind(list, g, rate))
	else:
		_start(list, g, rate)

## 下一個聲音用哪個播放器：先挑閒著的，都在忙才蓋掉最早播的（以前一律輪流蓋，長的爆炸聲常被後面的機槍聲切斷）
func _free_player() -> AudioStreamPlayer:
	for n in _pool.size():
		var p := _pool[(_next + n) % _pool.size()]
		if not p.playing:
			_next += n + 1
			return p
	_next += 1
	return _pool[(_next - 1) % _pool.size()]

func _start(list: Array, gain: float, rate: float) -> void:
	var p := _free_player()
	var name := str((list[0] as AudioStream).resource_path.get_file().get_basename())
	played[name] = int(played.get(name, 0)) + 1
	p.stream = list[randi() % list.size()]
	p.volume_db = linear_to_db(minf(gain, 2.0))
	p.pitch_scale = maxf(0.05, rate * (1.0 if STEADY.has(name) else randf_range(0.94, 1.06)))
	p.play()

# ---- 各種事件的聲音（音量、音高照舊版）----

func boom(at: Vector3, k := 1.0) -> void:
	play("xboom", 0.85 * minf(1.5, 0.6 + k * 0.5), 1.12 / sqrt(maxf(0.6, k)), at)
	play("thump", 0.35, 0.5 / maxf(0.5 * k, 0.1), at)

## 火砲：k＝口徑大小（機砲 0.42、7.5 公分級 1、8.8 公分以上 1.35）。口徑越大越響、越低沉，重砲一定比機槍大聲
func cannon(at: Vector3, k := 1.0) -> void:
	play("rf", minf(1.5, 0.1 + 0.8 * k), 0.95 / sqrt(k), at)
	play("thump", 0.3 * minf(1.6, 0.5 + 0.5 * k), 0.5 / maxf(0.35 * k, 0.1), at)

## 機槍、座機的旋轉機砲：一段是好幾發（gap＝座機那一型幾秒一發，錄音的節奏跟著換），同一處 0.28 秒（敵方 0.38 秒）內不重複播。連射時會疊在一起，所以單段要比火砲小聲；整段聽起來在主砲之下、音樂之上（tests/sound.gd 量的）
func gatling(at: Vector3, own: bool, gap := 0.07) -> void:
	var key := Vector2i(roundi(at.x / 3.0), roundi(at.z / 3.0))
	if _clock - float(_gat_time.get(key, -9.0)) < (0.28 if own else 0.38):
		return
	_gat_time[key] = _clock
	play(("mgPf" if gap < 0.06 else ("mgPh" if gap > 0.1 else "mgP")) if own else "mgE", 0.39 if own else 0.36, 1.0, at)

func missile(at: Vector3) -> void:
	play("msl", 0.5, 1.0, at)

## 遠處的砲聲：傳得遠、晚到（聲速 343 公尺／秒）、越遠越悶
func artillery(at: Vector3, k := 1.0) -> void:
	var d := 0.0 if listener == Vector3.INF else at.distance_to(listener)
	var g := clampf(1.15 - d / 420.0, 0.18, 1.0) * k
	play("rf", 0.9 * g, 0.62 - minf(0.12, d / 2500.0), Vector3.INF, d / 343.0)
	play("xboom", 0.55 * g, 0.7, Vector3.INF, d / 343.0)
	play("thump", 0.45 * g, 0.5, Vector3.INF, d / 343.0)

func whistle() -> void:
	play("whistle", 0.9)

## 敵方火箭快落地的呼嘯：和砲彈同一種錄音，小聲一點，從那一枚的位置發出。一枚一枚響，擠在一起的略過，整片落下時才不會糊成一團
func rocket_fall(at: Vector3) -> void:
	if _clock - _fell < 0.3:
		return
	_fell = _clock
	play("whistle", 0.6, 1.1, at)

## 跳彈、沒打穿、命中。t＝口徑等級（fx/gunfire.gd）：口徑越大越低沉、越響
func ricochet(at: Vector3, t := Gunfire.MEDIUM) -> void:
	play("ping", [0.22, 0.3, 0.36, 0.4, 0.5][t], [1.35, 1.15, 1.08, 1.0, 0.82][t] * randf_range(0.85, 1.15), at)

## 沒打穿：鋼板是一記悶的金屬撞擊，混凝土更低更悶（不是跳彈那種清脆的叮）
func stopped(at: Vector3, t := Gunfire.MEDIUM, wall := false) -> void:
	play("hit", [0.16, 0.24, 0.4, 0.5, 0.62][t] * (0.7 if wall else 1.0), [1.15, 0.95, 0.8, 0.72, 0.6][t] * (0.75 if wall else 1.0), at)
	if t >= Gunfire.LIGHT:
		play("thump", [0.0, 0.0, 0.2, 0.28, 0.36][t], 1.3 if wall else 1.7, at)

func hit(at: Vector3, t := Gunfire.MEDIUM) -> void:
	play("hit", [0.3, 0.45, 0.62, 0.75, 0.95][t], [1.4, 1.2, 1.12, 1.0, 0.84][t], at)

## 引擎一直在轉的聲音，每幀呼叫。power＝0～1 多大聲（還會再照距離衰減）、rate＝音高
func engine(id: int, kind: String, power: float, rate: float, at: Vector3, dt: float) -> void:
	_engines.run(id, kind, ENGINE * power * _att(at), rate, 0.0 if listener == Vector3.INF else at.distance_to(listener), dt)

## 蒸汽機車排一口氣
func chuff(at: Vector3) -> void:
	play("chuff", 0.75, 1.0, at)

func step(at: Vector3, k := 1.0) -> void:
	play("step", 0.42 * k, 0.85 / sqrt(k), at)

## 樹折斷的第 n 聲裂響
func crack(at: Vector3, n: int, volume: float, rate: float) -> void:
	var g := volume * _att(at)
	if g >= 0.02:
		_start([_streams["crack"][n]], g, rate)

## 敵我的部位被打掉、場景物件（樹籬、石牆、木箱、建築）被打爛：都是石塊滾落的聲音，主人 2026-12-28 在工作台選定
func rubble(at: Vector3, pitch := 1.0) -> void:
	play("pd_6", 1.0, pitch, at)

func clock() -> float:
	return _clock

## 敵方無線電收到的一段電報（內容見 audio/morse.gd，同一時間只有一段，由那邊排隊）
func radio(stream: AudioStream, volume: float, delay: float) -> void:
	get_tree().create_timer(maxf(delay, 0.01)).timeout.connect(func():
		played["電報"] = int(played.get("電報", 0)) + 1
		_radio.stream = stream
		_radio.volume_db = linear_to_db(volume * 3.0)
		_radio.play())

## 提示音：只提醒發生了什麼事，短短一聲（主人 2026-12-28：乾脆俐落，長的呼嘯聲留給真正在攻擊的飛機）。
## 很久才一次的完整播放：起霧的風、武裝列車的汽笛、全部達成與晉升的小號。
## 同一種 ALERT_GAP 秒內只響一次（好幾門火箭砲同時開火不會疊成一片）；不同的排隊，不會同時響。
func alert(key: String, volume := 0.18, rate := 1.0) -> void:
	if _clock - float(_alerts.get(key, -99.0)) < ALERT_GAP:
		return
	var wait := maxf(0.0, _alert_free - _clock)
	if wait > ALERT_WAIT:
		return
	_alerts[key] = _clock
	_alert_free = _clock + wait + minf((_streams[key][0] as AudioStream).get_length(), 1.0) + 0.1      # 完整播放的那幾種比較長，不讓後面的警報等它響完
	play(key, volume, rate, Vector3.INF, wait)

## 完成一項目標；whole＝全部達成、晉升
func chime(whole := false) -> void:
	alert("bell2" if whole else "bell", 0.3 if whole else 0.21)

## 手上正在做的事的聲音，做完或 release() 就停
func hold(key: String, volume: float) -> void:
	played[key] = int(played.get(key, 0)) + 1
	_work.stream = _streams[key][0]
	_work.volume_db = linear_to_db(volume)
	_work.play()

func release() -> void:
	_work.stop()

## 循環播放的環境聲（開始畫面的雷雨）。on＝false 停掉
func loop(name: String, path: String, volume: float, on: bool) -> void:
	if not _loops.has(name):
		if not on:
			return
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		var st: AudioStreamOggVorbis = load(path)
		st.loop = true
		p.stream = st
		add_child(p)
		_loops[name] = p
	var player: AudioStreamPlayer = _loops[name]
	player.volume_db = linear_to_db(volume)
	if on and not player.playing:
		player.play()
	elif not on:
		player.stop()

func click() -> void:
	play("click", 0.5)

# ---- 音樂 ----

## 換曲：base 基地、combat 戰場、空字串＝淡出
func music(which: String) -> void:
	_music_want = which
	if which != "" and not (_music[which] as AudioStreamPlayer).playing:
		(_music[which] as AudioStreamPlayer).play()

func victory() -> void:
	_music_want = ""
	_music_gain["win"] = 1.0
	(_music["win"] as AudioStreamPlayer).volume_db = linear_to_db(TUNES.win[1])
	(_music["win"] as AudioStreamPlayer).play()

func _process(dt: float) -> void:
	_clock += dt
	for k in ["base", "combat"]:
		var p: AudioStreamPlayer = _music[k]
		var target := 1.0 if k == _music_want else 0.0
		var g: float = move_toward(float(_music_gain[k]), target, dt / FADE)
		_music_gain[k] = g
		p.volume_db = linear_to_db(maxf(g * float(TUNES[k][1]), 0.0001))
		if g <= 0.0 and target <= 0.0 and p.playing:
			p.stop()
