extends SSNE3DRegionBase
## Book I — Region 6: West Frontier Watchpost (دیده‌بانی غرب — پادگان در مه)
## Cold ash-blue moonlit mist, frontier barracks, West Merchant, Wanderer & Western Vanguard skirmish.

const RED_PASS_SCENE: String = "res://scenes/world/red_pass_frontier.tscn"
const FINALE_SCENE: String = "res://scenes/world/crown_in_dust_finale.tscn"


func _get_region_config() -> Dictionary:
	return {
		"scene_path": "res://scenes/world/west_frontier_watchpost.tscn",
		"title_fa": "دیده‌بانی غرب — پادگان در مه",
		"lore_fa": "فصل ۶: سکوتی سنگین بر مرز غربی افتاده؛ پیشتازان دشمن از مه سر برآورده‌اند و سرگردان نشانه نهایی را می‌شناسد.",
		"music": "west_watchpost",
		"ambient": "memory_silence",
		"spawn_pos": Vector3(-18.0, 0.05, 1.5),
		"bg_color": Color(0.020, 0.030, 0.048, 1.0),
		"ambient_color": Color(0.16, 0.22, 0.32, 1.0),
		"ambient_energy": 0.52,
		"fog_color": Color(0.068, 0.090, 0.125, 1.0),
		"fog_density": 0.018,
		"sun_color": Color(0.66, 0.76, 0.90),
		"sun_energy": 0.80,
	}


func _build_region_geometry() -> void:
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, -0.5, 0.0), Vector3(88.0, 1.0, 60.0), "zagros_earth", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 0.02, 1.5), Vector3(50.0, 0.04, 6.4), "limestone_plaza", false)

	# Western Barracks & Watchpost Structures
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(-10.5, 0.0, -7.8), 0.0)
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(8.5, 0.0, -8.2), 180.0)
	SSNE3DArchKit.build_bazaar_stall(_world_root, Vector3(-11.0, 0.04, 7.6), true)
	SSNE3DArchKit.build_stone_well(_world_root, Vector3(-2.5, 0.0, -6.5))

	# Intelligence Table (Center-North)
	SSNE3DArchKit.add_box(_world_root, Vector3(-2.5, 0.55, -2.5), Vector3(1.8, 1.1, 1.1), "cedar_timber", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(-2.5, 1.15, -2.5), Vector3(0.9, 0.10, 0.6), "lapis_frieze", false)

	# Perimeter Braziers cutting through cold blue mist
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(-14.0, 0.04, -2.2), _fire_lights, _embers, 2.5, 13.0)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(-2.5, 0.04, 5.2), _fire_lights, _embers, 2.5, 13.0)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(12.5, 0.04, -2.0), _fire_lights, _embers, 2.5, 13.0)

	for tp in [Vector3(-17.5, 0.0, -9.5), Vector3(16.5, 0.0, -9.5), Vector3(16.0, 0.0, 10.5)]:
		SSNE3DArchKit.build_cypress(_world_root, tp as Vector3, 1.1)

	add_perimeter_walls(25.0, 16.0)


func _populate_region_entities() -> void:
	spawn_npc(Vector3(-11.0, 0.04, 5.0), "res://assets/characters/chr_west_merchant_ast_b1_013.png", "بازرگان مرز غرب", "west_merchant")
	spawn_npc(Vector3(-5.2, 0.04, -3.5), "res://assets/characters/chr_wanderer_ast_b1_004.png", "سرگردان", "wanderer")
	player.interactables.append({"key": "west_intel", "label": "بررسی اسناد اطلاعاتی غرب", "pos": Vector3(-2.5, 0.05, -2.5), "radius": 3.5})

	spawn_enemy(Vector3(7.5, 0.05, 0.8), "پیشتاز غرب", "res://assets/enemies/eny_western_vanguard_ast_b1_098.png", 104, 16, 4.4, 54, 26)
	spawn_enemy(Vector3(13.5, 0.05, 4.4), "پیشتاز غرب", "res://assets/enemies/eny_western_vanguard_ast_b1_098.png", 108, 17, 4.5, 56, 28)
	spawn_enemy(Vector3(15.5, 0.05, -1.8), "سوار بی‌نشان", "res://assets/enemies/eny_unmarked_rider_ast_b1_043.png", 125, 18, 5.0, 64, 34, 0.022)

	spawn_portal_arch(Vector3(-22.0, 0.04, 1.5), "portal_red_pass", "بازگشت به گذرگاه سرخ (غرب)", Color(0.96, 0.34, 0.22))
	spawn_portal_arch(Vector3(21.5, 0.04, 1.5), "portal_finale", "ورود به فینال: تاج در غبار (شرق)", Color(1.0, 0.56, 0.16))


func _handle_region_interact(key: String) -> void:
	if key == "west_merchant":
		var dlg: Dictionary = SSNEQuestSystem.on_talk_west_merchant()
		show_quest_dlg(dlg, "بازرگان غرب", "دود از سمت پایتخت بلند شده... سپاه پیشتاز غرب از شب گذشته به دروازه‌های تخت‌جمشید نزدیک شده است.")
	elif key == "wanderer":
		var dlg: Dictionary = SSNEQuestSystem.on_talk_wanderer()
		show_quest_dlg(dlg, "سرگردان", "وقتی تاج در غبار فرو می‌رود، فقط نخستین مُهر می‌تواند حافظه زمین و آتش را زنده نگه دارد. شتاب کن!")
	elif key == "west_intel":
		var dlg: Dictionary = SSNEQuestSystem.on_inspect_west_intel()
		show_quest_dlg(dlg, "اسناد اطلاعاتی غرب", "نقشه یورش مستقیم به بایگانی شاهی در تخت‌جمشید کشف شد.")
	elif key == "portal_red_pass":
		SSNESceneFlow.goto_scene(RED_PASS_SCENE)
	elif key == "portal_finale":
		SSNESceneFlow.goto_scene(FINALE_SCENE)
