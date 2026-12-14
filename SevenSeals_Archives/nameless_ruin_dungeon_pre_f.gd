extends SSNE3DRegionBase
## Book I — Region 3: Nameless Ruin Dungeon (ویرانه بی‌نام — سیاه‌چاله باستانی)
## Obsidian-violet crypt atmosphere, broken basalt colonnade, Ruin Altar & Faceless Guardian Boss.

const ROYAL_ROAD_SCENE: String = "res://scenes/world/royal_road_waystation.tscn"


func _get_region_config() -> Dictionary:
	return {
		"scene_path": "res://scenes/world/nameless_ruin_dungeon.tscn",
		"title_fa": "ویرانه بی‌نام — تالار فراموشی",
		"lore_fa": "فصل ۳: سیاه‌چاله بازالتی پیش از هخامنشیان؛ نگهبان بی‌چهره از محراب دومین نشانه پاسداری می‌کند.",
		"music": "nameless_ruin",
		"ambient": "memory_silence",
		"spawn_pos": Vector3(0.0, 0.05, 13.0),
		"bg_color": Color(0.015, 0.013, 0.028, 1.0),
		"ambient_color": Color(0.14, 0.13, 0.28, 1.0),
		"ambient_energy": 0.44,
		"fog_color": Color(0.048, 0.038, 0.095, 1.0),
		"fog_density": 0.022,
		"glow_intensity": 0.62,
		"sun_color": Color(0.54, 0.52, 0.78),
		"sun_energy": 0.62,
	}


func _on_region_ready() -> void:
	if SSNEQuestSystem != null and SSNEQuestSystem.has_method("on_enter_nameless_ruin"):
		SSNEQuestSystem.on_enter_nameless_ruin()


func _build_region_geometry() -> void:
	# Dark Basalt Crypt Floor & Raised Ritual Inner Sanctum
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, -0.5, 0.0), Vector3(62.0, 1.0, 62.0), "dark_basalt", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 0.02, -2.0), Vector3(24.0, 0.04, 24.0), "limestone_plaza", false)

	# Heavy Basalt Crypt Perimeter Walls
	SSNE3DArchKit.add_box(_world_root, Vector3(-16.5, 2.8, 0.0), Vector3(2.4, 5.6, 34.0), "dark_basalt", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(16.5, 2.8, 0.0), Vector3(2.4, 5.6, 34.0), "dark_basalt", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 2.8, -16.5), Vector3(34.0, 5.6, 2.4), "dark_basalt", true)

	# Ancient Ruin Altar Centerpiece (North Sanctum)
	SSNE3DArchKit.build_black_stone_sanctuary(_world_root, _world_root, Vector3(0.0, 0.04, -10.5), _fire_lights, _embers)

	# Shattered & Intact Crypt Columns flanking the nave
	for cz in [-8.0, -1.5, 5.0]:
		SSNE3DArchKit.build_achaemenid_column(_world_root, Vector3(-7.8, 0.04, cz), 3.6 if cz != -1.5 else 2.2)
		SSNE3DArchKit.build_achaemenid_column(_world_root, Vector3(7.8, 0.04, cz), 3.6 if cz != 5.0 else 2.0)

	# Crypt Fire Braziers casting harsh Diablo shadows
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(-5.2, 0.04, 7.5), _fire_lights, _embers, 2.6, 13.5)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(5.2, 0.04, 7.5), _fire_lights, _embers, 2.6, 13.5)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(-9.5, 0.04, -5.5), _fire_lights, _embers, 2.4, 12.0)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(9.5, 0.04, -5.5), _fire_lights, _embers, 2.4, 12.0)

	for bp in [Vector3(-12.5, 0.0, 10.5), Vector3(12.5, 0.0, 10.5), Vector3(-12.0, 0.0, -12.0), Vector3(12.0, 0.0, -12.0)]:
		SSNE3DArchKit.build_zagros_boulder(_world_root, bp as Vector3, 1.3)

	add_perimeter_walls(16.0, 16.5)


func _populate_region_entities() -> void:
	player.interactables.append({"key": "ruin_altar", "label": "بررسی محراب ویرانه بی‌نام", "pos": Vector3(0.0, 0.05, -10.5), "radius": 4.2})

	spawn_enemy(Vector3(-6.2, 0.05, 1.8), "نگهبان ویرانه", "res://assets/enemies/eny_ruin_alpha_ast_b1_044.png", 86, 14, 4.3, 42, 20)
	spawn_enemy(Vector3(6.2, 0.05, 1.8), "سایه کهن", "res://assets/enemies/eny_ruin_beta_ast_b1_045.png", 82, 15, 4.7, 44, 22)
	# Dungeon Boss: Faceless Guardian (36KB high-craft boss sprite!)
	spawn_enemy(Vector3(0.0, 0.05, -5.2), "باس: نگهبان بی‌چهره", "res://assets/enemies/eny_faceless_guardian_ast_b1_046.png", 220, 22, 4.0, 140, 85, 0.0255)

	spawn_portal_arch(Vector3(0.0, 0.04, 15.0), "portal_road", "خروج به راه شاهی (جنوب)", Color(0.95, 0.72, 0.28))


func _handle_region_interact(key: String) -> void:
	if key == "ruin_altar":
		var dlg: Dictionary = SSNEQuestSystem.on_inspect_ruin_altar()
		SSNE3DCombatVFX.spawn_seal_shockwave(_world_root, Vector3(0.0, 0.12, -10.5), 5.6)
		_add_camera_shake(0.42)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("seal_stamp", -1.5)
		show_quest_dlg(dlg, "محراب ویرانه بی‌نام", "خطوط فراموش‌شده بر بازالت می‌سوزند؛ نام واقعی هفت مُهر از یاد رفته اما پژواک آن در جانت طنین می‌اندازد.")
	elif key == "portal_road":
		SSNESceneFlow.goto_scene(ROYAL_ROAD_SCENE)
