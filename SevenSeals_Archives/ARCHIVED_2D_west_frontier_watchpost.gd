extends Node2D
## Book I — Chapter 7: "The Man from the West" (LOC-FRT-WESTWATCH, Western Frontier Watchpost 334–331 BCE [FACT])
## Features Western Caravan Merchant (CHR-FIC-012), Mysterious Wanderer (CHR-MEM-001),
## Historical Intelligence Reports (Granicus, Issus, Gaugamela [FACT]), 2x Macedonian Vanguard Scouts (ENY-MAC-VANGUARD),
## 3-way strategic choice (QST-B1-007), West Portal -> Red Pass, and East Portal -> Persepolis 330 BCE Finale.

const MAIN_MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const RED_PASS_SCENE: String = "res://scenes/world/red_pass_frontier.tscn"
const FINALE_SCENE: String = "res://scenes/world/crown_in_dust_finale.tscn"
const SELF_SCENE: String = "res://scenes/world/west_frontier_watchpost.tscn"
const JOYSTICK_SCENE: PackedScene = preload("res://ui/controls/virtual_joystick.tscn")
const VANGUARD_SCENE: PackedScene = preload("res://scenes/enemies/western_vanguard.tscn")

const WORLD_RECT := Rect2(0.0, 0.0, 2400.0, 1500.0)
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
		SSNEAudio.start_ambient("memory_silence")

	_build_environment()
	_spawn_watchpost_structures()
	_spawn_npcs_clues_and_portals()
	_spawn_western_vanguard_scouts()
	_build_gameplay_hud()

	player.nearby_interactable_changed.connect(_on_nearby_interactable_changed)
	player.combat_feedback.connect(_on_combat_feedback)
	SSNEPlayerState.stats_changed.connect(_refresh_hud_stats)
	SSNEQuestSystem.quest_updated.connect(func(_q: String, _s: String) -> void: _refresh_quest_banner())
	_refresh_hud_stats()
	_refresh_quest_banner()
	SSNEDiagnostics.log_info("Book1Ch7", "Western Frontier Watchpost (LOC-FRT-WESTWATCH) live and playable")
	SSNEM5WorldEnhancer.enhance_scene(self, "west_watchpost", player)

func _add_tiled_surface(tex_path: String, rect: Rect2, tint: Color = Color.WHITE) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var tr := TextureRect.new()
	tr.texture = load(tex_path)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.stretch_mode = TextureRect.STRETCH_TILE
	tr.position = rect.position
	tr.size = rect.size
	tr.modulate = tint
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(tr)


func _add_ground_border(rect: Rect2, col: Color, pad: float = 8.0) -> void:
	var f := ColorRect.new()
	f.color = col
	f.position = rect.position - Vector2(pad, pad)
	f.size = rect.size + Vector2(pad * 2.0, pad * 2.0)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(f)


func _add_contact_shadow(host: Node2D, rx: float, ry: float, alpha: float = 0.34, y_off: float = 4.0) -> void:
	if rx <= 0.0:
		return
	var sh := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(16):
		var a: float = TAU * float(i) / 16.0
		pts.append(Vector2(cos(a) * rx, sin(a) * ry + y_off))
	sh.polygon = pts
	sh.color = Color(0.05, 0.04, 0.03, alpha)
	sh.z_index = -1
	host.add_child(sh)


func _build_environment() -> void:
	# 1. Cool western highland grass-and-stone frontier terrain
	_add_tiled_surface("res://assets/environments/env_west_watchpost_tile_m12.png", WORLD_RECT)

	# 2. Fortified Watchpost Garrison Compound (clear safe interior vs. dangerous eastern vanguard zone)
	var compound := Rect2(310.0, 390.0, 1270.0, 790.0)
	_add_ground_border(compound, Color(0.30, 0.32, 0.28, 0.62), 12.0)
	_add_tiled_surface("res://assets/environments/env_persis_earth_lane_m20b.png", compound, Color(0.90, 0.88, 0.80, 0.94))

	# 3. Dressed limestone command & logistics square inside the outpost
	var cmd_pad := Rect2(760.0, 470.0, 560.0, 320.0)
	_add_ground_border(cmd_pad, Color(0.36, 0.36, 0.34, 0.55), 8.0)
	_add_tiled_surface("res://assets/environments/env_persis_plaza_limestone_m20b.png", cmd_pad, Color(0.92, 0.93, 0.90, 0.92))

	# 4. Western Royal Road frontier supply corridor
	var road := Rect2(48.0, 774.0, 2304.0, 182.0)
	_add_ground_border(road, Color(0.34, 0.30, 0.24, 0.55), 8.0)
	_add_tiled_surface("res://assets/environments/env_royal_road_tile_m12.png", road, Color(0.90, 0.89, 0.84, 0.92))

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
	vis.color = Color(0.24, 0.20, 0.15, 1.0)
	vis.position = rect.position
	vis.size = rect.size
	vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(vis)


func _spawn_watchpost_structures() -> void:
	var barracks_tex: Texture2D = load("res://assets/environments/bld_west_barracks_m20c.png")
	var tower_tex: Texture2D = load("res://assets/environments/env_frontier_tower_m12.png")
	var camp_tex: Texture2D = load("res://assets/environments/bld_royal_road_caravan_camp_m20c.png")
	var desk_tex: Texture2D = load("res://assets/environments/prp_royal_court_desk_m20c.png")
	var bar_tex: Texture2D = load("res://assets/environments/env_red_pass_barricade_m12e.png")
	var brazier_tex: Texture2D = load("res://assets/environments/env_fire_brazier_m11.png")
	var vessel_tex: Texture2D = load("res://assets/environments/prp_water_vessel_ast_b1_073.png")
	var tree_tex: Texture2D = load("res://assets/environments/env_cypress_tree.png")
	var shrub_tex: Texture2D = load("res://assets/environments/nat_persis_foothill_shrub_m20b.png")
	var boulder_tex: Texture2D = load("res://assets/environments/nat_boulder_ast_b1_064.png")

	# Fortified Western Frontier Military Barracks & Supply Command Hall (M20-C hero structure)
	_spawn_ysort_prop(Vector2(540, 560), barracks_tex, Vector2(1.22, 1.22), Vector2(0, -78), Vector2(168, 58), 88.0)

	# Twin Frontier Stone Watchtowers guarding the perimeter
	_spawn_ysort_prop(Vector2(1520, 480), tower_tex, Vector2(1.18, 1.18), Vector2(0, -84), Vector2(118, 48), 64.0)
	_spawn_ysort_prop(Vector2(1520, 1180), tower_tex, Vector2(1.18, 1.18), Vector2(0, -84), Vector2(118, 48), 64.0)

	# Caravan supply depot & intelligence command lectern (replaces flat env_caravan_stall & env_court_scribe_desk)
	_spawn_ysort_prop(Vector2(860, 610), camp_tex, Vector2(1.04, 1.04), Vector2(0, -72), Vector2(128, 44), 72.0)
	_spawn_ysort_prop(Vector2(1180, 555), desk_tex, Vector2(0.94, 0.94), Vector2(0, -52), Vector2(102, 38), 52.0)

	# Fortified eastern defensive barricades separating garrison from Vanguard scouts
	_spawn_ysort_prop(Vector2(1635, 695), bar_tex, Vector2(0.86, 0.86), Vector2(0, -64), Vector2(108, 36), 60.0)
	_spawn_ysort_prop(Vector2(1635, 1045), bar_tex, Vector2(0.86, 0.86), Vector2(0, -64), Vector2(108, 36), 60.0)

	# Watchpost braziers, supply amphorae, highland trees, shrubs & frontier boulders
	for bp in [Vector2(690, 745), Vector2(1380, 745), Vector2(1590, 775), Vector2(1590, 965)]:
		_spawn_ysort_prop(bp, brazier_tex, Vector2(0.74, 0.74), Vector2(0, -44), Vector2(28, 18), 22.0)
	for vp in [Vector2(430, 640), Vector2(975, 645), Vector2(1285, 595)]:
		_spawn_ysort_prop(vp, vessel_tex, Vector2(0.76, 0.76), Vector2(0, -30), Vector2(28, 16), 22.0)
	for tp in [Vector2(340, 420), Vector2(360, 1140), Vector2(1040, 1150)]:
		_spawn_ysort_prop(tp, tree_tex, Vector2(1.02, 1.02), Vector2(0, -62), Vector2(28, 18), 32.0)
	for sp in [Vector2(1820, 560), Vector2(2040, 640), Vector2(1940, 1120), Vector2(2140, 1060), Vector2(220, 620)]:
		_spawn_ysort_prop(sp, shrub_tex, Vector2(0.95, 0.95), Vector2(0, -32), Vector2(34, 18), 26.0)
	for rp in [Vector2(1780, 440), Vector2(2120, 520), Vector2(1840, 1220), Vector2(220, 1180)]:
		_spawn_ysort_prop(rp, boulder_tex, Vector2(0.98, 0.98), Vector2(0, -34), Vector2(46, 22), 34.0)


func _spawn_ysort_prop(pos: Vector2, tex: Texture2D, scl: Vector2, off: Vector2, col_sz: Vector2, shadow_rx: float = 34.0) -> void:
	if tex == null:
		return
	var host: Node2D
	if col_sz.x > 0.0 and col_sz.y > 0.0:
		var body := StaticBody2D.new()
		var col := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = col_sz
		col.shape = box
		col.position = Vector2(0, -col_sz.y * 0.35)
		body.add_child(col)
		host = body
	else:
		host = Node2D.new()
	host.position = pos
	_add_contact_shadow(host, shadow_rx, shadow_rx * 0.38, 0.34, 4.0)
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = scl
	spr.offset = off
	host.add_child(spr)
	ysort_world.add_child(host)


func _spawn_npcs_clues_and_portals() -> void:
	# 1. Western Caravan Merchant (CHR-FIC-012 — AST-B1-013)
	_spawn_npc(
		Vector2(820, 740),
		load("res://assets/characters/chr_west_merchant_ast_b1_013.png"),
		"بازرگان کاروان غرب (CHR-FIC-012)",
		"west_merchant"
	)

	# 2. Mysterious Wanderer (CHR-MEM-001 — AST-B1-004)
	_spawn_npc(
		Vector2(1340, 720),
		load("res://assets/characters/chr_wanderer_ast_b1_004.png"),
		"سرگردان (CHR-MEM-001)",
		"wanderer"
	)

	# 3. Western Intelligence Reports Desk (334-331 BCE [FACT])
	_spawn_object(
		Vector2(1180, 620),
		load("res://assets/items/itm_coded_message_ast_b1_083.png"),
		"گزارش‌های اطلاعاتی غرب (۳۳۴–۳۳۱ ق.م)",
		"west_intel"
	)

	# 4. West Portal -> Red Pass Frontier (LOC-FRT-REDPASS)
	_spawn_portal(Vector2(130, 860), "بازگشت به گذرگاه سرخ (غرب)", "portal_red_pass", Color(0.55, 0.85, 0.96, 1.0))

	# 5. East Portal -> Persepolis 330 BCE Finale (Chapter 8: A Crown in the Dust)
	_spawn_portal(Vector2(2260, 860), "ورود به پارسه — ۳۳۰ ق.م (فصل ۸: پایان کتاب اول)", "portal_finale", Color(1.0, 0.52, 0.24, 1.0))


func _spawn_western_vanguard_scouts() -> void:
	if SSNEQuestSystem.quest_states.get("QST-B1-007") == "COMPLETED":
		return
	for pos in [Vector2(1820, 780), Vector2(1980, 940)]:
		var unit := VANGUARD_SCENE.instantiate() as SSNEWesternVanguardAI
		unit.is_boss = false
		unit.position = pos
		ysort_world.add_child(unit)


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
	spr.scale = Vector2(0.80, 0.80)
	_add_contact_shadow(body, 22.0, 9.5, 0.40, 4.0)
	spr.offset = Vector2(0, -56)
	body.add_child(spr)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.56, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05, 1.0))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.position = Vector2(-96, -100)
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
	spr.scale = Vector2(0.92, 0.92)
	spr.offset = Vector2(0, -18)
	holder.add_child(spr)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.78, 0.96, 1.0, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05, 1.0))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.position = Vector2(-105, -58)
	lbl.size = Vector2(210, 18)
	holder.add_child(lbl)

	holder.add_child(_make_interact_area(action_key, label_text))
	ysort_world.add_child(holder)


func _spawn_portal(pos: Vector2, label_text: String, action_key: String, tint: Color) -> void:
	var holder := Node2D.new()
	holder.position = pos
	var marker := ColorRect.new()
	marker.size = Vector2(76, 36)
	marker.position = Vector2(-38, -18)
	marker.color = Color(tint.r, tint.g, tint.b, 0.42)
	holder.add_child(marker)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", tint)
	lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05, 1.0))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.position = Vector2(-115, -48)
	lbl.size = Vector2(230, 22)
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


func _build_gameplay_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 20
	add_child(_hud)

	# Dark semi-transparent top HUD backdrop for crisp mobile readability
	var hud_bg := ColorRect.new()
	hud_bg.color = Color(0.07, 0.05, 0.04, 0.78)
	hud_bg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_bg.offset_bottom = 174
	hud_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(hud_bg)

	var top := MarginContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.add_theme_constant_override("margin_left", 14)
	top.add_theme_constant_override("margin_right", 14)
	top.add_theme_constant_override("margin_top", 38)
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
	_combat_lbl.text = "منطقه: دیده‌بانی غرب (فصل ۷: مردی از غرب — ۳۳۴ تا ۳۳۱ ق.م)"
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
	title.text = "دفترچه کتاب اول — گزارش‌های غرب و ۷ جناح"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	vbox.add_child(title)

	_icon_row = HBoxContainer.new()
	_icon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_icon_row.add_theme_constant_override("separation", 10)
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
		"ITM-FIC-006": "res://assets/items/itm_last_archive_ast_b1_085.png",
	}
	for iid in SSNEPlayerState.inventory.keys():
		if icon_map.has(iid):
			var tr := TextureRect.new()
			tr.texture = load(icon_map[iid])
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.custom_minimum_size = Vector2(44, 44)
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_icon_row.add_child(tr)

	var lines := PackedStringArray()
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
	if key == "portal_red_pass":
		SSNEPlayerState.set_region_transition(RED_PASS_SCENE, Vector2(2260, 860))
		SSNEPlayerState.save_game(Vector2(2260, 860), RED_PASS_SCENE)
		SSNESceneFlow.change_scene(RED_PASS_SCENE)
		return
	if key == "portal_finale":
		SSNEPlayerState.set_region_transition(FINALE_SCENE, Vector2(240, 880))
		SSNEPlayerState.save_game(Vector2(240, 880), FINALE_SCENE)
		SSNESceneFlow.change_scene(FINALE_SCENE)
		return

	var dlg: Dictionary = {}
	if key == "west_merchant":
		dlg = SSNEQuestSystem.on_talk_west_merchant()
	elif key == "west_intel":
		dlg = SSNEQuestSystem.on_inspect_west_intel()
	elif key == "wanderer":
		dlg = SSNEQuestSystem.on_talk_wanderer()
	_show_dialogue(dlg)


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
			var res_dlg := SSNEQuestSystem.resolve_q7_choice(cid)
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
	_combat_lbl.text = "پیشرفت در دیده‌بانی غرب ذخیره شد" if ok else "خطا در ذخیره"


func _on_menu_pressed() -> void:
	SSNEPlayerState.save_game(player.global_position, SELF_SCENE)
	if _joystick != null:
		_joystick.reset()
	SSNESceneFlow.change_scene(MAIN_MENU_SCENE)
