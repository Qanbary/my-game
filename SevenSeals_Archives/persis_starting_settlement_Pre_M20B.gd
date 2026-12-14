extends Node2D
## Book I — Chapter 1: "The Stone Without a Name" (LOC-SET-START, Persis ~500 BCE)
## Complete playable production unit integrating real pixel-art PNGs, Azarbod (CHR-FIC-001),
## Mehrayin (CHR-FIC-002), Black Stone (ITM-FIC-001), Clue Ledger (ITM-FIC-002), Qanat (QST-B1-002),
## Road Bandits (ENY-FIC-001), Hybrid Combat, Journal/Inventory/Factions, and Save/Load.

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
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	SSNEPlayerState.current_scene_path = SELF_SCENE
	player.global_position = SSNEPlayerState.last_player_pos
	if SSNEAudio != null:
		SSNEAudio.start_ambient()
	player.respawn_position = Vector2(960, 860)
	ortho_camera.set_world_bounds(WORLD_RECT)
	ortho_camera.set_target(player)

	_build_environment()
	_spawn_settlement_architecture()
	_spawn_npcs_and_quest_objects()
	_spawn_eastern_bandits()
	_build_gameplay_hud()

	player.nearby_interactable_changed.connect(_on_nearby_interactable_changed)
	player.combat_feedback.connect(_on_combat_feedback)
	SSNEPlayerState.stats_changed.connect(_refresh_hud_stats)
	SSNEQuestSystem.quest_updated.connect(func(_q: String, _s: String) -> void: _refresh_quest_banner())
	_refresh_hud_stats()
	_refresh_quest_banner()
	SSNEDiagnostics.log_info("Book1Ch1", "Persis Starting Settlement (LOC-SET-START) live and playable")
	SSNEM5WorldEnhancer.enhance_scene(self, "persis", player)

func _build_environment() -> void:
	var tile_tex: Texture2D = load("res://assets/environments/env_courtyard_tile.png")
	var ground := TextureRect.new()
	ground.texture = tile_tex
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground.stretch_mode = TextureRect.STRETCH_TILE
	ground.position = WORLD_RECT.position
	ground.size = WORLD_RECT.size
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(ground)

	# Packed-earth main settlement road leading east toward the Royal Road outskirts
	var road := ColorRect.new()
	road.color = Color(0.58, 0.45, 0.30, 0.55)
	road.position = Vector2(180, 790)
	road.size = Vector2(1880, 140)
	road.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(road)

	# Stone-lined Qanat water channel running across the northern courtyard
	var qanat_tex: Texture2D = load("res://assets/environments/env_qanat_channel.png")
	var qanat_strip := TextureRect.new()
	qanat_strip.texture = qanat_tex
	qanat_strip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	qanat_strip.stretch_mode = TextureRect.STRETCH_TILE
	qanat_strip.position = Vector2(220, 440)
	qanat_strip.size = Vector2(1150, 64)
	qanat_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(qanat_strip)

	# Perimeter world walls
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
	vis.color = Color(0.24, 0.18, 0.13, 1.0)
	vis.position = rect.position
	vis.size = rect.size
	vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(vis)


func _spawn_settlement_architecture() -> void:
	var house_tex: Texture2D = load("res://assets/environments/env_mudbrick_house.png")
	var pillar_tex: Texture2D = load("res://assets/environments/env_achaemenid_pillar.png")
	var tree_tex: Texture2D = load("res://assets/environments/env_cypress_tree.png")

	# Mudbrick settlement houses (foot-anchored Y-Sort)
	for hp in [Vector2(420, 680), Vector2(680, 660), Vector2(460, 1120), Vector2(1240, 660)]:
		_spawn_ysort_prop(hp, house_tex, Vector2(1.35, 1.35), Vector2(0, -68), Vector2(150, 56))

	# Achaemenid limestone columns around the archive plaza
	for pp in [Vector2(860, 640), Vector2(1060, 640), Vector2(860, 1020), Vector2(1060, 1020)]:
		_spawn_ysort_prop(pp, pillar_tex, Vector2(1.0, 1.0), Vector2(0, -60), Vector2(36, 22))

	# Persian cypress trees along the qanat & shrine
	for tp in [Vector2(300, 560), Vector2(620, 560), Vector2(1180, 560), Vector2(1420, 740), Vector2(1420, 1040)]:
		_spawn_ysort_prop(tp, tree_tex, Vector2(1.05, 1.05), Vector2(0, -60), Vector2(28, 18))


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


func _spawn_npcs_and_quest_objects() -> void:
	# 1. Azarbod (CHR-FIC-001) — Real PNG AST-B1-001
	_spawn_npc(
		Vector2(960, 700),
		load("res://assets/characters/chr_azarbod_ast_b1_001.png"),
		"آذربد (سنگ‌خوان)",
		"azarbod"
	)

	# 2. Mehrayin (CHR-FIC-002) — Real PNG AST-B1-002
	_spawn_npc(
		Vector2(1150, 595),
		load("res://assets/characters/chr_mehrayin_ast_b1_002.png"),
		"مهرآیین (پیشگو)",
		"mehrayin"
	)

	# 3. Black Stone Fragment (ITM-FIC-001) — Real PNG AST-B1-080
	_spawn_quest_object(
		Vector2(960, 540),
		load("res://assets/items/itm_black_stone_ast_b1_080.png"),
		"سنگ سیاه (هفت خط)",
		"black_stone"
	)

	# 4. Qanat Channel Inspection Point (QST-B1-002)
	_spawn_quest_object(
		Vector2(760, 480),
		load("res://assets/items/itm_clue_ledger_ast_b1_081.png"),
		"بازرسی آب قنات",
		"qanat"
	)
	# 5. East Gate Portal -> Royal Road Waystation (LOC-RTE-ROYAL, Milestone 2)
	var gate := Node2D.new()
	gate.position = Vector2(2085, 860)
	var gm := ColorRect.new()
	gm.size = Vector2(64, 96)
	gm.position = Vector2(-32, -48)
	gm.color = Color(0.95, 0.78, 0.38, 0.35)
	gate.add_child(gm)
	var glbl := Label.new()
	glbl.text = "دروازه راه شاهی (شرق)"
	glbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glbl.add_theme_font_size_override("font_size", 13)
	glbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.50, 1.0))
	glbl.position = Vector2(-88, -74)
	glbl.size = Vector2(176, 22)
	gate.add_child(glbl)
	gate.add_child(_make_quest_area("portal_royal_road", "سفر به ایستگاه راه شاهی"))
	ysort_world.add_child(gate)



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
	spr.scale = Vector2(0.64, 0.64)
	spr.offset = Vector2(0, -56)
	body.add_child(spr)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.98, 0.89, 0.58, 1.0))
	lbl.position = Vector2(-64, -96)
	lbl.size = Vector2(128, 20)
	body.add_child(lbl)

	body.add_child(_make_quest_area(action_key, label_text))
	ysort_world.add_child(body)


func _spawn_quest_object(pos: Vector2, tex: Texture2D, label_text: String, action_key: String) -> void:
	var holder := Node2D.new()
	holder.position = pos
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(0.85, 0.85)
	spr.offset = Vector2(0, -18)
	holder.add_child(spr)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.75, 0.94, 0.98, 1.0))
	lbl.position = Vector2(-64, -56)
	lbl.size = Vector2(128, 18)
	holder.add_child(lbl)

	holder.add_child(_make_quest_area(action_key, label_text))
	ysort_world.add_child(holder)


func _make_quest_area(action_key: String, label_text: String) -> Area2D:
	var area := SSNEWorldInteractable.new()
	area.display_name_fa = label_text
	area.canonical_id = action_key
	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 54.0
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
	# Show real 64x64 PNG icons for owned canonical items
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
