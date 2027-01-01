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
	panel.draft["name"] = "谢云"
	panel.call("_jump_step",1)
	panel.call("_choose_root",1)
	panel.call("_toggle_element",1)
	check(not R.valid_elements(1,panel.draft["elements"]),"双灵根不完整时阻止确认")
	panel.call("_toggle_element",3)
	check(R.valid_elements(1,panel.draft["elements"]),"灵根替换有效")
	panel.call("_jump_step",2)
	panel.call("_choose_option","childhood",5)
	panel.call("_jump_step",3)
	panel.call("_choose_option","talents",3,3)
	panel.call("_jump_step",4)
	panel.call("_choose_option","flaws",3,2)
	panel.call("_jump_step",5)
	panel.call("_choose_option","aspiration",4)
	panel.call("_jump_step",6)
	panel.call("_advance")
	check(not panel.created_profile.is_empty(),"确认命格并进入验灵")
	check(panel.created_profile.get("childhood_id")=="quake" and panel.created_profile.get("aspiration_id")=="truth","经历与志向独立保存")
	panel.call("_finish_intro","observe")
	check(panel.created_profile["opening_choice"]=="observe","开场选择写入临时角色草案")
	panel.call("_previous")
	check(panel.created_profile.is_empty(),"返回命格清空临时已确认角色")
	panel.queue_free()
	await process_frame
	print("角色创建验证完成，失败数：",errors)
	quit(0 if errors==0 else 1)
