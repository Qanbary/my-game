extends "res://scripts/world/ssne_3d_region_base.gd"
## Book I — Region 3: Nameless Ruin Dungeon (ویرانه بی‌نام — سیاه‌چاله باستانی)
## STAGE F — Reconstructed under MASTER_ART_BIBLE_V1 + MASTER_SCALE_LOCK_C2 + Stage D/E standards.
## Obsidian-violet crypt atmosphere, broken basalt colonnade, Ruin Altar & Phase-2 Faceless Guardian Boss.

const ROYAL_ROAD_SCENE: String = "res://scenes/world/royal_road_waystation.tscn"
const SELF_SCENE: String = "res://scenes/world/nameless_ruin_dungeon.tscn"


func _get_region_config() -> Dictionary:
	return {
		"region_key": "nameless_ruin",
		"scene_path": SELF_SCENE,
		"title_fa": "ویرانه بی‌نام — تالار فراموشی",
		"lore_fa": "فصل ۳: سیاه‌چاله بازالتی پیش از هخامنشیان؛ نگهبان بی‌چهره از محراب دومین نشانه پاسداری می‌کند.",
		"music": "nameless_ruin",
		"ambient": "memory_silence",
		"spawn_pos": Vector3(0.0, 0.05, 13.0),
		"cam_bounds_x": Vector2(-11.5, 11.5),
		"cam_bounds_z": Vector2(-12.0, 12.0),
	}


func _on_region_ready() -> void:
	if SSNEQuestSystem != null and SSNEQuestSystem.has_method("on_enter_nameless_ruin"):
		SSNEQuestSystem.on_enter_nameless_ruin()
	SSNEDiagnostics.log_info("Book1Ch3_ArtBible", "Nameless Ruin Dungeon Stage F visual benchmark live")


func _build_region_geometry() -> void:
	# 1. Dark Basalt Crypt Subfloor (cast_shadow = OFF)
	var ground := SSNE3DArchKit.add_box(_world_root, Vector3(0.0, -0.5, 0.0), Vector3(64.0, 1.0, 64.0), "dark_basalt", true)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2. Multi-Material Crypt Flooring (Non-overlapping C2 Stack)
	# Outer Cracked Limestone Nave with Smoke-Basalt Kerbs (y_top = 0.020)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, 0.5), Vector2(24.0, 26.0), "limestone_ruined", ART_BIBLE.GROUND_LAYER_COURT_Y, true, "smoke_basalt")
	# Raised Ritual Inner Sanctum Platform around the Altar (y_top = 0.028)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, -6.2), Vector2(12.4, 10.6), "limestone_plaza", ART_BIBLE.GROUND_LAYER_PLAZA_Y, true, "carved_limestone")
	# Ceremonial Mosaic Runner down the Crypt Nave (y_top = 0.036)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, -3.5), Vector2(3.6, 13.2), "royal_mosaic", ART_BIBLE.GROUND_LAYER_MOSAIC_Y, false)
	# Fallen Basalt & Limestone Rubble Grit
	SSNE3DArchKit.add_ground_wear_stones(_world_root, Vector3(-8.5, 0.0, 3.0), 12, Vector2(4.2, 8.0), "smoke_basalt", 401)
	SSNE3DArchKit.add_ground_wear_stones(_world_root, Vector3(8.5, 0.0, 3.0), 12, Vector2(4.2, 8.0), "smoke_basalt", 402)

	# 3. Heavy Basalt Crypt Perimeter Walls with Stepped Parapets
	SSNE3DArchKit.add_box(_world_root, Vector3(-16.5, 2.8, 0.0), Vector3(2.4, 5.6, 34.0), "dark_basalt", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(16.5, 2.8, 0.0), Vector3(2.4, 5.6, 34.0), "dark_basalt", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 2.8, -16.5), Vector3(34.0, 5.6, 2.4), "dark_basalt", true)

	# 4. Ancient Ruin Altar Centerpiece (North Sanctum) + Semantic Puzzle Beacon
	SSNE3DArchKit.build_black_stone_sanctuary(_world_root, _world_root, Vector3(0.0, 0.04, -10.5), _fire_lights, _embers)
	SSNE3DArchKit.build_contextual_beacon(_world_root, Vector3(0.0, 0.05, -10.5), ART_BIBLE.COL_PUZZLE_STATE, 1.15)

	# 5. Intact & Shattered Crypt Colonnade flanking the Nave
	SSNE3DArchKit.build_achaemenid_column(_world_root, Vector3(-7.8, 0.04, -8.0), 3.8)
	SSNE3DArchKit.build_achaemenid_column(_world_root, Vector3(7.8, 0.04, -8.0), 3.8)
	SSNE3DArchKit.build_broken_column(_world_root, Vector3(-7.8, 0.04, -1.5), 22.0)
	SSNE3DArchKit.build_achaemenid_column(_world_root, Vector3(7.8, 0.04, -1.5), 3.6)
	SSNE3DArchKit.build_achaemenid_column(_world_root, Vector3(-7.8, 0.04, 5.0), 3.6)
	SSNE3DArchKit.build_broken_column(_world_root, Vector3(7.8, 0.04, 5.0), -28.0)

	# 6. Crypt Fire Braziers casting harsh contrast shadows
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(-5.2, 0.04, 7.5), _fire_lights, _embers, 2.6, 13.5)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(5.2, 0.04, 7.5), _fire_lights, _embers, 2.6, 13.5)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(-9.5, 0.04, -5.5), _fire_lights, _embers, 2.4, 12.0)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(9.5, 0.04, -5.5), _fire_lights, _embers, 2.4, 12.0)

	# 7. Collapsed Stone Boulders & Relics in Crypt Corners
	for bp in [Vector3(-12.5, 0.0, 10.5), Vector3(12.5, 0.0, 10.5), Vector3(-12.0, 0.0, -12.0), Vector3(12.0, 0.0, -12.0)]:
		SSNE3DArchKit.build_zagros_boulder(_world_root, bp as Vector3, 1.3)

	add_perimeter_walls(16.0, 16.5)


func _populate_region_entities() -> void:
	player.interactables.append({"key": "ruin_altar", "label": "بررسی محراب ویرانه بی‌نام", "pos": Vector3(0.0, 0.05, -10.5), "radius": 4.2})

	spawn_enemy(Vector3(-6.2, 0.05, 1.8), "نگهبان ویرانه", "res://assets/enemies/eny_ruin_alpha_ast_b1_044.png", 86, 14, 4.3, 42, 20)
	spawn_enemy(Vector3(6.2, 0.05, 1.8), "سایه کهن", "res://assets/enemies/eny_ruin_beta_ast_b1_045.png", 82, 15, 4.7, 44, 22)
	# Dungeon Boss: Faceless Guardian (Scale Lock C2 BOSS_PIXEL_SIZE + Stage D Phase 2 & Vulnerable Window)
	var boss := spawn_enemy(Vector3(0.0, 0.05, -5.2), "باس: نگهبان بی‌چهره", "res://assets/enemies/eny_faceless_guardian_ast_b1_046.png", 220, 22, 4.0, 140, 85, ART_BIBLE.BOSS_PIXEL_SIZE)
	boss.is_boss = true

	spawn_portal_arch(Vector3(0.0, 0.04, 15.0), "portal_road", "خروج به راه شاهی (جنوب)", ART_BIBLE.COL_LANDMARK)


func _handle_region_interact(key: String) -> void:
	if key == "ruin_altar":
		var dlg: Dictionary = SSNEQuestSystem.on_inspect_ruin_altar()
		SSNE3DCombatVFX.spawn_seal_effect(_world_root, Vector3(0.0, 0.12, -10.5), "shadow", 5.6)
		_add_camera_shake(0.42)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("seal_stamp", -1.5)
		show_quest_dlg(dlg, "محراب ویرانه بی‌نام", "خطوط فراموش‌شده بر بازالت می‌سوزند؛ نام واقعی هفت مُهر از یاد رفته اما پژواک آن در جانت طنین می‌اندازد.")
	elif key == "portal_road":
		SSNESceneFlow.goto_scene(ROYAL_ROAD_SCENE)
