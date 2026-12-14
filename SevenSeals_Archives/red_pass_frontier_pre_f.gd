extends SSNE3DRegionBase
## Book I — Region 5: Red Pass Frontier (گذرگاه سرخ — دژ و مشعل‌های مرزی)
## Volcanic crimson canyon dusk, twin fire beacons to ignite, frontier barricades & hostile raiders.

const ROYAL_COURT_SCENE: String = "res://scenes/world/persis_royal_court.tscn"
const WEST_WATCH_SCENE: String = "res://scenes/world/west_frontier_watchpost.tscn"


func _get_region_config() -> Dictionary:
	return {
		"scene_path": "res://scenes/world/red_pass_frontier.tscn",
		"title_fa": "گذرگاه سرخ — دژ کوهستانی",
		"lore_fa": "فصل ۵: تنگه خون‌رنگ زاگرس؛ دو مشعل هشدار مرزی خاموش شده‌اند و مهاجمان به تدارکات دژ یورش آورده‌اند.",
		"music": "royal_road",
		"ambient": "red_pass",
		"spawn_pos": Vector3(-18.0, 0.05, 1.0),
		"bg_color": Color(0.062, 0.022, 0.018, 1.0),
		"ambient_color": Color(0.28, 0.14, 0.12, 1.0),
		"ambient_energy": 0.54,
		"fog_color": Color(0.16, 0.058, 0.044, 1.0),
		"fog_density": 0.016,
		"glow_intensity": 0.54,
		"sun_color": Color(0.96, 0.52, 0.34),
		"sun_energy": 0.94,
	}


func _build_region_geometry() -> void:
	# Mountain Pass Terrain & Narrow Fortified Stone Gorge
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, -0.5, 0.0), Vector3(92.0, 1.0, 56.0), "zagros_earth", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 0.02, 1.0), Vector3(52.0, 0.04, 6.8), "limestone_plaza", false)

	# Fortified Twin-Tower Frontier Gatehouse in the middle of the pass
	SSNE3DArchKit.build_east_gatehouse(_world_root, _world_root, Vector3(0.0, 0.0, 1.0), _fire_lights, _embers)

	# West & East Beacon Towers (Ignitable Landmarks!)
	SSNE3DArchKit.add_box(_world_root, Vector3(-9.5, 1.6, -7.2), Vector3(3.2, 3.2, 3.2), "carved_limestone", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(11.5, 1.6, -7.2), Vector3(3.2, 3.2, 3.2), "carved_limestone", true)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(-9.5, 3.2, -7.2), _fire_lights, _embers, 2.2, 12.0)
	SSNE3DArchKit.build_fire_brazier(_world_root, _world_root, Vector3(11.5, 3.2, -7.2), _fire_lights, _embers, 2.2, 12.0)

	# Frontier Supply Depot (South-East)
	SSNE3DArchKit.build_bazaar_stall(_world_root, Vector3(9.5, 0.04, 7.6), false)

	# Canyon Boulder Ridges framing North & South Cliffs
	for bx in [-18.0, -11.0, -4.0, 4.0, 12.0, 19.0]:
		SSNE3DArchKit.build_zagros_boulder(_world_root, Vector3(bx, 0.0, -11.8), 1.6)
		SSNE3DArchKit.build_zagros_boulder(_world_root, Vector3(bx, 0.0, 12.5), 1.5)

	add_perimeter_walls(26.0, 15.0)


func _populate_region_entities() -> void:
	spawn_npc(Vector3(-12.5, 0.04, 3.5), "res://assets/characters/chr_frontier_guard_ast_b1_012.png", "فرمانده دژ گذرگاه سرخ", "frontier_commander")
	player.interactables.append({"key": "beacon_west", "label": "افروختن مشعل غرب", "pos": Vector3(-9.5, 0.05, -5.2), "radius": 3.8})
	player.interactables.append({"key": "beacon_east", "label": "افروختن مشعل شرق", "pos": Vector3(11.5, 0.05, -5.2), "radius": 3.8})
	player.interactables.append({"key": "frontier_supplies", "label": "ایمن‌سازی تدارکات مرزی", "pos": Vector3(9.5, 0.05, 7.6), "radius": 3.8})

	spawn_enemy(Vector3(6.5, 0.05, -1.5), "مهاجم گذرگاه سرخ", "res://assets/enemies/eny_frontier_hostile_ast_b1_047.png", 92, 14, 4.4, 46, 22)
	spawn_enemy(Vector3(14.0, 0.05, 3.2), "مهاجم گذرگاه سرخ", "res://assets/enemies/eny_frontier_hostile_ast_b1_047.png", 96, 15, 4.5, 48, 24)
	spawn_enemy(Vector3(16.5, 0.05, -3.8), "گرگ زاگرس", "res://assets/enemies/eny_zagros_wolf_m9.png", 64, 12, 5.4, 34, 14)

	spawn_portal_arch(Vector3(-22.5, 0.04, 1.0), "portal_court", "بازگشت به دربار شاهی (غرب)", Color(0.32, 0.68, 0.98))
	spawn_portal_arch(Vector3(22.5, 0.04, 1.0), "portal_west_watch", "حرکت به دیده‌بانی غرب (شرق)", Color(0.55, 0.80, 0.96))


func _handle_region_interact(key: String) -> void:
	if key == "frontier_commander":
		var dlg: Dictionary = SSNEQuestSystem.on_talk_frontier_commander()
		show_quest_dlg(dlg, "فرمانده گذرگاه سرخ", "اگر دو مشعل غرب و شرق را روشن کنی و تدارکات را پس بگیری، خط دفاعی ما دوام می‌آورد!")
	elif key == "beacon_west":
		var dlg: Dictionary = SSNEQuestSystem.on_ignite_beacon("beacon_west")
		SSNE3DCombatVFX.spawn_seal_shockwave(_world_root, Vector3(-9.5, 3.3, -7.2), 4.6)
		_add_camera_shake(0.35)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("seal_stamp", -2.0)
		show_quest_dlg(dlg, "مشعل غرب", "شعله‌های هشدار بر فراز برج غربی زبانه کشید!")
	elif key == "beacon_east":
		var dlg: Dictionary = SSNEQuestSystem.on_ignite_beacon("beacon_east")
		SSNE3DCombatVFX.spawn_seal_shockwave(_world_root, Vector3(11.5, 3.3, -7.2), 4.6)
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
