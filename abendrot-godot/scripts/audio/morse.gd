class_name Morse
extends RefCounted
## 敵方無線電的摩斯電碼：接管火力是機器，彼此通報直接用摩斯電碼，不說人話（主人 2026-12-18 定案：摩斯是它們的語言，不是器材）。
## 座機的無線電會收到這些點劃聲：小隊發現座機、別隊回覆、替砲兵報座標、呼叫增援。畫面上不加任何文字，聽得懂的人自然聽得懂。
## 內容用真的電碼與通用的簡語。同一個頻道一次只有一個人發報：有人在發就排在後面，要等太久的就不發了。

const CODE := {"A": ".-", "B": "-...", "C": "-.-.", "D": "-..", "E": ".", "F": "..-.", "G": "--.", "H": "....", "I": "..", "J": ".---", "K": "-.-", "L": ".-..", "M": "--",
	"N": "-.", "O": "---", "P": ".--.", "Q": "--.-", "R": ".-.", "S": "...", "T": "-", "U": "..-", "V": "...-", "W": ".--", "X": "-..-", "Y": "-.--", "Z": "--..",
	"0": "-----", "1": ".----", "2": "..---", "3": "...--", "4": "....-", "5": ".....", "6": "-....", "7": "--...", "8": "---..", "9": "----."}
const CONTACT := "KR KR"          # 緊急電報的開頭：發現座機
const ROGER := "R"                # 收到
const POSITION := "QTH"           # 位置如下：替砲兵報座標
const READY := "QRV"              # 準備就緒：增援出發

const DOT := 0.055                # 一個點幾秒（每分鐘約 22 個字）。劃＝三個點；同一個字母裡隔一個點、字母之間三個、單字之間七個
const EDGE := 0.005               # 每一聲的頭尾漸強漸弱，不然會有爆音
const VOLUME := 0.055
const MAX_WAIT := 3.0             # 頻道忙，要等超過幾秒就不發了
const RATE := 22050

static var _free_at := 0.0        # 頻道什麼時候空出來（Sound 的時鐘）
static var _made := {}            # 內容與音高 → 算好的波形

## 發一段電報。who＝誰發的（小隊名稱；同一隊音高固定，聽得出是同一台發報機）；after＝至少幾秒後才開始
static func send(text: String, who := "", after := 0.0) -> bool:
	var s := Sound.i
	if s == null:
		return false
	var wait := maxf(after, _free_at - s.clock())
	if wait > MAX_WAIT:
		return false
	_free_at = s.clock() + wait + seconds(text) + DOT * 7.0
	s.radio(_stream(text, pitch(who)), VOLUME, wait)
	return true

static func pitch(who: String) -> float:
	return 560.0 + float(absi(who.hash()) % 6) * 45.0

## 點劃的節拍：正數＝響幾個點的時間，負數＝停幾個點的時間
static func beats(text: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	for w: String in text.split(" ", false):
		if not out.is_empty():
			out.append(-7)
		for i in w.length():
			if i > 0:
				out.append(-3)
			var c: String = CODE[w[i]]
			for j in c.length():
				if j > 0:
					out.append(-1)
				out.append(3 if c[j] == "-" else 1)
	return out

static func seconds(text: String) -> float:
	var n := 0
	for b in beats(text):
		n += absi(b)
	return n * DOT

static func samples(text: String, freq: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for b in beats(text):
		var n := roundi(absi(b) * DOT * RATE)
		for k in n:
			var t := float(k) / RATE
			var env := clampf(minf(t, float(n - k) / RATE) / EDGE, 0.0, 1.0) if b > 0 else 0.0
			out.append(sin(t * TAU * freq) * env)
	return out

static func _stream(text: String, freq: float) -> AudioStreamWAV:
	var key := "%s@%d" % [text, roundi(freq)]
	if not _made.has(key):
		var x := samples(text, freq)
		var raw := PackedByteArray()
		raw.resize(x.size() * 2)
		for i in x.size():
			raw.encode_s16(i * 2, int(clampf(x[i], -1, 1) * 32000.0))
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = RATE
		w.data = raw
		_made[key] = w
	return _made[key]
