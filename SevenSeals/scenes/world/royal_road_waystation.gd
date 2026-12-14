extends "res://scripts/world/ssne_3d_region_base.gd"
## Book I — Region 2: Royal Road Waystation (راه شاهی — کاروان‌سرای سنگ‌فرش)
## STAGE F — Reconstructed under MASTER_ART_BIBLE_V1 + MASTER_SCALE_LOCK_C2 + Stage D/E standards.
## Dusty amber-ochre dusk, fortified caravanserai, ambushed caravan storytelling, Three-Shadow & Road Bandits.

const SETTLEMENT_SCENE: String = "res://scenes/world/persis_starting_settlement.tscn"
const RUIN_SCENE: String = "res://scenes/world/nameless_ruin_dungeon.tscn"
const ROYAL_COURT_SCENE: String = "res://scenes/world/persis_royal_court.tscn"
const SELF_SCENE: String = "res://scenes/world/royal_road_waystation.tscn"


func _get_region_config() -> Dictionary:
	return {
		"region_key": "royal_road",
		"scene_path": SELF_SCENE,
		"title_fa": "راه شاهی — ایستگاه کاروانی",
		"lore_fa": "فصل ۲: جاده سنگ‌فرش شاهنشاهی در گرگ‌ومیش غبارآلود؛ کاروانی در کمین راهزنان نابود شده و سه‌سایه سرنخی پنهان دارد.",
		"music": "royal_road",
		"ambient": "caravan_road",
		"spawn_pos": Vector3(-16.0, 0.05, 1.5),
		"cam_bounds_x": Vector2(-21.5, 21.5),
		"cam_bounds_z": Vector2(-13.5, 13.5),
	}


func _build_region_geometry() -> void:
	# 1. Base Zagros Foothill Earth Plane (cast_shadow = OFF)
	var ground := SSNE3DArchKit.add_box(_world_root, Vector3(0.0, -0.5, 0.0), Vector3(96.0, 1.0, 68.0), "zagros_earth", true)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2. Multi-Material Layered Ground & Transitions (Non-overlapping C2 Elevation Stack)
	# Dusty Road Shoulders framing the Royal Highway (y_top = 0.012)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, 1.5), Vector2(56.0, 9.6), "dusty_road", ART_BIBLE.GROUND_LAYER_ROAD_Y, false)
	# North Gravel Spur leading toward Nameless Ruin Dungeon
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, -9.8), Vector2(6.4, 13.0), "gravel_path", ART_BIBLE.GROUND_LAYER_ROAD_Y, false)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, -13.6), Vector2(5.2, 4.4), "limestone_ruined", ART_BIBLE.GROUND_LAYER_COURT_Y, false)
	# Paved Achaemenid Royal Highway with Carved Stone Kerbs (y_top = 0.020)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, 1.5), Vector2(52.0, 5.4), "limestone_worn_path", ART_BIBLE.GROUND_LAYER_COURT_Y, true, "carved_limestone")
	# West Caravanserai Courtyard (North & South wings butt cleanly to highway)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(-9.0, 0.0, -5.8), Vector2(12.2, 8.8), "limestone_courtyard", ART_BIBLE.GROUND_LAYER_COURT_Y, true, "carved_limestone")
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(-9.0, 0.0, 8.2), Vector2(11.6, 7.6), "limestone_courtyard", ART_BIBLE.GROUND_LAYER_COURT_Y, false)
	# Scattered Road Edge Wear Stones & Grit
	SSNE3DArchKit.add_ground_wear_stones(_world_root, Vector3(11.5, 0.0, 1.5), 14, Vector2(9.0, 4.4), "gravel_path", 301)
	SSNE3DArchKit.add_ground_wear_stones(_world_root, Vector3(0.0, 0.0, -9.5), 10, Vector2(3.6, 5.5), "carved_limestone", 302)

	# 3. Fortified Caravanserai Waystation (West)
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(-10.2, 0.0, -8.8), 0.0, false)
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(-10.5, 0.0, 10.6), 180.0, true)
	SSNE3DArchKit.build_bazaar_stall(_world_root, Vector3(-3.8, 0.04, -5.8), false)
	SSNE3DArchKit.build_bazaar_stall(_world_root, Vector3(-4.2, 0.04, 8.2), true)
	SSNE3DArchKit.build_stone_well(_world_root, Vector3(-13.8, 0.0, -4.6))
	SSNE3DArchKit.build_water_trough(_world_root, Vector3(-13.6, 0.0, 6.2), 10.0)
	SSNE3DArchKit.build_caravan_cart(_world_root, Vector3(-14.6, 0.0, 9.0), 16.0, false)
	SSNE3DArchKit.build_crate_amphora_cluster(_world_root, Vector3(-6.4, 0.04, 6.4), -18.0)

	# 4. Royal Highway Milestone Steles, Columns & Watch Braziers
	SSNE3DArchKit.build_milestone_stele(_world_root, Vector3(-16.0, 0.0, -1.8), 8.0)
	SSNE3DArchKit.build_milestone_stele(_world_root, Vector3(4.2, 0.0, -1.8), -6.0)
	SSNE3DArchKit.build_milestone_stele(_world_root, Vector3(16.8, 0.0, -1.8), 12.0)
	for mx in [-11.5, -2.8, 3.2, 13.5]:
		SSNE3DArchKit.build_achaemenid_column(_world_root, Vector3(mx, 0.04, -3.2), 3.0)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(-10.5, 0.04, -1.8), _fire_lights, _embers, 2.5, 13.0)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(0.0, 0.04, -3.6), _fire_lights, _embers, 2.5, 13.0)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(11.5, 0.04, 5.2), _fire_lights, _embers, 2.4, 12.5)

	# 5. Ambushed Caravan Wreckage (East-Center Environmental Storytelling Landmark)
	SSNE3DArchKit.build_caravan_cart(_world_root, Vector3(9.0, 0.0, -2.4), 24.0, true)
	SSNE3DArchKit.build_crate_amphora_cluster(_world_root, Vector3(11.4, 0.04, -3.4), -28.0)
	SSNE3DArchKit.build_broken_column(_world_root, Vector3(6.2, 0.0, -6.2), 40.0)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(9.6, 0.04, -0.4), _fire_lights, _embers, 2.2, 11.0)
	SSNE3DArchKit.build_contextual_beacon(_world_root, Vector3(9.0, 0.05, -2.4), ART_BIBLE.COL_QUEST_OBJECTIVE, 1.05)

	# 6. Zagros Foothill Boulders, Cypresses & Pomegranate Scrub
	for bp in [Vector3(-18.5, 0.0, -10.5), Vector3(6.5, 0.0, -11.0), Vector3(17.5, 0.0, -8.0), Vector3(14.0, 0.0, 10.5)]:
		SSNE3DArchKit.build_zagros_boulder(_world_root, bp as Vector3, 1.25)
	for tp in [Vector3(-16.8, 0.0, -6.2), Vector3(-2.6, 0.0, 11.4), Vector3(18.5, 0.0, 9.4)]:
		SSNE3DArchKit.build_cypress(_world_root, tp as Vector3, 1.05)
	for pp in [Vector3(-15.0, 0.0, 7.2), Vector3(4.2, 0.0, 9.2), Vector3(19.5, 0.0, 8.2)]:
		SSNE3DArchKit.build_pomegranate_shrub(_world_root, pp as Vector3)

	add_perimeter_walls(26.0, 18.0)


func _populate_region_entities() -> void:
	# Core Narrative NPC + Living Caravanserai Cast
	spawn_npc(Vector3(-8.2, 0.04, -2.4), "res://assets/characters/chr_threeshadow_ast_b1_003.png", "سه‌سایه (راهنمای سایه‌ها)", "threeshadow", ART_BIBLE.COL_QUEST_OBJECTIVE)
	spawn_npc(Vector3(-5.8, 0.04, 5.2), "res://assets/characters/chr_caravan_traveler_ast_b1_006.png", "کاروانی نجات‌یافته", "caravan_traveler", ART_BIBLE.COL_FRIENDLY_NPC)
	spawn_npc(Vector3(-12.6, 0.04, -1.6), "res://assets/characters/chr_caravan_guard_ast_b1_009.png", "نگهبان کاروان‌سرا", "caravan_guard", ART_BIBLE.COL_FRIENDLY_NPC)

	player.interactables.append({"key": "ambushed_caravan", "label": "بررسی کاروان غارت‌شده", "pos": Vector3(9.0, 0.05, -2.4), "radius": 3.8})

	spawn_enemy(Vector3(6.5, 0.05, 3.8), "راهزن جاده شاهی", "res://assets/enemies/eny_road_bandit_ast_b1_042.png", 76, 12, 4.2, 34, 16)
	spawn_enemy(Vector3(14.5, 0.05, 0.6), "راهزن جاده شاهی", "res://assets/enemies/eny_road_bandit_ast_b1_042.png", 80, 13, 4.3, 36, 18)
	spawn_enemy(Vector3(17.5, 0.05, 4.2), "سوار بی‌نشان", "res://assets/enemies/eny_unmarked_rider_ast_b1_043.png", 115, 16, 4.9, 55, 28, ART_BIBLE.ENEMY_PIXEL_SIZE)

	spawn_portal_arch(Vector3(-22.5, 0.04, 1.5), "portal_settlement", "بازگشت به آبادی پارس (غرب)", ART_BIBLE.COL_LANDMARK)
	spawn_portal_arch(Vector3(0.0, 0.04, -15.2), "portal_ruin", "ورود به ویرانه بی‌نام (شمال)", ART_BIBLE.COL_RARE_DISCOVERY)
	spawn_portal_arch(Vector3(22.5, 0.04, 1.5), "portal_court", "سفر به دربار شاهی پارس (شرق)", ART_BIBLE.COL_FRIENDLY_NPC)


func _on_region_ready() -> void:
	SSNEDiagnostics.log_info("Book1Ch2_ArtBible", "Royal Road Waystation Stage F visual benchmark live")


func _handle_region_interact(key: String) -> void:
	if key == "threeshadow":
		var dlg: Dictionary = SSNEQuestSystem.on_talk_threeshadow()
		show_quest_dlg(dlg, "سه‌سایه", "در شمال این جاده، ویرانه‌ای بی‌نام زیر غبار پنهان است. کاروان شاهی پیش از رسیدن به دربار در کمین افتاد.")
	elif key == "caravan_traveler":
		hud.show_dialogue("کاروانی نجات‌یافته", "سواران بی‌نشان تنها دنبال طومارها و بارنامه‌های شاهی بودند؛ حتی به خمره‌های روغن هم دست نزدند.", "")
	elif key == "caravan_guard":
		hud.show_dialogue("نگهبان کاروان‌سرا", "دروازه شمالی به سوی ویرانه‌ای می‌رود که هیچ چاپاری شبانه از کنارش نمی‌گذرد. آتشدان‌ها را دنبال کن.", "")
	elif key == "ambushed_caravan":
		var dlg: Dictionary = SSNEQuestSystem.on_inspect_ambushed_caravan()
		SSNE3DCombatVFX.spawn_seal_effect(_world_root, Vector3(9.0, 0.08, -2.4), "memory", 3.0)
		show_quest_dlg(dlg, "کاروان غارت‌شده", "مُهرهای گلی شکسته و بارنامه‌ها با خنجری بی‌نشان بریده شده‌اند. ردپاها به سوی ویرانه شمالی و دربار می‌رود.")
	elif key == "portal_settlement":
		SSNESceneFlow.goto_scene(SETTLEMENT_SCENE)
	elif key == "portal_ruin":
		SSNESceneFlow.goto_scene(RUIN_SCENE)
	elif key == "portal_court":
		SSNESceneFlow.goto_scene(ROYAL_COURT_SCENE)
