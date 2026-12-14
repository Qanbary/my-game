extends Node3D
## Seven Seals — Phase 02: Temporary Isolated Android Preview Scene
## - Fully reversible & isolated: zero changes to production scenes, player controller, or save data.
## - Instantiates the REAL Phase 01 SSNEModularBaseBody + Phase 02 SSNEModularEquipmentComposer
##   and renders the actual 22 base + 36 pilot equipment PNG sheets in real time.
## - Safe removal: delete scenes/dev/phase02_modular_equipment_preview.tscn and
##   scripts/dev/phase02_modular_equipment_preview.gd.

const MODULAR_BASE_BODY = preload("res://scripts/character/ssne_modular_base_body.gd")
const MODULAR_EQUIP_COMPOSER = preload("res://scripts/character/ssne_modular_equipment_composer.gd")
const DIR_RESOLVER = preload("res://scripts/character/ssne_direction_resolver.gd")

const PILOT_TOGGLES: Array = [
	{"id": "pilot_tunic_achaemenid", "slot": "torso_tunic", "label": "پیراهن"},
	{"id": "pilot_trousers_persian", "slot": "legs_trousers", "label": "شلوار"},
	{"id": "pilot_helmet_bronze", "slot": "head_helmet", "label": "کلاه‌خود"},
	{"id": "pilot_gloves_leather", "slot": "arms_gloves", "label": "دستکش"},
	{"id": "pilot_boots_leather", "slot": "feet_boots", "label": "چکمه"},
	{"id": "pilot_belt_bronze", "slot": "waist_belt", "label": "کمربند"},
	{"id": "pilot_pouch_belt", "slot": "waist_pouch", "label": "کیسه کمری"},
	{"id": "pilot_backpack_traveler", "slot": "back_backpack", "label": "کوله‌پشتی"},
	{"id": "pilot_cloak_lapis", "slot": "torso_cloak", "label": "شنل"},
	{"id": "pilot_sword_akinakes", "slot": "hand_main_weapon", "label": "شمشیر"},
	{"id": "pilot_sheath_akinakes", "slot": "waist_sheath", "label": "غلاف"},
	{"id": "pilot_shield_spara", "slot": "hand_shield", "label": "سپر"},
]

var _base_body: Node3D = null
var _composer: Node3D = null
var _cam: Camera3D = null

var _dir_idx: int = 0
var _anim_name: String = "idle"
var _frame_idx: int = 0
var _anim_timer: float = 0.0
var _auto_turn: bool = false
var _auto_turn_timer: float = 0.0
var _close_up: bool = true

var _sword_held: bool = true
var _shield_held: bool = true
var _helmet_hidden: bool = false
var _item_enabled: Dictionary = {}

# UI references
var _dir_label: Label = null
var _status_label: Label = null
var _btn_anim: Button = null
var _btn_auto: Button = null
var _btn_zoom: Button = null
var _btn_sword_state: Button = null
var _btn_shield_state: Button = null
var _btn_helm_vis: Button = null
var _item_buttons: Dictionary = {}


func _ready() -> void:
	_build_environment_and_stage()
	_build_modular_preview_character()
	_build_touch_ui()
	_equip_all_pilot_items()
	_refresh_character_pose()
	_refresh_ui_labels()


func _build_environment_and_stage() -> void:
	# Warm Persis sandstone lighting & real directional shadow (matching Art Bible)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.14, 0.12, 1.0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.86, 0.78, 0.66, 1.0)
	e.ambient_light_energy = 0.72
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.name = "PersisPreviewSun"
	sun.rotation_degrees = Vector3(-48.0, 35.0, 0.0)
	sun.light_color = Color(1.0, 0.92, 0.78, 1.0)
	sun.light_energy = 1.28
	sun.shadow_enabled = true
	sun.shadow_bias = 0.06
	add_child(sun)

	# Sandstone courtyard plinth so real directional shadow & foot contact are clearly visible
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "SandstonePlinth"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 2.6
	cyl.bottom_radius = 2.8
	cyl.height = 0.18
	floor_mesh.mesh = cyl
	floor_mesh.position = Vector3(0.0, -0.09, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.68, 0.58, 0.44, 1.0)
	mat.roughness = 0.92
	floor_mesh.material_override = mat
	add_child(floor_mesh)

	# Orthographic 3/4 isometric camera matching Persis camera angles (-45 pitch, 35.264 yaw)
	var pivot := Node3D.new()
	pivot.name = "OrthoCameraPivot"
	pivot.position = Vector3(0.0, 1.15, 0.0)
	pivot.rotation_degrees = Vector3(-45.0, 35.264, 0.0)
	add_child(pivot)

	_cam = Camera3D.new()
	_cam.name = "PreviewOrthoCamera"
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 4.6
	_cam.near = 0.5
	_cam.far = 120.0
	_cam.position = Vector3(0.0, 0.0, 24.0)
	_cam.current = true
	pivot.add_child(_cam)


func _build_modular_preview_character() -> void:
	# Uses the REAL Phase 01 base body + Phase 02 equipment composer (no screenshots, no mockups)
	_base_body = MODULAR_BASE_BODY.new()
	_base_body.name = "PreviewModularBaseBody"
	_base_body.position = Vector3.ZERO
	add_child(_base_body)

	_composer = MODULAR_EQUIP_COMPOSER.new()
	_composer.name = "PreviewModularEquipmentComposer"
	_composer.bind_base_body(_base_body)
	_base_body.add_child(_composer)


func _equip_all_pilot_items() -> void:
	_sword_held = true
	_shield_held = true
	_helmet_hidden = false
	for item in PILOT_TOGGLES:
		_item_enabled[str(item["id"])] = true
	if _composer != null:
		_composer.set_hide_helmet(false)
		_composer.equip_pilot_showcase_set(true)
	_refresh_character_pose()
	_refresh_ui_labels()


func _strip_all_pilot_items() -> void:
	for item in PILOT_TOGGLES:
		_item_enabled[str(item["id"])] = false
	if _composer != null:
		_composer.clear_all_equipment()
	_refresh_character_pose()
	_refresh_ui_labels()


func _toggle_single_item(item_id: String, slot_id: String) -> void:
	if _composer == null:
		return
	var currently_on: bool = bool(_item_enabled.get(item_id, false))
	if currently_on:
		_item_enabled[item_id] = false
		_composer.unequip_slot(slot_id)
	else:
		_item_enabled[item_id] = true
		var state_str: String = "EQUIPPED"
		if item_id == "pilot_sword_akinakes":
			state_str = "HELD" if _sword_held else "CARRIED"
		elif item_id == "pilot_shield_spara":
			state_str = "HELD" if _shield_held else "CARRIED"
		elif item_id == "pilot_helmet_bronze":
			state_str = "HIDDEN" if _helmet_hidden else "EQUIPPED"
		elif item_id in ["pilot_backpack_traveler", "pilot_sheath_akinakes"]:
			state_str = "CARRIED"
		_composer.equip_item(item_id, state_str)
	_refresh_character_pose()
	_refresh_ui_labels()


func _step_direction(delta_dir: int) -> void:
	_dir_idx = posmod(_dir_idx + delta_dir, 16)
	_refresh_character_pose()
	_refresh_ui_labels()


func _refresh_character_pose() -> void:
	if _composer != null:
		_composer.apply_unified_pose(_dir_idx, _anim_name, _frame_idx)


func _process(delta: float) -> void:
	var frame_dur: float = 0.16 if _anim_name == "walk" else 0.24
	_anim_timer += delta
	if _anim_timer >= frame_dur:
		_anim_timer -= frame_dur
		_frame_idx = (_frame_idx + 1) % 4
		_refresh_character_pose()

	if _auto_turn:
		_auto_turn_timer += delta
		if _auto_turn_timer >= 0.45:
			_auto_turn_timer -= 0.45
			_step_direction(1)


func _build_touch_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "PreviewTouchHUD"
	add_child(canvas)

	# Top bar: Title + Live Direction & Diagnostics
	var top_panel := PanelContainer.new()
	top_panel.anchor_left = 0.0
	top_panel.anchor_right = 1.0
	top_panel.offset_left = 10.0
	top_panel.offset_top = 10.0
	top_panel.offset_right = -10.0
	top_panel.offset_bottom = 112.0
	canvas.add_child(top_panel)

	var top_vb := VBoxContainer.new()
	top_panel.add_child(top_vb)

	var title := Label.new()
	title.text = "پیش‌نمایش موقت فاز ۰۲ — رندرر واقعی تجهیزات ماژولار (۱۶ جهت)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_vb.add_child(title)

	_dir_label = Label.new()
	_dir_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_vb.add_child(_dir_label)

	_status_label = Label.new()
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top_vb.add_child(_status_label)

	# Bottom panel: Scrollable touch-friendly controls for Galaxy S20 FE
	var bot_panel := PanelContainer.new()
	bot_panel.anchor_left = 0.0
	bot_panel.anchor_right = 1.0
	bot_panel.anchor_top = 0.56
	bot_panel.anchor_bottom = 1.0
	bot_panel.offset_left = 10.0
	bot_panel.offset_right = -10.0
	bot_panel.offset_bottom = -10.0
	canvas.add_child(bot_panel)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_panel.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(vb)

	# Row 1: Direction & Animation Controls
	var row_dir := HBoxContainer.new()
	vb.add_child(row_dir)
	var btn_prev := _make_btn("◀ جهت قبلی", func() -> void: _step_direction(-1))
	var btn_next := _make_btn("جهت بعدی ▶", func() -> void: _step_direction(1))
	_btn_auto = _make_btn("چرخش خودکار: خاموش", func() -> void:
		_auto_turn = not _auto_turn
		_refresh_ui_labels()
	)
	row_dir.add_child(btn_prev)
	row_dir.add_child(btn_next)
	row_dir.add_child(_btn_auto)

	# Row 2: Animation + Zoom + Bare/Full Kit
	var row_mode := HBoxContainer.new()
	vb.add_child(row_mode)
	_btn_anim = _make_btn("انیمیشن: ایستاده", func() -> void:
		_anim_name = "walk" if _anim_name == "idle" else "idle"
		_frame_idx = 0
		_refresh_character_pose()
		_refresh_ui_labels()
	)
	_btn_zoom = _make_btn("دوربین: نزدیک", func() -> void:
		_close_up = not _close_up
		if _cam != null:
			_cam.size = 4.6 if _close_up else 11.5
		_refresh_ui_labels()
	)
	var btn_bare := _make_btn("بدن پایه (بدون تجهیزات)", _strip_all_pilot_items)
	var btn_full := _make_btn("ست کامل ۱۲ آیتم", _equip_all_pilot_items)
	row_mode.add_child(_btn_anim)
	row_mode.add_child(_btn_zoom)
	row_mode.add_child(btn_bare)
	row_mode.add_child(btn_full)

	# Row 3: State Switches (Sword Held/Carried, Shield Held/Back, Helmet Hidden)
	var row_states := HBoxContainer.new()
	vb.add_child(row_states)
	_btn_sword_state = _make_btn("شمشیر: در دست", func() -> void:
		_sword_held = not _sword_held
		if _composer != null:
			_composer.set_item_visual_state("hand_main_weapon", "HELD" if _sword_held else "CARRIED")
		_refresh_character_pose()
		_refresh_ui_labels()
	)
	_btn_shield_state = _make_btn("سپر: در دست", func() -> void:
		_shield_held = not _shield_held
		if _composer != null:
			_composer.set_item_visual_state("hand_shield", "HELD" if _shield_held else "CARRIED")
		_refresh_character_pose()
		_refresh_ui_labels()
	)
	_btn_helm_vis = _make_btn("کلاه‌خود: نمایان", func() -> void:
		_helmet_hidden = not _helmet_hidden
		if _composer != null:
			_composer.set_hide_helmet(_helmet_hidden)
		_refresh_character_pose()
		_refresh_ui_labels()
	)
	row_states.add_child(_btn_sword_state)
	row_states.add_child(_btn_shield_state)
	row_states.add_child(_btn_helm_vis)

	# Grid: Individual toggles for all 12 pilot equipment items
	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(grid)

	for item in PILOT_TOGGLES:
		var iid: String = str(item["id"])
		var sid: String = str(item["slot"])
		var lbl: String = str(item["label"])
		var b := _make_btn(lbl, func() -> void: _toggle_single_item(iid, sid))
		grid.add_child(b)
		_item_buttons[iid] = b


func _make_btn(text_str: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text_str
	b.custom_minimum_size = Vector2(0.0, 44.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(cb)
	return b


func _refresh_ui_labels() -> void:
	var d_code: String = DIR_RESOLVER.dir_to_code(_dir_idx)
	if _dir_label != null:
		_dir_label.text = "جهت فعلی: %02d / 16 (%s)  |  حالت: %s" % [_dir_idx, d_code, _anim_name.to_upper()]

	if _status_label != null and _composer != null:
		var rep: Dictionary = _composer.get_debug_report()
		var missing: Array = rep.get("missing_assets", []) as Array
		var active_cnt: int = (rep.get("active_slots", {}) as Dictionary).size()
		_status_label.text = "اسلات فعال: %d | استخر اسپرایت: %d | کش تکسچر: %d | فایل مفقود: %d" % [
			active_cnt,
			int(rep.get("pooled_equip_sprites", 0)),
			int(rep.get("cached_textures_count", 0)),
			missing.size(),
		]

	if _btn_auto != null:
		_btn_auto.text = "چرخش خودکار: روشن" if _auto_turn else "چرخش خودکار: خاموش"
	if _btn_anim != null:
		_btn_anim.text = "انیمیشن: راه‌رفتن" if _anim_name == "walk" else "انیمیشن: ایستاده"
	if _btn_zoom != null:
		_btn_zoom.text = "دوربین: نزدیک" if _close_up else "دوربین: مقیاس پارس"
	if _btn_sword_state != null:
		_btn_sword_state.text = "شمشیر: در دست (HELD)" if _sword_held else "شمشیر: در غلاف (CARRIED)"
	if _btn_shield_state != null:
		_btn_shield_state.text = "سپر: در دست (HELD)" if _shield_held else "سپر: روی پشت (CARRIED)"
	if _btn_helm_vis != null:
		_btn_helm_vis.text = "کلاه‌خود: مخفی (HIDDEN)" if _helmet_hidden else "کلاه‌خود: نمایان (EQUIPPED)"

	for item in PILOT_TOGGLES:
		var iid: String = str(item["id"])
		var b: Button = _item_buttons.get(iid, null) as Button
		if b != null:
			var is_on: bool = bool(_item_enabled.get(iid, false))
			b.text = ("✓ " if is_on else "✗ ") + str(item["label"])
