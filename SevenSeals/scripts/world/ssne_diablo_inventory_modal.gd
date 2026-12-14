class_name SSNEDiabloInventoryModal
extends Control
## Seven Seals — Unified Side-by-Side Taq-e Bostan 3D Equipment & Expandable Bag Modal
## - Single unified landscape modal: opens and closes Equipment + Bag together with one action
## - Left Half: Live 360° rotatable 3D Hero (SSNELowPolyHumanoidRig) in front of Taq-e Bostan relief,
##   surrounded by all 15 canonical equipment slots (6 Left + 6 Right + 3 Bottom), live stats & inspector
## - Right Half: 3 Expandable Bag Sockets (+4/+8/+12 slots), 5 category filters, full scrollable
##   5-column Bag Grid (20..56 slots), Sort button, and Siglos currency footer
## - Explicit viewport-rect sizing guarantees zero overlap and full-screen layout on all Android aspect ratios

const LOWPOLY_HUMANOID_RIG = preload("res://scripts/character/ssne_lowpoly_humanoid_rig.gd")
const LONG_PRESS_TOOLTIP = preload("res://scripts/world/ssne_tooltip_popup.gd")
const TAQ_BOSTAN_BG_PATH: String = "res://assets/ui/bg_taq_bostan_character.png"

const HOLD_TO_DRAG_SEC: float = 0.20
const DOUBLE_TAP_SEC: float = 0.32

# Exclusive Seven Seals Palette (Carved Basalt + Hammered Antique Bronze + Lapis-Turquoise)
const COL_BASALT_DEEP: Color = Color(0.055, 0.063, 0.078, 0.97)
const COL_BASALT_PANEL: Color = Color(0.086, 0.098, 0.118, 0.96)
const COL_BASALT_SLOT: Color = Color(0.068, 0.078, 0.094, 0.95)
const COL_BRONZE: Color = Color(0.74, 0.57, 0.29, 0.96)
const COL_BRONZE_DIM: Color = Color(0.42, 0.33, 0.19, 0.85)
const COL_BRONZE_BRIGHT: Color = Color(0.96, 0.80, 0.44, 1.0)
const COL_LAPIS: Color = Color(0.14, 0.56, 0.64, 0.96)
const COL_LAPIS_GLOW: Color = Color(0.24, 0.80, 0.86, 1.0)
const COL_IVORY: Color = Color(0.96, 0.93, 0.86, 1.0)
const COL_SAND: Color = Color(0.74, 0.69, 0.60, 1.0)

const LEFT_SLOTS: Array = ["head", "shoulders", "necklace", "accessory", "armor", "armband"]
const RIGHT_SLOTS: Array = ["earring_1", "earring_2", "bracers", "gloves", "belt", "trousers"]
const BOTTOM_SLOTS: Array = ["boots", "weapon", "shield"]

var _player: SSNE3DPlayer = null

var _backdrop: ColorRect = null
var _unified_window: PanelContainer = null
var _bag_panel_frame: PanelContainer = null
var _bag_drop_style: StyleBoxFlat = null
var _last_viewport_size: Vector2 = Vector2.ZERO

# Live 3D Taq-e Bostan Character Preview
var _taq_stage_frame: PanelContainer = null
var _preview_viewport: SubViewport = null
var _preview_pivot: Node3D = null
var _preview_rig: Node3D = null
var _preview_yaw: float = 0.0
var _preview_yaw_vel: float = 0.0
var _preview_rotating: bool = false
var _preview_last_x: float = 0.0
var _preview_t: float = 0.0

# 15 Equipment Slot UI Maps
var _equip_slot_panels: Dictionary = {}     # slot -> PanelContainer
var _equip_slot_icons: Dictionary = {}      # slot -> TextureRect
var _equip_slot_borders: Dictionary = {}    # slot -> StyleBoxFlat
var _equip_slot_watermarks: Dictionary = {} # slot -> Label

# 3 Expandable Bag Sockets UI Maps
var _bag_socket_panels: Array = []
var _bag_socket_icons: Array = []
var _bag_socket_borders: Array = []
var _bag_socket_badges: Array = []
var _bag_socket_titles: Array = []

# Stats & Inspector
var _stats_lbl: Label = null
var _insp_icon: TextureRect = null
var _insp_title: Label = null
var _insp_meta: Label = null
var _insp_stats: Label = null
var _insp_lore: Label = null
var _insp_btn_primary: Button = null
var _selected_item_id: String = ""
var _selected_source: String = "" # "equip", "bag", "bag_socket"
var _selected_slot: String = ""
var _selected_socket_idx: int = -1
var _bag_discard_lbl: Label = null
var _bag_discard_btn: Button = null
var _discard_confirm_overlay: Control = null
var _discard_confirm_icon: TextureRect = null
var _discard_confirm_body: Label = null
var _pending_discard_item_id: String = ""

# Bag Controls
var _bag_cap_lbl: Label = null
var _bag_gold_lbl: Label = null
var _bag_free_lbl: Label = null
var _bag_grid: GridContainer = null
var _bag_filter: String = "all"
var _filter_btns: Dictionary = {}

# Tap / Double-Tap / Press-and-Hold Drag-and-Drop
var _press_active: bool = false
var _press_timer: float = 0.0
var _press_pos: Vector2 = Vector2.ZERO
var _drag_active: bool = false
var _drag_item_id: String = ""
var _drag_source: String = "" # "bag", "equip", "bag_socket"
var _drag_source_slot: String = ""
var _drag_source_socket: int = -1
var _drag_ghost: PanelContainer = null
var _drag_ghost_icon: TextureRect = null
var _drag_hint_lbl: Label = null
var _tooltip_popup: PanelContainer = null
var _tooltip_shown: bool = false

var _last_tap_key: String = ""
var _last_tap_time: float = 0.0

var _icon_cache: Dictionary = {}


func setup(target_player: SSNE3DPlayer) -> void:
	_player = target_player
	name = "DiabloInventoryModal"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_modal()
	_tooltip_popup = LONG_PRESS_TOOLTIP.new()
	add_child(_tooltip_popup)
	_sync_modal_bounds(true)
	if _player != null:
		if not _player.inventory_changed.is_connected(refresh_all):
			_player.inventory_changed.connect(refresh_all)
		if not _player.visual_gear_changed.is_connected(_on_gear_changed):
			_player.visual_gear_changed.connect(_on_gear_changed)


func _exit_tree() -> void:
	if _player != null:
		if _player.inventory_changed.is_connected(refresh_all):
			_player.inventory_changed.disconnect(refresh_all)
		if _player.visual_gear_changed.is_connected(_on_gear_changed):
			_player.visual_gear_changed.disconnect(_on_gear_changed)


func _on_gear_changed(_g: Dictionary) -> void:
	if visible:
		refresh_all()


func open_modal() -> void:
	visible = true
	_sync_modal_bounds(true)
	if _preview_viewport != null:
		_preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if _player != null and _selected_item_id.is_empty():
		var wid: String = str(_player.visual_gear.get("weapon", ""))
		if not wid.is_empty():
			_select_item(wid, "equip", "weapon", -1)
		elif not _player.bag_items.is_empty():
			_select_item(str(_player.bag_items[0]), "bag", "", -1)
	refresh_all()


func close_modal() -> void:
	_cancel_drag()
	_preview_rotating = false
	if _preview_viewport != null:
		_preview_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	visible = false


func _sync_modal_bounds(force: bool = false) -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var vsize: Vector2 = vp.get_visible_rect().size
	if vsize.x < 100.0 or vsize.y < 100.0:
		return
	if not force and vsize.is_equal_approx(_last_viewport_size):
		return
	_last_viewport_size = vsize
	position = Vector2.ZERO
	size = vsize
	if _backdrop != null:
		_backdrop.position = Vector2.ZERO
		_backdrop.size = vsize
	if _unified_window != null:
		var mx: float = clampf(vsize.x * 0.018, 12.0, 28.0)
		var my: float = clampf(vsize.y * 0.022, 8.0, 20.0)
		_unified_window.position = Vector2(mx, my)
		_unified_window.size = Vector2(vsize.x - mx * 2.0, vsize.y - my * 2.0)


# ==============================================================================
# UNIFIED SIDE-BY-SIDE MODAL CONSTRUCTION
# ==============================================================================

func _build_modal() -> void:
	_backdrop = ColorRect.new()
	_backdrop.position = Vector2.ZERO
	_backdrop.color = Color(0.015, 0.02, 0.03, 0.84)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			if not _drag_active:
				close_modal()
	)
	add_child(_backdrop)

	# Single Unified Landscape Frame holding BOTH Equipment (Left) and Bag (Right)
	_unified_window = PanelContainer.new()
	_unified_window.mouse_filter = Control.MOUSE_FILTER_STOP
	_unified_window.add_theme_stylebox_override("panel", _make_panel_style(COL_BASALT_DEEP, COL_BRONZE, 2, 14))
	add_child(_unified_window)

	var outer_margin := MarginContainer.new()
	outer_margin.add_theme_constant_override("margin_left", 10)
	outer_margin.add_theme_constant_override("margin_right", 10)
	outer_margin.add_theme_constant_override("margin_top", 8)
	outer_margin.add_theme_constant_override("margin_bottom", 8)
	_unified_window.add_child(outer_margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 6)
	outer_margin.add_child(root_vbox)

	# --- Single Unified Top Header Bar (closes both together) ---
	var top_header := HBoxContainer.new()
	top_header.add_theme_constant_override("separation", 10)
	root_vbox.add_child(top_header)

	var close_btn := Button.new()
	close_btn.text = "✕ بستن"
	close_btn.custom_minimum_size = Vector2(78, 30)
	_style_btn(close_btn, Color(0.28, 0.09, 0.09, 0.96), Color(0.92, 0.44, 0.36, 1.0), 12, 6)
	close_btn.pressed.connect(close_modal)
	top_header.add_child(close_btn)

	var equip_hdr := Label.new()
	equip_hdr.text = "❁ تجهیزات و شخصیت ❁"
	equip_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equip_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	equip_hdr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	equip_hdr.add_theme_font_size_override("font_size", 15)
	equip_hdr.add_theme_color_override("font_color", COL_BRONZE_BRIGHT)
	top_header.add_child(equip_hdr)

	var bag_hdr := Label.new()
	bag_hdr.text = "❁ کیف و کوله ❁"
	bag_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bag_hdr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bag_hdr.add_theme_font_size_override("font_size", 15)
	bag_hdr.add_theme_color_override("font_color", COL_BRONZE_BRIGHT)
	top_header.add_child(bag_hdr)

	# Thin horizontal bronze rule under header
	var h_div := ColorRect.new()
	h_div.custom_minimum_size = Vector2(0, 1)
	h_div.color = COL_BRONZE_DIM
	h_div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_vbox.add_child(h_div)

	# --- Side-by-Side Split Body (HBoxContainer = ZERO possibility of overlap!) ---
	var split_body := HBoxContainer.new()
	split_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split_body.add_theme_constant_override("separation", 10)
	root_vbox.add_child(split_body)

	# LEFT HALF: Equipment & Taq-e Bostan 3D Stage (~52% width)
	var left_half := VBoxContainer.new()
	left_half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_half.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_half.size_flags_stretch_ratio = 1.08
	left_half.add_theme_constant_override("separation", 5)
	split_body.add_child(left_half)
	_build_equipment_side(left_half)

	# Vertical bronze divider between Left & Right halves
	var v_div := ColorRect.new()
	v_div.custom_minimum_size = Vector2(2, 0)
	v_div.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v_div.color = COL_BRONZE_DIM
	v_div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	split_body.add_child(v_div)

	# RIGHT HALF: Bag & 3 Expandable Bag Sockets (~48% width)
	_bag_panel_frame = PanelContainer.new()
	_bag_panel_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag_panel_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bag_panel_frame.size_flags_stretch_ratio = 0.96
	_bag_drop_style = _make_panel_style(Color(0.064, 0.074, 0.090, 0.96), COL_BRONZE_DIM, 1, 10)
	_bag_panel_frame.add_theme_stylebox_override("panel", _bag_drop_style)
	split_body.add_child(_bag_panel_frame)
	_build_bag_side(_bag_panel_frame)

	_build_drag_ghost()
	_build_discard_confirm_dialog()


func _build_equipment_side(left_half: VBoxContainer) -> void:
	# --- Main 3-Column Character Equipment Stage ---
	var stage_hbox := HBoxContainer.new()
	stage_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_hbox.add_theme_constant_override("separation", 8)
	left_half.add_child(stage_hbox)

	# Left column (6 slots)
	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 3)
	left_col.alignment = BoxContainer.ALIGNMENT_CENTER
	stage_hbox.add_child(left_col)
	for s in LEFT_SLOTS:
		left_col.add_child(_create_equip_slot_widget(str(s), 48))

	# Center column (Taq-e Bostan 3D Turntable + 3 Bottom Slots)
	var center_col := VBoxContainer.new()
	center_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_col.add_theme_constant_override("separation", 5)
	stage_hbox.add_child(center_col)

	_build_taq_bostan_3d_stage(center_col)

	var bottom_row := HBoxContainer.new()
	bottom_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_row.add_theme_constant_override("separation", 10)
	center_col.add_child(bottom_row)
	for s in BOTTOM_SLOTS:
		bottom_row.add_child(_create_equip_slot_widget(str(s), 50))

	# Right column (6 slots)
	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 3)
	right_col.alignment = BoxContainer.ALIGNMENT_CENTER
	stage_hbox.add_child(right_col)
	for s in RIGHT_SLOTS:
		right_col.add_child(_create_equip_slot_widget(str(s), 48))

	# --- Stats Ribbon ---
	var stats_panel := PanelContainer.new()
	stats_panel.add_theme_stylebox_override("panel", _make_panel_style(COL_BASALT_PANEL, COL_BRONZE_DIM, 1, 8))
	left_half.add_child(stats_panel)

	var stats_m := MarginContainer.new()
	stats_m.add_theme_constant_override("margin_left", 6)
	stats_m.add_theme_constant_override("margin_right", 6)
	stats_m.add_theme_constant_override("margin_top", 3)
	stats_m.add_theme_constant_override("margin_bottom", 3)
	stats_panel.add_child(stats_m)

	_stats_lbl = Label.new()
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_lbl.add_theme_font_size_override("font_size", 11)
	_stats_lbl.add_theme_color_override("font_color", COL_IVORY)
	stats_m.add_child(_stats_lbl)

	# --- Compact Selected-Item Inspector ---
	var insp_panel := PanelContainer.new()
	insp_panel.custom_minimum_size = Vector2(0, 76)
	insp_panel.add_theme_stylebox_override("panel", _make_panel_style(COL_BASALT_PANEL, COL_LAPIS, 1, 8))
	left_half.add_child(insp_panel)

	var insp_m := MarginContainer.new()
	insp_m.add_theme_constant_override("margin_left", 8)
	insp_m.add_theme_constant_override("margin_right", 8)
	insp_m.add_theme_constant_override("margin_top", 5)
	insp_m.add_theme_constant_override("margin_bottom", 5)
	insp_panel.add_child(insp_m)

	var insp_hbox := HBoxContainer.new()
	insp_hbox.add_theme_constant_override("separation", 8)
	insp_m.add_child(insp_hbox)

	_insp_btn_primary = Button.new()
	_insp_btn_primary.text = "تجهیز"
	_insp_btn_primary.custom_minimum_size = Vector2(102, 34)
	_insp_btn_primary.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_btn(_insp_btn_primary, Color(0.11, 0.34, 0.38, 0.98), COL_LAPIS_GLOW, 12, 6)
	_insp_btn_primary.pressed.connect(_on_inspector_primary_pressed)
	insp_hbox.add_child(_insp_btn_primary)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.alignment = BoxContainer.ALIGNMENT_CENTER
	text_col.add_theme_constant_override("separation", 1)
	insp_hbox.add_child(text_col)

	_insp_title = Label.new()
	_insp_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_insp_title.add_theme_font_size_override("font_size", 12)
	_insp_title.add_theme_color_override("font_color", COL_BRONZE_BRIGHT)
	_insp_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text_col.add_child(_insp_title)

	_insp_meta = Label.new()
	_insp_meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_insp_meta.add_theme_font_size_override("font_size", 10)
	_insp_meta.add_theme_color_override("font_color", COL_LAPIS_GLOW)
	text_col.add_child(_insp_meta)

	_insp_stats = Label.new()
	_insp_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_insp_stats.add_theme_font_size_override("font_size", 10)
	_insp_stats.add_theme_color_override("font_color", Color(0.54, 0.94, 0.68, 1.0))
	text_col.add_child(_insp_stats)

	_insp_lore = Label.new()
	_insp_lore.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_insp_lore.add_theme_font_size_override("font_size", 9)
	_insp_lore.add_theme_color_override("font_color", COL_SAND)
	_insp_lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_lore.max_lines_visible = 1
	text_col.add_child(_insp_lore)

	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(56, 56)
	icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_frame.add_theme_stylebox_override("panel", _make_panel_style(COL_BASALT_SLOT, COL_BRONZE, 2, 8))
	insp_hbox.add_child(icon_frame)

	_insp_icon = TextureRect.new()
	_insp_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_insp_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_frame.add_child(_insp_icon)


func _build_taq_bostan_3d_stage(parent: Control) -> void:
	_taq_stage_frame = PanelContainer.new()
	_taq_stage_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_taq_stage_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_taq_stage_frame.clip_contents = true
	var arch_style := _make_panel_style(Color(0.05, 0.055, 0.068, 1.0), COL_BRONZE, 2, 16)
	arch_style.corner_radius_top_left = 44
	arch_style.corner_radius_top_right = 44
	arch_style.corner_radius_bottom_left = 12
	arch_style.corner_radius_bottom_right = 12
	_taq_stage_frame.add_theme_stylebox_override("panel", arch_style)
	parent.add_child(_taq_stage_frame)

	var stage_root := Control.new()
	stage_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_root.clip_contents = true
	stage_root.mouse_filter = Control.MOUSE_FILTER_STOP
	stage_root.gui_input.connect(_on_preview_stage_gui_input)
	_taq_stage_frame.add_child(stage_root)

	# 1. Custom Painterly Taq-e Bostan Backdrop
	var bg_tex := TextureRect.new()
	bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var taq_res: Texture2D = _get_icon(TAQ_BOSTAN_BG_PATH)
	if taq_res != null:
		bg_tex.texture = taq_res
	bg_tex.modulate = Color(0.92, 0.90, 0.86, 0.96)
	stage_root.add_child(bg_tex)

	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.04, 0.05, 0.07, 0.22)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_root.add_child(veil)

	# 2. Live Transparent 3D SubViewport (ES 3.0 gl_compatibility safe)
	var vp_container := SubViewportContainer.new()
	vp_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vp_container.stretch = true
	vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_root.add_child(vp_container)

	_preview_viewport = SubViewport.new()
	_preview_viewport.transparent_bg = true
	_preview_viewport.own_world_3d = true
	_preview_viewport.msaa_3d = Viewport.MSAA_DISABLED
	_preview_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_preview_viewport.size = Vector2i(360, 420)
	vp_container.add_child(_preview_viewport)

	var scene_root := Node3D.new()
	scene_root.name = "PreviewWorldRoot"
	_preview_viewport.add_child(scene_root)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.92, 0.84, 0.72, 1.0)
	env.ambient_light_energy = 0.80
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	scene_root.add_child(world_env)

	var key_light := DirectionalLight3D.new()
	key_light.light_color = Color(1.0, 0.93, 0.80, 1.0)
	key_light.light_energy = 1.45
	key_light.rotation_degrees = Vector3(-28.0, 32.0, 0.0)
	key_light.shadow_enabled = false
	scene_root.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.light_color = Color(0.45, 0.84, 0.96, 1.0)
	rim_light.light_energy = 0.85
	rim_light.rotation_degrees = Vector3(-16.0, -142.0, 0.0)
	rim_light.shadow_enabled = false
	scene_root.add_child(rim_light)

	var cam := Camera3D.new()
	cam.fov = 33.0
	cam.near = 0.1
	cam.far = 25.0
	cam.position = Vector3(0.0, 1.04, 3.85)
	cam.look_at(Vector3(0.0, 0.90, 0.0), Vector3.UP)
	cam.current = true
	scene_root.add_child(cam)

	_preview_pivot = Node3D.new()
	_preview_pivot.name = "HeroTurntablePivot"
	scene_root.add_child(_preview_pivot)

	# Carved Basalt & Bronze Pedestal
	var ped_mesh := CylinderMesh.new()
	ped_mesh.top_radius = 0.62
	ped_mesh.bottom_radius = 0.72
	ped_mesh.height = 0.12
	ped_mesh.radial_segments = 24
	var ped_mat := StandardMaterial3D.new()
	ped_mat.albedo_color = Color(0.16, 0.15, 0.14, 1.0)
	ped_mat.roughness = 0.82
	var ped_inst := MeshInstance3D.new()
	ped_inst.mesh = ped_mesh
	ped_inst.material_override = ped_mat
	ped_inst.position = Vector3(0.0, -0.06, 0.0)
	_preview_pivot.add_child(ped_inst)

	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 0.64
	ring_mesh.bottom_radius = 0.64
	ring_mesh.height = 0.025
	ring_mesh.radial_segments = 24
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.76, 0.58, 0.28, 1.0)
	ring_mat.metallic = 0.65
	ring_mat.roughness = 0.35
	var ring_inst := MeshInstance3D.new()
	ring_inst.mesh = ring_mesh
	ring_inst.material_override = ring_mat
	ring_inst.position = Vector3(0.0, -0.01, 0.0)
	_preview_pivot.add_child(ring_inst)

	_preview_rig = LOWPOLY_HUMANOID_RIG.new()
	_preview_rig.name = "PreviewHero3D"
	_preview_rig.position = Vector3.ZERO
	_preview_pivot.add_child(_preview_rig)
	_preview_rig.build_character({
		"skin": Color(0.84, 0.65, 0.50),
		"tunic": Color(0.89, 0.83, 0.71),
		"cloak": Color(0.16, 0.28, 0.56),
		"trim": Color(0.86, 0.68, 0.30),
		"boot": Color(0.38, 0.24, 0.16),
		"belt": Color(0.42, 0.25, 0.14),
		"hair": Color(0.24, 0.16, 0.12),
		"has_cloak": true,
		"has_hood": false,
		"is_hero": true,
		"seed": 101,
	})

	# 3. Bottom 360° Rotation Controls
	var rot_bar := HBoxContainer.new()
	rot_bar.anchor_left = 0.08
	rot_bar.anchor_right = 0.92
	rot_bar.anchor_top = 1.0
	rot_bar.anchor_bottom = 1.0
	rot_bar.offset_top = -30
	rot_bar.offset_bottom = -5
	rot_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	rot_bar.add_theme_constant_override("separation", 6)
	stage_root.add_child(rot_bar)

	var btn_rot_l := Button.new()
	btn_rot_l.text = "⟲"
	btn_rot_l.custom_minimum_size = Vector2(28, 24)
	_style_btn(btn_rot_l, Color(0.07, 0.09, 0.11, 0.88), COL_BRONZE, 12, 6)
	btn_rot_l.pressed.connect(func() -> void:
		_preview_yaw -= deg_to_rad(45.0)
	)
	rot_bar.add_child(btn_rot_l)

	var rot_pill := PanelContainer.new()
	rot_pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.10, 0.84), COL_LAPIS, 1, 10))
	rot_bar.add_child(rot_pill)
	var rot_lbl := Label.new()
	rot_lbl.text = "  ۳۶۰° چرخش لمسی  "
	rot_lbl.add_theme_font_size_override("font_size", 10)
	rot_lbl.add_theme_color_override("font_color", COL_LAPIS_GLOW)
	rot_pill.add_child(rot_lbl)

	var btn_rot_r := Button.new()
	btn_rot_r.text = "⟳"
	btn_rot_r.custom_minimum_size = Vector2(28, 24)
	_style_btn(btn_rot_r, Color(0.07, 0.09, 0.11, 0.88), COL_BRONZE, 12, 6)
	btn_rot_r.pressed.connect(func() -> void:
		_preview_yaw += deg_to_rad(45.0)
	)
	rot_bar.add_child(btn_rot_r)


func _on_preview_stage_gui_input(ev: InputEvent) -> void:
	if _drag_active:
		return
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_preview_rotating = true
				_preview_last_x = mb.position.x
				_preview_yaw_vel = 0.0
			else:
				_preview_rotating = false
	elif ev is InputEventMouseMotion and _preview_rotating:
		var mm := ev as InputEventMouseMotion
		var dx: float = mm.position.x - _preview_last_x
		_preview_last_x = mm.position.x
		_preview_yaw += dx * 0.012
		_preview_yaw_vel = clampf(dx * 0.08, -4.5, 4.5)
	elif ev is InputEventScreenTouch:
		var st := ev as InputEventScreenTouch
		if st.pressed:
			_preview_rotating = true
			_preview_last_x = st.position.x
			_preview_yaw_vel = 0.0
		else:
			_preview_rotating = false
	elif ev is InputEventScreenDrag and _preview_rotating:
		var sd := ev as InputEventScreenDrag
		var dx_s: float = sd.position.x - _preview_last_x
		_preview_last_x = sd.position.x
		_preview_yaw += dx_s * 0.014
		_preview_yaw_vel = clampf(dx_s * 0.08, -4.5, 4.5)


func _create_equip_slot_widget(slot: String, tile_px: int) -> Control:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 1)
	wrap.alignment = BoxContainer.ALIGNMENT_CENTER

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(tile_px, tile_px)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := _make_panel_style(COL_BASALT_SLOT, COL_BRONZE_DIM, 2, 8)
	panel.add_theme_stylebox_override("panel", style)
	wrap.add_child(panel)

	var inner := Control.new()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(inner)

	var wm := Label.new()
	wm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wm.text = "❁"
	wm.add_theme_font_size_override("font_size", 16)
	wm.add_theme_color_override("font_color", Color(0.45, 0.38, 0.26, 0.34))
	wm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(wm)

	var icon := TextureRect.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 4
	icon.offset_right = -4
	icon.offset_top = 4
	icon.offset_bottom = -4
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(icon)

	var lbl := Label.new()
	lbl.text = SSNEItemCatalog.get_slot_label_fa(slot)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 9)
	lbl.add_theme_color_override("font_color", COL_SAND)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(lbl)

	panel.gui_input.connect(func(ev: InputEvent) -> void:
		_on_equip_slot_input(ev, slot)
	)

	_equip_slot_panels[slot] = panel
	_equip_slot_icons[slot] = icon
	_equip_slot_borders[slot] = style
	_equip_slot_watermarks[slot] = wm
	return wrap


# ==============================================================================
# RIGHT HALF: BAG & 3 EXPANDABLE BAG SOCKETS
# ==============================================================================

func _build_bag_side(container: PanelContainer) -> void:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	container.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	# --- Sub-header: Sort + Capacity ---
	var sub_hdr := HBoxContainer.new()
	sub_hdr.add_theme_constant_override("separation", 8)
	vbox.add_child(sub_hdr)

	var sort_btn := Button.new()
	sort_btn.text = "مرتب‌سازی ⇅"
	sort_btn.custom_minimum_size = Vector2(96, 28)
	_style_btn(sort_btn, Color(0.11, 0.24, 0.28, 0.96), COL_LAPIS_GLOW, 11, 6)
	sort_btn.pressed.connect(func() -> void:
		if _player != null:
			_player.sort_bag_items()
	)
	sub_hdr.add_child(sort_btn)

	_bag_cap_lbl = Label.new()
	_bag_cap_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag_cap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bag_cap_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bag_cap_lbl.add_theme_font_size_override("font_size", 12)
	_bag_cap_lbl.add_theme_color_override("font_color", COL_LAPIS_GLOW)
	sub_hdr.add_child(_bag_cap_lbl)

	# --- 3 Expandable Bag Sockets Bar ---
	var sockets_box := PanelContainer.new()
	sockets_box.add_theme_stylebox_override("panel", _make_panel_style(COL_BASALT_PANEL, COL_LAPIS, 1, 10))
	vbox.add_child(sockets_box)

	var sm := MarginContainer.new()
	sm.add_theme_constant_override("margin_left", 6)
	sm.add_theme_constant_override("margin_right", 6)
	sm.add_theme_constant_override("margin_top", 5)
	sm.add_theme_constant_override("margin_bottom", 5)
	sockets_box.add_child(sm)

	var s_vbox := VBoxContainer.new()
	s_vbox.add_theme_constant_override("separation", 4)
	sm.add_child(s_vbox)

	var s_header := Label.new()
	s_header.text = "جایگاه کیف‌های اضافه (۳ اسلات — افزایش ظرفیت کوله)"
	s_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s_header.add_theme_font_size_override("font_size", 10)
	s_header.add_theme_color_override("font_color", COL_BRONZE_BRIGHT)
	s_vbox.add_child(s_header)

	var s_row := HBoxContainer.new()
	s_row.add_theme_constant_override("separation", 6)
	s_row.alignment = BoxContainer.ALIGNMENT_CENTER
	s_vbox.add_child(s_row)

	_bag_socket_panels.clear()
	_bag_socket_icons.clear()
	_bag_socket_borders.clear()
	_bag_socket_badges.clear()
	_bag_socket_titles.clear()

	for i in range(SSNE3DPlayer.MAX_BAG_SOCKETS):
		var sp := PanelContainer.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp.custom_minimum_size = Vector2(0, 50)
		sp.mouse_filter = Control.MOUSE_FILTER_STOP
		var sstyle := _make_panel_style(COL_BASALT_SLOT, COL_BRONZE_DIM, 2, 8)
		sp.add_theme_stylebox_override("panel", sstyle)
		s_row.add_child(sp)

		var sm_inner := MarginContainer.new()
		sm_inner.add_theme_constant_override("margin_left", 5)
		sm_inner.add_theme_constant_override("margin_right", 5)
		sm_inner.add_theme_constant_override("margin_top", 3)
		sm_inner.add_theme_constant_override("margin_bottom", 3)
		sm_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sp.add_child(sm_inner)

		var sh := HBoxContainer.new()
		sh.add_theme_constant_override("separation", 5)
		sh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sm_inner.add_child(sh)

		var info_col := VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.alignment = BoxContainer.ALIGNMENT_CENTER
		info_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sh.add_child(info_col)

		var t_lbl := Label.new()
		t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		t_lbl.add_theme_font_size_override("font_size", 10)
		t_lbl.add_theme_color_override("font_color", COL_IVORY)
		t_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_col.add_child(t_lbl)

		var b_lbl := Label.new()
		b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b_lbl.add_theme_font_size_override("font_size", 10)
		b_lbl.add_theme_color_override("font_color", COL_LAPIS_GLOW)
		b_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_col.add_child(b_lbl)

		var s_icon := TextureRect.new()
		s_icon.custom_minimum_size = Vector2(36, 36)
		s_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		s_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		s_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sh.add_child(s_icon)

		var idx_copy: int = i
		sp.gui_input.connect(func(ev: InputEvent) -> void:
			_on_bag_socket_input(ev, idx_copy)
		)

		_bag_socket_panels.append(sp)
		_bag_socket_icons.append(s_icon)
		_bag_socket_borders.append(sstyle)
		_bag_socket_badges.append(b_lbl)
		_bag_socket_titles.append(t_lbl)

	# --- 5 Category Filter Tabs ---
	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 5)
	vbox.add_child(filter_row)

	var filters: Array = [
		["quest", "کوئست"],
		["material", "متریال"],
		["food", "غذا"],
		["equipment", "تجهیزات"],
		["all", "همه"],
	]
	for fpair in filters:
		var fkey: String = str(fpair[0])
		var flbl: String = str(fpair[1])
		var fbtn := Button.new()
		fbtn.text = flbl
		fbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fbtn.custom_minimum_size = Vector2(0, 28)
		fbtn.pressed.connect(func() -> void:
			_bag_filter = fkey
			_refresh_filter_buttons()
			_refresh_bag_grid()
		)
		filter_row.add_child(fbtn)
		_filter_btns[fkey] = fbtn
	_refresh_filter_buttons()

	# --- Scrollable Dynamic 5-Column Bag Grid (Always visible & fills remaining height!) ---
	var scroll_frame := PanelContainer.new()
	scroll_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_frame.custom_minimum_size = Vector2(0, 220)
	scroll_frame.add_theme_stylebox_override("panel", _make_panel_style(Color(0.048, 0.055, 0.068, 0.96), COL_BRONZE_DIM, 1, 8))
	vbox.add_child(scroll_frame)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_frame.add_child(scroll)

	var grid_margin := MarginContainer.new()
	grid_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_margin.add_theme_constant_override("margin_left", 7)
	grid_margin.add_theme_constant_override("margin_right", 7)
	grid_margin.add_theme_constant_override("margin_top", 7)
	grid_margin.add_theme_constant_override("margin_bottom", 7)
	scroll.add_child(grid_margin)

	_bag_grid = GridContainer.new()
	_bag_grid.columns = 5
	_bag_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag_grid.add_theme_constant_override("h_separation", 7)
	_bag_grid.add_theme_constant_override("v_separation", 7)
	grid_margin.add_child(_bag_grid)

	# --- Selected Bag Item Discard Bar (with Confirmation Dialog) ---
	var discard_bar := PanelContainer.new()
	discard_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.045, 0.05, 0.94), Color(0.54, 0.24, 0.22, 0.88), 1, 8))
	vbox.add_child(discard_bar)

	var dm := MarginContainer.new()
	dm.add_theme_constant_override("margin_left", 8)
	dm.add_theme_constant_override("margin_right", 8)
	dm.add_theme_constant_override("margin_top", 5)
	dm.add_theme_constant_override("margin_bottom", 5)
	discard_bar.add_child(dm)

	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 8)
	dh.alignment = BoxContainer.ALIGNMENT_CENTER
	dm.add_child(dh)

	_bag_discard_btn = Button.new()
	_bag_discard_btn.text = "🗑 بیرون انداختن"
	_bag_discard_btn.custom_minimum_size = Vector2(118, 30)
	_bag_discard_btn.disabled = true
	_bag_discard_btn.add_theme_font_size_override("font_size", 11)
	_bag_discard_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.46, 0.11, 0.11, 0.96), Color(0.92, 0.36, 0.30, 0.95), 1, 7))
	_bag_discard_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.58, 0.15, 0.15, 0.98), Color(1.0, 0.46, 0.38, 1.0), 1, 7))
	_bag_discard_btn.add_theme_stylebox_override("pressed", _make_panel_style(Color(0.34, 0.08, 0.08, 0.98), Color(0.86, 0.30, 0.26, 0.95), 1, 7))
	_bag_discard_btn.add_theme_stylebox_override("disabled", _make_panel_style(Color(0.10, 0.09, 0.10, 0.72), Color(0.28, 0.24, 0.24, 0.55), 1, 7))
	_bag_discard_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.88, 1.0))
	_bag_discard_btn.add_theme_color_override("font_disabled_color", Color(0.50, 0.46, 0.46, 0.85))
	_bag_discard_btn.pressed.connect(_on_discard_btn_pressed)
	dh.add_child(_bag_discard_btn)

	_bag_discard_lbl = Label.new()
	_bag_discard_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag_discard_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bag_discard_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_bag_discard_lbl.add_theme_font_size_override("font_size", 11)
	_bag_discard_lbl.add_theme_color_override("font_color", COL_SAND)
	_bag_discard_lbl.text = "برای بیرون انداختن، یک آیتم کیف را انتخاب کنید"
	dh.add_child(_bag_discard_lbl)

	# --- Footer (Siglos + Free Slots) ---
	var footer := PanelContainer.new()
	footer.add_theme_stylebox_override("panel", _make_panel_style(COL_BASALT_PANEL, COL_BRONZE_DIM, 1, 8))
	vbox.add_child(footer)

	var fm := MarginContainer.new()
	fm.add_theme_constant_override("margin_left", 8)
	fm.add_theme_constant_override("margin_right", 8)
	fm.add_theme_constant_override("margin_top", 4)
	fm.add_theme_constant_override("margin_bottom", 4)
	footer.add_child(fm)

	var fh := HBoxContainer.new()
	fh.add_theme_constant_override("separation", 10)
	fm.add_child(fh)

	_bag_free_lbl = Label.new()
	_bag_free_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_bag_free_lbl.add_theme_font_size_override("font_size", 11)
	_bag_free_lbl.add_theme_color_override("font_color", COL_SAND)
	fh.add_child(_bag_free_lbl)

	_bag_gold_lbl = Label.new()
	_bag_gold_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag_gold_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bag_gold_lbl.add_theme_font_size_override("font_size", 12)
	_bag_gold_lbl.add_theme_color_override("font_color", COL_BRONZE_BRIGHT)
	fh.add_child(_bag_gold_lbl)


func _build_drag_ghost() -> void:
	_drag_ghost = PanelContainer.new()
	_drag_ghost.custom_minimum_size = Vector2(64, 64)
	_drag_ghost.visible = false
	_drag_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_ghost.z_index = 120
	_drag_ghost.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.14, 0.16, 0.94), COL_LAPIS_GLOW, 2, 10))
	add_child(_drag_ghost)

	_drag_ghost_icon = TextureRect.new()
	_drag_ghost_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_drag_ghost_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_drag_ghost_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_drag_ghost_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_ghost.add_child(_drag_ghost_icon)

	_drag_hint_lbl = Label.new()
	_drag_hint_lbl.anchor_left = 0.25
	_drag_hint_lbl.anchor_right = 0.75
	_drag_hint_lbl.anchor_top = 0.0
	_drag_hint_lbl.anchor_bottom = 0.0
	_drag_hint_lbl.offset_top = 8
	_drag_hint_lbl.offset_bottom = 34
	_drag_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drag_hint_lbl.add_theme_font_size_override("font_size", 13)
	_drag_hint_lbl.add_theme_color_override("font_color", COL_LAPIS_GLOW)
	_drag_hint_lbl.visible = false
	_drag_hint_lbl.z_index = 121
	_drag_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_drag_hint_lbl)


# ==============================================================================
# REFRESH & LIVE 3D SYNC
# ==============================================================================

func refresh_all() -> void:
	if _player == null:
		return
	_refresh_3d_preview_gear()
	_refresh_equip_slots()
	_refresh_bag_sockets()
	_refresh_bag_grid()
	_refresh_stats()
	_refresh_inspector()
	_refresh_footer()


func _refresh_3d_preview_gear() -> void:
	if _preview_rig == null or _player == null:
		return
	if _preview_rig.has_method("sync_visual_gear"):
		_preview_rig.sync_visual_gear(_player.visual_gear, _player.get_equipped_weapon_type())


func _refresh_equip_slots() -> void:
	if _player == null:
		return
	for slot in SSNEItemCatalog.ALL_EQUIP_SLOTS:
		var sk: String = str(slot)
		var icon: TextureRect = _equip_slot_icons.get(sk, null) as TextureRect
		var style: StyleBoxFlat = _equip_slot_borders.get(sk, null) as StyleBoxFlat
		var wm: Label = _equip_slot_watermarks.get(sk, null) as Label
		if icon == null or style == null:
			continue
		var iid: String = str(_player.visual_gear.get(sk, ""))
		var is_sel: bool = (_selected_source == "equip" and _selected_slot == sk)
		if iid.is_empty():
			icon.texture = null
			if wm != null:
				wm.visible = true
			style.bg_color = COL_BASALT_SLOT
			style.border_color = COL_LAPIS_GLOW if is_sel else COL_BRONZE_DIM
			style.set_border_width_all(2 if is_sel else 1)
		else:
			var info: Dictionary = SSNEItemCatalog.get_item(iid)
			icon.texture = _get_icon(str(info.get("icon", "")))
			if wm != null:
				wm.visible = false
			var rcol: Color = SSNEItemCatalog.get_rarity_color(str(info.get("rarity", "معمولی")))
			style.bg_color = Color(0.10, 0.11, 0.13, 0.96)
			style.border_color = COL_LAPIS_GLOW if is_sel else rcol
			style.set_border_width_all(3 if is_sel else 2)


func _refresh_bag_sockets() -> void:
	if _player == null:
		return
	for i in range(mini(SSNE3DPlayer.MAX_BAG_SOCKETS, _bag_socket_panels.size())):
		var bid: String = str(_player.equipped_bags[i]) if i < _player.equipped_bags.size() else ""
		var icon: TextureRect = _bag_socket_icons[i] as TextureRect
		var style: StyleBoxFlat = _bag_socket_borders[i] as StyleBoxFlat
		var badge: Label = _bag_socket_badges[i] as Label
		var title: Label = _bag_socket_titles[i] as Label
		var is_sel: bool = (_selected_source == "bag_socket" and _selected_socket_idx == i)
		if bid.is_empty():
			icon.texture = null
			title.text = "جایگاه کیف %d" % (i + 1)
			badge.text = "+ کیف اضافه"
			badge.add_theme_color_override("font_color", COL_SAND)
			style.bg_color = COL_BASALT_SLOT
			style.border_color = COL_LAPIS_GLOW if is_sel else COL_BRONZE_DIM
			style.set_border_width_all(2 if is_sel else 1)
		else:
			var info: Dictionary = SSNEItemCatalog.get_item(bid)
			var bonus: int = SSNEItemCatalog.get_bag_bonus_slots(bid)
			var rcol: Color = SSNEItemCatalog.get_rarity_color(str(info.get("rarity", "معمولی")))
			icon.texture = _get_icon(str(info.get("icon", "")))
			title.text = str(info.get("name_fa", bid))
			badge.text = "+%d اسلات" % bonus
			badge.add_theme_color_override("font_color", COL_LAPIS_GLOW)
			style.bg_color = Color(0.09, 0.13, 0.15, 0.96)
			style.border_color = COL_LAPIS_GLOW if is_sel else rcol
			style.set_border_width_all(3 if is_sel else 2)


func _refresh_filter_buttons() -> void:
	for fkey in _filter_btns.keys():
		var btn: Button = _filter_btns[fkey] as Button
		if btn == null:
			continue
		if str(fkey) == _bag_filter:
			_style_btn(btn, Color(0.11, 0.34, 0.38, 0.98), COL_LAPIS_GLOW, 11, 6)
		else:
			_style_btn(btn, Color(0.09, 0.10, 0.12, 0.95), COL_BRONZE_DIM, 11, 6)


func _refresh_bag_grid() -> void:
	if _bag_grid == null or _player == null:
		return
	for ch in _bag_grid.get_children():
		ch.queue_free()

	var filtered: Array = []
	for raw_id in _player.bag_items:
		var sid: String = str(raw_id)
		var cat: String = SSNEItemCatalog.get_item_category(sid)
		if _bag_filter == "all":
			filtered.append(sid)
		elif _bag_filter == "equipment" and (cat == "equipment" or cat == "bag"):
			filtered.append(sid)
		elif cat == _bag_filter:
			filtered.append(sid)

	var max_slots: int = _player.get_max_bag_slots()
	var display_count: int = maxi(max_slots, filtered.size())

	for idx in range(display_count):
		var slot_panel := PanelContainer.new()
		slot_panel.custom_minimum_size = Vector2(76, 72)
		slot_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_panel.mouse_filter = Control.MOUSE_FILTER_STOP

		var inner := Control.new()
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_panel.add_child(inner)

		if idx < filtered.size():
			var iid: String = str(filtered[idx])
			var info: Dictionary = SSNEItemCatalog.get_item(iid)
			var cat: String = SSNEItemCatalog.get_item_category(iid)
			var rcol: Color = SSNEItemCatalog.get_rarity_color(str(info.get("rarity", "معمولی")))
			var is_sel: bool = (_selected_source == "bag" and _selected_item_id == iid)
			var st := _make_panel_style(Color(0.10, 0.11, 0.13, 0.96), COL_LAPIS_GLOW if is_sel else rcol, 3 if is_sel else 2, 8)
			slot_panel.add_theme_stylebox_override("panel", st)

			var icon := TextureRect.new()
			icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			icon.offset_left = 8
			icon.offset_right = -8
			icon.offset_top = 5
			icon.offset_bottom = -16
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.texture = _get_icon(str(info.get("icon", "")))
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner.add_child(icon)

			var name_lbl := Label.new()
			name_lbl.anchor_left = 0.0
			name_lbl.anchor_right = 1.0
			name_lbl.anchor_top = 1.0
			name_lbl.anchor_bottom = 1.0
			name_lbl.offset_top = -16
			name_lbl.offset_bottom = -2
			name_lbl.offset_left = 3
			name_lbl.offset_right = -3
			name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_lbl.text = str(info.get("name_fa", iid))
			name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			name_lbl.add_theme_font_size_override("font_size", 9)
			name_lbl.add_theme_color_override("font_color", COL_IVORY)
			name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner.add_child(name_lbl)

			var qty: int = _player.get_bag_item_qty(iid)
			if cat == "bag":
				var bonus: int = SSNEItemCatalog.get_bag_bonus_slots(iid)
				var bbadge := Label.new()
				bbadge.text = "+%d" % bonus
				bbadge.position = Vector2(5, 2)
				bbadge.add_theme_font_size_override("font_size", 10)
				bbadge.add_theme_color_override("font_color", COL_LAPIS_GLOW)
				bbadge.mouse_filter = Control.MOUSE_FILTER_IGNORE
				inner.add_child(bbadge)
			elif cat == "quest":
				var qbadge := Label.new()
				qbadge.text = "!"
				qbadge.position = Vector2(6, 2)
				qbadge.add_theme_font_size_override("font_size", 13)
				qbadge.add_theme_color_override("font_color", Color(1.0, 0.86, 0.24, 1.0))
				qbadge.mouse_filter = Control.MOUSE_FILTER_IGNORE
				inner.add_child(qbadge)
			elif qty > 1:
				var q_lbl := Label.new()
				q_lbl.text = "×%d" % qty
				q_lbl.position = Vector2(5, 2)
				q_lbl.add_theme_font_size_override("font_size", 10)
				q_lbl.add_theme_color_override("font_color", COL_BRONZE_BRIGHT)
				q_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				inner.add_child(q_lbl)

			var iid_copy: String = iid
			slot_panel.gui_input.connect(func(ev: InputEvent) -> void:
				_on_bag_item_input(ev, iid_copy)
			)
		else:
			var empty_st := _make_panel_style(COL_BASALT_SLOT, Color(0.28, 0.24, 0.18, 0.45), 1, 8)
			slot_panel.add_theme_stylebox_override("panel", empty_st)

			var lotus := Label.new()
			lotus.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			lotus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lotus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lotus.text = "❁"
			lotus.add_theme_font_size_override("font_size", 17)
			lotus.add_theme_color_override("font_color", Color(0.38, 0.33, 0.24, 0.22))
			lotus.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner.add_child(lotus)

		_bag_grid.add_child(slot_panel)


func _refresh_stats() -> void:
	if _stats_lbl == null or _player == null:
		return
	var st: Dictionary = _player.get_combat_stats()
	var dmg: int = int(st.get("dmg", 0))
	var def_v: int = int(st.get("def", 0))
	var hp_b: int = int(st.get("hp_bonus", 0))
	var crit_pct: int = int(round(float(st.get("crit_bonus", 0.0)) * 100.0))
	_stats_lbl.text = "⚔ قدرت: +%d   |   🛡 دفاع: +%d   |   ❤ جان: +%d   |   ✦ بحرانی: +%d%%" % [dmg, def_v, hp_b, crit_pct]


func _refresh_footer() -> void:
	if _player == null:
		return
	var used: int = _player.bag_items.size()
	var max_s: int = _player.get_max_bag_slots()
	var free_s: int = _player.get_free_bag_slots()
	if _bag_cap_lbl != null:
		_bag_cap_lbl.text = "ظرفیت کوله: %d / %d اسلات" % [used, max_s]
	if _bag_free_lbl != null:
		_bag_free_lbl.text = "فضای خالی: %d اسلات" % free_s
	if _bag_gold_lbl != null:
		var gold: int = int(SSNEPlayerState.gold) if (SSNEPlayerState != null and "gold" in SSNEPlayerState) else 125
		_bag_gold_lbl.text = "🪙 سیگلوس: %d" % gold
	_refresh_discard_bar()


func _select_item(item_id: String, source: String, slot: String, socket_idx: int) -> void:
	_selected_item_id = item_id
	_selected_source = source
	_selected_slot = slot
	_selected_socket_idx = socket_idx
	_refresh_equip_slots()
	_refresh_bag_sockets()
	_refresh_bag_grid()
	_refresh_inspector()
	_refresh_discard_bar()


func _refresh_inspector() -> void:
	if _insp_title == null:
		return
	if _selected_item_id.is_empty():
		_insp_icon.texture = null
		_insp_title.text = "آیتمی انتخاب نشده است"
		_insp_meta.text = "روی هر تجهیز یا آیتم کیف ضربه بزنید یا نگه دارید و بکشید"
		_insp_stats.text = ""
		_insp_lore.text = ""
		_insp_btn_primary.visible = false
		return

	var info: Dictionary = SSNEItemCatalog.get_item(_selected_item_id)
	if info.is_empty():
		_selected_item_id = ""
		_refresh_inspector()
		return

	_insp_icon.texture = _get_icon(str(info.get("icon", "")))
	_insp_title.text = str(info.get("name_fa", _selected_item_id))
	var rarity: String = str(info.get("rarity", "معمولی"))
	_insp_title.add_theme_color_override("font_color", SSNEItemCatalog.get_rarity_color(rarity))

	var cat: String = SSNEItemCatalog.get_item_category(_selected_item_id)
	var slot_lbl: String = SSNEItemCatalog.get_slot_label_fa(str(info.get("slot", cat)))
	_insp_meta.text = "%s  •  %s  •  %s" % [rarity, slot_lbl, str(info.get("code", ""))]

	var stat_parts: Array = []
	if int(info.get("dmg", 0)) > 0:
		stat_parts.append("⚔ +%d قدرت" % int(info.get("dmg", 0)))
	if int(info.get("def", 0)) > 0:
		stat_parts.append("🛡 +%d دفاع" % int(info.get("def", 0)))
	if int(info.get("hp_bonus", 0)) > 0:
		stat_parts.append("❤ +%d جان" % int(info.get("hp_bonus", 0)))
	if float(info.get("crit_bonus", 0.0)) > 0.0:
		stat_parts.append("✦ +%d%% بحرانی" % int(round(float(info.get("crit_bonus", 0.0)) * 100.0)))
	if int(info.get("bag_bonus_slots", 0)) > 0:
		stat_parts.append("🎒 +%d فضای کیف" % int(info.get("bag_bonus_slots", 0)))
	if int(info.get("heal_hp", 0)) > 0:
		stat_parts.append("🍖 +%d بازیابی جان" % int(info.get("heal_hp", 0)))
	_insp_stats.text = "   ".join(stat_parts)
	_insp_lore.text = str(info.get("lore_fa", ""))

	_insp_btn_primary.visible = true
	if _selected_source == "equip":
		_insp_btn_primary.text = "انتقال به کیف"
		_style_btn(_insp_btn_primary, Color(0.24, 0.16, 0.09, 0.98), COL_BRONZE_BRIGHT, 11, 6)
	elif _selected_source == "bag_socket":
		_insp_btn_primary.text = "برداشتن کیف"
		_style_btn(_insp_btn_primary, Color(0.26, 0.14, 0.09, 0.98), COL_BRONZE_BRIGHT, 11, 6)
	else:
		if cat == "bag":
			_insp_btn_primary.text = "نصب کیف (+%d)" % SSNEItemCatalog.get_bag_bonus_slots(_selected_item_id)
			_style_btn(_insp_btn_primary, Color(0.11, 0.34, 0.38, 0.98), COL_LAPIS_GLOW, 11, 6)
		elif cat == "equipment":
			_insp_btn_primary.text = "تجهیز کردن"
			_style_btn(_insp_btn_primary, Color(0.11, 0.34, 0.38, 0.98), COL_LAPIS_GLOW, 11, 6)
		elif cat == "food":
			_insp_btn_primary.text = "مصرف کردن"
			_style_btn(_insp_btn_primary, Color(0.12, 0.34, 0.18, 0.98), Color(0.45, 0.92, 0.56, 1.0), 11, 6)
		else:
			_insp_btn_primary.visible = false


func _on_inspector_primary_pressed() -> void:
	if _player == null or _selected_item_id.is_empty():
		return
	if _selected_source == "equip":
		if _player.unequip_slot_to_bag(_selected_slot):
			_selected_source = "bag"
			_selected_slot = ""
	elif _selected_source == "bag_socket":
		if _player.unequip_bag_from_socket(_selected_socket_idx):
			_selected_source = "bag"
			_selected_socket_idx = -1
	else:
		var cat: String = SSNEItemCatalog.get_item_category(_selected_item_id)
		if cat == "bag":
			_player.equip_bag_in_socket(_selected_item_id, -1)
			_selected_item_id = ""
		elif cat == "equipment":
			var info: Dictionary = SSNEItemCatalog.get_item(_selected_item_id)
			if _player.equip_item_from_bag(_selected_item_id):
				var resolved_slot: String = str(info.get("slot", ""))
				if resolved_slot == "earring":
					resolved_slot = "earring_1" if str(_player.visual_gear.get("earring_1", "")) == _selected_item_id else "earring_2"
				_selected_source = "equip"
				_selected_slot = resolved_slot
		elif cat == "food":
			_player.use_bag_item(_selected_item_id)
			if not _player.bag_items.has(_selected_item_id):
				_selected_item_id = ""
	refresh_all()


# ==============================================================================
# INPUT, DOUBLE-TAP & TOUCH PRESS-AND-HOLD DRAG-AND-DROP
# ==============================================================================

func _is_double_tap(tap_key: String) -> bool:
	var now: float = Time.get_ticks_msec() * 0.001
	var hit: bool = (tap_key == _last_tap_key and (now - _last_tap_time) <= DOUBLE_TAP_SEC)
	_last_tap_key = tap_key
	_last_tap_time = now
	return hit


func _on_equip_slot_input(ev: InputEvent, slot: String) -> void:
	if _player == null:
		return
	var iid: String = str(_player.visual_gear.get(slot, ""))
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := ev as InputEventMouseButton
		if mb.pressed:
			if not iid.is_empty():
				_select_item(iid, "equip", slot, -1)
				_begin_press(iid, "equip", slot, -1, get_global_mouse_position())
				if _is_double_tap("equip:" + slot):
					_cancel_drag()
					_player.unequip_slot_to_bag(slot)
					refresh_all()
			else:
				_select_item("", "equip", slot, -1)
				_begin_press("", "equip", slot, -1, get_global_mouse_position())
		else:
			_finish_or_cancel_press()


func _on_bag_socket_input(ev: InputEvent, socket_idx: int) -> void:
	if _player == null:
		return
	var bid: String = str(_player.equipped_bags[socket_idx]) if socket_idx < _player.equipped_bags.size() else ""
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := ev as InputEventMouseButton
		if mb.pressed:
			if not bid.is_empty():
				_select_item(bid, "bag_socket", "", socket_idx)
				_begin_press(bid, "bag_socket", "", socket_idx, get_global_mouse_position())
				if _is_double_tap("socket:" + str(socket_idx)):
					_cancel_drag()
					_player.unequip_bag_from_socket(socket_idx)
					refresh_all()
			else:
				_select_item("", "bag_socket", "", socket_idx)
				_begin_press("", "bag_socket", "", socket_idx, get_global_mouse_position())
		else:
			_finish_or_cancel_press()


func _on_bag_item_input(ev: InputEvent, item_id: String) -> void:
	if _player == null:
		return
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := ev as InputEventMouseButton
		if mb.pressed:
			_select_item(item_id, "bag", "", -1)
			_begin_press(item_id, "bag", "", -1, get_global_mouse_position())
			if _is_double_tap("bag:" + item_id):
				_cancel_drag()
				_player.use_bag_item(item_id)
				refresh_all()
		else:
			_finish_or_cancel_press()


func _begin_press(item_id: String, source: String, slot: String, socket_idx: int, gpos: Vector2) -> void:
	_press_active = true
	_press_timer = 0.0
	_press_pos = gpos
	_drag_item_id = item_id
	_drag_source = source
	_drag_source_slot = slot
	_drag_source_socket = socket_idx


func _finish_or_cancel_press() -> void:
	if _drag_active:
		_commit_drop(get_global_mouse_position())
	_cancel_drag()


func _cancel_drag() -> void:
	_press_active = false
	_press_timer = 0.0
	_drag_active = false
	_tooltip_shown = false
	if _tooltip_popup != null:
		_tooltip_popup.hide_tooltip()
	_drag_item_id = ""
	_drag_source = ""
	_drag_source_slot = ""
	_drag_source_socket = -1
	if _drag_ghost != null:
		_drag_ghost.visible = false
	if _drag_hint_lbl != null:
		_drag_hint_lbl.visible = false
	if _bag_drop_style != null:
		_bag_drop_style.border_color = COL_BRONZE_DIM


func _commit_drop(gpos: Vector2) -> void:
	if _player == null or _drag_item_id.is_empty():
		return
	if _drag_source == "bag":
		if SSNEItemCatalog.is_bag_item(_drag_item_id):
			for i in range(_bag_socket_panels.size()):
				var sp: Control = _bag_socket_panels[i] as Control
				if sp != null and sp.get_global_rect().has_point(gpos):
					_player.equip_bag_in_socket(_drag_item_id, i)
					refresh_all()
					return
		elif SSNEItemCatalog.is_equippable_item(_drag_item_id):
			for sk in _equip_slot_panels.keys():
				var ep: Control = _equip_slot_panels[sk] as Control
				if ep != null and ep.get_global_rect().has_point(gpos):
					if SSNEItemCatalog.does_item_fit_slot(_drag_item_id, str(sk)):
						_player.equip_item_from_bag(_drag_item_id, str(sk))
						refresh_all()
						return
			if _taq_stage_frame != null and _taq_stage_frame.get_global_rect().has_point(gpos):
				_player.equip_item_from_bag(_drag_item_id)
				refresh_all()
				return
	elif _drag_source == "equip":
		if _bag_panel_frame != null and _bag_panel_frame.get_global_rect().has_point(gpos):
			_player.unequip_slot_to_bag(_drag_source_slot)
			refresh_all()
	elif _drag_source == "bag_socket":
		if _bag_panel_frame != null and _bag_panel_frame.get_global_rect().has_point(gpos):
			_player.unequip_bag_from_socket(_drag_source_socket)
			refresh_all()


func _process(delta: float) -> void:
	if not visible:
		return

	_sync_modal_bounds(false)

	# Live 3D Hero Turntable Animation & Inertia
	_preview_t += delta
	if not _preview_rotating and absf(_preview_yaw_vel) > 0.01:
		_preview_yaw += _preview_yaw_vel * delta
		_preview_yaw_vel = lerpf(_preview_yaw_vel, 0.0, clampf(delta * 5.0, 0.0, 1.0))
	if _preview_pivot != null:
		_preview_pivot.rotation.y = _preview_yaw
	if _preview_rig != null and _preview_rig.has_method("update_pose"):
		_preview_rig.update_pose(delta, "idle", 0.0, 0.0, _preview_t)

	# Press-and-Hold: Stay Still (>=0.28s) -> Floating Tooltip beside slot | Move Finger (>20px) -> Drag-and-Drop
	if _press_active and not _drag_active:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_cancel_drag()
			return
		_press_timer += delta
		var cur_p: Vector2 = get_global_mouse_position()
		var moved_px: float = cur_p.distance_to(_press_pos)
		if moved_px > 20.0 and not _drag_item_id.is_empty():
			if _tooltip_popup != null:
				_tooltip_popup.hide_tooltip()
			_tooltip_shown = false
			_drag_active = true
			var info: Dictionary = SSNEItemCatalog.get_item(_drag_item_id)
			if _drag_ghost_icon != null:
				_drag_ghost_icon.texture = _get_icon(str(info.get("icon", "")))
			if _drag_ghost != null:
				_drag_ghost.visible = true
			if _drag_hint_lbl != null:
				_drag_hint_lbl.visible = true
				if _drag_source == "bag":
					_drag_hint_lbl.text = "بکشید روی جایگاه مربوطه برای نصب / تجهیز"
				else:
					_drag_hint_lbl.text = "بکشید داخل کیف برای برداشتن"
		elif _press_timer >= 0.28 and not _tooltip_shown and _tooltip_popup != null:
			_tooltip_shown = true
			var anchor_r := Rect2(_press_pos - Vector2(34.0, 34.0), Vector2(68.0, 68.0))
			if not _drag_item_id.is_empty():
				var qty_v: int = _player.get_bag_item_qty(_drag_item_id) if (_drag_source == "bag" and _player != null) else 1
				var hint_s: String = "دوبار لمس یا کشیدن برای پوشیدن / استفاده" if _drag_source == "bag" else "دوبار لمس یا کشیدن به کوله برای درآوردن"
				_tooltip_popup.show_item_tooltip(_drag_item_id, anchor_r, maxi(1, qty_v), hint_s)
			elif _drag_source == "equip":
				var sl_fa: String = SSNEItemCatalog.get_slot_label_fa(_drag_source_slot)
				_tooltip_popup.show_info_tooltip("جایگاه " + sl_fa, "خالی", [], "تجهیز مربوط به «" + sl_fa + "» را از کوله‌پشتی روی این خانه بکشید یا دوبار لمس کنید.", anchor_r)
			elif _drag_source == "bag_socket":
				_tooltip_popup.show_info_tooltip("جایگاه کیف اضافه %d" % (_drag_source_socket + 1), "خالی — افزایش ظرفیت", ["🎒 با قرار دادن کیف، اسلات‌های کوله بیشتر می‌شود"], "کیف اضافه را از کوله‌پشتی روی این جایگاه بکشید یا دوبار لمس کنید.", anchor_r)

	if _drag_active:
		var gpos: Vector2 = get_global_mouse_position()
		if _drag_ghost != null:
			_drag_ghost.global_position = gpos - Vector2(32, 32)
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_finish_or_cancel_press()


# ==============================================================================
# HELPERS
# ==============================================================================

func _get_icon(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _icon_cache.has(path):
		return _icon_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path) as Texture2D
		if tex != null:
			_icon_cache[path] = tex
			return tex
	return null


func _make_panel_style(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	return s


func _style_btn(btn: Button, bg: Color, border: Color, font_size: int, radius: int) -> void:
	var normal := _make_panel_style(bg, border, 1, radius)
	var hover := _make_panel_style(bg.lightened(0.12), border.lightened(0.14), 2, radius)
	var pressed := _make_panel_style(bg.darkened(0.15), COL_LAPIS_GLOW, 2, radius)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", COL_IVORY)
	btn.add_theme_color_override("font_hover_color", COL_BRONZE_BRIGHT)


func _build_discard_confirm_dialog() -> void:
	_discard_confirm_overlay = ColorRect.new()
	_discard_confirm_overlay.name = "DiscardConfirmOverlay"
	_discard_confirm_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_discard_confirm_overlay.color = Color(0.0, 0.0, 0.0, 0.64)
	_discard_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_discard_confirm_overlay.visible = false
	_discard_confirm_overlay.z_index = 150
	add_child(_discard_confirm_overlay)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_STOP
	_discard_confirm_overlay.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(360, 0)
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.05, 0.06, 0.98), Color(0.92, 0.36, 0.28, 0.96), 2, 12))
	cc.add_child(card)

	var cm := MarginContainer.new()
	cm.add_theme_constant_override("margin_left", 16)
	cm.add_theme_constant_override("margin_right", 16)
	cm.add_theme_constant_override("margin_top", 14)
	cm.add_theme_constant_override("margin_bottom", 14)
	card.add_child(cm)

	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 10)
	cm.add_child(cvb)

	var title_lbl := Label.new()
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 15)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.36, 1.0))
	title_lbl.text = "🗑 تایید بیرون انداختن آیتم"
	cvb.add_child(title_lbl)

	var item_row := HBoxContainer.new()
	item_row.alignment = BoxContainer.ALIGNMENT_CENTER
	item_row.add_theme_constant_override("separation", 10)
	cvb.add_child(item_row)

	_discard_confirm_icon = TextureRect.new()
	_discard_confirm_icon.custom_minimum_size = Vector2(44, 44)
	_discard_confirm_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_discard_confirm_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item_row.add_child(_discard_confirm_icon)

	_discard_confirm_body = Label.new()
	_discard_confirm_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_discard_confirm_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_discard_confirm_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_discard_confirm_body.add_theme_font_size_override("font_size", 12)
	_discard_confirm_body.add_theme_color_override("font_color", COL_IVORY)
	item_row.add_child(_discard_confirm_body)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	cvb.add_child(btn_row)

	var btn_cancel := Button.new()
	btn_cancel.text = "انصراف"
	btn_cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_cancel.custom_minimum_size = Vector2(120, 38)
	btn_cancel.add_theme_font_size_override("font_size", 13)
	btn_cancel.add_theme_stylebox_override("normal", _make_panel_style(Color(0.14, 0.15, 0.18, 0.96), COL_BRONZE_DIM, 1, 8))
	btn_cancel.add_theme_stylebox_override("hover", _make_panel_style(Color(0.20, 0.22, 0.26, 0.98), COL_BRONZE_BRIGHT, 1, 8))
	btn_cancel.add_theme_color_override("font_color", COL_IVORY)
	btn_cancel.pressed.connect(_close_discard_confirm)
	btn_row.add_child(btn_cancel)

	var btn_yes := Button.new()
	btn_yes.text = "🗑 بله، حذف شود"
	btn_yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_yes.custom_minimum_size = Vector2(130, 38)
	btn_yes.add_theme_font_size_override("font_size", 13)
	btn_yes.add_theme_stylebox_override("normal", _make_panel_style(Color(0.56, 0.12, 0.12, 0.98), Color(1.0, 0.42, 0.34, 1.0), 2, 8))
	btn_yes.add_theme_stylebox_override("hover", _make_panel_style(Color(0.68, 0.16, 0.16, 1.0), Color(1.0, 0.52, 0.42, 1.0), 2, 8))
	btn_yes.add_theme_color_override("font_color", Color(1.0, 0.96, 0.92, 1.0))
	btn_yes.pressed.connect(_confirm_discard_selected_item)
	btn_row.add_child(btn_yes)


func _refresh_discard_bar() -> void:
	if _bag_discard_btn == null or _bag_discard_lbl == null:
		return
	if _player == null or _selected_source != "bag" or _selected_item_id.is_empty() or not _player.bag_items.has(_selected_item_id):
		_bag_discard_btn.disabled = true
		_bag_discard_lbl.text = "برای بیرون انداختن، یک آیتم کیف را انتخاب کنید"
		_bag_discard_lbl.add_theme_color_override("font_color", COL_SAND)
		return
	var info: Dictionary = SSNEItemCatalog.get_item(_selected_item_id)
	var name_fa: String = str(info.get("name_fa", _selected_item_id))
	var cat: String = SSNEItemCatalog.get_item_category(_selected_item_id)
	if cat == "quest":
		_bag_discard_btn.disabled = true
		_bag_discard_lbl.text = "🔒 %s (آیتم مأموریت قابل حذف نیست)" % name_fa
		_bag_discard_lbl.add_theme_color_override("font_color", Color(0.95, 0.78, 0.36, 1.0))
		return
	var qty: int = _player.get_bag_item_qty(_selected_item_id)
	_bag_discard_btn.disabled = false
	_bag_discard_lbl.text = "انتخاب‌شده: %s%s" % [name_fa, (" (×%d)" % qty) if qty > 1 else ""]
	_bag_discard_lbl.add_theme_color_override("font_color", COL_IVORY)


func _on_discard_btn_pressed() -> void:
	if _player == null or _selected_source != "bag" or _selected_item_id.is_empty():
		return
	if not _player.bag_items.has(_selected_item_id):
		_refresh_discard_bar()
		return
	var cat: String = SSNEItemCatalog.get_item_category(_selected_item_id)
	if cat == "quest":
		return
	_pending_discard_item_id = _selected_item_id
	var info: Dictionary = SSNEItemCatalog.get_item(_pending_discard_item_id)
	var name_fa: String = str(info.get("name_fa", _pending_discard_item_id))
	var qty: int = _player.get_bag_item_qty(_pending_discard_item_id)
	if _discard_confirm_icon != null:
		_discard_confirm_icon.texture = _get_icon(str(info.get("icon", "")))
	if _discard_confirm_body != null:
		var qty_txt: String = (" (تعداد: %d)" % qty) if qty > 1 else ""
		_discard_confirm_body.text = "آیا مطمئن هستید می‌خواهید «%s»%s را برای همیشه از کیف بیرون بیندازید؟\nاین عمل قابل بازگشت نیست." % [name_fa, qty_txt]
	if _discard_confirm_overlay != null:
		_discard_confirm_overlay.visible = true


func _close_discard_confirm() -> void:
	_pending_discard_item_id = ""
	if _discard_confirm_overlay != null:
		_discard_confirm_overlay.visible = false


func _confirm_discard_selected_item() -> void:
	var target_id: String = _pending_discard_item_id
	_close_discard_confirm()
	if _player == null or target_id.is_empty():
		return
	if _player.discard_bag_item(target_id, -1):
		if _selected_item_id == target_id:
			_selected_item_id = ""
			_selected_source = ""
			_selected_slot = ""
			_selected_socket_idx = -1
		_refresh_bag_grid()
		_refresh_footer()
		_refresh_inspector()
