extends "res://scripts/world/ssne_3d_region_base.gd"
## Book I — Chapter 1: "The Stone Without a Name" (LOC-SET-START, Persis ~500 BCE)
## STAGE C — PERSIS MASTER VISUAL QUALITY BENCHMARK
## Reconstructed under SSNEArtBible (True Orthographic 3/4 Isometric, Multi-Material Ground Layering,
## Functional Achaemenid Districts, Environmental Storytelling, Restrained Semantic Beacons).
## Preserves 100% of existing quests, dialogues, enemies, portal, save/load, and Diablo IV HUD.

const ROYAL_ROAD_SCENE: String = "res://scenes/world/royal_road_waystation.tscn"
const SELF_SCENE: String = "res://scenes/world/persis_starting_settlement.tscn"
const CHENAR_VILLAGE_SCENE: String = "res://scenes/world/chenar_village.tscn"


func _get_region_config() -> Dictionary:
	return {
		"region_key": "persis",
		"scene_path": SELF_SCENE,
		"title_fa": "آبادی پارس — ۵۰۰ پ.م",
		"lore_fa": "فصل ۱: سنگ بی‌نام — هفت خط کهن در دل سنگ سیاه میدان پارس بیدار شده و راهزنان جاده شاهی به دروازه شرقی نزدیک شده‌اند.",
		"music": "persis",
		"ambient": "settlement",
		"spawn_pos": Vector3(0.0, 0.05, 3.2),
		"cam_bounds_x": Vector2(-19.5, 26.0),
		"cam_bounds_z": Vector2(-15.5, 15.5),
	}


func _build_region_geometry() -> void:
	# 1. Base Zagros Foothill Earth Plane (y_top = 0.0)
	var ground := SSNE3DArchKit.add_box(_world_root, Vector3(2.0, -0.5, 0.0), Vector3(120.0, 1.0, 96.0), "zagros_earth", true)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2. Multi-Material Layered Ground & Transitions (Zero Repetitive Grid!)
	# Central Dressed Limestone Plaza with Carved Stone Kerbs (y_top = 0.028)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, 0.0), Vector2(18.0, 16.0), "limestone_plaza", ART_BIBLE.GROUND_LAYER_PLAZA_Y, true, "carved_limestone")
	# Inner Ceremonial Mosaic Runner leading north from Plaza center to the Black Stone Sanctuary (y_top = 0.036)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, -1.8), Vector2(4.4, 7.6), "royal_mosaic", ART_BIBLE.GROUND_LAYER_MOSAIC_Y, false)
	# West Craft & Smithy Quarter Cobblestone Courtyard (butts cleanly to Plaza West Edge at x = -9.2)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(-13.8, 0.0, -2.0), Vector2(8.8, 11.4), "limestone_courtyard", ART_BIBLE.GROUND_LAYER_COURT_Y, true, "carved_limestone")
	# East Scribe Archive Forecourt (butts cleanly to Plaza East Edge at x = +9.2)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(13.0, 0.0, -4.6), Vector2(7.6, 8.6), "limestone_courtyard", ART_BIBLE.GROUND_LAYER_COURT_Y, false)
	# South Residential Alleyways (Worn Footpath & Gravel, zero overlap with Plaza South Kerb)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(-2.5, 0.0, 10.2), Vector2(19.0, 3.6), "gravel_path", ART_BIBLE.GROUND_LAYER_ROAD_Y, false)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(0.0, 0.0, 9.6), Vector2(4.2, 2.8), "limestone_worn_path", ART_BIBLE.GROUND_LAYER_COURT_Y, false)
	# East Imperial Royal Road Lane (butts cleanly at x = +9.2, transitions into Dusty Ochre Road beyond Gate)
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(14.5, 0.0, 2.5), Vector2(10.6, 4.8), "limestone_worn_path", ART_BIBLE.GROUND_LAYER_COURT_Y, true, "carved_limestone")
	SSNE3DArchKit.build_ground_patch(_world_root, Vector3(25.8, 0.0, 2.5), Vector2(12.0, 5.2), "dusty_road", ART_BIBLE.GROUND_LAYER_ROAD_Y, false)
	# Scattered Ground Wear Stones & Road Edge Grit
	SSNE3DArchKit.add_ground_wear_stones(_world_root, Vector3(23.5, 0.0, 2.5), 14, Vector2(5.5, 3.6), "gravel_path", 101)
	SSNE3DArchKit.add_ground_wear_stones(_world_root, Vector3(-6.0, 0.0, 9.8), 10, Vector2(7.0, 2.2), "carved_limestone", 203)

	# 3. Sunken Qanat Water Canal + Dressed Stone Banks + Twin Arched Bridges + Colliders
	SSNE3DArchKit.add_box(_world_root, Vector3(-2.0, 0.03, -10.8), Vector3(46.0, 0.06, 2.8), "qanat_water", false)
	SSNE3DArchKit.add_box(_world_root, Vector3(-2.0, 0.22, -9.2), Vector3(46.0, 0.44, 0.58), "carved_limestone", false)
	SSNE3DArchKit.add_box(_world_root, Vector3(-2.0, 0.22, -12.4), Vector3(46.0, 0.44, 0.58), "carved_limestone", false)
	SSNE3DArchKit.add_box(_world_root, Vector3(-16.2, 0.8, -10.8), Vector3(17.4, 1.6, 3.2), "dark_basalt", true).visible = false
	SSNE3DArchKit.add_box(_world_root, Vector3(-2.9, 0.8, -10.8), Vector3(2.4, 1.6, 3.2), "dark_basalt", true).visible = false
	SSNE3DArchKit.add_box(_world_root, Vector3(11.4, 0.8, -10.8), Vector3(19.4, 1.6, 3.2), "dark_basalt", true).visible = false
	for bx in [-5.8, 0.0]:
		SSNE3DArchKit.add_box(_world_root, Vector3(bx, 0.05, -10.8), Vector3(3.4, 0.10, 4.0), "carved_limestone", false)
		SSNE3DArchKit.add_box(_world_root, Vector3(bx - 1.55, 0.42, -10.8), Vector3(0.32, 0.64, 4.0), "carved_limestone", true)
		SSNE3DArchKit.add_box(_world_root, Vector3(bx + 1.55, 0.42, -10.8), Vector3(0.32, 0.64, 4.0), "carved_limestone", true)

	# 4. North Qanat Persian Garden Terraces (Turquoise Rills + Irrigated Soil)
	SSNE3DArchKit.build_garden_terrace(_world_root, Vector3(-11.2, 0.0, -14.6), Vector2(6.2, 3.2))
	SSNE3DArchKit.build_garden_terrace(_world_root, Vector3(8.6, 0.0, -14.6), Vector2(6.6, 3.2))
	SSNE3DArchKit.build_contextual_beacon(_world_root, Vector3(-5.8, 0.05, -10.8), ART_BIBLE.COL_PUZZLE_STATE, 0.95)

	# 5. Hero Centerpiece: Black Stone Sanctuary (7 Glowing Lines + Twin Braziers)
	SSNE3DArchKit.build_black_stone_sanctuary(_world_root, _world_root, Vector3(0.0, 0.04, -5.5), _fire_lights, _embers)

	# 6. Four Monumental Fluted Achaemenid Plaza Columns
	for cp in [Vector3(-7.0, 0.04, -5.0), Vector3(7.0, 0.04, -5.0), Vector3(-7.0, 0.04, 5.6), Vector3(7.0, 0.04, 5.6)]:
		SSNE3DArchKit.build_achaemenid_column(_world_root, cp as Vector3, 3.8)

	# 7. Residential Courtyard District (Mix of fresh & weathered mudbrick for historical authenticity)
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(-14.6, 0.0, 2.2), 0.0, false)
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(-13.8, 0.0, 12.0), 90.0, true)
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(-3.5, 0.0, 13.0), 0.0, false)
	SSNE3DArchKit.build_courtyard_house(_world_root, Vector3(9.6, 0.0, 12.4), 180.0, true)
	SSNE3DArchKit.add_box(_world_root, Vector3(-10.2, 0.72, 7.8), Vector3(4.6, 1.44, 0.45), "mudbrick_wall", true)
	SSNE3DArchKit.add_box(_world_root, Vector3(2.8, 0.72, 12.6), Vector3(5.2, 1.44, 0.45), "weathered_mudbrick", true)

	# 8. West Craft Quarter: Persis Bronze Smithy & Domed Pottery Kiln + Trade Crates
	SSNE3DArchKit.build_kiln_smithy(_world_root, _world_root, Vector3(-11.5, 0.0, -5.6), _fire_lights, _embers)
	SSNE3DArchKit.build_crate_amphora_cluster(_world_root, Vector3(-9.2, 0.04, -1.8), 18.0)

	# 9. East Royal Scribe Archive Hall + Tablet Racks
	SSNE3DArchKit.build_scribe_archive(_world_root, Vector3(12.2, 0.0, -5.4))

	# 10. Central Bazaar Pavilions + Trade Crates & Carpets
	SSNE3DArchKit.build_bazaar_stall(_world_root, Vector3(-5.8, 0.04, 1.4), false)
	SSNE3DArchKit.build_bazaar_stall(_world_root, Vector3(6.2, 0.04, 1.8), true)
	SSNE3DArchKit.build_crate_amphora_cluster(_world_root, Vector3(8.8, 0.04, 4.4), -24.0)

	# 11. Fortified Twin-Tower East Gatehouse + Royal Road Milestone + Ambushed Caravan Storytelling
	SSNE3DArchKit.build_east_gatehouse(_world_root, _world_root, Vector3(16.6, 0.0, 2.5), _fire_lights, _embers)
	SSNE3DArchKit.build_milestone_stele(_world_root, Vector3(19.6, 0.0, -0.8), 12.0)
	SSNE3DArchKit.build_caravan_cart(_world_root, Vector3(22.4, 0.0, 5.4), -22.0, true)
	SSNE3DArchKit.build_broken_column(_world_root, Vector3(21.0, 0.0, -5.2), 34.0)

	# 12. Wells, Cypresses, Pomegranate Shrubs & Zagros Foothill Boulders
	SSNE3DArchKit.build_stone_well(_world_root, Vector3(-5.8, 0.0, -14.2))
	SSNE3DArchKit.build_stone_well(_world_root, Vector3(4.2, 0.0, -14.2))

	for tp in [
		Vector3(-16.8, 0.0, -7.2), Vector3(-8.6, 0.0, -14.8),
		Vector3(6.8, 0.0, -14.8), Vector3(15.6, 0.0, -8.8),
		Vector3(14.8, 0.0, 9.6), Vector3(-9.4, 0.0, 10.6),
	]:
		SSNE3DArchKit.build_cypress(_world_root, tp as Vector3, 1.05)

	for pp in [
		Vector3(-15.5, 0.0, -2.5), Vector3(-2.6, 0.0, -14.4),
		Vector3(9.4, 0.0, -14.2), Vector3(3.2, 0.0, 10.4),
		Vector3(19.8, 0.0, -2.6), Vector3(20.4, 0.0, 7.6),
	]:
		SSNE3DArchKit.build_pomegranate_shrub(_world_root, pp as Vector3)

	for bp in [
		Vector3(-19.5, 0.0, -12.0), Vector3(-19.0, 0.0, 7.5),
		Vector3(21.5, 0.0, -7.2), Vector3(24.2, 0.0, 9.2),
	]:
		SSNE3DArchKit.build_zagros_boulder(_world_root, bp as Vector3, 1.15)

	# 13. Perimeter Collision Walls
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 3.0, -20.5), Vector3(66.0, 6.0, 1.0), "dark_basalt", true).visible = false
	SSNE3DArchKit.add_box(_world_root, Vector3(0.0, 3.0, 20.5), Vector3(66.0, 6.0, 1.0), "dark_basalt", true).visible = false
	SSNE3DArchKit.add_box(_world_root, Vector3(-24.5, 3.0, 0.0), Vector3(1.0, 6.0, 44.0), "dark_basalt", true).visible = false
	SSNE3DArchKit.add_box(_world_root, Vector3(30.5, 3.0, 0.0), Vector3(1.0, 6.0, 44.0), "dark_basalt", true).visible = false


func _populate_region_entities() -> void:
	# Core Narrative NPCs
	spawn_npc(Vector3(-2.0, 0.04, -1.6), "res://assets/characters/chr_azarbod_ast_b1_001.png", "آذربد (سنگ‌خوان)", "azarbod", ART_BIBLE.COL_QUEST_OBJECTIVE)
	spawn_npc(Vector3(7.2, 0.04, -2.4), "res://assets/characters/chr_mehrayin_ast_b1_002.png", "مهرآیین (پیشگو)", "mehrayin", ART_BIBLE.COL_FRIENDLY_NPC)

	# Living Settlement Ambient Craftspeople & Gate Guard (Environmental Storytelling)
	spawn_npc(Vector3(-10.2, 0.04, -3.2), "res://assets/characters/chr_smith_ast_b1_019.png", "آهنگر پارس", "smith_npc", ART_BIBLE.COL_INTERACTIVE)
	spawn_npc(Vector3(-5.8, 0.04, 3.2), "res://assets/characters/chr_potter_ast_b1_018.png", "سفالگر بازار", "potter_npc", ART_BIBLE.COL_INTERACTIVE)
	spawn_npc(Vector3(14.8, 0.04, 0.2), "res://assets/characters/chr_frontier_guard_ast_b1_012.png", "نگهبان دروازه", "gate_guard", ART_BIBLE.COL_FRIENDLY_NPC)

	# Landmarks & Portal
	player.interactables.append({"key": "black_stone", "label": "بررسی سنگ سیاه (هفت خط)", "pos": Vector3(0.0, 0.05, -5.5), "radius": 4.0})
	player.interactables.append({"key": "qanat", "label": "بازرسی آب قنات", "pos": Vector3(-5.8, 0.05, -10.8), "radius": 3.5})
	spawn_portal_arch(Vector3(27.2, 0.04, 2.5), "portal_royal_road", "سفر به راه شاهی (شرق)", ART_BIBLE.COL_LANDMARK)
	spawn_portal_arch(Vector3(3.6, 0.04, 4.0), "portal_chenar_village", "ورود به روستای چنار (نقشه جدید زاگرس)", ART_BIBLE.COL_QUEST_OBJECTIVE)

	# Enemies outside the East Gate & North Foothills
	spawn_enemy(Vector3(20.6, 0.05, 0.4), "راهزن جاده شاهی", "res://assets/enemies/eny_road_bandit_ast_b1_042.png", 68, 11, 4.1, 30, 14)
	spawn_enemy(Vector3(23.8, 0.05, 4.6), "راهزن جاده شاهی", "res://assets/enemies/eny_road_bandit_ast_b1_042.png", 72, 12, 4.2, 32, 16)
	spawn_enemy(Vector3(26.0, 0.05, -1.2), "پیش‌آهنگ مهاجم", "res://assets/enemies/eny_frontier_hostile_ast_b1_047.png", 95, 15, 4.5, 48, 24)
	spawn_enemy(Vector3(1.8, 0.05, -16.0), "گرگ زاگرس", "res://assets/enemies/eny_zagros_wolf_m9.png", 54, 10, 5.2, 26, 10, ART_BIBLE.BEAST_PIXEL_SIZE)


func _on_region_ready() -> void:
	SSNEDiagnostics.log_info("Book1Ch1_ArtBible", "Persis Master Visual Benchmark (Orthographic 3/4 + Multi-Material Ground) live")


func _handle_region_interact(key: String) -> void:
	if key == "portal_chenar_village":
		SSNESceneFlow.change_scene(CHENAR_VILLAGE_SCENE)
		return
	if key == "azarbod":
		SSNEQuestSystem.on_talk_azarbod()
		hud.show_dialogue("آذربد (سنگ‌خوان)", "سنگ سیاه در شمال میدان دوباره داغ شده است... هفت خط آن زیر نور آتشدان‌ها می‌درخشد. مراقب راهزنان بیرون دروازه شرقی باش.", "")
	elif key == "mehrayin":
		SSNEQuestSystem.on_talk_mehrayin()
		hud.show_dialogue("مهرآیین (پیشگو)", "بوی خاکستر و فراموشی از شرق می‌آید. قدرت مُهر آتش در دستانت بیدار شده؛ بیرون دروازه شرقی راهزنان کمین کرده‌اند.", "")
	elif key == "smith_npc":
		hud.show_dialogue("آهنگر پارس", "کوره از سپیده‌دم روشن است. اگر سلاح تازه‌ای از کوله برگزیدی، وزن و آهنگ ضربه‌اش را پیش از گذر از دروازه شرقی بسنج.", "")
	elif key == "potter_npc":
		hud.show_dialogue("سفالگر بازار", "کاروان اخیر بیرون دروازه آسیب دید؛ خمره‌های روغن و لوح‌های گلی هنوز کنار جاده رها مانده‌اند.", "")
	elif key == "gate_guard":
		hud.show_dialogue("نگهبان دروازه", "جاده شاهی به سوی شرق باز است، اما راهزنان در کنار گاری شکسته کمین کرده‌اند. سپر خود را آماده نگه دار.", "")
	elif key == "black_stone":
		SSNEQuestSystem.on_inspect_black_stone()
		SSNE3DCombatVFX.spawn_seal_effect(_world_root, Vector3(0.0, 0.08, -5.5), "fire", 4.8)
		_add_camera_shake(0.28)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("seal_stamp", -2.0)
		hud.show_dialogue("سنگ سیاه (هفت خط)", "بازالت کهن زیر انگشتانت می‌تپد. هفت خط سوزان در دل سنگ حک شده؛ نخستین مُهر بیدار شده است.", "+25 XP")
		SSNEPlayerState.add_xp(25)
	elif key == "qanat":
		SSNEQuestSystem.on_inspect_qanat()
		SSNE3DCombatVFX.spawn_seal_effect(_world_root, Vector3(-5.8, 0.08, -10.8), "memory", 3.4)
		hud.show_dialogue("قنات پارس", "آب سرد قنات در تاریکی می‌درخشد، اما در عمق آن رگه‌هایی از خاکستر تیره جریان دارد.", "+15 XP")
		SSNEPlayerState.add_xp(15)
	elif key == "portal_royal_road":
		SSNESceneFlow.goto_scene(ROYAL_ROAD_SCENE)
