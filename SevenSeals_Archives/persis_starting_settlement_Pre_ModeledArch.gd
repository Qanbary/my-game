extends Node2D
## Book I — Chapter 1: "The Stone Without a Name" (LOC-SET-START, Persis ~500 BCE)
## M20-B Persis Visual Reconstruction Benchmark:
## - Coherent 9-zone Achaemenid settlement composition (Entrance, Public Square, Residential Courtyards,
##   Market, Artisan Workshops, Qanat & Orchard Water System, Scribe Archive, Black Stone Sanctuary, Zagros Foothills).
## - Multi-surface non-repetitive ground layers (Zagros foothill soil, compacted earth lanes, dressed limestone plaza,
##   rebuilt dovetail-clamped stone Qanat channel with footbridges).
## - Grounded 2.5D architectural shadows, harmonized NPC scale, preserved M13-M20 systems, save/load, and navigation.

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
	SSNEDiagnostics.log_info("Book1Ch1", "Persis Starting Settlement (LOC-SET-START, M20-B Benchmark) live and playable")
	SSNEM5WorldEnhancer.enhance_scene(self, "persis", player)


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


func _add_ground_border_frame(rect: Rect2, border_col: Color, pad: float = 8.0) -> void:
	var frame := ColorRect.new()
	frame.color = border_col
	frame.position = rect.position - Vector2(pad, pad)
	frame.size = rect.size + Vector2(pad * 2.0, pad * 2.0)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(frame)


func _build_environment() -> void:
	# 1. Zone I — Extended Zagros foothill soil beyond WORLD_RECT so camera never sees grey void
	var horizon_rect := Rect2(-600.0, -600.0, WORLD_RECT.size.x + 1200.0, WORLD_RECT.size.y + 1200.0)
	var earth_bg := ColorRect.new()
	earth_bg.color = Color(0.68, 0.55, 0.37, 1.0)
	earth_bg.position = horizon_rect.position
	earth_bg.size = horizon_rect.size
	earth_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(earth_bg)
	_add_tiled_surface("res://assets/environments/env_persis_foothill_soil_m20b.png", horizon_rect)

	# 2. Zones C/D/E/G — Compacted sun-baked earth settlement terrace with soft earthen transition edge
	var settlement_rect := Rect2(170.0, 270.0, 1390.0, 1020.0)
	_add_ground_border_frame(settlement_rect, Color(0.45, 0.34, 0.22, 0.42), 14.0)
	_add_tiled_surface("res://assets/environments/env_persis_earth_lane_m20b.png", settlement_rect)

	# 3. Zone A — Packed-earth Royal Road leading east from the settlement square to the East Gate
	var royal_road_rect := Rect2(1180.0, 770.0, 960.0, 172.0)
	_add_ground_border_frame(royal_road_rect, Color(0.44, 0.33, 0.21, 0.45), 10.0)
	_add_tiled_surface("res://assets/environments/env_persis_earth_lane_m20b.png", royal_road_rect, Color(1.03, 0.98, 0.90, 1.0))

	# 4. Zone E — Warm terracotta-ash artisan workshop yard around Kiln & Bronze Smithy
	var workshop_pad := Rect2(470.0, 495.0, 305.0, 195.0)
	_add_ground_border_frame(workshop_pad, Color(0.36, 0.25, 0.16, 0.40), 6.0)
	_add_tiled_surface("res://assets/environments/env_persis_earth_lane_m20b.png", workshop_pad, Color(0.92, 0.84, 0.74, 1.0))

	# 5. Zone D — Market forecourt apron (west & east commercial stalls)
	var market_west := Rect2(665.0, 675.0, 210.0, 130.0)
	_add_ground_border_frame(market_west, Color(0.50, 0.39, 0.25, 0.35), 5.0)
	_add_tiled_surface("res://assets/environments/env_persis_plaza_limestone_m20b.png", market_west, Color(0.96, 0.90, 0.80, 0.86))

	var market_east := Rect2(1175.0, 765.0, 195.0, 155.0)
	_add_ground_border_frame(market_east, Color(0.50, 0.39, 0.25, 0.35), 5.0)
	_add_tiled_surface("res://assets/environments/env_persis_plaza_limestone_m20b.png", market_east, Color(0.96, 0.90, 0.80, 0.86))

	# 6. Zone B — Main Public Square (dressed Achaemenid limestone flagstones with sandstone curb)
	var plaza_rect := Rect2(780.0, 500.0, 390.0, 480.0)
	_add_ground_border_frame(plaza_rect, Color(0.52, 0.42, 0.28, 0.65), 8.0)
	_add_tiled_surface("res://assets/environments/env_persis_plaza_limestone_m20b.png", plaza_rect)

	# 7. Zone H — Elevated Black Stone Sanctuary paving highlight in north plaza
	var shrine_pad := Rect2(868.0, 508.0, 184.0, 96.0)
	_add_ground_border_frame(shrine_pad, Color(0.84, 0.70, 0.42, 0.42), 5.0)
	_add_tiled_surface("res://assets/environments/env_persis_plaza_limestone_m20b.png", shrine_pad, Color(1.04, 1.01, 0.94, 1.0))

	# 8. Zone G — Administrative & Scribe Archive stone apron beside Mehrayin
	var archive_pad := Rect2(1170.0, 540.0, 260.0, 145.0)
	_add_ground_border_frame(archive_pad, Color(0.42, 0.38, 0.32, 0.45), 6.0)
	_add_tiled_surface("res://assets/environments/env_persis_plaza_limestone_m20b.png", archive_pad, Color(0.95, 0.94, 0.90, 0.92))

	# 9. Zone F — Rebuilt Achaemenid stone-lined Qanat water channel (dovetail stone curbs + turquoise spring flow)
	var qanat_tex_path: String = "res://assets/environments/env_persis_qanat_channel_m20b.png"
	if not ResourceLoader.exists(qanat_tex_path):
		qanat_tex_path = "res://assets/environments/env_qanat_channel.png"
	var qanat_strip := TextureRect.new()
	qanat_strip.texture = load(qanat_tex_path)
	qanat_strip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	qanat_strip.stretch_mode = TextureRect.STRETCH_TILE
	qanat_strip.position = Vector2(195.0, 408.0)
	qanat_strip.size = Vector2(1210.0, 82.0)
	qanat_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(qanat_strip)

	# Dressed limestone footbridges crossing the Qanat at Qanat inspection (760) & northern terrace (960)
	for bx in [724.0, 922.0]:
		var bridge_border := ColorRect.new()
		bridge_border.color = Color(0.36, 0.28, 0.20, 0.85)
		bridge_border.position = Vector2(bx - 4.0, 404.0)
		bridge_border.size = Vector2(82.0, 90.0)
		bridge_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ground_layer.add_child(bridge_border)
		_add_tiled_surface("res://assets/environments/env_persis_plaza_limestone_m20b.png", Rect2(bx, 406.0, 74.0, 86.0), Color(1.02, 0.98, 0.90, 1.0))

	# 10. Perimeter world collision walls with subtle weathered earth-stone border (replaces flat dark ColorRects)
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
	vis.color = Color(0.32, 0.25, 0.17, 0.62)
	vis.position = rect.position
	vis.size = rect.size
	vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(vis)


func _spawn_settlement_architecture() -> void:
	var house_classic: Texture2D = load("res://assets/environments/env_mudbrick_house.png")
	var house_courtyard: Texture2D = load("res://assets/environments/bld_persis_courtyard_house_m20b.png")
	var archive_tex: Texture2D = load("res://assets/environments/bld_persis_archive_m20b.png")
	var kiln_tex: Texture2D = load("res://assets/environments/env_persis_workshop_kiln_m12e.png")
	var smithy_tex: Texture2D = load("res://assets/environments/bld_persis_smithy_workshop_m20b.png")
	var stall_spice: Texture2D = load("res://assets/environments/env_market_stall_m12.png")
	var stall_textile: Texture2D = load("res://assets/environments/bld_persis_textile_stall_m20b.png")
	var arch_wall_tex: Texture2D = load("res://assets/environments/env_persis_arch_wall_m12e.png")
	var east_gate_tex: Texture2D = load("res://assets/environments/bld_persis_east_gate_m20b.png")
	var orchard_tex: Texture2D = load("res://assets/environments/env_persis_orchard_terrace_m12e.png")
	var qanat_well_tex: Texture2D = load("res://assets/environments/env_qanat_well_m12.png")
	var stairs_tex: Texture2D = load("res://assets/environments/env_persis_stone_stairs_m12e.png")
	var pillar_tex: Texture2D = load("res://assets/environments/env_achaemenid_pillar.png")
	var milestone_tex: Texture2D = load("res://assets/environments/env_achaemenid_pillar.png")
	var brazier_tex: Texture2D = load("res://assets/environments/env_fire_brazier_m11.png")
	var vessel_tex: Texture2D = load("res://assets/environments/prp_water_vessel_ast_b1_073.png")
	var tree_tex: Texture2D = load("res://assets/environments/env_cypress_tree.png")
	var shrub_tex: Texture2D = load("res://assets/environments/nat_persis_foothill_shrub_m20b.png")
	var boulder_tex: Texture2D = load("res://assets/environments/nat_boulder_ast_b1_064.png")

	# --- Zone C: Residential Streets & Courtyards (varied Achaemenid dwellings + courtyard walls) ---
	_spawn_ysort_prop(Vector2(345, 745), house_courtyard, Vector2(1.22, 1.22), Vector2(0, -78), Vector2(158, 62), 88.0)
	_spawn_ysort_prop(Vector2(340, 1140), house_classic, Vector2(1.25, 1.25), Vector2(0, -76), Vector2(146, 56), 82.0)
	_spawn_ysort_prop(Vector2(625, 1150), house_classic, Vector2(1.20, 1.20), Vector2(0, -74), Vector2(142, 54), 80.0)
	_spawn_ysort_prop(Vector2(1315, 1155), house_courtyard, Vector2(1.20, 1.20), Vector2(0, -76), Vector2(154, 60), 86.0)
	_spawn_ysort_prop(Vector2(490, 1145), arch_wall_tex, Vector2(0.95, 0.95), Vector2(0, -74), Vector2(92, 34), 56.0)
	_spawn_ysort_prop(Vector2(225, 940), arch_wall_tex, Vector2(0.92, 0.92), Vector2(0, -72), Vector2(88, 34), 54.0)

	# --- Zone E: Artisan Workshops Quarter (Pottery Kiln + Bronze Smithy behind M19 Workshop at 680,560) ---
	_spawn_ysort_prop(Vector2(495, 585), kiln_tex, Vector2(1.06, 1.06), Vector2(0, -82), Vector2(126, 48), 76.0)
	_spawn_ysort_prop(Vector2(655, 515), smithy_tex, Vector2(1.04, 1.04), Vector2(0, -72), Vector2(128, 44), 76.0)

	# --- Zone D: Market & Commercial Spaces (near M19 Merchant at 760,620 + east bazaar stall) ---
	_spawn_ysort_prop(Vector2(715, 755), stall_spice, Vector2(0.96, 0.96), Vector2(0, -74), Vector2(96, 40), 58.0)
	_spawn_ysort_prop(Vector2(1275, 845), stall_textile, Vector2(1.02, 1.02), Vector2(0, -64), Vector2(104, 42), 62.0)

	# --- Zone G: Administrative & Archival Quarter (Scribe Archive beside Mehrayin at 1150,595) ---
	_spawn_ysort_prop(Vector2(1320, 600), archive_tex, Vector2(1.18, 1.18), Vector2(0, -74), Vector2(148, 56), 86.0)

	# --- Zone F: Water Infrastructure, Qanat Basins & Persian Terraced Orchards ---
	_spawn_ysort_prop(Vector2(390, 355), tree_tex, Vector2(1.08, 1.08), Vector2(0, -56), Vector2(28, 18), 26.0)
	_spawn_ysort_prop(Vector2(455, 368), shrub_tex, Vector2(1.0, 1.0), Vector2(0, -24), Vector2(30, 16), 22.0)
	_spawn_ysort_prop(Vector2(1110, 355), tree_tex, Vector2(1.08, 1.08), Vector2(0, -56), Vector2(28, 18), 26.0)
	_spawn_ysort_prop(Vector2(1175, 368), shrub_tex, Vector2(1.0, 1.0), Vector2(0, -24), Vector2(30, 16), 22.0)
	_spawn_ysort_prop(Vector2(760, 442), qanat_well_tex, Vector2(0.92, 0.92), Vector2(0, -48), Vector2(68, 28), 44.0)
	_spawn_ysort_prop(Vector2(1080, 452), qanat_well_tex, Vector2(0.88, 0.88), Vector2(0, -46), Vector2(64, 28), 42.0)
	# Walkable stone stairs leading north toward Qanat terrace (no blocking collision!)
	_spawn_ysort_prop(Vector2(960, 492), stairs_tex, Vector2(0.72, 0.72), Vector2(0, -34), Vector2.ZERO, 44.0)

	# --- Zone B: Main Public Square Civic Colonnade & Sanctuary Braziers ---
	for pp in [Vector2(812, 622), Vector2(1108, 622), Vector2(812, 958), Vector2(1108, 958)]:
		_spawn_ysort_prop(pp, pillar_tex, Vector2(1.0, 1.0), Vector2(0, -60), Vector2(30, 18), 22.0)

	for bp in [Vector2(882, 558), Vector2(1038, 558), Vector2(1475, 765), Vector2(1475, 945)]:
		_spawn_ysort_prop(bp, brazier_tex, Vector2(0.72, 0.72), Vector2(0, -44), Vector2(28, 18), 22.0)

	# --- Zone A: Settlement East Gatehouse (walkable archway along Royal Road at y=855!) ---
	_spawn_gatehouse_arch(Vector2(1540, 860), east_gate_tex)
	_spawn_ysort_prop(Vector2(1625, 758), milestone_tex, Vector2(0.95, 0.95), Vector2(0, -52), Vector2(26, 16), 20.0)

	# --- Functional Storytelling Props (amphorae near dwellings, market & workshop) ---
	for vp in [Vector2(435, 775), Vector2(685, 1185), Vector2(805, 765), Vector2(1195, 882), Vector2(585, 625)]:
		_spawn_ysort_prop(vp, vessel_tex, Vector2(0.74, 0.74), Vector2(0, -30), Vector2(30, 16), 22.0)

	# --- Zone I: Persian Cypress Trees, Wild Pomegranate Shrubs & Zagros Boulders ---
	for tp in [Vector2(245, 515), Vector2(595, 372), Vector2(1385, 485), Vector2(1455, 690), Vector2(1450, 1055), Vector2(870, 1190)]:
		_spawn_ysort_prop(tp, tree_tex, Vector2(1.04, 1.04), Vector2(0, -62), Vector2(28, 18), 32.0)

	for sp in [Vector2(175, 625), Vector2(205, 1270), Vector2(960, 1285), Vector2(1660, 645), Vector2(1820, 1090), Vector2(1985, 715)]:
		_spawn_ysort_prop(sp, shrub_tex, Vector2(0.95, 0.95), Vector2(0, -32), Vector2(36, 18), 28.0)

	for rpos in [Vector2(165, 370), Vector2(170, 1065), Vector2(1695, 585), Vector2(1945, 1070), Vector2(2035, 675)]:
		_spawn_ysort_prop(rpos, boulder_tex, Vector2(0.92, 0.92), Vector2(0, -34), Vector2(46, 22), 34.0)


func _spawn_gatehouse_arch(pos: Vector2, tex: Texture2D) -> void:
	# Walkable gatehouse: north & south watch-buttress colliders leave wide clear central road passage!
	var holder := Node2D.new()
	holder.position = pos

	_add_contact_shadow(holder, 102.0, 38.0, 0.34, 6.0)

	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(1.18, 1.18)
	spr.offset = Vector2(0, -84)
	holder.add_child(spr)

	for tower_y in [-96.0, 92.0]:
		var tb := StaticBody2D.new()
		tb.position = Vector2(0.0, tower_y)
		var col := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(92.0, 44.0)
		col.shape = box
		tb.add_child(col)
		holder.add_child(tb)

	ysort_world.add_child(holder)


func _add_contact_shadow(host: Node2D, rx: float, ry: float, alpha: float = 0.22, y_off: float = -4.0) -> void:
	if rx <= 0.0:
		return
	var sh := Polygon2D.new()
	var pts := PackedVector2Array()
	var s_rx: float = rx * 0.72
	var s_ry: float = ry * 0.65
	for i in range(16):
		var a: float = TAU * float(i) / 16.0
		pts.append(Vector2(cos(a) * s_rx, sin(a) * s_ry + y_off))
	sh.polygon = pts
	sh.color = Color(0.08, 0.05, 0.03, minf(alpha, 0.22))
	sh.z_index = -1
	host.add_child(sh)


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


func _spawn_npcs_and_quest_objects() -> void:
	# 1. Azarbod (CHR-FIC-001) — Real PNG AST-B1-001 (harmonized scale 0.80 matching Player 0.82)
	_spawn_npc(
		Vector2(960, 700),
		load("res://assets/characters/chr_azarbod_ast_b1_001.png"),
		"آذربد (سنگ‌خوان)",
		"azarbod"
	)

	# 2. Mehrayin (CHR-FIC-002) — Real PNG AST-B1-002 (harmonized scale 0.80 beside Scribe Archive)
	_spawn_npc(
		Vector2(1150, 595),
		load("res://assets/characters/chr_mehrayin_ast_b1_002.png"),
		"مهرآیین (پیشگو)",
		"mehrayin"
	)

	# 3. Black Stone Sanctuary Landmark — M20-B stepped limestone pedestal shrine
	var plinth_tex: Texture2D = load("res://assets/environments/prp_persis_black_stone_plinth_m20b.png")
	if plinth_tex == null:
		plinth_tex = load("res://assets/items/itm_black_stone_ast_b1_080.png")
	_spawn_quest_object(
		Vector2(960, 540),
		plinth_tex,
		"سنگ سیاه (هفت خط)",
		"black_stone",
		Vector2(0.76, 0.76),
		Vector2(0, -48),
		52.0
	)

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
	_add_contact_shadow(gate, 32.0, 14.0, 0.36, 4.0)
	var ms_tex: Texture2D = load("res://assets/environments/env_achaemenid_pillar.png")
	if ms_tex != null:
		var ms_spr := Sprite2D.new()
		ms_spr.texture = ms_tex
		ms_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ms_spr.scale = Vector2(1.05, 1.05)
		ms_spr.offset = Vector2(0, -54)
		gate.add_child(ms_spr)
	var halo := Polygon2D.new()
	var hpts := PackedVector2Array()
	for i in range(18):
		var a: float = TAU * float(i) / 18.0
		hpts.append(Vector2(cos(a) * 44.0, sin(a) * 22.0))
	halo.polygon = hpts
	halo.color = Color(0.98, 0.82, 0.36, 0.24)
	halo.z_index = -1
	gate.add_child(halo)

	var glbl := Label.new()
	glbl.text = "دروازه راه شاهی (شرق)"
	glbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glbl.add_theme_font_size_override("font_size", 13)
	glbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.50, 1.0))
	glbl.position = Vector2(-88, -112)
	glbl.size = Vector2(176, 22)
	gate.add_child(glbl)
	gate.add_child(_make_quest_area("portal_royal_road", "سفر به ایستگاه راه شاهی"))
	ysort_world.add_child(gate)
	var htw := halo.create_tween().set_loops()
	htw.tween_property(halo, "modulate:a", 1.35, 1.2).set_trans(Tween.TRANS_SINE)
	htw.tween_property(halo, "modulate:a", 0.65, 1.2).set_trans(Tween.TRANS_SINE)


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

	_add_contact_shadow(body, 22.0, 9.5, 0.42, 4.0)

	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(0.80, 0.80)
	spr.offset = Vector2(0, -56)
	body.add_child(spr)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.98, 0.89, 0.58, 1.0))
	lbl.position = Vector2(-68, -108)
	lbl.size = Vector2(136, 20)
	body.add_child(lbl)

	body.add_child(_make_quest_area(action_key, label_text))
	ysort_world.add_child(body)

	# Subtle idle breathing motion matching PlayerVisualTemp (created AFTER entering SceneTree)
	var tw := spr.create_tween().set_loops()
	tw.tween_property(spr, "scale:y", 0.824, 1.25).set_trans(Tween.TRANS_SINE)
	tw.tween_property(spr, "scale:y", 0.792, 1.25).set_trans(Tween.TRANS_SINE)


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
