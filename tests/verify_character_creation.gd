extends SceneTree

const R := preload("res://core/CharacterCreationRules.gd")
var errors: int = 0

func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, msg: String) -> void:
	if ok:
		print("[通过] ",msg)
	else:
		errors += 1
		push_error("[失败] "+msg)

func _run() -> void:
	var draft := R.default_draft()
	check(not R.validate_draft(draft),"空姓名不可确认")
	draft["name"] = "云行"
	check(R.validate_draft(draft),"合法默认命格")
	check(R.points_left(draft)==1,"默认预算剩余1点")
	check(not R.valid_elements(1,[0,0]),"禁止重复灵根")
	check(R.valid_elements(3,[0,1,2,3,4]),"五灵根完整合法")
	var p := R.make_profile(draft)
	check(p["attributes"]["attack"] == 13,"禀赋改变初始攻击")
	draft["flaws"] = [0]
	p = R.make_profile(draft)
	check(p["attributes"]["max_qi"] == 24 and R.points_left(draft)==3,"缺陷影响属性并返还点数")
	draft["talents"] = [0,0]
	check(not R.validate_draft(draft),"不允许重复禀赋")
	draft["talents"] = [0,1,2,3]
	check(not R.validate_draft(draft),"不允许超过三项禀赋")
	draft["talents"] = [0,1,6]
	draft["flaws"] = []
	check(not R.validate_draft(draft),"超出预算不可确认")
	draft["flaws"] = [0,4]
	check(R.validate_draft(draft),"选择缺陷后可以满足预算")
	draft["flaws"] = [0,1,2]
	check(not R.validate_draft(draft),"不允许超过两项缺陷")
	var d0:=R.default_draft()
	d0["name"]="形象测试"
	var d_stats:=R.attribute_preview(d0)
	for idx in R.APPEARANCES.size():
		d0["appearance"]=idx
		check(R.validate_draft(d0) and R.attribute_preview(d0)==d_stats,"固定形象 %d 合法且无数值影响"%idx)
	d0["appearance"]=4
	check(not R.validate_draft(d0),"非法形象编号拒绝确认")
	var valid_count := 0
	var invalid_count := 0
	for mode in R.MODES.size():
		for origin in R.ORIGINS.size():
			for root_idx in R.ROOT_PROFILES.size():
				for child in R.CHILDHOODS.size():
					for talent in R.TALENTS.size():
						var d := R.default_draft()
						d["name"] = "测试"
						d["mode"] = mode
						d["origin"] = origin
						d["root_profile"] = root_idx
						d["elements"] = range(int(R.ROOT_PROFILES[root_idx]["count"]))
						d["childhood"] = child
						d["talents"] = [talent]
						var q := R.make_profile(d)
						if R.points_left(d) < 0:
							invalid_count += 1
							if not q.is_empty():
								errors += 1
						else:
							valid_count += 1
							if q.is_empty() or int(q["starting_stones"]) < 0 or int(q["attributes"]["max_hp"]) <= 0:
								errors += 1
	check(valid_count + invalid_count == 7680 and invalid_count > 0 and errors == 0, "%d 合法、%d 超预算组合正确处理" % [valid_count,invalid_count])
	var scene := load("res://scenes/CharacterCreation.tscn") as PackedScene
	check(scene != null,"角色创建场景可加载")
	var panel := scene.instantiate()
	root.add_child(panel)
	await process_frame
	await process_frame
	check(panel._scroll.scroll_deadzone == 18,"触屏滚动死区已设置")
	check(panel._body.mouse_filter == Control.MOUSE_FILTER_PASS,"选项容器允许拖动事件传递")
	check(R.validate_name(panel.draft["name"]),"首次进入生成随机有效姓名")
	var old_name: String = panel.draft["name"]
	panel.call("_random_name")
	check(panel.draft["name"] != old_name,"随机姓名可以重新生成")
	var old_appearance: int = panel.draft["appearance"]
	var old_stats := R.attribute_preview(panel.draft)
	panel.call("_random_appearance")
	check(panel.draft["appearance"] != old_appearance and R.attribute_preview(panel.draft) == old_stats,"随机形象更换外观而不改变属性")
	for i in R.APPEARANCES.size():
		panel.call("_choose_preset",i)
		check(panel.draft["appearance"]==i and panel._avatar._appearance==i,"完整形象 %d 切换成功"%i)
		panel._avatar.play_greeting()
		check(panel._avatar._sprite.texture.atlas==panel._avatar.GREET,"形象 %d 切换完整行礼帧"%i)
		panel._avatar.call("_end_greeting")
		check(panel._avatar._sprite.texture.atlas==panel._avatar.IDLE,"形象 %d 返回完整待机帧"%i)
		panel._avatar.play_special()
		check(panel._avatar._special and panel._avatar._sprite.texture.atlas==panel._avatar.SPECIAL,"形象 %d 专属动作帧"%i)
		panel._avatar.call("_end_greeting")
	panel.call("_jump_step",1)
	await process_frame
	await process_frame
	var pass_count := 0
	for grid in panel._body.get_children():
		if grid is GridContainer:
			for c in grid.get_children():
				if c is Button and c.mouse_filter == Control.MOUSE_FILTER_PASS:
					pass_count += 1
	check(pass_count == R.ORIGINS.size(),"全部出身按钮允许拖动事件传递")
	for step in range(8):
		panel.call("_jump_step",step)
		await process_frame
		await process_frame
		check(panel._body.size.y <= panel._scroll.size.y + 1.0,"默认布局第 %d 步无需拖动滚动条"%(step+1))
	panel.draft["name"] = "谢云"
	panel.call("_jump_step",2)
	panel.call("_choose_root",1)
	panel.call("_toggle_element",1)
	check(not R.valid_elements(1,panel.draft["elements"]),"双灵根不完整时阻止确认")
	panel.call("_toggle_element",3)
	check(R.valid_elements(1,panel.draft["elements"]),"灵根替换有效")
	panel.call("_jump_step",3)
	panel.call("_choose_option","childhood",5)
	panel.call("_jump_step",4)
	panel.call("_choose_option","talents",3,3)
	panel.call("_jump_step",5)
	panel.call("_choose_option","flaws",3,2)
	panel.call("_jump_step",6)
	panel.call("_choose_option","aspiration",4)
	panel.call("_jump_step",7)
	panel.call("_advance")
	check(not panel.created_profile.is_empty(),"确认命格并进入验灵")
	check(panel.created_profile.get("appearance_id")==R.APPEARANCES[panel.draft["appearance"]]["id"],"确认后保留所选完整形象")
	check(panel.created_profile.get("childhood_id")=="quake" and panel.created_profile.get("aspiration_id")=="truth","经历与志向独立保存")
	panel.call("_finish_intro","observe")
	check(panel.created_profile["opening_choice"]=="observe","开场选择写入临时角色草案")
	panel.call("_previous")
	check(panel.created_profile.is_empty(),"返回命格清空临时已确认角色")
	panel.queue_free()
	await process_frame
	print("角色创建验证完成，失败数：",errors)
	quit(0 if errors==0 else 1)
