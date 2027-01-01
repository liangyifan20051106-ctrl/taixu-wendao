extends Control
## Native touch-friendly prototype for the confirmed character-creation flow.
## A draft is ephemeral; no save system or actual cultivation advancement yet.

const RULES := preload("res://core/CharacterCreationRules.gd")
const FNT := preload("res://assets/fonts/NotoSerifCJKsc-Regular.otf")
const ART := preload("res://assets/character/spirit_altar.png")
const ORIGIN_ART := preload("res://assets/character/origin_atlas.png")
const BACKPLATE := preload("res://assets/character/ink_backplate.png")
const AVATAR := preload("res://ui/components/FixedAvatar.gd")
const GUARD := preload("res://ui/components/WebViewportGuard.tscn")
const STEPS: Array[String] = ["形象","出身", "灵根", "经历", "禀赋", "缺陷", "志向", "定命"]
const STEPTITLES: Array[String] = ["初见道身","身世来历", "五行灵根", "往昔旧事", "先天所长", "亦有所缺", "心之所向", "命格初定"]
const PALE := Color("#233333")
const SOFT := Color("#556663")
const BRONZE := Color("#745e43")
const VERMILION := Color("#9b3c2e")

var draft: Dictionary = RULES.default_draft()
var created_profile: Dictionary = {}
var opening_choice: String = ""
var _step: int = 0
const LAST_STEP := 7
const IVORY := Color("#f9efd9")
const JADE := Color("#3a605a")
var _portrait: TextureRect
var _avatar: Control
var _profile_stats: Label
var _portrait_caption: Label
var _step_header: Label
var _step_hint: Label
var _status: Label
var _summary: Label
var _body: VBoxContainer
var _scroll: ScrollContainer
var _next: Button
var _back: Button
var _steps: Array[Button] = []
var _name_edit: LineEdit
var _stage: Control
var _intro: bool = false

func _ready() -> void:
	name = "CharacterCreation"
	if str(draft.get("name","")).is_empty():
		draft["name"] = RULES.random_name()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var surround := TextureRect.new()
	surround.texture = BACKPLATE
	surround.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	surround.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	surround.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(surround)
	surround.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fit := AspectRatioContainer.new()
	fit.ratio = 16.0 / 9.0
	fit.stretch_mode = AspectRatioContainer.STRETCH_FIT
	fit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fit)
	fit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.clip_contents = true
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fit.add_child(_stage)
	var paper := TextureRect.new()
	paper.texture = BACKPLATE
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.stretch_mode = TextureRect.STRETCH_SCALE
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_portrait)
	_set_rect(_portrait,0.008,0.014,0.338,0.986)
	_avatar = AVATAR.new()
	_stage.add_child(_avatar)
	_set_rect(_avatar,0.012,0.018,0.335,0.986)
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rim := StyleBoxFlat.new()
	rim.bg_color = Color(0,0,0,0)
	rim.border_color = Color("#85735c")
	rim.set_border_width_all(3)
	rim.set_corner_radius_all(4)
	frame.add_theme_stylebox_override("panel",rim)
	_stage.add_child(frame)
	_set_rect(frame,0.008,0.014,0.992,0.986)
	var caption_bar := PanelContainer.new()
	caption_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var capstyle := StyleBoxFlat.new()
	capstyle.bg_color = Color(0.08,0.16,0.16,0.82)
	capstyle.border_color = Color("#b5a27d")
	capstyle.set_border_width_all(2)
	caption_bar.add_theme_stylebox_override("panel",capstyle)
	_stage.add_child(caption_bar)
	_set_rect(caption_bar,0.03,0.88,0.317,0.958)
	_portrait_caption = _label("",32,IVORY)
	_portrait_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portrait_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption_bar.add_child(_portrait_caption)
	_refresh_portrait()

	var content := VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override("separation", 8)
	_stage.add_child(content)
	_set_rect(content, 0.36, 0.025, 0.976, 0.970)

	var eyebrow := _label("太 虚 问 道  ·  命 格 册",26,IVORY)
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(eyebrow)
	_step_header = _label("",42,IVORY)
	_step_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_step_header)
	content.add_child(HSeparator.new())
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	content.add_child(tabs)
	for i in STEPS.size():
		var step_btn := _button(STEPS[i], 26, 48)
		step_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		step_btn.pressed.connect(_jump_step.bind(i))
		tabs.add_child(step_btn)
		_steps.append(step_btn)

	_step_hint = _label("",23,SOFT)
	_step_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_step_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_step_hint)

	_scroll = ScrollContainer.new()
	_scroll.name = "ChoicesScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 18
	content.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.name = "Choices"
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.mouse_filter = Control.MOUSE_FILTER_PASS
	_body.add_theme_constant_override("separation", 8)
	_scroll.add_child(_body)

	content.add_child(HSeparator.new())
	_summary = _label("",25,BRONZE)
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_summary)
	_profile_stats = _label("",25,PALE)
	_profile_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_profile_stats)
	_status = _label("",23,VERMILION)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size.y = 28
	content.add_child(_status)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 18)
	content.add_child(controls)
	_back = _button("返回主菜单",30,62)
	_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_back.pressed.connect(_previous)
	controls.add_child(_back)
	_next = _button("下一步",32,62,true)
	_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next.pressed.connect(_advance)
	controls.add_child(_next)
	_render()
	if OS.has_feature("web"):
		add_child(GUARD.instantiate())

func _set_rect(c: Control, l: float, t: float, r: float, b: float) -> void:
	c.anchor_left = l
	c.anchor_top = t
	c.anchor_right = r
	c.anchor_bottom = b
	c.offset_left = 0
	c.offset_top = 0
	c.offset_right = 0
	c.offset_bottom = 0

func _label(text_value: String, size_value: int, color_value: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text_value
	lbl.add_theme_font_override("font",FNT)
	lbl.add_theme_font_size_override("font_size",size_value)
	lbl.add_theme_color_override("font_color",color_value)
	return lbl

func _stroke_style(selected: bool, hover: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = JADE if selected else Color("#f0e9d9")
	if hover:
		sb.bg_color = Color("#4c756c") if selected else Color("#e0e5d3")
	sb.border_color = Color("#af8e5d") if selected else Color("#ab9b80")
	sb.set_border_width_all(2 if selected else 1)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	return sb

func _button(label_text: String, font_size: int, height: float, selected: bool = false) -> Button:
	var b := Button.new()
	b.text = label_text
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.custom_minimum_size.y = height
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", FNT)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_font_size_override("outline_size", 0)
	_style_button(b,selected)
	return b

func _style_button(b: Button, selected: bool) -> void:
	for c in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(c, IVORY if selected else PALE)
	b.add_theme_color_override("font_disabled_color",Color("#888b80"))
	b.add_theme_stylebox_override("normal",_stroke_style(selected))
	b.add_theme_stylebox_override("hover",_stroke_style(selected,true))
	b.add_theme_stylebox_override("pressed",_stroke_style(selected,true))
	b.add_theme_stylebox_override("focus",_stroke_style(selected,true))

func _atlas(texture: Texture2D, idx: int, cols: int, rows: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	var w := float(texture.get_width()) / cols
	var h := float(texture.get_height()) / rows
	atlas.region = Rect2(float(idx % cols) * w, floorf(float(idx) / cols) * h, w, h)
	atlas.filter_clip = true
	return atlas

func _refresh_portrait() -> void:
	_portrait.texture = ART
	_avatar.visible = true
	_portrait.visible = false
	_avatar.set_appearance(int(draft["appearance"]))
	var appearance: Dictionary = RULES.APPEARANCES[int(draft["appearance"])]
	_portrait_caption.text = str(appearance["name"]) + "  ·  " + str(draft["name"])

func _clear_body() -> void:
	for node in _body.get_children():
		_body.remove_child(node)
		node.queue_free()
	_scroll.scroll_vertical = 0

func _render(preserve_scroll: bool = false) -> void:
	var prior_scroll := _scroll.scroll_vertical if preserve_scroll else 0
	_clear_body()
	_intro = false
	_step_header.text = STEPTITLES[_step]
	for i in _steps.size():
		_steps[i].visible = true
		_steps[i].disabled = false
		_style_button(_steps[i],i == _step)
	_back.text = "返回主菜单" if _step == 0 else "上一步"
	_next.visible = true
	_next.text = "入册验灵" if _step == LAST_STEP else "下一步"
	_status.text = ""
	_refresh_portrait()
	match _step:
		0:
			_step_hint.text = "选定四种完整形象之一，可随时随机；外观不改变属性。"
			_render_appearance()
		1:
			_step_hint.text = "择年岁与难度，再选身世；点选图签即可展开详情。"
			_add_compact_options("age",RULES.AGES)
			_add_compact_options("mode",RULES.MODES)
			_add_options("origin", RULES.ORIGINS)
		2:
			_step_hint.text = "灵根决定吐纳效率和五行路线。先择类型，再选对应数量属性。"
			_render_roots()
		3:
			_step_hint.text = "选择一段旧事。它改变开局属性，也成为剧情的独立线索。"
			_add_options("childhood",RULES.CHILDHOODS)
		4:
			_step_hint.text = "最多三项禀赋，可不选；按命格点规划自己的路线。"
			_add_options("talents",RULES.TALENTS,3)
		5:
			_step_hint.text = "最多两项缺陷，也可不选；接受代价可返还命格点。"
			_add_options("flaws",RULES.FLAWS,2)
		6:
			_step_hint.text = "选择最初的志向，此愿指引开场，不会锁死未来流派与结局。"
			_add_options("aspiration",RULES.ASPIRATIONS)
		7:
			_step_hint.text = "核对命格后进入立春验灵。当前原型不写入正式存档。"
			_render_review()
	_update_summary()
	if prior_scroll > 0:
		_scroll.set_deferred("scroll_vertical",prior_scroll)


func _on_name_changed(value: String) -> void:
	draft["name"] = value
	_status.text = ""
	_refresh_portrait()
	_update_summary()

func _random_name() -> void:
	draft["name"] = RULES.random_name(str(draft["name"]))
	_name_edit.text = str(draft["name"])
	_on_name_changed(_name_edit.text)

func _random_appearance() -> void:
	var old:=int(draft["appearance"])
	_choose_preset((old+randi_range(1,RULES.APPEARANCES.size()-1)) % RULES.APPEARANCES.size())

func _choose_preset(idx: int) -> void:
	if idx<0 or idx>=RULES.APPEARANCES.size():return
	draft["appearance"] = idx
	_render()

func _render_appearance() -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation",12)
	_body.add_child(row)
	_name_edit = LineEdit.new()
	_name_edit.name = "CharacterName"
	_name_edit.placeholder_text = "输入道号或姓名（1–12 字）"
	_name_edit.max_length = 12
	_name_edit.text = str(draft["name"])
	_name_edit.custom_minimum_size.y = 58
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.add_theme_font_override("font",FNT)
	_name_edit.add_theme_font_size_override("font_size",30)
	_name_edit.add_theme_color_override("font_color",PALE)
	_name_edit.add_theme_color_override("font_placeholder_color",SOFT)
	_name_edit.add_theme_stylebox_override("normal",_stroke_style(false))
	_name_edit.text_changed.connect(_on_name_changed)
	row.add_child(_name_edit)
	var random_btn := _button("随机姓名",25,58)
	random_btn.pressed.connect(_random_name)
	row.add_child(random_btn)
	var random_avatar := _button("随机形象",25,58,true)
	random_avatar.pressed.connect(_random_appearance)
	row.add_child(random_avatar)
	var grid:=HBoxContainer.new()
	grid.mouse_filter=Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("separation",12)
	_body.add_child(grid)
	for i in RULES.APPEARANCES.size():
		var selected:=int(draft["appearance"])==i
		var card:=_button("",26,390,selected)
		card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var image:=TextureRect.new()
		image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.texture=AVATAR.thumbnail(i)
		image.mouse_filter=Control.MOUSE_FILTER_IGNORE
		card.add_child(image)
		_set_rect(image,.05,.02,.95,.83)
		var label:=_label(str(RULES.APPEARANCES[i]["name"]),25,IVORY if selected else PALE)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		card.add_child(label)
		_set_rect(label,.02,.82,.98,.99)
		card.pressed.connect(_choose_preset.bind(i))
	var choice:Dictionary=RULES.APPEARANCES[int(draft["appearance"])]
	var actions:=HBoxContainer.new()
	actions.mouse_filter=Control.MOUSE_FILTER_PASS
	actions.add_theme_constant_override("separation",10)
	_body.add_child(actions)
	var detail:=_label(str(choice["effect"])+"  ·  "+str(choice["desc"]),26,PALE)
	detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	detail.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	actions.add_child(detail)
	var greet:=_button("行礼",28,60,true)
	greet.pressed.connect(_avatar.play_greeting)
	actions.add_child(greet)
	var special:=_button(["展卷","抚剑","拈花","整袖"][int(draft["appearance"])],28,60)
	special.pressed.connect(_avatar.play_special)
	actions.add_child(special)

func _add_compact_options(key: String, options: Array) -> void:
	var group := HBoxContainer.new()
	group.mouse_filter = Control.MOUSE_FILTER_PASS
	group.add_theme_constant_override("separation",8)
	_body.add_child(group)
	for idx in options.size():
		var item: Dictionary = options[idx]
		var b := _button(str(item["name"]) + (" · %d点" % item["budget"] if item.has("budget") else ""),27,51,int(draft[key]) == idx)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_choose_option.bind(key,idx))
		group.add_child(b)

func _add_options(key: String, options: Array, cap: int = 0) -> void:
	if cap > 0:
		_body.add_child(_label("已选 %d / %d" % [draft[key].size(),cap],24,BRONZE))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",8)
	_body.add_child(grid)
	for idx in options.size():
		var d: Dictionary = options[idx]
		var cost_text := ""
		if d.has("cost"):
			cost_text = ("  +%d 点" if key == "flaws" else "  -%d 点") % int(d["cost"])
		var selected: bool = draft[key].has(idx) if cap > 0 else int(draft[key]) == idx
		var row := _button("",24,98 if key == "talents" else 106,selected)
		row.name = "Choice_%s_%d" % [key,idx]
		row.tooltip_text = str(d["desc"]) + "\n" + str(d["effect"])
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(row)
		if selected:
			var label := _label("%s%s  ·  已选\n%s\n%s" % [d["name"],cost_text,d["effect"],d["desc"]],20,IVORY)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(label)
			_set_rect(label,.035,.03,.965,.97)
			label.modulate.a = 0.45
			create_tween().tween_property(label,"modulate:a",1.0,0.18)
		else:
			if key == "origin":
				var pic := TextureRect.new()
				pic.texture = _atlas(ORIGIN_ART,idx,2,4)
				pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row.add_child(pic)
				_set_rect(pic,.012,.05,.47,.95)
			else:
				var seal := _label(["壹","贰","叁","肆","伍","陆","柒","捌","玖","拾"][idx],44,BRONZE)
				seal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				seal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row.add_child(seal)
				_set_rect(seal,.04,.04,.19,.96)
			var label := _label(str(d["name"])+cost_text+("\n"+str(d["effect"]) if key != "origin" else ""),27 if key == "origin" else 24,PALE)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(label)
			_set_rect(label,.50 if key == "origin" else .20,.04,.975,.96)
		row.pressed.connect(_choose_option.bind(key,idx,cap))

func _choose_option(key: String, idx: int, cap: int = 0) -> void:
	if cap > 0:
		var picks: Array = draft[key]
		if picks.has(idx):
			picks.erase(idx)
		elif picks.size() < cap:
			picks.append(idx)
		else:
			_status.text = "已达选择上限，请先取消一项。"
			return
		draft[key] = picks
	else:
		draft[key] = idx
	_render(true)

func _render_roots() -> void:
	var profile_row := HBoxContainer.new()
	profile_row.mouse_filter = Control.MOUSE_FILTER_PASS
	profile_row.add_theme_constant_override("separation", 8)
	_body.add_child(profile_row)
	for i in RULES.ROOT_PROFILES.size():
		var r: Dictionary = RULES.ROOT_PROFILES[i]
		var b := _button("%s · %d点\n修炼 ×%.2f" % [r["name"],r["cost"],r["multiplier"]], 25, 122, int(draft["root_profile"]) == i)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_choose_root.bind(i))
		profile_row.add_child(b)
	var current: Dictionary = RULES.ROOT_PROFILES[int(draft["root_profile"])]
	var root_note := _label(str(current["description"]),26,SOFT)
	root_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(root_note)
	var selected: Array = draft["elements"]
	var limit: int = int(current["count"])
	var element_row := HBoxContainer.new()
	element_row.mouse_filter = Control.MOUSE_FILTER_PASS
	element_row.add_theme_constant_override("separation", 12)
	_body.add_child(element_row)
	var colors: Array[Color] = [Color("#c6b89a"),Color("#83ab93"),Color("#8baecb"),Color("#c77b64"),Color("#b7a287")]
	for i in RULES.ELEMENTS.size():
		var element_button := _button(RULES.ELEMENTS[i],42,122,selected.has(i))
		element_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		element_button.add_theme_color_override("font_color",colors[i] if selected.has(i) else SOFT)
		element_button.pressed.connect(_toggle_element.bind(i))
		element_row.add_child(element_button)
	var progress := _label("已选 %d / %d" % [selected.size(),limit],29,PALE)
	_body.add_child(progress)
	var scores := RULES.element_scores(int(draft["root_profile"]),selected)
	if not scores.is_empty():
		var line := ""
		for k in RULES.ELEMENTS.size():
			if k > 0:
				line += "   "
			line += "%s %d" % [RULES.ELEMENTS[k],int(scores[RULES.ELEMENT_IDS[k]])]
		_body.add_child(_label(line,28,BRONZE))
	else:
		_body.add_child(_label("选择数量达到要求后会显示灵根强度。",25,SOFT))

func _choose_root(idx: int) -> void:
	draft["root_profile"] = idx
	var target: int = int(RULES.ROOT_PROFILES[idx]["count"])
	var selected: Array = draft["elements"]
	var new_ids: Array = []
	for e in selected:
		if new_ids.size() < target:
			new_ids.append(e)
	for e in RULES.ELEMENTS.size():
		if new_ids.size() < target and not new_ids.has(e):
			new_ids.append(e)
	draft["elements"] = new_ids
	_render()

func _toggle_element(idx: int) -> void:
	var selected: Array = draft["elements"]
	var limit := int(RULES.ROOT_PROFILES[int(draft["root_profile"])]["count"])
	if selected.has(idx):
		if limit == 5:
			_status.text = "五灵根必须同时具备五行。"
			return
		selected.erase(idx)
	elif selected.size() < limit:
		selected.append(idx)
	elif limit == 1:
		selected = [idx]
	else:
		_status.text = "先取消已选的一项，再选择其他灵根。"
		return
	draft["elements"] = selected
	_render()

func _render_review() -> void:
	var profile: Dictionary = RULES.make_profile(draft)
	if profile.is_empty():
		_body.add_child(_label("命格尚未齐备或命格点不足，请返回调整。",28,VERMILION))
		return
	var summary_rows := [
		["姓名", profile["name"]],
		["形象",profile["appearance_name"]],
		["出身", profile["origin_name"]],
		["难度 / 年龄", "%s / %d 岁" % [profile["difficulty_name"],profile["age_years"]]],
		["幼年经历", profile["childhood_name"]],
		["灵根", "%s · 修炼倍率 ×%.2f" % [profile["root_name"],profile["cultivation_multiplier"]]],
		["禀赋", "、".join(profile["talent_names"]) if not profile["talent_names"].is_empty() else "无"],
		["缺陷", "、".join(profile["flaw_names"]) if not profile["flaw_names"].is_empty() else "无"],
		["志向",profile["aspiration_name"]],
		["剩余命格点",str(profile["remaining_points"])],
		["初始灵石", str(profile["starting_stones"])],
	]
	var stats: Dictionary = profile["attributes"]
	summary_rows.append(["初始属性","生命 %d  灵气 %d  攻击 %d  防御 %d  速度 %d" % [stats["max_hp"],stats["max_qi"],stats["attack"],stats["defense"],stats["speed"]]])
	var grid := GridContainer.new()
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation",14)
	grid.add_theme_constant_override("v_separation",8)
	_body.add_child(grid)
	for entry in summary_rows:
		var box := PanelContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_PASS
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_stylebox_override("panel",_stroke_style(false))
		grid.add_child(box)
		var column := VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_PASS
		box.add_child(column)
		var key := _label(str(entry[0]),20,BRONZE)
		column.add_child(key)
		var val := _label(str(entry[1]),24,PALE)
		val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_child(val)
	var disclaimer := _label("这些是开局原型属性；天赋的进阶修炼机制将在正式系统中接入。",23,SOFT)
	disclaimer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(disclaimer)

func _update_summary() -> void:
	var root_names := PackedStringArray()
	for idx in draft["elements"]:
		root_names.append(RULES.ELEMENTS[int(idx)])
	var root_label := "、".join(root_names)
	var shown_name := RULES.cleaned_name(str(draft["name"]))
	if shown_name.is_empty():
		shown_name = "未命名"
	var remaining := RULES.points_left(draft)
	_summary.text = "%s · %s · %s(%s)  ｜  命格点 %d / %d" % [shown_name,RULES.ORIGINS[int(draft["origin"])]["name"],RULES.ROOT_PROFILES[int(draft["root_profile"])]["name"],root_label,remaining,RULES.MODES[int(draft["mode"])]["budget"]]
	var preview := RULES.attribute_preview(draft)
	var stats: Dictionary = preview["attributes"]
	_profile_stats.text = "生命 %d   灵气 %d   攻击 %d   防御 %d   速度 %d   灵石 %d" % [stats["max_hp"],stats["max_qi"],stats["attack"],stats["defense"],stats["speed"],preview["starting_stones"]]
	_summary.add_theme_color_override("font_color",VERMILION if remaining < 0 else BRONZE)
	if remaining < 0:
		_status.text = "命格点不足：可调整天赋、灵根、经历或缺陷。"


func _jump_step(idx: int) -> void:
	if _intro:
		return
	if idx > 0 and not RULES.validate_name(str(draft["name"])):
		_status.text = "请输入 1–12 字有效姓名。"
		return
	if idx > 2 and not RULES.valid_elements(int(draft["root_profile"]),draft["elements"]):
		_status.text = "请选足对应数量的灵根。"
		return
	_step = idx
	_render()

func _advance() -> void:
	if _intro:
		return
	if not RULES.validate_name(str(draft["name"])):
		_status.text = "请输入 1–12 字有效姓名。"
		return
	if _step >= 2 and not RULES.valid_elements(int(draft["root_profile"]),draft["elements"]):
		_status.text = "请选足对应数量的灵根。"
		return
	if _step < LAST_STEP:
		_step += 1
		_render()
		return
	var profile := RULES.make_profile(draft)
	if profile.is_empty():
		_status.text = "命格点不足或内容不完整，请返回调整。"
		return
	created_profile = profile
	opening_choice = ""
	_show_intro()

func _previous() -> void:
	if _intro:
		_step = LAST_STEP
		created_profile.clear()
		opening_choice = ""
		_render()
		return
	if _step > 0:
		_step -= 1
		_render()
	else:
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func _intro_text(text_value: String) -> void:
	var lbl := _label(text_value,30,PALE)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_constant_override("line_spacing",10)
	_body.add_child(lbl)

func _show_intro() -> void:
	_intro = true
	_clear_body()
	for step_button in _steps:
		step_button.visible = false
	_portrait.texture = ART
	_portrait.visible = true
	_avatar.visible = false
	_step_header.text = "青云州 · 立春验灵"
	_step_hint.text = "卷一  /  枯井生潮"
	_back.text = "返回命格"
	_next.visible = false
	_status.text = ""
	_intro_text("立春。青云镇的山雾还未散尽，验灵台前已经挤满了人。周青崖执事照册念名，五行灯在风中轻响。")
	_intro_text("一位白发筑基修士缓缓走上祭坛。他将修为散入石碑，五盏灯倏然齐亮。山下传来一阵惊呼：干涸三年的古井，竟重新冒出了水。")
	_intro_text("众人称这是前辈功德。那老人下台时几乎握不稳拐杖，望着井的方向，轻声问：这一回，又能撑多久？")
	_intro_text("轮到%s，你并未因异象获得特殊身份。但从这一刻起，每一条仙途都是你自己的选择。" % created_profile["name"])
	_intro_text(str(created_profile["childhood_opening"]))
	_intro_text(str(created_profile["aspiration_opening"]))
	_add_intro_choice("留在石碑旁，观察灯与井的变化","observe")
	_add_intro_choice("向周青崖执事请教入门契约","ask")
	_add_intro_choice("先到坊市谋生，不急于调查","market")

func _add_intro_choice(label_text: String, id: String) -> void:
	var b := _button(label_text,26,82)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(_finish_intro.bind(id))
	_body.add_child(b)

func _finish_intro(id: String) -> void:
	if not _intro or id not in ["observe","ask","market"] or created_profile.is_empty():
		return
	opening_choice = id
	created_profile["opening_choice"] = id
	_clear_body()
	_step_header.text = "仙途初启"
	match id:
		"observe":
			_step_hint.text = "已记录：验灵灯与井水复涌的关联"
			_intro_text("你记下了灯亮的次序与井水涌出的时辰。旁边一名采药客说，林泽的灵泉近日也出现过倒流。")
		"ask":
			_step_hint.text = "已记录：周青崖的入门契约"
			_intro_text("周青崖递来契书，答应资助新弟子。不过，契末还有一行细字：供养受益者，须按月分担灵脉调度所需。")
		_:
			_step_hint.text = "已记录：坊市灵石价格"
			_intro_text("青云镇坊市仍旧热闹。沈砚将一枚灵石放在桌上，却报出比旧年更高的价格。你觉得，先挣到足够的盘缠才是最实际的事。")
	_intro_text("青云州地图、月度修炼、战斗和正式存档尚在开发中。当前独立原型保留了角色与第一条剧情选择，不会写入正式存档。")
	_status.text = "开场验灵已完成 · 后续区域准备中"
