class_name SSNEDiabloInventoryModal
extends Control
## Seven Seals — Phase 8: Diablo / WoW-Style Dual-Section Character Equipment & Bag Modal
## - Top Section: Live Animated 6-Layer Paper-Doll Hero Preview surrounded by Equipment Slots (WoW/Diablo style)
## - Middle Section: Click-to-Inspect Item Identity, Rarity, Code, Stats & Equip/Unequip Controls
## - Bottom Section: 5-Column Bag Inventory Grid (20 slots) with Custom 64x64 Pixel-Art Icons
## - Touch Press-and-Hold Drag-and-Drop (Android Galaxy S20 FE friendly): hold 200ms on any Bag or Equipped
##   item to lift & drag it onto its matching Character Slot or back into the Bag!

const HOLD_TO_DRAG_SEC: float = 0.20
const TOTAL_BAG_SLOTS: int = 20

var _player: SSNE3DPlayer = null
var _preview_back: bool = false
var _preview_frame: int = 0
var _preview_timer: float = 0.0

var _backdrop: ColorRect = null
var _window: PanelContainer = null
var _stats_lbl: Label = null

# Live 2D animated paper-doll preview layers
var _preview_stage: Control = null
var _preview_layers: Dictionary = {} # lname -> TextureRect
var _preview_atlases: Dictionary = {} # lname -> AtlasTexture

# Surrounding character equipment slot panels
var _equip_slot_panels: Dictionary = {} # slot -> PanelContainer
var _equip_slot_icons: Dictionary = {}  # slot -> TextureRect
var _equip_slot_borders: Dictionary = {} # slot -> StyleBoxFlat

# Item Inspector (shown when tapping/clicking any item)
var _inspector_panel: PanelContainer = null
var _insp_icon: TextureRect = null
var _insp_title: Label = null
var _insp_meta: Label = null
var _insp_stats: Label = null
var _insp_lore: Label = null
var _insp_btn_primary: Button = null
var _insp_btn_secondary: Button = null
var _selected_item_id: String = ""
var _selected_source: String = "" # "equip" or "bag"
var _selected_slot: String = ""

# Bag section
var _bag_drop_zone: PanelContainer = null
var _bag_drop_style: StyleBoxFlat = null
var _bag_title_lbl: Label = null
var _bag_grid: GridContainer = null

# Touch Press-and-Hold Drag-and-Drop state
var _press_active: bool = false
var _press_timer: float = 0.0
var _press_pos: Vector2 = Vector2.ZERO
var _drag_active: bool = false
var _drag_item_id: String = ""
var _drag_source: String = "" # "bag" or "equip"
var _drag_source_slot: String = ""
var _drag_ghost: PanelContainer = null
var _drag_ghost_icon: TextureRect = null
var _drag_hint_lbl: Label = null

var _icon_cache: Dictionary = {}


func setup(target_player: SSNE3DPlayer) -> void:
	_player = target_player
	name = "DiabloInventoryModal"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	visible = false
	_build_modal()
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
	if _player != null:
		_preview_back = _player.facing_back
		if _selected_item_id.is_empty():
			var wid: String = str(_player.visual_gear.get("weapon", ""))
			if not wid.is_empty():
				_select_item(wid, "equip", "weapon")
			elif not _player.bag_items.is_empty():
				_select_item(str(_player.bag_items[0]), "bag", "")
	refresh_all()


func close_modal() -> void:
	_cancel_drag()
	visible = false


func _get_icon_tex(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _icon_cache.has(path):
		return _icon_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var t: Texture2D = load(path) as Texture2D
		_icon_cache[path] = t
		return t
	return null


func _make_box(bg: Color, border: Color, bw: int = 2, radius: int = 8, pad: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


func _style_btn(btn: Button, bg: Color, border: Color, fsz: int = 12, radius: int = 7) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 2, radius, 5))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.14), border.lightened(0.14), 2, radius, 5))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.15), border, 2, radius, 5))
	btn.add_theme_color_override("font_color", Color(0.96, 0.91, 0.80, 1.0))
	btn.add_theme_font_size_override("font_size", fsz)


func _build_modal() -> void:
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.02, 0.015, 0.03, 0.78)
	_backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			close_modal()
		elif ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed:
			close_modal()
	)
	add_child(_backdrop)

	_window = PanelContainer.new()
	_window.anchor_left = 0.025
	_window.anchor_right = 0.975
	_window.anchor_top = 0.035
	_window.anchor_bottom = 0.965
	_window.add_theme_stylebox_override("panel", _make_box(Color(0.055, 0.05, 0.075, 0.97), Color(0.84, 0.62, 0.24, 0.98), 2, 14, 10))
	add_child(_window)

	var main_vb := VBoxContainer.new()
	main_vb.add_theme_constant_override("separation", 8)
	_window.add_child(main_vb)

	# ------------------------------------------------------------------
	# HEADER BAR
	# ------------------------------------------------------------------
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	main_vb.add_child(hdr)

	var btn_close := Button.new()
	btn_close.text = "✕"
	btn_close.custom_minimum_size = Vector2(36, 34)
	_style_btn(btn_close, Color(0.36, 0.09, 0.09, 0.96), Color(0.88, 0.36, 0.24, 0.96), 14, 8)
	btn_close.pressed.connect(close_modal)
	hdr.add_child(btn_close)

	var btn_spin := Button.new()
	btn_spin.text = "🔄 چرخش"
	btn_spin.custom_minimum_size = Vector2(78, 34)
	_style_btn(btn_spin, Color(0.12, 0.16, 0.28, 0.96), Color(0.54, 0.76, 0.98, 0.95), 12, 8)
	btn_spin.pressed.connect(func() -> void:
		_preview_back = not _preview_back
		if _player != null:
			_player.facing_back = _preview_back
			_player._sync_sprite_facing()
		_update_character_preview()
	)
	hdr.add_child(btn_spin)

	var btn_strip := Button.new()
	btn_strip.text = "برداشتن همه"
	btn_strip.custom_minimum_size = Vector2(84, 34)
	_style_btn(btn_strip, Color(0.24, 0.10, 0.10, 0.96), Color(0.82, 0.42, 0.32, 0.92), 11, 8)
	btn_strip.pressed.connect(func() -> void:
		if _player != null:
			_player.strip_all_gear()
			refresh_all()
	)
	hdr.add_child(btn_strip)

	var btn_full := Button.new()
	btn_full.text = "ست کامل"
	btn_full.custom_minimum_size = Vector2(68, 34)
	_style_btn(btn_full, Color(0.14, 0.24, 0.14, 0.96), Color(0.56, 0.86, 0.48, 0.95), 11, 8)
	btn_full.pressed.connect(func() -> void:
		if _player != null:
			_player.equip_full_kit()
			refresh_all()
	)
	hdr.add_child(btn_full)

	var title_lbl := Label.new()
	title_lbl.text = "⚔ شخصیت و تجهیزات"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title_lbl.add_theme_font_size_override("font_size", 14)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.82, 0.42, 1.0))
	hdr.add_child(title_lbl)

	# ------------------------------------------------------------------
	# SECTION 1: DIABLO / WOW CHARACTER SHOWCASE + SURROUNDING SLOTS
	# ------------------------------------------------------------------
	var char_panel := PanelContainer.new()
	char_panel.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.07, 0.11, 0.95), Color(0.52, 0.39, 0.22, 0.90), 2, 12, 8))
	main_vb.add_child(char_panel)

	var char_vb := VBoxContainer.new()
	char_vb.add_theme_constant_override("separation", 6)
	char_panel.add_child(char_vb)

	var char_row := HBoxContainer.new()
	char_row.alignment = BoxContainer.ALIGNMENT_CENTER
	char_row.add_theme_constant_override("separation", 12)
	char_vb.add_child(char_row)

	# LEFT COLUMN OF CHARACTER: Head, Armor, Cloak
	var left_col := VBoxContainer.new()
	left_col.alignment = BoxContainer.ALIGNMENT_CENTER
	left_col.add_theme_constant_override("separation", 8)
	char_row.add_child(left_col)
	left_col.add_child(_create_equip_slot_widget("head", "سرپوش"))
	left_col.add_child(_create_equip_slot_widget("armor", "زره"))
	left_col.add_child(_create_equip_slot_widget("accessory", "شنل"))

	# CENTER: LIVE ANIMATED 2D PAPER-DOLL CHARACTER STAGE
	var stage_frame := PanelContainer.new()
	stage_frame.custom_minimum_size = Vector2(210, 232)
	stage_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_frame.add_theme_stylebox_override("panel", _make_box(Color(0.04, 0.035, 0.06, 0.98), Color(0.70, 0.52, 0.24, 0.88), 2, 12, 4))
	char_row.add_child(stage_frame)

	_preview_stage = Control.new()
	_preview_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preview_stage.custom_minimum_size = Vector2(198, 220)
	_preview_stage.clip_contents = true
	stage_frame.add_child(_preview_stage)

	for lname in SSNE3DPlayer.LAYER_NAMES:
		var tr := TextureRect.new()
		tr.name = "PrevLayer_" + str(lname)
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var at := AtlasTexture.new()
		at.region = Rect2(0, 0, 128, 128)
		tr.texture = at
		_preview_stage.add_child(tr)
		_preview_layers[lname] = tr
		_preview_atlases[lname] = at

	# RIGHT COLUMN OF CHARACTER: Weapon, Shield
	var right_col := VBoxContainer.new()
	right_col.alignment = BoxContainer.ALIGNMENT_CENTER
	right_col.add_theme_constant_override("separation", 12)
	char_row.add_child(right_col)
	right_col.add_child(_create_equip_slot_widget("weapon", "سلاح"))
	right_col.add_child(_create_equip_slot_widget("shield", "سپر"))

	# Total character combat stats bar
	_stats_lbl = Label.new()
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_lbl.add_theme_font_size_override("font_size", 12)
	_stats_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.46, 1.0))
	char_vb.add_child(_stats_lbl)

	# ------------------------------------------------------------------
	# MIDDLE SECTION: ITEM INSPECTOR (NAME, IDENTITY, STATS & CONTROLS)
	# ------------------------------------------------------------------
	_inspector_panel = PanelContainer.new()
	_inspector_panel.add_theme_stylebox_override("panel", _make_box(Color(0.09, 0.075, 0.12, 0.96), Color(0.68, 0.52, 0.24, 0.92), 2, 10, 8))
	main_vb.add_child(_inspector_panel)

	var insp_vb := VBoxContainer.new()
	insp_vb.add_theme_constant_override("separation", 5)
	_inspector_panel.add_child(insp_vb)

	var insp_top := HBoxContainer.new()
	insp_top.add_theme_constant_override("separation", 10)
	insp_vb.add_child(insp_top)

	var icon_box := PanelContainer.new()
	icon_box.custom_minimum_size = Vector2(62, 62)
	icon_box.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.045, 0.07, 1.0), Color(0.75, 0.58, 0.28, 0.9), 2, 8, 2))
	insp_top.add_child(icon_box)

	_insp_icon = TextureRect.new()
	_insp_icon.custom_minimum_size = Vector2(54, 54)
	_insp_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_insp_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_insp_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_box.add_child(_insp_icon)

	var insp_text_vb := VBoxContainer.new()
	insp_text_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	insp_text_vb.add_theme_constant_override("separation", 2)
	insp_top.add_child(insp_text_vb)

	_insp_title = Label.new()
	_insp_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_insp_title.add_theme_font_size_override("font_size", 14)
	_insp_title.text = "روی یک آیتم بزنید تا جزئیات و هویت آن نمایش داده شود"
	insp_text_vb.add_child(_insp_title)

	_insp_meta = Label.new()
	_insp_meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_insp_meta.add_theme_font_size_override("font_size", 11)
	_insp_meta.add_theme_color_override("font_color", Color(0.76, 0.72, 0.66, 0.95))
	insp_text_vb.add_child(_insp_meta)

	_insp_stats = Label.new()
	_insp_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_insp_stats.add_theme_font_size_override("font_size", 12)
	_insp_stats.add_theme_color_override("font_color", Color(0.56, 0.94, 0.62, 1.0))
	insp_text_vb.add_child(_insp_stats)

	_insp_lore = Label.new()
	_insp_lore.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_insp_lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_lore.add_theme_font_size_override("font_size", 11)
	_insp_lore.add_theme_color_override("font_color", Color(0.86, 0.80, 0.70, 0.92))
	insp_vb.add_child(_insp_lore)

	var insp_btns := HBoxContainer.new()
	insp_btns.add_theme_constant_override("separation", 8)
	insp_vb.add_child(insp_btns)

	_insp_btn_primary = Button.new()
	_insp_btn_primary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_btn_primary.custom_minimum_size = Vector2(0, 34)
	_style_btn(_insp_btn_primary, Color(0.16, 0.30, 0.14, 0.98), Color(0.54, 0.90, 0.44, 0.98), 13, 8)
	_insp_btn_primary.pressed.connect(_on_inspector_primary_pressed)
	insp_btns.add_child(_insp_btn_primary)

	_insp_btn_secondary = Button.new()
	_insp_btn_secondary.custom_minimum_size = Vector2(120, 34)
	_insp_btn_secondary.text = "تست حرکت سلاح"
	_style_btn(_insp_btn_secondary, Color(0.28, 0.14, 0.08, 0.98), Color(0.96, 0.66, 0.26, 0.98), 12, 8)
	_insp_btn_secondary.pressed.connect(_on_test_weapon_swing_pressed)
	insp_btns.add_child(_insp_btn_secondary)

	# ------------------------------------------------------------------
	# SECTION 2: BAG / INVENTORY GRID (DROP ZONE FOR UNEQUIPPING!)
	# ------------------------------------------------------------------
	_bag_drop_zone = PanelContainer.new()
	_bag_drop_zone.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bag_drop_style = _make_box(Color(0.065, 0.06, 0.09, 0.95), Color(0.48, 0.37, 0.22, 0.88), 2, 12, 8)
	_bag_drop_zone.add_theme_stylebox_override("panel", _bag_drop_style)
	main_vb.add_child(_bag_drop_zone)

	var bag_vb := VBoxContainer.new()
	bag_vb.add_theme_constant_override("separation", 6)
	_bag_drop_zone.add_child(bag_vb)

	var bag_hdr := HBoxContainer.new()
	bag_vb.add_child(bag_hdr)

	var hint_lbl := Label.new()
	hint_lbl.text = "💡 نگه‌داشتن انگشت روی آیتم = کشیدن و رها کردن"
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hint_lbl.add_theme_font_size_override("font_size", 11)
	hint_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.96, 0.92))
	bag_hdr.add_child(hint_lbl)

	_bag_title_lbl = Label.new()
	_bag_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bag_title_lbl.add_theme_font_size_override("font_size", 13)
	_bag_title_lbl.add_theme_color_override("font_color", Color(0.96, 0.80, 0.42, 1.0))
	bag_hdr.add_child(_bag_title_lbl)

	var bag_scroll := ScrollContainer.new()
	bag_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bag_vb.add_child(bag_scroll)

	_bag_grid = GridContainer.new()
	_bag_grid.columns = 5
	_bag_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag_grid.add_theme_constant_override("h_separation", 8)
	_bag_grid.add_theme_constant_override("v_separation", 8)
	bag_scroll.add_child(_bag_grid)

	# ------------------------------------------------------------------
	# FLOATING TOUCH DRAG GHOST (ALWAYS ON TOP OF MODAL)
	# ------------------------------------------------------------------
	_drag_ghost = PanelContainer.new()
	_drag_ghost.custom_minimum_size = Vector2(74, 74)
	_drag_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_ghost.z_index = 50
	_drag_ghost.add_theme_stylebox_override("panel", _make_box(Color(0.14, 0.11, 0.06, 0.96), Color(1.0, 0.84, 0.34, 1.0), 3, 12, 4))
	_drag_ghost.visible = false
	add_child(_drag_ghost)

	_drag_ghost_icon = TextureRect.new()
	_drag_ghost_icon.custom_minimum_size = Vector2(62, 62)
	_drag_ghost_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_drag_ghost_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_drag_ghost_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_drag_ghost_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_ghost.add_child(_drag_ghost_icon)

	_drag_hint_lbl = Label.new()
	_drag_hint_lbl.visible = false
	_drag_hint_lbl.z_index = 51
	_drag_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_hint_lbl.add_theme_font_size_override("font_size", 12)
	_drag_hint_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65, 1.0))
	add_child(_drag_hint_lbl)


func _create_equip_slot_widget(slot: String, label_fa: String) -> Control:
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 2)

	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(72, 72)
	var sb := _make_box(Color(0.08, 0.07, 0.11, 0.96), Color(0.52, 0.40, 0.24, 0.90), 2, 10, 4)
	p.add_theme_stylebox_override("panel", sb)
	vb.add_child(p)

	var ic := TextureRect.new()
	ic.custom_minimum_size = Vector2(60, 60)
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(ic)

	var lbl := Label.new()
	lbl.text = label_fa
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.82, 0.60, 0.96))
	vb.add_child(lbl)

	var s_cap: String = slot
	p.gui_input.connect(func(ev: InputEvent) -> void:
		_on_slot_gui_input(ev, "equip", s_cap, "")
	)

	_equip_slot_panels[slot] = p
	_equip_slot_icons[slot] = ic
	_equip_slot_borders[slot] = sb
	return vb


func _process(delta: float) -> void:
	if not visible or _player == null:
		return

	# Animate live 2D paper-doll character preview smoothly (Idle breathing loop)
	_preview_timer += delta
	if _preview_timer >= 0.19:
		_preview_timer -= 0.19
		_preview_frame = (_preview_frame + 1) % 8
		for lname in _preview_atlases.keys():
			var at: AtlasTexture = _preview_atlases[lname] as AtlasTexture
			if at != null:
				at.region = Rect2(_preview_frame * 128, 0, 128, 128)

	# Touch Press-and-Hold detector (200ms hold lifts item into Drag Mode!)
	if _press_active and not _drag_active:
		_press_timer += delta
		if _press_timer >= HOLD_TO_DRAG_SEC:
			_begin_drag()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if not _press_active and not _drag_active:
		return

	if event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _drag_active:
			_update_drag_pos(sd.position)
			get_viewport().set_input_as_handled()
		elif sd.position.distance_to(_press_pos) > 20.0:
			if _drag_source == "equip":
				_begin_drag()
				_update_drag_pos(sd.position)
			else:
				# User is scrolling the bag naturally; cancel press-hold
				_press_active = false
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _drag_active:
			_update_drag_pos(mm.position)
		elif _press_active and mm.position.distance_to(_press_pos) > 16.0:
			_begin_drag()
			_update_drag_pos(mm.position)
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if not st.pressed:
			_finish_press_or_drag(st.position)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_finish_press_or_drag(mb.position)


func _on_slot_gui_input(ev: InputEvent, source: String, slot_name: String, bag_item_id: String) -> void:
	var pressed: bool = false
	var gpos: Vector2 = Vector2.ZERO
	if ev is InputEventScreenTouch:
		var st := ev as InputEventScreenTouch
		if st.pressed:
			pressed = true
			gpos = st.position
	elif ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			pressed = true
			gpos = mb.global_position
	if not pressed or _player == null:
		return

	var iid: String = bag_item_id if source == "bag" else str(_player.visual_gear.get(slot_name, ""))
	if iid.is_empty():
		return

	_press_active = true
	_press_timer = 0.0
	_press_pos = gpos
	_drag_active = false
	_drag_item_id = iid
	_drag_source = source
	_drag_source_slot = slot_name


func _begin_drag() -> void:
	if _drag_item_id.is_empty():
		_press_active = false
		return
	_drag_active = true
	var info: Dictionary = SSNEItemCatalog.get_item(_drag_item_id)
	_drag_ghost_icon.texture = _get_icon_tex(str(info.get("icon", "")))
	_drag_ghost.visible = true
	_drag_hint_lbl.visible = true
	if _drag_source == "bag":
		var target_slot: String = str(info.get("slot", ""))
		_drag_hint_lbl.text = "رها کن روی: %s" % SSNEItemCatalog.get_slot_label_fa(target_slot)
	else:
		_drag_hint_lbl.text = "رها کن داخل کیف"
	_update_drag_pos(_press_pos)
	_highlight_drop_targets(true)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("ui_click", -5.0, 1.18)


func _update_drag_pos(screen_pos: Vector2) -> void:
	_drag_ghost.global_position = screen_pos - Vector2(37.0, 37.0)
	_drag_hint_lbl.global_position = screen_pos + Vector2(-46.0, -60.0)


func _finish_press_or_drag(release_pos: Vector2) -> void:
	var was_dragging: bool = _drag_active
	var iid: String = _drag_item_id
	var src: String = _drag_source
	var src_slot: String = _drag_source_slot

	_cancel_drag()

	if _player == null or iid.is_empty():
		return

	if was_dragging:
		var info: Dictionary = SSNEItemCatalog.get_item(iid)
		var target_slot: String = str(info.get("slot", ""))
		if src == "bag":
			var sp: PanelContainer = _equip_slot_panels.get(target_slot, null) as PanelContainer
			var dropped_on_slot: bool = false
			if sp != null and sp.get_global_rect().grow(24.0).has_point(release_pos):
				dropped_on_slot = true
			elif _preview_stage != null and _preview_stage.get_global_rect().has_point(release_pos):
				# Also allow dropping directly onto the character portrait to auto-equip!
				dropped_on_slot = true
			if dropped_on_slot:
				_player.equip_item_from_bag(iid)
				_select_item(iid, "equip", target_slot)
				refresh_all()
		elif src == "equip":
			if _bag_drop_zone != null and _bag_drop_zone.get_global_rect().grow(14.0).has_point(release_pos):
				_player.unequip_slot_to_bag(src_slot)
				_select_item(iid, "bag", "")
				refresh_all()
	else:
		# Clean tap/click -> Inspect item!
		_select_item(iid, src, src_slot)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("ui_click", -6.0, 1.0)


func _cancel_drag() -> void:
	_press_active = false
	_press_timer = 0.0
	_drag_active = false
	if _drag_ghost != null:
		_drag_ghost.visible = false
	if _drag_hint_lbl != null:
		_drag_hint_lbl.visible = false
	_highlight_drop_targets(false)


func _highlight_drop_targets(active: bool) -> void:
	if not active:
		_refresh_slot_borders()
		if _bag_drop_style != null:
			_bag_drop_style.border_color = Color(0.48, 0.37, 0.22, 0.88)
			_bag_drop_style.set_border_width_all(2)
		return

	if _drag_source == "bag":
		var info: Dictionary = SSNEItemCatalog.get_item(_drag_item_id)
		var target_slot: String = str(info.get("slot", ""))
		var sb: StyleBoxFlat = _equip_slot_borders.get(target_slot, null) as StyleBoxFlat
		if sb != null:
			sb.border_color = Color(0.32, 1.0, 0.56, 1.0)
			sb.set_border_width_all(4)
	elif _drag_source == "equip" and _bag_drop_style != null:
		_bag_drop_style.border_color = Color(0.32, 1.0, 0.56, 1.0)
		_bag_drop_style.set_border_width_all(4)


func _select_item(item_id: String, source: String, slot_name: String) -> void:
	_selected_item_id = item_id
	_selected_source = source
	_selected_slot = slot_name
	_update_inspector()


func _on_inspector_primary_pressed() -> void:
	if _player == null or _selected_item_id.is_empty():
		return
	if _selected_source == "bag":
		var info: Dictionary = SSNEItemCatalog.get_item(_selected_item_id)
		var slot_name: String = str(info.get("slot", ""))
		if _player.equip_item_from_bag(_selected_item_id):
			_select_item(_selected_item_id, "equip", slot_name)
			refresh_all()
	elif _selected_source == "equip":
		if _player.unequip_slot_to_bag(_selected_slot):
			_select_item(_selected_item_id, "bag", "")
			refresh_all()


func _on_test_weapon_swing_pressed() -> void:
	if _player == null:
		return
	# Play a live preview of one of the equipped weapon's 3 randomized swing sounds!
	var wtype: String = _player.get_equipped_weapon_type()
	if SSNEAudio != null:
		if wtype.is_empty():
			SSNEAudio.play_sfx("hit_unarmed", -2.0, 1.0)
		else:
			var mv: int = (randi() % 3) + 1
			SSNEAudio.play_sfx("swing_%s_%d" % [wtype, mv], -1.5, 1.0)
			var mname: String = SSNEItemCatalog.get_move_name_fa(wtype, mv)
			_player.combat_feedback.emit("صدای حرکت: %s" % mname)


func refresh_all() -> void:
	if _player == null:
		return
	_update_character_preview()
	_refresh_slot_borders()
	_rebuild_bag_grid()
	_update_inspector()

	var st: Dictionary = _player.get_combat_stats()
	var wlbl: String = SSNEItemCatalog.get_weapon_type_label_fa(str(st["weapon_type"]))
	if _stats_lbl != null:
		_stats_lbl.text = "سلاح: %s  |  آسیب +%d  |  دفاع +%d  |  سرعت %.2fx  |  دفع %d%%" % [
			wlbl, int(st["dmg"]), int(st["def"]), float(st["speed_mult"]), int(round(float(st["block_chance"]) * 100.0))
		]


func _update_character_preview() -> void:
	if _player == null:
		return
	var order_front: Array = ["cloak", "body", "armor", "head", "shield", "weapon"]
	var order_back: Array = ["weapon", "shield", "body", "cloak", "armor", "head"]
	var active_order: Array = order_back if _preview_back else order_front

	var layer_to_slot: Dictionary = {
		"armor": "armor", "head": "head", "cloak": "accessory", "shield": "shield", "weapon": "weapon",
	}

	for idx in range(active_order.size()):
		var lname: String = str(active_order[idx])
		var tr: TextureRect = _preview_layers.get(lname, null) as TextureRect
		var at: AtlasTexture = _preview_atlases.get(lname, null) as AtlasTexture
		if tr == null or at == null:
			continue
		_preview_stage.move_child(tr, idx)
		var sheet_tex: Texture2D = _player.get_layer_texture(lname, _preview_back)
		at.atlas = sheet_tex
		at.region = Rect2(_preview_frame * 128, 0, 128, 128)

		if lname == "body":
			tr.visible = (sheet_tex != null)
			tr.modulate = Color(1, 1, 1, 1)
		else:
			var slot: String = str(layer_to_slot[lname])
			var iid: String = str(_player.visual_gear.get(slot, ""))
			if iid.is_empty() or sheet_tex == null:
				tr.visible = false
			else:
				tr.visible = true
				var info: Dictionary = SSNEItemCatalog.get_item(iid)
				tr.modulate = info.get("tint", Color(1, 1, 1, 1)) as Color


func _refresh_slot_borders() -> void:
	if _player == null:
		return
	for slot in _equip_slot_panels.keys():
		var iid: String = str(_player.visual_gear.get(slot, ""))
		var ic: TextureRect = _equip_slot_icons.get(slot, null) as TextureRect
		var sb: StyleBoxFlat = _equip_slot_borders.get(slot, null) as StyleBoxFlat
		if ic == null or sb == null:
			continue
		if iid.is_empty():
			ic.texture = null
			sb.bg_color = Color(0.06, 0.055, 0.085, 0.92)
			sb.border_color = Color(0.36, 0.28, 0.18, 0.72)
			sb.set_border_width_all(2)
		else:
			var info: Dictionary = SSNEItemCatalog.get_item(iid)
			ic.texture = _get_icon_tex(str(info.get("icon", "")))
			var rcol: Color = SSNEItemCatalog.get_rarity_color(str(info.get("rarity", "معمولی")))
			sb.bg_color = Color(0.11, 0.095, 0.14, 0.98)
			sb.border_color = Color(1.0, 0.90, 0.45, 1.0) if (_selected_source == "equip" and _selected_slot == slot) else rcol
			sb.set_border_width_all(3 if (_selected_source == "equip" and _selected_slot == slot) else 2)


func _rebuild_bag_grid() -> void:
	if _bag_grid == null or _player == null:
		return
	for ch in _bag_grid.get_children():
		ch.queue_free()

	var count: int = _player.bag_items.size()
	var total_cells: int = maxi(TOTAL_BAG_SLOTS, count)
	if _bag_title_lbl != null:
		_bag_title_lbl.text = "🎒 کوله پشتی (%d/%d)" % [count, total_cells]

	for i in range(total_cells):
		var cell := PanelContainer.new()
		cell.custom_minimum_size = Vector2(0, 82)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		if i < count:
			var iid: String = str(_player.bag_items[i])
			var info: Dictionary = SSNEItemCatalog.get_item(iid)
			var rcol: Color = SSNEItemCatalog.get_rarity_color(str(info.get("rarity", "معمولی")))
			var is_sel: bool = (_selected_source == "bag" and _selected_item_id == iid)
			cell.add_theme_stylebox_override("panel", _make_box(
				Color(0.12, 0.10, 0.16, 0.98) if is_sel else Color(0.09, 0.08, 0.12, 0.95),
				Color(1.0, 0.90, 0.45, 1.0) if is_sel else rcol,
				3 if is_sel else 2, 9, 3
			))

			var cvb := VBoxContainer.new()
			cvb.alignment = BoxContainer.ALIGNMENT_CENTER
			cvb.add_theme_constant_override("separation", 1)
			cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(cvb)

			var ic := TextureRect.new()
			ic.custom_minimum_size = Vector2(54, 54)
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.texture = _get_icon_tex(str(info.get("icon", "")))
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cvb.add_child(ic)

			var tag := Label.new()
			var wtype: String = str(info.get("weapon_type", ""))
			tag.text = SSNEItemCatalog.get_weapon_type_label_fa(wtype) if not wtype.is_empty() else SSNEItemCatalog.get_slot_label_fa(str(info.get("slot", "")))
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tag.add_theme_font_size_override("font_size", 10)
			tag.add_theme_color_override("font_color", rcol)
			tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cvb.add_child(tag)

			var cap_id: String = iid
			cell.gui_input.connect(func(ev: InputEvent) -> void:
				_on_slot_gui_input(ev, "bag", "", cap_id)
			)
		else:
			cell.add_theme_stylebox_override("panel", _make_box(Color(0.05, 0.048, 0.07, 0.72), Color(0.24, 0.20, 0.16, 0.55), 1, 9, 3))

		_bag_grid.add_child(cell)


func _update_inspector() -> void:
	if _selected_item_id.is_empty():
		_insp_icon.texture = null
		_insp_title.text = "یک آیتم از کیف یا روی کاراکتر انتخاب کنید"
		_insp_meta.text = ""
		_insp_stats.text = ""
		_insp_lore.text = ""
		_insp_btn_primary.visible = false
		return

	var info: Dictionary = SSNEItemCatalog.get_item(_selected_item_id)
	if info.is_empty():
		return

	var rname: String = str(info.get("rarity", "معمولی"))
	var rcol: Color = SSNEItemCatalog.get_rarity_color(rname)
	var slot: String = str(info.get("slot", ""))
	var wtype: String = str(info.get("weapon_type", ""))

	_insp_icon.texture = _get_icon_tex(str(info.get("icon", "")))
	_insp_title.text = str(info.get("name_fa", _selected_item_id))
	_insp_title.add_theme_color_override("font_color", rcol)

	var kind_lbl: String = SSNEItemCatalog.get_weapon_type_label_fa(wtype) if not wtype.is_empty() else SSNEItemCatalog.get_slot_label_fa(slot)
	_insp_meta.text = "شناسه: %s  |  رده: %s  |  نوع: %s" % [str(info.get("code", "ITM")), rname, kind_lbl]

	var parts: Array = []
	if int(info.get("dmg", 0)) > 0:
		parts.append("آسیب +%d" % int(info["dmg"]))
	if int(info.get("def", 0)) > 0:
		parts.append("دفاع +%d" % int(info["def"]))
	if slot == "weapon":
		parts.append("سرعت %.2fx" % float(info.get("speed_mult", 1.0)))
		parts.append("برد %.1fم" % float(info.get("reach", 3.8)))
	if float(info.get("crit_bonus", 0.0)) > 0.0:
		parts.append("بحرانی +%d%%" % int(round(float(info["crit_bonus"]) * 100.0)))
	if float(info.get("block_chance", 0.0)) > 0.0:
		parts.append("شانس دفع +%d%%" % int(round(float(info["block_chance"]) * 100.0)))
	_insp_stats.text = "  •  ".join(parts)
	_insp_lore.text = "هویت: " + str(info.get("lore_fa", ""))

	_insp_btn_primary.visible = true
	if _selected_source == "bag":
		_insp_btn_primary.text = "⚔ تجهیز روی کاراکتر (%s)" % SSNEItemCatalog.get_slot_label_fa(slot)
		_style_btn(_insp_btn_primary, Color(0.15, 0.30, 0.14, 0.98), Color(0.52, 0.92, 0.44, 0.98), 13, 8)
	else:
		_insp_btn_primary.text = "🎒 برداشتن و گذاشتن در کیف"
		_style_btn(_insp_btn_primary, Color(0.32, 0.12, 0.10, 0.98), Color(0.92, 0.44, 0.34, 0.98), 13, 8)
