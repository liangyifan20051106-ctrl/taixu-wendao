extends Node

## 显示与横屏引导单例（阶段 2.1-r4）
## 职责：
## 1. Android 平台启动时二次确认锁定 sensor_landscape（与 project.godot orientation=4 保持一致）。
## 2. 监听根视口尺寸变化，安全采集当前屏幕/窗口/逻辑视口基础遥测信息并广播（含异常一致性回退）。
## 注意：完整 SafeAreaContainer 坐标逆变换与独立测试场景将在验收点 2.2 交付。

const FALLBACK_SCREEN_SIZE := Vector2i(1920, 1080)
const FALLBACK_VIEWPORT_SIZE := Vector2(1920.0, 1080.0)

var last_telemetry: Dictionary = {}


func _ready() -> void:
	_enforce_android_landscape()
	var root_viewport: Viewport = get_viewport()
	if root_viewport != null and not root_viewport.size_changed.is_connected(_on_viewport_size_changed):
		root_viewport.size_changed.connect(_on_viewport_size_changed)
	refresh_telemetry()


func _enforce_android_landscape() -> void:
	if OS.get_name() == "Android":
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)


func _on_viewport_size_changed() -> void:
	refresh_telemetry()


func refresh_telemetry() -> Dictionary:
	var screen_count: int = DisplayServer.get_screen_count()
	var screen_idx: int = DisplayServer.window_get_current_screen()
	var fallback_used: bool = false

	var screen_pos: Vector2i = Vector2i.ZERO
	var screen_size: Vector2i = FALLBACK_SCREEN_SIZE
	var safe_area: Rect2i = Rect2i(Vector2i.ZERO, screen_size)
	var cutouts: Array[Rect2] = []
	var orientation: int = -1

	if screen_count <= 0 or screen_idx < 0 or screen_idx >= screen_count:
		fallback_used = true
	else:
		screen_pos = DisplayServer.screen_get_position(screen_idx)
		var raw_screen_size: Vector2i = DisplayServer.screen_get_size(screen_idx)
		if raw_screen_size.x <= 0 or raw_screen_size.y <= 0:
			screen_size = FALLBACK_SCREEN_SIZE
			safe_area = Rect2i(Vector2i.ZERO, screen_size)
			cutouts = []
			fallback_used = true
		else:
			screen_size = raw_screen_size
			var raw_safe_area: Rect2i = DisplayServer.get_display_safe_area(screen_idx)
			if raw_safe_area.size.x <= 0 or raw_safe_area.size.y <= 0:
				safe_area = Rect2i(Vector2i.ZERO, screen_size)
				fallback_used = true
			else:
				safe_area = raw_safe_area
			cutouts = DisplayServer.get_display_cutouts(screen_idx)
		orientation = DisplayServer.screen_get_orientation(screen_idx)

	var win_pos: Vector2i = DisplayServer.window_get_position()
	var win_size: Vector2i = DisplayServer.window_get_size()
	if win_size.x <= 0 or win_size.y <= 0:
		win_size = screen_size
		fallback_used = true

	var logical_size: Vector2 = FALLBACK_VIEWPORT_SIZE
	var vp: Viewport = get_viewport()
	if vp != null:
		var vis_size: Vector2 = vp.get_visible_rect().size
		if vis_size.x > 0.0 and vis_size.y > 0.0:
			logical_size = vis_size
		else:
			fallback_used = true
	else:
		fallback_used = true

	var engine_info: Dictionary = Engine.get_version_info()

	last_telemetry = {
		"engine_version": "%d.%d.%d-%s" % [
			int(engine_info.get("major", 0)),
			int(engine_info.get("minor", 0)),
			int(engine_info.get("patch", 0)),
			str(engine_info.get("status", "unknown"))
		],
		"os_name": OS.get_name(),
		"screen_idx": screen_idx,
		"screen_pos": screen_pos,
		"screen_size": screen_size,
		"window_pos": win_pos,
		"window_size": win_size,
		"logical_viewport_size": logical_size,
		"safe_area_raw": safe_area,
		"cutouts_count": cutouts.size(),
		"orientation": orientation,
		"fallback_used": fallback_used,
	}
	EventBus.display_layout_updated.emit(last_telemetry)
	return last_telemetry