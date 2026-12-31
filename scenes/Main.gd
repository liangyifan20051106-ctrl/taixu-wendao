extends Control

## 阶段 2.1-r4 最小启动验证主场景
## 验收目标：确认工程在 Godot 4.8-stable 可正常打开、无报错运行、响应基础触控并实时输出环境遥测。

@onready var _telemetry_label: Label = $CenterWrapper/Card/Margin/VBox/TelemetryLabel
@onready var _refresh_button: Button = $CenterWrapper/Card/Margin/VBox/ButtonRow/RefreshButton
@onready var _ping_label: Label = $CenterWrapper/Card/Margin/VBox/ButtonRow/PingLabel

var _tap_count: int = 0


func _ready() -> void:
	_refresh_button.pressed.connect(_on_refresh_pressed)
	EventBus.display_layout_updated.connect(_render_telemetry)
	_render_telemetry(DisplayBootstrap.refresh_telemetry())


func _on_refresh_pressed() -> void:
	_tap_count += 1
	_ping_label.text = "点击计数: %d" % _tap_count
	DisplayBootstrap.refresh_telemetry()


func _render_telemetry(t: Dictionary) -> void:
	var lines: PackedStringArray = PackedStringArray([
		"引擎版本: %s | 平台: %s | 回退模式: %s" % [
			str(t.get("engine_version", "")),
			str(t.get("os_name", "")),
			str(t.get("fallback_used", false))
		],
		"主屏幕索引: %s | 屏幕原点: %s | 物理屏幕: %s" % [
			str(t.get("screen_idx", 0)),
			str(t.get("screen_pos", Vector2i.ZERO)),
			str(t.get("screen_size", Vector2i.ZERO))
		],
		"游戏窗口原点: %s | 窗口物理尺寸: %s" % [
			str(t.get("window_pos", Vector2i.ZERO)),
			str(t.get("window_size", Vector2i.ZERO))
		],
		"逻辑视口尺寸: %s | 屏幕方向枚举: %s" % [
			str(t.get("logical_viewport_size", Vector2.ZERO)),
			str(t.get("orientation", -1))
		],
		"原始安全区 (物理坐标): %s | 挖孔数量: %s" % [
			str(t.get("safe_area_raw", Rect2i())),
			str(t.get("cutouts_count", 0))
		],
		"说明: 本场景为 2.1 启动验证页；完整安全区坐标逆变换与测试场景将在 2.2 交付。"
	])
	_telemetry_label.text = "\n".join(lines)