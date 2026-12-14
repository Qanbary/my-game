extends "res://scripts/world/ssne_3d_region_base.gd"
## Book I — Region 4: Persis Royal Court (دربار شاهی پارس — تالار آپادانا)
## STAGE F — Reconstructed under MASTER_ART_BIBLE_V1 + MASTER_SCALE_LOCK_C2 + Stage D/E standards.
## Majestic twilight indigo & royal gold atmosphere, 8 Apadana fluted columns, Scribe Archive & court intrigue clues.

const ROYAL_ROAD_SCENE: String = "res://scenes/world/royal_road_waystation.tscn"
const RED_PASS_SCENE: String = "res://scenes/world/red_pass_frontier.tscn"
const SELF_SCENE: String = "res://scenes/world/persis_royal_court.tscn"


func _get_region_config() -> Dictionary:
	return {
		"region_key": "royal_court",
		"scene_path": SELF_SCENE,
		"title_fa": "دربار شاهی پارس — تالار آپادانا",
		"lore_fa": "فصل ۴: در شکوه ستون‌های آپادانا و کتیبه‌های لاجوردی، سند جعلی دربار پرده از خیانتی در مرز غربی برمی‌دارد.",
		"music": "royal_court",
		"ambient": "settlement",
		"spawn_pos": Vector3(-16.0, 0.05, 2.0),
		"cam_bounds_x": Vector2(-19.5, 19.5),
		"cam_bounds_z": Vector2(-11.5, 11.5),
	}


func _build_region_geometry() -> void:
	# 1. Grand Persepolis Limestone Terrace Subfloor (cast_shadow = OFF)
	var ground := SSNE3DArchKit.add_box(_world_root, Vector3(0.0, -0.5, 0.0), Vector3(88.0, 1.0, 68.0), "carved_limestone", true)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2. Multi-Material Apadana Ceremonial Flooring (Non-overlapping C2 Stack)
	# Outer Dressed Courtyard Approaches (y_top = 0.020)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, 0.0), Vector2(46.0, 26.0), "limestone_courtyard", ART_BIBLE.GROUND_LAYER_COURT_Y, true, "carved_limestone")
	# Grand Apadana Hall Dressed Limestone Plaza (y_top = 0.028)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, 0.0), Vector2(28.0, 18.0), "limestone_plaza", ART_BIBLE.GROUND_LAYER_PLAZA_Y, true, "carved_limestone")
	# Central Royal Lapis & Gold Mosaic Runner leading to the Scribe Archive (y_top = 0.036)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, -1.8), Vector2(4.6, 13.0), "royal_mosaic", ART_BIBLE.GROUND_LAYER_MOSAIC_Y, false)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, 2.0), Vector2(26.0, 3.2), "royal_mosaic", ART_BIBLE.GROUND_LAYER_MOSAIC_Y, false)

	# 3. Grand Apadana 8-Column Royal Hall Framing
	for cx in [-11.0, -4.0, 4.0, 11.0]:
		SSNE3DArchKit.build_achaemenid_column(_world_root, Vector3(cx, 0.04, -7.2), 4.6)
		SSNE3DArchKit.build_achaemenid_column(_world_root, Vector3(cx, 0.04, 7.6), 4.6)

	# 4. Monumental Royal Scribe Archive Hall (North Center) + Twin Clay Tablet Racks
	SSNE3DArchKit.build_scribe_archive(_world_root, Vector3(0.0, 0.0, -11.5))
	SSNE3DArchKit.build_archive_tablet_rack(_world_root, Vector3(-4.2, 0.04, -9.0), 12.0)
	SSNE3DArchKit.build_archive_tablet_rack(_world_root, Vector3(4.2, 0.04, -9.0), -12.0)

	# 5. Flanking Royal Persian Garden Terraces (North-West & North-East)
	SSNE3DArchKit.build_garden_terrace(_world_root, Vector3(-13.8, 0.0, -11.4), Vector2(6.4, 3.4))
	SSNE3DArchKit.build_garden_terrace(_world_root, Vector3(13.8, 0.0, -11.4), Vector2(6.4, 3.4))

	# 6. Ceremonial Lapis & Crimson Pavilions
	SSNE3DArchKit.build_bazaar_stall(_world_root, Vector3(-12.5, 0.04, -1.8), true)
	SSNE3DArchKit.build_bazaar_stall(_world_root, Vector3(12.5, 0.04, -1.8), false)

	# 7. Forged Document Lectern (NW) & Caravan Manifest Table (NE) + Semantic Quest Beacons
	SSNE3DArchKit.add_box(_world_root, Vector3(-6.8, 0.55, -4.5), Vector3(1.6, 1.1, 1.0), "cedar_timber", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(-6.8, 1.15, -4.5), Vector3(0.7, 0.12, 0.5), "lapis_frieze", false)
	SSNE3DArchKit.build_contextual_beacon(_world_root, Vector3(-6.8, 0.05, -4.5), ART_BIBLE.COL_QUEST_OBJECTIVE, 0.90)

	SSNE3DArchKit.add_box(_world_root, Vector3(6.8, 0.55, -4.5), Vector3(1.6, 1.1, 1.0), "cedar_timber", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(6.8, 1.15, -4.5), Vector3(0.7, 0.12, 0.5), "crimson_cloth", false)
	SSNE3DArchKit.build_contextual_beacon(_world_root, Vector3(6.8, 0.05, -4.5), ART_BIBLE.COL_QUEST_OBJECTIVE, 0.90)

	# 8. Royal Court Braziers, Cypresses & Pomegranate Shrubs
	for bx in [-8.0, 0.0, 8.0]:
		SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(bx, 0.04, -2.5), _fire_lights, _embers, 2.5, 13.5)
	for tp in [Vector3(-16.5, 0.0, -10.5), Vector3(16.5, 0.0, -10.5), Vector3(-16.5, 0.0, 11.0), Vector3(16.5, 0.0, 11.0)]:
		SSNE3DArchKit.build_cypress(_world_root, tp as Vector3, 1.15)
	for pp in [Vector3(-10.2, 0.0, 10.8), Vector3(10.2, 0.0, 10.8)]:
		SSNE3DArchKit.build_pomegranate_shrub(_world_root, pp as Vector3)

	add_perimeter_walls(24.0, 16.0)


func _populate_region_entities() -> void:
	# Core Narrative NPC + Living Apadana Honor Guard
	spawn_npc(Vector3(0.0, 0.04, -5.2), "res://assets/characters/chr_court_scribe_ast_b1_010.png", "کاتب اعظم دربار", "court_scribe", ART_BIBLE.COL_QUEST_OBJECTIVE)
	spawn_npc(Vector3(-4.0, 0.04, 4.6), "res://assets/characters/chr_frontier_guard_ast_b1_012.png", "نگهبان تالار آپادانا", "honor_guard_west", ART_BIBLE.COL_FRIENDLY_NPC)
	spawn_npc(Vector3(4.0, 0.04, 4.6), "res://assets/characters/chr_frontier_guard_ast_b1_012.png", "نگهبان دروازه شرقی دربار", "honor_guard_east", ART_BIBLE.COL_FRIENDLY_NPC)

	player.interactables.append({"key": "forged_document", "label": "بررسی سند جعلی دربار", "pos": Vector3(-6.8, 0.05, -4.5), "radius": 3.4})
	player.interactables.append({"key": "caravan_manifest", "label": "بررسی دفتر کاروان‌ها", "pos": Vector3(6.8, 0.05, -4.5), "radius": 3.4})

	spawn_portal_arch(Vector3(-20.5, 0.04, 2.0), "portal_road", "بازگشت به راه شاهی (غرب)", ART_BIBLE.COL_LANDMARK)
	spawn_portal_arch(Vector3(20.5, 0.04, 2.0), "portal_red_pass", "عزیمت به گذرگاه سرخ (شرق)", ART_BIBLE.COL_DAMAGE_DANGER)


func _on_region_ready() -> void:
	SSNEDiagnostics.log_info("Book1Ch4_ArtBible", "Persis Royal Court Stage F visual benchmark live")


func _handle_region_interact(key: String) -> void:
	if key == "court_scribe":
		var dlg: Dictionary = SSNEQuestSystem.on_talk_court_scribe()
		show_quest_dlg(dlg, "کاتب اعظم دربار", "دستور عقب‌نشینی از گذرگاه سرخ با مُهری جعلی صادر شده است! اسناد روی میزها را بررسی کن و به فرمانده مرز هشدار بده.")
	elif key == "honor_guard_west":
		hud.show_dialogue("نگهبان تالار آپادانا", "از شب گذشته پیک‌های غربی بی‌پایان به تالار می‌آیند. کاتب اعظم از بوی خیانت در بایگانی سخن می‌گوید.", "")
	elif key == "honor_guard_east":
		hud.show_dialogue("نگهبان دروازه شرقی دربار", "راه گذرگاه سرخ پس از دروازه شرقی آغاز می‌شود. مراقب تنگه کوهستانی و مشعل‌های خاموش باش.", "")
	elif key == "forged_document":
		var dlg: Dictionary = SSNEQuestSystem.on_inspect_forged_document()
		SSNE3DCombatVFX.spawn_seal_effect(_world_root, Vector3(-6.8, 0.12, -4.5), "memory", 2.8)
		show_quest_dlg(dlg, "سند جعلی دربار", "مُهر سلطنتی ناقص حک شده؛ هفت خط آن وارونه است. کسی از درون دربار راه را برای مهاجمان باز کرده است.")
	elif key == "caravan_manifest":
		var dlg: Dictionary = SSNEQuestSystem.on_inspect_caravan_manifest()
		show_quest_dlg(dlg, "دفتر کاروان‌ها", "تمام محموله‌های تدارکاتی گذرگاه سرخ سه شب پیش به مقصد نامعلومی منحرف شده‌اند.")
	elif key == "portal_road":
		SSNESceneFlow.goto_scene(ROYAL_ROAD_SCENE)
	elif key == "portal_red_pass":
		SSNESceneFlow.goto_scene(RED_PASS_SCENE)
