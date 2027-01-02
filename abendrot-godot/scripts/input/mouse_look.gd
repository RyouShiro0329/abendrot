class_name MouseLook
extends Node
## 電腦的滑鼠視角：戰場上游標藏起來，滑鼠一動就轉視角，不用按住（主人 2027-01-01：「電腦版移動螢幕滑鼠直接移動螢幕」，做法參考《戰車世界》《MechWarrior 5》《機戰傭兵 6》）。
## 需要點東西的時候游標自己出現：戰術地圖、撤離確認、座機損毀、過場、設定、編輯按鍵，或按住「叫出游標」鍵。
## 網頁版：瀏覽器要玩家點一下才准藏游標，所以還沒藏住時提示點一下；玩家按 Esc 時瀏覽器會先放出游標、遊戲收不到那顆 Esc，這裡改成看到游標被放出來就打開設定。

const SETTLE := 0.15                  # 剛抓住滑鼠的這幾秒不轉：瀏覽器這時會送出一兩筆亂跳的移動量
const JUMP := 400.0                   # 一次移動超過這麼多點的是雜訊（瀏覽器的老毛病），不理它

var battle: Node
var grabbed := false                  # 滑鼠現在正在轉視角（游標藏著）
var wanted := false                   # 現在該讓滑鼠轉視角
var _once := false                    # 網頁：玩家點過一次、抓住過，之後才能不用點就再抓
var _age := 0.0
var _hint := 0.0

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(dt: float) -> void:
	step(dt, _should())

func _should() -> bool:
	if TouchControls.touch_device() or not Game.settings.mlook or battle._ended or get_tree().paused:
		return false
	var hud: Node = battle.hud
	return not (hud.editing or hud.map_open or hud.asking_evac or hud.over or hud.cine != "" or Input.is_action_pressed("ab_cursor"))

func step(dt: float, want: bool) -> void:
	_age += dt
	var web := OS.has_feature("web")
	if want != wanted:
		wanted = want
		_hint = 0.6
		if not want or not web or _once:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if want else Input.MOUSE_MODE_VISIBLE
	var was := grabbed
	grabbed = want and (not web or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	if grabbed and not was:
		_age = 0.0
		_once = true
		battle.controls.release_all()      # 本來當成手指的那一下不算了
	elif was and not grabbed:
		battle.controls.drop_keys()
		if want:                           # 網頁：游標被瀏覽器放出來了（玩家按 Esc）
			battle.open_settings()
			return
	if want and not grabbed:
		_hint -= dt
		if _hint <= 0.0:
			_hint = 4.0
			battle.hud.banner("點一下畫面，用滑鼠轉視角", true)

## 這個事件由這裡收下，不再當成別的操作：抓住滑鼠時引擎還是會把左鍵模擬成一根手指；網頁還沒抓住時，點的那一下只拿來抓滑鼠
func takes(ev: InputEvent) -> bool:
	if not wanted:
		return false
	if (ev is InputEventScreenTouch or ev is InputEventScreenDrag) and ev.device == InputEvent.DEVICE_ID_EMULATION:
		return true
	if not grabbed and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return true
	return false

## 滑鼠移動量 → 轉多少（靈敏度在系統設定）
func turn(d: Vector2) -> Vector2:
	if _age < SETTLE or d.length() > JUMP:
		return Vector2.ZERO
	return d * float(Game.settings.msens)
