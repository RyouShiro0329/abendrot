class_name TitleAccount
extends Control
## 標題畫面左下的雲端帳號區：照現在的登入狀態顯示，綁好了就清楚寫「已綁定 Google」和帳號名稱。
## 以前兩個鍵是寫死的，從來沒問過登入狀態，綁好了也還是顯示「Google 登入」（主人 2026-12-27 回報）。
## 每半秒問一次 CloudSave.state()，有變才重排。四種樣子：
##   沒登入：幽靈帳號開始｜Google 登入　　幽靈帳號：雲端存檔｜綁定 Google　　已綁定 Google：打勾、名稱、「雲端存檔與帳號」一個鍵　　處理中或失敗：說明那一行換成訊息
## 位置、大小由 title_screen.gd 給（大小是舊版 800×360 畫面上的 229×76，見 WIDE、TALL）。

signal start                     # 用幽靈帳號開始玩
signal manage                    # 去設定頁的雲端存檔

const WIDE := 229.0
const TALL := 76.0
const OK := Color8(158, 206, 128)
const BAD := Color8(240, 140, 110)
const NOTE := Color8(234, 208, 155)

var make: Callable               # 做一個小按鍵：func(字, 是不是主要的, 按下做什麼) -> Button（和標題畫面其他鍵同一個樣子）
var _seen := ""
var _tick := 0.0

func _init(button_maker: Callable) -> void:
	make = button_maker
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	_build(CloudSave.state())

func _process(dt: float) -> void:
	_tick -= dt
	if _tick <= 0.0:
		_tick = 0.5
		var st := CloudSave.state()
		if sign_of(st) != _seen:
			_build(st)

## 會影響畫面的那幾項（下載到的內容、時間不算）
static func sign_of(st: Dictionary) -> String:
	return JSON.stringify([st.get("ready", false), st.get("user"), st.get("ghost", false), st.get("name", ""), st.get("busy", false), st.get("msg", "")])

## 該顯示什麼：{mode: none／ghost／google, line 說明那一行, name 帳號名稱, color}
static func describe(st: Dictionary) -> Dictionary:
	var msg := str(st.get("msg", ""))
	var mode := "none" if st.get("user") == null else ("ghost" if st.get("ghost", false) else "google")
	if st.get("busy", false) and msg != "":
		return {"mode": mode, "line": msg, "name": "", "color": NOTE}
	if msg.begins_with("失敗"):
		return {"mode": mode, "line": msg, "name": "", "color": BAD}
	match mode:
		"google": return {"mode": mode, "line": "已綁定 Google", "name": str(st.get("name", "")), "color": OK}
		"ghost": return {"mode": mode, "line": str(st.get("name", "幽靈帳號")) + "　還沒綁定 Google", "name": "", "color": NOTE}
	return {"mode": mode, "line": "雲端存檔（也可直接開始，稍後在設定綁定）", "name": "", "color": NOTE}

func _build(st: Dictionary) -> void:
	_seen = sign_of(st)
	for c in get_children():
		c.free()
	var u := size.x / WIDE           # 舊版的 1 個像素
	var rule := ColorRect.new()
	rule.color = Color8(218, 184, 120, 102)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.size = Vector2(size.x, 1)
	add_child(rule)
	var d := describe(st)
	var busy: bool = st.get("busy", false)
	var font := UiTheme.serif(true)
	var fs := roundi(10.4 * u)
	var x := 0.0
	if d.mode == "google" and d.color == OK:
		var tick := Control.new()
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tick.position = Vector2(0, 12.0 * u)
		tick.size = Vector2(14, 14) * u
		tick.draw.connect(func():
			var s := tick.size.x
			tick.draw_circle(Vector2(s, s) * 0.5, s * 0.5, Color(OK, 0.22))
			tick.draw_polyline(PackedVector2Array([Vector2(s * 0.24, s * 0.52), Vector2(s * 0.43, s * 0.72), Vector2(s * 0.78, s * 0.3)]), OK, maxf(1.5, s * 0.12), true))
		add_child(tick)
		x = 19.0 * u
	x = _line(d.line, font, fs, d.color, x, size.x - x if d.name == "" else -1.0, d.name == "" and d.mode != "google", u)
	if d.name != "":
		_line(d.name, font, fs, Color8(245, 233, 210), x + 8.0 * u, size.x - x - 8.0 * u, false, u)
	match d.mode:
		"none":
			_key("幽靈帳號開始", false, busy, 0, 113, u, func():
				CloudSave.call_js("ghost")
				start.emit())
			_key("Google 登入", true, busy, 121, 108, u, func(): CloudSave.call_js("google"))
		"ghost":
			_key("雲端存檔", false, busy, 0, 113, u, func(): manage.emit())
			_key("綁定 Google", true, busy, 121, 108, u, func(): CloudSave.call_js("google"))
		"google":
			_key("雲端存檔與帳號", false, busy, 0, WIDE, u, func(): manage.emit())

## 一行字，寬 w 個螢幕像素（-1＝剛好放得下），放不下就跑馬燈。回傳右緣的位置
func _line(text: String, font: Font, fs: int, color: Color, x: float, w: float, center: bool, u: float) -> float:
	var l := RollLabel.new(text, font, fs, color)
	var span := l.span() + 2.0
	var wide := span if w < 0.0 else w
	if center and span < wide:
		x += (wide - span) / 2.0
		wide = span
	l.position = Vector2(x, 4.0 * u)
	l.size = Vector2(wide, 30.0 * u)
	add_child(l)
	return x + wide

func _key(text: String, main: bool, off: bool, x: float, w: float, u: float, press: Callable) -> void:
	var b: Button = make.call(text, main, press)
	b.disabled = off
	b.modulate.a = 0.45 if off else 1.0
	b.position = Vector2(x, 39.0) * u
	add_child(b)
	var fs := b.get_theme_font_size("font_size")
	while b.get_minimum_size().x > w * u and fs > 6:          # 小螢幕字級取整數後會多一兩個像素，縮到放得下
		fs -= 1
		b.add_theme_font_size_override("font_size", fs)
	b.size = Vector2(w, 34.0) * u
