class_name Morse
extends RefCounted
## 敵方無線電的摩斯電碼：接管火力是機器，彼此通報直接用摩斯電碼，不說人話（主人 2026-12-18 定案：摩斯是它們的語言，不是器材）。
## 每一段都是真的回報（主人 2026-12-28：「所有的摩斯密碼我希望內文是真的有回報」）：什麼事、誰、在哪一格，內容取發報當下戰場上的實況，
## 格子就是戰術圖上的格子，會看電碼的人真的能知道它們在說什麼。畫面上不加任何文字。
##   KR PZ F9      緊急：戰車發現座機，座機在 F9 格
##   R PAK F9      收到：反戰車砲知道了，目標在 F9 格
##   QTH VB F9 46  位置：觀測單位替砲兵標定，F9 格裡往東第 4、往南第 6 個十公尺
##   QRV 2PZ F9    出動：兩輛戰車，前往 F9 格（列車報的是它現在在哪一格）
## 同一個頻道一次只有一個人發報：有人在發就排在後面，要等太久的就不發了。

const CODE := {"A": ".-", "B": "-...", "C": "-.-.", "D": "-..", "E": ".", "F": "..-.", "G": "--.", "H": "....", "I": "..", "J": ".---", "K": "-.-", "L": ".-..", "M": "--",
	"N": "-.", "O": "---", "P": ".--.", "Q": "--.-", "R": ".-.", "S": "...", "T": "-", "U": "..-", "V": "...-", "W": ".--", "X": "-..-", "Y": "-.--", "Z": "--..",
	"0": "-----", "1": ".----", "2": "..---", "3": "...--", "4": "....-", "5": ".....", "6": "-....", "7": "--...", "8": "---..", "9": "----."}
const CONTACT := "KR"             # 德軍緊急電報的開頭：發現座機
const ROGER := "R"                # 收到
const POSITION := "QTH"           # 位置如下：替砲兵報座標
const READY := "QRV"              # 準備就緒：出動

## 誰在發報：照德軍的縮寫，用單位代號（資料的 eid）查。飛機一律 FL、鐵軌上的一律 ZUG，沒列到的車輛是 PZ、固定設施是 STP（據點）
const WHO := {
	"MG": ["fmg", "tbmg", "mgb"],                                         # 機槍
	"PAK": ["pak40", "pak43", "c677", "h669", "r667", "tbr35"],           # 反戰車砲
	"GRW": ["gw34", "tbmo", "m_fm"],                                      # 迫擊砲
	"FLA": ["opel", "fv38", "q151", "flak88"],                            # 防空
	"FH": ["sfh", "lefh"],                                                # 野戰榴彈砲
	"KB": ["m272"],                                                       # 海岸砲台
	"NW": ["nw41", "m_tk"],                                               # 火箭砲
	"WA": ["wach", "wachp"],                                              # 哨站
	"VB": ["ost", "m_lb"],                                                # 前進觀測
	"FLT": ["fcp"],                                                       # 射擊指揮所
	"KRD": ["m_kw", "m_ir"],                                              # 機車級的小車
	"JPZ": ["m_gh", "m_gf"],                                              # 突擊砲、驅逐戰車
}

const DOT := 0.04                 # 一個點幾秒（每分鐘 30 個字，熟練報務員的速度）。劃＝三個點；同一個字母裡隔一個點、字母之間三個、單字之間七個
const EDGE := 0.005               # 每一聲的頭尾漸強漸弱，不然會有爆音
const VOLUME := 0.055
const MAX_WAIT := 5.0             # 頻道忙，要等超過幾秒就不發了
const RATE := 22050

static var sent: Array[String] = []   # 開發用：最近發過的電報
static var _free_at := 0.0            # 頻道什麼時候空出來（Sound 的時鐘）
static var _parts := {}               # 音高 → [點, 劃] 的波形，組電報時直接接起來

## 回報一件事。what＝CONTACT、ROGER、POSITION、READY；who＝誰（見 who()）；at＝在哪裡；squad＝哪一隊發的（同一隊音高固定，聽得出是同一台發報機）；
## after＝至少幾秒後才開始；count＝出動幾台；ready＝輪到自己發的時候再問一次還發不發得出來（整隊被打光就不發）
static func report(what: String, who: String, at: Vector3, squad: String, after := 0.0, count := 1, ready := Callable()) -> bool:
	var cell := MapGeo.cell_of(at)
	var words := [what, who if count < 2 else "%d%s" % [count, who], MapGeo.cell_name(cell.x, cell.y)]
	if what == POSITION:
		words.append(MapGeo.cell_spot(at))
	return send(" ".join(words), squad, after, ready)

static func who(u: Unit) -> String:
	if u.data.get("air", false):
		return "FL"
	if u.on_rails():
		return "ZUG"
	var id := str(u.data.get("eid", ""))
	for k: String in WHO:
		if id in WHO[k]:
			return k
	return "STP" if u.is_static else "PZ"

static func send(text: String, squad := "", after := 0.0, ready := Callable()) -> bool:
	var s := Sound.i
	if s == null or _free_at - s.clock() > MAX_WAIT:
		return false
	var wait := maxf(after, _free_at - s.clock())
	_free_at = s.clock() + wait + seconds(text) + DOT * 7.0
	sent.append(text)
	if sent.size() > 30:
		sent.pop_front()
	s.radio(_stream(text, pitch(squad)), VOLUME, wait, ready)
	return true

static func pitch(squad: String) -> float:
	return 560.0 + float(absi(squad.hash()) % 6) * 45.0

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

## 整段電報的波形（16 位元單聲道）。點與劃各算一次就好，之後只是照節拍接起來：現場才算整段的話，手機會頓一下
static func wave(text: String, freq: float) -> PackedByteArray:
	if not _parts.has(freq):
		_parts[freq] = [_tone(1, freq), _tone(3, freq)]
	var gap := PackedByteArray()
	gap.resize(roundi(DOT * RATE) * 2)
	var out := PackedByteArray()
	for b in beats(text):
		if b > 0:
			out.append_array(_parts[freq][1 if b == 3 else 0])
		else:
			for i in -b:
				out.append_array(gap)
	return out

static func _tone(units: int, freq: float) -> PackedByteArray:
	var n := roundi(DOT * RATE) * units
	var raw := PackedByteArray()
	raw.resize(n * 2)
	for k in n:
		var t := float(k) / RATE
		raw.encode_s16(k * 2, int(sin(t * TAU * freq) * clampf(minf(t, float(n - k) / RATE) / EDGE, 0.0, 1.0) * 32000.0))
	return raw

static func _stream(text: String, freq: float) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = wave(text, freq)
	return w
