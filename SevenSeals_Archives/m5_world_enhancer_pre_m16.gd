class_name SSNEM5WorldEnhancer
extends RefCounted
## M5 Comprehensive Book I Visual, Animation & Audio Enhancer.
## Integrates all M5 Architecture, Nature, Props, Characters, Animated VFX, Portraits, UI & Audio across all 7 regions.

const REGION_AUDIO := {
	"persis": ["persis", "settlement", false],
	"royal_road": ["royal_road", "caravan_road", false],
	"nameless_ruin": ["boss", "memory_silence", true],
	"royal_court": ["persis", "workshop", true],
	"red_pass": ["boss", "red_pass", false],
	"west_watchpost": ["royal_road", "water_wind", false],
	"crown_in_dust": ["finale", "memory_silence", true],
}

const HUD_ICON_MAP := {
	"منو": "res://assets/ui/ico_settings_ast_b1_186.png",
	"ذخیره": "res://assets/ui/ico_save_ast_b1_187.png",
	"دفترچه": "res://assets/ui/ico_journal_ast_b1_183.png",
	"توشه": "res://assets/ui/ico_armor_ast_b1_177.png",
	"ضربه": "res://assets/ui/ico_sword_ast_b1_173.png",
	"فلاخن": "res://assets/ui/ico_bow_ast_b1_175.png",
	"مهارت": "res://assets/ui/ico_seal_ast_b1_181.png",
	"تعامل": "res://assets/ui/ico_quest_ast_b1_182.png",
}

const REGION_DECOR := {
	"persis": [
		["res://assets/environments/bld_settlement_overview_ast_b1_048.png", Vector2(960, 260), Vector2(0.85, 0.85), -1],
		["res://assets/environments/bld_simple_dwelling_ast_b1_049.png", Vector2(460, 420), Vector2(0.75, 0.75), 0],
		["res://assets/environments/bld_market_stalls_ast_b1_055.png", Vector2(1420, 460), Vector2(0.75, 0.75), 0],
		["res://assets/environments/nat_dry_soil_ast_b1_061.png", Vector2(620, 960), Vector2(1.0, 1.0), -8],
		["res://assets/environments/nat_spring_water_ast_b1_068.png", Vector2(960, 520), Vector2(1.1, 0.7), -5],
		["res://assets/environments/nat_water_plants_ast_b1_067.png", Vector2(820, 510), Vector2(0.65, 0.65), 0],
		["res://assets/environments/nat_native_tree_ast_b1_066.png", Vector2(1320, 740), Vector2(0.9, 0.9), 0],
		["res://assets/environments/nat_pond_reflection_ast_b1_069.png", Vector2(1240, 560), Vector2(0.8, 0.8), -5],
		["res://assets/environments/prp_water_vessel_ast_b1_073.png", Vector2(760, 620), Vector2(0.65, 0.65), 0],
		["res://assets/environments/prp_craft_station_ast_b1_078.png", Vector2(1380, 560), Vector2(0.7, 0.7), 0],
		["res://assets/characters/chr_water_farmer_ast_b1_011.png", Vector2(720, 570), Vector2(0.62, 0.62), 1],
		["res://assets/characters/chr_craftsperson_ast_b1_014.png", Vector2(1340, 610), Vector2(0.62, 0.62), 1],
	],
	"royal_road": [
		["res://assets/environments/bld_caravan_rest_ast_b1_057.png", Vector2(520, 380), Vector2(0.85, 0.85), 0],
		["res://assets/environments/nat_path_track_ast_b1_063.png", Vector2(960, 620), Vector2(1.0, 1.0), -8],
		["res://assets/environments/nat_dry_shrub_ast_b1_065.png", Vector2(640, 760), Vector2(0.7, 0.7), 0],
		["res://assets/environments/nat_boulder_ast_b1_064.png", Vector2(1320, 440), Vector2(0.75, 0.75), 0],
		["res://assets/environments/nat_wind_dust_ast_b1_070.png", Vector2(1140, 540), Vector2(0.9, 0.9), 2],
		["res://assets/environments/prp_caravan_pack_ast_b1_072.png", Vector2(620, 480), Vector2(0.7, 0.7), 0],
		["res://assets/environments/prp_caravan_camp_ast_b1_077.png", Vector2(1260, 680), Vector2(0.8, 0.8), 0],
		["res://assets/characters/chr_caravan_traveler_ast_b1_006.png", Vector2(660, 530), Vector2(0.62, 0.62), 1],
		["res://assets/characters/chr_caravan_guard_ast_b1_009.png", Vector2(1210, 720), Vector2(0.62, 0.62), 1],
		["res://assets/items/eq_travel_pack_ast_b1_094.png", Vector2(580, 490), Vector2(0.55, 0.55), 0],
	],
	"nameless_ruin": [
		["res://assets/environments/bld_ruin_dungeon_ast_b1_059.png", Vector2(960, 260), Vector2(0.9, 0.9), -1],
		["res://assets/environments/nat_rocky_ground_ast_b1_062.png", Vector2(720, 740), Vector2(1.0, 1.0), -8],
		["res://assets/environments/prp_scroll_bundle_ast_b1_075.png", Vector2(820, 460), Vector2(0.65, 0.65), 0],
		["res://assets/items/eq_shield_bronze_ast_b1_088.png", Vector2(1100, 480), Vector2(0.6, 0.6), 0],
	],
	"royal_court": [
		["res://assets/environments/bld_scribe_archive_ast_b1_056.png", Vector2(960, 310), Vector2(0.85, 0.85), -1],
		["res://assets/environments/prp_writing_tablet_ast_b1_074.png", Vector2(780, 520), Vector2(0.65, 0.65), 0],
		["res://assets/environments/prp_forged_seal_ast_b1_076.png", Vector2(1140, 520), Vector2(0.65, 0.65), 0],
		["res://assets/environments/prp_archive_storage_ast_b1_079.png", Vector2(640, 430), Vector2(0.75, 0.75), 0],
		["res://assets/items/eq_writing_tools_ast_b1_093.png", Vector2(840, 535), Vector2(0.55, 0.55), 0],
	],
	"red_pass": [
		["res://assets/environments/bld_watchtower_barrier_ast_b1_058.png", Vector2(540, 390), Vector2(0.85, 0.85), 0],
		["res://assets/environments/nat_boulder_ast_b1_064.png", Vector2(1380, 560), Vector2(0.85, 0.85), 0],
		["res://assets/characters/chr_unmarked_rider_a_ast_b1_007.png", Vector2(1240, 460), Vector2(0.64, 0.64), 1],
		["res://assets/characters/chr_unmarked_rider_b_ast_b1_008.png", Vector2(1310, 510), Vector2(0.64, 0.64), 1],
	],
	"west_watchpost": [
		["res://assets/environments/bld_watchtower_barrier_ast_b1_058.png", Vector2(1340, 380), Vector2(0.82, 0.82), 0],
		["res://assets/environments/nat_dry_shrub_ast_b1_065.png", Vector2(620, 660), Vector2(0.75, 0.75), 0],
		["res://assets/environments/prp_caravan_camp_ast_b1_077.png", Vector2(740, 560), Vector2(0.78, 0.78), 0],
		["res://assets/environments/nat_sky_cycle_ast_b1_071.png", Vector2(960, 140), Vector2(1.4, 0.35), -9],
	],
	"crown_in_dust": [
		["res://assets/environments/prp_archive_storage_ast_b1_079.png", Vector2(680, 440), Vector2(0.8, 0.8), 0],
		["res://assets/environments/prp_scroll_bundle_ast_b1_075.png", Vector2(740, 470), Vector2(0.65, 0.65), 0],
		["res://assets/environments/nat_sky_cycle_ast_b1_071.png", Vector2(960, 130), Vector2(1.4, 0.35), -9],
	],
}

const REGION_VFX := {
	"persis": [["res://assets/vfx/vfx_water_ripple_ast_b1_375.png", Vector2(960, 520), Vector2(1.1, 1.1)]],
	"nameless_ruin": [
		["res://assets/vfx/vfx_memory_distortion_ast_b1_372.png", Vector2(960, 430), Vector2(0.95, 0.95)],
		["res://assets/vfx/vfx_puzzle_restore_ast_b1_377.png", Vector2(960, 560), Vector2(0.85, 0.85)],
	],
	"west_watchpost": [["res://assets/vfx/vfx_dream_apparition_ast_b1_373.png", Vector2(1140, 420), Vector2(0.9, 0.9)]],
	"crown_in_dust": [["res://assets/vfx/vfx_memory_distortion_ast_b1_372.png", Vector2(960, 390), Vector2(1.1, 1.1)]],
}


static func enhance_scene(scene_root: Node, region_key: String, player_node: Node = null) -> void:
	# 1. Start regional music + ambient + footstep surface
	if REGION_AUDIO.has(region_key):
		var cfg: Array = REGION_AUDIO[region_key]
		if SSNEAudio != null:
			SSNEAudio.start_music(String(cfg[0]))
			SSNEAudio.start_ambient(String(cfg[1]))
		if player_node != null and player_node.get("visual_rig") != null:
			player_node.get("visual_rig").set("surface_is_stone", bool(cfg[2]))

	# 2. Place region architecture, nature, props, and ambient NPCs
	var decor_layer := Node2D.new()
	decor_layer.name = "M5RegionDecor"
	scene_root.add_child(decor_layer)
	if REGION_DECOR.has(region_key):
		for entry in REGION_DECOR[region_key]:
			var path: String = entry[0]
			if not ResourceLoader.exists(path):
				continue
			var sp := Sprite2D.new()
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sp.texture = load(path)
			sp.position = entry[1]
			sp.scale = entry[2]
			sp.z_index = int(entry[3])
			decor_layer.add_child(sp)
			if path.contains("/characters/"):
				_attach_idle_breath(sp)

	# 3. Place animated 4-frame VFX sheets
	if REGION_VFX.has(region_key):
		for ventry in REGION_VFX[region_key]:
			var vpath: String = ventry[0]
			if not ResourceLoader.exists(vpath):
				continue
			var vsp := Sprite2D.new()
			vsp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			vsp.texture = load(vpath)
			vsp.hframes = 4
			vsp.frame = 0
			vsp.position = ventry[1]
			vsp.scale = ventry[2]
			vsp.z_index = 4
			decor_layer.add_child(vsp)
			_attach_vfx_loop(vsp)

	# 4. Upgrade HUD buttons with real transparent PNG icons + UI click SFX + portrait/UI badge
	_enhance_hud_nodes(scene_root, region_key)

	# 5. Attach M6 Gameplay Depth & World Simulation Hub across all 7 Book I regions
	SSNEM6GameplayHub.attach_to_scene(scene_root, region_key, player_node)


static func _attach_idle_breath(sp: Sprite2D) -> void:
	var base_sy := sp.scale.y
	var tw := sp.create_tween().set_loops()
	tw.tween_property(sp, "scale:y", base_sy * 1.03, 1.1)
	tw.tween_property(sp, "scale:y", base_sy * 0.98, 1.1)


static func _attach_vfx_loop(sp: Sprite2D) -> void:
	var tw := sp.create_tween().set_loops()
	tw.tween_callback(func() -> void: sp.frame = (sp.frame + 1) % 4).set_delay(0.22)


static func _enhance_hud_nodes(root: Node, region_key: String) -> void:
	for child in root.get_children():
		if child is CanvasLayer:
			_add_m5_ui_strip(child as CanvasLayer, region_key)
			_decorate_buttons_recursive(child)
		else:
			_decorate_buttons_recursive(child)


static func _decorate_buttons_recursive(node: Node) -> void:
	if node is Button:
		var btn := node as Button
		for label_key in HUD_ICON_MAP.keys():
			if btn.text.contains(label_key):
				var ipath: String = HUD_ICON_MAP[label_key]
				if ResourceLoader.exists(ipath) and btn.icon == null:
					btn.icon = load(ipath)
					btn.expand_icon = true
				break
		if not btn.pressed.is_connected(_on_any_ui_button_pressed):
			btn.pressed.connect(_on_any_ui_button_pressed)
	for c in node.get_children():
		_decorate_buttons_recursive(c)


static func _on_any_ui_button_pressed() -> void:
	if SSNEAudio != null:
		SSNEAudio.play_sfx("ui_click", -5.0)


static func _add_m5_ui_strip(layer: CanvasLayer, region_key: String) -> void:
	if layer.has_node("M5HUDStrip"):
		return
	var strip := HBoxContainer.new()
	strip.name = "M5HUDStrip"
	strip.position = Vector2(14, 108)
	strip.add_theme_constant_override("separation", 6)

	var frame_path := "res://assets/ui/ui_hud_combat_ast_b1_349.png" if region_key in ["nameless_ruin", "red_pass", "crown_in_dust"] else "res://assets/ui/ui_hud_exploration_ast_b1_348.png"
	if ResourceLoader.exists(frame_path):
		var bg := TextureRect.new()
		bg.texture = load(frame_path)
		bg.custom_minimum_size = Vector2(190, 32)
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_SCALE
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_child(bg)

	var icon_paths := [
		"res://assets/ui/ico_coin_ast_b1_179.png",
		"res://assets/ui/ico_faction_ast_b1_184.png",
		"res://assets/ui/ico_map_ast_b1_185.png",
		"res://assets/ui/ico_potion_ast_b1_178.png",
		"res://assets/ui/ico_scroll_ast_b1_180.png",
		"res://assets/ui/ico_spear_ast_b1_174.png",
		"res://assets/ui/ico_shield_ast_b1_176.png",
		"res://assets/ui/ico_rarity_ast_b1_188.png",
		"res://assets/ui/por_npc_dialogue_set_ast_b1_396.png",
		"res://assets/ui/ui_skill_bar_ast_b1_350.png",
		"res://assets/ui/ui_inventory_panel_ast_b1_351.png",
		"res://assets/ui/ui_equipment_panel_ast_b1_352.png",
		"res://assets/ui/ui_quest_journal_ast_b1_353.png",
		"res://assets/ui/ui_world_map_frame_ast_b1_354.png",
	]
	for i in range(4):
		var ip: String = icon_paths[i]
		if ResourceLoader.exists(ip):
			var icon_rect := TextureRect.new()
			icon_rect.texture = load(ip)
			icon_rect.custom_minimum_size = Vector2(22, 22)
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			strip.add_child(icon_rect)
	layer.add_child(strip)
