extends Node2D
## Book I — Chapter 1: "The Stone Without a Name" (LOC-SET-START, Persis ~500 BCE)
## PHASE 1 — CLEAN SLATE FOUNDATION (Diablo-Inspired Dark Visual Overhaul)
## - All legacy PNG buildings, tile textures, and previous pixel-art experiments completely stripped.
## - Clean dark-obsidian architectural zoning canvas ready for Phase 2 (Lighting/Atmosphere) & Phase 3 (Dark Architecture).
## - 100% of gameplay preserved: Player, Azarbod, Mehrayin, Black Stone, Qanat, East Gate, Bandits, Quests, Save/Load, M13-M20.

const MAIN_MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const ROYAL_ROAD_SCENE: String = "res://scenes/world/royal_road_waystation.tscn"
const SELF_SCENE: String = "res://scenes/world/persis_starting_settlement.tscn"
const JOYSTICK_SCENE: PackedScene = preload("res://ui/controls/virtual_joystick.tscn")
const BANDIT_SCENE: PackedScene = preload("res://scenes/enemies/road_bandit.tscn")

const WORLD_RECT := Rect2(0.0, 0.0, 2200.0, 1500.0)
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

var _journal_panel: PanelContainer
var _journal_text: RichTextLabel
var _icon_row: HBoxContainer


func _ready() -> void:
	SSNEPlayerState.current_scene_path = SELF_SCENE
	player.global_position = SSNEPlayerState.last_player_pos
	if SSNEAudio != null:
		SSNEAudio.start_ambient()
	player.respawn_position = Vector2(960, 860)
	ortho_camera.set_world_bounds(WORLD_RECT)
	ortho_camera.set_target(player)

	_build_clean_slate_canvas()
	_spawn_npcs_and_quest_objects()
	_spawn_eastern_bandits()
	_build_gameplay_hud()

	player.nearby_interactable_changed.connect(_on_nearby_interactable_changed)
	player.combat_feedback.connect(_on_combat_feedback)
	SSNEPlayerState.stats_changed.connect(_refresh_hud_stats)
	SSNEQuestSystem.quest_updated.connect(func(_q: String, _s: String) -> void: _refresh_quest_banner())
	_refresh_hud_stats()
	_refresh_quest_banner()
	SSNEDiagnostics.log_info("Book1Ch1", "Persis Starting Settlement — Phase 1 Clean Slate ready")
	SSNEM5WorldEnhancer.enhance_scene(self, "persis", player)


func _build_clean_slate_canvas() -> void:
	# Deep dark obsidian base extending 700px beyond world bounds (zero grey void, zero legacy PNGs)
	var pad: float = 700.0
	var bg := ColorRect.new()
	bg.name = "Phase1ObsidianCanvas"
	bg.position = Vector2(-pad, -pad)
	bg.size = WORLD_RECT.size + Vector2(pad * 2.0, pad * 2.0)
	bg.color = Color(0.06, 0.055, 0.065, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(bg)

	# Subtle architectural masterplan zoning pads (temporary Phase 1 spatial reference — replaced in Phase 2/3)
	_add_zone_pad(Rect2(140.0, 260.0, 1460.0, 1020.0), Color(0.085, 0.075, 0.085, 1.0), Color(0.18, 0.15, 0.14, 0.45))
	_add_zone_pad(Rect2(740.0, 520.0, 440.0, 440.0), Color(0.11, 0.095, 0.10, 1.0), Color(0.32, 0.24, 0.18, 0.55))
	_add_zone_pad(Rect2(140.0, 412.0, 1420.0, 68.0), Color(0.05, 0.09, 0.11, 1.0), Color(0.14, 0.28, 0.34, 0.55))
	_add_zone_pad(Rect2(1480.0, 790.0, 680.0, 140.0), Color(0.10, 0.085, 0.08, 1.0), Color(0.28, 0.21, 0.15, 0.45))

	# Perimeter world collision bounds
	_add_wall(Rect2(0, 0, WORLD_RECT.size.x, WALL_T))
	_add_wall(Rect2(0, WORLD_RECT.size.y - WALL_T, WORLD_RECT.size.x, WALL_T))
	_add_wall(Rect2(0, 0, WALL_T, WORLD_RECT.size.y))
	_add_wall(Rect2(WORLD_RECT.size.x - WALL_T, 0, WALL_T, WORLD_RECT.size.y))


func _add_zone_pad(rect: Rect2, fill_col: Color, border_col: Color) -> void:
	var border := ColorRect.new()
	border.position = rect.position - Vector2(2.0, 2.0)
	border.size = rect.size + Vector2(4.0, 4.0)
	border.color = border_col
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(border)

	var fill := ColorRect.new()
	fill.position = rect.position
	fill.size = rect.size
	fill.color = fill_col
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(fill)


func _add_wall(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.position + rect.size * 0.5
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	add_child(body)


func _add_contact_shadow(host: Node2D, rx: float, ry: float, alpha: float = 0.35, y_off: float = 4.0) -> void:
	if rx <= 0.0:
		return
	var sh := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(16):
		var a: float = TAU * float(i) / 16.0
		pts.append(Vector2(cos(a) * rx, sin(a) * ry + y_off))
	sh.polygon = pts
	sh.color = Color(0.01, 0.01, 0.015, alpha)
	sh.z_index = -1
	host.add_child(sh)


func _spawn_npcs_and_quest_objects() -> void:
	# 1. Azarbod (CHR-FIC-001)
	_spawn_npc(
		Vector2(960, 700),
		load("res://assets/characters/chr_azarbod_ast_b1_001.png"),
		"آذربد (سنگ‌خوان)",
		"azarbod"
	)

	# 2. Mehrayin (CHR-FIC-002)
	_spawn_npc(
		Vector2(1150, 595),
		load("res://assets/characters/chr_mehrayin_ast_b1_002.png"),
		"مهرآیین (پیشگو)",
		"mehrayin"
	)

	# 3. Black Stone Sanctuary Marker (Clean Phase 1 Basalt Blockout — Rebuilt in Phase 3)
	var bs_node := Node2D.new()
	bs_node.name = "BlackStoneMarker"
	bs_node.position = Vector2(960.0, 552.0)
	_add_contact_shadow(bs_node, 36.0, 16.0, 0.55, 6.0)
	var stele := Polygon2D.new()
	stele.polygon = PackedVector2Array([
		Vector2(-18.0, 4.0), Vector2(18.0, 4.0),
		Vector2(14.0, -58.0), Vector2(0.0, -72.0), Vector2(-14.0, -58.0)
	])
	stele.color = Color(0.11, 0.10, 0.13, 1.0)
	bs_node.add_child(stele)
	var bs_lbl := Label.new()
	bs_lbl.text = "سنگ سیاه (هفت خط)"
	bs_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bs_lbl.add_theme_font_size_override("font_size", 13)
	bs_lbl.add_theme_color_override("font_color", Color(0.92, 0.78, 0.48, 1.0))
	bs_lbl.position = Vector2(-84, -96)
	bs_lbl.size = Vector2(168, 20)
	bs_node.add_child(bs_lbl)
	bs_node.add_child(_make_quest_area("black_stone", "سنگ سیاه (هفت خط)"))
	ysort_world.add_child(bs_node)

	# 4. Qanat Channel Inspection Point (QST-B1-002)
	_spawn_quest_object(
		Vector2(760, 480),
		load("res://assets/items/itm_clue_ledger_ast_b1_081.png"),
		"بازرسی آب قنات",
		"qanat",
		Vector2(0.82, 0.82),
		Vector2(0, -18),
		22.0
	)

	# 5. East Gate Portal -> Royal Road Waystation (LOC-RTE-ROYAL)
	var gate := Node2D.new()
	gate.position = Vector2(2085, 860)
	var halo := Polygon2D.new()
	var hpts := PackedVector2Array()
	for i in range(18):
		var a: float = TAU * float(i) / 18.0
		hpts.append(Vector2(cos(a) * 42.0, sin(a) * 20.0))
	halo.polygon = hpts
	halo.color = Color(0.86, 0.56, 0.22, 0.28)
	halo.z_index = -1
	gate.add_child(halo)

	var glbl := Label.new()
	glbl.text = "دروازه راه شاهی (شرق)"
	glbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glbl.add_theme_font_size_override("font_size", 13)
	glbl.add_theme_color_override("font_color", Color(0.94, 0.80, 0.46, 1.0))
	glbl.position = Vector2(-88, -68)
	glbl.size = Vector2(176, 22)
	gate.add_child(glbl)
	gate.add_child(_make_quest_area("portal_royal_road", "سفر به ایستگاه راه شاهی"))
	ysort_world.add_child(gate)
	var htw := halo.create_tween().set_loops()
	htw.tween_property(halo, "modulate:a", 1.35, 1.2).set_trans(Tween.TRANS_SINE)
	htw.tween_property(halo, "modulate:a", 0.55, 1.2).set_trans(Tween.TRANS_SINE)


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

	_add_contact_shadow(body, 22.0, 9.5, 0.48, 4.0)

	var spr := Sprite2D.new()
	spr.texture = tex
	spr.scale = Vector2(0.80, 0.80)
	spr.offset = Vector2(0, -56)
	body.add_child(spr)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.56, 1.0))
	lbl.position = Vector2(-68, -108)
	lbl.size = Vector2(136, 20)
	body.add_child(lbl)

	body.add_child(_make_quest_area(action_key, label_text))
	ysort_world.add_child(body)


func _spawn_quest_object(pos: Vector2, tex: Texture2D, label_text: String, action_key: String, scl: Vector2 = Vector2(0.85, 0.85), off: Vector2 = Vector2(0, -18), shadow_rx: float = 24.0) -> void:
	var holder := Node2D.new()
	holder.position = pos
	_add_contact_shadow(holder, shadow_rx, shadow_rx * 0.40, 0.36, 4.0)

	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = scl
	spr.offset = off
	holder.add_child(spr)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.75, 0.94, 0.98, 1.0))
	lbl.position = Vector2(-68, off.y - 42.0)
	lbl.size = Vector2(136, 18)
	holder.add_child(lbl)

	holder.add_child(_make_quest_area(action_key, label_text))
	ysort_world.add_child(holder)


func _make_quest_area(action_key: String, label_text: String) -> Area2D:
	var area := SSNEWorldInteractable.new()
	area.display_name_fa = label_text
	area.canonical_id = action_key
	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 58.0
	col.shape = c
	area.add_child(col)
	return area


func _spawn_eastern_bandits() -> void:
	for bpos in [Vector2(1680, 820), Vector2(1860, 940)]:
		var bandit := BANDIT_SCENE.instantiate() as Node2D
		bandit.position = bpos
		ysort_world.add_child(bandit)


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

	# Top Safe-Area bar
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
	_combat_lbl.add_theme_color_override("font_color", Color(0.75, 0.95, 0.78, 1.0))
	top_vbox.add_child(_combat_lbl)

	# Physical LTR Touch Container (08_ANDROID_UX_TOUCH_CONTROLS_HUD.md §2 & §7: never mirror joystick/combat by RTL)
	var touch_root := Control.new()
	touch_root.name = "PhysicalTouchRoot"
	touch_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_hud.add_child(touch_root)

	# Bottom-left Virtual Joystick
	_joystick = JOYSTICK_SCENE.instantiate() as SSNEVirtualJoystick
	_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick.offset_left = 22
	_joystick.offset_bottom = -34
	_joystick.offset_right = 212
	_joystick.offset_top = -224
	_joystick.direction_changed.connect(func(_r: Vector2, s8: Vector2, st: float) -> void: player.set_touch_input(s8, st))
	touch_root.add_child(_joystick)

	# Bottom-right Hybrid Combat + Interact Cluster
	var cluster := GridContainer.new()
	cluster.columns = 2
	cluster.add_theme_constant_override("h_separation", 10)
	cluster.add_theme_constant_override("v_separation", 10)
	cluster.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cluster.offset_left = -250
	cluster.offset_right = -20
	cluster.offset_top = -196
	cluster.offset_bottom = -36
	touch_root.add_child(cluster)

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
	b.add_theme_font_size_override("font_size", 17)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.16, 0.25, 0.94)
	sb.border_color = Color(0.90, 0.72, 0.34, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	var sb_p := sb.duplicate() as StyleBoxFlat
	sb_p.bg_color = Color(0.24, 0.32, 0.46, 0.98)
	var sb_d := sb.duplicate() as StyleBoxFlat
	sb_d.bg_color = Color(0.12, 0.13, 0.16, 0.62)
	sb_d.border_color = Color(0.36, 0.38, 0.44, 0.55)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb_p)
	b.add_theme_stylebox_override("pressed", sb_p)
	b.add_theme_stylebox_override("disabled", sb_d)
	b.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88, 1.0))
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.58, 0.64, 0.80))
	return b


func _build_dialogue_panel() -> void:
	_dlg_panel = PanelContainer.new()
	_dlg_panel.visible = false
	_dlg_panel.set_anchors_preset(Control.PRESET_CENTER)
	_dlg_panel.offset_left = -320
	_dlg_panel.offset_right = 320
	_dlg_panel.offset_top = -170
	_dlg_panel.offset_bottom = 170
	_hud.add_child(_dlg_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_dlg_panel.add_child(vbox)

	_dlg_speaker = Label.new()
	_dlg_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dlg_speaker.add_theme_font_size_override("font_size", 22)
	_dlg_speaker.add_theme_color_override("font_color", Color(0.98, 0.86, 0.50, 1.0))
	vbox.add_child(_dlg_speaker)

	_dlg_body = Label.new()
	_dlg_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dlg_body.add_theme_font_size_override("font_size", 17)
	vbox.add_child(_dlg_body)

	_dlg_reward = Label.new()
	_dlg_reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dlg_reward.add_theme_font_size_override("font_size", 15)
	_dlg_reward.add_theme_color_override("font_color", Color(0.68, 0.94, 0.72, 1.0))
	vbox.add_child(_dlg_reward)

	var close_btn := _make_hud_btn("ادامه", 0, 54)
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
	title.text = "دفترچه کتاب اول — مأموریت‌ها، کیف و جناح‌ها"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 21)
	vbox.add_child(title)

	_icon_row = HBoxContainer.new()
	_icon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_icon_row.add_theme_constant_override("separation", 16)
	vbox.add_child(_icon_row)

	_journal_text = RichTextLabel.new()
	_journal_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_journal_text.bbcode_enabled = false
	_journal_text.add_theme_font_size_override("normal_font_size", 15)
	vbox.add_child(_journal_text)

	var close_btn := _make_hud_btn("بستن", 0, 54)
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
	}
	for iid in SSNEPlayerState.inventory.keys():
		if icon_map.has(iid):
			var tr := TextureRect.new()
			tr.texture = load(icon_map[iid])
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.custom_minimum_size = Vector2(56, 56)
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_icon_row.add_child(tr)

	var lines := PackedStringArray()
	lines.append("=== وضعیت شخصیت ===")
	lines.append("سطح: %d | تجربه: %d/%d | سلامت: %d/%d | سکه (سیگلوس): %d" % [
		SSNEPlayerState.level, SSNEPlayerState.xp, SSNEPlayerState.xp_to_next,
		SSNEPlayerState.hp, SSNEPlayerState.max_hp, SSNEPlayerState.siglos
	])
	lines.append("")
	lines.append("=== کیف و اشیای مرجع ===")
	if SSNEPlayerState.inventory.is_empty():
		lines.append("- کیف خالی است (سنگ سیاه شمال حیاط را بررسی کنید)")
	else:
		for iid in SSNEPlayerState.inventory.keys():
			lines.append("- %s (تعداد: %d)" % [str(iid), int(SSNEPlayerState.inventory[iid])])
	lines.append("")
	lines.append("=== ۸ فصل کتاب اول (مهر نخست) ===")
	for ch in SSNEQuestSystem.get_chapters():
		lines.append("- %s (%s) [%s]" % [str(ch.get("title_fa", "")), str(ch.get("era", "")), str(ch.get("playable_status", ""))])
	lines.append("")
	lines.append("=== روابط ۷ جناح کتاب اول ===")
	for fid in SSNEPlayerState.faction_rep.keys():
		lines.append("- %s: %d" % [str(fid), int(SSNEPlayerState.faction_rep[fid])])

	_journal_text.text = "\n".join(lines)
	_journal_panel.visible = true


func _on_nearby_interactable_changed(interactable: Node) -> void:
	_btn_interact.disabled = (interactable == null or not is_instance_valid(interactable))


func _on_interact_pressed() -> void:
	var res := player.trigger_interact()
	if res.is_empty():
		return
	var key := str(res.get("canonical_id", ""))
	var dlg: Dictionary = {}
	if key == "portal_royal_road":
		SSNEPlayerState.set_region_transition(ROYAL_ROAD_SCENE, Vector2(220, 860))
		SSNEPlayerState.save_game(Vector2(220, 860), ROYAL_ROAD_SCENE)
		SSNESceneFlow.change_scene(ROYAL_ROAD_SCENE)
		return
	if key == "azarbod":
		dlg = SSNEQuestSystem.on_talk_azarbod()
	elif key == "mehrayin":
		dlg = SSNEQuestSystem.on_talk_mehrayin()
	elif key == "black_stone":
		dlg = SSNEQuestSystem.on_inspect_black_stone()
	elif key == "qanat":
		dlg = SSNEQuestSystem.on_inspect_qanat()
	if not dlg.is_empty():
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
		_stats_lbl.text = "سطح %d | HP %d/%d | XP %d/%d | سکه %d" % [
			SSNEPlayerState.level, SSNEPlayerState.hp, SSNEPlayerState.max_hp,
			SSNEPlayerState.xp, SSNEPlayerState.xp_to_next, SSNEPlayerState.siglos
		]


func _refresh_quest_banner() -> void:
	if _quest_lbl != null:
		_quest_lbl.text = SSNEQuestSystem.get_active_objective_text_fa()


func _on_combat_feedback(txt: String) -> void:
	if _combat_lbl != null:
		_combat_lbl.text = txt


func _on_save_pressed() -> void:
	var ok := SSNEPlayerState.save_game(player.global_position, SELF_SCENE)
	_combat_lbl.text = "پیشرفت ذخیره شد (user://ssne_save_v1.json)" if ok else "خطا در ذخیره"


func _on_menu_pressed() -> void:
	SSNEPlayerState.save_game(player.global_position, SELF_SCENE)
	if _joystick != null:
		_joystick.reset()
	SSNESceneFlow.change_scene(MAIN_MENU_SCENE)
