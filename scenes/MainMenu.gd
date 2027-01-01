extends Control
## W3 visual prototype only: isolated from Main.tscn / WebTest.tscn and W2 data.
## The approved composition is retained exactly; clear native interactive hit
## targets overlay only the four authored menu marks. The final asset pass can
## separate lettering from the illustration without changing these controls.

const ART := preload("res://assets/menu/ink_gate_menu.png")
const FOG_MASK := preload("res://assets/menu/atmosphere_masks.png")
const DETAIL_MASK := preload("res://assets/menu/detail_masks.png")
const NOISE := preload("res://assets/menu/ink_noise.png")
const MOTION_SHADER := preload("res://ui/menu/InkMenuMotion.gdshader")
const INK_FONT := preload("res://assets/fonts/NotoSerifCJKsc-Regular.otf")
const GUARD := preload("res://ui/components/WebViewportGuard.tscn")
const VIEW_ASPECT := 16.0 / 9.0
const OPTIONS: Array[String] = ["开始游戏", "继续游戏", "设置", "退出游戏"]
const OPTION_IDS: Array[String] = ["Start", "Continue", "Settings", "Exit"]

var _material: ShaderMaterial
var _animation_time: float = 0.0
var _motion_enabled: bool = true
var _stage: Control
var _art: TextureRect
var _buttons: Array[Button] = []
var _overlay: Control
var _panel: PanelContainer
var _modal_title: Label
var _modal_message: Label
var _motion_button: Button
var _confirm_button: Button
var _modal_return: Button
var _last_index: int = 0

func _ready() -> void:
	name = "MainMenu"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var border := ColorRect.new()
	border.color = Color("#151a20")
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(border)
	border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var fit := AspectRatioContainer.new()
	fit.name = "ArtworkFit"
	fit.ratio = VIEW_ASPECT
	fit.stretch_mode = AspectRatioContainer.STRETCH_FIT
	fit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fit)
	fit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_stage = Control.new()
	_stage.name = "Stage"
	_stage.clip_contents = true
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fit.add_child(_stage)

	_art = TextureRect.new()
	_art.name = "InkGateArtwork"
	_art.texture = ART
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_SCALE
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_art)
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_material = ShaderMaterial.new()
	_material.shader = MOTION_SHADER
	_material.set_shader_parameter("atmosphere_masks", FOG_MASK)
	_material.set_shader_parameter("detail_masks", DETAIL_MASK)
	_material.set_shader_parameter("ink_noise", NOISE)
	_art.material = _material

	for index in OPTIONS.size():
		_create_menu_button(index)
	_create_modal()
	_stage.resized.connect(_layout_modal)
	_layout_modal()

	# Web-only portrait hint. The existing baseline's independent scenes
	# and app orientation settings are otherwise unchanged.
	if OS.has_feature("web"):
		add_child(GUARD.instantiate())

func _process(delta: float) -> void:
	if _motion_enabled:
		_animation_time += minf(delta, 0.1)
		_material.set_shader_parameter("animation_time", _animation_time)

func _make_hover_style(fill_alpha: float, border_alpha: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.84, 0.88, 0.90, fill_alpha)
	s.border_color = Color(0.76, 0.29, 0.21, border_alpha)
	s.set_border_width_all(0)
	s.border_width_left = 3
	s.border_width_bottom = 1
	s.corner_radius_top_left = 2
	s.corner_radius_top_right = 2
	s.corner_radius_bottom_left = 2
	s.corner_radius_bottom_right = 2
	return s

func _create_menu_button(index: int) -> void:
	var btn := Button.new()
	btn.name = OPTION_IDS[index] + "Button"
	# Semantic text/tooltip remain available to keyboard input and screen
	# readers; the approved artwork supplies the actual painted labels.
	btn.text = OPTIONS[index]
	btn.tooltip_text = OPTIONS[index]
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_override("font", INK_FONT)
	btn.add_theme_font_size_override("font_size", 12)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		btn.add_theme_color_override(c, Color.TRANSPARENT)
	btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("hover", _make_hover_style(0.055, 0.62))
	btn.add_theme_stylebox_override("pressed", _make_hover_style(0.13, 0.92))
	btn.add_theme_stylebox_override("focus", _make_hover_style(0.020, 0.47))

	_stage.add_child(btn)
	# Normalized 16:9 coordinates match painted UI. The hit regions are
	# non-overlapping and generous, with no reliance on mouse hover.
	btn.anchor_left = 0.735
	btn.anchor_right = 0.974
	var top := 0.620 + 0.079 * float(index)
	btn.anchor_top = top
	btn.anchor_bottom = top + 0.068
	btn.offset_left = 0
	btn.offset_right = 0
	btn.offset_top = 0
	btn.offset_bottom = 0
	btn.pressed.connect(_on_menu_pressed.bind(index))
	_buttons.append(btn)

func _dialog_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.105, 0.13, 0.16, 0.97)
	s.border_color = Color(0.52, 0.57, 0.59, 0.88)
	s.set_border_width_all(1)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	s.shadow_size = 20
	s.content_margin_left = 42
	s.content_margin_right = 42
	s.content_margin_top = 35
	s.content_margin_bottom = 35
	return s

func _create_modal() -> void:
	_overlay = Control.new()
	_overlay.name = "Modal"
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.012, 0.018, 0.027, 0.63)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_panel = PanelContainer.new()
	_panel.name = "ModalPanel"
	_panel.add_theme_stylebox_override("panel", _dialog_style())
	center.add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 25)
	_panel.add_child(col)

	_modal_title = Label.new()
	_modal_title.add_theme_font_override("font", INK_FONT)
	_modal_title.add_theme_font_size_override("font_size", 44)
	_modal_title.add_theme_color_override("font_color", Color("#e3e3dc"))
	_modal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_modal_title)

	var rule := HSeparator.new()
	col.add_child(rule)

	_modal_message = Label.new()
	_modal_message.add_theme_font_override("font", INK_FONT)
	_modal_message.add_theme_font_size_override("font_size", 30)
	_modal_message.add_theme_color_override("font_color", Color("#c5cac8"))
	_modal_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_modal_message)

	_motion_button = _new_dialog_button("动态效果：开启")
	_motion_button.name = "MotionToggle"
	_motion_button.pressed.connect(_toggle_motion)
	col.add_child(_motion_button)

	_confirm_button = _new_dialog_button("确认退出")
	_confirm_button.name = "ConfirmExit"
	_confirm_button.pressed.connect(_confirm_exit)
	col.add_child(_confirm_button)

	_modal_return = _new_dialog_button("返回")
	_modal_return.name = "Return"
	_modal_return.pressed.connect(_close_modal)
	col.add_child(_modal_return)
	_overlay.hide()

func _new_dialog_button(label_text: String) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size.y = 76.0
	btn.add_theme_font_override("font", INK_FONT)
	btn.add_theme_font_size_override("font_size", 31)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		btn.add_theme_color_override(c, Color("#e1e4df"))
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.18, 0.22, 0.24, 1.0)
	bg.set_border_width_all(1)
	bg.border_color = Color(0.47, 0.51, 0.52, 0.75)
	btn.add_theme_stylebox_override("normal", bg)
	btn.add_theme_stylebox_override("hover", _make_hover_style(0.12, 0.9))
	btn.add_theme_stylebox_override("pressed", _make_hover_style(0.18, 0.9))
	btn.add_theme_stylebox_override("focus", _make_hover_style(0.08, 0.7))
	return btn

func _layout_modal() -> void:
	if _panel == null:
		return
	_panel.custom_minimum_size.x = clampf(size.x * 0.43, 570.0, 840.0)
	_modal_message.custom_minimum_size.x = _panel.custom_minimum_size.x - 98.0

func _on_menu_pressed(index: int) -> void:
	_last_index = index
	match index:
		0:
			_open_modal("踏入仙途", "角色创建尚未接入。下一阶段将选择出身、灵根与先天禀赋，再进入青云州。", false, false)
		1:
			_open_modal("继续游戏", "当前仅为主菜单原型，尚未接入存档系统。不会修改或覆盖既有存档。", false, false)
		2:
			_open_modal("设置", "动态效果可独立关闭，便于低性能设备或不喜欢动效的玩家。", true, false)
		3:
			if OS.has_feature("web"):
				_open_modal("退出游戏", "这是网页试玩，若要结束体验，请关闭浏览器页面。", false, false)
			else:
				_open_modal("退出游戏", "确定离开太虚仙途？", false, true)

func _open_modal(title_text: String, msg: String, show_motion: bool, show_exit: bool) -> void:
	for btn in _buttons:
		btn.disabled = true
	_modal_title.text = title_text
	_modal_message.text = msg
	_motion_button.visible = show_motion
	_confirm_button.visible = show_exit
	_motion_button.text = "动态效果：开启" if _motion_enabled else "动态效果：关闭"
	_overlay.show()
	_modal_return.grab_focus()

func _close_modal() -> void:
	_overlay.hide()
	for btn in _buttons:
		btn.disabled = false
	_buttons[_last_index].grab_focus()

func _toggle_motion() -> void:
	_motion_enabled = not _motion_enabled
	_material.set_shader_parameter("motion_strength", 1.0 if _motion_enabled else 0.0)
	_motion_button.text = "动态效果：开启" if _motion_enabled else "动态效果：关闭"

func _confirm_exit() -> void:
	if not OS.has_feature("web"):
		get_tree().quit()

func _unhandled_key_input(event: InputEvent) -> void:
	if _overlay.visible and event.is_action_pressed("ui_cancel"):
		_close_modal()
		get_viewport().set_input_as_handled()
