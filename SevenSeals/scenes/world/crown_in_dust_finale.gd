extends "res://scripts/world/ssne_3d_region_base.gd"
## Book I — Region 7 (FINALE): Crown in Dust (تاج در غبار — تخت‌جمشید در آتش)
## STAGE F — Reconstructed under MASTER_ART_BIBLE_V1 + MASTER_SCALE_LOCK_C2 + Stage D/E standards.
## Apocalyptic ember-choked Persepolis finale, Burned Archive, Evacuation Gate, First Seal Shrine & Phase-2 Finale Boss.

const WEST_WATCH_SCENE: String = "res://scenes/world/west_frontier_watchpost.tscn"
const SELF_SCENE: String = "res://scenes/world/crown_in_dust_finale.tscn"


func _get_region_config() -> Dictionary:
	return {
		"region_key": "crown_in_dust",
		"scene_path": SELF_SCENE,
		"title_fa": "تاج در غبار — فینال کتاب اول",
		"lore_fa": "فصل پایانی: تخت‌جمشید در آتش و خاکستر؛ بایگانی را نجات ده، مردم را تخلیه کن و محراب نخستین مُهر را بیدار ساز.",
		"music": "finale",
		"ambient": "finale",
		"spawn_pos": Vector3(-16.0, 0.05, 3.0),
		"cam_bounds_x": Vector2(-19.5, 19.5),
		"cam_bounds_z": Vector2(-12.0, 12.0),
	}


func _build_region_geometry() -> void:
	# 1. Scorched Persepolis Ash & Burned Earth Subfloor (cast_shadow = OFF)
	var ground := SSNE3DArchKit.add_box(_world_root, Vector3(0.0, -0.5, 0.0), Vector3(92.0, 1.0, 68.0), "burned_ground", true)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2. Multi-Material Scorched Persepolis Flooring (Non-overlapping C2 Stack)
	# Evacuation Roadway leading East to the Gatehouse (y_top = 0.020)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(13.0, 0.0, 2.0), Vector2(12.0, 6.2), "limestone_worn_path", ART_BIBLE.GROUND_LAYER_COURT_Y, true, "smoke_basalt")
	# Grand Shattered Persepolis Courtyard (y_top = 0.028)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, 0.0), Vector2(36.0, 24.0), "limestone_ruined", ART_BIBLE.GROUND_LAYER_PLAZA_Y, true, "smoke_basalt")
	# Cracked Royal Mosaic Runner leading to the First Seal Crown Shrine (y_top = 0.036)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(2.0, 0.0, -3.0), Vector2(4.4, 13.6), "royal_mosaic", ART_BIBLE.GROUND_LAYER_MOSAIC_Y, false)
	# Ash, Charred Rubble & Debris Grit
	SSNE3DArchKit.add_ground_wear_stones(_world_root, Vector3(-11.5, 0.0, -4.5), 14, Vector2(6.0, 5.5), "smoke_basalt", 701)
	SSNE3DArchKit.add_ground_wear_stones(_world_root, Vector3(11.0, 0.0, 6.5), 12, Vector2(6.5, 4.5), "smoke_basalt", 702)

	# 3. Monumental First Seal Crown Shrine (Center-North Hero Centerpiece)
	SSNE3DArchKit.build_black_stone_sanctuary(_world_root, _world_root, Vector3(2.0, 0.04, -10.0), _fire_lights, _embers)
	SSNE3DArchKit.build_contextual_beacon(_world_root, Vector3(2.0, 0.05, -10.0), ART_BIBLE.COL_QUEST_OBJECTIVE, 1.2)

	# 4. Burned Royal Archive Hall (West-North) + Tablet Racks + Beacon
	SSNE3DArchKit.build_scribe_archive(_world_root, Vector3(-12.5, 0.0, -9.5))
	SSNE3DArchKit.build_archive_tablet_rack(_world_root, Vector3(-15.2, 0.04, -6.2), 18.0)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(-12.5, 0.04, -4.5), _fire_lights, _embers, 3.0, 15.0)
	SSNE3DArchKit.build_contextual_beacon(_world_root, Vector3(-12.5, 0.05, -5.5), ART_BIBLE.COL_INTERACTIVE, 1.0)

	# 5. Civilian Evacuation Gatehouse (East) + Abandoned Cart + Safe Beacon
	SSNE3DArchKit.build_east_gatehouse(_world_root, _world_root, Vector3(17.5, 0.0, 2.0), _fire_lights, _embers)
	SSNE3DArchKit.build_caravan_cart(_world_root, Vector3(13.8, 0.0, 6.6), -32.0, true)
	SSNE3DArchKit.build_crate_amphora_cluster(_world_root, Vector3(12.2, 0.04, -2.6), 24.0)
	SSNE3DArchKit.build_contextual_beacon(_world_root, Vector3(15.5, 0.05, 2.0), ART_BIBLE.COL_HEALING, 1.05)

	# 6. Intact & Shattered Apadana Columns
	SSNE3DArchKit.build_achaemenid_column(_world_root, Vector3(-6.0, 0.04, -2.0), 4.2)
	SSNE3DArchKit.build_broken_column(_world_root, Vector3(10.0, 0.04, -2.0), -22.0)
	SSNE3DArchKit.build_broken_column(_world_root, Vector3(-6.0, 0.04, 8.5), 34.0)
	SSNE3DArchKit.build_achaemenid_column(_world_root, Vector3(10.0, 0.04, 8.5), 4.2)

	# 7. Intense Apocalyptic Fire Braziers across the Burning Courtyard
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(-3.0, 0.04, 5.5), _fire_lights, _embers, 2.9, 14.5)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(7.5, 0.04, 5.5), _fire_lights, _embers, 2.9, 14.5)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(12.5, 0.04, -7.5), _fire_lights, _embers, 2.8, 14.0)

	# 8. Fallen Stone Boulders framing perimeter wreckage
	for bp in [Vector3(-18.0, 0.0, -11.5), Vector3(-17.5, 0.0, 11.0), Vector3(16.5, 0.0, -11.0)]:
		SSNE3DArchKit.build_zagros_boulder(_world_root, bp as Vector3, 1.35)

	add_perimeter_walls(24.0, 16.5)


func _populate_region_entities() -> void:
	spawn_npc(Vector3(-8.5, 0.04, 2.5), "res://assets/characters/chr_white_clad_ast_b1_005.png", "سفیدپوش (نگهبان حافظه)", "white_clad", ART_BIBLE.COL_QUEST_OBJECTIVE)
	player.interactables.append({"key": "finale_archive", "label": "نجات اسناد بایگانی در آتش", "pos": Vector3(-12.5, 0.05, -5.5), "radius": 4.0})
	player.interactables.append({"key": "evacuate_civilians", "label": "گشودن راه تخلیه مردم", "pos": Vector3(15.5, 0.05, 2.0), "radius": 4.2})
	player.interactables.append({"key": "first_seal_shrine", "label": "بیدار کردن محراب نخستین مُهر", "pos": Vector3(2.0, 0.05, -10.0), "radius": 4.4})

	spawn_enemy(Vector3(-1.5, 0.05, -1.5), "پیشتاز غرب", "res://assets/enemies/eny_western_vanguard_ast_b1_098.png", 115, 17, 4.5, 60, 30)
	spawn_enemy(Vector3(9.5, 0.05, 1.5), "پیشتاز غرب", "res://assets/enemies/eny_western_vanguard_ast_b1_098.png", 115, 17, 4.5, 60, 30)
	# Book I Finale Boss (Scale Lock C2 BOSS_PIXEL_SIZE + Stage D Phase 2 & Vulnerable Window)
	var boss := spawn_enemy(Vector3(2.0, 0.05, -5.5), "باس: فرمانده پیشتازان غرب", "res://assets/enemies/eny_faceless_guardian_ast_b1_046.png", 250, 24, 4.2, 200, 120, ART_BIBLE.BOSS_PIXEL_SIZE)
	boss.is_boss = true

	spawn_portal_arch(Vector3(-21.0, 0.04, 3.0), "portal_west_watch", "بازگشت به دیده‌بانی غرب (غرب)", ART_BIBLE.COL_PUZZLE_STATE)


func _on_region_ready() -> void:
	SSNEDiagnostics.log_info("Book1Ch7_ArtBible", "Crown in Dust Finale Stage F visual benchmark live")


func _handle_region_interact(key: String) -> void:
	if key == "white_clad":
		var dlg: Dictionary = SSNEQuestSystem.on_talk_white_clad()
		show_quest_dlg(dlg, "سفیدپوش", "بایگانی می‌سوزد اما حافظه خاکستر نمی‌شود. اسناد را نجات ده، دروازه تخلیه را باز کن و نخستین مُهر را بیدار ساز!")
	elif key == "finale_archive":
		var dlg: Dictionary = SSNEQuestSystem.on_save_finale_archive()
		SSNE3DCombatVFX.spawn_seal_effect(_world_root, Vector3(-12.5, 0.12, -5.5), "memory", 3.6)
		show_quest_dlg(dlg, "بایگانی شاهی", "لوح‌های گلی و طومارهای کهن از میان شعله‌ها بیرون کشیده شدند!")
	elif key == "evacuate_civilians":
		var dlg: Dictionary = SSNEQuestSystem.on_evacuate_civilians()
		show_quest_dlg(dlg, "تخلیه غیرنظامیان", "راه خروج امن از دروازه شرقی باز شد و مردم پارس از محاصره گریختند.")
	elif key == "first_seal_shrine":
		var dlg: Dictionary = SSNEQuestSystem.on_activate_first_seal_shrine()
		SSNE3DCombatVFX.spawn_seal_effect(_world_root, Vector3(2.0, 0.15, -10.0), "fire", 7.2)
		SSNE3DCombatVFX.spawn_seal_effect(_world_root, Vector3(2.0, 0.15, -10.0), "memory", 5.4)
		_add_camera_shake(0.55)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("seal_stamp", -0.5)
		show_quest_dlg(dlg, "محراب نخستین مُهر", "نور طلایی-لاجوردی نخستین مُهر آسمان خاکستری پارس را شکافت! کتاب اول به پایان رسید و راه به سوی مُهر دوم گشوده شد.")
	elif key == "portal_west_watch":
		SSNESceneFlow.goto_scene(WEST_WATCH_SCENE)
