class_name EngineSound
extends Node
## 一直響的聲音：直升機旋翼、螺旋槳飛機、飛機俯衝的尖嘯、登陸艇的柴油引擎、列車砲在鐵軌上滾動、建築倒塌時磚石磨動。循環錄音，每一架用自己的播放器，不佔一般音效的播放位置。
## 發聲的單位每幀呼叫 run()；停止呼叫（飛遠、被擊落、暫停）就自動淡出收掉。
## 飛近時音調變高、飛遠時變低（都卜勒效應），用距離的變化算。
## 以前是一連串 44～110 赫茲的短音，手機喇叭放不出來，等於沒聲音（2026-12-28 用 tools/sound/listen.py 量到）。

const KINDS: Array[String] = ["heli", "prop", "dive", "diesel", "roll", "grind"]
const SOUND_SPEED := 343.0
const HOLD := 0.2                    # 這麼久沒再呼叫就算停了
const FADE := 5.0                    # 每秒追上目標音量的速度
const QUICK := {"grind": 16.0}       # 倒塌的動作快，聲音要立刻跟上
const MAX := 8                       # 最多同時幾架，再多就不響

class Voice:
	var player: AudioStreamPlayer
	var want := 0.0                  # 目標音量（線性）
	var now := 0.0
	var rate := 1.0
	var far := -1.0                  # 上一次離鏡頭多遠
	var closing := 0.0               # 每秒靠近幾公尺
	var idle := 0.0                  # 多久沒被呼叫
	var speed := FADE

var bus := "Sfx"
var voices := {}                     # 單位的編號 → Voice

## 這一幀引擎還在轉。id 單位的編號、kind 哪一種（KINDS）、gain 音量（已算好距離衰減）、away 離鏡頭幾公尺、dt 這一幀幾秒
func run(id: int, kind: String, gain: float, rate: float, away: float, dt: float) -> void:
	var v: Voice = voices.get(id)
	if v == null:
		if gain < 0.004 or voices.size() >= MAX:
			return
		v = Voice.new()
		v.player = AudioStreamPlayer.new()
		v.player.bus = bus
		v.speed = QUICK.get(kind, FADE)
		var s: AudioStreamOggVorbis = load("res://assets/sfx/%s.ogg" % kind)
		s.loop = true
		v.player.stream = s
		v.player.volume_db = -80.0
		add_child(v.player)
		v.player.play(randf() * s.get_length())      # 兩架同時來不會疊成一架
		voices[id] = v
	if v.far >= 0.0 and dt > 0.0:
		v.closing = lerpf(v.closing, clampf((v.far - away) / dt, -90.0, 90.0), minf(1.0, dt * 6.0))
	v.far = away
	v.want = gain
	v.rate = rate
	v.idle = 0.0

func _process(dt: float) -> void:
	for id: int in voices.keys():
		var v: Voice = voices[id]
		v.idle += dt
		if v.idle > HOLD:
			v.want = 0.0
		v.now = lerpf(v.now, v.want, minf(1.0, dt * v.speed))
		if v.idle > HOLD and v.now < 0.003:
			v.player.queue_free()
			voices.erase(id)
			continue
		v.player.volume_db = linear_to_db(maxf(v.now, 0.0001))
		v.player.pitch_scale = v.rate * SOUND_SPEED / (SOUND_SPEED - v.closing)
