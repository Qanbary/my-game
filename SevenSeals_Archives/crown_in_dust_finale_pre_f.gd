extends SSNE3DRegionBase
## Book I — Region 7 (FINALE): Crown in Dust (تاج در غبار — تخت‌جمشید در آتش)
## Apocalyptic ember-choked Persepolis finale, Burned Archive, Evacuation Gate, First Seal Shrine & Elite Boss.

const WEST_WATCH_SCENE: String = "res://scenes/world/west_frontier_watchpost.tscn"


func _get_region_config() -> Dictionary:
	return {
		"scene_path": "res://scenes/world/crown_in_dust_finale.tscn",
		"title_fa": "تاج در غبار — فینال کتاب اول",
		"lore_fa": "فصل پایانی: تخت‌جمشید در آتش و خاکستر؛ بایگانی را نجات ده، مردم را تخلیه کن و محراب نخستین مُهر را بیدار ساز.",
		"music": "finale",
		"ambient": "finale",
		"spawn_pos": Vector3(-16.0, 0.05, 3.0),
		"bg_color": Color(0.058, 0.016, 0.014, 1.0),
		"ambient_color": Color(0.32, 0.14, 0.10, 1.0),
		"ambient_energy": 0.56,
		"fog_color": Color(0.17, 0.052, 0.036, 1.0),
		"fog_density": 0.017,
		"glow_intensity": 0.66,
		"sun_color": Color(1.0, 0.48, 0.24),
		"sun_energy": 0.92,
	}


func _build_region_geometry() -> void:
	# Scorched Persepolis Grand Courtyard
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, -0.5, 0.0), Vector3(88.0, 1.0, 64.0), "dark_basalt", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 0.02, 0.0), Vector3(44.0, 0.04, 28.0), "limestone_plaza", false)

	# Monumental First Seal Crown Shrine (Center-North Hero Centerpiece)
	SSNE3DArchKit.build_black_stone_sanctuary(_world_root, _world_root, Vector3(2.0, 0.04, -10.0), _fire_lights, _embers)

	# Burned Royal Archive Hall (West-North)
	SSNE3DArchKit.build_scribe_archive(_world_root, Vector3(-12.5, 0.0, -9.5))
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(-12.5, 0.04, -4.5), _fire_lights, _embers, 3.0, 15.0)

	# Civilian Evacuation Gatehouse (East)
	SSNE3DArchKit.build_east_gatehouse(_world_root, _world_root, Vector3(17.5, 0.0, 2.0), _fire_lights, _embers)

	# Shattered & Burning Apadana Columns
	for cp in [Vector3(-6.0, 0.04, -2.0), Vector3(10.0, 0.04, -2.0), Vector3(-6.0, 0.04, 8.5), Vector3(10.0, 0.04, 8.5)]:
		SSNE3DArchKit.build_achaemenid_column(_world_root, cp as Vector3, 4.2)

	# Intense Apocalyptic Fire Braziers across the Burning Courtyard
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(-3.0, 0.04, 5.5), _fire_lights, _embers, 2.9, 14.5)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(7.5, 0.04, 5.5), _fire_lights, _embers, 2.9, 14.5)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(12.5, 0.04, -7.5), _fire_lights, _embers, 2.8, 14.0)

	add_perimeter_walls(24.0, 16.5)


func _populate_region_entities() -> void:
	spawn_npc(Vector3(-8.5, 0.04, 2.5), "res://assets/characters/chr_white_clad_ast_b1_005.png", "سفیدپوش (نگهبان حافظه)", "white_clad")
	player.interactables.append({"key": "finale_archive", "label": "نجات اسناد بایگانی در آتش", "pos": Vector3(-12.5, 0.05, -5.5), "radius": 4.0})
	player.interactables.append({"key": "evacuate_civilians", "label": "گشودن راه تخلیه مردم", "pos": Vector3(15.5, 0.05, 2.0), "radius": 4.2})
	player.interactables.append({"key": "first_seal_shrine", "label": "بیدار کردن محراب نخستین مُهر", "pos": Vector3(2.0, 0.05, -10.0), "radius": 4.4})

	spawn_enemy(Vector3(-1.5, 0.05, -1.5), "پیشتاز غرب", "res://assets/enemies/eny_western_vanguard_ast_b1_098.png", 115, 17, 4.5, 60, 30)
	spawn_enemy(Vector3(9.5, 0.05, 1.5), "پیشتاز غرب", "res://assets/enemies/eny_western_vanguard_ast_b1_098.png", 115, 17, 4.5, 60, 30)
	# Book I Finale Boss
	spawn_enemy(Vector3(2.0, 0.05, -5.5), "باس: فرمانده پیشتازان غرب", "res://assets/enemies/eny_faceless_guardian_ast_b1_046.png", 250, 24, 4.2, 200, 120, 0.026)

	spawn_portal_arch(Vector3(-21.0, 0.04, 3.0), "portal_west_watch", "بازگشت به دیده‌بانی غرب (غرب)", Color(0.55, 0.80, 0.96))


func _handle_region_interact(key: String) -> void:
	if key == "white_clad":
		var dlg: Dictionary = SSNEQuestSystem.on_talk_white_clad()
		show_quest_dlg(dlg, "سفیدپوش", "بایگانی می‌سوزد اما حافظه خاکستر نمی‌شود. اسناد را نجات ده، دروازه تخلیه را باز کن و نخستین مُهر را بیدار ساز!")
	elif key == "finale_archive":
		var dlg: Dictionary = SSNEQuestSystem.on_save_finale_archive()
		show_quest_dlg(dlg, "بایگانی شاهی", "لوح‌های گلی و طومارهای کهن از میان شعله‌ها بیرون کشیده شدند!")
	elif key == "evacuate_civilians":
		var dlg: Dictionary = SSNEQuestSystem.on_evacuate_civilians()
		show_quest_dlg(dlg, "تخلیه غیرنظامیان", "راه خروج امن از دروازه شرقی باز شد و مردم پارس از محاصره گریختند.")
	elif key == "first_seal_shrine":
		var dlg: Dictionary = SSNEQuestSystem.on_activate_first_seal_shrine()
		SSNE3DCombatVFX.spawn_seal_shockwave(_world_root, Vector3(2.0, 0.15, -10.0), 7.2)
		_add_camera_shake(0.55)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("seal_stamp", -0.5)
		show_quest_dlg(dlg, "محراب نخستین مُهر", "نور طلایی-لاجوردی نخستین مُهر آسمان خاکستری پارس را شکافت! کتاب اول به پایان رسید و راه به سوی مُهر دوم گشوده شد.")
	elif key == "portal_west_watch":
		SSNESceneFlow.goto_scene(WEST_WATCH_SCENE)
