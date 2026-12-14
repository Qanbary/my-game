extends Node2D
## Book I — Chapter 5: "King and Shadow" (LOC-REG-PERSIS, Royal Administrative Court of Persis ~490 BCE)
## Features CHR-FIC-009 (Court Scribe), QST-B1-005 (The Letter Never Written) with 3-way political choice,
## Forged Document (ITM-FIC-005), Caravan Logistics Manifest side quest, 7-Faction diplomatic matrix,
## and portals connecting West to Royal Road (LOC-RTE-ROYAL) and East to The Red Pass (LOC-FRT-REDPASS).

const MAIN_MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const ROYAL_ROAD_SCENE: String = "res://scenes/world/royal_road_waystation.tscn"
const RED_PASS_SCENE: String = "res://scenes/world/red_pass_frontier.tscn"
const SELF_SCENE: String = "res://scenes/world/persis_royal_court.tscn"
const JOYSTICK_SCENE: PackedScene = preload("res://ui/controls/virtual_joystick.tscn")

const WORLD_RECT := Rect2(0.0, 0.0, 2300.0, 1500.0)
const WALL_T: float = 48.0

@onready var ground_layer: Node2D = $GroundLayer
@onready var ysort_world: Node2D = $YSortWorld
@onready var player: SSNEPlayerController = $YSortWorld/Player
@onready var ortho_camera: SSNEOrthoCamera2D = $OrthoCamera2D

var _hud: CanvasLayer
var _joystick: SSNEVirtualJoystick
var _hp_bar: ProgressBar
var _stam_bar: ProgressBar
var _stats_lbl: Label
var _quest_lbl: Label
var _combat_lbl: Label
var _btn_interact: Button

var _dlg_panel: PanelContainer
var _dlg_speaker: Label
var _dlg_body: Label
var _dlg_reward: Label
var _dlg_choices_box: VBoxContainer

var _journal_panel: PanelContainer
var _journal_text: RichTextLabel
var _icon_row: HBoxContainer


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	SSNEPlayerState.current_scene_path = SELF_SCENE
	player.global_position = SSNEPlayerState.last_player_pos
	player.respawn_position = Vector2(240, 860)
	ortho_camera.set_world_bounds(WORLD_RECT)
	ortho_camera.set_target(player)
	if SSNEAudio != null:
		SSNEAudio.start_ambient("settlement")

	_build_environment()
	_spawn_court_architecture()
	_spawn_npcs_clues_and_portals()
	_build_gameplay_hud()

	player.nearby_interactable_changed.connect(_on_nearby_interactable_changed)
	player.combat_feedback.connect(_on_combat_feedback)
	SSNEPlayerState.stats_changed.connect(_refresh_hud_stats)
	SSNEQuestSystem.quest_updated.connect(func(_q: String, _s: String) -> void: _refresh_quest_banner())
	_refresh_hud_stats()
	_refresh_quest_banner()
	SSNEDiagnostics.log_info("Book1Ch5", "Persis Royal Court (LOC-REG-PERSIS) live and playable")
	SSNEM5WorldEnhancer.enhance_scene(self, "royal_court", player)

func _build_environment() -> void:
	var tile_tex: Texture2D = load("res://assets/environments/env_court_floor_tile.png")
	var ground := TextureRect.new()
	ground.texture = tile_tex
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground.stretch_mode = TextureRect.STRETCH_TILE
	ground.position = WORLD_RECT.position
	ground.size = WORLD_RECT.size
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(ground)

	# Ceremonial Apadana stone runner [FACT-grounded Achaemenid courtyard layout]
	var runner := ColorRect.new()
	runner.color = Color(0.22, 0.34, 0.56, 0.32)
	runner.position = Vector2(80, 790)
	runner.size = Vector2(2140, 140)
	runner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(runner)

	# Northern Archive Wing floor carpet
	var archive_wing := ColorRect.new()
	archive_wing.color = Color(0.55, 0.42, 0.24, 0.36)
	archive_wing.position = Vector2(860, 260)
	archive_wing.size = Vector2(620, 420)
	archive_wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(archive_wing)

	_add_wall(Rect2(0, 0, WORLD_RECT.size.x, WALL_T))
	_add_wall(Rect2(0, WORLD_RECT.size.y - WALL_T, WORLD_RECT.size.x, WALL_T))
	_add_wall(Rect2(0, 0, WALL_T, WORLD_RECT.size.y))
	_add_wall(Rect2(WORLD_RECT.size.x - WALL_T, 0, WALL_T, WORLD_RECT.size.y))


func _add_wall(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.position + rect.size * 0.5
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	add_child(body)

	var vis := ColorRect.new()
	vis.color = Color(0.24, 0.21, 0.17, 1.0)
	vis.position = rect.position
	vis.size = rect.size
	vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(vis)


func _spawn_court_architecture() -> void:
	var arch_tex: Texture2D = load("res://assets/environments/env_court_archway.png")
	var col_tex: Texture2D = load("res://assets/environments/env_court_bull_column.png")
	var desk_tex: Texture2D = load("res://assets/environments/env_court_scribe_desk.png")

	# Lapis-and-gold ceremonial archways framing the hall
	_spawn_ysort_prop(Vector2(1170, 250), arch_tex, Vector2(1.30, 1.30), Vector2(0, -82), Vector2(210, 52))
	_spawn_ysort_prop(Vector2(480, 620), arch_tex, Vector2(1.10, 1.10), Vector2(0, -78), Vector2(180, 48))
	_spawn_ysort_prop(Vector2(1840, 620), arch_tex, Vector2(1.10, 1.10), Vector2(0, -78), Vector2(180, 48))

	# Fluted bull-capital Apadana columns
	for cpos in [
		Vector2(660, 480), Vector2(660, 1080),
		Vector2(1020, 620), Vector2(1320, 620),
		Vector2(1640, 480), Vector2(1640, 1080),
	]:
		_spawn_ysort_prop(cpos, col_tex, Vector2(1.05, 1.05), Vector2(0, -76), Vector2(44, 28))

	# Administrative scribe desks
	_spawn_ysort_prop(Vector2(960, 420), desk_tex, Vector2(1.10, 1.10), Vector2(0, -52), Vector2(120, 44))
	_spawn_ysort_prop(Vector2(1380, 420), desk_tex, Vector2(1.10, 1.10), Vector2(0, -52), Vector2(120, 44))
	_spawn_ysort_prop(Vector2(1170, 1140), desk_tex, Vector2(1.10, 1.10), Vector2(0, -52), Vector2(120, 44))


func _spawn_ysort_prop(pos: Vector2, tex: Texture2D, scl: Vector2, off: Vector2, col_sz: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = pos
	var col := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = col_sz
	col.shape = box
	col.position = Vector2(0, -col_sz.y * 0.35)
	body.add_child(col)

	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = scl
	spr.offset = off
	body.add_child(spr)
	ysort_world.add_child(body)


func _spawn_npcs_clues_and_portals() -> void:
	# 1. CHR-FIC-009 (Court Scribe) — Real PNG AST-B1-010
	_spawn_npc(
		Vector2(860, 740),
		load("res://assets/characters/chr_court_scribe_ast_b1_010.png"),
		"کاتب دیوان پارس (CHR-FIC-009)",
		"court_scribe"
	)

	# 2. Forged Document Desk (ITM-FIC-005) — Real PNG AST-B1-084
	_spawn_object(
		Vector2(1170, 390),
		load("res://assets/items/itm_forged_document_ast_b1_084.png"),
		"میز اسناد: سند جعلی (ITM-FIC-005)",
		"forged_document"
	)

	# 3. Caravan Logistics Manifest (Side Quest / FACTION-TRADE & FACTION-NOMAD intel)
	_spawn_object(
		Vector2(1170, 1080),
		load("res://assets/items/itm_clue_ledger_ast_b1_081.png"),
		"دفتر تدارکات کاروان مرزی",
		"caravan_manifest"
	)

	# 4. Sealed Royal Archive Pillar (Faction Clearance Check)
	_spawn_object(
		Vector2(1520, 740),
		load("res://assets/items/itm_inscription_copy_ast_b1_082.png"),
		"بایگانی مهرشده دیوان (دسترسی جناحی)",
		"sealed_archive"
	)

	# 5. West Portal -> Royal Road Waystation (LOC-RTE-ROYAL)
	_spawn_portal(Vector2(130, 860), "بازگشت به ایستگاه راه شاهی (غرب)", "portal_royal_road", Color(0.55, 0.85, 0.96, 1.0))

	# 6. East Portal -> The Red Pass Frontier (LOC-FRT-REDPASS)
	_spawn_portal(Vector2(2150, 860), "اعزام به گذرگاه سرخ (شرق — فصل ۶)", "portal_red_pass", Color(0.98, 0.45, 0.30, 1.0))


func _spawn_npc(pos: Vector2, tex: Texture2D, label_text: String, action_key: String) -> void:
	var body := StaticBody2D.new()
	body.position = pos
	var col := CollisionShape2D.new()
	var c := CapsuleShape2D.new()
	c.radius = 14.0
	c.height = 24.0
	col.shape = c
	col.rotation = PI * 0.5
	body.add_child(col)

	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(0.66, 0.66)
	spr.offset = Vector2(0, -56)
	body.add_child(spr)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.98, 0.89, 0.58, 1.0))
	lbl.position = Vector2(-92, -98)
	lbl.size = Vector2(184, 20)
	body.add_child(lbl)

	body.add_child(_make_interact_area(action_key, label_text))
	ysort_world.add_child(body)


func _spawn_object(pos: Vector2, tex: Texture2D, label_text: String, action_key: String) -> void:
	var holder := Node2D.new()
	holder.position = pos
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(0.92, 0.92)
	spr.offset = Vector2(0, -18)
	holder.add_child(spr)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.75, 0.94, 0.98, 1.0))
	lbl.position = Vector2(-95, -58)
	lbl.size = Vector2(190, 18)
	holder.add_child(lbl)

	holder.add_child(_make_interact_area(action_key, label_text))
	ysort_world.add_child(holder)


func _spawn_portal(pos: Vector2, label_text: String, action_key: String, tint: Color) -> void:
	var holder := Node2D.new()
	holder.position = pos
	var marker := ColorRect.new()
	marker.size = Vector2(76, 36)
	marker.position = Vector2(-38, -18)
	marker.color = Color(tint.r, tint.g, tint.b, 0.38)
	holder.add_child(marker)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", tint)
	lbl.position = Vector2(-105, -48)
	lbl.size = Vector2(210, 22)
	holder.add_child(lbl)

	holder.add_child(_make_interact_area(action_key, label_text))
	ysort_world.add_child(holder)


func _make_interact_area(action_key: String, label_text: String) -> Area2D:
	var area := SSNEWorldInteractable.new()
	area.display_name_fa = label_text
	area.canonical_id = action_key
	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 64.0
	col.shape = c
	area.add_child(col)
	return area


func _build_gameplay_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 20
	add_child(_hud)

	var hud_bg := ColorRect.new()
	hud_bg.color = Color(0.07, 0.05, 0.04, 0.78)
	hud_bg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_bg.offset_bottom = 186
	hud_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(hud_bg)

	var top := MarginContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.add_theme_constant_override("margin_left", 14)
	top.add_theme_constant_override("margin_right", 14)
	top.add_theme_constant_override("margin_top", 40)
	_hud.add_child(top)

	var top_vbox := VBoxContainer.new()
	top_vbox.add_theme_constant_override("separation", 6)
	top.add_child(top_vbox)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	top_vbox.add_child(row1)

	var bars := VBoxContainer.new()
	bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars.add_theme_constant_override("separation", 4)
	row1.add_child(bars)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(0, 18)
	_hp_bar.show_percentage = false
	bars.add_child(_hp_bar)

	_stam_bar = ProgressBar.new()
	_stam_bar.custom_minimum_size = Vector2(0, 12)
	_stam_bar.show_percentage = false
	bars.add_child(_stam_bar)

	_stats_lbl = Label.new()
	_stats_lbl.add_theme_font_size_override("font_size", 13)
	bars.add_child(_stats_lbl)

	var btn_journal := _make_hud_btn("دفترچه", 92, 48)
	btn_journal.pressed.connect(_open_journal)
	row1.add_child(btn_journal)

	var btn_save := _make_hud_btn("ذخیره", 78, 48)
	btn_save.pressed.connect(_on_save_pressed)
	row1.add_child(btn_save)

	var btn_menu := _make_hud_btn("منو", 70, 48)
	btn_menu.pressed.connect(_on_menu_pressed)
	row1.add_child(btn_menu)

	_quest_lbl = Label.new()
	_quest_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quest_lbl.add_theme_font_size_override("font_size", 15)
	_quest_lbl.add_theme_color_override("font_color", Color(0.98, 0.87, 0.52, 1.0))
	top_vbox.add_child(_quest_lbl)

	_combat_lbl = Label.new()
	_combat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combat_lbl.add_theme_font_size_override("font_size", 14)
	_combat_lbl.add_theme_color_override("font_color", Color(0.76, 0.92, 0.98, 1.0))
	_combat_lbl.text = "منطقه: دیوان اداری پارس (LOC-REG-PERSIS — فصل ۵: شاه و سایه)"
	top_vbox.add_child(_combat_lbl)

	_joystick = JOYSTICK_SCENE.instantiate() as SSNEVirtualJoystick
	_joystick.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick.offset_left = 22
	_joystick.offset_bottom = -34
	_joystick.offset_right = 212
	_joystick.offset_top = -224
	_joystick.direction_changed.connect(func(_r: Vector2, s8: Vector2, st: float) -> void: player.set_touch_input(s8, st))
	_hud.add_child(_joystick)

	var cluster := GridContainer.new()
	cluster.columns = 2
	cluster.add_theme_constant_override("h_separation", 10)
	cluster.add_theme_constant_override("v_separation", 10)
	cluster.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cluster.offset_left = -250
	cluster.offset_right = -20
	cluster.offset_top = -196
	cluster.offset_bottom = -36
	_hud.add_child(cluster)

	var btn_melee := _make_hud_btn("ضربه", 108, 70)
	btn_melee.pressed.connect(func() -> void: player.perform_melee_attack())
	cluster.add_child(btn_melee)

	var btn_ranged := _make_hud_btn("فلاخن", 108, 70)
	btn_ranged.pressed.connect(func() -> void: player.perform_ranged_attack())
	cluster.add_child(btn_ranged)

	var btn_ability := _make_hud_btn("مهارت", 108, 70)
	btn_ability.pressed.connect(func() -> void: player.perform_context_ability())
	cluster.add_child(btn_ability)

	_btn_interact = _make_hud_btn("تعامل", 108, 70)
	_btn_interact.disabled = true
	_btn_interact.pressed.connect(_on_interact_pressed)
	cluster.add_child(_btn_interact)

	_build_dialogue_panel()
	_build_journal_panel()


func _make_hud_btn(txt: String, w: int, h: int) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", 16)
	return b


func _build_dialogue_panel() -> void:
	_dlg_panel = PanelContainer.new()
	_dlg_panel.visible = false
	_dlg_panel.set_anchors_preset(Control.PRESET_CENTER)
	_dlg_panel.offset_left = -334
	_dlg_panel.offset_right = 334
	_dlg_panel.offset_top = -245
	_dlg_panel.offset_bottom = 245
	_hud.add_child(_dlg_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 9)
	_dlg_panel.add_child(vbox)

	_dlg_speaker = Label.new()
	_dlg_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dlg_speaker.add_theme_font_size_override("font_size", 21)
	_dlg_speaker.add_theme_color_override("font_color", Color(0.98, 0.86, 0.50, 1.0))
	vbox.add_child(_dlg_speaker)

	_dlg_body = Label.new()
	_dlg_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dlg_body.add_theme_font_size_override("font_size", 16)
	vbox.add_child(_dlg_body)

	_dlg_reward = Label.new()
	_dlg_reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dlg_reward.add_theme_font_size_override("font_size", 14)
	_dlg_reward.add_theme_color_override("font_color", Color(0.68, 0.94, 0.72, 1.0))
	vbox.add_child(_dlg_reward)

	_dlg_choices_box = VBoxContainer.new()
	_dlg_choices_box.add_theme_constant_override("separation", 8)
	vbox.add_child(_dlg_choices_box)

	var close_btn := _make_hud_btn("ادامه", 0, 50)
	close_btn.pressed.connect(func() -> void: _dlg_panel.visible = false)
	vbox.add_child(close_btn)


func _build_journal_panel() -> void:
	_journal_panel = PanelContainer.new()
	_journal_panel.visible = false
	_journal_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_journal_panel.offset_left = 20
	_journal_panel.offset_right = -20
	_journal_panel.offset_top = 64
	_journal_panel.offset_bottom = -48
	_hud.add_child(_journal_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_journal_panel.add_child(vbox)

	var title := Label.new()
	title.text = "دفترچه کتاب اول — دیپلماسی ۷ جناح و مأموریت‌ها"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	vbox.add_child(title)

	_icon_row = HBoxContainer.new()
	_icon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_icon_row.add_theme_constant_override("separation", 12)
	vbox.add_child(_icon_row)

	_journal_text = RichTextLabel.new()
	_journal_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_journal_text.bbcode_enabled = false
	_journal_text.add_theme_font_size_override("normal_font_size", 15)
	vbox.add_child(_journal_text)

	var close_btn := _make_hud_btn("بستن", 0, 52)
	close_btn.pressed.connect(func() -> void: _journal_panel.visible = false)
	vbox.add_child(close_btn)


func _open_journal() -> void:
	for c in _icon_row.get_children():
		c.queue_free()
	var icon_map := {
		"ITM-FIC-001": "res://assets/items/itm_black_stone_ast_b1_080.png",
		"ITM-FIC-002": "res://assets/items/itm_clue_ledger_ast_b1_081.png",
		"ITM-FIC-003": "res://assets/items/itm_inscription_copy_ast_b1_082.png",
		"ITM-FIC-004": "res://assets/items/itm_coded_message_ast_b1_083.png",
		"ITM-FIC-005": "res://assets/items/itm_forged_document_ast_b1_084.png",
	}
	for iid in SSNEPlayerState.inventory.keys():
		if icon_map.has(iid):
			var tr := TextureRect.new()
			tr.texture = load(icon_map[iid])
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.custom_minimum_size = Vector2(48, 48)
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_icon_row.add_child(tr)

	var lines := PackedStringArray()
	lines.append("=== وضعیت و تجهیزات ===")
	lines.append("سطح: %d | سلامت: %d/%d | ضربه نزدیک: %d | دوربرد: %d | سکه: %d" % [
		SSNEPlayerState.level, SSNEPlayerState.hp, SSNEPlayerState.max_hp,
		SSNEPlayerState.get_effective_melee_damage(), SSNEPlayerState.get_effective_ranged_damage(),
		SSNEPlayerState.siglos
	])
	lines.append("سلاح مجهز: %s | زره مجهز: %s" % [
		str(SSNEPlayerState.equipped.get("weapon", "پیش‌فرض")),
		str(SSNEPlayerState.equipped.get("armor", "پیش‌فرض"))
	])
	lines.append("")
	lines.append("=== روابط و سطح دسترسی ۷ جناح ===")
	for fline in SSNEFactionSimulation.format_factions_report_fa():
		lines.append(fline)
	lines.append("دسترسی بایگانی شاهی: %s | پشتیبانی دیده‌بان کوچ‌رو: %s" % [
		"فعال" if SSNEFactionSimulation.has_royal_archive_clearance() else "قفل",
		"فعال" if SSNEFactionSimulation.has_nomad_scout_intel() else "قفل"
	])
	lines.append("")
	lines.append("=== ۸ فصل کتاب اول ===")
	for ch in SSNEQuestSystem.get_chapters():
		lines.append("- %s (%s) [%s]" % [str(ch.get("title_fa", "")), str(ch.get("era", "")), str(ch.get("playable_status", ""))])
	_journal_text.text = "\n".join(lines)
	_journal_panel.visible = true


func _on_nearby_interactable_changed(interactable: Node) -> void:
	_btn_interact.disabled = (interactable == null or not is_instance_valid(interactable))


func _on_interact_pressed() -> void:
	var res := player.trigger_interact()
	if res.is_empty():
		return
	var key := str(res.get("canonical_id", ""))
	if key == "portal_royal_road":
		SSNEPlayerState.set_region_transition(ROYAL_ROAD_SCENE, Vector2(2160, 860))
		SSNEPlayerState.save_game(Vector2(2160, 860), ROYAL_ROAD_SCENE)
		SSNESceneFlow.change_scene(ROYAL_ROAD_SCENE)
		return
	if key == "portal_red_pass":
		SSNEPlayerState.set_region_transition(RED_PASS_SCENE, Vector2(240, 860))
		SSNEPlayerState.save_game(Vector2(240, 860), RED_PASS_SCENE)
		SSNESceneFlow.change_scene(RED_PASS_SCENE)
		return

	var dlg: Dictionary = {}
	if key == "court_scribe":
		dlg = SSNEQuestSystem.on_talk_court_scribe()
	elif key == "forged_document":
		dlg = SSNEQuestSystem.on_inspect_forged_document()
	elif key == "caravan_manifest":
		dlg = SSNEQuestSystem.on_inspect_caravan_manifest()
	elif key == "sealed_archive":
		dlg = _inspect_sealed_archive()
	_show_dialogue(dlg)


func _inspect_sealed_archive() -> Dictionary:
	if SSNEFactionSimulation.has_royal_archive_clearance():
		if not SSNEQuestSystem.objectives.get("q5_checked_sealed_ledger", false):
			SSNEQuestSystem.objectives["q5_checked_sealed_ledger"] = true
			SSNEPlayerState.add_xp(55)
			SSNEPlayerState.add_siglos(25)
			if SSNEAudio != null:
				SSNEAudio.play_sfx("seal_stamp")
		return {
			"speaker": "بایگانی مهرشده دیوان (دسترسی مجاز)",
			"text": "با اعتبار شاهی یا بایگانی، قفسه مهرشده گشوده شد [FICTION]. یادداشتی کوتاه نشان می‌دهد که هر هفت مهر در دوره‌هایی از بحران مرزی جابه‌جا شده‌اند، اما هیچ نامی از «بی‌نام» در بایگانی باقی نمانده است.",
			"reward_note": "دسترسی ویژه بایگانی: +۵۵ XP | +۲۵ سکه | سرنخ تاریخی-داستانی ثبت شد."
		}
	return {
		"speaker": "بایگانی مهرشده دیوان (قفل)",
		"text": "مأمور بایگانی اجازه ورود نمی‌دهد [FICTION]. برای گشودن این بخش باید اعتبار شما نزد نهادهای شاهی (حداقل ۱۵) یا کاتبان و بایگانی (حداقل ۲۰) باشد.",
		"reward_note": "نیاز به اعتبار شاهی ≥ ۱۵ یا بایگانی ≥ ۲۰ — وضعیت را در دفترچه ببینید."
	}


func _show_dialogue(dlg: Dictionary) -> void:
	if dlg.is_empty():
		return
	_dlg_speaker.text = str(dlg.get("speaker", ""))
	_dlg_body.text = str(dlg.get("text", ""))
	_dlg_reward.text = str(dlg.get("reward_note", ""))
	for c in _dlg_choices_box.get_children():
		c.queue_free()
	var choices: Array = dlg.get("choices", [])
	for ch in choices:
		var cid := str(ch.get("id", ""))
		var btn := _make_hud_btn(str(ch.get("label", "")), 0, 48)
		btn.pressed.connect(func() -> void:
			var res_dlg := SSNEQuestSystem.resolve_q5_choice(cid)
			_show_dialogue(res_dlg)
		)
		_dlg_choices_box.add_child(btn)
	_dlg_panel.visible = true


func _refresh_hud_stats() -> void:
	if _hp_bar != null:
		_hp_bar.max_value = SSNEPlayerState.max_hp
		_hp_bar.value = SSNEPlayerState.hp
	if _stam_bar != null:
		_stam_bar.max_value = SSNEPlayerState.max_stamina
		_stam_bar.value = SSNEPlayerState.stamina
	if _stats_lbl != null:
		_stats_lbl.text = "سطح %d | HP %d/%d | ATK %d | سکه %d" % [
			SSNEPlayerState.level, SSNEPlayerState.hp, SSNEPlayerState.max_hp,
			SSNEPlayerState.get_effective_melee_damage(), SSNEPlayerState.siglos
		]


func _refresh_quest_banner() -> void:
	if _quest_lbl != null:
		_quest_lbl.text = SSNEQuestSystem.get_active_objective_text_fa()


func _on_combat_feedback(txt: String) -> void:
	if _combat_lbl != null:
		_combat_lbl.text = txt


func _on_save_pressed() -> void:
	var ok := SSNEPlayerState.save_game(player.global_position, SELF_SCENE)
	_combat_lbl.text = "پیشرفت در دیوان اداری پارس ذخیره شد" if ok else "خطا در ذخیره"


func _on_menu_pressed() -> void:
	SSNEPlayerState.save_game(player.global_position, SELF_SCENE)
	if _joystick != null:
		_joystick.reset()
	SSNESceneFlow.change_scene(MAIN_MENU_SCENE)
