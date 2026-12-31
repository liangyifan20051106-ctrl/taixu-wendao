
extends Control

## 《太虚问道》W1-r3 独立 Web 通道与中文字体基线验证场景
## 设计说明：
## 1. 独立采集引擎版本、平台、逻辑视口与 Canvas 尺寸，不依赖 Android 屏幕遥测。
## 2. 全屏请求在 gui_input 按下事件中同步直接发起，不使用延迟定时器发起请求。
## 3. 请求期间禁止重复发起，并结合事件消费与防抖避免鼠标与触摸重复触发。
## 4. Web 端通过浏览器 DOM（document.fullscreenElement）核实真实全屏状态，区分成功/失败/超时，失败或超时后允许重试，浏览器外部退出全屏时自动重新同步。

enum FullscreenRequestState {
	IDLE,
	REQUESTING_ENTER,
	REQUESTING_EXIT,
}

const FULLSCREEN_TIMEOUT_SEC := 1.5
const FULLSCREEN_DEBOUNCE_MSEC := 300
const IDLE_FS_SYNC_INTERVAL_SEC := 0.25
const CARD_MARGIN_X := 24.0
const CARD_MARGIN_Y := 24.0
const CARD_MIN_WIDTH := 320.0
const CARD_MAX_WIDTH := 1120.0
const CARD_MIN_HEIGHT := 220.0

@onready var _card: PanelContainer = $CenterWrapper/Card
@onready var _margin: ScrollContainer = $CenterWrapper/Card/Margin
@onready var _vbox: VBoxContainer = $CenterWrapper/Card/Margin/VBox
@onready var _telemetry_label: Label = $CenterWrapper/Card/Margin/VBox/TelemetryLabel
@onready var _fullscreen_status_label: Label = $CenterWrapper/Card/Margin/VBox/FullscreenStatusLabel
@onready var _fullscreen_button: Button = $CenterWrapper/Card/Margin/VBox/ButtonRow/FullscreenButton
@onready var _refresh_button: Button = $CenterWrapper/Card/Margin/VBox/ButtonRow/RefreshButton
@onready var _ping_label: Label = $CenterWrapper/Card/Margin/VBox/ButtonRow/PingLabel

var _tap_count: int = 0
var _fs_state: FullscreenRequestState = FullscreenRequestState.IDLE
var _fs_elapsed: float = 0.0
var _idle_fs_poll_elapsed: float = 0.0
var _last_fs_trigger_msec: int = -1000
var _last_known_fullscreen: bool = false


func _ready() -> void:
	_fullscreen_button.gui_input.connect(_on_fullscreen_button_gui_input)
	_refresh_button.pressed.connect(_on_refresh_pressed)

	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_size_changed):
		vp.size_changed.connect(_on_viewport_size_changed)

	_render_web_info()
	_sync_idle_fullscreen_ui()
	_update_card_layout()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		if _fs_state == FullscreenRequestState.IDLE:
			_sync_external_fullscreen_change()


func _process(delta: float) -> void:
	if _fs_state == FullscreenRequestState.IDLE:
		_idle_fs_poll_elapsed += delta
		if _idle_fs_poll_elapsed >= IDLE_FS_SYNC_INTERVAL_SEC:
			_idle_fs_poll_elapsed = 0.0
			_sync_external_fullscreen_change()
		return

	_fs_elapsed += delta
	var actual_fs: bool = _query_actual_fullscreen()

	if _fs_state == FullscreenRequestState.REQUESTING_ENTER and actual_fs:
		_fs_state = FullscreenRequestState.IDLE
		_fs_elapsed = 0.0
		_last_known_fullscreen = true
		_fullscreen_button.text = "退出全屏"
		_fullscreen_status_label.text = "全屏状态：已确认进入全屏模式（成功）"
		_render_web_info()
		_update_card_layout()
		return

	if _fs_state == FullscreenRequestState.REQUESTING_EXIT and not actual_fs:
		_fs_state = FullscreenRequestState.IDLE
		_fs_elapsed = 0.0
		_last_known_fullscreen = false
		_fullscreen_button.text = "切换全屏"
		_fullscreen_status_label.text = "全屏状态：已确认退出全屏模式（成功）"
		_render_web_info()
		_update_card_layout()
		return

	if _fs_elapsed >= FULLSCREEN_TIMEOUT_SEC:
		var was_entering: bool = (_fs_state == FullscreenRequestState.REQUESTING_ENTER)
		_fs_state = FullscreenRequestState.IDLE
		_fs_elapsed = 0.0
		_last_known_fullscreen = actual_fs
		_fullscreen_button.text = "退出全屏" if actual_fs else "切换全屏"
		if was_entering:
			_fullscreen_status_label.text = "全屏状态：进入全屏超时或被浏览器拒绝（不影响正常游玩，可再次点击重试）"
		else:
			_fullscreen_status_label.text = "全屏状态：退出全屏超时，可再次点击重试或使用浏览器自带手势/按键退出"
		_update_card_layout()

func _on_viewport_size_changed() -> void:
	_render_web_info()
	if _fs_state == FullscreenRequestState.IDLE:
		_sync_external_fullscreen_change()
	_update_card_layout()


func _on_refresh_pressed() -> void:
	_tap_count += 1
	_ping_label.text = "触控计数: %d" % _tap_count
	_render_web_info()
	if _fs_state == FullscreenRequestState.IDLE:
		_sync_idle_fullscreen_ui()
	_update_card_layout()


func _on_fullscreen_button_gui_input(event: InputEvent) -> void:
	var is_press: bool = false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		is_press = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not mb.is_echo()
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		is_press = st.pressed

	if not is_press:
		return

	_fullscreen_button.accept_event()

	# 请求进行中禁止重复发起，待确认或超时恢复 IDLE 后可再次尝试
	if _fs_state != FullscreenRequestState.IDLE:
		return

	# 防抖避免同一点击同时触发鼠标与触摸事件
	var now_msec: int = Time.get_ticks_msec()
	if now_msec - _last_fs_trigger_msec < FULLSCREEN_DEBOUNCE_MSEC:
		return
	_last_fs_trigger_msec = now_msec

	# 在有效用户输入事件回调内同步直接发起全屏请求
	_request_fullscreen_toggle_direct()


func _request_fullscreen_toggle_direct() -> void:
	if OS.has_feature("web") and not _is_browser_fullscreen_supported():
		_fs_state = FullscreenRequestState.IDLE
		_fs_elapsed = 0.0
		_fullscreen_status_label.text = "全屏状态：当前浏览器不支持或已禁用全屏接口（失败，不影响正常游玩，可再次点击重试）"
		_update_card_layout()
		return

	var actual_fs: bool = _query_actual_fullscreen()
	_last_known_fullscreen = actual_fs
	_fs_elapsed = 0.0

	if actual_fs:
		_fs_state = FullscreenRequestState.REQUESTING_EXIT
		_fullscreen_status_label.text = "全屏状态：正在请求退出全屏，等待浏览器确认..."
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		_fs_state = FullscreenRequestState.REQUESTING_ENTER
		_fullscreen_status_label.text = "全屏状态：正在向浏览器请求进入全屏，等待确认..."
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
