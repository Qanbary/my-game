extends SSNE3DRegionBase
## Book I — Region 2: Royal Road Waystation (راه شاهی — کاروان‌سرای سنگ‌فرش)
## Dusty amber-ochre dusk, fortified caravanserai, ambushed caravan, Three-Shadow NPC & Road Bandits.

const SETTLEMENT_SCENE: String = "res://scenes/world/persis_starting_settlement.tscn"
const RUIN_SCENE: String = "res://scenes/world/nameless_ruin_dungeon.tscn"
const ROYAL_COURT_SCENE: String = "res://scenes/world/persis_royal_court.tscn"


func _get_region_config() -> Dictionary:
	return {
		"scene_path": "res://scenes/world/royal_road_waystation.tscn",
		"title_fa": "راه شاهی — ایستگاه کاروانی",
		"lore_fa": "فصل ۲: جاده سنگ‌فرش شاهنشاهی در گرگ‌ومیش غبارآلود؛ کاروانی در کمین راهزنان نابود شده و سه‌سایه سرنخی پنهان دارد.",
		"music": "royal_road",
		"ambient": "caravan_road",
		"spawn_pos": Vector3(-16.0, 0.05, 1.5),
		"bg_color": Color(0.048, 0.032, 0.024, 1.0),
		"ambient_color": Color(0.24, 0.19, 0.16, 1.0),
		"ambient_energy": 0.54,
		"fog_color": Color(0.13, 0.085, 0.058, 1.0),
		"fog_density": 0.015,
		"sun_color": Color(0.92, 0.68, 0.44),
		"sun_energy": 0.96,
	}


func _build_region_geometry() -> void:
	# Continuous Zagros Road Terrain + Paved Achaemenid Royal Highway
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, -0.5, 0.0), Vector3(92.0, 1.0, 64.0), "zagros_earth", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 0.02, 1.5), Vector3(58.0, 0.04, 6.4), "limestone_plaza", false)
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 0.02, -9.5), Vector3(5.6, 0.04, 16.0), "limestone_plaza", false)

	# Fortified Caravanserai Courtyard (South-West)
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(-9.5, 0.0, -7.8), 0.0)
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(-10.5, 0.0, 10.6), 180.0)
	SSNE3DArchKit.build_bazaar_stall(_world_root, Vector3(-3.5, 0.04, -5.8), false)
	SSNE3DArchKit.build_bazaar_stall(_world_root, Vector3(-4.2, 0.04, 8.2), true)
	SSNE3DArchKit.build_stone_well(_world_root, Vector3(-13.5, 0.0, -4.5))

	# Royal Milestone Pillars & Road Braziers
	for mx in [-14.0, -4.0, 6.0, 16.0]:
		SSNE3DArchKit.build_achaemenid_column(_world_root, Vector3(mx, 0.04, -2.8), 2.8)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(-10.5, 0.04, -1.8), _fire_lights, _embers, 2.5, 13.0)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(0.0, 0.04, -2.5), _fire_lights, _embers, 2.5, 13.0)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(11.5, 0.04, 5.2), _fire_lights, _embers, 2.4, 12.5)

	# Ambushed Caravan Wreckage (East-Center Landmark)
	SSNE3DArchKit.add_box(_world_root, Vector3(9.0, 0.55, -2.4), Vector3(3.4, 1.1, 1.7), "cedar_timber", true, 19.0)
	SSNE3DArchKit.add_box(_world_root, Vector3(11.2, 0.35, -3.2), Vector3(1.1, 0.7, 0.9), "crimson_cloth", false, -14.0)
	SSNE3DArchKit.add_cylinder(_world_root, Vector3(7.2, 0.35, -1.6), 0.16, 0.24, 0.65, "terracotta_pot", false, 8)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(9.6, 0.04, -0.4), _fire_lights, _embers, 2.2, 11.0)

	# Zagros Boulders & Scrub
	for bp in [Vector3(-18.5, 0.0, -10.5), Vector3(6.5, 0.0, -11.0), Vector3(17.5, 0.0, -8.0), Vector3(14.0, 0.0, 10.5)]:
		SSNE3DArchKit.build_zagros_boulder(_world_root, bp as Vector3, 1.25)
	for pp in [Vector3(-15.0, 0.0, 7.2), Vector3(4.2, 0.0, 9.2), Vector3(19.5, 0.0, 8.2)]:
		SSNE3DArchKit.build_pomegranate_shrub(_world_root, pp as Vector3)

	add_perimeter_walls(26.0, 18.0)


func _populate_region_entities() -> void:
	spawn_npc(Vector3(-8.2, 0.04, -2.4), "res://assets/characters/chr_threeshadow_ast_b1_003.png", "سه‌سایه (راهنمای سایه‌ها)", "threeshadow")
	player.interactables.append({"key": "ambushed_caravan", "label": "بررسی کاروان غارت‌شده", "pos": Vector3(9.0, 0.05, -2.4), "radius": 3.8})

	spawn_enemy(Vector3(6.5, 0.05, 3.8), "راهزن جاده شاهی", "res://assets/enemies/eny_road_bandit_ast_b1_042.png", 76, 12, 4.2, 34, 16)
	spawn_enemy(Vector3(14.5, 0.05, 0.6), "راهزن جاده شاهی", "res://assets/enemies/eny_road_bandit_ast_b1_042.png", 80, 13, 4.3, 36, 18)
	spawn_enemy(Vector3(17.5, 0.05, 4.2), "سوار بی‌نشان", "res://assets/enemies/eny_unmarked_rider_ast_b1_043.png", 115, 16, 4.9, 55, 28, 0.022)

	spawn_portal_arch(Vector3(-22.5, 0.04, 1.5), "portal_settlement", "بازگشت به آبادی پارس (غرب)", Color(0.95, 0.72, 0.28))
	spawn_portal_arch(Vector3(0.0, 0.04, -15.2), "portal_ruin", "ورود به ویرانه بی‌نام (شمال)", Color(0.62, 0.36, 0.98))
	spawn_portal_arch(Vector3(22.5, 0.04, 1.5), "portal_court", "سفر به دربار شاهی پارس (شرق)", Color(0.32, 0.68, 0.98))


func _handle_region_interact(key: String) -> void:
	if key == "threeshadow":
		var dlg: Dictionary = SSNEQuestSystem.on_talk_threeshadow()
		show_quest_dlg(dlg, "سه‌سایه", "در شمال این جاده، ویرانه‌ای بی‌نام زیر غبار پنهان است. کاروان شاهی پیش از رسیدن به دربار در کمین افتاد.")
	elif key == "ambushed_caravan":
		var dlg: Dictionary = SSNEQuestSystem.on_inspect_ambushed_caravan()
		show_quest_dlg(dlg, "کاروان غارت‌شده", "مُهرهای گلی شکسته و بارنامه‌ها با خنجری بی‌نشان بریده شده‌اند. ردپاها به سوی ویرانه شمالی و دربار می‌رود.")
	elif key == "portal_settlement":
		SSNESceneFlow.goto_scene(SETTLEMENT_SCENE)
	elif key == "portal_ruin":
		SSNESceneFlow.goto_scene(RUIN_SCENE)
	elif key == "portal_court":
		SSNESceneFlow.goto_scene(ROYAL_COURT_SCENE)
