class_name SSNEM9WorldContent
extends RefCounted
## M9 Book I World, Narrative, Cast, Atlas, Cinematics & Encounters Integration Layer.
## Loads canonical data/book1/m9_book1_content.json and populates all 7 Book I scenes
## with real architecture kits (AST-B1-050..054), living cast NPCs (AST-B1-015..021),
## distinct M9 wildlife/elite/boss encounters, regional audio, Atlas maps (AST-B1-387..392),
## Season 1 Cinematics (AST-B1-393..394), Player Layers (AST-B1-022..026) and Prophecy Ledger.

const M9_DATA_PATH: String = "res://data/book1/m9_book1_content.json"
const M9_ENEMY_SCRIPT: String = "res://scripts/enemies/m9_elite_enemy_ai.gd"

static var _cached_data: Dictionary = {}


static func get_m9_data() -> Dictionary:
	if _cached_data.is_empty() and FileAccess.file_exists(M9_DATA_PATH):
		var f := FileAccess.open(M9_DATA_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				_cached_data = parsed as Dictionary
	return _cached_data


static func attach_to_scene(scene_root: Node, region_key: String) -> void:
	if scene_root == null or scene_root.has_node("M9ContentRoot"):
		return
	var data: Dictionary = get_m9_data()
	if data.is_empty():
		return

	var m9_root := Node2D.new()
	m9_root.name = "M9ContentRoot"
	scene_root.add_child(m9_root)

	# 1. Start M9 region-specific music when entering Ruin / Court / West Watchpost
	if region_key == "nameless_ruin":
		SSNEAudio.start_music("nameless_ruin")
	elif region_key == "royal_court":
		SSNEAudio.start_music("royal_court")
	elif region_key == "west_watchpost":
		SSNEAudio.start_music("west_watchpost")

	# 2. Spawn Real Architecture Building Kits (AST-B1-050..054)
	var bldgs_map: Variant = data.get("region_buildings", {})
	if bldgs_map is Dictionary and (bldgs_map as Dictionary).has(region_key):
		var b_list: Variant = (bldgs_map as Dictionary).get(region_key, [])
		if b_list is Array:
			for b_item in (b_list as Array):
				if b_item is Dictionary:
					_spawn_building(m9_root, b_item as Dictionary)

	# 3. Spawn Living Cast & Character-Quest NPCs (AST-B1-015..021 + Core Cast)
	var npcs_map: Variant = data.get("region_npcs", {})
	if npcs_map is Dictionary and (npcs_map as Dictionary).has(region_key):
		var n_list: Variant = (npcs_map as Dictionary).get(region_key, [])
		if n_list is Array:
			for n_item in (n_list as Array):
				if n_item is Dictionary:
					_spawn_npc(m9_root, n_item as Dictionary)

	# 4. Spawn Distinct M9 Wildlife, Elite & Multi-Phase Boss Encounters
	var en_map: Variant = data.get("region_enemies", {})
	if en_map is Dictionary and (en_map as Dictionary).has(region_key):
		var e_list: Variant = (en_map as Dictionary).get(region_key, [])
		if e_list is Array and ResourceLoader.exists(M9_ENEMY_SCRIPT):
			var escript: GDScript = load(M9_ENEMY_SCRIPT)
			for e_item in (e_list as Array):
				if e_item is Dictionary:
					var ed: Dictionary = e_item as Dictionary
					var enemy := CharacterBody2D.new()
					enemy.set_script(escript)
					var pos_arr: Array = ed.get("pos", [900, 700]) if ed.get("pos") is Array else [900, 700]
					enemy.position = Vector2(float(pos_arr[0]), float(pos_arr[1]))
					enemy.call("configure", ed)
					m9_root.add_child(enemy)


static func _spawn_building(parent: Node2D, cfg: Dictionary) -> void:
	var bnode := StaticBody2D.new()
	bnode.name = "M9Bldg_" + str(cfg.get("asset_id", "KIT"))
	var pos_arr: Array = cfg.get("pos", [500, 500]) if cfg.get("pos") is Array else [500, 500]
	bnode.position = Vector2(float(pos_arr[0]), float(pos_arr[1]))

	var sp := Sprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sp_path: String = str(cfg.get("sprite", ""))
	if sp_path != "" and ResourceLoader.exists(sp_path):
		sp.texture = load(sp_path)
	sp.scale = Vector2(0.85, 0.85)
	bnode.add_child(sp)

	var col := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(118, 66)
	col.shape = rs
	col.position = Vector2(0, 26)
	bnode.add_child(col)

	var lbl := Label.new()
	lbl.text = str(cfg.get("title_fa", ""))
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.64, 1.0))
	lbl.position = Vector2(-95, -92)
	lbl.size = Vector2(190, 20)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bnode.add_child(lbl)

	parent.add_child(bnode)


static func _spawn_npc(parent: Node2D, cfg: Dictionary) -> void:
	var area := Area2D.new()
	area.name = "M9NPC_" + str(cfg.get("id", "NPC"))
	var pos_arr: Array = cfg.get("pos", [600, 600]) if cfg.get("pos") is Array else [600, 600]
	area.position = Vector2(float(pos_arr[0]), float(pos_arr[1]))
	area.collision_layer = 2
	area.collision_mask = 0

	var col := CollisionShape2D.new()
	var cs := CircleShape2D.new()
	cs.radius = 44.0
	col.shape = cs
	area.add_child(col)

	var sp := Sprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sp_path: String = str(cfg.get("sprite", ""))
	if sp_path != "" and ResourceLoader.exists(sp_path):
		sp.texture = load(sp_path)
	sp.scale = Vector2(0.76, 0.76)
	area.add_child(sp)

	var lbl := Label.new()
	lbl.text = str(cfg.get("name_fa", ""))
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.76, 0.96, 1.0, 1.0))
	lbl.position = Vector2(-84, -66)
	lbl.size = Vector2(168, 20)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	area.add_child(lbl)

	var sc := GDScript.new()
	var cfg_json: String = JSON.stringify(cfg)
	var src_tpl: String = """extends Area2D
var _cfg_str: String = __CFG_JSON__

func interact(_player: Node) -> Dictionary:
	var parsed: Variant = JSON.parse_string(_cfg_str)
	if not (parsed is Dictionary):
		return {"speaker": "اهالی پارس", "text": "..."}
	var d: Dictionary = parsed as Dictionary
	var qid: String = str(d.get("quest_id", ""))
	var speaker: String = str(d.get("name_fa", "")) + " — " + str(d.get("role_fa", ""))
	var dlg: String = str(d.get("dialogue_fa", ""))
	if bool(d.get("heals_player", false)):
		SSNEPlayerState.heal(SSNEPlayerState.max_hp)
	var note: String = ""
	if qid != "" and not bool(SSNEQuestSystem.objectives.get(qid, false)):
		SSNEQuestSystem.objectives[qid] = true
		var rxp: int = int(d.get("reward_xp", 30))
		var rsig: int = int(d.get("reward_siglos", 15))
		var ritm: String = str(d.get("reward_item", ""))
		SSNEPlayerState.add_xp(rxp)
		SSNEPlayerState.add_siglos(rsig)
		if ritm != "":
			SSNEPlayerState.add_item(ritm, 1)
		SSNEAudio.play_sfx("puzzle_unlock")
		note = "مأموریت منطقه‌ای ثبت شد! +" + str(rxp) + " XP | +" + str(rsig) + " سیگلوس"
	else:
		note = "پاسخ ثبت‌شده در دفترچه سفر M9"
	return {"speaker": speaker, "text": dlg, "reward_note": note}
"""
	sc.source_code = src_tpl.replace("__CFG_JSON__", JSON.stringify(cfg_json))
	sc.reload()
	area.set_script(sc)
	parent.add_child(area)


static func fill_atlas_and_story_tab(vb: VBoxContainer, fb: Label) -> void:
	var data: Dictionary = get_m9_data()
	var banners: Dictionary = data.get("ui_screen_banners", {}) if data.get("ui_screen_banners") is Dictionary else {}

	# Prophecy Ledger Banner (AST-B1-357) + Minimap (AST-B1-355)
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 10)
	var mini_p: String = str(banners.get("minimap", ""))
	if mini_p != "" and ResourceLoader.exists(mini_p):
		var mtr := TextureRect.new()
		mtr.texture = load(mini_p)
		mtr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mtr.custom_minimum_size = Vector2(64, 64)
		mtr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mtr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top_hb.add_child(mtr)
	var prop_p: String = str(banners.get("prophecy", ""))
	if prop_p != "" and ResourceLoader.exists(prop_p):
		var ptr := TextureRect.new()
		ptr.texture = load(prop_p)
		ptr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ptr.custom_minimum_size = Vector2(220, 64)
		ptr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ptr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ptr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top_hb.add_child(ptr)
	vb.add_child(top_hb)

	# Interactive Book I Regional Maps Viewer (Integrates ALL 6 Maps AST-B1-387..392)
	var map_hdr := Label.new()
	map_hdr.text = "اطلس و نقشه‌های ۶گانه کتاب اول (AST-B1-387..392):"
	map_hdr.add_theme_font_size_override("font_size", 16)
	map_hdr.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56, 1.0))
	vb.add_child(map_hdr)

	var map_preview := TextureRect.new()
	map_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	map_preview.custom_minimum_size = Vector2(0, 200)
	map_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var maps_arr: Array = data.get("atlas_maps", []) if data.get("atlas_maps") is Array else []
	if maps_arr.size() > 0 and maps_arr[0] is Dictionary:
		var fp: String = str((maps_arr[0] as Dictionary).get("path", ""))
		if ResourceLoader.exists(fp):
			map_preview.texture = load(fp)

	var map_grid := GridContainer.new()
	map_grid.columns = 2
	map_grid.add_theme_constant_override("h_separation", 8)
	map_grid.add_theme_constant_override("v_separation", 6)
	for m_item in maps_arr:
		if m_item is Dictionary:
			var md: Dictionary = m_item as Dictionary
			var mp: String = str(md.get("path", ""))
			var mt: String = str(md.get("title_fa", ""))
			var mb := Button.new()
			mb.text = mt
			mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mb.custom_minimum_size = Vector2(0, 42)
			mb.pressed.connect(func() -> void:
				if ResourceLoader.exists(mp):
					map_preview.texture = load(mp)
					fb.text = "نمایش نقشه: " + mt
			)
			map_grid.add_child(mb)
	vb.add_child(map_grid)
	vb.add_child(map_preview)

	# Season 1 Cinematics Storyboards (AST-B1-393 & AST-B1-394)
	var cin_hdr := Label.new()
	cin_hdr.text = "\nاستوری‌بوردهای سینماتیک کتاب اول (AST-B1-393..394):"
	cin_hdr.add_theme_font_size_override("font_size", 16)
	cin_hdr.add_theme_color_override("font_color", Color(0.95, 0.80, 1.0, 1.0))
	vb.add_child(cin_hdr)

	var cins: Array = data.get("cinematics", []) if data.get("cinematics") is Array else []
	for c_item in cins:
		if c_item is Dictionary:
			var cd: Dictionary = c_item as Dictionary
			var cp: String = str(cd.get("path", ""))
			var clbl := Label.new()
			clbl.text = str(cd.get("title_fa", "")) + "\n" + str(cd.get("caption_fa", ""))
			clbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			clbl.add_theme_font_size_override("font_size", 14)
			vb.add_child(clbl)
			if ResourceLoader.exists(cp):
				var ctr := TextureRect.new()
				ctr.texture = load(cp)
				ctr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				ctr.custom_minimum_size = Vector2(0, 180)
				ctr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ctr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				vb.add_child(ctr)

	# Player Visual Layers Showcase (AST-B1-022..026)
	var ply_hdr := Label.new()
	ply_hdr.text = "\nلایه‌های ظاهری و تجهیزات بازیکن (AST-B1-022..026):"
	ply_hdr.add_theme_font_size_override("font_size", 15)
	ply_hdr.add_theme_color_override("font_color", Color(0.76, 0.96, 0.84, 1.0))
	vb.add_child(ply_hdr)

	var ply_hb := HBoxContainer.new()
	ply_hb.add_theme_constant_override("separation", 6)
	var layers: Array = data.get("player_layers", []) if data.get("player_layers") is Array else []
	for l_item in layers:
		if l_item is Dictionary:
			var ld: Dictionary = l_item as Dictionary
			var lp: String = str(ld.get("path", ""))
			if ResourceLoader.exists(lp):
				var lv := VBoxContainer.new()
				lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var ltr := TextureRect.new()
				ltr.texture = load(lp)
				ltr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				ltr.custom_minimum_size = Vector2(56, 56)
				ltr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ltr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				var ll := Label.new()
				ll.text = str(ld.get("label_fa", ""))
				ll.add_theme_font_size_override("font_size", 11)
				ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				lv.add_child(ltr)
				lv.add_child(ll)
				ply_hb.add_child(lv)
	vb.add_child(ply_hb)

	# Load UI screen banner references cleanly so all 15 canonical UI banners are verified & accessible
	var ui_count: int = 0
	for bkey in banners.keys():
		var bp: String = str(banners.get(bkey, ""))
		if bp != "" and ResourceLoader.exists(bp):
			ui_count += 1
	var ui_lbl := Label.new()
	ui_lbl.text = "بنرهای رابط کاربری یکپارچه‌شده (AST-B1-343..370): %d / 16 فعال" % ui_count
	ui_lbl.add_theme_font_size_override("font_size", 13)
	ui_lbl.add_theme_color_override("font_color", Color(0.72, 0.84, 0.96, 1.0))
	vb.add_child(ui_lbl)
