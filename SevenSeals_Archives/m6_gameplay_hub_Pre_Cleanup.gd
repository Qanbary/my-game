class_name SSNEM6GameplayHub
extends RefCounted
## M6 Unified Interconnected Gameplay & World Simulation Layer.
## Attaches cleanly to all 7 Book I scenes:
## - Mobile Dodge & Shield Guard combat buttons
## - Regional Gathering Nodes, Side-Quest Chains (SQ-B1-01..04), Puzzles & Discoveries
## - 5-Tab Mobile RPG Hub (Progression, Equipment+Comparison, Crafting, Regional Economy, World+Factions)

const REGION_GATHER_NODES := {
	"persis": {"key": "GATH-PERSIS-01", "label": "برداشت: لوح گِلی و کتان", "pos": Vector2(560, 760), "mats": ["MAT-CLAY-TABLET", "MAT-LINEN-CLOTH"], "icon": "res://assets/items/eq_weaving_tools_ast_b1_092.png"},
	"royal_road": {"key": "GATH-ROAD-01", "label": "برداشت: چرم و روغن انار", "pos": Vector2(1290, 520), "mats": ["MAT-LEATHER-STRAP", "MAT-POMEGRANATE-OIL"], "icon": "res://assets/items/eq_pottery_tools_ast_b1_091.png"},
	"nameless_ruin": {"key": "GATH-RUIN-01", "label": "برداشت: صمغ خاکستر و برنز", "pos": Vector2(720, 620), "mats": ["MAT-ASH-RESIN", "MAT-BRONZE-INGOT"], "icon": "res://assets/items/eq_smith_tools_ast_b1_090.png"},
	"royal_court": {"key": "GATH-COURT-01", "label": "برداشت: لوح و شمش برنز", "pos": Vector2(620, 680), "mats": ["MAT-CLAY-TABLET", "MAT-BRONZE-INGOT"], "icon": "res://assets/items/eq_pottery_tools_ast_b1_091.png"},
	"red_pass": {"key": "GATH-REDPASS-01", "label": "برداشت: سنگ‌آهن و گیاه کوهی", "pos": Vector2(640, 740), "mats": ["MAT-IRON-ORE", "MAT-MOUNTAIN-HERB"], "icon": "res://assets/items/eq_agri_tools_ast_b1_089.png"},
	"west_watchpost": {"key": "GATH-WEST-01", "label": "برداشت: سنگ‌آهن و چرم", "pos": Vector2(600, 520), "mats": ["MAT-IRON-ORE", "MAT-LEATHER-STRAP"], "icon": "res://assets/items/eq_workwear_ast_b1_096.png"},
	"crown_in_dust": {"key": "GATH-FINALE-01", "label": "برداشت: صمغ و گیاه دارویی", "pos": Vector2(620, 640), "mats": ["MAT-ASH-RESIN", "MAT-MOUNTAIN-HERB"], "icon": "res://assets/items/eq_civilian_cloth_ast_b1_095.png"},
}

const REGION_SIDE_NODES := {
	"persis": {"type": "sq", "id": "SQ-B1-01", "label": "مأموریت فرعی: دریچه قنات پارس", "pos": Vector2(1140, 540)},
	"royal_road": {"type": "sq", "id": "SQ-B1-02", "label": "مأموریت فرعی: انبار پنهان کاروان", "pos": Vector2(1380, 620)},
	"nameless_ruin": {"type": "sq", "id": "SQ-B1-03-RUIN", "label": "معمای فرعی: سنگ‌نگاره رمزی", "pos": Vector2(1180, 560)},
	"royal_court": {"type": "sq", "id": "SQ-B1-03-COURT", "label": "معمای فرعی: قفل سه‌گانه آرشیو", "pos": Vector2(1260, 480)},
	"red_pass": {"type": "sq", "id": "SQ-B1-04", "label": "مأموریت فرعی: تدارکات دژبانان", "pos": Vector2(740, 440)},
	"west_watchpost": {"type": "disc", "id": "DISC-WEST-BEACON", "label": "کشف محیطی: سنگ‌نشانه جاده سارد", "pos": Vector2(1260, 640)},
	"crown_in_dust": {"type": "disc", "id": "DISC-PERSEPOLIS-TABLET", "label": "کشف محیطی: لوح بازمانده خزانه", "pos": Vector2(1240, 540)},
}



static func _make_box(bg: Color, border: Color, bw: int = 2, radius: int = 10, pad_x: int = 12, pad_y: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func _style_button(btn: Button, bg: Color, border: Color, text_col: Color = Color(0.99, 0.96, 0.89, 1.0), font_sz: int = 16) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 2, 10, 10, 8))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.14), border.lightened(0.15), 2, 10, 10, 8))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.15), border, 2, 10, 10, 8))
	btn.add_theme_stylebox_override("disabled", _make_box(Color(0.15, 0.16, 0.19, 0.72), Color(0.35, 0.37, 0.42, 0.7), 1, 10, 10, 8))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.95, 0.75, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.57, 0.62, 0.85))
	btn.add_theme_font_size_override("font_size", font_sz)


static func _update_tab_button_styles(panel: Control, active_key: String) -> void:
	var tabs_grid: Node = panel.find_child("TabsGrid", true, false)
	if tabs_grid == null:
		return
	for child in tabs_grid.get_children():
		if child is Button:
			var b: Button = child as Button
			var tk: String = str(b.get_meta("tab_key", ""))
			var base_txt: String = str(b.get_meta("tab_label", b.text))
			if tk == active_key:
				b.text = "● " + base_txt
				_style_button(b, Color(0.76, 0.50, 0.12, 1.0), Color(1.0, 0.88, 0.48, 1.0), Color(1.0, 0.99, 0.94, 1.0), 16)
			else:
				b.text = base_txt
				_style_button(b, Color(0.13, 0.18, 0.27, 0.98), Color(0.45, 0.52, 0.65, 0.95), Color(0.92, 0.94, 0.98, 1.0), 15)


static func attach_to_scene(scene_root: Node, region_key: String, player_node: Node = null) -> void:
	# 1. Sync world states & apply subtle Day/Dusk/Night tint
	var wsim: Node = scene_root.get_tree().root.get_node_or_null("SSNEWorldSim")
	if wsim != null:
		wsim.call("sync_states_from_quests")
		if scene_root is CanvasItem:
			(scene_root as CanvasItem).modulate = wsim.call("get_ambient_tint")

	# 2. Spawn interactive Gathering & Side-Quest/Discovery nodes for this region
	_spawn_region_world_nodes(scene_root, region_key)

	# 2a. Attach M9 Book I Living World, Cast, Workshops, Multi-Phase Enemies & Audio (safe dynamic load)
	if ResourceLoader.exists("res://scripts/world/m9_world_content.gd"):
		var m9_sc: GDScript = load("res://scripts/world/m9_world_content.gd") as GDScript
		if m9_sc != null:
			m9_sc.call("attach_to_scene", scene_root, region_key)

	# 2a-bis. Attach M11 Commercial Polish (2.5D shadows, pill nameplates, atmosphere, target bar, minimap)
	if ResourceLoader.exists("res://scripts/world/m11_visual_polish.gd"):
		var m11_sc: GDScript = load("res://scripts/world/m11_visual_polish.gd") as GDScript
		if m11_sc != null:
			m11_sc.call("attach_to_scene", scene_root, region_key, player_node)

	# 2a-ter. Attach M12 World & Region Master (biome tiles, landmarks, interactables, patrolling NPCs, World Map)
	if ResourceLoader.exists("res://scripts/world/m12_world_master.gd"):
		var m12_sc: GDScript = load("res://scripts/world/m12_world_master.gd") as GDScript
		if m12_sc != null:
			m12_sc.call("attach_to_scene", scene_root, region_key, player_node)

	# 2b. Attach M7 Online Zone Sync Bridge (silent in offline mode, live when connected)
	if not scene_root.has_node("M7ZoneSync"):
		var sync_node := SSNEM7ZoneSyncNode.new()
		sync_node.name = "M7ZoneSync"
		sync_node.configure(region_key, player_node)
		scene_root.add_child(sync_node)

	# 3. Attach M6/M8 Mobile Controls & High-Contrast RPG/Online Hub on dedicated top CanvasLayer
	if scene_root.has_node("M6HubTopLayer"):
		return
	var hud_layer := CanvasLayer.new()
	hud_layer.name = "M6HubTopLayer"
	hud_layer.layer = 30
	scene_root.add_child(hud_layer)

	var hud_root := Control.new()
	hud_root.name = "M6HUDRoot"
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	hud_layer.add_child(hud_root)

	# Add high-contrast Dodge & Shield Guard buttons anchored cleanly above bottom-right combat cluster (08 §2)
	if player_node != null:
		var combat_hb := HBoxContainer.new()
		combat_hb.name = "M6CombatBar"
		combat_hb.anchor_left = 1.0
		combat_hb.anchor_right = 1.0
		combat_hb.anchor_top = 1.0
		combat_hb.anchor_bottom = 1.0
		combat_hb.offset_left = -250
		combat_hb.offset_right = -20
		combat_hb.offset_top = -258
		combat_hb.offset_bottom = -206
		combat_hb.add_theme_constant_override("separation", 10)
		hud_root.add_child(combat_hb)

		var dodge_btn := Button.new()
		dodge_btn.name = "M6DodgeBtn"
		dodge_btn.text = "جاخالی"
		dodge_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dodge_btn.custom_minimum_size = Vector2(118, 52)
		_style_button(dodge_btn, Color(0.14, 0.24, 0.36, 0.94), Color(0.55, 0.82, 0.98, 1.0), Color(0.97, 0.99, 1.0, 1.0), 16)
		if ResourceLoader.exists("res://assets/ui/ico_skill_dust_step_ast_b1_099.png"):
			dodge_btn.icon = load("res://assets/ui/ico_skill_dust_step_ast_b1_099.png")
			dodge_btn.expand_icon = true
		dodge_btn.pressed.connect(func() -> void:
			if is_instance_valid(player_node) and player_node.has_method("perform_dodge"):
				player_node.call("perform_dodge")
		)
		combat_hb.add_child(dodge_btn)

		var guard_btn := Button.new()
		guard_btn.name = "M6GuardBtn"
		guard_btn.text = "سپر"
		guard_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		guard_btn.custom_minimum_size = Vector2(118, 52)
		_style_button(guard_btn, Color(0.32, 0.22, 0.12, 0.94), Color(0.95, 0.76, 0.36, 1.0), Color(1.0, 0.97, 0.88, 1.0), 16)
		if ResourceLoader.exists("res://assets/ui/ico_skill_shield_brace_ast_b1_100.png"):
			guard_btn.icon = load("res://assets/ui/ico_skill_shield_brace_ast_b1_100.png")
			guard_btn.expand_icon = true
		guard_btn.pressed.connect(func() -> void:
			if is_instance_valid(player_node) and player_node.has_method("perform_guard_block"):
				player_node.call("perform_guard_block")
		)
		combat_hb.add_child(guard_btn)

	# High-contrast top-right action bar positioned cleanly BELOW top HUD (offset_top = 196)
	var top_bar := HBoxContainer.new()
	top_bar.name = "M6TopQuickBar"
	top_bar.anchor_left = 1.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_left = -356
	top_bar.offset_right = -14
	top_bar.offset_top = 196
	top_bar.offset_bottom = 252
	top_bar.add_theme_constant_override("separation", 8)
	hud_root.add_child(top_bar)

	var online_btn := Button.new()
	online_btn.name = "M8QuickOnlineBtn"
	online_btn.text = "آنلاین (MMO)"
	if ResourceLoader.exists("res://assets/ui/ico_sys_online_ast_b1_305.png"):
		online_btn.icon = load("res://assets/ui/ico_sys_online_ast_b1_305.png")
		online_btn.expand_icon = true
	online_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	online_btn.custom_minimum_size = Vector2(146, 54)
	_style_button(online_btn, Color(0.08, 0.36, 0.28, 0.96), Color(0.45, 0.95, 0.74, 1.0), Color(0.96, 1.0, 0.98, 1.0), 16)
	top_bar.add_child(online_btn)

	var hub_btn := Button.new()
	hub_btn.name = "M6OpenHubBtn"
	hub_btn.text = "منو و رشد"
	hub_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hub_btn.custom_minimum_size = Vector2(178, 54)
	_style_button(hub_btn, Color(0.14, 0.24, 0.44, 0.96), Color(0.96, 0.78, 0.36, 1.0), Color(1.0, 0.97, 0.88, 1.0), 17)
	if ResourceLoader.exists("res://assets/ui/ico_rarity_ast_b1_188.png"):
		hub_btn.icon = load("res://assets/ui/ico_rarity_ast_b1_188.png")
		hub_btn.expand_icon = true
	top_bar.add_child(hub_btn)

	# Build full-screen dimmed backdrop + high-contrast Hub overlay (hidden until opened)
	var backdrop := ColorRect.new()
	backdrop.name = "M6HubBackdrop"
	backdrop.color = Color(0.02, 0.03, 0.05, 0.82)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.visible = false
	hud_root.add_child(backdrop)

	var overlay := _build_hub_overlay(scene_root, region_key, backdrop)
	backdrop.add_child(overlay)

	hub_btn.pressed.connect(func() -> void:
		var show_now: bool = not backdrop.visible
		backdrop.visible = show_now
		overlay.visible = show_now
		if show_now:
			var active_t: String = str(overlay.get_meta("active_tab", "prog"))
			SSNEM6GameplayHub._refresh_tab(overlay, active_t, region_key)
	)
	online_btn.pressed.connect(func() -> void:
		backdrop.visible = true
		overlay.visible = true
		overlay.set_meta("active_tab", "online")
		SSNEM6GameplayHub._refresh_tab(overlay, "online", region_key)
	)


static func _spawn_region_world_nodes(scene_root: Node, region_key: String) -> void:
	if REGION_GATHER_NODES.has(region_key):
		var g: Dictionary = REGION_GATHER_NODES[region_key]
		var node := Area2D.new()
		node.name = "M6GatherNode"
		node.position = g["pos"]
		node.collision_layer = 2
		node.collision_mask = 0
		var col := CollisionShape2D.new()
		var cs := CircleShape2D.new()
		cs.radius = 44.0
		col.shape = cs
		node.add_child(col)
		var sp := Sprite2D.new()
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if ResourceLoader.exists(str(g["icon"])):
			sp.texture = load(str(g["icon"]))
		sp.scale = Vector2(0.85, 0.85)
		node.add_child(sp)
		var lbl := Label.new()
		lbl.text = str(g["label"])
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color(0.72, 1.0, 0.76, 1.0))
		lbl.position = Vector2(-68, -48)
		node.add_child(lbl)
		node.set_script(_make_interactable_script("gather", str(g["key"]), g["mats"], str(g["label"])))
		scene_root.add_child(node)

	if REGION_SIDE_NODES.has(region_key):
		var s: Dictionary = REGION_SIDE_NODES[region_key]
		var snode := Area2D.new()
		snode.name = "M6SideNode"
		snode.position = s["pos"]
		snode.collision_layer = 2
		snode.collision_mask = 0
		var scol := CollisionShape2D.new()
		var scs := CircleShape2D.new()
		scs.radius = 46.0
		scol.shape = scs
		snode.add_child(scol)
		var ssp := Sprite2D.new()
		ssp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if ResourceLoader.exists("res://assets/ui/ico_quest_ast_b1_182.png"):
			ssp.texture = load("res://assets/ui/ico_quest_ast_b1_182.png")
		ssp.scale = Vector2(0.82, 0.82)
		snode.add_child(ssp)
		var slbl := Label.new()
		slbl.text = str(s["label"])
		slbl.add_theme_font_size_override("font_size", 12)
		slbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45, 1.0))
		slbl.position = Vector2(-84, -48)
		snode.add_child(slbl)
		snode.set_script(_make_interactable_script(str(s["type"]), str(s["id"]), [], str(s["label"])))
		scene_root.add_child(snode)


static func _make_interactable_script(kind: String, target_id: String, mats: Array, title_fa: String) -> GDScript:
	var sc := GDScript.new()
	var mat_list := JSON.stringify(mats)
	sc.source_code = """extends Area2D
const KIND := "%s"
const TARGET_ID := "%s"
const TITLE_FA := "%s"
const MATS := %s

func interact(player: Node) -> Dictionary:
	var wsim: Node = get_tree().root.get_node_or_null("SSNEWorldSim")
	if KIND == "gather":
		if wsim != null and not bool(wsim.call("can_gather_node", TARGET_ID)):
			return {"speaker": TITLE_FA, "text": "منابع این نقطه امروز برداشت شده‌اند. با گذر زمان یا استراحت در پنل جهان دوباره تجدید می‌شوند.", "reward_note": "تجدید در بامداد روز بعد"}
		if wsim != null:
			wsim.call("mark_node_gathered", TARGET_ID)
		var extra := 1 if (SSNEPlayerState.is_status_active("FORAGER") or SSNEPlayerState.specialization == "SPEC-SCOUT") else 0
		var gained := PackedStringArray()
		for m in MATS:
			var qty := 1 + extra
			SSNEPlayerState.add_item(str(m), qty)
			gained.append(str(qty) + "x " + str(SSNEMerchantCatalog.get_item(str(m)).get("name_fa", m)))
		SSNEPlayerState.add_xp(18)
		if player != null and player.get("visual_rig") != null:
			player.get("visual_rig").call("play_action", "gather", 0.36)
		return {"speaker": TITLE_FA, "text": "مواد منطقه‌ای با موفقیت گردآوری شد و در کیف قرار گرفت.", "reward_note": "دریافتی: " + " | ".join(gained)}
	elif KIND == "sq":
		return SSNEQuestSystem.trigger_side_quest_step(TARGET_ID)
	else:
		if wsim != null and bool(wsim.call("unlock_discovery", TARGET_ID, TITLE_FA, 45)):
			SSNEPlayerState.add_item("MAT-CLAY-TABLET", 1)
			SSNEFactionSimulation.apply_diplomatic_shift("FACTION-ARCHIVE", 10)
			return {"speaker": TITLE_FA, "text": "نشانه‌ای کهن و ثبت‌نشده در این منطقه کشف شد و در سالنامه جهان ثبت گردید [FICTION].", "reward_note": "کشف جدید! +۴۵ XP | +۱۰ بایگانی | +۱ لوح گِلی"}
		return {"speaker": TITLE_FA, "text": "این کشف محیطی پیش‌تر در سالنامه شما ثبت شده است.", "reward_note": "ثبت‌شده در سالنامه جهان"}
""" % [kind, target_id, title_fa, mat_list]
	sc.reload()
	return sc


static func _build_hub_overlay(scene_root: Node, region_key: String, backdrop: Control = null) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "M6HubOverlay"
	panel.visible = false
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 14
	panel.offset_right = -14
	panel.offset_top = 42
	panel.offset_bottom = -34
	panel.set_meta("active_tab", "prog")
	panel.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.11, 0.17, 0.98), Color(0.90, 0.72, 0.34, 1.0), 3, 14, 14, 14))

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	panel.add_child(root_vb)

	# High-contrast Header Row
	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 8)
	var hdr_img := TextureRect.new()
	hdr_img.name = "TabBanner"
	hdr_img.custom_minimum_size = Vector2(96, 48)
	hdr_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hdr_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://assets/ui/ui_codex_ast_b1_356.png"):
		hdr_img.texture = load("res://assets/ui/ui_codex_ast_b1_356.png")
	hdr_hb.add_child(hdr_img)

	var title_lbl := Label.new()
	title_lbl.name = "HubTitle"
	title_lbl.text = "مرکز رشد، ساخت‌وساز، تجارت و آنلاین"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56, 1.0))
	hdr_hb.add_child(title_lbl)

	var close_btn := Button.new()
	close_btn.text = "بستن ✕"
	close_btn.custom_minimum_size = Vector2(96, 48)
	_style_button(close_btn, Color(0.52, 0.12, 0.14, 1.0), Color(0.98, 0.56, 0.56, 1.0), Color(1.0, 0.97, 0.97, 1.0), 16)
	close_btn.pressed.connect(func() -> void:
		panel.visible = false
		if backdrop != null:
			backdrop.visible = false
	)
	hdr_hb.add_child(close_btn)
	root_vb.add_child(hdr_hb)

	# 2x3 Tab Grid (large, clear, mobile-friendly Persian tabs with active highlight)
	var tabs_grid := GridContainer.new()
	tabs_grid.name = "TabsGrid"
	tabs_grid.columns = 3
	tabs_grid.add_theme_constant_override("h_separation", 8)
	tabs_grid.add_theme_constant_override("v_separation", 8)
	var tab_defs := [
		["prog", "رشد و مهارت", "res://assets/ui/ico_skill_heavy_strike_ast_b1_107.png"],
		["equip", "تجهیزات", "res://assets/ui/ico_wpn_spear_ast_b1_129.png"],
		["craft", "ساخت‌وساز", "res://assets/ui/ico_prof_smith_ast_b1_327.png"],
		["trade", "تجارت", "res://assets/ui/ico_map_trade_ast_b1_261.png"],
		["world", "جهان و جناح", "res://assets/ui/ico_map_settlement_ast_b1_259.png"],
		["online", "آنلاین (MMO)", "res://assets/ui/ico_soc_guild_ast_b1_284.png"],
	]
	for td in tab_defs:
		var tb := Button.new()
		var tk: String = str(td[0])
		var tl: String = str(td[1])
		var tico: String = str(td[2])
		tb.text = tl
		if ResourceLoader.exists(tico):
			tb.icon = load(tico)
			tb.expand_icon = true
		tb.set_meta("tab_key", tk)
		tb.set_meta("tab_label", tl)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 50)
		tb.pressed.connect(func() -> void:
			panel.set_meta("active_tab", tk)
			SSNEM6GameplayHub._refresh_tab(panel, tk, region_key)
		)
		tabs_grid.add_child(tb)
	root_vb.add_child(tabs_grid)

	var fb_box := PanelContainer.new()
	fb_box.add_theme_stylebox_override("panel", _make_box(Color(0.14, 0.17, 0.24, 0.95), Color(0.45, 0.55, 0.70, 0.8), 1, 8, 10, 6))
	var feedback_lbl := Label.new()
	feedback_lbl.name = "HubFeedback"
	feedback_lbl.text = "یک تب را انتخاب کنید."
	feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_lbl.add_theme_font_size_override("font_size", 15)
	feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.89, 0.50, 1.0))
	fb_box.add_child(feedback_lbl)
	root_vb.add_child(fb_box)

	var scroll := ScrollContainer.new()
	scroll.name = "HubScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var content_vb := VBoxContainer.new()
	content_vb.name = "ContentVB"
	content_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_vb.add_theme_constant_override("separation", 10)
	scroll.add_child(content_vb)
	root_vb.add_child(scroll)

	_update_tab_button_styles(panel, "prog")
	return panel


static func _refresh_tab(panel: PanelContainer, tab_key: String, region_key: String) -> void:
	_update_tab_button_styles(panel, tab_key)
	var vb: VBoxContainer = panel.find_child("ContentVB", true, false)
	var fb: Label = panel.find_child("HubFeedback", true, false)
	var banner: TextureRect = panel.find_child("TabBanner", true, false)
	if vb == null:
		return
	for c in vb.get_children():
		c.queue_free()

	var banner_map := {
		"prog": "res://assets/ui/ui_codex_ast_b1_356.png",
		"equip": "res://assets/ui/ui_equipment_panel_ast_b1_352.png",
		"craft": "res://assets/ui/ui_crafting_ast_b1_360.png",
		"trade": "res://assets/ui/ui_trade_ast_b1_361.png",
		"world": "res://assets/ui/ui_world_chronicle_ast_b1_358.png",
		"online": "res://assets/ui/ui_world_chronicle_ast_b1_358.png",
	}
	if banner != null and ResourceLoader.exists(str(banner_map.get(tab_key, ""))):
		banner.texture = load(str(banner_map[tab_key]))

	if tab_key == "prog":
		_fill_progression_tab(vb, fb, panel, region_key)
	elif tab_key == "equip":
		_fill_equipment_tab(vb, fb, panel, region_key)
	elif tab_key == "craft":
		_fill_crafting_tab(vb, fb, panel, region_key)
	elif tab_key == "trade":
		_fill_trade_tab(vb, fb, panel, region_key)
	elif tab_key == "online":
		_fill_online_tab(vb, fb, panel, region_key)
	else:
		_fill_world_tab(vb, fb, panel, region_key)


static func _fill_progression_tab(vb: VBoxContainer, fb: Label, panel: PanelContainer, region_key: String) -> void:
	var sum := Label.new()
	sum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sum.text = "سطح %d | امتیاز ویژگی: %d | امتیاز مهارت: %d | حمله نزدیک: %d | دوربرد: %d | دفاع: %d" % [
		SSNEPlayerState.level, SSNEPlayerState.attribute_points, SSNEPlayerState.skill_points,
		SSNEPlayerState.get_effective_melee_damage(), SSNEPlayerState.get_effective_ranged_damage(),
		SSNEPlayerState.get_total_defense()
	]
	vb.add_child(sum)

	var attr_names := {"might": "نیرومندی (آسیب نزدیک)", "agility": "چابکی (دوربرد و جاخالی)", "endurance": "پایداری (سلامت و دوام)", "insight": "بصیرت (مهارت و ساخت)"}
	for ak in ["might", "agility", "endurance", "insight"]:
		var hb := HBoxContainer.new()
		var l := Label.new()
		l.text = "%s: %d" % [str(attr_names[ak]), int(SSNEPlayerState.attributes.get(ak, 5))]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(l)
		var b := Button.new()
		b.text = "+۱ ارتقا"
		b.disabled = SSNEPlayerState.attribute_points <= 0
		var key_copy: String = str(ak)
		b.pressed.connect(func() -> void:
			if SSNEPlayerState.allocate_attribute(key_copy):
				fb.text = "ویژگی %s ارتقا یافت." % str(attr_names[key_copy])
				SSNEM6GameplayHub._refresh_tab(panel, "prog", region_key)
		)
		hb.add_child(b)
		vb.add_child(hb)

	var sp_hdr := Label.new()
	sp_hdr.text = "تخصص مسیر (باز شدن از سطح ۲ — انتخاب یک‌باره با تعادل مزایا/معایب):"
	sp_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(sp_hdr)
	for sid in SSNEPlayerState.SPECIALIZATIONS.keys():
		var sinfo: Dictionary = SSNEPlayerState.SPECIALIZATIONS[sid]
		var sb := Button.new()
		var chosen: bool = (SSNEPlayerState.specialization == str(sid))
		sb.text = "%s%s — %s" % ["★ " if chosen else "", str(sinfo["name_fa"]), str(sinfo["desc_fa"])]
		sb.disabled = SSNEPlayerState.specialization != "" or SSNEPlayerState.level < int(sinfo.get("min_level", 2))
		var sid_c := str(sid)
		sb.pressed.connect(func() -> void:
			if SSNEPlayerState.choose_specialization(sid_c):
				fb.text = "تخصص %s انتخاب شد!" % str(sinfo["name_fa"])
				SSNEM6GameplayHub._refresh_tab(panel, "prog", region_key)
		)
		vb.add_child(sb)

	var ab_hdr := Label.new()
	ab_hdr.text = "مهارت‌های نبرد و کاوش (۸ مهارت — فعال: نبرد=%s | کاوش=%s):" % [
		str(SSNEPlayerState.ABILITIES.get(SSNEPlayerState.active_combat_ability, {}).get("name_fa", "")),
		str(SSNEPlayerState.ABILITIES.get(SSNEPlayerState.active_explore_ability, {}).get("name_fa", ""))
	]
	ab_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(ab_hdr)
	for aid in SSNEPlayerState.ABILITIES.keys():
		var ainfo: Dictionary = SSNEPlayerState.ABILITIES[aid]
		var unlocked: bool = SSNEPlayerState.unlocked_abilities.has(str(aid))
		var is_active: bool = (SSNEPlayerState.active_combat_ability == str(aid) or SSNEPlayerState.active_explore_ability == str(aid))
		var ab := Button.new()
		if ResourceLoader.exists(str(ainfo.get("icon", ""))):
			ab.icon = load(str(ainfo["icon"]))
			ab.expand_icon = true
		var state_txt: String = "[فعال]" if is_active else ("[باز — انتخاب]" if unlocked else "[قفل — ۱ امتیاز مهارت | سطح %d]" % int(ainfo["min_level"]))
		ab.text = "%s %s — %s" % [str(ainfo["name_fa"]), state_txt, str(ainfo["desc_fa"])]
		ab.disabled = (not unlocked) and (SSNEPlayerState.skill_points <= 0 or SSNEPlayerState.level < int(ainfo["min_level"]))
		var aid_c := str(aid)
		ab.pressed.connect(func() -> void:
			if not SSNEPlayerState.unlocked_abilities.has(aid_c):
				if SSNEPlayerState.unlock_ability(aid_c):
					fb.text = "مهارت %s باز و فعال شد!" % str(ainfo["name_fa"])
			else:
				SSNEPlayerState.equip_ability(aid_c)
				fb.text = "مهارت %s روی کلید مهارت قرار گرفت." % str(ainfo["name_fa"])
			SSNEM6GameplayHub._refresh_tab(panel, "prog", region_key)
		)
		vb.add_child(ab)


static func _fill_equipment_tab(vb: VBoxContainer, fb: Label, panel: PanelContainer, region_key: String) -> void:
	var slot_labels := {"weapon": "سلاح", "armor": "زره", "shield": "سپر", "accessory": "زیور/ابزار"}
	var total_missing_dur := 0
	for sl in ["weapon", "armor", "shield", "accessory"]:
		var eq_id := str(SSNEPlayerState.equipped.get(sl, ""))
		var row := HBoxContainer.new()
		var l := Label.new()
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if eq_id != "":
			var info := SSNEMerchantCatalog.get_item(eq_id)
			var cur_d := SSNEPlayerState.get_item_durability(eq_id)
			var max_d := SSNEPlayerState.get_item_max_durability(eq_id)
			total_missing_dur += (max_d - cur_d)
			l.text = "%s: %s | دوام %d/%d | %s" % [str(slot_labels[sl]), str(info.get("name_fa", eq_id)), cur_d, max_d, str(info.get("material_fa", ""))]
		else:
			l.text = "%s: خالی" % str(slot_labels[sl])
		row.add_child(l)
		if eq_id != "":
			var ub := Button.new()
			ub.text = "درآوردن"
			var sl_c: String = str(sl)
			ub.pressed.connect(func() -> void:
				SSNEPlayerState.unequip_slot(sl_c)
				fb.text = "اسلات %s خالی شد." % str(slot_labels[sl_c])
				SSNEM6GameplayHub._refresh_tab(panel, "equip", region_key)
			)
			row.add_child(ub)
		vb.add_child(row)

	var rep_cost := SSNEFactionSimulation.get_repair_cost(total_missing_dur)
	var rep_btn := Button.new()
	rep_btn.text = "مرمت کامل تجهیزات پوشیده (%d سکه با تخفیف خاندان‌های محلی)" % rep_cost if total_missing_dur > 0 else "تمامی تجهیزات پوشیده سالم هستند"
	rep_btn.disabled = total_missing_dur <= 0 or SSNEPlayerState.siglos < rep_cost
	rep_btn.pressed.connect(func() -> void:
		if SSNEPlayerState.siglos >= rep_cost:
			SSNEPlayerState.add_siglos(-rep_cost)
			SSNEPlayerState.repair_all_equipped(200)
			fb.text = "تجهیزات با %d سکه کاملاً مرمت شدند." % rep_cost
			SSNEM6GameplayHub._refresh_tab(panel, "equip", region_key)
	)
	vb.add_child(rep_btn)

	var inv_hdr := Label.new()
	inv_hdr.text = "موجودی کیف (مقایسه مستقیم با تجهیز فعلی):"
	vb.add_child(inv_hdr)
	for iid in SSNEPlayerState.inventory.keys():
		var qty := int(SSNEPlayerState.inventory[iid])
		if qty <= 0:
			continue
		var info := SSNEMerchantCatalog.get_item(str(iid))
		var sl := str(info.get("slot", "artifact"))
		if sl == "material":
			continue
		var b := Button.new()
		if ResourceLoader.exists(str(info.get("icon", ""))):
			b.icon = load(str(info["icon"]))
			b.expand_icon = true
		var name_fa := str(info.get("name_fa", iid))
		if sl in ["weapon", "armor", "shield", "accessory"]:
			var cmp := SSNEMerchantCatalog.format_item_comparison_fa(str(iid), str(SSNEPlayerState.equipped.get(sl, "")))
			b.text = "%s (×%d) | مقایسه: %s [پوشیدن]" % [name_fa, qty, cmp]
			var iid_c := str(iid)
			b.pressed.connect(func() -> void:
				if SSNEPlayerState.equip_item(iid_c):
					fb.text = "%s پوشیده شد." % name_fa
					SSNEM6GameplayHub._refresh_tab(panel, "equip", region_key)
			)
		elif sl == "consumable":
			b.text = "%s (×%d) — %s [مصرف]" % [name_fa, qty, str(info.get("desc_fa", ""))]
			var iid_c := str(iid)
			b.pressed.connect(func() -> void:
				var amt := SSNEPlayerState.use_consumable(iid_c)
				fb.text = "%s مصرف شد (+%d)." % [name_fa, amt]
				SSNEM6GameplayHub._refresh_tab(panel, "equip", region_key)
			)
		else:
			b.text = "%s (×%d) [اثر داستانی — محافظت‌شده]" % [name_fa, qty]
			b.disabled = true
		vb.add_child(b)


static func _fill_crafting_tab(vb: VBoxContainer, fb: Label, panel: PanelContainer, region_key: String) -> void:
	var prof_txt := PackedStringArray()
	for pid in SSNECraftingService.PROFESSIONS.keys():
		var pd: Dictionary = SSNEPlayerState.professions.get(pid, {"rank": 1, "xp": 0})
		prof_txt.append("%s: رتبه %d (%d XP)" % [str(SSNECraftingService.PROFESSIONS[pid]["name_fa"]), int(pd["rank"]), int(pd["xp"])])
	var plbl := Label.new()
	plbl.text = "حرفه‌ها: " + " | ".join(prof_txt)
	plbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(plbl)

	var mat_parts := PackedStringArray()
	for mid in SSNEMerchantCatalog.ITEMS.keys():
		if str(SSNEMerchantCatalog.ITEMS[mid].get("slot", "")) == "material":
			var q := int(SSNEPlayerState.inventory.get(mid, 0))
			if q > 0:
				mat_parts.append("%s: %d" % [str(SSNEMerchantCatalog.ITEMS[mid]["name_fa"]), q])
	var mlbl := Label.new()
	mlbl.text = "مواد اولیه شما: " + (" | ".join(mat_parts) if not mat_parts.is_empty() else "فعلاً ماده‌ای ندارید (از نقاط برداشت جمع کنید یا بخرید)")
	mlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(mlbl)

	for r in SSNECraftingService.RECIPES:
		var chk := SSNECraftingService.can_craft(str(r["id"]))
		var b := Button.new()
		var out_info := SSNEMerchantCatalog.get_item(str(r["output_id"]))
		if ResourceLoader.exists(str(out_info.get("icon", ""))):
			b.icon = load(str(out_info["icon"]))
			b.expand_icon = true
		b.text = "%s — %s" % [str(r["name_fa"]), str(chk["reason_fa"])]
		b.disabled = not bool(chk["ok"])
		var rid_c := str(r["id"])
		b.pressed.connect(func() -> void:
			var res := SSNECraftingService.craft_recipe(rid_c)
			fb.text = str(res["reason_fa"])
			SSNEM6GameplayHub._refresh_tab(panel, "craft", region_key)
		)
		vb.add_child(b)


static func _fill_trade_tab(vb: VBoxContainer, fb: Label, panel: PanelContainer, region_key: String) -> void:
	var wsim: Node = panel.get_tree().root.get_node_or_null("SSNEWorldSim")
	var reg_state_fa := str(wsim.call("get_region_state_fa", region_key)) if wsim != null else "پایدار"
	var trade_rep := int(SSNEPlayerState.faction_rep.get("FACTION-TRADE", 0))
	var hdr := Label.new()
	hdr.text = "سیگلوس شما: %d | وضعیت منطقه: %s | اعتبار بازرگانان: %d" % [SSNEPlayerState.siglos, reg_state_fa, trade_rep]
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(hdr)

	var buy_lbl := Label.new()
	buy_lbl.text = "کالاهای در دسترس این منطقه (قیمت متأثر از عرضه، تقاضا و امنیت):"
	vb.add_child(buy_lbl)
	for iid in SSNEMerchantCatalog.get_regional_stock_ids(region_key):
		var info: Dictionary = SSNEMerchantCatalog.get_item(str(iid))
		var price: int = SSNEMerchantCatalog.get_buy_price(str(iid), trade_rep, region_key)
		var access := SSNEFactionSimulation.can_access_faction_item(info)
		var quota_ok: bool = true if wsim == null else bool(wsim.call("can_buy_regional_quota", region_key, str(iid), 6))
		var b := Button.new()
		if ResourceLoader.exists(str(info.get("icon", ""))):
			b.icon = load(str(info["icon"]))
			b.expand_icon = true
		var tag := ""
		if not bool(access["ok"]):
			tag = " [" + str(access["reason_fa"]) + "]"
		elif not quota_ok:
			tag = " [سهمیه امروز تمام شد]"
		b.text = "خرید %s — %d سکه%s" % [str(info.get("name_fa", iid)), price, tag]
		b.disabled = (not bool(access["ok"])) or (not quota_ok) or SSNEPlayerState.siglos < price
		var iid_c: String = str(iid)
		b.pressed.connect(func() -> void:
			if SSNEPlayerState.siglos >= price:
				SSNEPlayerState.add_siglos(-price)
				SSNEPlayerState.add_item(iid_c, 1)
				if wsim != null:
					wsim.call("record_regional_purchase", region_key, iid_c)
				fb.text = "خرید انجام شد: %s (-%d سکه)" % [str(info.get("name_fa", iid_c)), price]
				SSNEM6GameplayHub._refresh_tab(panel, "trade", region_key)
		)
		vb.add_child(b)

	var sell_lbl := Label.new()
	sell_lbl.text = "فروش غنایم و کالاها (آثار داستانی محافظت شده‌اند):"
	vb.add_child(sell_lbl)
	for iid in SSNEPlayerState.inventory.keys():
		var qty := int(SSNEPlayerState.inventory[iid])
		if qty <= 0 or SSNEMerchantCatalog.is_unique_narrative_artifact(str(iid)):
			continue
		var sprice := SSNEMerchantCatalog.get_sell_price(str(iid), trade_rep, region_key)
		if sprice <= 0:
			continue
		var info := SSNEMerchantCatalog.get_item(str(iid))
		var sb := Button.new()
		sb.text = "فروش %s (×%d) — +%d سکه" % [str(info.get("name_fa", iid)), qty, sprice]
		var iid_c := str(iid)
		sb.pressed.connect(func() -> void:
			if SSNEPlayerState.remove_item(iid_c, 1):
				SSNEPlayerState.add_siglos(sprice)
				fb.text = "فروخته شد (+%d سکه)" % sprice
				SSNEM6GameplayHub._refresh_tab(panel, "trade", region_key)
		)
		vb.add_child(sb)


static func _fill_world_tab(vb: VBoxContainer, fb: Label, panel: PanelContainer, region_key: String) -> void:
	var wsim: Node = panel.get_tree().root.get_node_or_null("SSNEWorldSim")
	if wsim != null:
		var rest_btn := Button.new()
		rest_btn.text = "استراحت در کاروانسرا (گذر زمان به نوبت بعدی + بازیابی سلامت)"
		rest_btn.pressed.connect(func() -> void:
			wsim.call("advance_time_phase", 1)
			SSNEPlayerState.heal(SSNEPlayerState.max_hp)
			fb.text = "زمان به «%s» (روز %d) تغییر کرد و سلامت بازیابی شد." % [str(wsim.call("get_phase_name_fa")), int(wsim.get("day_count"))]
			SSNEM6GameplayHub._refresh_tab(panel, "world", region_key)
		)
		vb.add_child(rest_btn)

		var w_lbl := Label.new()
		w_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		w_lbl.text = "\n".join(wsim.call("format_world_status_report_fa"))
		vb.add_child(w_lbl)

		var npc_lbl := Label.new()
		npc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		npc_lbl.text = "\nروتین NPCهای این منطقه:\n" + "\n".join(wsim.call("get_npc_routines_text_fa", region_key))
		vb.add_child(npc_lbl)

	var sq_lbl := Label.new()
	sq_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sq_lbl.text = "\nزنجیره مأموریت‌های فرعی M6:\n" + "\n".join(SSNEQuestSystem.format_side_quests_report_fa())
	vb.add_child(sq_lbl)

	var fac_lbl := Label.new()
	fac_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fac_lbl.text = "\nوضعیت ۷ جناح و پیامدهای فعال:\n" + "\n".join(SSNEFactionSimulation.format_factions_report_fa())
	vb.add_child(fac_lbl)

	# M9 Atlas Maps (AST-B1-387..392), Cinematics (AST-B1-393..394), Player Layers & Prophecy Ledger
	if ResourceLoader.exists("res://scripts/world/m9_world_content.gd"):
		var m9_sc: GDScript = load("res://scripts/world/m9_world_content.gd") as GDScript
		if m9_sc != null:
			m9_sc.call("fill_atlas_and_story_tab", vb, fb)


static func _fill_online_tab(vb: VBoxContainer, fb: Label, panel: PanelContainer, region_key: String) -> void:
	var online: Node = panel.get_tree().root.get_node_or_null("SSNEOnlineClient")
	if online == null:
		var err_lbl := Label.new()
		err_lbl.text = "سرویس آنلاین بارگذاری نشده است (حالت آفلاین فعال است)."
		vb.add_child(err_lbl)
		return

	var status_lbl := Label.new()
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_lbl.text = "وضعیت اتصال: " + str(online.get("last_status_fa"))
	status_lbl.add_theme_color_override("font_color", Color(0.55, 0.95, 0.72, 1.0) if online.call("is_online_in_world") else Color(0.95, 0.85, 0.55, 1.0))
	vb.add_child(status_lbl)

	# Server URL + Health Check
	var url_hb := HBoxContainer.new()
	var url_edit := LineEdit.new()
	url_edit.text = str(online.get("server_http_url"))
	url_edit.placeholder_text = "https://your-server-url"
	url_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ping_btn := Button.new()
	ping_btn.text = "تست سرور"
	ping_btn.pressed.connect(func() -> void:
		online.call("save_safe_config", url_edit.text, "")
		online.call("check_health")
		fb.text = "درخواست بررسی سلامت سرور ارسال شد..."
	)
	url_hb.add_child(url_edit)
	url_hb.add_child(ping_btn)
	vb.add_child(url_hb)

	# Account Auth Row (never stores password on disk)
	var auth_hb := HBoxContainer.new()
	var user_edit := LineEdit.new()
	user_edit.text = str(online.get("username"))
	user_edit.placeholder_text = "نام کاربری"
	user_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pass_edit := LineEdit.new()
	pass_edit.secret = true
	pass_edit.placeholder_text = "رمز عبور (حداقل ۶ حرف)"
	pass_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auth_hb.add_child(user_edit)
	auth_hb.add_child(pass_edit)
	vb.add_child(auth_hb)

	var auth_btns := HBoxContainer.new()
	var reg_btn := Button.new()
	reg_btn.text = "ثبت‌نام آنلاین"
	reg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reg_btn.pressed.connect(func() -> void:
		online.call("save_safe_config", url_edit.text, user_edit.text)
		online.call("register_account", user_edit.text, pass_edit.text)
		fb.text = "در حال ثبت‌نام..."
	)
	var login_btn := Button.new()
	login_btn.text = "ورود به حساب"
	login_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	login_btn.pressed.connect(func() -> void:
		online.call("save_safe_config", url_edit.text, user_edit.text)
		online.call("login_account", user_edit.text, pass_edit.text)
		fb.text = "در حال ورود..."
	)
	var offline_btn := Button.new()
	offline_btn.text = "حالت آفلاین"
	offline_btn.pressed.connect(func() -> void:
		online.call("disconnect_world", true)
		fb.text = "بازگشت امن به حالت آفلاین انجام شد."
		SSNEM6GameplayHub._refresh_tab(panel, "online", region_key)
	)
	auth_btns.add_child(reg_btn)
	auth_btns.add_child(login_btn)
	auth_btns.add_child(offline_btn)
	vb.add_child(auth_btns)

	# Character creation & Safe Offline-to-Online Import
	var char_hdr := Label.new()
	char_hdr.text = "شخصیت‌های آنلاین و انتقال امن از آفلاین:"
	char_hdr.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0, 1.0))
	vb.add_child(char_hdr)

	var c_hb := HBoxContainer.new()
	var cname_edit := LineEdit.new()
	cname_edit.placeholder_text = "نام شخصیت جدید..."
	cname_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cnew_btn := Button.new()
	cnew_btn.text = "ساخت شخصیت"
	cnew_btn.pressed.connect(func() -> void:
		if cname_edit.text.strip_edges().length() >= 2:
			online.call("create_online_character", cname_edit.text, region_key)
			fb.text = "درخواست ساخت شخصیت ارسال شد..."
		else:
			fb.text = "نام شخصیت حداقل ۲ حرف باشد."
	)
	var imp_btn := Button.new()
	imp_btn.text = "انتقال سیو آفلاین"
	imp_btn.pressed.connect(func() -> void:
		online.call("import_current_offline_save")
		fb.text = "در حال انتقال سیو آفلاین (فایل محلی دست‌نخورده می‌ماند)..."
	)
	c_hb.add_child(cname_edit)
	c_hb.add_child(cnew_btn)
	c_hb.add_child(imp_btn)
	vb.add_child(c_hb)

	var chars: Variant = online.get("characters")
	if chars is Array and (chars as Array).size() > 0:
		for c in (chars as Array):
			if c is Dictionary:
				var cd: Dictionary = c
				var chb := HBoxContainer.new()
				var clbl := Label.new()
				clbl.text = "%s | سطح %d | سکه %d | منطقه: %s" % [
					str(cd.get("name", "")),
					int(cd.get("level", 1)),
					int(cd.get("siglos", 0)),
					str(cd.get("zone_id", "persis")),
				]
				clbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var enter_btn := Button.new()
				enter_btn.text = "ورود به جهان"
				var cid := str(cd.get("char_id", ""))
				enter_btn.pressed.connect(func() -> void:
					online.call("connect_world", cid)
					fb.text = "در حال اتصال به منطقه %s..." % region_key
				)
				chb.add_child(clbl)
				chb.add_child(enter_btn)
				vb.add_child(chb)

	# Party & Nearby Online Players
	if online.call("is_online_in_world"):
		var p_hdr := Label.new()
		var remotes: Variant = online.get("remote_players")
		var r_count := (remotes as Dictionary).size() if remotes is Dictionary else 0
		p_hdr.text = "بازیکنان آنلاین در این منطقه: %d | مدیریت گروه (Party):" % r_count
		vb.add_child(p_hdr)

		var pty_hb := HBoxContainer.new()
		var pcreate_btn := Button.new()
		pcreate_btn.text = "ساخت گروه"
		pcreate_btn.pressed.connect(func() -> void:
			online.call("send_party_create")
			fb.text = "درخواست ساخت گروه ارسال شد."
		)
		var pid_edit := LineEdit.new()
		pid_edit.placeholder_text = "کد گروه (PTY-...)"
		pid_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pjoin_btn := Button.new()
		pjoin_btn.text = "عضویت"
		pjoin_btn.pressed.connect(func() -> void:
			online.call("send_party_join", pid_edit.text)
		)
		var pleave_btn := Button.new()
		pleave_btn.text = "خروج از گروه"
		pleave_btn.pressed.connect(func() -> void:
			online.call("send_party_leave")
		)
		pty_hb.add_child(pcreate_btn)
		pty_hb.add_child(pid_edit)
		pty_hb.add_child(pjoin_btn)
		pty_hb.add_child(pleave_btn)
		vb.add_child(pty_hb)

		var cur_pty: Variant = online.get("current_party")
		if cur_pty is Dictionary:
			var pd: Dictionary = cur_pty
			var plbl := Label.new()
			var mems: Array = pd.get("members", []) if pd.get("members") is Array else []
			plbl.text = "گروه فعال: %s (اعضا: %d)" % [str(pd.get("party_id", "")), mems.size()]
			vb.add_child(plbl)

		# --- M8: Persistent Region State & Controlled PvP ---
		var reg_state: Variant = online.get("current_region_state")
		var pvp_mode: String = str(online.get("current_pvp_mode"))
		var opted: bool = bool(online.get("pvp_opted_in"))
		var sec_val: int = 50
		var dom_fac: String = "FACTION-ROYAL"
		if reg_state is Dictionary:
			var rsd: Dictionary = reg_state
			sec_val = int(rsd.get("security_level", 50))
			dom_fac = str(rsd.get("dominant_faction", "FACTION-ROYAL"))

		var reg_lbl := Label.new()
		reg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var mode_fa: String = "منطقه امن (PvP ممنوع)" if pvp_mode == "safe" else "منطقه مرزی (PvP با رضایت دوطرفه)"
		reg_lbl.text = "\nوضعیت پایدار منطقه: %s | امنیت: %d%% | جناح مسلط: %s" % [mode_fa, sec_val, dom_fac]
		reg_lbl.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0, 1.0))
		vb.add_child(reg_lbl)

		var pvp_hb := HBoxContainer.new()
		var pvp_toggle := Button.new()
		pvp_toggle.text = "لغو آمادگی PvP" if opted else "اعلام آمادگی PvP (دوئل)"
		pvp_toggle.pressed.connect(func() -> void:
			online.call("send_pvp_opt_in", not opted)
			fb.text = "درخواست تغییر وضعیت PvP ارسال شد."
			SSNEM6GameplayHub._refresh_tab(panel, "online", region_key)
		)
		var refresh_m8_btn := Button.new()
		refresh_m8_btn.text = "به‌روزرسانی وضعیت M8"
		refresh_m8_btn.pressed.connect(func() -> void:
			online.call("refresh_my_guild")
			SSNEM6GameplayHub._refresh_tab(panel, "online", region_key)
		)
		pvp_hb.add_child(pvp_toggle)
		pvp_hb.add_child(refresh_m8_btn)
		vb.add_child(pvp_hb)

		# Nearby players quick actions (Trade / PvP / Guild Invite)
		if remotes is Dictionary and (remotes as Dictionary).size() > 0:
			var rd_map: Dictionary = remotes
			for r_key in rd_map.keys():
				var r_val: Variant = rd_map.get(r_key)
				if r_val is Dictionary:
					var rp: Dictionary = r_val
					var r_cid: String = str(r_key)
					var r_name: String = str(rp.get("name", r_cid))
					var r_pvp: bool = bool(rp.get("pvp_opted_in", false))
					var r_hb := HBoxContainer.new()
					var r_lbl := Label.new()
					r_lbl.text = "%s (%s)" % [r_name, "آماده PvP" if r_pvp else "صلح‌جو"]
					r_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					var trd_btn := Button.new()
					trd_btn.text = "تجارت"
					trd_btn.pressed.connect(func() -> void:
						online.call("send_trade_invite", r_cid)
						fb.text = "دعوت تجارت به %s ارسال شد." % r_name
					)
					var duel_btn := Button.new()
					duel_btn.text = "حمله PvP"
					duel_btn.disabled = (pvp_mode == "safe")
					duel_btn.pressed.connect(func() -> void:
						online.call("send_pvp_attack", r_cid)
						fb.text = "درخواست حمله PvP به %s ارسال شد." % r_name
					)
					var ginv_btn := Button.new()
					ginv_btn.text = "دعوت انجمن"
					ginv_btn.pressed.connect(func() -> void:
						online.call("invite_to_guild", r_cid)
						fb.text = "دعوت انجمن به %s ارسال شد." % r_name
					)
					r_hb.add_child(r_lbl)
					r_hb.add_child(trd_btn)
					r_hb.add_child(duel_btn)
					r_hb.add_child(ginv_btn)
					vb.add_child(r_hb)

		# --- M8: Guild System (DB-backed) ---
		var g_hdr := Label.new()
		g_hdr.text = "\nانجمن (Guild):"
		g_hdr.add_theme_color_override("font_color", Color(0.95, 0.85, 0.55, 1.0))
		vb.add_child(g_hdr)

		var cur_g: Variant = online.get("current_guild")
		if cur_g is Dictionary:
			var gd: Dictionary = cur_g
			var gmems: Array = gd.get("members", []) if gd.get("members") is Array else []
			var glbl := Label.new()
			glbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			glbl.text = "انجمن فعال: [%s] %s | اعضا: %d" % [str(gd.get("tag", "")), str(gd.get("name", "")), gmems.size()]
			vb.add_child(glbl)

			var g_act_hb := HBoxContainer.new()
			var g_leave := Button.new()
			g_leave.text = "خروج از انجمن"
			g_leave.pressed.connect(func() -> void:
				online.call("leave_or_dissolve_guild", false)
				fb.text = "درخواست خروج از انجمن ارسال شد."
			)
			var g_dis := Button.new()
			g_dis.text = "انحلال انجمن (رهبر)"
			g_dis.pressed.connect(func() -> void:
				online.call("leave_or_dissolve_guild", true)
				fb.text = "درخواست انحلال انجمن ارسال شد."
			)
			g_act_hb.add_child(g_leave)
			g_act_hb.add_child(g_dis)
			vb.add_child(g_act_hb)
		else:
			var g_new_hb := HBoxContainer.new()
			var g_name_ed := LineEdit.new()
			g_name_ed.placeholder_text = "نام انجمن..."
			g_name_ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var g_tag_ed := LineEdit.new()
			g_tag_ed.placeholder_text = "تگ (۲-۵ حرف)"
			g_tag_ed.custom_minimum_size = Vector2(110, 0)
			var g_create := Button.new()
			g_create.text = "تأسیس انجمن"
			g_create.pressed.connect(func() -> void:
				online.call("create_guild", g_name_ed.text, g_tag_ed.text)
				fb.text = "درخواست تأسیس انجمن ارسال شد..."
			)
			g_new_hb.add_child(g_name_ed)
			g_new_hb.add_child(g_tag_ed)
			g_new_hb.add_child(g_create)
			vb.add_child(g_new_hb)

		var g_invs: Variant = online.get("pending_guild_invites")
		if g_invs is Array and (g_invs as Array).size() > 0:
			for inv_item in (g_invs as Array):
				if inv_item is Dictionary:
					var invd: Dictionary = inv_item
					var inv_id: String = str(invd.get("invite_id", ""))
					var ihb := HBoxContainer.new()
					var ilbl := Label.new()
					ilbl.text = "دعوت به [%s] %s" % [str(invd.get("guild_tag", "")), str(invd.get("guild_name", ""))]
					ilbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					var acc_b := Button.new()
					acc_b.text = "پذیرش"
					acc_b.pressed.connect(func() -> void:
						online.call("respond_guild_invite", inv_id, true)
					)
					var rej_b := Button.new()
					rej_b.text = "رد"
					rej_b.pressed.connect(func() -> void:
						online.call("respond_guild_invite", inv_id, false)
					)
					ihb.add_child(ilbl)
					ihb.add_child(acc_b)
					ihb.add_child(rej_b)
					vb.add_child(ihb)

		# --- M8: Atomic Player-to-Player Trade ---
		var cur_trade: Variant = online.get("current_trade")
		if cur_trade is Dictionary:
			var td: Dictionary = cur_trade
			var t_id: String = str(td.get("trade_id", ""))
			var t_status: String = str(td.get("status", ""))
			var t_ver: int = int(td.get("version", 1))
			var t_hdr := Label.new()
			t_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t_hdr.text = "\nتجارت امن (%s) | وضعیت: %s | نسخه پیشنهاد: %d" % [t_id, t_status, t_ver]
			t_hdr.add_theme_color_override("font_color", Color(0.65, 0.95, 0.78, 1.0))
			vb.add_child(t_hdr)

			var t_hb := HBoxContainer.new()
			if t_status == "pending":
				var t_acc := Button.new()
				t_acc.text = "پذیرش دعوت تجارت"
				t_acc.pressed.connect(func() -> void:
					online.call("send_trade_accept", t_id)
				)
				t_hb.add_child(t_acc)
			elif t_status == "open":
				var t_sig := LineEdit.new()
				t_sig.placeholder_text = "سیگلوس پیشنهادی"
				t_sig.custom_minimum_size = Vector2(120, 0)
				var t_off := Button.new()
				t_off.text = "ثبت پیشنهاد"
				t_off.pressed.connect(func() -> void:
					online.call("send_trade_offer", t_id, int(t_sig.text), {})
				)
				var t_cfm := Button.new()
				t_cfm.text = "تأیید نهایی"
				t_cfm.pressed.connect(func() -> void:
					online.call("send_trade_confirm", t_id, t_ver)
				)
				t_hb.add_child(t_sig)
				t_hb.add_child(t_off)
				t_hb.add_child(t_cfm)
			var t_can := Button.new()
			t_can.text = "لغو تجارت"
			t_can.pressed.connect(func() -> void:
				online.call("send_trade_cancel", t_id)
			)
			t_hb.add_child(t_can)
			vb.add_child(t_hb)

		# --- M8: Shared Regional Events ---
		var ev_hdr := Label.new()
		ev_hdr.text = "\nرویدادهای اشتراکی منطقه (Shared World Events):"
		ev_hdr.add_theme_color_override("font_color", Color(0.92, 0.78, 0.98, 1.0))
		vb.add_child(ev_hdr)

		var ev_start_hb := HBoxContainer.new()
		var ev_defs: Array = [
			["EVT-M8-CARAVAN-DEFENSE", "دفاع کاروان"],
			["EVT-M8-REDPASS-BEACON", "آتش‌به‌پا تنگه سرخ"],
			["EVT-M8-ARCHIVE-EVAC", "نجات لوح‌ها"],
		]
		for edef in ev_defs:
			var ed_arr: Array = edef
			var eid: String = str(ed_arr[0])
			var etitle: String = str(ed_arr[1])
			var eb := Button.new()
			eb.text = "شروع: " + etitle
			eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			eb.pressed.connect(func() -> void:
				online.call("send_event_start", eid)
				fb.text = "درخواست آغاز رویداد «%s» ارسال شد." % etitle
			)
			ev_start_hb.add_child(eb)
		vb.add_child(ev_start_hb)

		var act_evs: Variant = online.get("active_world_events")
		if act_evs is Array and (act_evs as Array).size() > 0:
			for ev_item in (act_evs as Array):
				if ev_item is Dictionary:
					var evd: Dictionary = ev_item
					var inst_id: String = str(evd.get("instance_id", ""))
					var ev_st: String = str(evd.get("status", "active"))
					var ehb := HBoxContainer.new()
					var elbl := Label.new()
					elbl.text = "%s (%d/%d) [%s]" % [
						str(evd.get("title_fa", inst_id)),
						int(evd.get("progress", 0)),
						int(evd.get("target_progress", 100)),
						ev_st,
					]
					elbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					if ev_st == "active":
						var cb := Button.new()
						cb.text = "مشارکت (+25)"
						cb.pressed.connect(func() -> void:
							online.call("send_event_contribute", inst_id, 25)
						)
						ehb.add_child(elbl)
						ehb.add_child(cb)
					else:
						var clb := Button.new()
						clb.text = "دریافت پاداش"
						clb.pressed.connect(func() -> void:
							online.call("send_event_claim", inst_id)
						)
						ehb.add_child(elbl)
						ehb.add_child(clb)
					vb.add_child(ehb)

		# --- M8: Multi-Channel Authorized Chat ---
		var ch_hdr := Label.new()
		ch_hdr.text = "\nچت آنلاین (منطقه / گروه / انجمن):"
		ch_hdr.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0, 1.0))
		vb.add_child(ch_hdr)

		var ch_hb := HBoxContainer.new()
		var ch_opt := OptionButton.new()
		ch_opt.add_item("منطقه", 0)
		ch_opt.add_item("گروه", 1)
		ch_opt.add_item("انجمن", 2)
		var ch_ed := LineEdit.new()
		ch_ed.placeholder_text = "پیام خود را بنویسید (حداکثر ۲۴۰ حرف)..."
		ch_ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ch_send := Button.new()
		ch_send.text = "ارسال"
		ch_send.pressed.connect(func() -> void:
			var ch_names: Array = ["region", "party", "guild"]
			var idx: int = ch_opt.selected if ch_opt.selected >= 0 else 0
			var ch_key: String = str(ch_names[idx])
			online.call("send_chat", ch_key, ch_ed.text, "")
			ch_ed.text = ""
			fb.text = "پیام به کانال %s ارسال شد." % ch_key
		)
		ch_hb.add_child(ch_opt)
		ch_hb.add_child(ch_ed)
		ch_hb.add_child(ch_send)
		vb.add_child(ch_hb)

		var clog: Variant = online.get("chat_log")
		if clog is Array and (clog as Array).size() > 0:
			var cl_arr: Array = clog
			var start_i: int = max(0, cl_arr.size() - 6)
			var lines: Array = []
			for i in range(start_i, cl_arr.size()):
				var m_val: Variant = cl_arr[i]
				if m_val is Dictionary:
					var md: Dictionary = m_val
					lines.append("[%s] %s: %s" % [str(md.get("channel", "")), str(md.get("sender_name", "")), str(md.get("message", ""))])
			var ch_log_lbl := Label.new()
			ch_log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ch_log_lbl.text = "\n".join(lines)
			vb.add_child(ch_log_lbl)
