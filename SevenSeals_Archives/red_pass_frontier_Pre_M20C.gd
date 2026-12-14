extends Node2D
## Book I — Chapter 6: "Blood at the Frontier" (LOC-FRT-REDPASS, The Red Pass Frontier ~490 BCE)
## Features persistent Red Pass World Event, CHR-FIC-011 (Frontier Guard Commander),
## Tactical Objectives (2 Signal Beacons + Supply Cache), Coordinated Frontier Enemy Packs
## (2x ENY-FIC-002 Unmarked Riders + 3x ENY-FIC-005 Frontier Hostiles), and West Portal -> Royal Court.

const MAIN_MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const ROYAL_COURT_SCENE: String = "res://scenes/world/persis_royal_court.tscn"
const WEST_WATCH_SCENE: String = "res://scenes/world/west_frontier_watchpost.tscn"
const SELF_SCENE: String = "res://scenes/world/red_pass_frontier.tscn"
const JOYSTICK_SCENE: PackedScene = preload("res://ui/controls/virtual_joystick.tscn")
const RAIDER_SCENE: PackedScene = preload("res://scenes/enemies/frontier_raider.tscn")

const WORLD_RECT := Rect2(0.0, 0.0, 2500.0, 1600.0)
const WALL_T: float = 52.0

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
var _event_lbl: Label
var _combat_lbl: Label
var _btn_interact: Button

var _dlg_panel: PanelContainer
var _dlg_speaker: Label
var _dlg_body: Label
var _dlg_reward: Label

var _journal_panel: PanelContainer
var _journal_text: RichTextLabel
var _icon_row: HBoxContainer

var _beacon_glow_west: ColorRect
var _beacon_glow_east: ColorRect


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	SSNEPlayerState.current_scene_path = SELF_SCENE
	player.global_position = SSNEPlayerState.last_player_pos
	player.respawn_position = Vector2(260, 860)
	ortho_camera.set_world_bounds(WORLD_RECT)
	ortho_camera.set_target(player)
	if SSNEAudio != null:
		SSNEAudio.start_ambient("red_pass")
		if str(SSNEQuestSystem.objectives.get("red_pass_event_state", "UNDER_RAID")) != "SECURED":
			SSNEAudio.play_sfx("war_horn")

	_build_environment()
	_spawn_frontier_defenses()
	_spawn_npcs_objectives_and_portals()
	_spawn_frontier_raider_packs()
	_build_gameplay_hud()

	player.nearby_interactable_changed.connect(_on_nearby_interactable_changed)
	player.combat_feedback.connect(_on_combat_feedback)
	SSNEPlayerState.stats_changed.connect(_refresh_hud_stats)
	SSNEQuestSystem.quest_updated.connect(func(_q: String, _s: String) -> void: _refresh_quest_and_event_ui())
	SSNEQuestSystem.world_event_updated.connect(func(_e: String, _st: String) -> void: _refresh_quest_and_event_ui())
	_refresh_hud_stats()
	_refresh_quest_and_event_ui()
	SSNEDiagnostics.log_info("Book1Ch6", "The Red Pass Frontier (LOC-FRT-REDPASS) live and playable")
	SSNEM5WorldEnhancer.enhance_scene(self, "red_pass", player)

func _build_environment() -> void:
	var tile_tex: Texture2D = load("res://assets/environments/env_redpass_ground_tile.png")
	var ground := TextureRect.new()
	ground.texture = tile_tex
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground.stretch_mode = TextureRect.STRETCH_TILE
	ground.position = WORLD_RECT.position
	ground.size = WORLD_RECT.size
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(ground)

	# Narrow Red Canyon military pass
	var pass_road := ColorRect.new()
	pass_road.color = Color(0.56, 0.28, 0.20, 0.45)
	pass_road.position = Vector2(70, 760)
	pass_road.size = Vector2(2360, 210)
	pass_road.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(pass_road)

	# Northern & Southern rocky cliff ledges
	var north_ridge := ColorRect.new()
	north_ridge.color = Color(0.32, 0.14, 0.10, 0.55)
	north_ridge.position = Vector2(60, 60)
	north_ridge.size = Vector2(2380, 140)
	north_ridge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(north_ridge)

	var south_ridge := ColorRect.new()
	south_ridge.color = Color(0.32, 0.14, 0.10, 0.55)
	south_ridge.position = Vector2(60, 1400)
	south_ridge.size = Vector2(2380, 140)
	south_ridge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(south_ridge)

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
	vis.color = Color(0.26, 0.11, 0.09, 1.0)
	vis.position = rect.position
	vis.size = rect.size
	vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(vis)


func _spawn_frontier_defenses() -> void:
	var tower_tex: Texture2D = load("res://assets/environments/env_redpass_watchtower.png")
	var bar_tex: Texture2D = load("res://assets/environments/env_redpass_barricade.png")

	# Mudbrick frontier watchtowers guarding the pass
	_spawn_ysort_prop(Vector2(560, 560), tower_tex, Vector2(1.25, 1.25), Vector2(0, -88), Vector2(128, 56))
	_spawn_ysort_prop(Vector2(1820, 540), tower_tex, Vector2(1.25, 1.25), Vector2(0, -88), Vector2(128, 56))
	_spawn_ysort_prop(Vector2(1280, 1260), tower_tex, Vector2(1.18, 1.18), Vector2(0, -84), Vector2(120, 52))

	# Wooden spike defensive barricades creating tactical chokepoints
	for bpos in [
		Vector2(820, 720), Vector2(820, 1020),
		Vector2(1420, 680), Vector2(1420, 1040),
		Vector2(2040, 860),
	]:
		_spawn_ysort_prop(bpos, bar_tex, Vector2(1.05, 1.05), Vector2(0, -42), Vector2(104, 34))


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


func _spawn_npcs_objectives_and_portals() -> void:
	# 1. CHR-FIC-011 (Frontier Guard Commander) — Real PNG AST-B1-012
	_spawn_npc(
		Vector2(520, 740),
		load("res://assets/characters/chr_frontier_guard_ast_b1_012.png"),
		"فرمانده دژ گذرگاه سرخ (CHR-FIC-011)",
		"frontier_commander"
	)

	# 2. West Signal Beacon (Tactical Objective 1)
	_beacon_glow_west = _spawn_beacon(
		Vector2(980, 480),
		"مشعل هشدار غربی (روشن کردن)",
		"beacon_west",
		bool(SSNEQuestSystem.objectives.get("q6_beacon_west_lit", false))
	)

	# 3. East Signal Beacon (Tactical Objective 2)
	_beacon_glow_east = _spawn_beacon(
		Vector2(1980, 520),
		"مشعل هشدار شرقی (روشن کردن)",
		"beacon_east",
		bool(SSNEQuestSystem.objectives.get("q6_beacon_east_lit", false))
	)

	# 4. Frontier Supply Cache (Tactical Objective 3)
	_spawn_object(
		Vector2(1320, 1140),
		load("res://assets/items/eqp_melee_set_ast_b1_086.png"),
		"انبار تدارکات مرزی (ایمن‌سازی)",
		"supply_cache"
	)

	# 5. West Portal -> Persis Royal Court (LOC-REG-PERSIS)
	_spawn_portal(Vector2(130, 860), "بازگشت به دیوان اداری پارس (غرب)", "portal_royal_court", Color(0.55, 0.85, 0.96, 1.0))

	# 6. East Portal -> Western Frontier Watchpost (Chapter 7: The Man from the West)
	_spawn_portal(Vector2(2360, 860), "سفر به دیده‌بانی غرب (شرق — فصل ۷)", "portal_west_watch", Color(0.96, 0.78, 0.34, 1.0))


func _spawn_beacon(pos: Vector2, label_text: String, action_key: String, is_lit: bool) -> ColorRect:
	var holder := Node2D.new()
	holder.position = pos

	var spr := Sprite2D.new()
	spr.texture = load("res://assets/environments/env_redpass_beacon.png")
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(1.05, 1.05)
	spr.offset = Vector2(0, -46)
	holder.add_child(spr)

	var glow := ColorRect.new()
	glow.size = Vector2(34, 34)
	glow.position = Vector2(-17, -76)
	glow.color = Color(1.0, 0.58, 0.14, 0.78)
	glow.visible = is_lit
	holder.add_child(glow)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.42, 1.0))
	lbl.position = Vector2(-95, -104)
	lbl.size = Vector2(190, 20)
	holder.add_child(lbl)

	holder.add_child(_make_interact_area(action_key, label_text))
	ysort_world.add_child(holder)
	return glow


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
	lbl.position = Vector2(-96, -98)
	lbl.size = Vector2(192, 20)
	body.add_child(lbl)

	body.add_child(_make_interact_area(action_key, label_text))
	ysort_world.add_child(body)


func _spawn_object(pos: Vector2, tex: Texture2D, label_text: String, action_key: String) -> void:
	var holder := Node2D.new()
	holder.position = pos
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(0.95, 0.95)
	spr.offset = Vector2(0, -18)
	holder.add_child(spr)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.78, 0.96, 0.78, 1.0))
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
	c.radius = 66.0
	col.shape = c
	area.add_child(col)
	return area


func _spawn_frontier_raider_packs() -> void:
	if str(SSNEQuestSystem.objectives.get("red_pass_event_state", "UNDER_RAID")) == "SECURED":
		return
	# Coordinated Pack 1 (Central Pass): 1 Unmarked Rider + 2 Frontier Hostiles
	_spawn_raider(Vector2(1140, 760), true)
	_spawn_raider(Vector2(1080, 920), false)
	_spawn_raider(Vector2(1260, 860), false)

	# Coordinated Pack 2 (Eastern Pass): 1 Unmarked Rider + 1 Frontier Hostile
	_spawn_raider(Vector2(1840, 820), true)
	_spawn_raider(Vector2(1740, 960), false)


func _spawn_raider(pos: Vector2, is_rider_unit: bool) -> void:
	var unit := RAIDER_SCENE.instantiate() as SSNEFrontierRaiderAI
	unit.is_rider = is_rider_unit
	unit.position = pos
	ysort_world.add_child(unit)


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

	# Persistent World Event Banner with real emblem AST-B1-365
	var event_row := HBoxContainer.new()
	event_row.alignment = BoxContainer.ALIGNMENT_CENTER
	event_row.add_theme_constant_override("separation", 8)
	top_vbox.add_child(event_row)

	var emblem := TextureRect.new()
	emblem.texture = load("res://assets/ui/ui_world_event_emblem_ast_b1_365.png")
	emblem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	emblem.custom_minimum_size = Vector2(36, 36)
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	event_row.add_child(emblem)

	_event_lbl = Label.new()
	_event_lbl.add_theme_font_size_override("font_size", 14)
	_event_lbl.add_theme_color_override("font_color", Color(1.0, 0.56, 0.34, 1.0))
	event_row.add_child(_event_lbl)

	_quest_lbl = Label.new()
	_quest_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quest_lbl.add_theme_font_size_override("font_size", 15)
	_quest_lbl.add_theme_color_override("font_color", Color(0.98, 0.87, 0.52, 1.0))
	top_vbox.add_child(_quest_lbl)

	_combat_lbl = Label.new()
	_combat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combat_lbl.add_theme_font_size_override("font_size", 14)
	_combat_lbl.add_theme_color_override("font_color", Color(0.96, 0.82, 0.72, 1.0))
	_combat_lbl.text = "منطقه: گذرگاه سرخ (LOC-FRT-REDPASS — فصل ۶: خون در مرز)"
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
	_dlg_panel.offset_left = -330
	_dlg_panel.offset_right = 330
	_dlg_panel.offset_top = -200
	_dlg_panel.offset_bottom = 200
	_hud.add_child(_dlg_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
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
	title.text = "دفترچه کتاب اول — رویداد جهانی گذرگاه سرخ و ۷ جناح"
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
	var ev_state := str(SSNEQuestSystem.objectives.get("red_pass_event_state", "UNDER_RAID"))
	lines.append("=== رویداد جهانی گذرگاه سرخ (RED_PASS_DEFENSE) ===")
	lines.append("وضعیت: %s | مشعل‌ها: %d/2 | تدارکات: %s | مهاجمان شکست‌خورده: %d/%d" % [
		"امن و پایدار (SECURED)" if ev_state == "SECURED" else "زیر یورش (UNDER_RAID)",
		int(SSNEQuestSystem.objectives.get("q6_beacons_lit", 0)),
		"ایمن شد" if bool(SSNEQuestSystem.objectives.get("q6_supplies_secured", false)) else "در خطر",
		int(SSNEQuestSystem.objectives.get("q6_frontier_hostiles_defeated", 0)),
		int(SSNEQuestSystem.objectives.get("q6_frontier_hostiles_target", 5))
	])
	lines.append("")
	lines.append("=== روابط ۷ جناح ===")
	for fline in SSNEFactionSimulation.format_factions_report_fa():
		lines.append(fline)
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
	if key == "portal_royal_court":
		SSNEPlayerState.set_region_transition(ROYAL_COURT_SCENE, Vector2(2040, 860))
		SSNEPlayerState.save_game(Vector2(2040, 860), ROYAL_COURT_SCENE)
		SSNESceneFlow.change_scene(ROYAL_COURT_SCENE)
		return
	if key == "portal_west_watch":
		SSNEPlayerState.set_region_transition(WEST_WATCH_SCENE, Vector2(240, 860))
		SSNEPlayerState.save_game(Vector2(240, 860), WEST_WATCH_SCENE)
		SSNESceneFlow.change_scene(WEST_WATCH_SCENE)
		return

	var dlg: Dictionary = {}
	if key == "frontier_commander":
		dlg = SSNEQuestSystem.on_talk_frontier_commander()
	elif key == "beacon_west":
		dlg = SSNEQuestSystem.on_ignite_beacon("beacon_west")
		if _beacon_glow_west != null:
			_beacon_glow_west.visible = true
	elif key == "beacon_east":
		dlg = SSNEQuestSystem.on_ignite_beacon("beacon_east")
		if _beacon_glow_east != null:
			_beacon_glow_east.visible = true
	elif key == "supply_cache":
		dlg = SSNEQuestSystem.on_secure_frontier_supplies()
	_show_dialogue(dlg)


func _show_dialogue(dlg: Dictionary) -> void:
	if dlg.is_empty():
		return
	_dlg_speaker.text = str(dlg.get("speaker", ""))
	_dlg_body.text = str(dlg.get("text", ""))
	_dlg_reward.text = str(dlg.get("reward_note", ""))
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


func _refresh_quest_and_event_ui() -> void:
	if _quest_lbl != null:
		_quest_lbl.text = SSNEQuestSystem.get_active_objective_text_fa()
	if _event_lbl != null:
		var ev_state := str(SSNEQuestSystem.objectives.get("red_pass_event_state", "UNDER_RAID"))
		if ev_state == "SECURED":
			_event_lbl.text = "رویداد جهانی گذرگاه سرخ: پایدار و امن (SECURED)"
			_event_lbl.add_theme_color_override("font_color", Color(0.55, 0.96, 0.65, 1.0))
		else:
			_event_lbl.text = "رویداد جهانی گذرگاه سرخ: زیر یورش سواران بی‌نشان (%d/2 مشعل | %d/5 مهاجم)" % [
				int(SSNEQuestSystem.objectives.get("q6_beacons_lit", 0)),
				int(SSNEQuestSystem.objectives.get("q6_frontier_hostiles_defeated", 0))
			]
			_event_lbl.add_theme_color_override("font_color", Color(1.0, 0.56, 0.34, 1.0))


func _on_combat_feedback(txt: String) -> void:
	if _combat_lbl != null:
		_combat_lbl.text = txt


func _on_save_pressed() -> void:
	var ok := SSNEPlayerState.save_game(player.global_position, SELF_SCENE)
	_combat_lbl.text = "پیشرفت در گذرگاه سرخ ذخیره شد" if ok else "خطا در ذخیره"


func _on_menu_pressed() -> void:
	SSNEPlayerState.save_game(player.global_position, SELF_SCENE)
	if _joystick != null:
		_joystick.reset()
	SSNESceneFlow.change_scene(MAIN_MENU_SCENE)
