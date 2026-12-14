extends Node3D
## Seven Seals — Phase 02 + Phase 03 + Phase 04: Temporary Isolated Android Preview Scene
## - Fully reversible & isolated: zero changes to production scenes, player controller, or save data.
## - Instantiates REAL Phase 01 SSNEModularBaseBody + Phase 02 SSNEModularEquipmentComposer
##   + Phase 03/04 SSNEAnimationStateMachine + Phase 04 SSNEEquipmentInteractionController
##   rendering actual production PNG sheets, locomotion atlases, dressing atlases, and held props.
## - Safe removal: delete scenes/dev/phase02_modular_equipment_preview.tscn and
##   scripts/dev/phase02_modular_equipment_preview.gd.

const MODULAR_BASE_BODY = preload("res://scripts/character/ssne_modular_base_body.gd")
const MODULAR_EQUIP_COMPOSER = preload("res://scripts/character/ssne_modular_equipment_composer.gd")
const DIR_RESOLVER = preload("res://scripts/character/ssne_direction_resolver.gd")
const ANIM_FSM = preload("res://scripts/character/ssne_animation_state_machine.gd")
const INTERACTION_CTRL = preload("res://scripts/character/ssne_equipment_interaction_controller.gd")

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
var _fsm = null
var _inter_ctrl = null
var _cam: Camera3D = null

var _dir_idx: int = 14  # Default SE 3/4 view for clear dressing visibility
var _auto_turn: bool = false
var _auto_turn_timer: float = 0.0
var _auto_move_cycle: bool = false
var _auto_move_timer: float = 0.0
var _close_up: bool = true
var _selected_item_idx: int = 0

var _sword_held: bool = true
var _shield_held: bool = true
var _helmet_hidden: bool = false
var _item_enabled: Dictionary = {}

# UI references
var _dir_label: Label = null
var _status_label: Label = null
var _event_label: Label = null
var _btn_auto: Button = null
var _btn_auto_move: Button = null
var _btn_zoom: Button = null
var _btn_pause: Button = null
var _btn_selected_item: Button = null
var _btn_sword_state: Button = null
var _btn_shield_state: Button = null
var _btn_helm_vis: Button = null
var _item_buttons: Dictionary = {}


func _ready() -> void:
	_fsm = ANIM_FSM.new()
	_build_environment_and_stage()
	_build_modular_preview_character()
	_inter_ctrl = INTERACTION_CTRL.new()
	_inter_ctrl.bind_systems(_fsm, _composer)
	_inter_ctrl.transaction_committed.connect(_on_tx_state_changed)
	_inter_ctrl.transaction_rolled_back.connect(_on_tx_rolled_back)
	_build_touch_ui()
	_equip_all_pilot_items()
	_refresh_character_pose()
	_refresh_ui_labels()


func _build_environment_and_stage() -> void:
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
	_base_body = MODULAR_BASE_BODY.new()
	_base_body.name = "PreviewModularBaseBody"
	_base_body.position = Vector3.ZERO
	add_child(_base_body)

	_composer = MODULAR_EQUIP_COMPOSER.new()
	_composer.name = "PreviewModularEquipmentComposer"
	_composer.bind_base_body(_base_body)
	_base_body.add_child(_composer)


func _sync_controller_ownership_from_toggles() -> void:
	if _inter_ctrl == null:
		return
	var bag_arr: Array[String] = []
	var eq_map: Dictionary = {}
	for item in PILOT_TOGGLES:
		var iid: String = str(item["id"])
		var sid: String = str(item["slot"])
		if bool(_item_enabled.get(iid, false)):
			eq_map[sid] = iid
		else:
			bag_arr.append(iid)
	_inter_ctrl.seed_ownership_state(bag_arr, eq_map)


func _sync_toggles_from_controller() -> void:
	if _inter_ctrl == null:
		return
	var eq_map: Dictionary = _inter_ctrl.get_equipped_slots()
	for item in PILOT_TOGGLES:
		var iid: String = str(item["id"])
		var sid: String = str(item["slot"])
		_item_enabled[iid] = (str(eq_map.get(sid, "")) == iid)


func _on_tx_state_changed(_tx_info: Dictionary) -> void:
	_sync_toggles_from_controller()
	_refresh_ui_labels()


func _on_tx_rolled_back(_reason: String, _tx_info: Dictionary) -> void:
	_sync_toggles_from_controller()
	_refresh_ui_labels()


func _equip_all_pilot_items() -> void:
	if _inter_ctrl != null and _inter_ctrl.has_active_transaction():
		_inter_ctrl.interrupt_and_rollback("instant_full_kit")
	_sword_held = true
	_shield_held = true
	_helmet_hidden = false
	for item in PILOT_TOGGLES:
		_item_enabled[str(item["id"])] = true
	if _composer != null:
		_composer.set_hide_helmet(false)
		_composer.equip_pilot_showcase_set(true)
	_sync_controller_ownership_from_toggles()
	_refresh_character_pose()
	_refresh_ui_labels()


func _strip_all_pilot_items() -> void:
	if _inter_ctrl != null and _inter_ctrl.has_active_transaction():
		_inter_ctrl.interrupt_and_rollback("instant_strip")
	for item in PILOT_TOGGLES:
		_item_enabled[str(item["id"])] = false
	if _composer != null:
		_composer.clear_all_equipment()
	_sync_controller_ownership_from_toggles()
	_refresh_character_pose()
	_refresh_ui_labels()


func _toggle_single_item(item_id: String, slot_id: String) -> void:
	# Uses Phase 04 animated transactional equip/unequip when idle; selects the item in HUD
	for i in range(PILOT_TOGGLES.size()):
		if str(PILOT_TOGGLES[i]["id"]) == item_id:
			_selected_item_idx = i
			break
	if _inter_ctrl == null:
		return
	_auto_move_cycle = false
	var currently_on: bool = bool(_item_enabled.get(item_id, false))
	if currently_on:
		_inter_ctrl.begin_unequip_transaction(slot_id)
	else:
		_inter_ctrl.begin_equip_transaction(item_id)
	_refresh_ui_labels()


func _equip_selected_animated() -> void:
	if _inter_ctrl == null:
		return
	_auto_move_cycle = false
	var item: Dictionary = PILOT_TOGGLES[_selected_item_idx] as Dictionary
	_inter_ctrl.begin_equip_transaction(str(item["id"]))
	_refresh_ui_labels()


func _remove_selected_animated() -> void:
	if _inter_ctrl == null:
		return
	_auto_move_cycle = false
	var item: Dictionary = PILOT_TOGGLES[_selected_item_idx] as Dictionary
	_inter_ctrl.begin_unequip_transaction(str(item["slot"]))
	_refresh_ui_labels()


func _step_selected_item(delta_idx: int) -> void:
	_selected_item_idx = posmod(_selected_item_idx + delta_idx, PILOT_TOGGLES.size())
	_refresh_ui_labels()


func _step_direction(delta_dir: int) -> void:
	_dir_idx = posmod(_dir_idx + delta_dir, 16)
	_refresh_character_pose()
	_refresh_ui_labels()


func _set_fsm_state(state_name: String) -> void:
	_auto_move_cycle = false
	if _inter_ctrl != null and _inter_ctrl.has_active_transaction() and state_name in ["DODGE", "ROLL", "HIT_REACTION"]:
		_inter_ctrl.interrupt_and_rollback("action_override_" + state_name)
	if _fsm != null:
		_fsm.request_state(state_name, true)
	_refresh_character_pose()
	_refresh_ui_labels()


func _refresh_character_pose() -> void:
	if _composer == null or _fsm == null:
		return
	var spec: Dictionary = _fsm.get_current_pose_spec()
	_composer.apply_unified_pose_ex(_dir_idx, str(spec["anim_source"]), int(spec["frame_col"]), int(spec["hframes"]))


func _process(delta: float) -> void:
	if _auto_move_cycle and _fsm != null and not _fsm.is_in_interaction():
		_auto_move_timer += delta
		var t_mod: float = fmod(_auto_move_timer, 7.2)
		var sim_speed: float = 0.0
		var sim_sprint: bool = false
		if t_mod < 1.2:
			sim_speed = 0.0
		elif t_mod < 2.8:
			sim_speed = 3.2
		elif t_mod < 4.6:
			sim_speed = 6.8
		elif t_mod < 6.0:
			sim_speed = 9.0
			sim_sprint = true
		else:
			sim_speed = 0.0
		_fsm.update_from_physics(delta, sim_speed, _dir_idx, sim_sprint, false, false)
	elif _fsm != null:
		_fsm.step_clock(delta, 0.0)

	if _inter_ctrl != null:
		_inter_ctrl.tick()

	_refresh_character_pose()
	_refresh_ui_labels()

	if _auto_turn:
		_auto_turn_timer += delta
		if _auto_turn_timer >= 0.45:
			_auto_turn_timer -= 0.45
			_step_direction(1)


func _build_touch_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "PreviewTouchHUD"
	add_child(canvas)

	var top_panel := PanelContainer.new()
	top_panel.anchor_left = 0.0
	top_panel.anchor_right = 1.0
	top_panel.offset_left = 10.0
	top_panel.offset_top = 10.0
	top_panel.offset_right = -10.0
	top_panel.offset_bottom = 148.0
	canvas.add_child(top_panel)

	var top_vb := VBoxContainer.new()
	top_panel.add_child(top_vb)

	var title := Label.new()
	title.text = "پیش‌نمایش موقت فاز ۰۲ + ۰۳ + ۰۴ — پوشیدن، درآوردن و حرکت ۱۶ جهته"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_vb.add_child(title)

	_dir_label = Label.new()
	_dir_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_vb.add_child(_dir_label)

	_event_label = Label.new()
	_event_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_event_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top_vb.add_child(_event_label)

	_status_label = Label.new()
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top_vb.add_child(_status_label)

	var bot_panel := PanelContainer.new()
	bot_panel.anchor_left = 0.0
	bot_panel.anchor_right = 1.0
	bot_panel.anchor_top = 0.50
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

	# Row 1: Phase 04 Selected Item Dressing / Undressing Controls
	var row_p4_item := HBoxContainer.new()
	vb.add_child(row_p4_item)
	row_p4_item.add_child(_make_btn("◀ آیتم", func() -> void: _step_selected_item(-1)))
	_btn_selected_item = _make_btn("آیتم: پیراهن", func() -> void: _step_selected_item(1))
	row_p4_item.add_child(_btn_selected_item)
	row_p4_item.add_child(_make_btn("پوشیدن انیمیشنی", _equip_selected_animated))
	row_p4_item.add_child(_make_btn("درآوردن انیمیشنی", _remove_selected_animated))

	# Row 2: Phase 04 Full Sequences, Pause/Resume & Interrupt/Rollback
	var row_p4_seq := HBoxContainer.new()
	vb.add_child(row_p4_seq)
	row_p4_seq.add_child(_make_btn("پوشیدن کامل (۱۲ آیتم)", func() -> void:
		_auto_move_cycle = false
		if _inter_ctrl != null:
			_inter_ctrl.begin_full_dressing_sequence()
	))
	row_p4_seq.add_child(_make_btn("درآوردن کامل (۱۲ آیتم)", func() -> void:
		_auto_move_cycle = false
		if _inter_ctrl != null:
			_inter_ctrl.begin_full_undressing_sequence()
	))
	_btn_pause = _make_btn("توقف (Pause)", func() -> void:
		if _fsm != null:
			_fsm.set_paused(not _fsm.is_paused())
	)
	row_p4_seq.add_child(_btn_pause)
	row_p4_seq.add_child(_make_btn("قطع و بازگشت (Rollback)", func() -> void:
		if _inter_ctrl != null:
			_inter_ctrl.interrupt_and_rollback("manual_cancel_test")
	))

	# Row 3: 16-Direction & Auto-Turn + Zoom
	var row_dir := HBoxContainer.new()
	vb.add_child(row_dir)
	row_dir.add_child(_make_btn("◀ جهت قبلی", func() -> void: _step_direction(-1)))
	row_dir.add_child(_make_btn("جهت بعدی ▶", func() -> void: _step_direction(1)))
	_btn_auto = _make_btn("چرخش خودکار: خاموش", func() -> void: _auto_turn = not _auto_turn)
	_btn_zoom = _make_btn("دوربین: نزدیک", func() -> void:
		_close_up = not _close_up
		if _cam != null:
			_cam.size = 4.6 if _close_up else 11.5
	)
	row_dir.add_child(_btn_auto)
	row_dir.add_child(_btn_zoom)

	# Row 4: Phase 03 Locomotion States
	var row_loco := HBoxContainer.new()
	vb.add_child(row_loco)
	row_loco.add_child(_make_btn("ایستاده", func() -> void: _set_fsm_state("IDLE")))
	row_loco.add_child(_make_btn("راه‌رفتن", func() -> void: _set_fsm_state("WALK")))
	row_loco.add_child(_make_btn("دویدن", func() -> void: _set_fsm_state("RUN")))
	row_loco.add_child(_make_btn("سرعت", func() -> void: _set_fsm_state("SPRINT")))
	_btn_auto_move = _make_btn("چرخه حرکت: خاموش", func() -> void:
		_auto_move_cycle = not _auto_move_cycle
		_auto_move_timer = 0.0
	)
	row_loco.add_child(_btn_auto_move)

	# Row 5: Phase 03 Evasive & Reaction Actions
	var row_act := HBoxContainer.new()
	vb.add_child(row_act)
	row_act.add_child(_make_btn("جاخالی", func() -> void: _set_fsm_state("DODGE")))
	row_act.add_child(_make_btn("غلت", func() -> void: _set_fsm_state("ROLL")))
	row_act.add_child(_make_btn("گام عقب", func() -> void: _set_fsm_state("BACKSTEP")))
	row_act.add_child(_make_btn("ضربه", func() -> void: _set_fsm_state("HIT_REACTION")))
	row_act.add_child(_make_btn("بازیابی", func() -> void: _set_fsm_state("RECOVERY")))

	# Row 6: Phase 02 Equipment States + Instant Bare/Full Kit
	var row_states := HBoxContainer.new()
	vb.add_child(row_states)
	_btn_sword_state = _make_btn("شمشیر: در دست", func() -> void:
		_sword_held = not _sword_held
		if _composer != null:
			_composer.set_item_visual_state("hand_main_weapon", "HELD" if _sword_held else "CARRIED")
	)
	_btn_shield_state = _make_btn("سپر: در دست", func() -> void:
		_shield_held = not _shield_held
		if _composer != null:
			_composer.set_item_visual_state("hand_shield", "HELD" if _shield_held else "CARRIED")
	)
	_btn_helm_vis = _make_btn("کلاه‌خود: نمایان", func() -> void:
		_helmet_hidden = not _helmet_hidden
		if _composer != null:
			_composer.set_hide_helmet(_helmet_hidden)
	)
	row_states.add_child(_btn_sword_state)
	row_states.add_child(_btn_shield_state)
	row_states.add_child(_btn_helm_vis)
	row_states.add_child(_make_btn("بدن پایه (فوری)", _strip_all_pilot_items))
	row_states.add_child(_make_btn("ست کامل (فوری)", _equip_all_pilot_items))

	# Grid: Individual animated equip/remove toggles for all 12 pilot equipment items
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
	b.custom_minimum_size = Vector2(0.0, 40.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(cb)
	return b


func _refresh_ui_labels() -> void:
	var d_code: String = DIR_RESOLVER.dir_to_code(_dir_idx)
	var st_name: String = str(_fsm.current_state) if _fsm != null else "IDLE"
	if _dir_label != null:
		_dir_label.text = "جهت: %02d/16 (%s)  |  وضعیت FSM: %s" % [_dir_idx, d_code, st_name]

	if _event_label != null and _inter_ctrl != null:
		var irep: Dictionary = _inter_ctrl.get_debug_report()
		var sel_item: Dictionary = PILOT_TOGGLES[_selected_item_idx] as Dictionary
		var sel_state: String = _inter_ctrl.get_item_temp_state(str(sel_item["id"]))
		_event_label.text = "رویداد: %s | نتیجه: %s | آیتم منتخب: %s [%s]" % [
			str(irep.get("last_event", "NONE")),
			str(irep.get("last_result", "IDLE")),
			str(sel_item["label"]),
			sel_state,
		]

	if _status_label != null and _composer != null and _inter_ctrl != null:
		var rep: Dictionary = _composer.get_debug_report()
		var irep: Dictionary = _inter_ctrl.get_debug_report()
		var missing: Array = rep.get("missing_assets", []) as Array
		_status_label.text = "پوشیده: %d | در کیف: %d | صف: %d | کش تکسچر: %d | فایل مفقود: %d" % [
			int(irep.get("equipped_count", 0)),
			int(irep.get("bag_count", 0)),
			int(irep.get("queue_remaining", 0)),
			int(rep.get("cached_textures_count", 0)),
			missing.size(),
		]

	if _btn_selected_item != null:
		var sel: Dictionary = PILOT_TOGGLES[_selected_item_idx] as Dictionary
		_btn_selected_item.text = "آیتم: " + str(sel["label"])
	if _btn_pause != null and _fsm != null:
		_btn_pause.text = "ادامه (Resume)" if _fsm.is_paused() else "توقف (Pause)"
	if _btn_auto != null:
		_btn_auto.text = "چرخش خودکار: روشن" if _auto_turn else "چرخش خودکار: خاموش"
	if _btn_auto_move != null:
		_btn_auto_move.text = "چرخه حرکت: روشن" if _auto_move_cycle else "چرخه حرکت: خاموش"
	if _btn_zoom != null:
		_btn_zoom.text = "دوربین: نزدیک" if _close_up else "دوربین: مقیاس پارس"
	if _btn_sword_state != null:
		_btn_sword_state.text = "شمشیر: در دست" if _sword_held else "شمشیر: در غلاف"
	if _btn_shield_state != null:
		_btn_shield_state.text = "سپر: در دست" if _shield_held else "سپر: روی پشت"
	if _btn_helm_vis != null:
		_btn_helm_vis.text = "کلاه‌خود: مخفی" if _helmet_hidden else "کلاه‌خود: نمایان"

	for item in PILOT_TOGGLES:
		var iid: String = str(item["id"])
		var b: Button = _item_buttons.get(iid, null) as Button
		if b != null:
			var is_on: bool = bool(_item_enabled.get(iid, false))
			b.text = ("✓ " if is_on else "✗ ") + str(item["label"])
