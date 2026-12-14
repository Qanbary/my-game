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

const JOYSTICK_SCENE: PackedScene = preload("res://ui/controls/virtual_joystick.tscn")
const POTION_COOLDOWN_SEC: float = 8.0

var region_title_fa: String = "آبادی پارس — ۵۰۰ پ.م"
var chapter_lore_fa: String = "فصل ۱: سنگ بی‌نام — هفت خط کهن در دل سنگ سیاه میدان پارس بیدار شده است."

var _player: SSNE3DPlayer = null
var _joystick: SSNEVirtualJoystick = null
var _hp_orb: SSNEDiabloOrb = null
var _stam_orb: SSNEDiabloOrb = null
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

var _dlg_panel: PanelContainer = null
var _dlg_speaker: Label = null
var _dlg_body: Label = null
var _dlg_reward: Label = null

var _drawer_backdrop: ColorRect = null
var _drawer_panel: PanelContainer = null
var _drawer_content: VBoxContainer = null
var _drawer_tab_btns: Array = []
var _active_tab: int = 0

var _wardrobe_panel: PanelContainer = null
var _wardrobe_list: VBoxContainer = null
var _wardrobe_stats_lbl: Label = null


func setup(target_player: SSNE3DPlayer, region_title: String, chapter_lore: String = "") -> void:
	_player = target_player
	region_title_fa = region_title
	if not chapter_lore.is_empty():
		chapter_lore_fa = chapter_lore
	layer = 30
	_build_ui()
	_connect_signals()
	refresh_stats()
	refresh_quest()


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
		if _joystick != null and not _joystick.direction_changed.is_connected(_player.set_joystick_input):
			_joystick.direction_changed.connect(_player.set_joystick_input)


func _on_quest_updated(_q: String, _s: String) -> void:
	refresh_quest()
	if _drawer_panel != null and _drawer_panel.visible and _active_tab == 0:
		_render_drawer_tab(0)


func _process(delta: float) -> void:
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

	# Keep orbs smoothly synced with live stamina regen
	if SSNEPlayerState != null and _hp_orb != null and _stam_orb != null:
		_hp_orb.set_values(float(SSNEPlayerState.hp), float(SSNEPlayerState.max_hp))
		_stam_orb.set_values(SSNEPlayerState.stamina, SSNEPlayerState.max_stamina)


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
	# 1. ULTRA-SLIM TOP DIABLO DARK-IRON HEADER (MAXIMUM 3D VIEWPORT)
	# ------------------------------------------------------------------
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 10
	top_bar.offset_top = 8
	top_bar.offset_right = -10
	top_bar.offset_bottom = 86
	top_bar.add_theme_stylebox_override("panel", _make_iron_box(Color(0.05, 0.045, 0.065, 0.90), Color(0.62, 0.45, 0.22, 0.92), 2, 10))
	hud_root.add_child(top_bar)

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

	var btn_gear := Button.new()
	btn_gear.text = "🛡 تجهیزات"
	btn_gear.custom_minimum_size = Vector2(92, 32)
	_style_iron_btn(btn_gear, Color(0.24, 0.15, 0.07, 0.96), Color(0.94, 0.72, 0.28, 0.96), 13, 8)
	btn_gear.pressed.connect(_toggle_wardrobe_panel)
	row1.add_child(btn_gear)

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
	_quest_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quest_lbl.add_theme_font_size_override("font_size", 11)
	_quest_lbl.add_theme_color_override("font_color", Color(0.96, 0.82, 0.50, 0.98))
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
	# 2. BOTTOM-LEFT: VIRTUAL JOYSTICK (LOCKED LTR)
	# ------------------------------------------------------------------
	_joystick = JOYSTICK_SCENE.instantiate() as SSNEVirtualJoystick
	_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick.offset_left = 18
	_joystick.offset_top = -194
	_joystick.offset_right = 190
	_joystick.offset_bottom = -22
	hud_root.add_child(_joystick)

	# ------------------------------------------------------------------
	# 3. BOTTOM-CENTER: DIABLO IV TWIN-ORB MEDALLION (HP + POTION + SP)
	# ------------------------------------------------------------------
	var orb_tray := PanelContainer.new()
	orb_tray.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	orb_tray.offset_left = 204
	orb_tray.offset_top = -104
	orb_tray.offset_right = -230
	orb_tray.offset_bottom = -16
	orb_tray.add_theme_stylebox_override("panel", _make_iron_box(Color(0.05, 0.04, 0.06, 0.88), Color(0.56, 0.40, 0.20, 0.92), 2, 22))
	hud_root.add_child(orb_tray)

	var orb_hb := HBoxContainer.new()
	orb_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	orb_hb.add_theme_constant_override("separation", 8)
	orb_tray.add_child(orb_hb)

	_hp_orb = SSNEDiabloOrb.new()
	_hp_orb.custom_minimum_size = Vector2(70, 70)
	_hp_orb.fill_color = Color(0.70, 0.07, 0.09, 1.0)
	_hp_orb.fill_glow_color = Color(0.98, 0.28, 0.20, 1.0)
	_hp_orb.title_text = "جان"
	orb_hb.add_child(_hp_orb)

	_btn_potion = Button.new()
	_btn_potion.text = "🧪\nشفا"
	_btn_potion.custom_minimum_size = Vector2(52, 58)
	_style_iron_btn(_btn_potion, Color(0.10, 0.24, 0.14, 0.95), Color(0.46, 0.82, 0.46, 0.92), 12, 12)
	_btn_potion.pressed.connect(_on_quick_potion_pressed)
	orb_hb.add_child(_btn_potion)

	_stam_orb = SSNEDiabloOrb.new()
	_stam_orb.custom_minimum_size = Vector2(70, 70)
	_stam_orb.fill_color = Color(0.76, 0.48, 0.10, 1.0)
	_stam_orb.fill_glow_color = Color(1.0, 0.78, 0.28, 1.0)
	_stam_orb.title_text = "انرژی"
	orb_hb.add_child(_stam_orb)

	# ------------------------------------------------------------------
	# 4. BOTTOM-RIGHT: SYMMETRIC 2x2 DIABLO COMBAT & SEAL CLUSTER
	# ------------------------------------------------------------------
	var act_grid := GridContainer.new()
	act_grid.columns = 2
	act_grid.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	act_grid.offset_left = -218
	act_grid.offset_top = -158
	act_grid.offset_right = -14
	act_grid.offset_bottom = -18
	act_grid.add_theme_constant_override("h_separation", 8)
	act_grid.add_theme_constant_override("v_separation", 8)
	hud_root.add_child(act_grid)

	var btn_atk := Button.new()
	btn_atk.text = "⚔ ضربه"
	btn_atk.custom_minimum_size = Vector2(96, 62)
	_style_iron_btn(btn_atk, Color(0.36, 0.08, 0.09, 0.95), Color(0.88, 0.36, 0.22, 0.96), 15, 10)
	btn_atk.pressed.connect(func() -> void:
		if _player != null:
			_player.trigger_attack()
	)
	act_grid.add_child(btn_atk)

	var btn_dodge := Button.new()
	btn_dodge.text = "⚡ جاخالی"
	btn_dodge.custom_minimum_size = Vector2(96, 62)
	_style_iron_btn(btn_dodge, Color(0.13, 0.12, 0.17, 0.95), Color(0.58, 0.48, 0.28, 0.95), 14, 10)
	btn_dodge.pressed.connect(func() -> void:
		if _player != null:
			_player.trigger_dodge()
	)
	act_grid.add_child(btn_dodge)

	_btn_seal = Button.new()
	_btn_seal.text = "✦ مُهر آتش"
	_btn_seal.custom_minimum_size = Vector2(96, 62)
	_style_iron_btn(_btn_seal, Color(0.09, 0.17, 0.34, 0.95), Color(0.92, 0.72, 0.28, 0.96), 13, 10)
	_btn_seal.pressed.connect(func() -> void:
		if _player != null:
			_player.trigger_seal_burst()
	)
	act_grid.add_child(_btn_seal)

	_btn_interact = Button.new()
	_btn_interact.text = "تعامل"
	_btn_interact.custom_minimum_size = Vector2(96, 62)
	_btn_interact.disabled = true
	_style_iron_btn(_btn_interact, Color(0.28, 0.19, 0.07, 0.95), Color(0.94, 0.74, 0.32, 0.96), 14, 10)
	_btn_interact.pressed.connect(func() -> void: interact_requested.emit())
	act_grid.add_child(_btn_interact)

	# ------------------------------------------------------------------
	# 5. SCULPTED DIALOGUE CARD
	# ------------------------------------------------------------------
	_dlg_panel = PanelContainer.new()
	_dlg_panel.visible = false
	_dlg_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_dlg_panel.offset_left = 18
	_dlg_panel.offset_top = -365
	_dlg_panel.offset_right = -18
	_dlg_panel.offset_bottom = -204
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
	btn_close.pressed.connect(func() -> void: _dlg_panel.visible = false)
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
	var tab_titles: Array = ["مأموریت", "شخصیت", "کوله و مُهر", "سیستم"]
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
	if _quest_lbl == null:
		return
	var q_txt: String = SSNEQuestSystem.get_active_objective_text_fa() if (SSNEQuestSystem != null and SSNEQuestSystem.has_method("get_active_objective_text_fa")) else "سنگ سیاه شمال میدان پارس را بررسی کنید."
	_quest_lbl.text = "مأموریت: " + q_txt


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


# ==============================================================================
# LIVE 3D PAPER-DOLL VISUAL EQUIPMENT WARDROBE (HERO STAYS VISIBLE ABOVE!)
# ==============================================================================

func _build_wardrobe_panel(hud_root: Control) -> void:
	_wardrobe_panel = PanelContainer.new()
	_wardrobe_panel.name = "LiveWardrobePanel"
	_wardrobe_panel.anchor_left = 0.02
	_wardrobe_panel.anchor_right = 0.98
	_wardrobe_panel.anchor_top = 0.50
	_wardrobe_panel.anchor_bottom = 0.985
	_wardrobe_panel.add_theme_stylebox_override("panel", _make_iron_box(Color(0.05, 0.045, 0.07, 0.94), Color(0.84, 0.62, 0.24, 0.98), 2, 14))
	_wardrobe_panel.visible = false
	hud_root.add_child(_wardrobe_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_wardrobe_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	vb.add_child(hdr)

	var btn_close := Button.new()
	btn_close.text = "✕"
	btn_close.custom_minimum_size = Vector2(36, 32)
	_style_iron_btn(btn_close, Color(0.32, 0.09, 0.09, 0.96), Color(0.86, 0.38, 0.26, 0.95), 14, 8)
	btn_close.pressed.connect(func() -> void: _wardrobe_panel.visible = false)
	hdr.add_child(btn_close)

	var btn_spin := Button.new()
	btn_spin.text = "🔄 چرخش نما"
	btn_spin.custom_minimum_size = Vector2(96, 32)
	_style_iron_btn(btn_spin, Color(0.12, 0.16, 0.28, 0.96), Color(0.54, 0.76, 0.98, 0.95), 12, 8)
	btn_spin.pressed.connect(func() -> void:
		if _player != null:
			_player.facing_back = not _player.facing_back
			_player._sync_sprite_facing()
	)
	hdr.add_child(btn_spin)

	var btn_strip := Button.new()
	btn_strip.text = "برداشتن همه"
	btn_strip.custom_minimum_size = Vector2(90, 32)
	_style_iron_btn(btn_strip, Color(0.24, 0.11, 0.11, 0.96), Color(0.82, 0.42, 0.32, 0.92), 12, 8)
	btn_strip.pressed.connect(func() -> void:
		if _player != null:
			_player.strip_all_gear()
			_rebuild_wardrobe_rows()
	)
	hdr.add_child(btn_strip)

	var btn_full := Button.new()
	btn_full.text = "ست کامل"
	btn_full.custom_minimum_size = Vector2(78, 32)
	_style_iron_btn(btn_full, Color(0.14, 0.24, 0.14, 0.96), Color(0.56, 0.86, 0.48, 0.95), 12, 8)
	btn_full.pressed.connect(func() -> void:
		if _player != null:
			_player.equip_full_kit()
			_rebuild_wardrobe_rows()
	)
	hdr.add_child(btn_full)

	_wardrobe_stats_lbl = Label.new()
	_wardrobe_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wardrobe_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wardrobe_stats_lbl.add_theme_font_size_override("font_size", 12)
	_wardrobe_stats_lbl.add_theme_color_override("font_color", Color(0.98, 0.82, 0.42, 1.0))
	hdr.add_child(_wardrobe_stats_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	_wardrobe_list = VBoxContainer.new()
	_wardrobe_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wardrobe_list.add_theme_constant_override("separation", 7)
	scroll.add_child(_wardrobe_list)


func _toggle_wardrobe_panel() -> void:
	if _wardrobe_panel == null:
		return
	if _drawer_panel != null and _drawer_panel.visible:
		_close_systems_drawer()
	_wardrobe_panel.visible = not _wardrobe_panel.visible
	if _wardrobe_panel.visible:
		_rebuild_wardrobe_rows()


func _rebuild_wardrobe_rows() -> void:
	if _wardrobe_list == null or _player == null:
		return
	for ch in _wardrobe_list.get_children():
		ch.queue_free()

	var bonuses: Dictionary = _player.get_visual_gear_bonuses()
	if _wardrobe_stats_lbl != null:
		_wardrobe_stats_lbl.text = "آسیب +%d | دفاع +%d" % [int(bonuses["dmg"]), int(bonuses["def"])]

	var slot_meta: Array = [
		["weapon", "⚔️ سلاح"],
		["armor", "🛡️ زره و شانه"],
		["shield", "🔰 سپر"],
		["head", "👑 سرپوش"],
		["accessory", "🧣 شنل"],
	]
	for pair in slot_meta:
		var slot: String = str(pair[0])
		var title: String = str(pair[1])
		var active_vid: String = str(_player.visual_gear.get(slot, ""))
		var cat: Dictionary = SSNE3DPlayer.VISUAL_GEAR_CATALOG.get(slot, {}) as Dictionary

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_iron_box(Color(0.08, 0.075, 0.11, 0.94), Color(0.46, 0.36, 0.22, 0.82), 1, 8))
		_wardrobe_list.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)

		var lbl := Label.new()
		lbl.text = title
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color(0.96, 0.80, 0.42, 1.0))
		cvb.add_child(lbl)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 5)
		cvb.add_child(hbox)

		for vid in cat.keys():
			var info: Dictionary = cat[vid] as Dictionary
			var b := Button.new()
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size = Vector2(0, 32)
			var is_sel: bool = (str(vid) == active_vid)
			var short_lbl: String = "✕ برداشتن" if str(vid).is_empty() else str(info.get("name_fa", vid))
			b.text = short_lbl
			b.clip_text = true
			if is_sel:
				_style_iron_btn(b, Color(0.36, 0.23, 0.08, 0.98), Color(1.0, 0.80, 0.34, 1.0), 11, 6)
			elif str(vid).is_empty():
				_style_iron_btn(b, Color(0.22, 0.09, 0.09, 0.92), Color(0.66, 0.32, 0.26, 0.85), 11, 6)
			else:
				_style_iron_btn(b, Color(0.11, 0.10, 0.15, 0.94), Color(0.42, 0.35, 0.26, 0.82), 11, 6)
			var s_cap: String = slot
			var v_cap: String = str(vid)
			b.pressed.connect(func() -> void:
				if _player != null:
					_player.set_visual_gear(s_cap, v_cap)
					_rebuild_wardrobe_rows()
			)
			hbox.add_child(b)
