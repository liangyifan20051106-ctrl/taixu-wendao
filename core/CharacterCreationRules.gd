extends RefCounted
## W3 prototype data. No save writes, no PlayerData class collisions.
## Rule values are candidate tuning for the opening. They are not yet persisted
## and do not modify the approved combat/cultivation baseline.

const ELEMENTS: Array[String] = ["金","木","水","火","土"]
const ELEMENT_IDS: Array[String] = ["metal","wood","water","fire","earth"]
const ROOT_PROFILES := [
	{"cost":3,"id":"single","name":"单灵根","count":1,"multiplier":1.50,"description":"修炼快、专一；功法路线较窄。"},
	{"cost":2,"id":"double","name":"双灵根","count":2,"multiplier":1.25,"description":"兼修两行，修炼与组合兼顾。"},
	{"cost":1,"id":"triple","name":"三灵根","count":3,"multiplier":1.05,"description":"选择更多，需兼顾不同灵气。"},
	{"cost":0,"id":"five","name":"五灵根","count":5,"multiplier":0.85,"description":"早期修炼慢，五行组合最灵活。"},
]
const ORIGINS := [
	{"cost":0,"id":"mountain","name":"山野寒门","desc":"自幼随山民采药、辨兽踪。盘缠不多，却熟悉林泽。","effect":"灵石 24｜采药线索｜生命上限 +8","stones":24,"hp":8,"qi":0,"clue":"mountain_herb","skill":"herb"},
	{"cost":2,"id":"market","name":"坊市学徒","desc":"在灵石行跑腿记账，早早懂得行市与讨价还价。","effect":"灵石 48｜坊市线索｜初识商人沈砚","stones":48,"hp":0,"qi":0,"clue":"market_ledger","skill":"trade"},
	{"cost":2,"id":"clan","name":"世家旁支","desc":"族中资助有限，祖谱却保留着几代修士的去向。","effect":"灵石 34｜族谱线索｜灵气上限 +5","stones":34,"hp":0,"qi":5,"clue":"clan_record","skill":"lineage"},
	{"cost":1,"id":"sect","name":"山门杂役","desc":"替外门搬过灵材、清过洞府，知道门规与人情。","effect":"灵石 30｜宗门契约线索｜灵气上限 +3","stones":30,"hp":0,"qi":3,"clue":"sect_contract","skill":"sect"},
	{"id":"ferryman","name":"渡口舟家","cost":0,"desc":"从小在古碑渡口帮忙，听惯了渡客的传闻。","effect":"灵石 20｜速度 +2","stones":20,"speed":2,"clue":"ferry_tales","skill":"ferry"},
	{"id":"martial","name":"乡勇后人","cost":1,"desc":"家中曾有护村乡勇，留下一套基础拳脚。","effect":"灵石 22｜攻击 +2｜防御 +1","stones":22,"atk":2,"def":1,"clue":"militia_record","skill":"martial"},
	{"id":"furnace","name":"丹坊童工","cost":1,"desc":"替炼丹坊看过炉火，见过好药与坏丹。","effect":"灵石 28｜灵气 +4","stones":28,"qi":4,"clue":"furnace_receipt","skill":"alchemy"},
	{"id":"station","name":"边驿养子","cost":0,"desc":"被驿卒抚养长大，熟悉来往商旅。","effect":"灵石 18｜生命 +4","stones":18,"hp":4,"clue":"station_log","skill":"travel"},
]
const AGES := [
	{"id":"young","name":"十六岁","effect":"修行时间充裕｜灵石 -6","desc":"初出家门，阅历较浅。","years":16,"stones":-6},
	{"id":"adult","name":"二十二岁","effect":"起点均衡","desc":"已有一些凡俗阅历。","years":22},
	{"id":"mature","name":"三十岁","effect":"灵石 +10｜生命 +4","desc":"阅历更多，留给修行的岁月较少。","years":30,"stones":10,"hp":4},
]
const MODES := [
	{"id":"gentle","name":"顺修","effect":"11 命格点｜灵石 +18","desc":"适合初次问道。","budget":11,"stones":18},
	{"id":"normal","name":"问道","effect":"8 命格点｜常规开局","desc":"资源与取舍均衡。","budget":8},
	{"id":"hard","name":"逆命","effect":"6 命格点｜灵石 -10","desc":"开局资源更紧。","budget":6,"stones":-10},
]
const CHILDHOODS := [
	{"id":"wild_herbs","name":"山中识草","cost":1,"effect":"灵石 +5","desc":"曾在山中救过误食毒草的同伴。","stones":5,"hook":"herb_rescue","opening":"你想起山中那片枯死的药圃，似乎也在同一年失了水。"},
	{"id":"river","name":"夜渡迷津","cost":0,"effect":"速度 +1","desc":"幼年渡河迷路，靠星光找到归途。","speed":1,"hook":"river_lights","opening":"井水反射的灯火，让你想起幼年迷航那晚的星光。"},
	{"id":"medicine","name":"医馆抄方","cost":1,"effect":"生命 +6","desc":"为医师抄过药方，懂一些调养之法。","hp":6,"hook":"medicine_notes","opening":"你注意到老修士的脉象，像极了医馆里见过的气衰病人。"},
	{"id":"training","name":"乡塾习武","cost":2,"effect":"攻击 +2｜防御 +1","desc":"冬夏不辍地练过几年拳脚。","atk":2,"def":1,"hook":"village_training","opening":"祭坛前人群一挤，你本能地稳住脚下。"},
	{"id":"scrolls","name":"守阁抄经","cost":2,"effect":"灵气 +5","desc":"曾替一处藏经阁整理残缺经文。","qi":5,"hook":"missing_scroll","opening":"碑上的旧纹路，似乎与一卷你抄过的残经相似。"},
	{"id":"quake","name":"灵潮惊夜","cost":0,"effect":"防御 +1","desc":"亲历一场小型灵潮，如今仍记得。","def":1,"hook":"old_tide","opening":"五盏灯同时亮起，你想起那一夜地底传来的低鸣。"},
	{"id":"caravan","name":"随队远行","cost":2,"effect":"灵石 +12","desc":"跟商队走过数次险路，懂得物价。","stones":12,"hook":"caravan_route","opening":"你想起商队常说，水源和灵石价格从来不是两回事。"},
	{"id":"exile","name":"避祸迁乡","cost":0,"effect":"生命 +3","desc":"辗转迁徙过，习惯给自己留后路。","hp":3,"hook":"lost_home","opening":"你并不急着靠近异象，先看清了离开的路。"},
]
const ASPIRATIONS := [
	{"id":"wander","name":"游历问道","effect":"初愿：走遍青云州","desc":"不愿被一地一宗束缚。","hook":"wander","opening":"你想先亲眼看看青云州各处的灵脉。"},
	{"id":"heal","name":"济世救人","effect":"初愿：寻访医者","desc":"希望修行所学能真正救人。","hook":"healing","opening":"你更想知道，那位散功的老人还能不能恢复。"},
	{"id":"trade","name":"经营立业","effect":"初愿：了解坊市","desc":"积累资源，掌握自己的生计。","hook":"business","opening":"你打算先靠自己挣到第一笔修行资源。"},
	{"id":"sect","name":"拜宗求法","effect":"初愿：打听门规","desc":"愿以传承换取修行的起点。","hook":"sect","opening":"你想先弄清楚宗门接纳弟子的条件。"},
	{"id":"truth","name":"追索真相","effect":"初愿：调查异象","desc":"不轻信传闻，愿为证据行远路。","hook":"inquiry","opening":"这异象背后的缘由，比仪式本身更值得探究。"},
	{"id":"peace","name":"清静长生","effect":"初愿：寻找洞府","desc":"从稳固根基开始，不急于争名。","hook":"retreat","opening":"你只想找一处清净之地，先把修行根基打牢。"},
]
const TALENTS := [
	{"cost":3,"id":"sword_bone","name":"生剑骨","desc":"对锋锐剑诀格外敏感，但并非任何功法都擅长。","effect":"初始攻击 +3｜后续剑诀领悟支线","hp":0,"qi":0,"atk":3,"def":0,"speed":0,"hook":"sword_insight"},
	{"cost":2,"id":"clear_mind","name":"静心","desc":"纷乱之中能稳住气息，适合漫长的吐纳和准备。","effect":"初始灵气 +7｜后续稳定修炼支线","hp":0,"qi":7,"atk":0,"def":0,"speed":0,"hook":"stable_cultivation"},
	{"cost":1,"id":"herb_sense","name":"辨药","desc":"闻香、观叶便能分辨寻常药材，不会凭空生出灵药。","effect":"初始灵石 +8｜后续辨药支线","hp":0,"qi":0,"atk":0,"def":0,"speed":0,"stones":8,"hook":"herbal_insight"},
	{"cost":2,"id":"keen_spirit","name":"通灵","desc":"善于察觉细微的灵气变化与异常先兆。","effect":"初始速度 +2｜后续感应机缘支线","hp":0,"qi":0,"atk":0,"def":0,"speed":2,"hook":"spirit_perception"},
	{"cost":2,"id":"unyielding","name":"坚韧","desc":"平凡却能忍耐疲惫与挫折，愿意给自己留下一条退路。","effect":"初始生命 +12、防御 +1","hp":12,"qi":0,"atk":0,"def":1,"speed":0,"hook":"resilience"},
	{"id":"furnace_heart","name":"炉火心性","cost":2,"desc":"耐心守火，能够察觉火候的细微变化。","effect":"灵气 +3｜灵石 +6","qi":3,"stones":6,"hook":"alchemy_focus"},
	{"id":"array_eye","name":"观阵辨纹","cost":3,"desc":"能从重复的纹路中辨认出规律。","effect":"灵气 +6｜防御 +1","qi":6,"def":1,"hook":"array_pattern"},
	{"id":"contract_eye","name":"识契明文","cost":1,"desc":"善于发现契书里的小字和歧义。","effect":"灵石 +10","stones":10,"hook":"contract_reading"},
	{"id":"swift_step","name":"轻足","cost":2,"desc":"脚步灵活，善于在山路避开阻碍。","effect":"速度 +3","speed":3,"hook":"swift_movement"},
	{"id":"warm_voice","name":"温言","cost":1,"desc":"待人有分寸，能缓和初见时的戒心。","effect":"灵石 +4｜生命 +4","stones":4,"hp":4,"hook":"rapport"},
]
const FLAWS := [
	{"cost":2,"id":"narrow_meridian","name":"经脉细弱","desc":"灵气充盈时难以全部容纳，须为突破提前调养。","effect":"初始灵气 -6｜后续需更多经脉准备","hp":0,"qi":-6,"atk":0,"def":0,"speed":0,"hook":"meridian_preparation"},
	{"cost":2,"id":"frail","name":"体质薄弱","desc":"长途行走与负伤恢复不如常人，仍可借调养弥补。","effect":"初始生命 -10｜后续恢复消耗较多","hp":-10,"qi":0,"atk":0,"def":0,"speed":0,"hook":"physical_recovery"},
	{"cost":1,"id":"slow_step","name":"动作迟缓","desc":"出招节奏较慢，更需要提前观察和安排灵气。","effect":"初始速度 -2｜战斗顺序需谨慎","hp":0,"qi":0,"atk":0,"def":0,"speed":-2,"hook":"turn_planning"},
	{"cost":2,"id":"family_debt","name":"尘缘旧债","desc":"有一笔未尽的凡俗人情，需要付出时间或资源偿还。","effect":"初始灵石 -12｜后续尘缘任务","hp":0,"qi":0,"atk":0,"def":0,"speed":0,"stones":-12,"hook":"worldly_obligation"},
	{"id":"old_wound","name":"旧伤未愈","cost":3,"desc":"往年伤势仍需调养。","effect":"生命 -12｜防御 -1","hp":-12,"def":-1,"hook":"old_wound"},
	{"id":"reserved","name":"寡言少友","cost":1,"desc":"初到新地不善与人打交道。","effect":"灵石 -5","stones":-5,"hook":"distant_social"},
	{"id":"light_sleep","name":"浅眠","cost":2,"desc":"静养时容易被动静惊醒。","effect":"灵气 -4｜生命 -4","qi":-4,"hp":-4,"hook":"rest"},
	{"id":"stranger","name":"陌乡无援","cost":2,"desc":"本地缺乏亲友照应，只能自筹旅费。","effect":"灵石 -15","stones":-15,"hook":"stranger"},
]

const APPEARANCES := [
	{"id":"male_jade","name":"青衫问道","desc":"束发青衣，清峻沉静。","effect":"男 · 青玉长衫"},
	{"id":"male_ink","name":"行云客","desc":"墨衣行旅，任风来去。","effect":"男 · 墨红行衣"},
	{"id":"female_jade","name":"素月","desc":"浅玉衣袂，清秀温雅。","effect":"女 · 素玉长襦"},
	{"id":"female_red","name":"绯影","desc":"绯墨相间，明快利落。","effect":"女 · 玄青武服"},
]
const NAMES := ["沈云行","顾清和","林照川","陆听澜","谢遥","江怀序","叶知秋","温疏影","许青芜","苏晏","白栖月","裴临川","闻星河","洛清宁","宋归舟","程云舒"]
static func random_name(previous: String = "") -> String:
	var candidates := NAMES.duplicate()
	candidates.erase(previous)
	return str(candidates.pick_random())

static func default_draft() -> Dictionary:
	return {"name":"","appearance":0,"origin":0,"mode":1,"age":1,"root_profile":0,"elements":[0],"childhood":0,"talents":[0],"flaws":[],"aspiration":0}

static func cleaned_name(raw: String) -> String:
	return raw.strip_edges()

static func validate_name(raw: String) -> bool:
	var name_value := cleaned_name(raw)
	if name_value.length() < 1 or name_value.length() > 12:
		return false
	for index in name_value.length():
		var char_code := name_value.unicode_at(index)
		if char_code < 32 or char_code == 127 or char_code == 0x2028 or char_code == 0x2029:
			return false
	return true

static func valid_elements(profile_index: int, ids: Array) -> bool:
	if profile_index < 0 or profile_index >= ROOT_PROFILES.size():
		return false
	if ids.size() != int(ROOT_PROFILES[profile_index]["count"]):
		return false
	var seen := {}
	for e in ids:
		if typeof(e) != TYPE_INT or e < 0 or e >= ELEMENTS.size() or seen.has(e):
			return false
		seen[e] = true
	return true

static func valid_options(ids: Variant, size: int, cap: int) -> bool:
	if not ids is Array or ids.size() > cap:
		return false
	var seen := {}
	for id in ids:
		if typeof(id) != TYPE_INT or id < 0 or id >= size or seen.has(id):
			return false
		seen[id] = true
	return true

static func points_left(draft: Dictionary) -> int:
	var points := int(MODES[draft["mode"]]["budget"])
	points -= int(ORIGINS[draft["origin"]]["cost"])
	points -= int(ROOT_PROFILES[draft["root_profile"]]["cost"])
	points -= int(CHILDHOODS[draft["childhood"]]["cost"])
	for idx in draft["talents"]:
		points -= int(TALENTS[idx]["cost"])
	for idx in draft["flaws"]:
		points += int(FLAWS[idx]["cost"])
	return points

static func validate_draft(draft: Dictionary) -> bool:
	if typeof(draft.get("name")) != TYPE_STRING or not validate_name(draft["name"]):
		return false
	for part in [["appearance",APPEARANCES.size()],["origin",ORIGINS.size()],["mode",MODES.size()],["age",AGES.size()],["root_profile",ROOT_PROFILES.size()],["childhood",CHILDHOODS.size()],["aspiration",ASPIRATIONS.size()]]:
		var idx: Variant = draft.get(part[0], -1)
		if typeof(idx) != TYPE_INT or int(idx) < 0 or int(idx) >= int(part[1]):
			return false
	var selected: Variant = draft.get("elements", [])
	if not selected is Array or not valid_elements(int(draft["root_profile"]), selected):
		return false
	if not valid_options(draft.get("talents"),TALENTS.size(),3) or not valid_options(draft.get("flaws"),FLAWS.size(),2):
		return false
	return points_left(draft) >= 0

static func element_scores(profile_index: int, ids: Array) -> Dictionary:
	if not valid_elements(profile_index, ids):
		return {}
	var result := {"metal":0,"wood":0,"water":0,"fire":0,"earth":0}
	var points: Array = [100]
	match int(ROOT_PROFILES[profile_index]["count"]):
		2: points = [55,45]
		3: points = [40,35,25]
		5: points = [20,20,20,20,20]
	for i in ids.size():
		result[ELEMENT_IDS[int(ids[i])]] = points[i]
	return result

static func make_profile(draft: Dictionary) -> Dictionary:
	if not validate_draft(draft):
		return {}
	var origin: Dictionary = ORIGINS[draft["origin"]]
	var roots: Dictionary = ROOT_PROFILES[draft["root_profile"]]
	var childhood: Dictionary = CHILDHOODS[draft["childhood"]]
	var aspiration: Dictionary = ASPIRATIONS[draft["aspiration"]]
	var mode: Dictionary = MODES[draft["mode"]]
	var age: Dictionary = AGES[draft["age"]]
	var sources: Array = [origin,childhood,mode,age]
	var hooks: Array = [origin["skill"],childhood["hook"],aspiration["hook"]]
	var talent_ids: Array = []
	var talent_names := PackedStringArray()
	var flaw_ids: Array = []
	var flaw_names := PackedStringArray()
	for idx in draft["talents"]:
		var item: Dictionary = TALENTS[idx]
		sources.append(item)
		talent_ids.append(item["id"])
		talent_names.append(item["name"])
		hooks.append(item["hook"])
	for idx in draft["flaws"]:
		var item: Dictionary = FLAWS[idx]
		sources.append(item)
		flaw_ids.append(item["id"])
		flaw_names.append(item["name"])
		hooks.append(item["hook"])
	var stats := attribute_preview(draft)
	var selected: Array = draft["elements"]
	return {
		"name":cleaned_name(str(draft["name"])),
		"appearance_id":APPEARANCES[draft["appearance"]]["id"],"appearance_name":APPEARANCES[draft["appearance"]]["name"],
		"realm":"凡人","realm_sub_stage":0,
		"origin_id":origin["id"],"origin_name":origin["name"],
		"difficulty_id":mode["id"],"difficulty_name":mode["name"],
		"age_years":age["years"],"remaining_points":points_left(draft),
		"childhood_id":childhood["id"],"childhood_name":childhood["name"],"childhood_opening":childhood["opening"],
		"aspiration_id":aspiration["id"],"aspiration_name":aspiration["name"],"aspiration_opening":aspiration["opening"],
		"root_type":roots["id"],"root_name":roots["name"],
		"spiritual_roots":element_scores(draft["root_profile"], selected),
		"root_ids":selected.duplicate(),
		"cultivation_multiplier":roots["multiplier"],
		"talent_ids":talent_ids,"talent_names":talent_names,"flaw_ids":flaw_ids,"flaw_names":flaw_names,
		"attributes":stats["attributes"],
		"starting_stones":stats["starting_stones"],
		"clue_id":origin["clue"],
		"proposed_hooks":hooks
	}

static func attribute_preview(draft: Dictionary) -> Dictionary:
	var sources: Array = [ORIGINS[draft["origin"]],CHILDHOODS[draft["childhood"]],MODES[draft["mode"]],AGES[draft["age"]]]
	for idx in draft["talents"]:
		sources.append(TALENTS[idx])
	for idx in draft["flaws"]:
		sources.append(FLAWS[idx])
	var base_stats := {"max_hp":100,"max_qi":30,"attack":10,"defense":6,"speed":10}
	var mapping := {"max_hp":"hp","max_qi":"qi","attack":"atk","defense":"def","speed":"speed"}
	for k in mapping:
		var adjustment := 0
		for source in sources:
			adjustment += int(source.get(mapping[k],0))
		base_stats[k] = maxi(1, int(base_stats[k]) + adjustment)
	var stones := 0
	for source in sources:
		stones += int(source.get("stones",0))
	return {"attributes":base_stats,"starting_stones":maxi(0,stones)}
