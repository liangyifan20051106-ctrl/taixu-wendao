extends Node

## 显示与横屏引导单例（阶段 2.1-r4 + W1-r3 Web 平台分支）
## 职责：
## 1. Android 平台启动时二次确认锁定 sensor_landscape（保持 2.1-r4 已验收逻辑不变）。
## 2. Web 平台走独立分支：避免调用 Web 后端不支持的原生屏幕/安全区/挖孔/方向接口，保留全部 12 个字段，
##    严格区分浏览器窗口尺寸与物理屏幕尺寸，并明确以 fallback_used = true 反映 Web 端占位语义。
## 3. 监听根视口尺寸变化并广播遥测。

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


func _build_web_telemetry() -> Dictionary:
	# Web 平台无法通过 Godot DisplayServer 取得真实物理屏幕尺寸、浏览器安全区与物理挖孔信息：
	# - window_size 表示浏览器窗口 / Canvas 尺寸；logical_viewport_size 表示 Godot 逻辑视口尺寸。
	# - screen_size 固定为占位值 Vector2i.ZERO，不代表真实物理屏幕尺寸（禁止用浏览器窗口尺寸冒充物理屏幕尺寸）。
	# - safe_area_raw 仅为占位值 Rect2i(Vector2i.ZERO, win_size)，不代表浏览器真实安全区。
	# - cutouts_count 固定为 0 仅为占位值，不代表浏览器已检测到真实无挖孔；orientation 固定为 -1。
	# - 因此 fallback_used 恒为 true，明确反映 Web 端上述硬件/安全区字段均为占位值。
	var fallback_used: bool = true
	var logical_size: Vector2 = FALLBACK_VIEWPORT_SIZE
	var vp: Viewport = get_viewport()
	if vp != null:
		var vis_size: Vector2 = vp.get_visible_rect().size
		if vis_size.x > 0.0 and vis_size.y > 0.0:
			logical_size = vis_size

	var win_size: Vector2i = DisplayServer.window_get_size()
	if win_size.x <= 0 or win_size.y <= 0:
		win_size = Vector2i(int(round(logical_size.x)), int(round(logical_size.y)))

	var engine_info: Dictionary = Engine.get_version_info()

	return {
		"engine_version": "%d.%d.%d-%s" % [
			int(engine_info.get("major", 0)),
			int(engine_info.get("minor", 0)),
			int(engine_info.get("patch", 0)),
			str(engine_info.get("status", "unknown"))
		],
		"os_name": OS.get_name(),
		"screen_idx": 0,
		"screen_pos": Vector2i.ZERO,
		"screen_size": Vector2i.ZERO,
		"window_pos": Vector2i.ZERO,
		"window_size": win_size,
		"logical_viewport_size": logical_size,
		"safe_area_raw": Rect2i(Vector2i.ZERO, win_size),
		"cutouts_count": 0,
		"orientation": -1,
		"fallback_used": fallback_used,
	}
	func refresh_telemetry() -> Dictionary:
	if OS.has_feature("web"):
		last_telemetry = _build_web_telemetry()
		EventBus.display_layout_updated.emit(last_telemetry)
		return last_telemetry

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
