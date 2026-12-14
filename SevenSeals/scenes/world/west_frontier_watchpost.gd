extends "res://scripts/world/ssne_3d_region_base.gd"
## Book I — Region 6: West Frontier Watchpost (دیده‌بانی غرب — پادگان در مه)
## STAGE F — Reconstructed under MASTER_ART_BIBLE_V1 + MASTER_SCALE_LOCK_C2 + Stage D/E standards.
## Cold ash-blue moonlit mist, frontier barracks, West Merchant, Wanderer & Western Vanguard skirmish.

const RED_PASS_SCENE: String = "res://scenes/world/red_pass_frontier.tscn"
const FINALE_SCENE: String = "res://scenes/world/crown_in_dust_finale.tscn"
const SELF_SCENE: String = "res://scenes/world/west_frontier_watchpost.tscn"


func _get_region_config() -> Dictionary:
	return {
		"region_key": "west_watchpost",
		"scene_path": SELF_SCENE,
		"title_fa": "دیده‌بانی غرب — پادگان در مه",
		"lore_fa": "فصل ۶: سکوتی سنگین بر مرز غربی افتاده؛ پیشتازان دشمن از مه سر برآورده‌اند و سرگردان نشانه نهایی را می‌شناسد.",
		"music": "west_watchpost",
		"ambient": "memory_silence",
		"spawn_pos": Vector3(-18.0, 0.05, 1.5),
		"cam_bounds_x": Vector2(-20.5, 20.5),
		"cam_bounds_z": Vector2(-11.5, 11.5),
	}


func _build_region_geometry() -> void:
	# 1. Cold Frontier Mud & Earth Subfloor (cast_shadow = OFF)
	var ground := SSNE3DArchKit.add_box(_world_root, Vector3(0.0, -0.5, 0.0), Vector3(92.0, 1.0, 64.0), "frontier_mud", true)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2. Multi-Material Watchpost Grounding (Non-overlapping C2 Stack)
	# Mist-Shrouded Gravel Approaches (y_top = 0.012)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, 1.5), Vector2(52.0, 9.8), "gravel_path", ART_BIBLE.GROUND_LAYER_ROAD_Y, false)
	# Paved Garrison Road with Carved Stone Kerbs (y_top = 0.020)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, 1.5), Vector2(48.0, 5.4), "limestone_worn_path", ART_BIBLE.GROUND_LAYER_COURT_Y, true, "carved_limestone")
	# North Barracks & Command Courtyard (butts cleanly to north kerb)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(-2.5, 0.0, -5.6), Vector2(18.0, 8.6), "limestone_courtyard", ART_BIBLE.GROUND_LAYER_COURT_Y, true, "carved_limestone")
	# South-West Merchant Supply Pad
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(-11.0, 0.0, 7.2), Vector2(9.2, 6.0), "limestone_courtyard", ART_BIBLE.GROUND_LAYER_COURT_Y, false)
	# Scattered Frontier Grit & Cobble Stones
	SSNE3DArchKit.add_ground_wear_stones(_world_root, Vector3(11.0, 0.0, 1.5), 14, Vector2(8.0, 4.6), "gravel_path", 601)

	# 3. Western Barracks, Supply Cart & Watchpost Structures
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(-10.5, 0.0, -8.2), 0.0, true)
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(8.5, 0.0, -8.4), 180.0, false)
	SSNE3DArchKit.build_bazaar_stall(_world_root, Vector3(-11.0, 0.04, 7.6), true)
	SSNE3DArchKit.build_crate_amphora_cluster(_world_root, Vector3(-7.6, 0.04, 7.4), -16.0)
	SSNE3DArchKit.build_caravan_cart(_world_root, Vector3(-15.2, 0.0, 7.2), 12.0, false)
	SSNE3DArchKit.build_stone_well(_world_root, Vector3(-2.5, 0.0, -7.2))
	SSNE3DArchKit.build_water_trough(_world_root, Vector3(2.8, 0.0, -6.4), 8.0)

	# 4. Command Intelligence Table (Center-North) + Tablet Rack + Quest Beacon
	SSNE3DArchKit.add_box(_world_root, Vector3(-2.5, 0.55, -2.5), Vector3(1.8, 1.1, 1.1), "cedar_timber", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(-2.5, 1.15, -2.5), Vector3(0.9, 0.10, 0.6), "lapis_frieze", false)
	SSNE3DArchKit.build_archive_tablet_rack(_world_root, Vector3(-0.2, 0.04, -3.4), -20.0)
	SSNE3DArchKit.build_contextual_beacon(_world_root, Vector3(-2.5, 0.05, -2.5), ART_BIBLE.COL_QUEST_OBJECTIVE, 0.95)

	# 5. Perimeter Braziers cutting through cold moonlit mist
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(-14.0, 0.04, -2.2), _fire_lights, _embers, 2.5, 13.0)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(-2.5, 0.04, 5.2), _fire_lights, _embers, 2.5, 13.0)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(12.5, 0.04, -2.0), _fire_lights, _embers, 2.5, 13.0)

	# 6. Cypresses & Frontier Boulders
	for tp in [Vector3(-17.5, 0.0, -9.5), Vector3(16.5, 0.0, -9.5), Vector3(16.0, 0.0, 10.5)]:
		SSNE3DArchKit.build_cypress(_world_root, tp as Vector3, 1.1)
	for bp in [Vector3(-18.5, 0.0, 11.2), Vector3(4.5, 0.0, 11.0), Vector3(18.5, 0.0, -6.5)]:
		SSNE3DArchKit.build_zagros_boulder(_world_root, bp as Vector3, 1.25)

	add_perimeter_walls(25.0, 16.0)


func _populate_region_entities() -> void:
	spawn_npc(Vector3(-11.0, 0.04, 5.0), "res://assets/characters/chr_west_merchant_ast_b1_013.png", "بازرگان مرز غرب", "west_merchant", ART_BIBLE.COL_INTERACTIVE)
	spawn_npc(Vector3(-5.2, 0.04, -3.5), "res://assets/characters/chr_wanderer_ast_b1_004.png", "سرگردان", "wanderer", ART_BIBLE.COL_QUEST_OBJECTIVE)
	player.interactables.append({"key": "west_intel", "label": "بررسی اسناد اطلاعاتی غرب", "pos": Vector3(-2.5, 0.05, -2.5), "radius": 3.5})

	spawn_enemy(Vector3(7.5, 0.05, 0.8), "پیشتاز غرب", "res://assets/enemies/eny_western_vanguard_ast_b1_098.png", 104, 16, 4.4, 54, 26)
	spawn_enemy(Vector3(13.5, 0.05, 4.4), "پیشتاز غرب", "res://assets/enemies/eny_western_vanguard_ast_b1_098.png", 108, 17, 4.5, 56, 28)
	spawn_enemy(Vector3(15.5, 0.05, -1.8), "سوار بی‌نشان", "res://assets/enemies/eny_unmarked_rider_ast_b1_043.png", 125, 18, 5.0, 64, 34, ART_BIBLE.ENEMY_PIXEL_SIZE)

	spawn_portal_arch(Vector3(-22.0, 0.04, 1.5), "portal_red_pass", "بازگشت به گذرگاه سرخ (غرب)", ART_BIBLE.COL_DAMAGE_DANGER)
	spawn_portal_arch(Vector3(21.5, 0.04, 1.5), "portal_finale", "ورود به فینال: تاج در غبار (شرق)", ART_BIBLE.COL_QUEST_OBJECTIVE)


func _on_region_ready() -> void:
	SSNEDiagnostics.log_info("Book1Ch6_ArtBible", "West Frontier Watchpost Stage F visual benchmark live")


func _handle_region_interact(key: String) -> void:
	if key == "west_merchant":
		var dlg: Dictionary = SSNEQuestSystem.on_talk_west_merchant()
		show_quest_dlg(dlg, "بازرگان غرب", "دود از سمت پایتخت بلند شده... سپاه پیشتاز غرب از شب گذشته به دروازه‌های تخت‌جمشید نزدیک شده است.")
	elif key == "wanderer":
		var dlg: Dictionary = SSNEQuestSystem.on_talk_wanderer()
		show_quest_dlg(dlg, "سرگردان", "وقتی تاج در غبار فرو می‌رود، فقط نخستین مُهر می‌تواند حافظه زمین و آتش را زنده نگه دارد. شتاب کن!")
	elif key == "west_intel":
		var dlg: Dictionary = SSNEQuestSystem.on_inspect_west_intel()
		SSNE3DCombatVFX.spawn_seal_effect(_world_root, Vector3(-2.5, 0.12, -2.5), "memory", 3.0)
		show_quest_dlg(dlg, "اسناد اطلاعاتی غرب", "نقشه یورش مستقیم به بایگانی شاهی در تخت‌جمشید کشف شد.")
	elif key == "portal_red_pass":
		SSNESceneFlow.goto_scene(RED_PASS_SCENE)
	elif key == "portal_finale":
		SSNESceneFlow.goto_scene(FINALE_SCENE)
