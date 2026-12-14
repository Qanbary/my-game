extends SSNE3DRegionBase
## Book I — Region 4: Persis Royal Court (دربار شاهی پارس — تالار آپادانا)
## Majestic twilight indigo & royal gold atmosphere, 8 Apadana fluted columns, Scribe Archive & intrigue clues.

const ROYAL_ROAD_SCENE: String = "res://scenes/world/royal_road_waystation.tscn"
const RED_PASS_SCENE: String = "res://scenes/world/red_pass_frontier.tscn"


func _get_region_config() -> Dictionary:
	return {
		"scene_path": "res://scenes/world/persis_royal_court.tscn",
		"title_fa": "دربار شاهی پارس — تالار آپادانا",
		"lore_fa": "فصل ۴: در شکوه ستون‌های آپادانا و کتیبه‌های لاجوردی، سند جعلی دربار پرده از خیانتی در مرز غربی برمی‌دارد.",
		"music": "royal_court",
		"ambient": "settlement",
		"spawn_pos": Vector3(-16.0, 0.05, 2.0),
		"bg_color": Color(0.022, 0.026, 0.052, 1.0),
		"ambient_color": Color(0.18, 0.22, 0.36, 1.0),
		"ambient_energy": 0.60,
		"fog_color": Color(0.068, 0.075, 0.135, 1.0),
		"fog_density": 0.011,
		"sun_color": Color(0.86, 0.78, 0.64),
		"sun_energy": 0.96,
	}


func _build_region_geometry() -> void:
	# Grand Persepolis Limestone Terrace
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, -0.5, 0.0), Vector3(84.0, 1.0, 64.0), "carved_limestone", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 0.02, 0.0), Vector3(44.0, 0.04, 24.0), "limestone_plaza", false)

	# Grand Apadana 8-Column Royal Hall Framing
	for cx in [-11.0, -4.0, 4.0, 11.0]:
		SSNE3DArchKit.build_achaemenid_column(_world_root, Vector3(cx, 0.04, -7.2), 4.6)
		SSNE3DArchKit.build_achaemenid_column(_world_root, Vector3(cx, 0.04, 7.6), 4.6)

	# Monumental Royal Scribe Archive Hall (North Center)
	SSNE3DArchKit.build_scribe_archive(_world_root, Vector3(0.0, 0.0, -11.5))

	# Ceremonial Lapis & Crimson Pavilions + Clue Lecterns
	SSNE3DArchKit.build_bazaar_stall(_world_root, Vector3(-12.5, 0.04, -1.8), true)
	SSNE3DArchKit.build_bazaar_stall(_world_root, Vector3(12.5, 0.04, -1.8), false)

	# Forged Document Lectern (North-West) & Caravan Manifest Table (North-East)
	SSNE3DArchKit.add_box(_world_root, Vector3(-6.8, 0.55, -4.5), Vector3(1.6, 1.1, 1.0), "cedar_timber", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(-6.8, 1.15, -4.5), Vector3(0.7, 0.12, 0.5), "lapis_frieze", false)
	SSNE3DArchKit.add_box(_world_root, Vector3(6.8, 0.55, -4.5), Vector3(1.6, 1.1, 1.0), "cedar_timber", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(6.8, 1.15, -4.5), Vector3(0.7, 0.12, 0.5), "crimson_cloth", false)

	# Royal Court Braziers & Cypresses
	for bx in [-8.0, 0.0, 8.0]:
		SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(bx, 0.04, -2.5), _fire_lights, _embers, 2.5, 13.5)
	for tp in [Vector3(-16.5, 0.0, -10.5), Vector3(16.5, 0.0, -10.5), Vector3(-16.5, 0.0, 11.0), Vector3(16.5, 0.0, 11.0)]:
		SSNE3DArchKit.build_cypress(_world_root, tp as Vector3, 1.15)

	add_perimeter_walls(24.0, 16.0)


func _populate_region_entities() -> void:
	spawn_npc(Vector3(0.0, 0.04, -5.2), "res://assets/characters/chr_court_scribe_ast_b1_010.png", "کاتب اعظم دربار", "court_scribe")
	player.interactables.append({"key": "forged_document", "label": "بررسی سند جعلی دربار", "pos": Vector3(-6.8, 0.05, -4.5), "radius": 3.4})
	player.interactables.append({"key": "caravan_manifest", "label": "بررسی دفتر کاروان‌ها", "pos": Vector3(6.8, 0.05, -4.5), "radius": 3.4})

	spawn_portal_arch(Vector3(-20.5, 0.04, 2.0), "portal_road", "بازگشت به راه شاهی (غرب)", Color(0.95, 0.72, 0.28))
	spawn_portal_arch(Vector3(20.5, 0.04, 2.0), "portal_red_pass", "عزیمت به گذرگاه سرخ (شرق)", Color(0.96, 0.34, 0.22))


func _handle_region_interact(key: String) -> void:
	if key == "court_scribe":
		var dlg: Dictionary = SSNEQuestSystem.on_talk_court_scribe()
		show_quest_dlg(dlg, "کاتب اعظم دربار", "دستور عقب‌نشینی از گذرگاه سرخ با مُهری جعلی صادر شده است! اسناد روی میزها را بررسی کن و به فرمانده مرز هشدار بده.")
	elif key == "forged_document":
		var dlg: Dictionary = SSNEQuestSystem.on_inspect_forged_document()
		show_quest_dlg(dlg, "سند جعلی دربار", "مُهر سلطنتی ناقص حک شده؛ هفت خط آن وارونه است. کسی از درون دربار راه را برای مهاجمان باز کرده است.")
	elif key == "caravan_manifest":
		var dlg: Dictionary = SSNEQuestSystem.on_inspect_caravan_manifest()
		show_quest_dlg(dlg, "دفتر کاروان‌ها", "تمام محموله‌های تدارکاتی گذرگاه سرخ سه شب پیش به مقصد نامعلومی منحرف شده‌اند.")
	elif key == "portal_road":
		SSNESceneFlow.goto_scene(ROYAL_ROAD_SCENE)
	elif key == "portal_red_pass":
		SSNESceneFlow.goto_scene(RED_PASS_SCENE)
