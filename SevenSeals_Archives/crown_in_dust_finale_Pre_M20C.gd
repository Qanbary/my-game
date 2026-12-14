extends Node2D
## Book I — Chapter 8: "A Crown in the Dust" (LOC-FIN-ARCHIVE, Persepolis Terraces 330 BCE [FACT Anchor])
## Multi-stage Book I Finale World Event (PERSEPOLIS_330_FALL):
## - Stage 1: Preparation — Save the Last Archive Copy (Azarbod, ITM-FIC-006) & Evacuate Civilians (Mehrayin)
## - Stage 2: Defense — Macedonian Western Vanguard Squad & Boss (ENY-BOSS-002 Western Siege Commander)
## - Stage 3: First Seal Payoff & Second Seal Awakening (vfx_second_seal_pulse_ast_b1_378.png)
## - Stage 4: Persistent Book I Finale Epilogue with CINE-003 illustration (cine_book1_finale_ast_b1_395.png).

const MAIN_MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const WEST_WATCH_SCENE: String = "res://scenes/world/west_frontier_watchpost.tscn"
const SELF_SCENE: String = "res://scenes/world/crown_in_dust_finale.tscn"
const JOYSTICK_SCENE: PackedScene = preload("res://ui/controls/virtual_joystick.tscn")
const VANGUARD_SCENE: PackedScene = preload("res://scenes/enemies/western_vanguard.tscn")

const WORLD_RECT := Rect2(0.0, 0.0, 2600.0, 1650.0)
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
var _event_lbl: Label
var _quest_lbl: Label
var _combat_lbl: Label
var _btn_interact: Button

var _dlg_panel: PanelContainer
var _dlg_speaker: Label
var _dlg_body: Label
var _dlg_reward: Label

var _epilogue_panel: PanelContainer
var _epilogue_text: RichTextLabel

var _journal_panel: PanelContainer
var _journal_text: RichTextLabel
var _icon_row: HBoxContainer


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	SSNEPlayerState.current_scene_path = SELF_SCENE
	player.global_position = SSNEPlayerState.last_player_pos
	player.respawn_position = Vector2(260, 880)
	ortho_camera.set_world_bounds(WORLD_RECT)
	ortho_camera.set_target(player)
	if SSNEAudio != null:
		SSNEAudio.start_ambient("finale")

	_build_environment()
	_spawn_persepolis_architecture()
	_spawn_companions_objectives_and_portals()
	_spawn_finale_enemies_and_boss()
	_build_gameplay_hud()

	player.nearby_interactable_changed.connect(_on_nearby_interactable_changed)
	player.combat_feedback.connect(_on_combat_feedback)
	SSNEPlayerState.stats_changed.connect(_refresh_hud_stats)
	SSNEQuestSystem.quest_updated.connect(func(_q: String, _s: String) -> void: _refresh_quest_and_event_ui())
	SSNEQuestSystem.world_event_updated.connect(func(_e: String, _st: String) -> void: _refresh_quest_and_event_ui())
	_refresh_hud_stats()
	_refresh_quest_and_event_ui()
	SSNEDiagnostics.log_info("Book1Ch8", "Persepolis 330 BCE Finale (LOC-FIN-ARCHIVE) live and playable")
	SSNEM5WorldEnhancer.enhance_scene(self, "crown_in_dust", player)

func _build_environment() -> void:
	var tile_tex: Texture2D = load("res://assets/environments/env_persepolis_terrace_tile.png")
	var ground := TextureRect.new()
	ground.texture = tile_tex
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground.stretch_mode = TextureRect.STRETCH_TILE
	ground.position = WORLD_RECT.position
	ground.size = WORLD_RECT.size
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(ground)

	# Ceremonial Persepolis dusk ember wash
	var ember_wash := ColorRect.new()
	ember_wash.color = Color(0.55, 0.22, 0.12, 0.16)
	ember_wash.position = WORLD_RECT.position
	ember_wash.size = WORLD_RECT.size
	ember_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(ember_wash)

	# Grand Terrace Processional Avenue
	var avenue := ColorRect.new()
	avenue.color = Color(0.32, 0.26, 0.22, 0.42)
	avenue.position = Vector2(70, 790)
	avenue.size = Vector2(2460, 190)
	avenue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(avenue)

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
	vis.color = Color(0.22, 0.16, 0.14, 1.0)
	vis.position = rect.position
	vis.size = rect.size
	vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(vis)


func _spawn_persepolis_architecture() -> void:
	var archive_bld: Texture2D = load("res://assets/environments/bld_finale_archive_ast_b1_060.png")
	var col_tex: Texture2D = load("res://assets/environments/env_court_bull_column.png")
	var brazier_tex: Texture2D = load("res://assets/environments/env_ruin_brazier.png")
	var altar_tex: Texture2D = load("res://assets/environments/env_ruin_altar.png")

	# Standalone Achaemenid Finale Archive Sanctuary (AST-B1-060)
	_spawn_ysort_prop(Vector2(760, 440), archive_bld, Vector2(1.18, 1.18), Vector2(0, -110), Vector2(210, 78))

	# Persepolis Apadana columns lining the terrace
	for cpos in [
		Vector2(540, 680), Vector2(540, 1120),
		Vector2(1180, 660), Vector2(1180, 1140),
		Vector2(1740, 620), Vector2(1740, 1160),
		Vector2(2180, 620), Vector2(2180, 1160),
	]:
		_spawn_ysort_prop(cpos, col_tex, Vector2(1.10, 1.10), Vector2(0, -78), Vector2(44, 28))

	# Burning braziers casting dusk fire across the terrace
	for bpos in [
		Vector2(620, 520), Vector2(900, 520),
		Vector2(1460, 720), Vector2(1460, 1060),
		Vector2(2020, 420), Vector2(2280, 420),
	]:
		_spawn_ysort_prop(bpos, brazier_tex, Vector2(1.0, 1.0), Vector2(0, -48), Vector2(36, 22))

	# First Seal Sanctuary Altar at Northern Terrace Overlook
	_spawn_ysort_prop(Vector2(2150, 360), altar_tex, Vector2(1.15, 1.15), Vector2(0, -56), Vector2(130, 44))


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


func _spawn_companions_objectives_and_portals() -> void:
	# 1. White-Clad Woman (CHR-FIC-004 — AST-B1-005)
	_spawn_npc(
		Vector2(480, 840),
		load("res://assets/characters/chr_white_clad_ast_b1_005.png"),
		"زن سپیدپوش (CHR-FIC-004)",
		"white_clad"
	)

	# 2. Azarbod at the Archive Sanctuary (Save Last Archive Copy ITM-FIC-006)
	_spawn_npc(
		Vector2(760, 580),
		load("res://assets/characters/chr_azarbod_ast_b1_001.png"),
		"آذربد — نجات آرشیو (ITM-FIC-006)",
		"save_archive"
	)

	# 3. Mehrayin at Southern Evacuation Gate
	_spawn_npc(
		Vector2(860, 1280),
		load("res://assets/characters/chr_mehrayin_ast_b1_002.png"),
		"مهرآیین — تخلیه خانواده‌ها",
		"evacuate_civilians"
	)

	# 4. Three-Shadow Man witnessing from the central terrace
	_spawn_npc(
		Vector2(1360, 520),
		load("res://assets/characters/chr_threeshadow_ast_b1_003.png"),
		"مرد سه‌سایه (CHR-FIC-003)",
		"threeshadow_finale"
	)

	# 5. First Seal Shrine (Triggers Second Seal Pulse VFX & Book I Epilogue)
	_spawn_object(
		Vector2(2150, 440),
		load("res://assets/items/itm_black_stone_ast_b1_080.png"),
		"محراب مُهر نخست (پایان کتاب اول)",
		"first_seal_shrine"
	)

	# 6. West Portal -> West Frontier Watchpost
	_spawn_portal(Vector2(130, 880), "بازگشت به دیده‌بانی غرب (فصل ۷)", "portal_west_watch", Color(0.55, 0.85, 0.96, 1.0))


func _spawn_finale_enemies_and_boss() -> void:
	if bool(SSNEQuestSystem.objectives.get("q8_finale_boss_defeated", false)):
		return
	# 2 Macedonian Vanguard Guards
	for pos in [Vector2(1680, 780), Vector2(1680, 1020)]:
		var guard := VANGUARD_SCENE.instantiate() as SSNEWesternVanguardAI
		guard.is_boss = false
		guard.position = pos
		ysort_world.add_child(guard)

	# Final Book I Boss: Western Siege Commander (ENY-BOSS-002)
	var boss := VANGUARD_SCENE.instantiate() as SSNEWesternVanguardAI
	boss.is_boss = true
	boss.position = Vector2(2040, 880)
	ysort_world.add_child(boss)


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
	spr.scale = Vector2(0.68, 0.68)
	spr.offset = Vector2(0, -56)
	body.add_child(spr)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.56, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05, 1.0))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.position = Vector2(-104, -100)
	lbl.size = Vector2(208, 20)
	body.add_child(lbl)

	body.add_child(_make_interact_area(action_key, label_text))
	ysort_world.add_child(body)


func _spawn_object(pos: Vector2, tex: Texture2D, label_text: String, action_key: String) -> void:
	var holder := Node2D.new()
	holder.position = pos
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(1.05, 1.05)
	spr.offset = Vector2(0, -18)
	holder.add_child(spr)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.36, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05, 1.0))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.position = Vector2(-110, -60)
	lbl.size = Vector2(220, 20)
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
	c.radius = 68.0
	col.shape = c
	area.add_child(col)
	return area


func _build_gameplay_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 20
	add_child(_hud)

	var hud_bg := ColorRect.new()
	hud_bg.color = Color(0.07, 0.04, 0.04, 0.80)
	hud_bg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_bg.offset_bottom = 204
	hud_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(hud_bg)

	var top := MarginContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.add_theme_constant_override("margin_left", 14)
	top.add_theme_constant_override("margin_right", 14)
	top.add_theme_constant_override("margin_top", 38)
	_hud.add_child(top)

	var top_vbox := VBoxContainer.new()
	top_vbox.add_theme_constant_override("separation", 5)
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

	var ev_row := HBoxContainer.new()
	ev_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ev_row.add_theme_constant_override("separation", 8)
	top_vbox.add_child(ev_row)

	var emblem := TextureRect.new()
	emblem.texture = load("res://assets/ui/ui_world_event_emblem_ast_b1_365.png")
	emblem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	emblem.custom_minimum_size = Vector2(34, 34)
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ev_row.add_child(emblem)

	_event_lbl = Label.new()
	_event_lbl.add_theme_font_size_override("font_size", 14)
	_event_lbl.add_theme_color_override("font_color", Color(1.0, 0.56, 0.30, 1.0))
	ev_row.add_child(_event_lbl)

	_quest_lbl = Label.new()
	_quest_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quest_lbl.add_theme_font_size_override("font_size", 15)
	_quest_lbl.add_theme_color_override("font_color", Color(0.98, 0.87, 0.52, 1.0))
	top_vbox.add_child(_quest_lbl)

	_combat_lbl = Label.new()
	_combat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combat_lbl.add_theme_font_size_override("font_size", 14)
	_combat_lbl.add_theme_color_override("font_color", Color(0.98, 0.82, 0.72, 1.0))
	_combat_lbl.text = "پارسه (تخت‌جمشید) — ۳۳۰ پیش از میلاد | فصل ۸: تاجی در خاک"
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
	_build_epilogue_panel()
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
	_dlg_panel.offset_top = -220
	_dlg_panel.offset_bottom = 220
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


func _build_epilogue_panel() -> void:
	_epilogue_panel = PanelContainer.new()
	_epilogue_panel.visible = false
	_epilogue_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_epilogue_panel.offset_left = 18
	_epilogue_panel.offset_right = -18
	_epilogue_panel.offset_top = 48
	_epilogue_panel.offset_bottom = -38
	_hud.add_child(_epilogue_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_epilogue_panel.add_child(vbox)

	var title := Label.new()
	title.text = "پایان کتاب اول: تاجی در خاک (۳۳۰ ق.م)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.44, 1.0))
	vbox.add_child(title)

	var art := TextureRect.new()
	art.texture = load("res://assets/ui/cine_book1_finale_ast_b1_395.png")
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.custom_minimum_size = Vector2(0, 220)
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vbox.add_child(art)

	_epilogue_text = RichTextLabel.new()
	_epilogue_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_epilogue_text.bbcode_enabled = false
	_epilogue_text.add_theme_font_size_override("normal_font_size", 15)
	vbox.add_child(_epilogue_text)

	var close_btn := _make_hud_btn("ذخیره و ادامه کاوش در پارس", 0, 54)
	close_btn.pressed.connect(func() -> void:
		SSNEPlayerState.save_game(player.global_position, SELF_SCENE)
		_epilogue_panel.visible = false
	)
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
	title.text = "دفترچه کتاب اول — فرجام ۳۳۰ ق.م و ۷ جناح"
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

	_journal_text.text = SSNEQuestSystem.build_book1_epilogue_fa()
	_journal_panel.visible = true


func _spawn_second_seal_pulse_vfx(pos: Vector2) -> void:
	var pulse := Sprite2D.new()
	pulse.texture = load("res://assets/vfx/vfx_second_seal_pulse_ast_b1_378.png")
	pulse.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pulse.global_position = pos
	pulse.scale = Vector2(0.4, 0.4)
	ysort_world.add_child(pulse)
	var tw := pulse.create_tween()
	tw.set_parallel(true)
	tw.tween_property(pulse, "scale", Vector2(4.2, 4.2), 1.35)
	tw.tween_property(pulse, "modulate:a", 0.0, 1.4)
	tw.set_parallel(false)
	tw.tween_callback(pulse.queue_free)


func _on_nearby_interactable_changed(interactable: Node) -> void:
	_btn_interact.disabled = (interactable == null or not is_instance_valid(interactable))


func _on_interact_pressed() -> void:
	var res := player.trigger_interact()
	if res.is_empty():
		return
	var key := str(res.get("canonical_id", ""))
	if key == "portal_west_watch":
		SSNEPlayerState.set_region_transition(WEST_WATCH_SCENE, Vector2(2140, 860))
		SSNEPlayerState.save_game(Vector2(2140, 860), WEST_WATCH_SCENE)
		SSNESceneFlow.change_scene(WEST_WATCH_SCENE)
		return

	var dlg: Dictionary = {}
	if key == "white_clad":
		dlg = SSNEQuestSystem.on_talk_white_clad()
	elif key == "save_archive":
		dlg = SSNEQuestSystem.on_save_finale_archive()
	elif key == "evacuate_civilians":
		dlg = SSNEQuestSystem.on_evacuate_civilians()
	elif key == "threeshadow_finale":
		dlg = {
			"speaker": "مرد سه‌سایه (CHR-FIC-003)",
			"text": "من اینجا ایستاده‌ام تا ببینم آیا حافظهٔ این خاک دوام می‌آورد یا نه [FICTION]. تاج در خاک می‌افتد [FACT]، اما اگر سنگ سیاه را به محراب مُهر نخست برسانی، کتاب دوم با نامی دیگر آغاز خواهد شد.",
			"reward_note": "قوس داستانی مرد سه‌سایه به پایان کتاب اول پیوست."
		}
	elif key == "first_seal_shrine":
		dlg = SSNEQuestSystem.on_activate_first_seal_shrine()
		if bool(dlg.get("open_epilogue", false)):
			_spawn_second_seal_pulse_vfx(Vector2(2150, 440))
			_epilogue_text.text = SSNEQuestSystem.build_book1_epilogue_fa()
			_epilogue_panel.visible = true
			return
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
		var stage := str(SSNEQuestSystem.objectives.get("persepolis_event_stage", "PREPARATION"))
		if stage == "BOOK1_COMPLETE":
			_event_lbl.text = "رویداد ۳۳۰ ق.م: کتاب اول کامل شد — تپش مُهر دوم بیدار گشت"
			_event_lbl.add_theme_color_override("font_color", Color(0.55, 0.96, 0.65, 1.0))
		else:
			_event_lbl.text = "رویداد جهانی پارسه ۳۳۰ ق.م | آرشیو: %s | تخلیه: %s | سردار: %s" % [
				"نجات یافت" if bool(SSNEQuestSystem.objectives.get("q8_archive_saved", false)) else "در خطر",
				"انجام شد" if bool(SSNEQuestSystem.objectives.get("q8_civilians_evacuated", false)) else "در انتظار",
				"شکست خورد" if bool(SSNEQuestSystem.objectives.get("q8_finale_boss_defeated", false)) else "زنده"
			]


func _on_combat_feedback(txt: String) -> void:
	if _combat_lbl != null:
		_combat_lbl.text = txt


func _on_save_pressed() -> void:
	var ok := SSNEPlayerState.save_game(player.global_position, SELF_SCENE)
	_combat_lbl.text = "پیشرفت در پارسه (فصل ۸) ذخیره شد" if ok else "خطا در ذخیره"


func _on_menu_pressed() -> void:
	SSNEPlayerState.save_game(player.global_position, SELF_SCENE)
	if _joystick != null:
		_joystick.reset()
	SSNESceneFlow.change_scene(MAIN_MENU_SCENE)
