extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _expect(value: bool, label_text: String) -> void:
	if value:
		print("[通过] " + label_text)
	else:
		failures += 1
		push_error("[失败] " + label_text)

func _run() -> void:
	var scene := load("res://scenes/MainMenu.tscn") as PackedScene
	_expect(scene != null, "主菜单场景可加载")
	if scene == null:
		quit(1)
		return
	var menu := scene.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	var stage := menu.get_node("ArtworkFit/Stage") as Control
	var art := stage.get_node("InkGateArtwork") as TextureRect
	_expect(art.texture != null and art.material is ShaderMaterial, "原画与实时着色器存在")
	_expect(absf(stage.size.x / stage.size.y - 16.0/9.0) < 0.02, "保留 16:9 构图")
	var modal := menu.get_node("Modal") as Control
	for option: String in [ "ContinueButton", "SettingsButton", "ExitButton" ]:
		var b := stage.get_node(option) as Button
		_expect(b.size.x > 60.0 and b.size.y > 26.0, option + " 有有效触控区域")
		b.pressed.emit()
		_expect(modal.visible, option + " 可打开相应面板")
		menu.call("_close_modal")
		_expect(not modal.visible and not b.disabled, option + " 可回到主菜单")
	menu.call("_on_menu_pressed", 2)
	menu.call("_toggle_motion")
	var m := art.material as ShaderMaterial
	_expect(is_equal_approx(float(m.get_shader_parameter("motion_strength")), 0.0), "动态关闭")
	menu.call("_toggle_motion")
	_expect(is_equal_approx(float(m.get_shader_parameter("motion_strength")), 1.0), "动态恢复")
	menu.call("_close_modal")
	var start_btn := stage.get_node("StartButton") as Button
	_expect(start_btn.size.x > 60.0 and start_btn.size.y > 26.0, "开始按钮存在触控区域")
	current_scene = menu
	start_btn.pressed.emit()
	await process_frame
	await process_frame
	_expect(current_scene != null and current_scene.name == "CharacterCreation", "开始游戏进入真实角色创建")
	if current_scene != null:
		current_scene.queue_free()
	await process_frame
	print("主菜单验证完成，失败数：", failures)
	quit(0 if failures == 0 else 1)
