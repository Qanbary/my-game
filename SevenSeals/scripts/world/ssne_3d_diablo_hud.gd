class_name SSNE3DDiabloHUD
extends CanvasLayer
## Seven Seals — Phase 4: Full Diablo IV Dark-Iron & Crimson Mobile HUD
## Reusable across all Book I 3D regions:
## - Ultra-slim Top Dark-Iron Plate (Region Title, Active Quest Objective, XP bar, Siglos & single Systems Drawer button)
## - Bottom-Center Sculpted Diablo IV Blood HP Orb + Quick Heal Potion + Gold Stamina/Seal Orb
## - Locked LTR Thumb Ergonomics (Bottom-Left Joystick, Bottom-Right 2x2 Combat/Seal/Interact cluster)
## - Collapsible Tabbed Systems Drawer (مأموریت | شخصیت | کوله و مُهر | سیستم) wired to live autoloads

signal interact_requested()
signal save_requested()
signal main_menu_requested()
signal sanctuary_heal_requested()
signal camera_zoom_requested()

const WORLD_MAP_MODAL = preload("res://scripts/world/ssne_world_map_modal.gd")
const LONG_PRESS_TOOLTIP = preload("res://scripts/world/ssne_tooltip_popup.gd")
const CLASS_CATALOG = preload("res://scripts/world/ssne_class_ability_catalog.gd")

const WoWMath = preload("res://scripts/world/ssne_wow_combat_math.gd")
const POTION_COOLDOWN_SEC: float = 8.0

var region_title_fa: String = "آبادی پارس — ۵۰۰ پ.م"
var chapter_lore_fa: String = "فصل ۱: سنگ بی‌نام — هفت خط کهن در دل سنگ سیاه میدان پارس بیدار شده است."

var _player: SSNE3DPlayer = null
var _hp_orb: SSNEDiabloOrb = null
var _stam_orb: SSNEDiabloOrb = null
var _avatar_vital_gauge: Control = null
var _vital_readout_lbl: Label = null
var _vital_res_label_fa: String = "نفس"
var _vital_res_color: Color = Color(0.20, 0.84, 0.92, 1.0)
var _cached_vital_sig: String = ""
var _cached_buff_txt: String = ""
var _low_hp_edge: Panel = null
var _low_hp_pulse_t: float = 0.0
var _xp_bar: ProgressBar = null
var _region_lbl: Label = null
var _quest_lbl: Label = null
var _coin_lvl_lbl: Label = null
var _feedback_lbl: Label = null
var _feedback_timer: float = 0.0
var _potion_cd: float = 0.0

var _btn_interact: Button = null
var _btn_seal: Button = null
var _btn_potion: Button = null
var _btn_gear_icon: Button = null
var _btn_attack: Button = null
var _aa_panel: PanelContainer = null
var _aa_swing_bar: ProgressBar = null
var _aa_info_lbl: Label = null
var _aa_is_active: bool = false
var _btn_ab1: Button = null
var _btn_ab2: Button = null
var _btn_ab3: Button = null
var _btn_ab4: Button = null
var _btn_ab5: Button = null
var _ab_widgets: Dictionary = {}
var _ab_tex_cache: Dictionary = {}
var _cd_ring_tex: Texture2D = null
var _cd_flash_tex: Texture2D = null
var _tgt_panel: PanelContainer = null
var _tgt_lvl_lbl: Label = null
var _tgt_name_lbl: Label = null
var _tgt_range_lbl: Label = null
var _tgt_hp_bar: ProgressBar = null
var _tgt_hp_lbl: Label = null
var _tgt_debuff_hb: HBoxContainer = null
var _player_buff_lbl: Label = null
const HUD_LAYOUT_SAVE_PATH: String = "user://ssne_hud_layout.json"
const MOVE_DRAG_RADIUS: float = 68.0
const MOVE_DEADZONE: float = 8.0

var _touch_move_pad: Control = null
var _move_touch_idx: int = -1
var _move_origin: Vector2 = Vector2.ZERO
var _jump_tap_starts: Dictionary = {} # touch_idx -> {t: float, pos: Vector2}
var _last_jump_tap_time: float = 0.0
var _last_jump_tap_pos: Vector2 = Vector2.ZERO
var _move_active: bool = false
var _last_touch_event_msec: int = 0

# Universal Long-Press Floating Tooltip State
var _hud_tooltip: PanelContainer = null
var _lp_ctrl: Control = null
var _lp_timer: float = 0.0
var _lp_start_pos: Vector2 = Vector2.ZERO
var _lp_triggered: bool = false
var _lp_show_cb: Callable = Callable()

var _top_bar: PanelContainer = null
var _left_cluster: Control = null
var _right_cluster: Control = null
var _center_cluster: Control = null
var _camera_cluster: Control = null
var _map_cluster: Control = null
var _btn_map_open: Button = null
var _world_map_modal: Control = null
var _zone_quest_panel: PanelContainer = null
var _zone_quest_title: Label = null
var _zone_quest_body: Label = null
var _zone_quest_bar: ProgressBar = null
var _zone_check_accum: float = 0.0
var _active_zone_quest_id: String = ""
var _gps_tracked_quest_id: String = ""
var _gps_enabled_by_user: bool = false
var _gps_target_is_turn_in: bool = false
var _btn_camera_zoom: Button = null
var _cam_stage_lbl: Label = null

var _hud_edit_mode: bool = false
var _hud_edit_banner: PanelContainer = null
var _hud_edit_overlays: Dictionary = {} # group_key -> PanelContainer
var _hud_edit_selected_key: String = "center"
var _hud_edit_sel_lbl: Label = null
var _hud_edit_scale_slider: HSlider = null
var _hud_edit_syncing_slider: bool = false
var _hud_drag_key: String = ""
var _hud_drag_is_touch: bool = false
var _hud_drag_last_pos: Vector2 = Vector2.ZERO
var _hud_layout_cfg: Dictionary = {}

var _dlg_panel: PanelContainer = null
var _dlg_speaker: Label = null
var _dlg_body: Label = null
var _dlg_reward: Label = null

var _drawer_backdrop: ColorRect = null
var _drawer_panel: PanelContainer = null
var _drawer_content: VBoxContainer = null
var _drawer_tab_btns: Array = []
var _active_tab: int = 0

var _inventory_modal: SSNEDiabloInventoryModal = null
var _world_tap_handler: Callable = Callable()

# Enemy Corpse Loot Bag Popup
var _loot_panel: PanelContainer = null
var _loot_title_lbl: Label = null
var _loot_grid: GridContainer = null
var _loot_enemy: SSNE3DEnemy = null

# Vendor / Merchant Shop Modal
var _vendor_panel: PanelContainer = null
var _vendor_title_lbl: Label = null
var _vendor_gold_lbl: Label = null
var _vendor_grid: GridContainer = null
var _vendor_tab_buy_btn: Button = null
var _vendor_tab_sell_btn: Button = null
var _vendor_mode: String = "buy"
var _vendor_items_stock: Array = []


func setup(target_player: SSNE3DPlayer, region_title: String, chapter_lore: String = "") -> void:
	_player = target_player
	region_title_fa = region_title
	if not chapter_lore.is_empty():
		chapter_lore_fa = chapter_lore
	layer = 30
	_build_ui()
	_load_hud_layout()
	_apply_hud_layout()
	_connect_signals()
	refresh_stats()
	refresh_quest()
	if _player != null:
		var rs: Dictionary = _player.get_combat_resource_state()
		_on_combat_resource_changed(int(rs["type"]), float(rs["current"]), float(rs["max"]), bool(rs["in_combat"]), 0.0)
		_on_yellow_abilities_changed(_player.get_yellow_abilities_state())
		_on_target_frame_changed(_player.get_target_frame_info())


func _exit_tree() -> void:
	if SSNEPlayerState != null and SSNEPlayerState.stats_changed.is_connected(refresh_stats):
		SSNEPlayerState.stats_changed.disconnect(refresh_stats)
	if SSNEQuestSystem != null and SSNEQuestSystem.quest_updated.is_connected(_on_quest_updated):
		SSNEQuestSystem.quest_updated.disconnect(_on_quest_updated)


func _connect_signals() -> void:
	if SSNEPlayerState != null and not SSNEPlayerState.stats_changed.is_connected(refresh_stats):
		SSNEPlayerState.stats_changed.connect(refresh_stats)
	if SSNEQuestSystem != null and not SSNEQuestSystem.quest_updated.is_connected(_on_quest_updated):
		SSNEQuestSystem.quest_updated.connect(_on_quest_updated)
	if _player != null:
		if not _player.nearby_interactable_changed.is_connected(_on_nearby_interactable_changed):
			_player.nearby_interactable_changed.connect(_on_nearby_interactable_changed)
		if not _player.combat_feedback.is_connected(show_feedback):
			_player.combat_feedback.connect(show_feedback)
		if not _player.seal_cooldown_changed.is_connected(_on_seal_cooldown_changed):
			_player.seal_cooldown_changed.connect(_on_seal_cooldown_changed)
		if not _player.auto_attack_state_changed.is_connected(_on_auto_attack_state_changed):
			_player.auto_attack_state_changed.connect(_on_auto_attack_state_changed)
		if not _player.combat_resource_changed.is_connected(_on_combat_resource_changed):
			_player.combat_resource_changed.connect(_on_combat_resource_changed)
		if not _player.yellow_abilities_changed.is_connected(_on_yellow_abilities_changed):
			_player.yellow_abilities_changed.connect(_on_yellow_abilities_changed)
		if not _player.target_frame_changed.is_connected(_on_target_frame_changed):
			_player.target_frame_changed.connect(_on_target_frame_changed)


func _on_quest_updated(_q: String, _s: String) -> void:
	refresh_quest()
	if _drawer_panel != null and _drawer_panel.visible and _active_tab == 0:
		_render_drawer_tab(0)


func _process(delta: float) -> void:
	_step_long_press_tooltip(delta)
	_step_ability_ready_flashes(delta)
	if _feedback_timer > 0.0:
		_feedback_timer = maxf(0.0, _feedback_timer - delta)
		if _feedback_lbl != null:
			_feedback_lbl.modulate.a = clampf(_feedback_timer * 1.4, 0.0, 1.0)

	if _potion_cd > 0.0:
		_potion_cd = maxf(0.0, _potion_cd - delta)
		if _btn_potion != null:
			if _potion_cd > 0.05:
				_btn_potion.disabled = true
				_btn_potion.text = "%dث" % int(ceil(_potion_cd))
			else:
				_btn_potion.disabled = false
				_btn_potion.text = "🧪\nشفا"

	_update_proximity_quest_zone(delta)

	# Keep dual-ring avatar vital gauge smoothly synced with live HP & class energy (نفس)
	if SSNEPlayerState != null:
		var hp_cur: float = float(SSNEPlayerState.hp)
		var hp_max: float = maxf(1.0, float(SSNEPlayerState.max_hp))
		var en_cur: float = float(SSNEPlayerState.stamina)
		var en_max: float = maxf(1.0, float(SSNEPlayerState.max_stamina))
		if _avatar_vital_gauge != null:
			_avatar_vital_gauge.call("set_vitals", hp_cur, hp_max, en_cur, en_max)
			_avatar_vital_gauge.call("step_anim", delta)
		var hp_i: int = int(round(hp_cur))
		var hpm_i: int = int(round(hp_max))
		var en_i: int = int(round(en_cur))
		var enm_i: int = int(round(en_max))
		var sig: String = "%d/%d|%d/%d|%s" % [hp_i, hpm_i, en_i, enm_i, _vital_res_label_fa]
		if sig != _cached_vital_sig:
			_cached_vital_sig = sig
			if _vital_readout_lbl != null:
				_vital_readout_lbl.text = "❤ %d/%d  •  💨 %s %d/%d" % [hp_i, hpm_i, _vital_res_label_fa, en_i, enm_i]
		if _low_hp_edge != null:
			var hp_ratio: float = hp_cur / hp_max
			if hp_ratio <= 0.28 and hp_cur > 0.0:
				_low_hp_pulse_t += delta * 4.8
				_low_hp_edge.visible = true
				_low_hp_edge.modulate.a = 0.26 + 0.28 * (0.5 + 0.5 * sin(_low_hp_pulse_t))
			else:
				_low_hp_edge.visible = false
				_low_hp_pulse_t = 0.0
		if _hp_orb != null and _stam_orb != null:
			_hp_orb.set_values(hp_cur, hp_max)
			_stam_orb.set_values(en_cur, en_max)
	if _player != null and _player_buff_lbl != null and _player.has_method("get_active_tactical_buff_fa"):
		var btxt: String = str(_player.call("get_active_tactical_buff_fa"))
		if btxt != _cached_buff_txt:
			_cached_buff_txt = btxt
			_player_buff_lbl.visible = not btxt.is_empty()
			_player_buff_lbl.text = btxt


func _make_iron_box(bg: Color, border: Color, bw: int = 2, radius: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _style_iron_btn(btn: Button, bg: Color, border: Color, fsz: int = 14, radius: int = 8) -> void:
	btn.add_theme_stylebox_override("normal", _make_iron_box(bg, border, 2, radius))
	btn.add_theme_stylebox_override("hover", _make_iron_box(bg.lightened(0.14), border.lightened(0.14), 2, radius))
	btn.add_theme_stylebox_override("pressed", _make_iron_box(bg.darkened(0.16), border, 2, radius))
	btn.add_theme_stylebox_override("disabled", _make_iron_box(Color(0.07, 0.07, 0.09, 0.72), Color(0.28, 0.25, 0.22, 0.55), 1, radius))
	btn.add_theme_color_override("font_color", Color(0.96, 0.90, 0.78, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.52, 0.48, 0.85))
	btn.add_theme_font_size_override("font_size", fsz)


func _build_ui() -> void:
	var hud_root := Control.new()
	hud_root.name = "HUDRootLTR"
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_root)

	# ------------------------------------------------------------------
	# 0. INVISIBLE TOUCH-ANYWHERE FLOATING MOVEMENT PAD (BEHIND HUD)
	# ------------------------------------------------------------------
	_touch_move_pad = Control.new()
	_touch_move_pad.name = "FloatingTouchMovePad"
	_touch_move_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_move_pad.mouse_filter = Control.MOUSE_FILTER_PASS
	_touch_move_pad.gui_input.connect(_on_touch_move_pad_input)
	hud_root.add_child(_touch_move_pad)

	_low_hp_edge = Panel.new()
	_low_hp_edge.name = "LowHPEdgePulse"
	_low_hp_edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_low_hp_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_low_hp_edge.visible = false
	var edge_sb := StyleBoxFlat.new()
	edge_sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	edge_sb.border_color = Color(0.92, 0.08, 0.12, 0.85)
	edge_sb.set_border_width_all(14)
	edge_sb.border_blend = true
	_low_hp_edge.add_theme_stylebox_override("panel", edge_sb)
	hud_root.add_child(_low_hp_edge)

	# ------------------------------------------------------------------
	# 1. ULTRA-SLIM TOP DIABLO DARK-IRON HEADER (MAXIMUM 3D VIEWPORT)
	# ------------------------------------------------------------------
	_top_bar = PanelContainer.new()
	_top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_bar.offset_left = 14
	_top_bar.offset_top = 6
	_top_bar.offset_right = -14
	_top_bar.offset_bottom = 54
	_top_bar.add_theme_stylebox_override("panel", _make_iron_box(Color(0.05, 0.045, 0.065, 0.88), Color(0.62, 0.45, 0.22, 0.92), 2, 10))
	hud_root.add_child(_top_bar)
	var top_bar := _top_bar

	var top_vb := VBoxContainer.new()
	top_vb.add_theme_constant_override("separation", 3)
	top_bar.add_child(top_vb)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	top_vb.add_child(row1)

	# Single Collapsible Systems Drawer Button
	var btn_sys := Button.new()
	btn_sys.text = "☰ سیستم‌ها"
	btn_sys.custom_minimum_size = Vector2(98, 32)
	_style_iron_btn(btn_sys, Color(0.14, 0.10, 0.12, 0.96), Color(0.76, 0.56, 0.26, 0.95), 13, 8)
	btn_sys.pressed.connect(_toggle_systems_drawer)
	row1.add_child(btn_sys)


	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 1)
	row1.add_child(info_vb)

	_region_lbl = Label.new()
	_region_lbl.text = region_title_fa
	_region_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_region_lbl.add_theme_font_size_override("font_size", 13)
	_region_lbl.add_theme_color_override("font_color", Color(0.96, 0.80, 0.42, 1.0))
	info_vb.add_child(_region_lbl)

	_coin_lvl_lbl = Label.new()
	_coin_lvl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_coin_lvl_lbl.add_theme_font_size_override("font_size", 11)
	_coin_lvl_lbl.add_theme_color_override("font_color", Color(0.84, 0.78, 0.66, 0.95))
	info_vb.add_child(_coin_lvl_lbl)

	_quest_lbl = Label.new()
	_quest_lbl.visible = false
	top_vb.add_child(_quest_lbl)

	# Thin Lapis-Gold XP Progress Strip along bottom of Top Bar
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(0, 5)
	_xp_bar.show_percentage = false
	_xp_bar.add_theme_stylebox_override("background", _make_iron_box(Color(0.06, 0.06, 0.08, 1.0), Color(0.24, 0.20, 0.14, 0.8), 0, 2))
	_xp_bar.add_theme_stylebox_override("fill", _make_iron_box(Color(0.32, 0.56, 0.88, 1.0), Color(0.55, 0.78, 1.0, 1.0), 0, 2))
	top_vb.add_child(_xp_bar)

	# Floating Combat / System Feedback Banner
	_feedback_lbl = Label.new()
	_feedback_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_feedback_lbl.offset_top = 92
	_feedback_lbl.offset_bottom = 120
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.add_theme_font_size_override("font_size", 14)
	_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.46, 1.0))
	_feedback_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.03, 1.0))
	_feedback_lbl.add_theme_constant_override("outline_size", 4)
	hud_root.add_child(_feedback_lbl)

	# ------------------------------------------------------------------
	# 1B. WOW TARGET FRAME + LIVE DEBUFF STRIP (TOP-CENTER BELOW HEADER)
	# ------------------------------------------------------------------
	_tgt_panel = PanelContainer.new()
	_tgt_panel.anchor_left = 0.5
	_tgt_panel.anchor_right = 0.5
	_tgt_panel.anchor_top = 0.0
	_tgt_panel.anchor_bottom = 0.0
	_tgt_panel.offset_left = -162
	_tgt_panel.offset_right = 162
	_tgt_panel.offset_top = 92
	_tgt_panel.offset_bottom = 164
	_tgt_panel.visible = false
	_tgt_panel.add_theme_stylebox_override("panel", _make_iron_box(Color(0.06, 0.035, 0.045, 0.93), Color(0.84, 0.34, 0.22, 0.96), 2, 10))
	hud_root.add_child(_tgt_panel)

	var tgt_vb := VBoxContainer.new()
	tgt_vb.add_theme_constant_override("separation", 3)
	_tgt_panel.add_child(tgt_vb)

	var tgt_hdr := HBoxContainer.new()
	tgt_hdr.add_theme_constant_override("separation", 6)
	tgt_vb.add_child(tgt_hdr)

	var btn_clr_tgt := Button.new()
	btn_clr_tgt.text = "✕"
	btn_clr_tgt.custom_minimum_size = Vector2(22, 20)
	_style_iron_btn(btn_clr_tgt, Color(0.18, 0.08, 0.08, 0.92), Color(0.68, 0.32, 0.26, 0.90), 10, 5)
	btn_clr_tgt.pressed.connect(func() -> void:
		if _player != null:
			_player.stop_auto_attack()
	)
	tgt_hdr.add_child(btn_clr_tgt)

	_tgt_range_lbl = Label.new()
	_tgt_range_lbl.text = "● در برد"
	_tgt_range_lbl.add_theme_font_size_override("font_size", 10)
	_tgt_range_lbl.add_theme_color_override("font_color", Color(0.42, 0.94, 0.56))
	tgt_hdr.add_child(_tgt_range_lbl)

	_tgt_name_lbl = Label.new()
	_tgt_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tgt_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tgt_name_lbl.add_theme_font_size_override("font_size", 13)
	_tgt_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.72))
	tgt_hdr.add_child(_tgt_name_lbl)

	_tgt_lvl_lbl = Label.new()
	_tgt_lvl_lbl.text = "Lv 1"
	_tgt_lvl_lbl.add_theme_font_size_override("font_size", 11)
	_tgt_lvl_lbl.add_theme_color_override("font_color", Color(1.0, 0.80, 0.30))
	tgt_hdr.add_child(_tgt_lvl_lbl)

	# Target Health Bar with centered HP/MaxHP overlay
	var hp_wrap := Control.new()
	hp_wrap.custom_minimum_size = Vector2(0, 18)
	tgt_vb.add_child(hp_wrap)

	_tgt_hp_bar = ProgressBar.new()
	_tgt_hp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tgt_hp_bar.min_value = 0.0
	_tgt_hp_bar.max_value = 100.0
	_tgt_hp_bar.value = 100.0
	_tgt_hp_bar.show_percentage = false
	var thp_bg := StyleBoxFlat.new()
	thp_bg.bg_color = Color(0.12, 0.04, 0.05, 0.96)
	thp_bg.set_corner_radius_all(4)
	var thp_fill := StyleBoxFlat.new()
	thp_fill.bg_color = Color(0.78, 0.12, 0.14, 1.0)
	thp_fill.set_corner_radius_all(4)
	_tgt_hp_bar.add_theme_stylebox_override("background", thp_bg)
	_tgt_hp_bar.add_theme_stylebox_override("fill", thp_fill)
	hp_wrap.add_child(_tgt_hp_bar)

	_tgt_hp_lbl = Label.new()
	_tgt_hp_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tgt_hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tgt_hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tgt_hp_lbl.add_theme_font_size_override("font_size", 11)
	_tgt_hp_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.94))
	_tgt_hp_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.02, 1.0))
	_tgt_hp_lbl.add_theme_constant_override("outline_size", 2)
	hp_wrap.add_child(_tgt_hp_lbl)

	# Live Target Debuff Strip (Armor Break, Bleeding, Slow, Stagger)
	_tgt_debuff_hb = HBoxContainer.new()
	_tgt_debuff_hb.alignment = BoxContainer.ALIGNMENT_END
	_tgt_debuff_hb.add_theme_constant_override("separation", 5)
	_tgt_debuff_hb.visible = false
	tgt_vb.add_child(_tgt_debuff_hb)

	# ------------------------------------------------------------------
	# 1C. ON-SCREEN CAMERA ZOOM CYCLE ICON (4 STAGES: CLOSE -> FAR -> BIRD'S-EYE)
	# ------------------------------------------------------------------
	_camera_cluster = Control.new()
	_camera_cluster.name = "CameraZoomCluster"
	_camera_cluster.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_camera_cluster.offset_left = 18
	_camera_cluster.offset_top = 86
	_camera_cluster.offset_right = 84
	_camera_cluster.offset_bottom = 152
	_camera_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(_camera_cluster)

	_btn_camera_zoom = Button.new()
	_btn_camera_zoom.set_anchors_preset(Control.PRESET_FULL_RECT)
	_btn_camera_zoom.tooltip_text = "تغییر فاصله دوربین (زوم)"
	_btn_camera_zoom.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cam_icon_path: String = "res://assets/icons/items/icon_hud_camera.png"
	if ResourceLoader.exists(cam_icon_path):
		_btn_camera_zoom.icon = load(cam_icon_path) as Texture2D
		_btn_camera_zoom.expand_icon = true
	else:
		_btn_camera_zoom.text = "📷"
	_style_iron_btn(_btn_camera_zoom, Color(0.11, 0.12, 0.17, 0.92), Color(0.86, 0.68, 0.30, 0.95), 22, 14)
	_btn_camera_zoom.pressed.connect(func() -> void: camera_zoom_requested.emit())
	_camera_cluster.add_child(_btn_camera_zoom)

	_cam_stage_lbl = Label.new()
	_cam_stage_lbl.text = "۱×"
	_cam_stage_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_cam_stage_lbl.offset_top = -18
	_cam_stage_lbl.offset_bottom = -2
	_cam_stage_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cam_stage_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cam_stage_lbl.add_theme_font_size_override("font_size", 10)
	_cam_stage_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56, 1.0))
	_cam_stage_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.04, 1.0))
	_cam_stage_lbl.add_theme_constant_override("outline_size", 3)
	_camera_cluster.add_child(_cam_stage_lbl)

	# ------------------------------------------------------------------
	# 1D. ON-SCREEN WORLD MAP ICON (OPENS MAP + TOP-RIGHT "!" QUEST DRAWER)
	# ------------------------------------------------------------------
	_map_cluster = Control.new()
	_map_cluster.name = "WorldMapCluster"
	_map_cluster.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_map_cluster.offset_left = 18
	_map_cluster.offset_top = 158
	_map_cluster.offset_right = 84
	_map_cluster.offset_bottom = 224
	_map_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(_map_cluster)

	_btn_map_open = Button.new()
	_btn_map_open.set_anchors_preset(Control.PRESET_FULL_RECT)
	_btn_map_open.tooltip_text = "نقشه جهان و مأموریت‌ها"
	_btn_map_open.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var map_icon_path: String = "res://assets/icons/items/icon_hud_map.png"
	if ResourceLoader.exists(map_icon_path):
		_btn_map_open.icon = load(map_icon_path) as Texture2D
		_btn_map_open.expand_icon = true
	else:
		_btn_map_open.text = "🗺"
	_style_iron_btn(_btn_map_open, Color(0.11, 0.14, 0.18, 0.94), Color(0.24, 0.78, 0.84, 0.95), 22, 14)
	_btn_map_open.pressed.connect(_toggle_world_map)
	_map_cluster.add_child(_btn_map_open)

	var map_badge := Label.new()
	map_badge.text = "نقشه"
	map_badge.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	map_badge.offset_top = -18
	map_badge.offset_bottom = -2
	map_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_badge.add_theme_font_size_override("font_size", 10)
	map_badge.add_theme_color_override("font_color", Color(0.96, 0.90, 0.64, 1.0))
	map_badge.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.04, 1.0))
	map_badge.add_theme_constant_override("outline_size", 3)
	_map_cluster.add_child(map_badge)

	# ------------------------------------------------------------------
	# 1E. PROXIMITY-TRIGGERED CONTEXTUAL QUEST CARD (ONLY VISIBLE INSIDE ACTIVE ZONE)
	# ------------------------------------------------------------------
	_zone_quest_panel = PanelContainer.new()
	_zone_quest_panel.name = "ProximityQuestCard"
	_zone_quest_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_zone_quest_panel.offset_left = -296
	_zone_quest_panel.offset_right = -16
	_zone_quest_panel.offset_top = 64
	_zone_quest_panel.offset_bottom = 176
	_zone_quest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone_quest_panel.visible = false
	_zone_quest_panel.add_theme_stylebox_override("panel", _make_iron_box(Color(0.055, 0.068, 0.088, 0.90), Color(0.24, 0.78, 0.84, 0.92), 2, 10))
	hud_root.add_child(_zone_quest_panel)

	var zq_m := MarginContainer.new()
	zq_m.add_theme_constant_override("margin_left", 10)
	zq_m.add_theme_constant_override("margin_right", 10)
	zq_m.add_theme_constant_override("margin_top", 7)
	zq_m.add_theme_constant_override("margin_bottom", 7)
	zq_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone_quest_panel.add_child(zq_m)

	var zq_vb := VBoxContainer.new()
	zq_vb.add_theme_constant_override("separation", 4)
	zq_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zq_m.add_child(zq_vb)

	_zone_quest_title = Label.new()
	_zone_quest_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_zone_quest_title.add_theme_font_size_override("font_size", 12)
	_zone_quest_title.add_theme_color_override("font_color", Color(0.96, 0.80, 0.44, 1.0))
	_zone_quest_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zq_vb.add_child(_zone_quest_title)

	_zone_quest_body = Label.new()
	_zone_quest_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_zone_quest_body.add_theme_font_size_override("font_size", 11)
	_zone_quest_body.add_theme_color_override("font_color", Color(0.95, 0.93, 0.86, 1.0))
	_zone_quest_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_zone_quest_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zq_vb.add_child(_zone_quest_body)

	_zone_quest_bar = ProgressBar.new()
	_zone_quest_bar.custom_minimum_size = Vector2(0, 6)
	_zone_quest_bar.show_percentage = false
	_zone_quest_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone_quest_bar.add_theme_stylebox_override("background", _make_iron_box(Color(0.05, 0.06, 0.08, 1.0), Color(0.32, 0.26, 0.16, 0.8), 1, 3))
	_zone_quest_bar.add_theme_stylebox_override("fill", _make_iron_box(Color(0.20, 0.76, 0.84, 1.0), Color(0.75, 0.96, 1.0, 0.9), 0, 3))
	zq_vb.add_child(_zone_quest_bar)

	# ------------------------------------------------------------------
	# 2. BOTTOM-LEFT CLUSTER: UTILITY, EQUIPMENT, HEAL, GUARD & DODGE
	#    (Fixed joystick removed — touch anywhere on open screen to move!)
	# ------------------------------------------------------------------
	_left_cluster = Control.new()
	_left_cluster.name = "LeftAbilityCluster"
	_left_cluster.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_left_cluster.offset_left = 18
	_left_cluster.offset_top = -156
	_left_cluster.offset_right = 214
	_left_cluster.offset_bottom = -16
	_left_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(_left_cluster)

	var left_grid := GridContainer.new()
	left_grid.columns = 2
	left_grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	left_grid.add_theme_constant_override("h_separation", 8)
	left_grid.add_theme_constant_override("v_separation", 8)
	_left_cluster.add_child(left_grid)

	_btn_gear_icon = Button.new()
	_btn_gear_icon.custom_minimum_size = Vector2(92, 62)
	_btn_gear_icon.tooltip_text = "تجهیزات و کیف"
	_btn_gear_icon.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bag_icon_path: String = "res://assets/icons/items/icon_hud_inventory.png"
	if ResourceLoader.exists(bag_icon_path):
		_btn_gear_icon.icon = load(bag_icon_path) as Texture2D
		_btn_gear_icon.expand_icon = true
	else:
		_btn_gear_icon.text = "🎒"
	_style_iron_btn(_btn_gear_icon, Color(0.18, 0.12, 0.06, 0.94), Color(0.94, 0.74, 0.30, 0.96), 16, 12)
	_btn_gear_icon.pressed.connect(_toggle_wardrobe_panel)
	left_grid.add_child(_btn_gear_icon)

	_btn_potion = Button.new()
	_btn_potion.text = "🧪 شفا"
	_btn_potion.custom_minimum_size = Vector2(92, 62)
	_style_iron_btn(_btn_potion, Color(0.10, 0.24, 0.14, 0.95), Color(0.46, 0.82, 0.46, 0.92), 13, 12)
	_btn_potion.pressed.connect(_on_quick_potion_pressed)
	left_grid.add_child(_btn_potion)

	var btn_guard := Button.new()
	btn_guard.text = "🛡 دفاع"
	btn_guard.custom_minimum_size = Vector2(92, 62)
	_style_iron_btn(btn_guard, Color(0.11, 0.21, 0.30, 0.94), Color(0.74, 0.84, 0.94, 0.95), 14, 12)
	btn_guard.button_down.connect(func() -> void:
		if _player != null and _player.has_method("set_guard_held"):
			_player.set_guard_held(true)
	)
	btn_guard.button_up.connect(func() -> void:
		if _player != null and _player.has_method("set_guard_held"):
			_player.set_guard_held(false)
	)
	left_grid.add_child(btn_guard)

	var btn_dodge := Button.new()
	btn_dodge.text = "⚡ جاخالی"
	btn_dodge.custom_minimum_size = Vector2(92, 62)
	_style_iron_btn(btn_dodge, Color(0.13, 0.12, 0.17, 0.95), Color(0.58, 0.48, 0.28, 0.95), 14, 12)
	btn_dodge.pressed.connect(func() -> void:
		if _player != null:
			_player.trigger_dodge()
	)
	left_grid.add_child(btn_dodge)

	# ------------------------------------------------------------------
	# 3. BOTTOM-CENTER CLUSTER: TWIN ORBS + SWING TIMER + COMBAT BUFF PILL
	# ------------------------------------------------------------------
	_center_cluster = Control.new()
	_center_cluster.name = "CenterOrbsCluster"
	_center_cluster.anchor_left = 0.5
	_center_cluster.anchor_right = 0.5
	_center_cluster.anchor_top = 1.0
	_center_cluster.anchor_bottom = 1.0
	_center_cluster.offset_left = -168
	_center_cluster.offset_right = 168
	_center_cluster.offset_top = -194
	_center_cluster.offset_bottom = -8
	_center_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(_center_cluster)

	var center_vb := VBoxContainer.new()
	center_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_vb.alignment = BoxContainer.ALIGNMENT_END
	center_vb.add_theme_constant_override("separation", 4)
	center_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center_cluster.add_child(center_vb)

	_player_buff_lbl = Label.new()
	_player_buff_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_player_buff_lbl.add_theme_font_size_override("font_size", 11)
	_player_buff_lbl.add_theme_color_override("font_color", Color(1.0, 0.74, 0.44))
	_player_buff_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.02, 1.0))
	_player_buff_lbl.add_theme_constant_override("outline_size", 3)
	_player_buff_lbl.visible = false
	center_vb.add_child(_player_buff_lbl)

	_aa_panel = PanelContainer.new()
	_aa_panel.visible = false
	_aa_panel.add_theme_stylebox_override("panel", _make_iron_box(Color(0.06, 0.04, 0.05, 0.90), Color(0.84, 0.62, 0.24, 0.94), 1, 8))
	center_vb.add_child(_aa_panel)

	var aa_vb := VBoxContainer.new()
	aa_vb.add_theme_constant_override("separation", 2)
	_aa_panel.add_child(aa_vb)

	_aa_info_lbl = Label.new()
	_aa_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aa_info_lbl.add_theme_font_size_override("font_size", 11)
	_aa_info_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.60))
	_aa_info_lbl.text = "⚔ حمله خودکار"
	aa_vb.add_child(_aa_info_lbl)

	_aa_swing_bar = ProgressBar.new()
	_aa_swing_bar.min_value = 0.0
	_aa_swing_bar.max_value = 100.0
	_aa_swing_bar.value = 0.0
	_aa_swing_bar.show_percentage = false
	_aa_swing_bar.custom_minimum_size = Vector2(0, 7)
	var aa_bg := StyleBoxFlat.new()
	aa_bg.bg_color = Color(0.12, 0.08, 0.06, 0.95)
	aa_bg.set_corner_radius_all(3)
	var aa_fill := StyleBoxFlat.new()
	aa_fill.bg_color = Color(0.94, 0.64, 0.18, 1.0)
	aa_fill.set_corner_radius_all(3)
	_aa_swing_bar.add_theme_stylebox_override("background", aa_bg)
	_aa_swing_bar.add_theme_stylebox_override("fill", aa_fill)
	aa_vb.add_child(_aa_swing_bar)

	var vital_holder := VBoxContainer.new()
	vital_holder.alignment = BoxContainer.ALIGNMENT_CENTER
	vital_holder.add_theme_constant_override("separation", 3)
	vital_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_vb.add_child(vital_holder)

	var gauge_center := CenterContainer.new()
	gauge_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vital_holder.add_child(gauge_center)

	var gauge := _AvatarDualVitalGauge.new()
	gauge.custom_minimum_size = Vector2(114, 114)
	gauge.mouse_filter = Control.MOUSE_FILTER_STOP
	gauge.set_avatar_texture(_load_ability_icon_tex("res://assets/icons/avatars/avatar_warrior_parsi.png"))
	gauge.set_energy_style(_vital_res_color, _vital_res_label_fa)
	gauge_center.add_child(gauge)
	_avatar_vital_gauge = gauge

	var readout_pill := PanelContainer.new()
	readout_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	readout_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rp_sb := _make_iron_box(Color(0.05, 0.04, 0.06, 0.88), Color(0.72, 0.54, 0.26, 0.90), 1, 10)
	rp_sb.content_margin_left = 10
	rp_sb.content_margin_right = 10
	rp_sb.content_margin_top = 2
	rp_sb.content_margin_bottom = 2
	readout_pill.add_theme_stylebox_override("panel", rp_sb)
	vital_holder.add_child(readout_pill)

	_vital_readout_lbl = Label.new()
	_vital_readout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vital_readout_lbl.add_theme_font_size_override("font_size", 10)
	_vital_readout_lbl.add_theme_color_override("font_color", Color(0.96, 0.90, 0.78, 1.0))
	_vital_readout_lbl.text = "❤ 100/100  •  💨 نفس 100/100"
	readout_pill.add_child(_vital_readout_lbl)

	# ------------------------------------------------------------------
	# 4. BOTTOM-RIGHT CLUSTER: ATTACK, YELLOW ABILITIES, FIRE SEAL & INTERACT
	# ------------------------------------------------------------------
	_right_cluster = Control.new()
	_right_cluster.name = "RightAbilityCluster"
	_right_cluster.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_right_cluster.offset_left = -426
	_right_cluster.offset_top = -208
	_right_cluster.offset_right = -16
	_right_cluster.offset_bottom = -14
	_right_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(_right_cluster)

	var right_vb := VBoxContainer.new()
	right_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	right_vb.alignment = BoxContainer.ALIGNMENT_END
	right_vb.add_theme_constant_override("separation", 6)
	_right_cluster.add_child(right_vb)

	_btn_interact = Button.new()
	_btn_interact.text = "تعامل"
	_btn_interact.custom_minimum_size = Vector2(0, 34)
	_btn_interact.disabled = true
	_style_iron_btn(_btn_interact, Color(0.28, 0.19, 0.07, 0.95), Color(0.94, 0.74, 0.32, 0.96), 13, 9)
	_btn_interact.pressed.connect(func() -> void: interact_requested.emit())
	right_vb.add_child(_btn_interact)

	_ensure_cd_ring_textures()
	var ab_hb := HBoxContainer.new()
	ab_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	ab_hb.add_theme_constant_override("separation", 14)
	right_vb.add_child(ab_hb)

	var ab1_slot := _create_circular_ability_slot(1, "res://assets/icons/abilities/warrior_wrath_flurry.png", Color(1.0, 0.38, 0.14, 1.0))
	ab_hb.add_child(ab1_slot)
	_btn_ab1 = (_ab_widgets[1] as Dictionary).get("btn") as Button

	var ab2_slot := _create_circular_ability_slot(2, "res://assets/icons/abilities/warrior_thunder_charge.png", Color(0.42, 0.86, 1.0, 1.0))
	ab_hb.add_child(ab2_slot)
	_btn_ab2 = (_ab_widgets[2] as Dictionary).get("btn") as Button

	var ab3_slot := _create_circular_ability_slot(3, "res://assets/icons/abilities/warrior_faravahar_covenant.png", Color(1.0, 0.84, 0.34, 1.0))
	ab_hb.add_child(ab3_slot)
	_btn_ab3 = (_ab_widgets[3] as Dictionary).get("btn") as Button

	var ab4_slot := _create_circular_ability_slot(4, "res://assets/icons/abilities/warrior_seven_lines.png", Color(1.0, 0.80, 0.30, 1.0))
	ab_hb.add_child(ab4_slot)
	_btn_ab4 = (_ab_widgets[4] as Dictionary).get("btn") as Button

	var ab5_slot := _create_circular_ability_slot(5, "res://assets/icons/abilities/warrior_execute.png", Color(0.92, 0.24, 0.30, 1.0))
	ab_hb.add_child(ab5_slot)
	_btn_ab5 = (_ab_widgets[5] as Dictionary).get("btn") as Button

	var act_hb := HBoxContainer.new()
	act_hb.add_theme_constant_override("separation", 8)
	right_vb.add_child(act_hb)

	_btn_seal = Button.new()
	_btn_seal.text = "✦ مُهر آتش"
	_btn_seal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_seal.custom_minimum_size = Vector2(92, 56)
	_btn_seal.visible = false
	_style_iron_btn(_btn_seal, Color(0.09, 0.17, 0.34, 0.95), Color(0.92, 0.72, 0.28, 0.96), 13, 10)
	_btn_seal.pressed.connect(func() -> void:
		if _player != null:
			_player.trigger_seal_burst()
	)
	act_hb.add_child(_btn_seal)

	_btn_attack = Button.new()
	_btn_attack.text = "⚔ ضربه"
	_btn_attack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_attack.custom_minimum_size = Vector2(120, 56)
	_style_iron_btn(_btn_attack, Color(0.36, 0.08, 0.09, 0.95), Color(0.88, 0.36, 0.22, 0.96), 15, 12)
	_btn_attack.pressed.connect(func() -> void:
		if _player != null:
			_player.trigger_attack()
	)
	act_hb.add_child(_btn_attack)

	# HUD Live Edit-Mode Top Control Banner (Position Drag + Live On-Screen Resize)
	_hud_edit_banner = PanelContainer.new()
	_hud_edit_banner.anchor_left = 0.5
	_hud_edit_banner.anchor_right = 0.5
	_hud_edit_banner.anchor_top = 0.0
	_hud_edit_banner.anchor_bottom = 0.0
	_hud_edit_banner.offset_left = -275
	_hud_edit_banner.offset_right = 275
	_hud_edit_banner.offset_top = 74
	_hud_edit_banner.offset_bottom = 152
	_hud_edit_banner.visible = false
	_hud_edit_banner.z_index = 45
	_hud_edit_banner.add_theme_stylebox_override("panel", _make_iron_box(Color(0.11, 0.08, 0.04, 0.97), Color(1.0, 0.84, 0.28, 1.0), 2, 10))
	hud_root.add_child(_hud_edit_banner)

	var eb_vb := VBoxContainer.new()
	eb_vb.add_theme_constant_override("separation", 5)
	_hud_edit_banner.add_child(eb_vb)

	var eb_hb := HBoxContainer.new()
	eb_hb.add_theme_constant_override("separation", 7)
	eb_vb.add_child(eb_hb)

	var btn_ed_done := Button.new()
	btn_ed_done.text = "✓ ذخیره"
	btn_ed_done.custom_minimum_size = Vector2(76, 30)
	_style_iron_btn(btn_ed_done, Color(0.14, 0.32, 0.14, 0.98), Color(0.52, 0.94, 0.48, 1.0), 12, 8)
	btn_ed_done.pressed.connect(func() -> void:
		_save_hud_layout()
		_set_hud_edit_mode(false)
		show_feedback("چیدمان و سایز منوها ذخیره شد!")
	)
	eb_hb.add_child(btn_ed_done)

	var btn_ed_reset := Button.new()
	btn_ed_reset.text = "↺ پیش‌فرض"
	btn_ed_reset.custom_minimum_size = Vector2(82, 30)
	_style_iron_btn(btn_ed_reset, Color(0.32, 0.10, 0.10, 0.98), Color(0.92, 0.42, 0.32, 1.0), 12, 8)
	btn_ed_reset.pressed.connect(func() -> void:
		_reset_hud_layout()
		_sync_hud_edit_size_controls()
		show_feedback("چیدمان و سایز به پیش‌فرض برگشت.")
	)
	eb_hb.add_child(btn_ed_reset)

	var ed_hint := Label.new()
	ed_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ed_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ed_hint.add_theme_font_size_override("font_size", 11)
	ed_hint.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72, 1.0))
	ed_hint.text = "✋ هر بخش را لمس و جابه‌جا کنید یا سایزش را تغییر دهید"
	eb_hb.add_child(ed_hint)

	var sz_hb := HBoxContainer.new()
	sz_hb.add_theme_constant_override("separation", 6)
	sz_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	eb_vb.add_child(sz_hb)

	var btn_sm := Button.new()
	btn_sm.text = "−"
	btn_sm.custom_minimum_size = Vector2(30, 26)
	_style_iron_btn(btn_sm, Color(0.18, 0.14, 0.10, 0.96), Color(0.86, 0.68, 0.34, 0.95), 14, 6)
	btn_sm.pressed.connect(func() -> void:
		_nudge_selected_hud_scale(-0.05)
	)
	sz_hb.add_child(btn_sm)

	_hud_edit_scale_slider = HSlider.new()
	_hud_edit_scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_edit_scale_slider.min_value = 0.65
	_hud_edit_scale_slider.max_value = 1.45
	_hud_edit_scale_slider.step = 0.05
	_hud_edit_scale_slider.value = 1.0
	_hud_edit_scale_slider.custom_minimum_size = Vector2(140, 22)
	_hud_edit_scale_slider.value_changed.connect(func(v: float) -> void:
		if _hud_edit_syncing_slider:
			return
		_set_selected_hud_scale(v)
	)
	sz_hb.add_child(_hud_edit_scale_slider)

	var btn_lg := Button.new()
	btn_lg.text = "+"
	btn_lg.custom_minimum_size = Vector2(30, 26)
	_style_iron_btn(btn_lg, Color(0.18, 0.14, 0.10, 0.96), Color(0.86, 0.68, 0.34, 0.95), 14, 6)
	btn_lg.pressed.connect(func() -> void:
		_nudge_selected_hud_scale(0.05)
	)
	sz_hb.add_child(btn_lg)

	_hud_edit_sel_lbl = Label.new()
	_hud_edit_sel_lbl.custom_minimum_size = Vector2(185, 22)
	_hud_edit_sel_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud_edit_sel_lbl.add_theme_font_size_override("font_size", 11)
	_hud_edit_sel_lbl.add_theme_color_override("font_color", Color(0.46, 0.94, 1.0, 1.0))
	_hud_edit_sel_lbl.text = "مدالیون آواتار: 100%"
	sz_hb.add_child(_hud_edit_sel_lbl)

	# ------------------------------------------------------------------
	# 5. SCULPTED DIALOGUE CARD
	# ------------------------------------------------------------------
	_dlg_panel = PanelContainer.new()
	_dlg_panel.visible = false
	_dlg_panel.anchor_left = 0.22
	_dlg_panel.anchor_right = 0.78
	_dlg_panel.anchor_top = 1.0
	_dlg_panel.anchor_bottom = 1.0
	_dlg_panel.offset_left = 0
	_dlg_panel.offset_right = 0
	_dlg_panel.offset_top = -270
	_dlg_panel.offset_bottom = -152
	_dlg_panel.add_theme_stylebox_override("panel", _make_iron_box(Color(0.055, 0.045, 0.065, 0.96), Color(0.80, 0.60, 0.28, 0.96), 2, 12))
	hud_root.add_child(_dlg_panel)

	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 6)
	_dlg_panel.add_child(dvb)

	_dlg_speaker = Label.new()
	_dlg_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dlg_speaker.add_theme_font_size_override("font_size", 15)
	_dlg_speaker.add_theme_color_override("font_color", Color(0.98, 0.80, 0.38, 1.0))
	dvb.add_child(_dlg_speaker)

	_dlg_body = Label.new()
	_dlg_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dlg_body.add_theme_font_size_override("font_size", 13)
	_dlg_body.add_theme_color_override("font_color", Color(0.93, 0.90, 0.85, 1.0))
	dvb.add_child(_dlg_body)

	_dlg_reward = Label.new()
	_dlg_reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dlg_reward.add_theme_font_size_override("font_size", 12)
	_dlg_reward.add_theme_color_override("font_color", Color(0.55, 0.92, 0.58, 1.0))
	dvb.add_child(_dlg_reward)

	var btn_close := Button.new()
	btn_close.text = "بستن"
	btn_close.custom_minimum_size = Vector2(88, 34)
	_style_iron_btn(btn_close, Color(0.28, 0.09, 0.09, 0.95), Color(0.80, 0.36, 0.24, 0.95), 13, 8)
	btn_close.pressed.connect(func() -> void:
		_dlg_panel.visible = false
		if _player != null:
			_player.is_talking = false
	)
	dvb.add_child(btn_close)

	# ------------------------------------------------------------------
	# 6. COLLAPSIBLE DIABLO IV SYSTEMS DRAWER (TABBED MODAL)
	# ------------------------------------------------------------------
	_drawer_backdrop = ColorRect.new()
	_drawer_backdrop.visible = false
	_drawer_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_drawer_backdrop.color = Color(0.01, 0.01, 0.02, 0.72)
	hud_root.add_child(_drawer_backdrop)

	_drawer_panel = PanelContainer.new()
	_drawer_panel.visible = false
	_drawer_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_drawer_panel.offset_left = 18
	_drawer_panel.offset_top = 96
	_drawer_panel.offset_right = -18
	_drawer_panel.offset_bottom = -168
	_drawer_panel.add_theme_stylebox_override("panel", _make_iron_box(Color(0.055, 0.048, 0.068, 0.97), Color(0.76, 0.56, 0.26, 0.96), 2, 14))
	hud_root.add_child(_drawer_panel)

	var dr_vb := VBoxContainer.new()
	dr_vb.add_theme_constant_override("separation", 10)
	_drawer_panel.add_child(dr_vb)

	# Drawer Header Row
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	dr_vb.add_child(hdr)

	var btn_x := Button.new()
	btn_x.text = "✕ بستن"
	btn_x.custom_minimum_size = Vector2(78, 34)
	_style_iron_btn(btn_x, Color(0.32, 0.09, 0.09, 0.95), Color(0.84, 0.34, 0.22, 0.95), 13, 8)
	btn_x.pressed.connect(_close_systems_drawer)
	hdr.add_child(btn_x)

	var dr_title := Label.new()
	dr_title.text = "دفترچه و سیستم‌های هفت مُهر"
	dr_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dr_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dr_title.add_theme_font_size_override("font_size", 16)
	dr_title.add_theme_color_override("font_color", Color(0.98, 0.80, 0.40, 1.0))
	hdr.add_child(dr_title)

	# 4 Tab Buttons
	var tab_hb := HBoxContainer.new()
	tab_hb.add_theme_constant_override("separation", 6)
	dr_vb.add_child(tab_hb)
	_drawer_tab_btns.clear()
	var tab_titles: Array = ["مأموریت", "شخصیت", "کوله و مُهر", "🎛 چیدمان", "⚙ تنظیمات"]
	for i in range(tab_titles.size()):
		var tb := Button.new()
		tb.text = str(tab_titles[i])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 36)
		var idx: int = i
		tb.pressed.connect(func() -> void: _render_drawer_tab(idx))
		tab_hb.add_child(tb)
		_drawer_tab_btns.append(tb)

	# Scrollable Drawer Body
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dr_vb.add_child(sc)

	_drawer_content = VBoxContainer.new()
	_drawer_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drawer_content.add_theme_constant_override("separation", 8)
	sc.add_child(_drawer_content)

	_build_wardrobe_panel(hud_root)


func _toggle_systems_drawer() -> void:
	if _drawer_panel == null:
		return
	if _drawer_panel.visible:
		_close_systems_drawer()
	else:
		_drawer_backdrop.visible = true
		_drawer_panel.visible = true
		_render_drawer_tab(_active_tab)


func _close_systems_drawer() -> void:
	if _drawer_backdrop != null:
		_drawer_backdrop.visible = false
	if _drawer_panel != null:
		_drawer_panel.visible = false


func _render_drawer_tab(tab_idx: int) -> void:
	_active_tab = tab_idx
	for i in range(_drawer_tab_btns.size()):
		var b: Button = _drawer_tab_btns[i] as Button
		if i == tab_idx:
			_style_iron_btn(b, Color(0.32, 0.21, 0.08, 0.96), Color(0.96, 0.74, 0.30, 1.0), 13, 8)
		else:
			_style_iron_btn(b, Color(0.11, 0.10, 0.14, 0.92), Color(0.42, 0.34, 0.24, 0.80), 12, 8)

	for ch in _drawer_content.get_children():
		ch.queue_free()

	if tab_idx == 0:
		_add_drawer_heading("مأموریت فعال")
		var q_txt: String = SSNEQuestSystem.get_active_objective_text_fa() if (SSNEQuestSystem != null and SSNEQuestSystem.has_method("get_active_objective_text_fa")) else "سنگ سیاه شمال میدان پارس را بررسی کنید."
		_add_drawer_card("هدف کنونی: " + q_txt, Color(0.98, 0.84, 0.44, 1.0))
		_add_drawer_heading("پیشینه فصل")
		_add_drawer_card(chapter_lore_fa, Color(0.90, 0.86, 0.80, 1.0))
		_add_drawer_card("منطقه فعلی: " + region_title_fa + "\nراهنما: بیرون دروازه شرقی راهزنان جاده شاهی گشت می‌زنند. با دکمه «✦ مُهر آتش» موج هخامنشی آزاد کن.", Color(0.76, 0.84, 0.92, 1.0))

	elif tab_idx == 1:
		_add_drawer_heading("آمار جنگجوی پارسی")
		if SSNEPlayerState != null:
			var dmg: int = SSNEPlayerState.get_effective_melee_damage(24)
			var def_v: int = SSNEPlayerState.get_total_defense()
			_add_drawer_card(
				"نام: %s  |  سطح: %d\nجان: %d / %d  |  تجربه: %d / %d\nقدرت شمشیر: %d  |  دفاع: %d  |  سکه سیگلوس: %d" % [
					SSNEPlayerState.player_name, SSNEPlayerState.level,
					SSNEPlayerState.hp, SSNEPlayerState.max_hp,
					SSNEPlayerState.xp, SSNEPlayerState.xp_to_next,
					dmg, def_v, SSNEPlayerState.siglos
				],
				Color(0.95, 0.90, 0.80, 1.0)
			)
			_add_drawer_heading("ویژگی‌ها (امتیاز آزاد: %d)" % SSNEPlayerState.attribute_points)
			var attr_labels: Dictionary = {
				"might": "قدرت (آسیب شمشیر)",
				"agility": "چابکی (سرعت و بحرانی)",
				"endurance": "استقامت (حداکثر جان)",
				"insight": "بینش (قدرت مُهرها)",
			}
			for key in ["might", "agility", "endurance", "insight"]:
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 8)
				_drawer_content.add_child(row)
				var btn_plus := Button.new()
				btn_plus.text = "+1"
				btn_plus.custom_minimum_size = Vector2(54, 34)
				btn_plus.disabled = SSNEPlayerState.attribute_points <= 0
				_style_iron_btn(btn_plus, Color(0.24, 0.18, 0.08, 0.95), Color(0.90, 0.70, 0.28, 0.95), 13, 6)
				var k_cap: String = key
				btn_plus.pressed.connect(func() -> void:
					if SSNEPlayerState.allocate_attribute(k_cap):
						refresh_stats()
						_render_drawer_tab(1)
				)
				row.add_child(btn_plus)
				var albl := Label.new()
				albl.text = "%s: %d" % [str(attr_labels[key]), int(SSNEPlayerState.attributes.get(key, 5))]
				albl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				albl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				albl.add_theme_font_size_override("font_size", 13)
				albl.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80, 1.0))
				row.add_child(albl)

	elif tab_idx == 2:
		_add_drawer_heading("تجهیزات ظاهری سه‌بعدی کاراکتر")
		var btn_open_w := Button.new()
		btn_open_w.text = "🛡 باز کردن نمایش زنده تجهیزات روی کاراکتر"
		btn_open_w.custom_minimum_size = Vector2(0, 42)
		_style_iron_btn(btn_open_w, Color(0.28, 0.18, 0.08, 0.96), Color(0.96, 0.74, 0.30, 1.0), 13, 8)
		btn_open_w.pressed.connect(func() -> void:
			_close_systems_drawer()
			_toggle_wardrobe_panel()
		)
		_drawer_content.add_child(btn_open_w)
		_add_drawer_heading("مُهر فعال و تجهیزات")
		if SSNEPlayerState != null:
			var seal_id: String = SSNEPlayerState.active_seal_id
			_add_drawer_card("مُهر فعال: %s\nمُهرهای بیدارشده: %d" % [seal_id, SSNEPlayerState.unlocked_seals.size()], Color(0.96, 0.82, 0.44, 1.0))
			var eq: Dictionary = SSNEPlayerState.equipped
			_add_drawer_card(
				"سلاح: %s | زره: %s\nسپر: %s | یادگار: %s" % [
					str(eq.get("weapon", "شمشیر پارسی")) if not str(eq.get("weapon", "")).is_empty() else "شمشیر برنزی پایه",
					str(eq.get("armor", "")) if not str(eq.get("armor", "")).is_empty() else "تن‌پوش مسافر پارس",
					str(eq.get("shield", "")) if not str(eq.get("shield", "")).is_empty() else "—",
					str(eq.get("accessory", "")) if not str(eq.get("accessory", "")).is_empty() else "—"
				],
				Color(0.88, 0.86, 0.82, 1.0)
			)
			_add_drawer_heading("کوله‌پشتی")
			if SSNEPlayerState.inventory.is_empty():
				_add_drawer_card("کوله‌پشتی فعلاً خالی است. با شکست دشمنان یا گفتگو با صنعتگران آیتم جمع کن.", Color(0.75, 0.72, 0.68, 1.0))
			else:
				for item_id in SSNEPlayerState.inventory.keys():
					var cnt: int = int(SSNEPlayerState.inventory[item_id])
					if cnt > 0:
						_add_drawer_card("%s × %d" % [str(item_id), cnt], Color(0.90, 0.88, 0.82, 1.0))

	elif tab_idx == 3:
		_add_drawer_heading("تنظیم چیدمان و سایز دکمه‌ها و منوها")
		_add_drawer_card("می‌توانی اندازه هر بخش رابط کاربری را دقیق تنظیم کنی یا وارد «ویرایش زنده» شوی و هر گروه دکمه را با انگشت روی صفحه جابه‌جا کنی.", Color(0.88, 0.92, 0.98))

		var btn_live_ed := Button.new()
		btn_live_ed.text = "✋ ویرایش زنده چیدمان روی صفحه (جابه‌جایی با انگشت)"
		btn_live_ed.custom_minimum_size = Vector2(0, 42)
		_style_iron_btn(btn_live_ed, Color(0.24, 0.16, 0.06, 0.98), Color(1.0, 0.82, 0.30, 1.0), 13, 10)
		btn_live_ed.pressed.connect(func() -> void:
			_close_systems_drawer()
			_set_hud_edit_mode(true)
		)
		_drawer_content.add_child(btn_live_ed)

		_add_hud_scale_slider("سایز دکمه‌های سمت چپ (کیف، شفا، دفاع، جاخالی)", "left_scale")
		_add_hud_scale_slider("سایز دکمه‌های سمت راست (ضربه، مهارت‌ها، مُهر)", "right_scale")
		_add_hud_scale_slider("سایز گوی‌های جان/خشم و تایمر ضربه", "center_scale")
		_add_hud_scale_slider("سایز نوار بالا و کادر هدف", "top_scale")
		_add_hud_opacity_slider("شفافیت دکمه‌ها و گوی‌ها (برای دید بازتر)", "hud_opacity")
		_add_minimap_layout_controls()

		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 8)
		_drawer_content.add_child(btn_row)

		var btn_save_lay := Button.new()
		btn_save_lay.text = "💾 ذخیره چیدمان"
		btn_save_lay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_save_lay.custom_minimum_size = Vector2(0, 38)
		_style_iron_btn(btn_save_lay, Color(0.14, 0.28, 0.14, 0.98), Color(0.52, 0.90, 0.46, 0.98), 13, 9)
		btn_save_lay.pressed.connect(func() -> void:
			_save_hud_layout()
			show_feedback("تنظیمات چیدمان و سایز HUD ذخیره شد!")
		)
		btn_row.add_child(btn_save_lay)

		var btn_rst_lay := Button.new()
		btn_rst_lay.text = "↺ بازنشانی پیش‌فرض"
		btn_rst_lay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_rst_lay.custom_minimum_size = Vector2(0, 38)
		_style_iron_btn(btn_rst_lay, Color(0.30, 0.10, 0.10, 0.98), Color(0.90, 0.40, 0.30, 0.96), 13, 9)
		btn_rst_lay.pressed.connect(func() -> void:
			_reset_hud_layout()
			_render_drawer_tab(3)
			show_feedback("چیدمان HUD به حالت پیش‌فرض بازگشت.")
		)
		btn_row.add_child(btn_rst_lay)

	elif tab_idx == 4:
		_add_drawer_heading("🎛 کنترل منوها و چیدمان صفحه")
		_add_drawer_card("با فعال کردن حالت ویرایش، می‌توانید تمام دکمه‌ها، مدالیون آواتار، نقشه، دوربین و کادر هدف را روی صفحه جابه‌جا کنید و سایز هرکدام را دقیق تغییر دهید.", Color(0.86, 0.94, 1.0))

		var btn_menu_ctrl := Button.new()
		btn_menu_ctrl.text = "✋ فعال‌سازی ویرایش جاگذاری و سایز منوها"
		btn_menu_ctrl.custom_minimum_size = Vector2(0, 44)
		_style_iron_btn(btn_menu_ctrl, Color(0.18, 0.14, 0.05, 0.98), Color(1.0, 0.82, 0.30, 1.0), 13, 10)
		btn_menu_ctrl.pressed.connect(func() -> void:
			_close_systems_drawer()
			_set_hud_edit_mode(true)
		)
		_drawer_content.add_child(btn_menu_ctrl)

		var btn_open_sliders := Button.new()
		btn_open_sliders.text = "🎚 تنظیمات دقیق اسلایدری چیدمان و شفافیت"
		btn_open_sliders.custom_minimum_size = Vector2(0, 38)
		_style_iron_btn(btn_open_sliders, Color(0.10, 0.15, 0.22, 0.96), Color(0.46, 0.82, 0.96, 0.95), 12, 9)
		btn_open_sliders.pressed.connect(func() -> void:
			_render_drawer_tab(3)
		)
		_drawer_content.add_child(btn_open_sliders)

		_add_minimap_layout_controls()

		_add_drawer_heading("مدیریت بازی")
		var btn_save := Button.new()
		btn_save.text = "💾 ذخیره بازی روی حافظه"
		btn_save.custom_minimum_size = Vector2(0, 44)
		_style_iron_btn(btn_save, Color(0.14, 0.22, 0.14, 0.96), Color(0.56, 0.84, 0.48, 0.95), 14, 10)
		btn_save.pressed.connect(func() -> void:
			save_requested.emit()
			_close_systems_drawer()
		)
		_drawer_content.add_child(btn_save)

		var btn_heal := Button.new()
		btn_heal.text = "✦ استراحت و بازیابی کامل در پناهگاه"
		btn_heal.custom_minimum_size = Vector2(0, 44)
		_style_iron_btn(btn_heal, Color(0.12, 0.16, 0.30, 0.96), Color(0.52, 0.76, 0.98, 0.95), 14, 10)
		btn_heal.pressed.connect(func() -> void:
			sanctuary_heal_requested.emit()
			_close_systems_drawer()
		)
		_drawer_content.add_child(btn_heal)

		var btn_menu := Button.new()
		btn_menu.text = "⛩ بازگشت به منوی اصلی"
		btn_menu.custom_minimum_size = Vector2(0, 44)
		_style_iron_btn(btn_menu, Color(0.32, 0.09, 0.09, 0.96), Color(0.86, 0.36, 0.24, 0.95), 14, 10)
		btn_menu.pressed.connect(func() -> void: main_menu_requested.emit())
		_drawer_content.add_child(btn_menu)


func _add_minimap_layout_controls() -> void:
	_add_drawer_heading("🗺 تنظیمات مکان و ابعاد مینی‌مپ طوماری")
	var mm_node = get_tree().get_first_node_in_group("ssne_scroll_minimap") if get_tree() != null else null
	var cur_s: float = 1.0
	if mm_node != null and mm_node.has_method("get_minimap_scale"):
		cur_s = float(mm_node.call("get_minimap_scale"))

	var row_lbl := HBoxContainer.new()
	_drawer_content.add_child(row_lbl)
	var sl_val := Label.new()
	sl_val.text = "%d%%" % int(round(cur_s * 100.0))
	sl_val.add_theme_font_size_override("font_size", 12)
	sl_val.add_theme_color_override("font_color", Color(0.98, 0.86, 0.48, 1.0))
	row_lbl.add_child(sl_val)
	var sl_title := Label.new()
	sl_title.text = "اندازه مینی‌مپ روی صفحه (۶۵٪ تا ۱۵۰٪)"
	sl_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sl_title.add_theme_font_size_override("font_size", 12)
	sl_title.add_theme_color_override("font_color", Color(0.90, 0.88, 0.82, 1.0))
	row_lbl.add_child(sl_title)

	var mm_slider := HSlider.new()
	mm_slider.min_value = 0.65
	mm_slider.max_value = 1.50
	mm_slider.step = 0.05
	mm_slider.value = cur_s
	mm_slider.custom_minimum_size = Vector2(0, 26)
	mm_slider.value_changed.connect(func(v: float) -> void:
		sl_val.text = "%d%%" % int(round(v * 100.0))
		if get_tree() != null:
			get_tree().call_group("ssne_scroll_minimap", "set_minimap_scale", v)
	)
	_drawer_content.add_child(mm_slider)

	var mm_btns := HBoxContainer.new()
	mm_btns.add_theme_constant_override("separation", 8)
	_drawer_content.add_child(mm_btns)

	var btn_move_mm := Button.new()
	btn_move_mm.text = "✋ جابه‌جایی مینی‌مپ با انگشت"
	btn_move_mm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_move_mm.custom_minimum_size = Vector2(0, 38)
	_style_iron_btn(btn_move_mm, Color(0.22, 0.16, 0.06, 0.98), Color(1.0, 0.82, 0.30, 1.0), 12, 9)
	btn_move_mm.pressed.connect(func() -> void:
		_close_systems_drawer()
		if get_tree() != null:
			get_tree().call_group("ssne_scroll_minimap", "set_edit_mode", true)
		show_feedback("مینی‌مپ را با انگشت بکشید و در جای دلخواه «ذخیره مکان مینی‌مپ» را بزنید.")
	)
	mm_btns.add_child(btn_move_mm)

	var btn_rst_mm := Button.new()
	btn_rst_mm.text = "↺ بازگشت به بالا راست"
	btn_rst_mm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_rst_mm.custom_minimum_size = Vector2(0, 38)
	_style_iron_btn(btn_rst_mm, Color(0.14, 0.18, 0.24, 0.96), Color(0.56, 0.80, 0.96, 0.95), 12, 9)
	btn_rst_mm.pressed.connect(func() -> void:
		if get_tree() != null:
			get_tree().call_group("ssne_scroll_minimap", "reset_layout")
		mm_slider.value = 1.0
		sl_val.text = "100%"
		show_feedback("مینی‌مپ به گوشه بالا راست و اندازه ۱۰۰٪ بازگشت.")
	)
	mm_btns.add_child(btn_rst_mm)


func _add_drawer_heading(text: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.96, 0.78, 0.38, 1.0))
	_drawer_content.add_child(lbl)


func _add_drawer_card(body_text: String, col: Color) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _make_iron_box(Color(0.09, 0.08, 0.11, 0.92), Color(0.42, 0.32, 0.20, 0.78), 1, 8))
	_drawer_content.add_child(p)
	var lbl := Label.new()
	lbl.text = body_text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", col)
	p.add_child(lbl)


func _on_quick_potion_pressed() -> void:
	if _potion_cd > 0.0 or SSNEPlayerState == null:
		return
	if SSNEPlayerState.hp >= SSNEPlayerState.max_hp:
		show_feedback("جان تو کامل است!")
		return
	_potion_cd = POTION_COOLDOWN_SEC
	SSNEPlayerState.heal(38)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("seal_stamp", -5.0)
	if _player != null:
		SSNE3DCombatVFX.spawn_floating_damage(_player.get_parent() as Node3D, _player.global_position, "+38 جان", Color(0.42, 0.96, 0.52), false)
	show_feedback("معجون گیاهی پارس (+38 جان)")
	refresh_stats()


func _on_seal_cooldown_changed(remaining: float, _total: float) -> void:
	if _btn_seal == null:
		return
	if remaining > 0.05:
		_btn_seal.disabled = true
		_btn_seal.text = "✦ %.1fث" % remaining
	else:
		_btn_seal.disabled = false
		_btn_seal.text = "✦ مُهر آتش"


func _on_nearby_interactable_changed(action_key: String, display_label: String) -> void:
	if _btn_interact == null:
		return
	_btn_interact.disabled = action_key.is_empty()
	_btn_interact.text = "✦ تعامل" if not action_key.is_empty() else "تعامل"
	if not display_label.is_empty():
		show_feedback(display_label)


func refresh_stats() -> void:
	if SSNEPlayerState == null:
		return
	if _hp_orb != null:
		_hp_orb.set_values(float(SSNEPlayerState.hp), float(SSNEPlayerState.max_hp))
	if _stam_orb != null:
		_stam_orb.set_values(SSNEPlayerState.stamina, SSNEPlayerState.max_stamina)
	if _xp_bar != null:
		_xp_bar.max_value = maxf(1.0, float(SSNEPlayerState.xp_to_next))
		_xp_bar.value = float(SSNEPlayerState.xp)
	if _coin_lvl_lbl != null:
		_coin_lvl_lbl.text = "سطح %d  |  XP %d/%d  |  سکه %d" % [
			SSNEPlayerState.level, SSNEPlayerState.xp, SSNEPlayerState.xp_to_next, SSNEPlayerState.siglos
		]


func refresh_quest() -> void:
	if _quest_lbl != null:
		_quest_lbl.visible = false
	if _world_map_modal != null and _world_map_modal.has_method("refresh_quests"):
		_world_map_modal.refresh_quests()
	_evaluate_proximity_quest_zone(true)


func show_feedback(msg: String) -> void:
	if _feedback_lbl != null:
		_feedback_lbl.text = msg
		_feedback_lbl.modulate.a = 1.0
		_feedback_timer = 2.8


func show_dialogue(speaker: String, body: String, reward: String = "") -> void:
	if _dlg_panel == null:
		return
	_dlg_speaker.text = speaker
	_dlg_body.text = body
	_dlg_reward.text = reward
	_dlg_panel.visible = true
	if _player != null:
		_player.is_talking = true


# ==============================================================================
# DIABLO / WOW DUAL-SECTION CHARACTER EQUIPMENT & BAG MODAL
# ==============================================================================

func _build_wardrobe_panel(hud_root: Control) -> void:
	_inventory_modal = SSNEDiabloInventoryModal.new()
	hud_root.add_child(_inventory_modal)
	_inventory_modal.setup(_player)

	_world_map_modal = WORLD_MAP_MODAL.new()
	hud_root.add_child(_world_map_modal)
	var r_title: String = _region_lbl.text if _region_lbl != null else "روستای چنار"
	_world_map_modal.setup(_player, r_title)
	if _world_map_modal.has_signal("gps_tracking_changed"):
		_world_map_modal.gps_tracking_changed.connect(_on_map_gps_tracking_changed)
	_build_loot_bag_popup(hud_root)
	_build_vendor_shop_popup(hud_root)
	_hud_tooltip = LONG_PRESS_TOOLTIP.new()
	hud_root.add_child(_hud_tooltip)
	_bind_hud_button_tooltips()


func set_world_map_data(data: Dictionary) -> void:
	if _world_map_modal != null and _world_map_modal.has_method("set_map_data"):
		_world_map_modal.set_map_data(data)
	_evaluate_proximity_quest_zone(true)


func _toggle_world_map() -> void:
	if _world_map_modal == null:
		return
	if _drawer_panel != null and _drawer_panel.visible:
		_close_systems_drawer()
	if _inventory_modal != null and _inventory_modal.visible:
		_inventory_modal.close_modal()
	if _world_map_modal.visible:
		_world_map_modal.close_modal()
	else:
		_world_map_modal.open_modal(false)


func _on_map_gps_tracking_changed(active: bool, quest_id: String, target_pos: Vector3, label_fa: String, is_turn_in: bool) -> void:
	_gps_enabled_by_user = active
	_gps_tracked_quest_id = quest_id if active else ""
	_gps_target_is_turn_in = is_turn_in
	if _player != null and _player.has_method("set_gps_guide_target"):
		_player.set_gps_guide_target(active, target_pos, label_fa, is_turn_in)
	if active:
		show_feedback("🧭 راهنمای مسیر فعال شد: " + label_fa)
	else:
		show_feedback("راهنمای مسیر غیرفعال شد.")


func _update_proximity_quest_zone(delta: float) -> void:
	_zone_check_accum += delta
	if _zone_check_accum < 0.25:
		return
	_zone_check_accum = 0.0
	_evaluate_proximity_quest_zone(false)


func _evaluate_proximity_quest_zone(force_refresh: bool) -> void:
	if _player == null or _world_map_modal == null or _zone_quest_panel == null:
		return
	if not _world_map_modal.has_method("get_live_quest_entries"):
		return
	var quests: Array = _world_map_modal.get_live_quest_entries()
	var ppos: Vector3 = _player.global_position
	var matched_q: Dictionary = {}
	var best_dist: float = 999999.0

	# Sync GPS target if the tracked quest just completed -> redirect to turn-in location!
	if _gps_enabled_by_user and not _gps_tracked_quest_id.is_empty():
		for q in quests:
			if str(q["id"]) == _gps_tracked_quest_id:
				var st_q: String = str(q["status"])
				var now_ti: bool = (st_q == "COMPLETED" or st_q == "READY_TURN_IN")
				if now_ti and not _gps_target_is_turn_in:
					_gps_target_is_turn_in = true
					var tpos: Vector3 = q["turn_in_pos"] as Vector3
					if _player.has_method("set_gps_guide_target"):
						_player.set_gps_guide_target(true, tpos, "تحویل: " + str(q["turn_in_name_fa"]), true)
					show_feedback("مأموریت تکمیل شد! محل تحویل روی نقشه مشخص است.")
				break

	# Find closest ACTIVE quest whose zone the player is currently inside
	for q in quests:
		if str(q["status"]) != "ACTIVE":
			continue
		var zpos: Vector3 = q["zone_pos"] as Vector3
		var zrad: float = float(q.get("zone_radius", 16.0))
		var d: float = Vector2(ppos.x - zpos.x, ppos.z - zpos.z).length()
		if d <= zrad and d < best_dist:
			best_dist = d
			matched_q = q as Dictionary

	if matched_q.is_empty():
		if _zone_quest_panel.visible:
			_zone_quest_panel.visible = false
		if not _active_zone_quest_id.is_empty():
			# If GPS was active for that quest and we left the zone, restore GPS arrow
			if _gps_enabled_by_user and _gps_tracked_quest_id == _active_zone_quest_id:
				for q in quests:
					if str(q["id"]) == _gps_tracked_quest_id:
						var is_ti: bool = (str(q["status"]) != "ACTIVE")
						var tgt: Vector3 = (q["turn_in_pos"] as Vector3) if is_ti else (q["zone_pos"] as Vector3)
						var lbl: String = ("تحویل: " + str(q["turn_in_name_fa"])) if is_ti else str(q["title_fa"])
						if _player.has_method("set_gps_guide_target"):
							_player.set_gps_guide_target(true, tgt, lbl, is_ti)
						break
			_active_zone_quest_id = ""
		return

	# Inside an active quest zone! Show clean contextual card with remaining objective counts
	var mq_id: String = str(matched_q["id"])
	_active_zone_quest_id = mq_id
	# Hide overhead GPS arrow while inside the active quest zone (you've arrived!)
	if _gps_enabled_by_user and _gps_tracked_quest_id == mq_id and not _gps_target_is_turn_in:
		if _player.has_method("set_gps_guide_target"):
			_player.set_gps_guide_target(false)

	_zone_quest_panel.visible = true
	_zone_quest_title.text = "✦ " + str(matched_q["title_fa"])
	var lines: Array = []
	for it in (matched_q["items"] as Array):
		var cur: int = mini(int(it["cur"]), int(it["req"]))
		var req: int = int(it["req"])
		var icon_s: String = "✓" if cur >= req else "•"
		lines.append("%s %s: %d / %d" % [icon_s, str(it["text"]), cur, req])
	_zone_quest_body.text = "\n".join(lines)
	_zone_quest_bar.max_value = float(maxi(1, int(matched_q["req_cnt"])))
	_zone_quest_bar.value = float(int(matched_q["done_cnt"]))
	if force_refresh:
		_zone_quest_panel.queue_redraw()


func _toggle_wardrobe_panel() -> void:
	if _inventory_modal == null:
		return
	if _drawer_panel != null and _drawer_panel.visible:
		_close_systems_drawer()
	if _inventory_modal.visible:
		_inventory_modal.close_modal()
	else:
		_inventory_modal.open_modal()

func _on_auto_attack_state_changed(active: bool, target_name: String, swing_progress: float, swing_speed: float, live_dps: float) -> void:
	if _aa_panel != null:
		_aa_panel.visible = active or live_dps > 0.05
	if _aa_swing_bar != null:
		_aa_swing_bar.value = clampf(swing_progress * 100.0, 0.0, 100.0)
	if _aa_info_lbl != null:
		if active and not target_name.is_empty():
			_aa_info_lbl.text = "⚔ %s | سرعت %.2fs | DPS %.1f" % [target_name, swing_speed, live_dps]
		elif active:
			_aa_info_lbl.text = "⚔ حمله خودکار | %.2fs | DPS %.1f" % [swing_speed, live_dps]
		else:
			_aa_info_lbl.text = "DPS %.1f | آماده (%.2fs)" % [live_dps, swing_speed]
	if _btn_attack != null and _aa_is_active != active:
		_aa_is_active = active
		if active:
			_btn_attack.text = "⚔ خودکار"
			_style_iron_btn(_btn_attack, Color(0.52, 0.12, 0.08, 0.98), Color(1.0, 0.80, 0.28, 1.0), 15, 10)
		else:
			_btn_attack.text = "⚔ ضربه"
			_style_iron_btn(_btn_attack, Color(0.36, 0.08, 0.09, 0.95), Color(0.88, 0.36, 0.22, 0.96), 15, 10)

func _on_combat_resource_changed(resource_type: int, current: float, maximum: float, _in_combat: bool, _last_delta: float) -> void:
	var cid: String = _player.player_class_id if _player != null else CLASS_CATALOG.DEFAULT_CLASS_ID
	var cdef: Dictionary = CLASS_CATALOG.get_class_def(cid)
	_vital_res_label_fa = str(cdef.get("resource_fa", "نفس" if resource_type != WoWMath.ResourceType.RAGE else "خشم"))
	_vital_res_color = cdef.get("resource_color", Color(0.20, 0.84, 0.92, 1.0)) as Color
	if _avatar_vital_gauge != null:
		var av_path: String = str(cdef.get("avatar_path", "res://assets/icons/avatars/avatar_warrior_parsi.png"))
		_avatar_vital_gauge.call("set_avatar_texture", _load_ability_icon_tex(av_path))
		_avatar_vital_gauge.call("set_energy_style", _vital_res_color, _vital_res_label_fa)
		var hp_cur: float = float(SSNEPlayerState.hp) if SSNEPlayerState != null else 100.0
		var hp_max: float = maxf(1.0, float(SSNEPlayerState.max_hp)) if SSNEPlayerState != null else 100.0
		_avatar_vital_gauge.call("set_vitals", hp_cur, hp_max, current, maxf(1.0, maximum))
	if _vital_readout_lbl != null and SSNEPlayerState != null:
		_vital_readout_lbl.text = "❤ %d/%d  •  💨 %s %d/%d" % [int(round(float(SSNEPlayerState.hp))), int(round(float(SSNEPlayerState.max_hp))), _vital_res_label_fa, int(round(current)), int(round(maximum))]
	if _stam_orb != null:
		_stam_orb.fill_color = _vital_res_color.darkened(0.25)
		_stam_orb.fill_glow_color = _vital_res_color
		_stam_orb.title_text = _vital_res_label_fa
		_stam_orb.set_values(current, maximum)
		_stam_orb.queue_redraw()

func _load_ability_icon_tex(res_path: String) -> Texture2D:
	if res_path.is_empty():
		return null
	if _ab_tex_cache.has(res_path):
		return _ab_tex_cache[res_path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		var res: Resource = ResourceLoader.load(res_path)
		if res is Texture2D:
			tex = res as Texture2D
	if tex == null:
		var abs_p: String = ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_p):
			var img := Image.new()
			if img.load(abs_p) == OK:
				tex = ImageTexture.create_from_image(img)
	if tex != null:
		_ab_tex_cache[res_path] = tex
	return tex


func _ensure_cd_ring_textures() -> void:
	if _cd_ring_tex == null:
		var sz: int = 128
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var c: float = float(sz) * 0.5
		var r_out: float = c - 1.5
		var r_in: float = c - 7.5
		for y in range(sz):
			for x in range(sz):
				var dx: float = (float(x) + 0.5) - c
				var dy: float = (float(y) + 0.5) - c
				var d: float = sqrt(dx * dx + dy * dy)
				if d >= r_in - 1.5 and d <= r_out + 1.5:
					var a_in: float = clampf((d - (r_in - 1.5)) / 1.8, 0.0, 1.0)
					var a_out: float = clampf(((r_out + 1.5) - d) / 1.8, 0.0, 1.0)
					img.set_pixel(x, y, Color(1.0, 1.0, 1.0, minf(a_in, a_out) * 0.96))
				else:
					img.set_pixel(x, y, Color(0, 0, 0, 0))
		_cd_ring_tex = ImageTexture.create_from_image(img)
	if _cd_flash_tex == null:
		var sz2: int = 128
		var img2 := Image.create(sz2, sz2, false, Image.FORMAT_RGBA8)
		var c2: float = float(sz2) * 0.5
		for y in range(sz2):
			for x in range(sz2):
				var dx: float = (float(x) + 0.5) - c2
				var dy: float = (float(y) + 0.5) - c2
				var d: float = sqrt(dx * dx + dy * dy) / c2
				if d <= 1.0:
					var rim: float = clampf((d - 0.58) / 0.36, 0.0, 1.0) * clampf((1.0 - d) / 0.14, 0.0, 1.0)
					var core: float = (1.0 - d) * 0.30
					img2.set_pixel(x, y, Color(1.0, 0.94, 0.66, clampf(rim + core, 0.0, 0.92)))
				else:
					img2.set_pixel(x, y, Color(0, 0, 0, 0))
		_cd_flash_tex = ImageTexture.create_from_image(img2)


func _create_circular_ability_slot(slot_idx: int, icon_path: String, accent_col: Color) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 2)

	var sz_px: int = 66
	var btn := Button.new()
	btn.text = ""
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(sz_px, sz_px)
	var sb_norm := StyleBoxEmpty.new()
	var sb_hov := StyleBoxFlat.new()
	sb_hov.bg_color = Color(1.0, 0.95, 0.80, 0.10)
	sb_hov.set_corner_radius_all(33)
	var sb_prs := StyleBoxFlat.new()
	sb_prs.bg_color = Color(0.0, 0.0, 0.0, 0.24)
	sb_prs.set_corner_radius_all(33)
	btn.add_theme_stylebox_override("normal", sb_norm)
	btn.add_theme_stylebox_override("hover", sb_hov)
	btn.add_theme_stylebox_override("pressed", sb_prs)
	btn.add_theme_stylebox_override("focus", sb_norm)
	btn.pressed.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
		btn.scale = Vector2(0.88, 0.88)
		var ptw := btn.create_tween()
		ptw.tween_property(btn, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if _player != null:
			_player.trigger_yellow_ability(slot_idx)
	)
	vb.add_child(btn)

	var icon_tex: Texture2D = _load_ability_icon_tex(icon_path)

	# Layer 1: Dark/off circular icon base (visible on uncharged cooldown portion)
	var bg_dark := TextureRect.new()
	bg_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_dark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_dark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bg_dark.texture = icon_tex
	bg_dark.modulate = Color(0.24, 0.24, 0.28, 0.96)
	btn.add_child(bg_dark)

	# Layer 2: Full-color vivid icon sweeping clockwise as cooldown recovers
	var radial_fill := TextureProgressBar.new()
	radial_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	radial_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radial_fill.fill_mode = TextureProgressBar.FILL_CLOCKWISE
	radial_fill.min_value = 0.0
	radial_fill.max_value = 1.0
	radial_fill.step = 0.001
	radial_fill.value = 1.0
	radial_fill.nine_patch_stretch = true
	radial_fill.texture_progress = icon_tex
	btn.add_child(radial_fill)

	# Layer 3: Glowing clockwise recharge rim arc during cooldown
	var ring_sweep := TextureProgressBar.new()
	ring_sweep.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring_sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring_sweep.fill_mode = TextureProgressBar.FILL_CLOCKWISE
	ring_sweep.min_value = 0.0
	ring_sweep.max_value = 1.0
	ring_sweep.step = 0.001
	ring_sweep.value = 0.0
	ring_sweep.nine_patch_stretch = true
	ring_sweep.texture_progress = _cd_ring_tex
	ring_sweep.tint_progress = accent_col
	ring_sweep.visible = false
	btn.add_child(ring_sweep)

	# Layer 4: Brief golden glow pulse when cooldown finishes
	var flash_rect := TextureRect.new()
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flash_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	flash_rect.texture = _cd_flash_tex
	flash_rect.modulate = Color(1.0, 0.90, 0.50, 0.0)
	btn.add_child(flash_rect)

	# Small crisp countdown timer directly underneath the circular icon
	var cd_lbl := Label.new()
	cd_lbl.text = ""
	cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cd_lbl.custom_minimum_size = Vector2(sz_px, 16)
	cd_lbl.add_theme_font_size_override("font_size", 11)
	cd_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48, 1.0))
	cd_lbl.add_theme_constant_override("outline_size", 3)
	cd_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.02, 0.96))
	vb.add_child(cd_lbl)

	_ab_widgets[slot_idx] = {
		"btn": btn,
		"bg_dark": bg_dark,
		"radial_fill": radial_fill,
		"ring_sweep": ring_sweep,
		"flash_rect": flash_rect,
		"cd_lbl": cd_lbl,
		"icon_path": icon_path,
		"accent": accent_col,
		"was_cooling": false,
		"flash_t": 0.0,
	}
	return vb


func _step_ability_ready_flashes(delta: float) -> void:
	for slot_k in _ab_widgets.keys():
		var w: Dictionary = _ab_widgets[slot_k] as Dictionary
		var ft: float = float(w.get("flash_t", 0.0))
		if ft > 0.0:
			ft = maxf(0.0, ft - delta)
			w["flash_t"] = ft
			var fr: TextureRect = w.get("flash_rect") as TextureRect
			if fr != null:
				fr.modulate.a = clampf(ft / 0.38, 0.0, 1.0)


func _on_yellow_abilities_changed(state: Dictionary) -> void:
	if _btn_seal != null:
		_btn_seal.visible = bool(state.get("has_fire_seal", false))
	var gcd_rem: float = float(state.get("gcd_rem", 0.0))
	var gcd_total: float = maxf(0.1, float(state.get("gcd_total", 0.9)))
	var pairs: Array = [
		[1, state.get("ab1", {}) as Dictionary],
		[2, state.get("ab2", {}) as Dictionary],
		[3, state.get("ab3", {}) as Dictionary],
		[4, state.get("ab4", {}) as Dictionary],
		[5, state.get("ab5", {}) as Dictionary],
	]
	for pair in pairs:
		var slot_idx: int = int(pair[0])
		var info: Dictionary = pair[1] as Dictionary
		if not _ab_widgets.has(slot_idx) or info.is_empty():
			continue
		var w: Dictionary = _ab_widgets[slot_idx] as Dictionary
		var bg_dark: TextureRect = w.get("bg_dark") as TextureRect
		var radial_fill: TextureProgressBar = w.get("radial_fill") as TextureProgressBar
		var ring_sweep: TextureProgressBar = w.get("ring_sweep") as TextureProgressBar
		var cd_lbl: Label = w.get("cd_lbl") as Label
		var new_icon_path: String = str(info.get("icon_path", ""))
		if not new_icon_path.is_empty() and new_icon_path != str(w.get("icon_path", "")):
			var tex: Texture2D = _load_ability_icon_tex(new_icon_path)
			if tex != null:
				w["icon_path"] = new_icon_path
				if bg_dark != null:
					bg_dark.texture = tex
				if radial_fill != null:
					radial_fill.texture_progress = tex

		var cd_rem: float = float(info.get("cd_rem", 0.0))
		var cd_total: float = maxf(0.1, float(info.get("cd_total", 6.0)))
		var afford: bool = bool(info.get("can_afford", true))
		var active_rem: float = 0.0
		var active_total: float = 1.0
		if cd_rem > 0.05:
			active_rem = cd_rem
			active_total = cd_total
		elif gcd_rem > 0.05:
			active_rem = gcd_rem
			active_total = gcd_total

		if active_rem > 0.05:
			var prog: float = clampf(1.0 - (active_rem / active_total), 0.0, 1.0)
			if radial_fill != null:
				radial_fill.value = prog
				radial_fill.tint_progress = Color(0.95, 0.95, 0.98, 1.0)
			if ring_sweep != null:
				ring_sweep.visible = true
				ring_sweep.value = prog
			if cd_lbl != null:
				cd_lbl.text = "%.1fث" % active_rem
			w["was_cooling"] = true
		else:
			if radial_fill != null:
				radial_fill.value = 1.0
				radial_fill.tint_progress = Color(1.0, 1.0, 1.0, 1.0) if afford else Color(0.55, 0.54, 0.56, 0.92)
			if ring_sweep != null:
				ring_sweep.visible = false
			if cd_lbl != null:
				cd_lbl.text = ""
			if bool(w.get("was_cooling", false)):
				w["was_cooling"] = false
				w["flash_t"] = 0.38

func _on_target_frame_changed(info: Dictionary) -> void:
	var has_tgt: bool = bool(info.get("has_target", false))
	if _tgt_panel != null:
		_tgt_panel.visible = has_tgt
	if _feedback_lbl != null:
		_feedback_lbl.offset_top = 172 if has_tgt else 92
		_feedback_lbl.offset_bottom = 200 if has_tgt else 120

	if has_tgt and _tgt_panel != null:
		var is_friendly: bool = bool(info.get("is_friendly", false))
		var is_boss: bool = bool(info.get("is_boss", false))
		var lvl: int = int(info.get("level", 1))
		var hp_cur: int = int(info.get("hp", 0))
		var hp_max: int = maxi(1, int(info.get("max_hp", 1)))
		var hp_pct: float = clampf(float(info.get("hp_pct", 0.0)) * 100.0, 0.0, 100.0)
		var in_rng: bool = bool(info.get("in_melee_range", false))
		var dist: float = float(info.get("distance", 0.0))

		if is_friendly:
			var nkind: String = str(info.get("npc_kind", "npc"))
			var f_border: Color = Color(0.96, 0.78, 0.26, 0.96) if nkind == "vendor" else (Color(0.32, 0.84, 1.0, 0.96) if nkind == "quest" else Color(0.28, 0.88, 0.62, 0.96))
			_tgt_panel.add_theme_stylebox_override("panel", _make_iron_box(Color(0.04, 0.06, 0.07, 0.93), f_border, 2, 10))
			if _tgt_lvl_lbl != null:
				_tgt_lvl_lbl.text = "🛒 فروشنده" if nkind == "vendor" else ("❗ مأموریت" if nkind == "quest" else "👤 اهالی")
			if _tgt_name_lbl != null:
				_tgt_name_lbl.text = str(info.get("name_fa", ""))
			if _tgt_range_lbl != null:
				_tgt_range_lbl.text = "● %.1fm" % dist
				_tgt_range_lbl.add_theme_color_override("font_color", Color(0.56, 0.94, 0.78))
			if _tgt_hp_bar != null:
				_tgt_hp_bar.value = 100.0
			if _tgt_hp_lbl != null:
				var role_s: String = str(info.get("role_fa", ""))
				_tgt_hp_lbl.text = ("دوبار لمس برای باز کردن" + ((" • " + role_s) if not role_s.is_empty() else ""))
		else:
			var border_col: Color = Color(0.98, 0.78, 0.24, 1.0) if is_boss else Color(0.84, 0.34, 0.22, 0.96)
			_tgt_panel.add_theme_stylebox_override("panel", _make_iron_box(Color(0.06, 0.035, 0.045, 0.93), border_col, 2, 10))
			if _tgt_lvl_lbl != null:
				var arch_fa: String = str(info.get("archetype_fa", ""))
				if is_boss:
					_tgt_lvl_lbl.text = "👑 Lv %d" % lvl
				elif not arch_fa.is_empty():
					_tgt_lvl_lbl.text = "⚔ %s" % arch_fa
				else:
					_tgt_lvl_lbl.text = "Lv %d" % lvl
			if _tgt_name_lbl != null:
				_tgt_name_lbl.text = str(info.get("name_fa", ""))
			var is_int_cast: bool = bool(info.get("is_casting_interruptible", false))
			if _tgt_range_lbl != null:
				if is_int_cast:
					_tgt_range_lbl.text = str(info.get("cast_label_fa", "⚡ قابل قطع!"))
					_tgt_range_lbl.add_theme_color_override("font_color", Color(0.36, 0.96, 1.0))
				else:
					_tgt_range_lbl.text = "● در برد (حمله خودکار)" if in_rng else ("● %.1fm" % dist)
					_tgt_range_lbl.add_theme_color_override("font_color", Color(0.42, 0.94, 0.56) if in_rng else Color(1.0, 0.68, 0.28))
			if _tgt_hp_bar != null:
				_tgt_hp_bar.value = hp_pct
			if _tgt_hp_lbl != null:
				_tgt_hp_lbl.text = "%d / %d (%d%%)" % [hp_cur, hp_max, int(round(hp_pct))]

		# Rebuild Live Debuff Badges
		if _tgt_debuff_hb != null:
			for ch in _tgt_debuff_hb.get_children():
				ch.queue_free()
			var debuffs: Array = info.get("debuffs", []) as Array
			_tgt_debuff_hb.visible = not debuffs.is_empty()
			for d_item in debuffs:
				var dd: Dictionary = d_item as Dictionary
				var dk: String = str(dd.get("key", ""))
				var bg_c: Color = Color(0.32, 0.14, 0.06, 0.95)
				var bd_c: Color = Color(0.98, 0.64, 0.22, 0.96)
				if dk == "bleeding":
					bg_c = Color(0.36, 0.06, 0.08, 0.95)
					bd_c = Color(1.0, 0.30, 0.28, 0.96)
				elif dk == "slow":
					bg_c = Color(0.08, 0.20, 0.34, 0.95)
					bd_c = Color(0.48, 0.84, 1.0, 0.96)
				elif dk == "stagger" or dk == "stunned":
					bg_c = Color(0.28, 0.22, 0.06, 0.95)
					bd_c = Color(1.0, 0.86, 0.28, 0.98)
				var pill := PanelContainer.new()
				pill.add_theme_stylebox_override("panel", _make_iron_box(bg_c, bd_c, 1, 5))
				var plbl := Label.new()
				plbl.text = " %s %s %.1fs " % [str(dd.get("icon", "✦")), str(dd.get("label_fa", dk)), float(dd.get("remaining", 0.0))]
				plbl.add_theme_font_size_override("font_size", 10)
				plbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.86))
				pill.add_child(plbl)
				pill.mouse_filter = Control.MOUSE_FILTER_STOP
				var cap_dk: String = dk
				var cap_dlbl: String = str(dd.get("label_fa", dk))
				var cap_rem: float = float(dd.get("remaining", 0.0))
				_attach_long_press(pill, func() -> void:
					if _hud_tooltip != null and is_instance_valid(pill):
						var ddesc: String = "اثر وضعیتی فعال روی هدف."
						match cap_dk:
							"armor_break": ddesc = "زره هدف شکسته شده و ۳۵٪ آسیب بیشتری دریافت می‌کند."
							"bleeding": ddesc = "هدف در حال خونریزی است و به‌صورت پیوسته آسیب می‌بیند."
							"slow": ddesc = "سرعت حرکت هدف به شدت کاهش یافته است."
							"stagger": ddesc = "تعادل هدف برهم خورده و موقتاً قادر به حمله نیست."
						_hud_tooltip.show_info_tooltip(cap_dlbl, "اثر روی هدف • %.1f ثانیه" % cap_rem, [], ddesc, pill.get_global_rect(), bd_c)
				)
				_tgt_debuff_hb.add_child(pill)

	# Update Player Combat / Buff Status Pill
	if _player_buff_lbl != null:
		var tags: Array = []
		if bool(info.get("player_in_combat", false)):
			tags.append("⚔ در نبرد")
		if bool(info.get("player_guarding", false)):
			tags.append("🛡 گارد فعال")
		var hpct: float = float(info.get("haste_pct", 0.0))
		if hpct > 0.01 and bool(info.get("player_in_combat", false)):
			tags.append("⚡ شتاب +%d%%" % int(round(hpct * 100.0)))
		_player_buff_lbl.visible = not tags.is_empty()
		if not tags.is_empty():
			_player_buff_lbl.text = "  •  ".join(tags)

# ==============================================================================
# FLOATING INVISIBLE TOUCH-ANYWHERE MOVEMENT CONTROLLER
# ==============================================================================
func _is_blocking_ui_open() -> bool:
	if _hud_edit_mode:
		return true
	if _drawer_panel != null and _drawer_panel.visible:
		return true
	if _dlg_panel != null and _dlg_panel.visible:
		return true
	if _inventory_modal != null and _inventory_modal.visible:
		return true
	if _world_map_modal != null and _world_map_modal.visible:
		return true
	if _loot_panel != null and _loot_panel.visible:
		return true
	if _vendor_panel != null and _vendor_panel.visible:
		return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if _player == null or _is_blocking_ui_open():
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_SPACE:
			if _player.has_method("request_jump"):
				_player.request_jump()


func set_world_tap_handler(cb: Callable) -> void:
	_world_tap_handler = cb


func _register_open_screen_tap(tap_pos: Vector2) -> void:
	if _player == null or _is_blocking_ui_open():
		return
	if _world_tap_handler.is_valid():
		var handled: bool = bool(_world_tap_handler.call(tap_pos))
		if handled:
			_last_jump_tap_time = 0.0
			return
	var now: float = Time.get_ticks_msec() * 0.001
	var tap_gap: float = now - _last_jump_tap_time
	# Require a genuine second tap (gap >= 0.055s prevents duplicate touch/mouse events on 1 tap!)
	if tap_gap >= 0.055 and tap_gap <= 0.36 and tap_pos.distance_to(_last_jump_tap_pos) <= 104.0:
		_last_jump_tap_time = 0.0
		if _player.has_method("request_jump"):
			_player.request_jump()
	else:
		_last_jump_tap_time = now
		_last_jump_tap_pos = tap_pos


func _on_touch_move_pad_input(event: InputEvent) -> void:
	if _player == null or _is_blocking_ui_open():
		_jump_tap_starts.clear()
		if _move_active and _player != null:
			_move_active = false
			_move_touch_idx = -1
			_player.set_joystick_input(Vector2.ZERO, Vector2.ZERO, 0.0)
		return

	var now_msec: int = Time.get_ticks_msec()
	var now: float = float(now_msec) * 0.001
	if event is InputEventScreenTouch:
		_last_touch_event_msec = now_msec
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			_jump_tap_starts[st.index] = {"t": now, "pos": st.position}
			if not _move_active:
				_move_active = true
				_move_touch_idx = st.index
				_move_origin = st.position
		else:
			if _jump_tap_starts.has(st.index):
				var info: Dictionary = _jump_tap_starts[st.index] as Dictionary
				_jump_tap_starts.erase(st.index)
				var dt: float = now - float(info.get("t", 0.0))
				var p0: Vector2 = info.get("pos", st.position) as Vector2
				if dt <= 0.26 and st.position.distance_to(p0) <= 36.0:
					_register_open_screen_tap(st.position)
			if _move_active and st.index == _move_touch_idx:
				_move_active = false
				_move_touch_idx = -1
				_player.set_joystick_input(Vector2.ZERO, Vector2.ZERO, 0.0)
	elif event is InputEventScreenDrag:
		_last_touch_event_msec = now_msec
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if _move_active and sd.index == _move_touch_idx:
			_apply_floating_move_drag(sd.position)
	elif event is InputEventMouseButton:
		# Ignore Android emulated mouse events from touch so 1 finger tap NEVER fires twice!
		if DisplayServer.is_touchscreen_available() or (now_msec - _last_touch_event_msec) < 900:
			return
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_jump_tap_starts[-99] = {"t": now, "pos": mb.position}
				if not _move_active:
					_move_active = true
					_move_touch_idx = -99
					_move_origin = mb.position
			else:
				if _jump_tap_starts.has(-99):
					var minfo: Dictionary = _jump_tap_starts[-99] as Dictionary
					_jump_tap_starts.erase(-99)
					var mdt: float = now - float(minfo.get("t", 0.0))
					var mp0: Vector2 = minfo.get("pos", mb.position) as Vector2
					if mdt <= 0.26 and mb.position.distance_to(mp0) <= 36.0:
						_register_open_screen_tap(mb.position)
				if _move_active and _move_touch_idx == -99:
					_move_active = false
					_move_touch_idx = -1
					_player.set_joystick_input(Vector2.ZERO, Vector2.ZERO, 0.0)
	elif event is InputEventMouseMotion:
		if DisplayServer.is_touchscreen_available() or (now_msec - _last_touch_event_msec) < 900:
			return
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if _move_active and _move_touch_idx == -99:
			_apply_floating_move_drag(mm.position)


func _apply_floating_move_drag(cur_pos: Vector2) -> void:
	var delta: Vector2 = cur_pos - _move_origin
	var dist: float = delta.length()
	if dist < MOVE_DEADZONE:
		_player.set_joystick_input(Vector2.ZERO, Vector2.ZERO, 0.0)
		return
	# Gently pull floating origin when dragged far so reversing direction feels instant!
	var max_pull: float = MOVE_DRAG_RADIUS * 1.45
	if dist > max_pull:
		_move_origin = cur_pos - delta.normalized() * max_pull
		delta = cur_pos - _move_origin
		dist = delta.length()
	var mag: float = clampf((dist - MOVE_DEADZONE) / maxf(1.0, MOVE_DRAG_RADIUS - MOVE_DEADZONE), 0.0, 1.0)
	_player.set_joystick_input(delta.normalized(), delta.normalized(), mag)


# ==============================================================================
# HUD LAYOUT & ICON SCALE CUSTOMIZER (SETTINGS TAB + LIVE DRAG EDIT MODE)
# ==============================================================================
func _get_default_hud_layout() -> Dictionary:
	return {
		"left_scale": 1.0,
		"right_scale": 1.0,
		"center_scale": 1.0,
		"top_scale": 1.0,
		"hud_opacity": 0.96,
		"left_dx": 0.0, "left_dy": 0.0,
		"right_dx": 0.0, "right_dy": 0.0,
		"center_dx": 0.0, "center_dy": 0.0,
		"target_dx": 0.0, "target_dy": 0.0,
		"cam_dx": 0.0, "cam_dy": 0.0,
		"top_dx": 0.0, "top_dy": 0.0,
	}


func _load_hud_layout() -> void:
	_hud_layout_cfg = _get_default_hud_layout()
	if not FileAccess.file_exists(HUD_LAYOUT_SAVE_PATH):
		return
	var f := FileAccess.open(HUD_LAYOUT_SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		var d: Dictionary = parsed as Dictionary
		for k in _hud_layout_cfg.keys():
			if d.has(k):
				_hud_layout_cfg[k] = float(d[k])


func _save_hud_layout() -> void:
	var f := FileAccess.open(HUD_LAYOUT_SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(_hud_layout_cfg))
	f.close()


func _reset_hud_layout() -> void:
	_hud_layout_cfg = _get_default_hud_layout()
	_apply_hud_layout()
	_save_hud_layout()


func _apply_hud_layout() -> void:
	if _hud_layout_cfg.is_empty():
		_hud_layout_cfg = _get_default_hud_layout()
	var ls: float = clampf(float(_hud_layout_cfg.get("left_scale", 1.0)), 0.65, 1.45)
	var rs: float = clampf(float(_hud_layout_cfg.get("right_scale", 1.0)), 0.65, 1.45)
	var cs: float = clampf(float(_hud_layout_cfg.get("center_scale", 1.0)), 0.65, 1.45)
	var ts: float = clampf(float(_hud_layout_cfg.get("top_scale", 1.0)), 0.65, 1.45)
	var tgts: float = clampf(float(_hud_layout_cfg.get("target_scale", ts)), 0.65, 1.45)
	var cams: float = clampf(float(_hud_layout_cfg.get("cam_scale", 1.0)), 0.65, 1.45)
	var maps: float = clampf(float(_hud_layout_cfg.get("map_scale", 1.0)), 0.65, 1.45)
	var op: float = clampf(float(_hud_layout_cfg.get("hud_opacity", 0.96)), 0.50, 1.0)

	if _left_cluster != null:
		var ldx: float = clampf(float(_hud_layout_cfg.get("left_dx", 0.0)), -16.0, 420.0)
		var ldy: float = clampf(float(_hud_layout_cfg.get("left_dy", 0.0)), -380.0, 14.0)
		_left_cluster.modulate.a = op
		_left_cluster.offset_left = 18.0 + ldx
		_left_cluster.offset_right = 214.0 + ldx
		_left_cluster.offset_top = -156.0 + ldy
		_left_cluster.offset_bottom = -16.0 + ldy
		_left_cluster.pivot_offset = Vector2(0.0, 140.0)
		_left_cluster.scale = Vector2(ls, ls)

	if _right_cluster != null:
		var rdx: float = clampf(float(_hud_layout_cfg.get("right_dx", 0.0)), -420.0, 14.0)
		var rdy: float = clampf(float(_hud_layout_cfg.get("right_dy", 0.0)), -380.0, 14.0)
		_right_cluster.modulate.a = op
		_right_cluster.offset_left = -426.0 + rdx
		_right_cluster.offset_right = -16.0 + rdx
		_right_cluster.offset_top = -208.0 + rdy
		_right_cluster.offset_bottom = -14.0 + rdy
		_right_cluster.pivot_offset = Vector2(346.0, 194.0)
		_right_cluster.scale = Vector2(rs, rs)

	if _center_cluster != null:
		var cdx: float = clampf(float(_hud_layout_cfg.get("center_dx", 0.0)), -360.0, 360.0)
		var cdy: float = clampf(float(_hud_layout_cfg.get("center_dy", 0.0)), -360.0, 10.0)
		_center_cluster.modulate.a = op
		_center_cluster.offset_left = -168.0 + cdx
		_center_cluster.offset_right = 168.0 + cdx
		_center_cluster.offset_top = -194.0 + cdy
		_center_cluster.offset_bottom = -8.0 + cdy
		_center_cluster.pivot_offset = Vector2(168.0, 186.0)
		_center_cluster.scale = Vector2(cs, cs)

	if _tgt_panel != null:
		var tdx: float = float(_hud_layout_cfg.get("target_dx", 0.0))
		var tdy: float = float(_hud_layout_cfg.get("target_dy", 0.0))
		_tgt_panel.offset_left = -162.0 + tdx
		_tgt_panel.offset_right = 162.0 + tdx
		_tgt_panel.offset_top = 82.0 + tdy
		_tgt_panel.offset_bottom = 154.0 + tdy
		_tgt_panel.pivot_offset = Vector2(162.0, 0.0)
		_tgt_panel.scale = Vector2(tgts, tgts)

	if _camera_cluster != null:
		var mdx: float = clampf(float(_hud_layout_cfg.get("cam_dx", 0.0)), -14.0, 1140.0)
		var mdy: float = clampf(float(_hud_layout_cfg.get("cam_dy", 0.0)), -60.0, 520.0)
		_camera_cluster.modulate.a = op
		_camera_cluster.scale = Vector2(cams, cams)
		_camera_cluster.offset_left = 18.0 + mdx
		_camera_cluster.offset_right = 84.0 + mdx
		_camera_cluster.offset_top = 86.0 + mdy
		_camera_cluster.offset_bottom = 152.0 + mdy
		_camera_cluster.pivot_offset = Vector2(33.0, 33.0)
		_camera_cluster.scale = Vector2(ts, ts)

	if _map_cluster != null:
		var mapdx: float = clampf(float(_hud_layout_cfg.get("map_dx", 0.0)), -14.0, 1140.0)
		var mapdy: float = clampf(float(_hud_layout_cfg.get("map_dy", 0.0)), -120.0, 480.0)
		_map_cluster.modulate.a = op
		_map_cluster.scale = Vector2(maps, maps)
		_map_cluster.offset_left = 18.0 + mapdx
		_map_cluster.offset_right = 84.0 + mapdx
		_map_cluster.offset_top = 158.0 + mapdy
		_map_cluster.offset_bottom = 224.0 + mapdy
		_map_cluster.pivot_offset = Vector2(33.0, 33.0)
		_map_cluster.scale = Vector2(ts, ts)

	if _top_bar != null:
		var hdx: float = float(_hud_layout_cfg.get("top_dx", 0.0))
		var hdy: float = float(_hud_layout_cfg.get("top_dy", 0.0))
		_top_bar.offset_left = 14.0 + hdx
		_top_bar.offset_right = -14.0 + hdx
		_top_bar.offset_top = 6.0 + hdy
		_top_bar.offset_bottom = 54.0 + hdy
		_top_bar.scale = Vector2(1.0, ts)


func _add_hud_scale_slider(title_fa: String, cfg_key: String) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_iron_box(Color(0.09, 0.08, 0.12, 0.92), Color(0.46, 0.36, 0.22, 0.80), 1, 8))
	_drawer_content.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)
	var cur_val: float = float(_hud_layout_cfg.get(cfg_key, 1.0))
	var lbl := Label.new()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.96, 0.88, 0.70))
	lbl.text = "%s: %d%%" % [title_fa, int(round(cur_val * 100.0))]
	vb.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = 0.70
	sl.max_value = 1.40
	sl.step = 0.05
	sl.value = cur_val
	var k_cap: String = cfg_key
	var t_cap: String = title_fa
	sl.value_changed.connect(func(v: float) -> void:
		_hud_layout_cfg[k_cap] = v
		lbl.text = "%s: %d%%" % [t_cap, int(round(v * 100.0))]
		_apply_hud_layout()
	)
	vb.add_child(sl)


func _set_hud_edit_mode(enabled: bool) -> void:
	_hud_edit_mode = enabled
	if get_tree() != null:
		get_tree().call_group("ssne_scroll_minimap", "set_edit_mode", enabled)
	if _hud_edit_banner != null:
		_hud_edit_banner.visible = enabled
	if _move_active and _player != null:
		_move_active = false
		_move_touch_idx = -1
		_player.set_joystick_input(Vector2.ZERO, Vector2.ZERO, 0.0)

	# Clear previous drag overlays
	for ov in _hud_edit_overlays.values():
		if is_instance_valid(ov):
			(ov as Node).queue_free()
	_hud_edit_overlays.clear()

	if not enabled:
		_hud_drag_key = ""
		if _tgt_panel != null and _player != null:
			_on_target_frame_changed(_player.get_target_frame_info())
		return

	# Temporarily show Target Frame so user can drag/position it too!
	if _tgt_panel != null:
		_tgt_panel.visible = true

	var groups: Array = [
		["left", "دکمه‌های چپ", _left_cluster],
		["right", "دکمه‌های راست", _right_cluster],
		["center", "مدالیون آواتار", _center_cluster],
		["target", "کادر هدف", _tgt_panel],
		["cam", "دوربین", _camera_cluster],
		["map", "نقشه", _map_cluster],
	]
	for g in groups:
		var gk: String = str(g[0])
		var glbl: String = str(g[1])
		var target_ctrl: Control = g[2] as Control
		if target_ctrl == null:
			continue
		var ov := PanelContainer.new()
		ov.set_anchors_preset(Control.PRESET_FULL_RECT)
		ov.z_index = 30
		ov.add_theme_stylebox_override("panel", _make_iron_box(Color(0.96, 0.76, 0.24, 0.22), Color(1.0, 0.86, 0.30, 0.98), 2, 10))
		var l := Label.new()
		l.text = "✥ " + glbl
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78))
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 1.0))
		l.add_theme_constant_override("outline_size", 3)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ov.add_child(l)
		var key_cap: String = gk
		ov.gui_input.connect(func(ev: InputEvent) -> void:
			_on_hud_edit_drag_input(ev, key_cap)
		)
		target_ctrl.add_child(ov)
		_hud_edit_overlays[gk] = ov
	_select_hud_edit_group("center")


func _on_hud_edit_drag_input(ev: InputEvent, group_key: String) -> void:
	if not _hud_edit_mode:
		return
	if ev is InputEventScreenTouch:
		var st: InputEventScreenTouch = ev as InputEventScreenTouch
		if st.pressed:
			_hud_drag_key = group_key
			_hud_drag_is_touch = true
			_select_hud_edit_group(group_key)
		elif _hud_drag_key == group_key:
			_hud_drag_key = ""
			_hud_drag_is_touch = false
	elif ev is InputEventScreenDrag:
		var sd: InputEventScreenDrag = ev as InputEventScreenDrag
		if _hud_drag_key == group_key and _hud_drag_is_touch:
			_hud_layout_cfg[group_key + "_dx"] = float(_hud_layout_cfg.get(group_key + "_dx", 0.0)) + sd.relative.x
			_hud_layout_cfg[group_key + "_dy"] = float(_hud_layout_cfg.get(group_key + "_dy", 0.0)) + sd.relative.y
			_apply_hud_layout()
	elif ev is InputEventMouseButton:
		if _hud_drag_is_touch:
			return
		var mb: InputEventMouseButton = ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_hud_drag_key = group_key
				_select_hud_edit_group(group_key)
			elif _hud_drag_key == group_key:
				_hud_drag_key = ""
	elif ev is InputEventMouseMotion:
		if _hud_drag_is_touch:
			return
		var mm: InputEventMouseMotion = ev as InputEventMouseMotion
		if _hud_drag_key == group_key:
			_hud_layout_cfg[group_key + "_dx"] = float(_hud_layout_cfg.get(group_key + "_dx", 0.0)) + mm.relative.x
			_hud_layout_cfg[group_key + "_dy"] = float(_hud_layout_cfg.get(group_key + "_dy", 0.0)) + mm.relative.y
			_apply_hud_layout()

func _input(event: InputEvent) -> void:
	# Guarantee floating touch-anywhere movement continues across UI edges and ALWAYS stops on finger release!
	if not _move_active or _player == null:
		return
	if _is_blocking_ui_open():
		_move_active = false
		_move_touch_idx = -1
		_player.set_joystick_input(Vector2.ZERO, Vector2.ZERO, 0.0)
		return
	if event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _move_touch_idx:
			_apply_floating_move_drag(sd.position)
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if not st.pressed and st.index == _move_touch_idx:
			_move_active = false
			_move_touch_idx = -1
			_player.set_joystick_input(Vector2.ZERO, Vector2.ZERO, 0.0)
	elif event is InputEventMouseMotion and _move_touch_idx == -99:
		_apply_floating_move_drag((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton and _move_touch_idx == -99:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_move_active = false
			_move_touch_idx = -1
			_player.set_joystick_input(Vector2.ZERO, Vector2.ZERO, 0.0)


func _add_hud_opacity_slider(title_fa: String, cfg_key: String) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_iron_box(Color(0.09, 0.08, 0.12, 0.92), Color(0.46, 0.36, 0.22, 0.80), 1, 8))
	_drawer_content.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)
	var cur_val: float = float(_hud_layout_cfg.get(cfg_key, 0.96))
	var lbl := Label.new()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
	lbl.text = "%s: %d%%" % [title_fa, int(round(cur_val * 100.0))]
	vb.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = 0.50
	sl.max_value = 1.00
	sl.step = 0.05
	sl.value = cur_val
	var k_cap: String = cfg_key
	var t_cap: String = title_fa
	sl.value_changed.connect(func(v: float) -> void:
		_hud_layout_cfg[k_cap] = v
		lbl.text = "%s: %d%%" % [t_cap, int(round(v * 100.0))]
		_apply_hud_layout()
	)
	vb.add_child(sl)


func set_camera_zoom_stage(stage_idx: int, badge_text: String) -> void:
	if _cam_stage_lbl != null:
		_cam_stage_lbl.text = badge_text
	if _btn_camera_zoom != null:
		var bd_col: Color = Color(0.86, 0.68, 0.30, 0.95)
		if stage_idx == 1:
			bd_col = Color(0.45, 0.80, 0.96, 0.96)
		elif stage_idx == 2:
			bd_col = Color(0.66, 0.56, 0.98, 0.96)
		elif stage_idx == 3:
			bd_col = Color(1.0, 0.82, 0.28, 1.0)
		_style_iron_btn(_btn_camera_zoom, Color(0.11, 0.12, 0.17, 0.92), bd_col, 22, 14)


# ==============================================================================
# ENEMY CORPSE LOOT BAG POPUP (ICON-BASED DROP PICKUP)
# ==============================================================================
func _load_catalog_icon(iid: String) -> Texture2D:
	var meta: Dictionary = SSNEItemCatalog.get_item(iid)
	var fname: String = str(meta.get("icon", ""))
	if fname.is_empty():
		return null
	var full_path: String = fname if fname.begins_with("res://") else (SSNEItemCatalog.ICON_DIR + fname)
	if ResourceLoader.exists(full_path):
		var t: Texture2D = load(full_path) as Texture2D
		if t != null:
			return t
	var abs_p: String = ProjectSettings.globalize_path(full_path)
	if FileAccess.file_exists(abs_p):
		var img := Image.load_from_file(abs_p)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func _build_loot_bag_popup(hud_root: Control) -> void:
	_loot_panel = PanelContainer.new()
	_loot_panel.name = "EnemyLootBagPanel"
	_loot_panel.visible = false
	_loot_panel.anchor_left = 0.5
	_loot_panel.anchor_right = 0.5
	_loot_panel.anchor_top = 0.5
	_loot_panel.anchor_bottom = 0.5
	_loot_panel.offset_left = -210.0
	_loot_panel.offset_right = 210.0
	_loot_panel.offset_top = -155.0
	_loot_panel.offset_bottom = 155.0
	_loot_panel.add_theme_stylebox_override("panel", _make_iron_box(Color(0.055, 0.048, 0.062, 0.96), Color(0.86, 0.68, 0.28, 0.98), 2, 12))
	hud_root.add_child(_loot_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 12)
	_loot_panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	_loot_title_lbl = Label.new()
	_loot_title_lbl.text = "🎒 غنیمت دشمن"
	_loot_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loot_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_loot_title_lbl.add_theme_font_size_override("font_size", 16)
	_loot_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.48))
	hdr.add_child(_loot_title_lbl)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(34, 30)
	_style_iron_btn(close_btn, Color(0.24, 0.08, 0.08, 0.95), Color(0.84, 0.34, 0.28, 0.95), 14, 6)
	close_btn.pressed.connect(close_loot_bag)
	hdr.add_child(close_btn)

	var hint_lbl := Label.new()
	hint_lbl.text = "روی هر آیکون کلیک کنید تا به کوله‌پشتی اضافه شود:"
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint_lbl.add_theme_font_size_override("font_size", 11)
	hint_lbl.add_theme_color_override("font_color", Color(0.76, 0.78, 0.82))
	vb.add_child(hint_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	_loot_grid = GridContainer.new()
	_loot_grid.columns = 3
	_loot_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loot_grid.add_theme_constant_override("h_separation", 8)
	_loot_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_loot_grid)

	var loot_all_btn := Button.new()
	loot_all_btn.text = "✨ برداشتن همه غنیمت‌ها"
	loot_all_btn.custom_minimum_size = Vector2(0, 36)
	_style_iron_btn(loot_all_btn, Color(0.14, 0.26, 0.18, 0.96), Color(0.42, 0.86, 0.56, 0.96), 13, 8)
	loot_all_btn.pressed.connect(_on_loot_all_pressed)
	vb.add_child(loot_all_btn)


func open_loot_bag(enemy: SSNE3DEnemy) -> void:
	if enemy == null or not is_instance_valid(enemy) or not enemy.has_unlooted_items():
		return
	if _vendor_panel != null and _vendor_panel.visible:
		close_vendor_shop()
	_loot_enemy = enemy
	if _loot_title_lbl != null:
		_loot_title_lbl.text = "🎒 غنیمت: " + enemy.enemy_name_fa
	_rebuild_loot_bag_ui()
	if _loot_panel != null:
		_loot_panel.visible = true


func close_loot_bag() -> void:
	_loot_enemy = null
	_cancel_long_press()
	if _loot_panel != null:
		_loot_panel.visible = false


func _rebuild_loot_bag_ui() -> void:
	if _loot_grid == null:
		return
	for ch in _loot_grid.get_children():
		ch.queue_free()
	if _loot_enemy == null or not is_instance_valid(_loot_enemy) or not _loot_enemy.has_unlooted_items():
		close_loot_bag()
		return
	var drops: Array = _loot_enemy.get_loot_items()
	for i in range(drops.size()):
		var d: Dictionary = drops[i] as Dictionary
		var dtype: String = str(d.get("type", "item"))
		var iid: String = str(d.get("item_id", ""))
		var qty: int = int(d.get("qty", 1))

		var card := Button.new()
		card.custom_minimum_size = Vector2(118, 92)
		var border_col: Color = Color(0.86, 0.68, 0.28, 0.95)
		var title_s: String = ""
		var icon_tex: Texture2D = null

		if dtype == "coins":
			title_s = "%d سیگلوس" % qty
			border_col = Color(1.0, 0.82, 0.26, 0.98)
			if ResourceLoader.exists("res://assets/icons/items/item_armband_gold.png"):
				icon_tex = load("res://assets/icons/items/item_armband_gold.png") as Texture2D
		else:
			var meta: Dictionary = SSNEItemCatalog.get_item(iid)
			title_s = str(meta.get("name_fa", iid))
			if qty > 1:
				title_s += " ×%d" % qty
			var rar: String = str(meta.get("rarity", "معمولی"))
			border_col = SSNEItemCatalog.RARITY_COLORS.get(rar, Color(0.76, 0.72, 0.64, 1.0)) as Color
			icon_tex = _load_catalog_icon(iid)

		_style_iron_btn(card, Color(0.08, 0.075, 0.095, 0.96), border_col, 11, 8)
		var cvb := VBoxContainer.new()
		cvb.set_anchors_preset(Control.PRESET_FULL_RECT)
		cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.alignment = BoxContainer.ALIGNMENT_CENTER
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)

		var tex_rect := TextureRect.new()
		tex_rect.custom_minimum_size = Vector2(46, 46)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if icon_tex != null:
			tex_rect.texture = icon_tex
		cvb.add_child(tex_rect)

		var nlbl := Label.new()
		nlbl.text = title_s
		nlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nlbl.add_theme_font_size_override("font_size", 10)
		nlbl.add_theme_color_override("font_color", Color(0.96, 0.92, 0.84))
		cvb.add_child(nlbl)

		var capture_idx: int = i
		var cap_iid: String = "siglos_coins" if dtype == "coins" else iid
		var cap_qty: int = qty
		_attach_long_press(card, func() -> void:
			if _hud_tooltip != null and is_instance_valid(card):
				_hud_tooltip.show_item_tooltip(cap_iid, card.get_global_rect(), cap_qty, "برای برداشتن یک‌بار لمس کنید")
		)
		card.pressed.connect(func() -> void:
			if _consume_long_press_flag(card):
				return
			_on_loot_item_clicked(capture_idx)
		)
		_loot_grid.add_child(card)


func _on_loot_item_clicked(idx: int) -> void:
	if _loot_enemy == null or not is_instance_valid(_loot_enemy) or _player == null:
		close_loot_bag()
		return
	var drops: Array = _loot_enemy.get_loot_items()
	if idx < 0 or idx >= drops.size():
		return
	var d: Dictionary = drops[idx] as Dictionary
	var dtype: String = str(d.get("type", "item"))
	var iid: String = str(d.get("item_id", ""))
	var qty: int = int(d.get("qty", 1))

	if dtype == "coins":
		if SSNEPlayerState != null and SSNEPlayerState.has_method("add_siglos"):
			SSNEPlayerState.add_siglos(qty)
		_loot_enemy.take_loot_at(idx)
		show_feedback("💰 +%d سکه سیگلوس برداشته شد" % qty)
	else:
		var ok: bool = _player.add_bag_item(iid, qty)
		if not ok:
			show_feedback("کوله‌پشتی پر است! ابتدا فضایی خالی کنید.")
			return
		_loot_enemy.take_loot_at(idx)
		var meta: Dictionary = SSNEItemCatalog.get_item(iid)
		show_feedback("🎒 برداشته شد: %s" % str(meta.get("name_fa", iid)))

	if SSNEAudio != null:
		SSNEAudio.play_sfx("ui_click", -4.5)
	refresh_stats()
	_rebuild_loot_bag_ui()


func _on_loot_all_pressed() -> void:
	if _loot_enemy == null or not is_instance_valid(_loot_enemy) or _player == null:
		close_loot_bag()
		return
	var picked_cnt: int = 0
	var idx: int = 0
	while _loot_enemy != null and is_instance_valid(_loot_enemy) and _loot_enemy.has_unlooted_items():
		var drops: Array = _loot_enemy.get_loot_items()
		if idx >= drops.size():
			break
		var d: Dictionary = drops[idx] as Dictionary
		var dtype: String = str(d.get("type", "item"))
		var iid: String = str(d.get("item_id", ""))
		var qty: int = int(d.get("qty", 1))
		if dtype == "coins":
			if SSNEPlayerState != null and SSNEPlayerState.has_method("add_siglos"):
				SSNEPlayerState.add_siglos(qty)
			_loot_enemy.take_loot_at(idx)
			picked_cnt += 1
		else:
			if _player.add_bag_item(iid, qty):
				_loot_enemy.take_loot_at(idx)
				picked_cnt += 1
			else:
				idx += 1
				show_feedback("برخی آیتم‌ها جا نشدند — کوله‌پشتی پر است!")
				break
	if picked_cnt > 0:
		show_feedback("✨ %d غنیمت به کوله‌پشتی اضافه شد" % picked_cnt)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("ui_click", -3.5)
	refresh_stats()
	_rebuild_loot_bag_ui()


# ==============================================================================
# VENDOR / MERCHANT SHOP INTERACTION MODAL (DOUBLE-TAP ON VENDOR NPC)
# ==============================================================================
func _build_vendor_shop_popup(hud_root: Control) -> void:
	_vendor_panel = PanelContainer.new()
	_vendor_panel.name = "VendorShopModal"
	_vendor_panel.visible = false
	_vendor_panel.anchor_left = 0.5
	_vendor_panel.anchor_right = 0.5
	_vendor_panel.anchor_top = 0.5
	_vendor_panel.anchor_bottom = 0.5
	_vendor_panel.offset_left = -280.0
	_vendor_panel.offset_right = 280.0
	_vendor_panel.offset_top = -195.0
	_vendor_panel.offset_bottom = 195.0
	_vendor_panel.add_theme_stylebox_override("panel", _make_iron_box(Color(0.052, 0.048, 0.062, 0.97), Color(0.88, 0.70, 0.28, 0.98), 2, 12))
	hud_root.add_child(_vendor_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_vendor_panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	_vendor_gold_lbl = Label.new()
	_vendor_gold_lbl.text = "💰 25 سیگلوس"
	_vendor_gold_lbl.add_theme_font_size_override("font_size", 14)
	_vendor_gold_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.32))
	hdr.add_child(_vendor_gold_lbl)

	_vendor_title_lbl = Label.new()
	_vendor_title_lbl.text = "🛒 فروشگاه"
	_vendor_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vendor_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_vendor_title_lbl.add_theme_font_size_override("font_size", 16)
	_vendor_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.54))
	hdr.add_child(_vendor_title_lbl)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(34, 30)
	_style_iron_btn(close_btn, Color(0.24, 0.08, 0.08, 0.95), Color(0.84, 0.34, 0.28, 0.95), 14, 6)
	close_btn.pressed.connect(close_vendor_shop)
	hdr.add_child(close_btn)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	vb.add_child(tabs)

	_vendor_tab_buy_btn = Button.new()
	_vendor_tab_buy_btn.text = "🛒 خرید از فروشنده"
	_vendor_tab_buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vendor_tab_buy_btn.custom_minimum_size = Vector2(0, 32)
	_vendor_tab_buy_btn.pressed.connect(func() -> void:
		_vendor_mode = "buy"
		_rebuild_vendor_grid()
	)
	tabs.add_child(_vendor_tab_buy_btn)

	_vendor_tab_sell_btn = Button.new()
	_vendor_tab_sell_btn.text = "💰 فروش از کوله‌پشتی"
	_vendor_tab_sell_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vendor_tab_sell_btn.custom_minimum_size = Vector2(0, 32)
	_vendor_tab_sell_btn.pressed.connect(func() -> void:
		_vendor_mode = "sell"
		_rebuild_vendor_grid()
	)
	tabs.add_child(_vendor_tab_sell_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	_vendor_grid = GridContainer.new()
	_vendor_grid.columns = 4
	_vendor_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vendor_grid.add_theme_constant_override("h_separation", 8)
	_vendor_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_vendor_grid)


func open_vendor_shop(vendor_name_fa: String, role_fa: String, shop_items: Array) -> void:
	if _loot_panel != null and _loot_panel.visible:
		close_loot_bag()
	_vendor_mode = "buy"
	_vendor_items_stock = shop_items.duplicate()
	if _vendor_items_stock.is_empty():
		_vendor_items_stock = ["food_sangak", "food_kebab", "potion_elixir", "bag_leather_pouch", "cloak_desert", "gloves_leather"]
	if _vendor_title_lbl != null:
		_vendor_title_lbl.text = "🛒 " + vendor_name_fa + ((" — " + role_fa) if not role_fa.is_empty() else "")
	_rebuild_vendor_grid()
	if _vendor_panel != null:
		_vendor_panel.visible = true


func close_vendor_shop() -> void:
	_cancel_long_press()
	if _vendor_panel != null:
		_vendor_panel.visible = false


func _get_item_price(item_id: String) -> int:
	var meta: Dictionary = SSNEItemCatalog.get_item(item_id)
	var rar: String = str(meta.get("rarity", "معمولی"))
	match rar:
		"نامعمول": return 22
		"نادر": return 48
		"حماسی": return 95
		"افسانه‌ای": return 180
		_: return 12


func _rebuild_vendor_grid() -> void:
	if _vendor_grid == null:
		return
	for ch in _vendor_grid.get_children():
		ch.queue_free()
	var gold: int = SSNEPlayerState.siglos if SSNEPlayerState != null else 0
	if _vendor_gold_lbl != null:
		_vendor_gold_lbl.text = "💰 %d سیگلوس" % gold

	if _vendor_tab_buy_btn != null:
		_style_iron_btn(_vendor_tab_buy_btn, Color(0.16, 0.24, 0.30, 0.96) if _vendor_mode == "buy" else Color(0.09, 0.09, 0.11, 0.90), Color(0.88, 0.72, 0.30, 0.96) if _vendor_mode == "buy" else Color(0.36, 0.34, 0.32, 0.8), 12, 7)
	if _vendor_tab_sell_btn != null:
		_style_iron_btn(_vendor_tab_sell_btn, Color(0.24, 0.20, 0.10, 0.96) if _vendor_mode == "sell" else Color(0.09, 0.09, 0.11, 0.90), Color(0.88, 0.72, 0.30, 0.96) if _vendor_mode == "sell" else Color(0.36, 0.34, 0.32, 0.8), 12, 7)

	if _vendor_mode == "buy":
		for iid_var in _vendor_items_stock:
			var iid: String = str(iid_var)
			var meta: Dictionary = SSNEItemCatalog.get_item(iid)
			if meta.is_empty():
				continue
			var price: int = _get_item_price(iid)
			_add_vendor_item_card(iid, str(meta.get("name_fa", iid)), "%d سکه" % price, str(meta.get("rarity", "معمولی")), func() -> void:
				_on_vendor_buy_item(iid, price)
			)
	else:
		if _player != null:
			for slot_var in _player.bag_items:
				var sd: Dictionary = slot_var as Dictionary
				var iid: String = str(sd.get("id", ""))
				var qty: int = int(sd.get("qty", 1))
				if iid.is_empty() or qty <= 0:
					continue
				var meta: Dictionary = SSNEItemCatalog.get_item(iid)
				var sell_p: int = maxi(3, int(round(float(_get_item_price(iid)) * 0.55)))
				var title_s: String = str(meta.get("name_fa", iid)) + ((" ×%d" % qty) if qty > 1 else "")
				_add_vendor_item_card(iid, title_s, "+%d سکه" % sell_p, str(meta.get("rarity", "معمولی")), func() -> void:
					_on_vendor_sell_item(iid, sell_p)
				)


func _add_vendor_item_card(iid: String, title_s: String, price_s: String, rar: String, on_click: Callable) -> void:
	var card := Button.new()
	card.custom_minimum_size = Vector2(122, 98)
	var bcol: Color = SSNEItemCatalog.RARITY_COLORS.get(rar, Color(0.74, 0.70, 0.62, 1.0)) as Color
	_style_iron_btn(card, Color(0.08, 0.075, 0.095, 0.96), bcol, 10, 8)
	var cvb := VBoxContainer.new()
	cvb.set_anchors_preset(Control.PRESET_FULL_RECT)
	cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cvb.alignment = BoxContainer.ALIGNMENT_CENTER
	cvb.add_theme_constant_override("separation", 3)
	card.add_child(cvb)

	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(44, 44)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tr.texture = _load_catalog_icon(iid)
	cvb.add_child(tr)

	var nl := Label.new()
	nl.text = title_s
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nl.add_theme_font_size_override("font_size", 10)
	nl.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
	cvb.add_child(nl)

	var pl := Label.new()
	pl.text = price_s
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pl.add_theme_font_size_override("font_size", 10)
	pl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
	cvb.add_child(pl)

	var cap_vid: String = iid
	var cap_price_s: String = price_s
	_attach_long_press(card, func() -> void:
		if _hud_tooltip != null and is_instance_valid(card):
			var vhint: String = ("قیمت خرید: " + cap_price_s + " • لمس کوتاه برای خرید") if _vendor_mode == "buy" else ("ارزش فروش: " + cap_price_s + " • لمس کوتاه برای فروش")
			_hud_tooltip.show_item_tooltip(cap_vid, card.get_global_rect(), 1, vhint)
	)
	card.pressed.connect(func() -> void:
		if _consume_long_press_flag(card):
			return
		on_click.call()
	)
	_vendor_grid.add_child(card)


func _on_vendor_buy_item(iid: String, price: int) -> void:
	if _player == null or SSNEPlayerState == null:
		return
	if SSNEPlayerState.siglos < price:
		show_feedback("سکه سیگلوس کافی نیست! (نیاز: %d)" % price)
		return
	if not _player.add_bag_item(iid, 1):
		show_feedback("کوله‌پشتی پر است!")
		return
	SSNEPlayerState.add_siglos(-price)
	var meta: Dictionary = SSNEItemCatalog.get_item(iid)
	show_feedback("خریداری شد: %s (-%d سکه)" % [str(meta.get("name_fa", iid)), price])
	if SSNEAudio != null:
		SSNEAudio.play_sfx("ui_click", -4.0)
	refresh_stats()
	_rebuild_vendor_grid()


func _on_vendor_sell_item(iid: String, sell_price: int) -> void:
	if _player == null or SSNEPlayerState == null:
		return
	for i in range(_player.bag_items.size()):
		var sd: Dictionary = _player.bag_items[i] as Dictionary
		if str(sd.get("id", "")) == iid:
			var q: int = int(sd.get("qty", 1))
			if q > 1:
				sd["qty"] = q - 1
			else:
				_player.bag_items.remove_at(i)
			_player.save_gear_and_bags()
			SSNEPlayerState.add_siglos(sell_price)
			var meta: Dictionary = SSNEItemCatalog.get_item(iid)
			show_feedback("فروخته شد: %s (+%d سکه)" % [str(meta.get("name_fa", iid)), sell_price])
			if SSNEAudio != null:
				SSNEAudio.play_sfx("ui_click", -4.0)
			refresh_stats()
			_rebuild_vendor_grid()
			return


# ==============================================================================
# UNIVERSAL LONG-PRESS TOOLTIP CONTROLLER (LOOT, SHOP, ABILITIES, HUD ICONS)
# ==============================================================================
func _attach_long_press(ctrl: Control, show_cb: Callable) -> void:
	if ctrl == null:
		return
	ctrl.gui_input.connect(func(ev: InputEvent) -> void:
		if _hud_edit_mode:
			return
		var is_down: bool = false
		var is_up: bool = false
		var pos: Vector2 = Vector2.ZERO
		if ev is InputEventScreenTouch:
			var st := ev as InputEventScreenTouch
			pos = st.position
			is_down = st.pressed
			is_up = not st.pressed
		elif ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			if DisplayServer.is_touchscreen_available() or (Time.get_ticks_msec() - _last_touch_event_msec) < 900:
				return
			var mb := ev as InputEventMouseButton
			pos = mb.global_position
			is_down = mb.pressed
			is_up = not mb.pressed
		else:
			return
		if is_down:
			_lp_ctrl = ctrl
			_lp_timer = 0.0
			_lp_start_pos = ctrl.get_global_mouse_position() if pos == Vector2.ZERO else ctrl.get_global_rect().position + pos
			_lp_triggered = false
			_lp_show_cb = show_cb
			ctrl.set_meta("_lp_consumed", false)
		elif is_up and _lp_ctrl == ctrl:
			if _lp_triggered:
				ctrl.accept_event()
			_cancel_long_press()
	)


func _consume_long_press_flag(ctrl: Control) -> bool:
	if ctrl != null and bool(ctrl.get_meta("_lp_consumed", false)):
		ctrl.set_meta("_lp_consumed", false)
		return true
	return false


func _cancel_long_press() -> void:
	_lp_ctrl = null
	_lp_timer = 0.0
	_lp_triggered = false
	_lp_show_cb = Callable()
	if _hud_tooltip != null:
		_hud_tooltip.hide_tooltip()


func _step_long_press_tooltip(delta: float) -> void:
	if _lp_ctrl == null:
		return
	if not is_instance_valid(_lp_ctrl) or not _lp_ctrl.is_visible_in_tree():
		_cancel_long_press()
		return
	if not _lp_triggered:
		_lp_timer += delta
		var cur_p: Vector2 = _lp_ctrl.get_global_mouse_position()
		if cur_p.distance_to(_lp_start_pos) > 26.0:
			_cancel_long_press()
			return
		if _lp_timer >= 0.30:
			_lp_triggered = true
			_lp_ctrl.set_meta("_lp_consumed", true)
			if _lp_show_cb.is_valid():
				_lp_show_cb.call()


func _bind_hud_button_tooltips() -> void:
	if _btn_attack != null:
		_attach_long_press(_btn_attack, func() -> void:
			if _hud_tooltip != null:
				_hud_tooltip.show_info_tooltip("ضربه پایه و حمله خودکار", "مهارت نبرد", ["⚔ حمله پیوسته با سلاح مجهز", "🔥 تولید خشم/انرژی با هر ضربه"], "روی دشمن لمس کنید تا قفل هدف و حمله خودکار در برد فعال شود.", _btn_attack.get_global_rect(), Color(0.92, 0.36, 0.24, 0.98))
		)
	if _avatar_vital_gauge != null:
		_attach_long_press(_avatar_vital_gauge, func() -> void:
			if _hud_tooltip != null:
				var cid: String = _player.player_class_id if _player != null else CLASS_CATALOG.DEFAULT_CLASS_ID
				var rid: String = _player.player_race_id if _player != null else CLASS_CATALOG.DEFAULT_RACE_ID
				var cdef: Dictionary = CLASS_CATALOG.get_class_def(cid)
				var rdef: Dictionary = CLASS_CATALOG.get_race(rid)
				var hp_c: int = int(SSNEPlayerState.hp) if SSNEPlayerState != null else 100
				var hp_m: int = int(SSNEPlayerState.max_hp) if SSNEPlayerState != null else 100
				var en_c: int = int(round(SSNEPlayerState.stamina)) if SSNEPlayerState != null else 100
				var en_m: int = int(round(SSNEPlayerState.max_stamina)) if SSNEPlayerState != null else 100
				_hud_tooltip.show_info_tooltip(
					"%s • نژاد %s" % [str(cdef.get("name_fa", "سلحشور")), str(rdef.get("name_fa", "پارسی"))],
					str(cdef.get("role_fa", "جنگجوی خط مقدم")),
					[
						"🔴 دایره اول (سلامتی): %d / %d" % [hp_c, hp_m],
						"💠 دایره دوم (%s): %d / %d" % [_vital_res_label_fa, en_c, en_m],
						"✨ ویژگی نژادی: %s" % str(rdef.get("trait_fa", "اراده پارس")),
					],
					"دایره قرمز داخلی میزان جان و دایره بیرونی میزان %s (انرژی لازم برای اجرای ابیلیتی‌های کلاس %s) را نشان می‌دهد." % [_vital_res_label_fa, str(cdef.get("name_fa", "سلحشور"))],
					_avatar_vital_gauge.get_global_rect(),
					_vital_res_color
				)
		)
	if _btn_ab1 != null:
		_attach_long_press(_btn_ab1, func() -> void:
			if _hud_tooltip != null:
				var cid: String = _player.player_class_id if (_player != null and "player_class_id" in _player) else "warrior"
				var cdef: Dictionary = CLASS_CATALOG.get_class_def(cid)
				var sp1: Dictionary = CLASS_CATALOG.get_ability_by_slot(cid, 1)
				_hud_tooltip.show_info_tooltip(str(sp1.get("name_fa", "یورش خشمگین")), "کلاس %s • مهارت ۱ از ۵" % str(cdef.get("name_fa", "سلحشور")), sp1.get("bullets_fa", []) as Array, str(sp1.get("desc_fa", "")), _btn_ab1.get_global_rect(), sp1.get("accent_color", Color(1.0, 0.36, 0.14, 0.98)) as Color)
		)
	if _btn_ab2 != null:
		_attach_long_press(_btn_ab2, func() -> void:
			if _hud_tooltip != null:
				var cid: String = _player.player_class_id if (_player != null and "player_class_id" in _player) else "warrior"
				var cdef: Dictionary = CLASS_CATALOG.get_class_def(cid)
				var sp2: Dictionary = CLASS_CATALOG.get_ability_by_slot(cid, 2)
				_hud_tooltip.show_info_tooltip(str(sp2.get("name_fa", "یورش رعدآسا")), "کلاس %s • مهارت ۲ از ۵" % str(cdef.get("name_fa", "سلحشور")), sp2.get("bullets_fa", []) as Array, str(sp2.get("desc_fa", "")), _btn_ab2.get_global_rect(), sp2.get("accent_color", Color(0.98, 0.78, 0.24, 0.98)) as Color)
		)
	if _btn_ab3 != null:
		_attach_long_press(_btn_ab3, func() -> void:
			if _hud_tooltip != null:
				var cid: String = _player.player_class_id if (_player != null and "player_class_id" in _player) else "warrior"
				var cdef: Dictionary = CLASS_CATALOG.get_class_def(cid)
				var sp3: Dictionary = CLASS_CATALOG.get_ability_by_slot(cid, 3)
				_hud_tooltip.show_info_tooltip(str(sp3.get("name_fa", "پیمان فروهر")), "کلاس %s • مهارت ۳ از ۵" % str(cdef.get("name_fa", "سلحشور")), sp3.get("bullets_fa", []) as Array, str(sp3.get("desc_fa", "")), _btn_ab3.get_global_rect(), sp3.get("accent_color", Color(1.0, 0.84, 0.34, 0.98)) as Color)
		)
	if _btn_ab4 != null:
		_attach_long_press(_btn_ab4, func() -> void:
			if _hud_tooltip != null:
				var cid: String = _player.player_class_id if (_player != null and "player_class_id" in _player) else "warrior"
				var cdef: Dictionary = CLASS_CATALOG.get_class_def(cid)
				var sp4: Dictionary = CLASS_CATALOG.get_ability_by_slot(cid, 4)
				_hud_tooltip.show_info_tooltip(str(sp4.get("name_fa", "هفت‌خط نام‌ها")), "کلاس %s • مهارت ۴ از ۵" % str(cdef.get("name_fa", "سلحشور")), sp4.get("bullets_fa", []) as Array, str(sp4.get("desc_fa", "")), _btn_ab4.get_global_rect(), sp4.get("accent_color", Color(1.0, 0.80, 0.30, 0.98)) as Color)
		)
	if _btn_ab5 != null:
		_attach_long_press(_btn_ab5, func() -> void:
			if _hud_tooltip != null:
				var cid: String = _player.player_class_id if (_player != null and "player_class_id" in _player) else "warrior"
				var cdef: Dictionary = CLASS_CATALOG.get_class_def(cid)
				var sp5: Dictionary = CLASS_CATALOG.get_ability_by_slot(cid, 5)
				_hud_tooltip.show_info_tooltip(str(sp5.get("name_fa", "ضربه نهایی")), "کلاس %s • مهارت ۵ از ۵" % str(cdef.get("name_fa", "سلحشور")), sp5.get("bullets_fa", []) as Array, str(sp5.get("desc_fa", "")), _btn_ab5.get_global_rect(), sp5.get("accent_color", Color(0.92, 0.24, 0.30, 0.98)) as Color)
		)
	if _btn_seal != null:
		_attach_long_press(_btn_seal, func() -> void:
			if _hud_tooltip != null:
				_hud_tooltip.show_info_tooltip("قهر آتش — موج مُهر کهن", "طلسم منطقه‌ای (AoE)", ["🔥 آسیب سنگین به همه دشمنان اطراف", "💫 پرتاب و عقب‌راندن دشمنان"], "انرژی مُهر باستانی را آزاد می‌کند و تمام راهزنان نزدیک را به عقب می‌راند.", _btn_seal.get_global_rect(), Color(1.0, 0.56, 0.16, 0.98))
		)
	if _btn_potion != null:
		_attach_long_press(_btn_potion, func() -> void:
			if _hud_tooltip != null:
				_hud_tooltip.show_info_tooltip("اکسیر سریع شفا", "بازیابی فوری", ["💚 بازیابی فوری بخشی از جان", "⏱ دارای زمان بازیابی کوتاه"], "در میانه نبرد بدون باز کردن کیف، جان قهرمان را بازیابی می‌کند.", _btn_potion.get_global_rect(), Color(0.32, 0.88, 0.46, 0.98))
		)
	if _btn_gear_icon != null:
		_attach_long_press(_btn_gear_icon, func() -> void:
			if _hud_tooltip != null:
				_hud_tooltip.show_info_tooltip("تجهیزات و کوله‌پشتی", "مدیریت کاراکتر", ["🛡 ۱۵ جایگاه تجهیزات + نمای سه‌بعدی چرخان", "🎒 ۳ جایگاه کیف اضافه برای افزایش اسلات"], "برای مشاهده، پوشیدن، مرتب‌سازی و مدیریت آیتم‌ها لمس کنید.", _btn_gear_icon.get_global_rect(), Color(0.86, 0.68, 0.28, 0.98))
		)
	if _btn_map_open != null:
		_attach_long_press(_btn_map_open, func() -> void:
			if _hud_tooltip != null:
				_hud_tooltip.show_info_tooltip("نقشه جهان و مأموریت‌ها", "مسیریابی و کوئست", ["🗺 نمایش روستا، اردوگاه راهزنان و نشانه‌ها", "❗ فهرست مأموریت‌ها + راهنمای GPS سه‌بعدی"], "نقشه تعاملی روستای چنار و کشوی مأموریت‌ها را باز می‌کند.", _btn_map_open.get_global_rect(), Color(0.32, 0.82, 0.94, 0.98))
		)
	if _btn_camera_zoom != null:
		_attach_long_press(_btn_camera_zoom, func() -> void:
			if _hud_tooltip != null:
				_hud_tooltip.show_info_tooltip("تنظیم زاویه و زوم دوربین", "۴ حالت دید پشت سر", ["📷 ۱× نزدیک • ۲× متوسط • ۳× دور • دید پرنده"], "با هر بار لمس، فاصله دوربین به‌ترتیب تغییر می‌کند و دوباره به پشت سر برمی‌گردد.", _btn_camera_zoom.get_global_rect(), Color(0.76, 0.72, 0.94, 0.98))
		)



func _get_hud_group_label_fa(group_key: String) -> String:
	match group_key:
		"left": return "دکمه‌های چپ"
		"right": return "ابیلیتی و ضربه"
		"center": return "مدالیون آواتار"
		"target": return "کادر هدف"
		"cam": return "دوربین"
		"map": return "نقشه"
	return "عنصر صفحه"


func _select_hud_edit_group(group_key: String) -> void:
	_hud_edit_selected_key = group_key
	for k in _hud_edit_overlays.keys():
		var ov: PanelContainer = _hud_edit_overlays[k] as PanelContainer
		if ov == null or not is_instance_valid(ov):
			continue
		if str(k) == group_key:
			ov.add_theme_stylebox_override("panel", _make_iron_box(Color(0.24, 0.84, 0.96, 0.28), Color(0.38, 0.96, 1.0, 1.0), 3, 10))
		else:
			ov.add_theme_stylebox_override("panel", _make_iron_box(Color(0.96, 0.76, 0.24, 0.18), Color(1.0, 0.86, 0.30, 0.85), 2, 10))
	_sync_hud_edit_size_controls()


func _sync_hud_edit_size_controls() -> void:
	var skey: String = _hud_edit_selected_key + "_scale"
	var cur_s: float = clampf(float(_hud_layout_cfg.get(skey, 1.0)), 0.65, 1.45)
	if _hud_edit_scale_slider != null:
		_hud_edit_syncing_slider = true
		_hud_edit_scale_slider.value = cur_s
		_hud_edit_syncing_slider = false
	if _hud_edit_sel_lbl != null:
		_hud_edit_sel_lbl.text = "%s: %d%%" % [_get_hud_group_label_fa(_hud_edit_selected_key), int(round(cur_s * 100.0))]


func _set_selected_hud_scale(val: float) -> void:
	var clamped: float = clampf(val, 0.65, 1.45)
	_hud_layout_cfg[_hud_edit_selected_key + "_scale"] = clamped
	_apply_hud_layout()
	_sync_hud_edit_size_controls()


func _nudge_selected_hud_scale(delta_s: float) -> void:
	var skey: String = _hud_edit_selected_key + "_scale"
	var cur_s: float = float(_hud_layout_cfg.get(skey, 1.0))
	_set_selected_hud_scale(cur_s + delta_s)


class _AvatarDualVitalGauge extends Control:
	var _avatar_rect: TextureRect = null
	var _pending_avatar_tex: Texture2D = null
	var _hp_cur: float = 100.0
	var _hp_max: float = 100.0
	var _en_cur: float = 100.0
	var _en_max: float = 100.0
	var _disp_hp_pct: float = 1.0
	var _disp_en_pct: float = 1.0
	var _en_color: Color = Color(0.20, 0.84, 0.92, 1.0)
	var _en_label: String = "نفس"
	var _pulse_t: float = 0.0

	func _ready() -> void:
		_avatar_rect = TextureRect.new()
		_avatar_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_avatar_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_avatar_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if _pending_avatar_tex != null:
			_avatar_rect.texture = _pending_avatar_tex
		add_child(_avatar_rect)
		_layout_avatar()
		resized.connect(_layout_avatar)

	func _layout_avatar() -> void:
		if _avatar_rect == null:
			return
		var side: float = minf(size.x, size.y)
		if side <= 1.0:
			side = minf(custom_minimum_size.x, custom_minimum_size.y)
		var av_d: float = side * 0.54
		var off: Vector2 = (Vector2(side, side) - Vector2(av_d, av_d)) * 0.5
		_avatar_rect.position = off
		_avatar_rect.size = Vector2(av_d, av_d)

	func set_avatar_texture(tex: Texture2D) -> void:
		if tex == null:
			return
		_pending_avatar_tex = tex
		if _avatar_rect != null:
			_avatar_rect.texture = tex

	func set_energy_style(col: Color, lbl_fa: String) -> void:
		if _en_color != col or _en_label != lbl_fa:
			_en_color = col
			_en_label = lbl_fa
			queue_redraw()

	func set_vitals(hp_c: float, hp_m: float, en_c: float, en_m: float) -> void:
		_hp_cur = maxf(0.0, hp_c)
		_hp_max = maxf(1.0, hp_m)
		_en_cur = maxf(0.0, en_c)
		_en_max = maxf(1.0, en_m)

	func step_anim(delta: float) -> void:
		var tgt_hp: float = clampf(_hp_cur / _hp_max, 0.0, 1.0)
		var tgt_en: float = clampf(_en_cur / _en_max, 0.0, 1.0)
		var prev_hp: float = _disp_hp_pct
		var prev_en: float = _disp_en_pct
		_disp_hp_pct = lerpf(_disp_hp_pct, tgt_hp, clampf(delta * 10.0, 0.0, 1.0))
		_disp_en_pct = lerpf(_disp_en_pct, tgt_en, clampf(delta * 10.0, 0.0, 1.0))
		var low_hp: bool = tgt_hp <= 0.28
		if low_hp:
			_pulse_t += delta * 5.2
		else:
			_pulse_t = 0.0
		if absf(_disp_hp_pct - prev_hp) > 0.001 or absf(_disp_en_pct - prev_en) > 0.001 or low_hp:
			queue_redraw()

	func _draw() -> void:
		var side: float = minf(size.x, size.y)
		if side <= 4.0:
			return
		var c: Vector2 = size * 0.5
		var half: float = side * 0.5
		var start_ang: float = -PI * 0.5
		var segs: int = 72

		# 1. Dark circular medallion backing + subtle drop shadow
		draw_circle(c + Vector2(0, 2), half - 0.5, Color(0.0, 0.0, 0.0, 0.55))
		draw_circle(c, half - 1.0, Color(0.05, 0.04, 0.06, 0.94))

		# Radii layout (concentric):
		# Avatar radius ~ 0.27 * side
		# Ring 1 (Inner — Health / Red): radius 0.345 * side, width 0.082 * side
		# Ring 2 (Outer — Energy / نفس): radius 0.445 * side, width 0.066 * side
		var r_av: float = side * 0.275
		var r_hp: float = side * 0.345
		var w_hp: float = side * 0.082
		var r_mid: float = side * 0.398
		var r_en: float = side * 0.446
		var w_en: float = side * 0.064
		var r_out: float = half - 1.5

		# 2. Outer Ring Track (Class Energy / نفس)
		draw_arc(c, r_en, 0.0, TAU, segs, Color(0.05, 0.09, 0.12, 0.92), w_en, true)
		if _disp_en_pct > 0.005:
			var en_end: float = start_ang + TAU * _disp_en_pct
			var en_segs: int = maxi(8, int(round(float(segs) * _disp_en_pct)))
			draw_arc(c, r_en, start_ang, en_end, en_segs, _en_color, w_en, true)
			draw_arc(c, r_en - w_en * 0.24, start_ang, en_end, en_segs, _en_color.lightened(0.45) * Color(1, 1, 1, 0.55), w_en * 0.28, true)

		# 3. Inner Ring Track (Health / سلامتی — Crimson Red)
		draw_arc(c, r_hp, 0.0, TAU, segs, Color(0.14, 0.03, 0.04, 0.92), w_hp, true)
		if _disp_hp_pct > 0.005:
			var hp_end: float = start_ang + TAU * _disp_hp_pct
			var hp_segs: int = maxi(8, int(round(float(segs) * _disp_hp_pct)))
			var pulse_boost: float = (0.5 + 0.5 * sin(_pulse_t)) * 0.24 if _disp_hp_pct <= 0.28 else 0.0
			var hp_col := Color(clampf(0.90 + pulse_boost, 0.0, 1.0), 0.13 + pulse_boost * 0.3, 0.16, 1.0)
			draw_arc(c, r_hp, start_ang, hp_end, hp_segs, hp_col, w_hp, true)
			draw_arc(c, r_hp - w_hp * 0.24, start_ang, hp_end, hp_segs, Color(1.0, 0.46, 0.38, 0.55), w_hp * 0.26, true)

		# 4. Hammered Bronze-Gold Concentric Bezels & 4 Cardinal Studs
		draw_arc(c, r_av, 0.0, TAU, segs, Color(0.80, 0.62, 0.30, 0.98), 2.4, true)
		draw_arc(c, r_mid, 0.0, TAU, segs, Color(0.66, 0.50, 0.24, 0.95), 2.0, true)
		draw_arc(c, r_out, 0.0, TAU, segs, Color(0.86, 0.68, 0.34, 0.98), 2.4, true)
		for k in range(4):
			var ang: float = float(k) * (PI * 0.5)
			var p: Vector2 = c + Vector2(cos(ang), sin(ang)) * r_out
			draw_circle(p, 2.5, Color(0.98, 0.82, 0.44, 1.0))
