class_name BattleSettings
extends CssPage
## 戰場裡的「設定」：按左上的「設定」鍵打開，遊戲暫停，關掉就接著打。內容和選單的系統設定共用（ui/settings_page.gd）。
## 戰場自己處理多點觸控，選單的按鍵卻要把觸控當成滑鼠點擊才按得動，所以開著的時候切換這個設定，關掉時切回來。

signal closed
signal edit_asked                # 要在這個戰場上編輯按鍵配置（關掉面板，遊戲繼續暫停，battle.gd 接手）
signal restyled                  # 可能換了戰場畫面的介面風格：介面照新的畫（遊戲暫停中也看得到）

var view: PixelView              # 戰場的畫面：改了像素大小、描邊等選項立刻套用
var notice := ""                 # 打開時標題旁邊的提示（切到背景自動暫停時）
var _page := SettingsPage.new(self, true)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP      # 面板以外的地方點下去不能傳到戰場
	get_tree().paused = true
	Input.emulate_mouse_from_touch = true
	get_viewport().size_changed.connect(reload)
	_page.notice = notice
	reload()

func reload() -> void:
	var keep := _scroll_state()
	_s = get_viewport_rect().size
	position = Vector2.ZERO
	size = _s
	_fresh("settings")
	Game.apply(view)
	restyled.emit()
	_page.build_side()
	if not keep.is_empty():
		_restore_scroll.call_deferred(_ui, keep)
	_let_lists_scroll()

## 電腦版：Esc 打開，再按一次關掉
func _unhandled_key_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ab_settings"):
		get_viewport().set_input_as_handled()
		close_settings()

func close_settings() -> void:
	Game.save_settings()
	Input.emulate_mouse_from_touch = false
	closed.emit()
	queue_free()

## 編輯第 slot 組自訂配置：面板先收掉，存好或取消之後會再打開
func edit_layout(slot: int) -> void:
	Game.save_settings()
	Game.edit_slot = slot
	Input.emulate_mouse_from_touch = false
	tree_exited.connect(func(): edit_asked.emit(), CONNECT_ONE_SHOT)      # 等這一頁真的離開（會解除暫停）才開始編輯
	queue_free()

func _exit_tree() -> void:
	get_tree().paused = false
