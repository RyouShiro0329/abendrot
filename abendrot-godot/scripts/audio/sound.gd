class_name Sound
extends Node
## 音效與音樂。用 Godot 的音訊匯流排：「音效」「音樂」「人聲」各一條，音量照系統設定（人聲跟著音效的開關）。
## 音效：依離鏡頭的距離衰減（照舊版的式子，170 公尺外聽不到），每次播放音高略有變化；同一處的機槍聲會節流。
## 戰場上很多聲音疊在一起時「音效」先壓縮一點（_guard）；總輸出不設上限，音樂才不會被大爆炸壓下去（docs/DESIGN.md「總音量不設上限」）。
## 飛機、登陸艇、列車砲的引擎聲在 audio/engines.gd，連發武器在 audio/autofire.gd，大型建築倒塌在 audio/ruin_sound.gd。
## 聲音要和畫面上的動作對上（主人 2026-12-28）：動作發生的那一刻才叫，音檔開頭不能有空白，動作停了聲音跟著收（fade）。tests/sync.gd 把關。
## 音樂：基地、戰場兩首循環曲交叉淡入淡出，勝利時另播一首。
## 取樣檔在 assets/sfx/，全部是 CC0 錄音（出處見裡面的 CREDITS.txt；剪輯在 tools/sound/mix_effects.py、mix_close.py）；音樂在 assets/music/。
## 遊戲裡不臨時用程式算聲音，都是播檔案；摩斯電碼例外，發報機本來就是電子音。
## 敵方 MG 42、跳彈、登陸艇擱淺、投入天賦，以及空襲、火箭齊射、完成目標、補給箱的提示音是主人試聽後指定的合成音（mix_kept.py），其他都是錄音。
## 主砲開火後不播彈殼聲（主人 2026-12-28：「不要有任何落彈殼聲」）。
## 摩斯電碼在 audio/morse.gd 產生，這裡用自己的播放器播（混在一般音效裡會被槍聲擠掉）。

const SAMPLES := {
	"rf": 2, "thump": 1, "mgP": 3, "mgPf": 3, "mgPh": 3, "mgE": 1, "msl": 1, "flame": 3, "breech": 3, "smoke": 3,      # 開火（breech＝換彈種）
	"sct": 3, "flm": 4, "flare": 1, "pil": 3, "mrl": 4,                 # 座機近距離重火力組：霰彈砲、噴火器（flare＝點著那一下）、打樁機、多管火箭
	"hit": 3, "ping": 1, "xboom": 4, "pd_6": 1, "thud": 2,               # 命中與爆炸（pd_6＝石頭滾落、thud＝打掉的零件和燈柱掉到地上）
	"step": 2, "chuff": 3, "horn": 1, "sand": 1, "spray": 2, "chain": 1, "slam": 1,           # 行走、列車、登陸艇
	"crack": 11, "timber": 1,            # 樹折斷（一聲一聲照順序，倒到哪裡放哪一聲，見 fx/tree_fall.gd）、樹冠著地
	"whistle": 3, "crate": 1,                                                                            # 砲彈落下前的呼嘯、空投箱落地
	"naval": 3, "naval_far": 2, "flyover": 2, "impact": 4, "daze": 1,                                     # 搶灘過場：戰艦主砲（近、遠）、砲彈從頭上飛過、落地、耳鳴
	"siren": 1, "howl": 1, "radio": 3, "wind": 1, "bell": 1, "bell2": 1, "supply": 1,         # 提示音（見 alert）
	"tap": 1, "tick": 8, "weld": 3, "wrench": 1, "latch": 1, "clank": 1, "parts": 1, "click": 1, "type": 1,      # 裝炸藥、維修、介面
}
const STEADY := ["type", "siren", "howl", "bell", "bell2", "supply",            # 有音調的提示音，每次都一樣高（其他聲音每次播放高低略有不同）
	"mgP", "mgPf", "mgPh", "smoke", "whistle", "chain", "pil"]                          # 節奏或長度要和動畫對上的，也不能忽快忽慢
const FADE := 1.35
const NONE := Vector2i(-1, 0)       # 沒有播（太遠、還沒到時間）
const TUNES := {"base": "base-home", "combat": "combat", "win": "victory-return"}      # 三首都照原本的大小播，交火時也不變小（主人 2026-12-29：「音樂太小聲戰場聲音太多 我覺得改回原本那樣好了」）
const FALLING := 1.17                # 砲彈呼嘯聲有幾秒：落地前這麼久開始響，剛好在落地那一刻收尾
const ENGINE := 0.85                 # 引擎聲開到最大時的音量
const OWN_GUN := 1.08                # 座機的主砲多開這麼多（0.7 分貝）：座機的機砲調大聲之後，主砲還是要比機砲響
const DEAF := 0.22                   # 耳朵被震聾的時候，外面的聲音剩幾成
const REST := 2.5                    # 同一段錄音隔這麼多秒才再用（最長的爆炸聲放慢後大約這麼長）
const ALERT_GAP := 8.0               # 同一種提示音隔這麼多秒才再響
const ALERT_WAIT := 2.0              # 前面還有提示音在響就排隊；要等超過這麼多秒就不響了（文字已經顯示）

static var i: Sound                  # 目前的音效系統（整個遊戲只有一個）

var listener := Vector3.INF          # 鏡頭位置；INF＝不做距離衰減（選單）
var shelter := 1.0                   # 鏡頭隔著船艙的鋼板：離鏡頭 14 公尺外的聲音剩幾成（搶灘過場放跳板之前）
var _streams := {}                   # 名稱 → [AudioStream…]
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _engines := EngineSound.new()
var _radio := AudioStreamPlayer.new()   # 敵方無線電
var _work := AudioStreamPlayer.new()    # 手上正在做的事（安裝炸藥），中斷就停
var _voice := AudioStreamPlayer.new()   # 人聲（搶灘過場的無線電）：自己一條匯流排，不會和槍砲聲一起被壓低
var _alerts := {}                    # 提示音名稱 → 上次響的時間
var _alert_free := 0.0               # 目前的提示音響到什麼時候
var _fell := -9.0                    # 上一枚火箭的呼嘯是什麼時候
var _music := {}                     # 名稱 → AudioStreamPlayer
var _music_gain := {}                # 名稱 → 目前音量（0～1）
var _music_want := ""
var _music_pace := FADE              # 現在淡入淡出要幾秒（平常 FADE）
var _auto := AutoFire.new()          # 連發武器
var _serial: Array[int] = []         # 每個播放器播到第幾次（同一個播放器已經換播別的，就不要去收它）
var _fades := []                     # 正在收掉的：[哪一次, 再等幾秒, 每秒降幾分貝]
var _clock := 0.0
var _last := {}                      # AudioStream → 上次播的時間（_pick 用）
var _loops := {}                     # 名稱 → 循環播放的播放器（開始畫面的雨聲）
var played := {}                     # 開發用：各取樣播了幾次
var _daze := 0.0                     # 耳鳴還剩幾秒（見 daze）
var _daze_all := 1.0

func _init() -> void:
	i = self
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	for bus in ["Sfx", "Music", "Voice"]:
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
		_serial.append(0)
	for p: AudioStreamPlayer in [_radio, _work]:
		p.bus = "Sfx"
		add_child(p)
	_voice.bus = "Voice"
	add_child(_voice)
	for p: AudioStreamPlayer in [_work, _voice]:
		p.process_mode = Node.PROCESS_MODE_PAUSABLE      # 按暫停時跟著停，回來接著響
	add_child(_engines)
	for k: String in TUNES:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		var s: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % TUNES[k])
		s.loop = k in ["base", "combat"]
		p.stream = s
		p.volume_db = -80.0
		add_child(p)
		_music[k] = p
		_music_gain[k] = 0.0
	apply_settings()

## 很多槍砲同時響時先把音效壓低一點。只壓音效：總輸出不設上限，不然每一聲大爆炸都會把音樂一起往下壓
## （主人 2026-12-29：「乾脆不要那個限制　反正音效音樂玩家可以自己調整」）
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

## 照系統設定調整音量（總音量、音樂音量、音效開關）
func apply_settings() -> void:
	var vol := float(Game.settings.get("vol", 1.0))
	var mus := float(Game.settings.get("mus", 1.0))
	var sfx: bool = Game.settings.get("snd", true)
	for bus in ["Sfx", "Voice"]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), linear_to_db(maxf(vol * deaf(), 0.0001)))
		AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), not sfx or vol <= 0.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(vol * mus, 0.0001)))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), vol * mus <= 0.0)

## 距離衰減：0（聽不到）～1
func _att(at: Vector3) -> float:
	if at == Vector3.INF or listener == Vector3.INF:
		return 1.0
	var d := at.distance_to(listener)
	return pow(clampf(1.12 - d / 170.0, 0.0, 1.0), 1.5) * (1.0 if d < 14.0 else shelter)

## 播一個取樣。at＝發聲位置（INF＝不衰減）；delay＝幾秒後才響。回傳這一次的號碼，要提早收掉時交給 fade
func play(key: String, volume := 1.0, rate := 1.0, at := Vector3.INF, delay := 0.0) -> Vector2i:
	var list: Array = _streams.get(key, [])
	var g := volume * _att(at)
	if list.is_empty() or g < 0.02:
		return NONE
	if delay > 0.0:
		get_tree().create_timer(delay).timeout.connect(_start.bind(list, g, rate))
		return NONE
	return _start(list, g, rate)

## 正在播的那一次改成這麼大聲
func level(take: Vector2i, volume: float, at := Vector3.INF) -> void:
	if take != NONE and _serial[take.x] == take.y:
		_pool[take.x].volume_db = linear_to_db(clampf(volume * _att(at), 0.0001, 2.0))

## 把某一次播放收掉：after 秒後開始，sec 秒內降到聽不見
func fade(take: Vector2i, sec: float, after := 0.0) -> void:
	if take != NONE:
		_fades.append([take, after, 40.0 / sec])

func _fade(dt: float) -> void:
	for f: Array in _fades.duplicate():
		var p := _pool[f[0].x]
		f[1] -= dt
		if _serial[f[0].x] != f[0].y or not p.playing:
			_fades.erase(f)
		elif f[1] <= 0.0:
			p.volume_db -= f[2] * dt
			if p.volume_db < -50.0:
				p.stop()

## 下一個聲音用哪個播放器：先挑閒著的，都在忙才蓋掉最早播的（以前一律輪流蓋，長的爆炸聲常被後面的機槍聲切斷）
func _free_player() -> AudioStreamPlayer:
	for n in _pool.size():
		var p := _pool[(_next + n) % _pool.size()]
		if not p.playing:
			_next += n + 1
			return p
	_next += 1
	return _pool[(_next - 1) % _pool.size()]

## 同一種聲音有好幾段錄音：隨機挑，但 REST 秒內播過的先跳過；全都剛播過，就挑最久沒播的。
## 純隨機的話，連著炸三下常會抽到同一段，聽起來像同一聲從頭再播（主人 2026-12-29：「爆炸聲音好像重播了」）
func _pick(list: Array) -> AudioStream:
	var dice := randi()
	var rested := []
	var oldest: AudioStream = list[0]
	for s: AudioStream in list:
		var last := float(_last.get(s, -99.0))
		if _clock - last > REST:
			rested.append(s)
		if last < float(_last.get(oldest, -99.0)):
			oldest = s
	var s: AudioStream = oldest if rested.is_empty() else rested[dice % rested.size()]
	_last[s] = _clock
	return s

func _start(list: Array, gain: float, rate: float) -> Vector2i:
	var p := _free_player()
	var n := _pool.find(p)
	_serial[n] += 1
	var name := str((list[0] as AudioStream).resource_path.get_file().get_basename())
	played[name] = int(played.get(name, 0)) + 1
	p.stream = _pick(list)
	p.volume_db = linear_to_db(minf(gain, 2.0))
	p.pitch_scale = maxf(0.05, rate * (1.0 if STEADY.has(name) else randf_range(0.94, 1.06)))
	p.play()
	return Vector2i(n, _serial[n])

# ---- 各種事件的聲音（音量、音高照舊版）----

func boom(at: Vector3, k := 1.0) -> void:
	play("xboom", 0.85 * minf(1.5, 0.6 + k * 0.5), 1.12 / sqrt(maxf(0.6, k)), at)
	play("thump", 0.35, 0.5 / maxf(0.5 * k, 0.1), at)

## 火砲：k＝口徑大小（機砲 0.42、7.5 公分級 1、8.8 公分以上 1.35）。口徑越大越響、越低沉，重砲一定比機槍大聲。own＝座機自己的主砲
func cannon(at: Vector3, k := 1.0, own := false) -> void:
	play("rf", minf(1.5, 0.1 + 0.8 * k) * (OWN_GUN if own else 1.0), 0.95 / sqrt(k), at)
	play("thump", 0.3 * minf(1.6, 0.5 + 0.5 * k), 0.5 / maxf(0.35 * k, 0.1), at)

## 機槍、座機的旋轉機砲打出一發，每一發都叫（audio/autofire.gd 決定什麼時候接下一段錄音、什麼時候收）。
## gap＝座機那一型幾秒一發；slow＝打壞之後慢幾倍。連射時會疊在一起，所以單段要比火砲小聲
func gatling(at: Vector3, own: bool, gap := 0.07, slow := 1.0) -> void:
	if own:
		_auto.own(at, gap, slow, _clock)
	else:
		_auto.foe(at, _clock)

func missile(at: Vector3) -> void:
	play("msl", 0.5, 1.0, at)

## 座機近距離重火力組（主人 2027-01-02 從候選裡挑的；音量照工作台上試聽的大小）
func shotgun(at: Vector3) -> void:
	play("sct", 0.9, 1.06, at)
	play("thump", 0.27, 1.79, at)

## 打樁機：火藥炸開、鋼樁砸進去、洩氣、收回來鎖住，一段錄音裡都有，和鋼樁的動作對齊
func ram(at: Vector3) -> void:
	play("pil", 1.6, 0.9, at)
	play("thump", 0.32, 1.3, at)

func rack(at: Vector3) -> void:
	play("mrl", 0.92, 1.0, at)

## 噴火器：按住時一段接一段；lit＝剛點著，先「呼」地一下
func burner(at: Vector3, lit: bool) -> void:
	if lit:
		play("flare", 0.36, 1.0, at)
	play("flm", 0.375, 1.0, at)

## 遠處的砲聲：傳得遠、晚到（聲速 343 公尺／秒）、越遠越悶
func artillery(at: Vector3, k := 1.0) -> void:
	var d := 0.0 if listener == Vector3.INF else at.distance_to(listener)
	var g := clampf(1.15 - d / 420.0, 0.18, 1.0) * k
	play("rf", 0.9 * g, 0.62 - minf(0.12, d / 2500.0), Vector3.INF, d / 343.0)
	play("xboom", 0.55 * g, 0.7, Vector3.INF, d / 343.0)
	play("thump", 0.45 * g, 0.5, Vector3.INF, d / 343.0)

## 大口徑砲彈落下前的呼嘯，落地前 FALLING 秒叫
func whistle() -> void:
	play("whistle", 0.9)

## 敵方火箭快落地的呼嘯：和砲彈同一種錄音，小聲一點，從那一枚的位置發出。一枚一枚響，擠在一起的略過，整片落下時才不會糊成一團
func rocket_fall(at: Vector3) -> void:
	if _clock - _fell < 0.3:
		return
	_fell = _clock
	play("whistle", 0.6, 1.0, at)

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
	_engines.run(id, kind, ENGINE * power * _att(at), rate, 0.0 if Vector3.INF in [at, listener] else at.distance_to(listener), dt)      # 沒有位置的當成一直在旁邊：拿無限遠去算都卜勒，音高會壞掉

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
## long＝碎塊幾秒內就停了：聲音跟著收，不要拖得比畫面久
func rubble(at: Vector3, long := 0.0) -> void:
	var take := play("pd_6", 1.0, 1.0, at)
	if long > 0.0:
		fade(take, 0.5, long - 0.4)

func clock() -> float:
	return _clock

## 敵方無線電收到的一段電報（內容見 audio/morse.gd，同一時間只有一段，由那邊排隊）
func radio(stream: AudioStream, volume: float, delay: float, ready := Callable()) -> void:
	get_tree().create_timer(maxf(delay, 0.01)).timeout.connect(func():
		if ready.is_valid() and not ready.call():
			return
		played["電報"] = int(played.get("電報", 0)) + 1
		_radio.stream = stream
		_radio.volume_db = linear_to_db(volume * 3.0)
		_radio.play())

## 播一句人聲，前一句還沒講完就換掉；null＝停
func speak(voice: AudioStream) -> void:
	_voice.stop()
	_voice.stream = voice
	if voice:
		played["人聲"] = int(played.get("人聲", 0)) + 1
		_voice.play()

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

## 砲彈在旁邊炸開，耳朵一時聽不見：戰場的聲音退到很遠，只剩耳鳴，sec 秒內慢慢回來（《搶救雷恩大兵》灘頭那一場的做法）。
## 音樂不跟著退（主人 2026-12-29：「為什麼播某些音效的時候音樂直接不見超詭異」）。
## 炸的那一聲要先播，隔一下才聾，所以等 after 秒
func daze(sec: float, after := 0.15) -> void:
	get_tree().create_timer(after).timeout.connect(func():
		_daze = sec
		_daze_all = sec
		var p := _free_player()
		var n := _pool.find(p)
		_serial[n] += 1
		played["daze"] = int(played.get("daze", 0)) + 1
		p.stream = _streams["daze"][0]
		p.pitch_scale = 1.0
		p.volume_db = linear_to_db(1.0 / DEAF)      # 整條音效匯流排都壓低了，耳鳴要補回來
		p.play())

## 現在聽得到幾成：平常 1，剛炸完 DEAF，後半段才慢慢回來
func deaf() -> float:
	return 1.0 if _daze <= 0.0 else lerpf(1.0, DEAF, smoothstep(0.0, 0.7, _daze / _daze_all))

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
	_music_pace = FADE
	if which != "" and not (_music[which] as AudioStreamPlayer).playing:
		(_music[which] as AudioStreamPlayer).play()

## 從頭、立刻用原本的大小播：過場的配樂要對準畫面上的那一刻，不能慢慢淡入。前一首照常淡出
func cue(which: String) -> void:
	music(which)
	_music_gain[which] = 1.0
	(_music[which] as AudioStreamPlayer).volume_db = 0.0
	(_music[which] as AudioStreamPlayer).play()

## 音樂在 sec 秒內收掉
func hush(sec: float) -> void:
	_music_want = ""
	_music_pace = sec

func victory() -> void:
	_music_want = ""
	_music_gain["win"] = 1.0
	(_music["win"] as AudioStreamPlayer).volume_db = 0.0
	(_music["win"] as AudioStreamPlayer).play()

func _process(dt: float) -> void:
	_clock += dt
	_auto.step(_clock)
	_fade(dt)
	if _daze > 0.0:
		_daze = maxf(0.0, _daze - dt)
		apply_settings()
	for k in ["base", "combat"]:
		var p: AudioStreamPlayer = _music[k]
		var target := 1.0 if k == _music_want else 0.0
		var g: float = move_toward(float(_music_gain[k]), target, dt / _music_pace)
		_music_gain[k] = g
		p.volume_db = linear_to_db(maxf(g, 0.0001))
		if g <= 0.0 and k != _music_want and p.playing:
			p.stop()
