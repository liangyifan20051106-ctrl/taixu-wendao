extends CanvasLayer

## W1-r3 Web 横屏建议浮层
## 规则：
## 1. 仅在 Web 平台生效，不干扰 Android 2.1-r4 已验收逻辑。
## 2. 检测到竖屏（width < height）时自动显示横屏建议提示。
## 3. 转回横屏（width >= height）时自动隐藏。
## 4. 不假设浏览器允许强制锁定方向，且允许玩家点击按钮临时关闭提示继续浏览。

const CARD_MARGIN_X := 24.0
const CARD_MIN_WIDTH := 280.0
const CARD_MAX_WIDTH := 720.0

@onready var _overlay: ColorRect = $Overlay
@onready var _card: PanelContainer = $Overlay/Center/Card
@onready var _dismiss_button: Button = $Overlay/Center/Card/Margin/VBox/DismissButton

var _dismissed_in_portrait: bool = false


func _ready() -> void:
	_overlay.visible = false
	_dismiss_button.pressed.connect(_on_dismiss_pressed)

	if not OS.has_feature("web"):
		return

	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_update_orientation_hint):
		vp.size_changed.connect(_update_orientation_hint)
	_update_orientation_hint()


func _update_orientation_hint() -> void:
	if not OS.has_feature("web"):
		_overlay.visible = false
		return

	var vp: Viewport = get_viewport()
	if vp == null:
		return

	var vp_size: Vector2 = vp.get_visible_rect().size
	if vp_size.x > 0.0:
		var available_width: float = maxf(vp_size.x - CARD_MARGIN_X * 2.0, 0.0)
		var min_width: float = minf(CARD_MIN_WIDTH, available_width)
		_card.custom_minimum_size.x = clampf(available_width, min_width, CARD_MAX_WIDTH)

	var is_portrait: bool = vp_size.y > vp_size.x and vp_size.x > 0.0

	if not is_portrait:
		_dismissed_in_portrait = false
		_overlay.visible = false
	else:
		_overlay.visible = not _dismissed_in_portrait


func _on_dismiss_pressed() -> void:
	_dismissed_in_portrait = true
	_overlay.visible = false
