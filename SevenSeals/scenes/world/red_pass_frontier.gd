extends "res://scripts/world/ssne_3d_region_base.gd"
## Book I — Region 5: Red Pass Frontier (گذرگاه سرخ — دژ و مشعل‌های مرزی)
## STAGE F — Reconstructed under MASTER_ART_BIBLE_V1 + MASTER_SCALE_LOCK_C2 + Stage D/E standards.
## Volcanic crimson canyon dusk, twin ignitable fire beacons, frontier barricades & hostile raiders.

const ROYAL_COURT_SCENE: String = "res://scenes/world/persis_royal_court.tscn"
const WEST_WATCH_SCENE: String = "res://scenes/world/west_frontier_watchpost.tscn"
const SELF_SCENE: String = "res://scenes/world/red_pass_frontier.tscn"


func _get_region_config() -> Dictionary:
	return {
		"region_key": "red_pass",
		"scene_path": SELF_SCENE,
		"title_fa": "گذرگاه سرخ — دژ کوهستانی",
		"lore_fa": "فصل ۵: تنگه خون‌رنگ زاگرس؛ دو مشعل هشدار مرزی خاموش شده‌اند و مهاجمان به تدارکات دژ یورش آورده‌اند.",
		"music": "royal_road",
		"ambient": "red_pass",
		"spawn_pos": Vector3(-18.0, 0.05, 1.0),
		"cam_bounds_x": Vector2(-21.5, 21.5),
		"cam_bounds_z": Vector2(-10.5, 10.5),
	}


func _build_region_geometry() -> void:
	# 1. Red Canyon Zagros Rock Base Plane (cast_shadow = OFF)
	var ground := SSNE3DArchKit.add_box(_world_root, Vector3(0.0, -0.5, 0.0), Vector3(96.0, 1.0, 60.0), "red_rock", true)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2. Multi-Material Gorge & Watch Ledge Grounding (Non-overlapping C2 Stack)
	# Dusty Gorge Road Shoulders & Beacon Approach Ledges (y_top = 0.012)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, 1.0), Vector2(54.0, 10.0), "dusty_road", ART_BIBLE.GROUND_LAYER_ROAD_Y, false)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(-9.5, 0.0, -5.8), Vector2(6.4, 5.2), "gravel_path", ART_BIBLE.GROUND_LAYER_ROAD_Y, false)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(11.5, 0.0, -5.8), Vector2(6.4, 5.2), "gravel_path", ART_BIBLE.GROUND_LAYER_ROAD_Y, false)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(9.5, 0.0, 7.6), Vector2(7.6, 5.4), "gravel_path", ART_BIBLE.GROUND_LAYER_ROAD_Y, false)
	# Fortified Worn Stone Mountain Pass Road with Carved Kerbs (y_top = 0.020)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, 1.0), Vector2(50.0, 5.6), "limestone_worn_path", ART_BIBLE.GROUND_LAYER_COURT_Y, true, "carved_limestone")
	# Scattered Red Canyon Grit & Scree Stones
	SSNE3DArchKit.add_ground_wear_stones(_world_root, Vector3(-8.0, 0.0, 5.5), 12, Vector2(8.0, 3.2), "red_rock", 501)
	SSNE3DArchKit.add_ground_wear_stones(_world_root, Vector3(10.0, 0.0, -3.2), 12, Vector2(8.0, 3.2), "gravel_path", 502)

	# 3. Fortified Twin-Tower Frontier Gatehouse in the Middle of the Pass
	SSNE3DArchKit.build_east_gatehouse(_world_root, _world_root, Vector3(0.0, 0.0, 1.0), _fire_lights, _embers)

	# 4. West & East Signal Beacon Towers (Masonry + Stepped Merlons + Elevated Braziers + Beacons)
	SSNE3DArchKit.add_box(_world_root, Vector3(-9.5, 1.6, -7.2), Vector3(3.2, 3.2, 3.2), "carved_limestone", true)
	SSNE3DArchKit.add_merlon_row(_world_root, Vector3(-10.8, 3.2, -5.75), Vector3(1.0, 0.0, 0.0), 4, 0.85, "carved_limestone")
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(-9.5, 3.2, -7.2), _fire_lights, _embers, 2.2, 12.0)
	SSNE3DArchKit.build_contextual_beacon(_world_root, Vector3(-9.5, 0.05, -5.2), ART_BIBLE.COL_QUEST_OBJECTIVE, 1.0)

	SSNE3DArchKit.add_box(_world_root, Vector3(11.5, 1.6, -7.2), Vector3(3.2, 3.2, 3.2), "carved_limestone", true)
	SSNE3DArchKit.add_merlon_row(_world_root, Vector3(10.2, 3.2, -5.75), Vector3(1.0, 0.0, 0.0), 4, 0.85, "carved_limestone")
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(11.5, 3.2, -7.2), _fire_lights, _embers, 2.2, 12.0)
	SSNE3DArchKit.build_contextual_beacon(_world_root, Vector3(11.5, 0.05, -5.2), ART_BIBLE.COL_QUEST_OBJECTIVE, 1.0)

	# 5. Frontier Supply Depot (South-East) + Garrison Props
	SSNE3DArchKit.build_bazaar_stall(_world_root, Vector3(9.5, 0.04, 7.6), false)
	SSNE3DArchKit.build_crate_amphora_cluster(_world_root, Vector3(12.2, 0.04, 7.2), 20.0)
	SSNE3DArchKit.build_water_trough(_world_root, Vector3(-14.2, 0.0, 5.4), -12.0)
	SSNE3DArchKit.build_milestone_stele(_world_root, Vector3(-15.5, 0.0, -2.2), 14.0)
	SSNE3DArchKit.build_contextual_beacon(_world_root, Vector3(9.5, 0.05, 7.6), ART_BIBLE.COL_INTERACTIVE, 0.95)

	# 6. Canyon Boulder Ridges framing North & South Cliffs
	for bx in [-18.0, -11.0, -4.0, 4.0, 12.0, 19.0]:
		SSNE3DArchKit.build_zagros_boulder(_world_root, Vector3(bx, 0.0, -11.8), 1.6)
		SSNE3DArchKit.build_zagros_boulder(_world_root, Vector3(bx, 0.0, 12.5), 1.5)

	add_perimeter_walls(26.0, 15.0)


func _populate_region_entities() -> void:
	spawn_npc(Vector3(-12.5, 0.04, 3.5), "res://assets/characters/chr_frontier_guard_ast_b1_012.png", "فرمانده دژ گذرگاه سرخ", "frontier_commander", ART_BIBLE.COL_QUEST_OBJECTIVE)
	spawn_npc(Vector3(-6.2, 0.04, 4.6), "res://assets/characters/chr_caravan_guard_ast_b1_009.png", "دیده‌بان تنگه", "pass_scout", ART_BIBLE.COL_FRIENDLY_NPC)

	player.interactables.append({"key": "beacon_west", "label": "افروختن مشعل غرب", "pos": Vector3(-9.5, 0.05, -5.2), "radius": 3.8})
	player.interactables.append({"key": "beacon_east", "label": "افروختن مشعل شرق", "pos": Vector3(11.5, 0.05, -5.2), "radius": 3.8})
	player.interactables.append({"key": "frontier_supplies", "label": "ایمن‌سازی تدارکات مرزی", "pos": Vector3(9.5, 0.05, 7.6), "radius": 3.8})

	spawn_enemy(Vector3(6.5, 0.05, -1.5), "مهاجم گذرگاه سرخ", "res://assets/enemies/eny_frontier_hostile_ast_b1_047.png", 92, 14, 4.4, 46, 22)
	spawn_enemy(Vector3(14.0, 0.05, 3.2), "مهاجم گذرگاه سرخ", "res://assets/enemies/eny_frontier_hostile_ast_b1_047.png", 96, 15, 4.5, 48, 24)
	spawn_enemy(Vector3(16.5, 0.05, -3.8), "گرگ زاگرس", "res://assets/enemies/eny_zagros_wolf_m9.png", 64, 12, 5.4, 34, 14, ART_BIBLE.BEAST_PIXEL_SIZE)

	spawn_portal_arch(Vector3(-22.5, 0.04, 1.0), "portal_court", "بازگشت به دربار شاهی (غرب)", ART_BIBLE.COL_FRIENDLY_NPC)
	spawn_portal_arch(Vector3(22.5, 0.04, 1.0), "portal_west_watch", "حرکت به دیده‌بانی غرب (شرق)", ART_BIBLE.COL_PUZZLE_STATE)


func _on_region_ready() -> void:
	SSNEDiagnostics.log_info("Book1Ch5_ArtBible", "Red Pass Frontier Stage F visual benchmark live")


func _handle_region_interact(key: String) -> void:
	if key == "frontier_commander":
		var dlg: Dictionary = SSNEQuestSystem.on_talk_frontier_commander()
		show_quest_dlg(dlg, "فرمانده گذرگاه سرخ", "اگر دو مشعل غرب و شرق را روشن کنی و تدارکات را پس بگیری، خط دفاعی ما دوام می‌آورد!")
	elif key == "pass_scout":
		hud.show_dialogue("دیده‌بان تنگه", "مهاجمان از سمت شرقی دروازه سرازیر شده‌اند و گرگ‌های زاگرس هم به بوی آتش و خون نزدیک شده‌اند.", "")
	elif key == "beacon_west":
		var dlg: Dictionary = SSNEQuestSystem.on_ignite_beacon("beacon_west")
		SSNE3DCombatVFX.spawn_seal_effect(_world_root, Vector3(-9.5, 3.3, -7.2), "fire", 4.6)
		_add_camera_shake(0.35)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("seal_stamp", -2.0)
		show_quest_dlg(dlg, "مشعل غرب", "شعله‌های هشدار بر فراز برج غربی زبانه کشید!")
	elif key == "beacon_east":
		var dlg: Dictionary = SSNEQuestSystem.on_ignite_beacon("beacon_east")
		SSNE3DCombatVFX.spawn_seal_effect(_world_root, Vector3(11.5, 3.3, -7.2), "fire", 4.6)
		_add_camera_shake(0.35)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("seal_stamp", -2.0)
		show_quest_dlg(dlg, "مشعل شرق", "مشعل شرقی روشن شد؛ پیام هشدار به دیده‌بانی غرب رسید!")
	elif key == "frontier_supplies":
		var dlg: Dictionary = SSNEQuestSystem.on_secure_frontier_supplies()
		show_quest_dlg(dlg, "تدارکات مرزی", "صندوق‌های سلاح و آذوقه از دست مهاجمان نجات یافت.")
	elif key == "portal_court":
		SSNESceneFlow.goto_scene(ROYAL_COURT_SCENE)
	elif key == "portal_west_watch":
		SSNESceneFlow.goto_scene(WEST_WATCH_SCENE)
